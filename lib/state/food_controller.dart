import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../core/diag.dart';
import '../core/format.dart';
import '../data/firebase_bootstrap.dart';
import '../data/food_models.dart';
import '../data/food_order_models.dart';
import '../data/food_service.dart';

enum FoodStatus { booting, signedOut, loading, ready, failure }

class FoodController extends ChangeNotifier {
  FoodService? _service;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<FoodBundle>? _liveSub;
  User? _sessionUser;

  bool _disposed = false;
  int _authSeq = 0;
  String? _activeUid;

  static const Duration _resolveTimeout = Duration(seconds: 15);
  static const Duration _loadTimeout = Duration(seconds: 30);
  static const Duration _signInTimeout = Duration(seconds: 30);
  static const Duration _signOutTimeout = Duration(seconds: 10);

  FoodStatus status = FoodStatus.booting;
  String? bootstrapError;
  String? authError;
  String? dataError;
  AccountProfile? me;
  bool signingIn = false;
  bool refreshing = false;
  bool loadingExisting = false;
  bool existingLoaded = false;
  DateTime? lastLoadedAt;

  FoodData data = FoodData.empty;
  List<CityInfo> cities = <CityInfo>[];
  List<ExistingDeliveryUser> existingUsers = <ExistingDeliveryUser>[];
  List<FoodOrder> foodOrders = <FoodOrder>[];
  bool loadingOrders = false;
  String? ordersError;
  StreamSubscription<List<Map<String, dynamic>>>? _ordersSub;

  final Set<String> _busy = <String>{};

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String get uid => me?.uid ?? '';
  bool get isSuper => me?.isSuper ?? false;
  bool get isFoodMgr => me?.isFoodMgr ?? false;

  /// إدارة محتوى شيزن فود (بنرات/متاجر/وجبات وأسعار توصيل عدن):
  /// للمدير العام ومدير شيزن فود فقط.
  bool get canManageFoodHub => isSuper || isFoodMgr;
  bool isBusy(String key) => _busy.contains(key);

  // ───────────────────────── derived data ─────────────────────────

  List<DriverRecord> get drivers => data.drivers;

  List<DriverRecord> get activeDrivers =>
      data.drivers.where((d) => d.active).toList(growable: false);

  List<DriverRecord> get inactiveDrivers =>
      data.drivers.where((d) => !d.active).toList(growable: false);

  DriverRecord? driverById(String id) {
    for (final d in data.drivers) {
      if (d.id == id) return d;
    }
    return null;
  }

  List<Assignment> assignmentsFor(String city) => data.assignmentsFor(city);

  List<Assignment> storeAssignmentsFor(String city, String storeId) =>
      data.storeAssignmentsFor(city, storeId);

  List<Assignment> storeAssignmentsForCity(String city) =>
      data.storeAssignmentsForCity(city);

  double? storeFeeFor(String city, String storeId) => data.storeFeeFor(city, storeId);

  int assignedStoreCountForCity(String city) => data.assignedStoreCountForCity(city);

  CityInfo? cityByName(String name) {
    final target = name.trim();
    for (final c in cities) {
      if (c.name == target) return c;
    }
    return null;
  }

  /// التعيينات الصالحة (سواقها موجود) في مدينة ما (قديم - مستوى المدينة).
  List<Assignment> validAssignmentsFor(String city) {
    return data
        .assignmentsFor(city)
        .where((a) => driverById(a.driverId) != null)
        .toList(growable: false);
  }

  /// التعيينات الصالحة لمطعم داخل مدينة.
  List<Assignment> validStoreAssignmentsFor(String city, String storeId) {
    return data
        .storeAssignmentsFor(city, storeId)
        .where((a) => driverById(a.driverId) != null)
        .toList(growable: false);
  }

  /// كل التعيينات الصالحة على مستوى المدينة (قديم + كل مطاعم المدينة).
  List<Assignment> validAllAssignmentsForCity(String city) {
    final out = <Assignment>[];
    final seen = <String>{};
    for (final a in validAssignmentsFor(city)) {
      final k = '${a.driverId}|legacy|${city.trim()}';
      if (seen.add(k)) out.add(a);
    }
    for (final a in storeAssignmentsForCity(city)) {
      if (driverById(a.driverId) == null) continue;
      final k = '${a.driverId}|${a.storeId}|${city.trim()}';
      if (seen.add(k)) out.add(a);
    }
    return out;
  }

  /// عدد السواقين النشطين المعيّنين على مدينة (يشمل تعيينات المطاعم).
  int activeDriversInCity(String city) {
    final ids = <String>{};
    for (final a in validAssignmentsFor(city)) {
      final d = driverById(a.driverId);
      if (d != null && d.active) ids.add(d.id);
    }
    for (final a in storeAssignmentsForCity(city)) {
      final d = driverById(a.driverId);
      if (d != null && d.active) ids.add(d.id);
    }
    return ids.length;
  }

  int get driversWithAssignments {
    final ids = <String>{};
    for (final list in data.assignments.values) {
      for (final a in list) {
        if (driverById(a.driverId) != null) ids.add(a.driverId);
      }
    }
    for (final list in data.storeAssignments.values) {
      for (final a in list) {
        if (driverById(a.driverId) != null) ids.add(a.driverId);
      }
    }
    return ids.length;
  }

  int get unassignedDriversCount {
    final assigned = <String>{};
    for (final list in data.assignments.values) {
      for (final a in list) {
        assigned.add(a.driverId);
      }
    }
    for (final list in data.storeAssignments.values) {
      for (final a in list) {
        assigned.add(a.driverId);
      }
    }
    return data.drivers.where((d) => !assigned.contains(d.id)).length;
  }

  int get totalAssignments {
    var n = 0;
    for (final list in data.assignments.values) {
      n += list.where((a) => driverById(a.driverId) != null).length;
    }
    for (final list in data.storeAssignments.values) {
      n += list.where((a) => driverById(a.driverId) != null).length;
    }
    return n;
  }

  int get coveredCities {
    var n = 0;
    for (final c in cities) {
      if (activeDriversInCity(c.name) > 0) n++;
    }
    return n;
  }

  List<CityInfo> get uncoveredCities {
    return cities
        .where((c) => activeDriversInCity(c.name) == 0)
        .toList(growable: false);
  }

  double? get averageCityFee {
    if (cities.isEmpty) return null;
    final sum = cities.fold<double>(0, (p, c) => p + c.fee);
    return sum / cities.length;
  }

  /// إحصائيات مبلغ التوصيل لسواقين في مدينة (للتعيينات الصالحة القديمة + الجديدة).
  ({double min, double max, double avg})? amountStatsFor(String city) {
    final list = <Assignment>[
      ...validAssignmentsFor(city),
      ...storeAssignmentsForCity(city).where((a) => driverById(a.driverId) != null),
    ];
    if (list.isEmpty) return null;
    var min = list.first.amount;
    var max = list.first.amount;
    var sum = 0.0;
    for (final a in list) {
      if (a.amount < min) min = a.amount;
      if (a.amount > max) max = a.amount;
      sum += a.amount;
    }
    return (min: min, max: max, avg: sum / list.length);
  }

  bool isExistingImported(ExistingDeliveryUser u) {
    final pk = phoneKey(u.phone);
    for (final d in data.drivers) {
      if (u.uid.isNotEmpty && d.sourceUid == u.uid) return true;
      if (pk.isNotEmpty && phoneKey(d.phone) == pk) return true;
    }
    return false;
  }

  // ───────────────────────── lifecycle ─────────────────────────

  Future<void> start() async {
    status = FoodStatus.booting;
    bootstrapError = null;
    _notify();
    Diag.trace('start: firebase init');
    var ok = FirebaseBootstrap.ready;
    if (!ok) ok = await FirebaseBootstrap.init();
    if (_disposed) return;
    if (!ok) {
      status = FoodStatus.failure;
      dataError = FirebaseBootstrap.error ?? 'تعذر تهيئة Firebase';
      bootstrapError = dataError;
      _notify();
      return;
    }
    try {
      _service ??= FoodService(FirebaseFirestore.instance, FirebaseAuth.instance);
      if (FirebaseBootstrap.noEventChannels) {
        // ويندوز: لا نستمع لقناة auth-state الأصلية (تسبب انهياراً أصلياً).
        // نستعيد الجلسة المحفوظة (Persistence.LOCAL) يدوياً إن وُجدت.
        _restoreCachedSession();
        return;
      }
      _authSub ??= FirebaseAuth.instance.authStateChanges().listen(
        (user) {
          Diag.trace('auth event: ${user?.uid ?? 'null'}');
          unawaited(_onAuthChanged(user));
        },
        onError: (Object e) {
          Diag.trace('auth stream error: $e');
        },
      );
      Diag.trace('start: auth listener attached');
      _restoreCachedSession();
    } catch (e) {
      if (_disposed) return;
      status = FoodStatus.failure;
      dataError = friendlyError(e);
      bootstrapError = dataError;
      _notify();
    }
  }

  void _restoreCachedSession() {
    User? cached;
    try {
      cached = FirebaseAuth.instance.currentUser;
    } catch (_) {
      cached = null;
    }
    if (cached != null) {
      Diag.trace('start: cached user uid=${cached.uid}');
      unawaited(_onAuthChanged(cached));
      return;
    }
    Diag.trace('start: no cached user -> signedOut');
    status = FoodStatus.signedOut;
    _notify();
  }

  void _cancelLive() {
    _liveSub?.cancel();
    _liveSub = null;
    _ordersSub?.cancel();
    _ordersSub = null;
  }

  Future<void> _onAuthChanged(User? user) async {
    if (_disposed) return;
    final service = _service;
    if (service == null) return;

    if (signingIn) {
      signingIn = false;
      _notify();
    }

    if (user == null) {
      if (status == FoodStatus.signedOut &&
          me == null &&
          _sessionUser == null &&
          _activeUid == null) {
        return;
      }
    } else {
      if (_sessionUser?.uid == user.uid &&
          _activeUid == user.uid &&
          (status == FoodStatus.loading || status == FoodStatus.ready)) {
        Diag.trace('auth: duplicate event ignored uid=${user.uid}');
        return;
      }
    }

    final seq = ++_authSeq;
    _cancelLive();
    Diag.trace('auth changed: uid=${user?.uid ?? 'null'} prev=${status.name} seq=$seq');
    _sessionUser = user;
    _activeUid = user?.uid;

    if (user == null) {
      _clearData();
      me = null;
      status = FoodStatus.signedOut;
      _notify();
      return;
    }

    me = null;
    _clearData();
    status = FoodStatus.loading;
    dataError = null;
    authError = null;
    _notify();

    AccountResolution resolution;
    try {
      resolution = await service.resolveAccount(user).timeout(_resolveTimeout);
    } on TimeoutException {
      if (seq != _authSeq || _disposed) return;
      Diag.trace('resolveAccount: TIMEOUT');
      dataError = 'انتهت مهلة التحقق من الحساب — تحقق من الاتصال بالإنترنت ثم أعد المحاولة.';
      status = FoodStatus.failure;
      _notify();
      return;
    } catch (e) {
      if (seq != _authSeq || _disposed) return;
      Diag.trace('resolveAccount: error $e');
      dataError = friendlyError(e);
      status = FoodStatus.failure;
      _notify();
      return;
    }
    if (seq != _authSeq || _disposed) return;

    final profile = resolution.profile;
    if (profile == null) {
      Diag.trace('resolveAccount: denied role=${resolution.role}');
      authError = (resolution.reason ?? '').isNotEmpty
          ? resolution.reason
          : 'هذا الحساب ليس حساب إدارة توصيل.';
      _sessionUser = null;
      _activeUid = null;
      try {
        await service.signOut().timeout(_signOutTimeout);
      } catch (_) {}
      if (seq != _authSeq || _disposed) return;
      me = null;
      _clearData();
      status = FoodStatus.signedOut;
      _notify();
      return;
    }

    Diag.trace(
      'resolveAccount: ok uid=${profile.uid} role=${profile.role} super=${profile.isSuper}',
    );
    me = profile;
    try {
      final bundle = await service.load().timeout(_loadTimeout);
      if (seq != _authSeq || _disposed) return;
      _applyBundle(bundle);
      authError = null;
      dataError = null;
      status = FoodStatus.ready;
      _notify();
      Diag.trace(
        'load: ok drivers=${data.drivers.length} cities=${cities.length} seq=$seq',
      );
      _startLive();
    } on TimeoutException {
      if (seq != _authSeq || _disposed) return;
      Diag.trace('load: TIMEOUT');
      dataError = 'انتهت مهلة تحميل البيانات — تحقق من الاتصال بالإنترنت ثم أعد المحاولة.';
      status = FoodStatus.failure;
      _notify();
    } catch (e) {
      if (seq != _authSeq || _disposed) return;
      Diag.trace('load: error $e');
      dataError = friendlyError(e);
      status = FoodStatus.failure;
      _notify();
    }
  }

  void _applyBundle(FoodBundle b) {
    data = b.data;
    cities = b.cities;
    lastLoadedAt = DateTime.now();
  }

  void _clearData() {
    data = FoodData.empty;
    cities = <CityInfo>[];
    existingUsers = <ExistingDeliveryUser>[];
    foodOrders = <FoodOrder>[];
    ordersError = null;
    loadingOrders = false;
    existingLoaded = false;
    loadingExisting = false;
    lastLoadedAt = null;
    refreshing = false;
    _busy.clear();
  }

  void _startLive() {
    final service = _service;
    if (service == null || me == null) return;
    _cancelLive();
    _liveSub = service.watch().listen(
      (bundle) {
        if (_disposed || status != FoodStatus.ready) return;
        _applyBundle(bundle);
        _notify();
      },
      onError: (Object e) {
        Diag.trace('live stream error: $e');
      },
    );
    _ordersSub = service.watchFoodOrders().listen(
      (rows) {
        if (_disposed || status != FoodStatus.ready) return;
        foodOrders = rows.map((m) => FoodOrder(m['id']?.toString() ?? '', m)).toList();
        ordersError = null;
        loadingOrders = false;
        _notify();
      },
      onError: (Object e) {
        if (_disposed) return;
        ordersError = friendlyError(e);
        loadingOrders = false;
        _notify();
      },
    );
  }

  Future<void> _reloadQuietly() async {
    final service = _service;
    final profile = me;
    if (service == null || profile == null) return;
    final seq = _authSeq;
    try {
      final bundle = await service.load().timeout(_loadTimeout);
      if (seq != _authSeq || _disposed) return;
      _applyBundle(bundle);
      dataError = null;
    } catch (_) {}
    if (seq == _authSeq && !_disposed) _notify();
  }

  Future<String?> refresh() async {
    final service = _service;
    final profile = me;
    if (service == null || profile == null) return 'غير مصرح';
    if (refreshing) return null;
    refreshing = true;
    _notify();
    final seq = _authSeq;
    String? err;
    try {
      final bundle = await service.load().timeout(_loadTimeout);
      if (seq == _authSeq && !_disposed) {
        _applyBundle(bundle);
        dataError = null;
      }
    } on TimeoutException {
      err = 'انتهت مهلة تحميل البيانات — تحقق من الاتصال بالإنترنت ثم أعد المحاولة.';
    } catch (e) {
      err = friendlyError(e);
    }
    if (_disposed) return err;
    if (seq == _authSeq) {
      refreshing = false;
      _notify();
    }
    return err;
  }

  Future<void> retry() async {
    if (_service == null) {
      await start();
      return;
    }
    var user = _sessionUser;
    if (user == null) {
      try {
        user = FirebaseAuth.instance.currentUser;
      } catch (_) {
        user = null;
      }
    }
    if (user == null) {
      status = FoodStatus.signedOut;
      _notify();
      return;
    }
    await _onAuthChanged(user);
  }

  // ───────────────────────── auth actions ─────────────────────────

  Future<String?> signIn(String email, String password) async {
    final service = _service;
    if (service == null) {
      authError = 'الخدمة غير جاهزة بعد — أعد تشغيل التطبيق';
      _notify();
      return authError;
    }
    if (signingIn) return null;
    signingIn = true;
    authError = null;
    _notify();
    Diag.trace('signIn: start');
    User user;
    try {
      user = await service.signIn(email, password).timeout(_signInTimeout);
      Diag.trace('signIn: ok uid=${user.uid}');
    } on TimeoutException {
      signingIn = false;
      authError = 'انتهت مهلة تسجيل الدخول — تحقق من الاتصال بالإنترنت وحاول مجدداً';
      _notify();
      return authError;
    } on FirebaseAuthException catch (e) {
      signingIn = false;
      authError = mapAuthError(e);
      Diag.trace('signIn: auth error ${e.code}');
      _notify();
      return authError;
    } catch (e) {
      signingIn = false;
      authError = friendlyError(e);
      Diag.trace('signIn: error $e');
      _notify();
      return authError;
    }
    if (_disposed) return null;
    signingIn = false;
    Diag.trace('signIn: continue to load session');
    await _onAuthChanged(user);
    return null;
  }

  Future<void> signOut() async {
    final service = _service;
    if (service == null) return;
    _cancelLive();
    try {
      await service.signOut().timeout(_signOutTimeout);
    } catch (e) {
      authError = friendlyError(e);
    }
    if (_disposed) return;
    await _onAuthChanged(null);
  }

  Future<String?> sendPasswordReset(String email) async {
    final em = email.trim();
    if (em.isEmpty || !em.contains('@')) return 'أدخل بريداً إلكترونياً صحيحاً';
    try {
      final service = _service;
      if (service == null) return 'الخدمة غير جاهزة بعد';
      await service.sendPasswordReset(em);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'لا يوجد حساب بهذا البريد الإلكتروني';
        case 'invalid-email':
          return 'البريد الإلكتروني غير صحيح';
        case 'too-many-requests':
          return 'محاولات كثيرة — حاول بعد قليل';
        case 'network-request-failed':
          return 'تعذر الاتصال بالإنترنت';
        default:
          return mapAuthError(e);
      }
    } catch (e) {
      return friendlyError(e);
    }
  }

  // ───────────────────────── mutations ─────────────────────────

  Future<FoodActionResult> _act(
    String key,
    Future<FoodActionResult> Function() fn,
  ) async {
    if (_busy.contains(key)) {
      return FoodActionResult.fail('العملية قيد التنفيذ — انتظر لحظة');
    }
    _busy.add(key);
    _notify();
    FoodActionResult res;
    try {
      res = await fn();
    } catch (e) {
      res = FoodActionResult.fail(friendlyError(e));
    }
    _busy.remove(key);
    _notify();
    if (res.isOk) await _reloadQuietly();
    return res;
  }

  FoodActionResult _noAuth() =>
      FoodActionResult.fail('انتهت الجلسة — سجّل الدخول مجدداً');

  Future<FoodActionResult> addDriver({
    required String name,
    required String phone,
    String vehicle = '',
    String plate = '',
    String notes = '',
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'driver_add',
      () => service.addDriver(
        actor,
        name: name,
        phone: phone,
        vehicle: vehicle,
        plate: plate,
        notes: notes,
      ),
    );
  }

  Future<FoodActionResult> updateDriver({
    required String driverId,
    required String name,
    required String phone,
    String vehicle = '',
    String plate = '',
    String notes = '',
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'driver_$driverId',
      () => service.updateDriver(
        actor,
        driverId: driverId,
        name: name,
        phone: phone,
        vehicle: vehicle,
        plate: plate,
        notes: notes,
      ),
    );
  }

  Future<FoodActionResult> setDriverActive(String driverId, bool active) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('driver_$driverId', () => service.setDriverActive(actor, driverId, active));
  }

  Future<FoodActionResult> deleteDriver(String driverId) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('driver_$driverId', () => service.deleteDriver(actor, driverId));
  }

  Future<FoodActionResult> importDrivers(List<ExistingDeliveryUser> selected) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('import', () => service.importDrivers(actor, selected));
  }

  Future<FoodActionResult> assignDriver({
    required String city,
    required String driverId,
    required double amount,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_$driverId',
      () => service.assignDriver(actor, city: city, driverId: driverId, amount: amount),
    );
  }

  Future<FoodActionResult> updateAssignmentAmount({
    required String city,
    required String driverId,
    required double amount,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_$driverId',
      () => service.updateAssignmentAmount(
        actor,
        city: city,
        driverId: driverId,
        amount: amount,
      ),
    );
  }

  Future<FoodActionResult> removeAssignment({
    required String city,
    required String driverId,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_$driverId',
      () => service.removeAssignment(actor, city: city, driverId: driverId),
    );
  }

  Future<FoodActionResult> assignDriverToStore({
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
    required double amount,
    double? customerFee,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_${storeId}_$driverId',
      () => service.assignDriverToStore(
        actor,
        city: city,
        storeId: storeId,
        storeName: storeName,
        driverId: driverId,
        amount: amount,
        customerFee: customerFee,
      ),
    );
  }

  Future<FoodActionResult> updateStoreAssignmentAmount({
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
    required double amount,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_${storeId}_$driverId',
      () => service.updateStoreAssignmentAmount(
        actor,
        city: city,
        storeId: storeId,
        storeName: storeName,
        driverId: driverId,
        amount: amount,
      ),
    );
  }

  Future<FoodActionResult> removeStoreAssignment({
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'assign_${city}_${storeId}_$driverId',
      () => service.removeStoreAssignment(
        actor,
        city: city,
        storeId: storeId,
        storeName: storeName,
        driverId: driverId,
      ),
    );
  }

  Future<FoodActionResult> updateStoreFee({
    required String city,
    required String storeId,
    required String storeName,
    required double newFee,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'storefee_${city}_$storeId',
      () => service.updateStoreFee(
        actor,
        city: city,
        storeId: storeId,
        storeName: storeName,
        newFee: newFee,
      ),
    );
  }

  Future<FoodActionResult> updateCityFee({
    required String city,
    required double newFee,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act(
      'fee_$city',
      () => service.updateCityFee(actor, city: city, newFee: newFee),
    );
  }

  // ───────────────────────── إدارة شيزن فود ─────────────────────────

  /// قراءة مستند إعدادات من `config/{docName}` (بنرات الطعام، المتاجر،
  /// مناطق التسليم...). تُرجع خريطة فارغة عند الفشل.
  Future<Map<String, dynamic>> loadConfig(String docName) async {
    final service = _service;
    if (service == null) return <String, dynamic>{};
    try {
      return await service
          .fetchConfig(docName)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// حفظ قائمة في `config/{docName}` — للمدير العام ومدير شيزن فود
  /// (قواعد Firestore تسمح بكتابة مستندات فود و`products` الخاصة بفود لهما).
  Future<String?> saveConfigList(
    String docName,
    List<Map<String, dynamic>> list,
  ) async {
    final service = _service;
    if (service == null || me == null) return 'غير مصرح';
    if (!canManageFoodHub) {
      return 'هذه الصلاحية للمدير العام أو مدير شيزن فود فقط';
    }
    return service.saveConfigList(docName, list);
  }

  /// حفظ مناطق إقليم داخل `config/pickup_areas` (مثل `aden`) —
  /// للمدير العام ومدير شيزن فود.
  Future<String?> savePickupRegion(
    String region,
    List<Map<String, dynamic>> list,
  ) async {
    final service = _service;
    if (service == null || me == null) return 'غير مصرح';
    if (!canManageFoodHub) {
      return 'هذه الصلاحية للمدير العام أو مدير شيزن فود فقط';
    }
    return service.savePickupRegion(region, list);
  }

  // ───────────────────────── existing delivery mgrs ─────────────────────────

  Future<String?> loadExistingUsers() async {
    final service = _service;
    if (service == null) return 'الخدمة غير جاهزة بعد';
    if (loadingExisting) return null;
    loadingExisting = true;
    _notify();
    String? err;
    try {
      existingUsers = await service
          .fetchExistingDeliveryUsers()
          .timeout(const Duration(seconds: 25));
      existingLoaded = true;
    } on TimeoutException {
      err = 'انتهت مهلة جلب مندوبي التوصيل — تحقق من الاتصال بالإنترنت';
    } catch (e) {
      err = friendlyError(e);
    }
    loadingExisting = false;
    _notify();
    return err;
  }

  // ───────────────────────── food orders ─────────────────────────

  List<FoodOrder> get pendingFoodOrders => foodOrders.where((o) {
    final s = o.status.toLowerCase();
    final wf = o.workflowStatus.toLowerCase();
    return s != 'delivered' && s != 'cancelled' && wf != 'delivered' && wf != 'cancelled';
  }).toList(growable: false);

  Future<void> refreshOrders() async {
    final service = _service;
    if (service == null) return;
    loadingOrders = true;
    _notify();
    try {
      final rows = await service.fetchFoodOrders();
      foodOrders = rows.map((m) => FoodOrder(m['id']?.toString() ?? '', m)).toList();
      ordersError = null;
    } catch (e) {
      ordersError = friendlyError(e);
    }
    loadingOrders = false;
    _notify();
  }

  Future<FoodActionResult> confirmFoodOrderPayment(String orderId) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('order_pay_$orderId', () => service.confirmFoodOrderPayment(actor, orderId: orderId));
  }

  Future<FoodActionResult> confirmAndDispatchFoodOrder({
    required String orderId,
    required DriverRecord driver,
    required String storeName,
    required String city,
  }) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('order_dispatch_$orderId', () => service.confirmAndDispatchFoodOrder(actor, orderId: orderId, driver: driver, storeName: storeName, city: city));
  }

  Future<FoodActionResult> markRestaurantNotified({required String orderId, required String storeName, required String message}) async {
    final actor = me;
    final service = _service;
    if (actor == null || service == null) return _noAuth();
    return _act('order_rest_$orderId', () => service.markRestaurantNotified(actor, orderId: orderId, storeName: storeName, message: message));
  }

  DriverRecord? findDriverForStore({required String city, required String storeId}) {
    final list = data.storeAssignmentsFor(city, storeId);
    for (final a in list) {
      final d = driverById(a.driverId);
      if (d != null && d.active) return d;
    }
    // fallback: legacy city assignment
    for (final a in data.assignmentsFor(city)) {
      final d = driverById(a.driverId);
      if (d != null && d.active) return d;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _cancelLive();
    super.dispose();
  }
}

class FoodScope extends InheritedNotifier<FoodController> {
  const FoodScope({
    super.key,
    required FoodController controller,
    required super.child,
  }) : super(notifier: controller);

  static FoodController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FoodScope>();
    assert(scope != null, 'FoodScope not found in context');
    return scope!.notifier!;
  }

  static FoodController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<FoodScope>();
    assert(scope != null, 'FoodScope not found in context');
    return scope!.notifier!;
  }
}
