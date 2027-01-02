import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/diag.dart';
import '../core/format.dart';
import 'firebase_bootstrap.dart';
import 'food_models.dart';

// ───────────────────────── errors ─────────────────────────

String friendlyError(Object e) {
  var s = e.toString();
  if (s.contains('permission-denied') || s.contains('PERMISSION_DENIED')) {
    return 'ليس لديك صلاحية لتنفيذ هذه العملية — تأكد من حساب مدير التوصيل أو المدير العام.';
  }
  if (s.contains('unavailable') ||
      s.contains('network') ||
      s.contains('SocketException') ||
      s.contains('TimeoutException') ||
      s.contains('ClientException')) {
    return 'تعذر الاتصال — تحقق من الإنترنت وحاول مجدداً.';
  }
  const prefixes = [
    'Exception: ',
    'StateError: ',
    'FirebaseException: ',
    'FirebaseAuthException: ',
    'FirebaseError: ',
  ];
  for (final p in prefixes) {
    if (s.startsWith(p)) {
      s = s.substring(p.length);
      break;
    }
  }
  if (s.contains('] ')) {
    final idx = s.indexOf('] ');
    final tail = s.substring(idx + 2).trim();
    if (tail.isNotEmpty) return tail;
  }
  return s;
}

String mapAuthError(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'البريد الإلكتروني غير صحيح';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'البريد الإلكتروني أو كلمة السر غير صحيحة';
    case 'user-disabled':
      return 'تم تعطيل هذا الحساب';
    case 'too-many-requests':
      return 'محاولات كثيرة — حاول بعد قليل';
    case 'network-request-failed':
      return 'تعذر الاتصال بالإنترنت';
    case 'missing-password':
      return 'كلمة السر مطلوبة';
    default:
      return 'تعذر تسجيل الدخول — تحقق من البيانات';
  }
}

// ───────────────────────── results & bundle ─────────────────────────

class FoodActionResult {
  const FoodActionResult({this.error, this.message});

  factory FoodActionResult.ok({String? message}) =>
      FoodActionResult(message: message);

  factory FoodActionResult.fail(String error) => FoodActionResult(error: error);

  final String? error;
  final String? message;

  bool get isOk => error == null;
}

/// كل ما تحتاجه الشاشات من Firestore: محتوى `config/food_delivery` +
/// `config/pickup_areas` (مناطق عدن وأسعار التوصيل).
class FoodBundle {
  const FoodBundle({
    required this.data,
    required this.pickupRaw,
    required this.cities,
  });

  final FoodData data;
  final Map<String, dynamic> pickupRaw;
  final List<CityInfo> cities;

  static const FoodBundle empty = FoodBundle(
    data: FoodData.empty,
    pickupRaw: <String, dynamic>{},
    cities: <CityInfo>[],
  );
}

// ───────────────────────── service ─────────────────────────

class FoodService {
  FoodService(this.db, this.auth);

  final FirebaseFirestore db;
  final FirebaseAuth auth;

  static const Duration pollInterval = Duration(seconds: 10);
  static const int maxLogEntries = 160;

  final Random _rng = Random();

  String get currentUid => auth.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get foodRef =>
      db.collection('config').doc('food_delivery');
  DocumentReference<Map<String, dynamic>> get pickupRef =>
      db.collection('config').doc('pickup_areas');

  // ───────────────────────── auth ─────────────────────────

  Future<User> signIn(String email, String password) async {
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw StateError('تعذر قراءة بيانات الحساب بعد تسجيل الدخول');
    }
    return user;
  }

  Future<void> signOut() async {
    await auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<T?> _safe<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (_) {
      return null;
    }
  }

  /// فحص صلاحية الدخول لتطبيق شيزن فود:
  /// - المدير العام: super_admin / superadmin (في users أو admins)
  /// - مدير شيزن فود: food_mgr (يُعيَّن من الإدارة العامة)
  /// - مدير التوصيل: delivery_mgr (في users أو admins)
  Future<AccountResolution> resolveAccount(User user) async {
    final adminSnap = await _safe(() => db.collection('admins').doc(user.uid).get());
    final userSnap = await _safe(() => db.collection('users').doc(user.uid).get());
    if (adminSnap == null && userSnap == null) {
      return const AccountResolution(
        reason: 'تعذر التحقق من الصلاحيات — تحقق من الاتصال بالإنترنت',
      );
    }
    final adminData = adminSnap != null && adminSnap.exists
        ? (adminSnap.data() ?? const <String, dynamic>{})
        : const <String, dynamic>{};
    final userData = userSnap != null && userSnap.exists
        ? (userSnap.data() ?? const <String, dynamic>{})
        : const <String, dynamic>{};

    final adminRole = asText(adminData['role']).trim();
    final userRole = asText(userData['role']).trim();
    final isDelivery = adminRole == 'delivery_mgr' || userRole == 'delivery_mgr';
    final isFood = adminRole == 'food_mgr' || userRole == 'food_mgr';
    final isSuper = adminRole == 'super_admin' ||
        adminRole == 'superadmin' ||
        userRole == 'super_admin' ||
        userRole == 'superadmin';
    final roleLabel = isSuper
        ? 'super_admin'
        : isFood
            ? 'food_mgr'
            : isDelivery
                ? 'delivery_mgr'
                : (adminRole.isNotEmpty ? adminRole : userRole);

    if (!isDelivery && !isFood && !isSuper) {
      final reason = roleLabel.isEmpty
          ? 'هذا الحساب ليس حساب إدارة توصيل.'
          : 'هذا الحساب ($roleLabel) ليس حساب إدارة توصيل. التطبيق مخصص للمدير العام (super_admin) أو مدير شيزن فود (food_mgr) أو مدير التوصيل (delivery_mgr) فقط.';
      return AccountResolution(role: roleLabel, reason: reason);
    }

    var name = asText(userData['name']).trim();
    if (name.isEmpty) name = asText(userData['displayName']).trim();
    if (name.isEmpty) name = asText(adminData['name']).trim();
    if (name.isEmpty) name = asText(adminData['displayName']).trim();
    if (name.isEmpty) name = (user.displayName ?? '').trim();
    final email = (user.email ?? asText(userData['email'])).trim();
    if (name.isEmpty) name = email.isNotEmpty ? email : 'إدارة التوصيل';
    var phone = asText(userData['phone']).trim();
    if (phone.isEmpty) phone = asText(adminData['phone']).trim();

    return AccountResolution(
      role: roleLabel,
      profile: AccountProfile(
        uid: user.uid,
        email: email,
        name: name,
        role: roleLabel,
        phone: phone,
        isSuper: isSuper,
        isDeliveryMgr: isDelivery,
        isFoodMgr: isFood,
      ),
    );
  }

  // ───────────────────────── reading ─────────────────────────

  FoodBundle _bundleFrom(
    Map<String, dynamic>? foodRaw,
    Map<String, dynamic>? pickupRaw,
  ) {
    final pickup = pickupRaw ?? const <String, dynamic>{};
    return FoodBundle(
      data: FoodData.fromDoc(foodRaw),
      pickupRaw: pickup,
      cities: CityInfo.listFromPickup(pickup),
    );
  }

  Future<FoodBundle> load() async {
    final results = await Future.wait([
      foodRef.get(),
      pickupRef.get(),
    ]);
    return _bundleFrom(results[0].data(), results[1].data());
  }

  /// بثّ مباشر للبيانات. على ويندوز نستخدم الاستقصاء الدوري لأن قنوات
  /// الأحداث (EventChannels) معطّلة في Firebase (انظر firebase_bootstrap).
  Stream<FoodBundle> watch() {
    if (FirebaseBootstrap.noEventChannels) return _pollBundles();
    return _liveBundles();
  }

  Stream<FoodBundle> _pollBundles() async* {
    try {
      yield await load();
    } catch (_) {
      // أول قراءة قد تفشل مؤقتاً — نكمل الاستقصاء.
    }
    await for (final _ in Stream<void>.periodic(pollInterval)) {
      try {
        yield await load();
      } catch (_) {
        // تجاهل أخطاء القراءة المؤقتة أثناء الاستقصاء.
      }
    }
  }

  Stream<FoodBundle> _liveBundles() {
    late StreamController<FoodBundle> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? foodSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? pickupSub;
    Map<String, dynamic>? foodRaw;
    Map<String, dynamic>? pickupRaw;
    var hasFood = false;
    var hasPickup = false;

    void emit() {
      if (controller.isClosed) return;
      if (!hasFood || !hasPickup) return;
      controller.add(_bundleFrom(foodRaw, pickupRaw));
    }

    controller = StreamController<FoodBundle>(
      onListen: () {
        foodSub = foodRef.snapshots().listen(
          (snap) {
            foodRaw = snap.data();
            hasFood = true;
            emit();
          },
          onError: (Object e) {
            if (!controller.isClosed) controller.addError(e);
          },
        );
        pickupSub = pickupRef.snapshots().listen(
          (snap) {
            pickupRaw = snap.data();
            hasPickup = true;
            emit();
          },
          onError: (Object e) {
            if (!controller.isClosed) controller.addError(e);
          },
        );
      },
      onCancel: () async {
        await foodSub?.cancel();
        await pickupSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// قراءة المندوبين الحاليين (`delivery_mgr`) من `users` ثم دمج أي حساب في
  /// `admins` (قراءة admins مسموحة للسوبر أدمن فقط — تُتجاهل لغير السوبر).
  Future<List<ExistingDeliveryUser>> fetchExistingDeliveryUsers() async {
    final byUid = <String, ExistingDeliveryUser>{};

    final usersSnap = await _safe(
      () => db
          .collection('users')
          .where('role', isEqualTo: 'delivery_mgr')
          .limit(300)
          .get(),
    );
    if (usersSnap != null) {
      for (final doc in usersSnap.docs) {
        final m = doc.data();
        var name = asText(m['name']).trim();
        if (name.isEmpty) name = asText(m['displayName']).trim();
        final email = asText(m['email']).trim();
        final phone = asText(m['phone']).trim();
        byUid[doc.id] = ExistingDeliveryUser(
          uid: doc.id,
          name: name,
          email: email,
          phone: phone,
          source: 'users',
        );
      }
    }

    final adminsSnap = await _safe(
      () => db
          .collection('admins')
          .where('role', isEqualTo: 'delivery_mgr')
          .limit(300)
          .get(),
    );
    if (adminsSnap != null) {
      for (final doc in adminsSnap.docs) {
        final m = doc.data();
        final prev = byUid[doc.id];
        var name = prev?.name ?? '';
        if (name.isEmpty) name = asText(m['name']).trim();
        if (name.isEmpty) name = asText(m['displayName']).trim();
        final email = asText(m['email']).trim();
        final phone = asText(m['phone']).trim();
        byUid[doc.id] = ExistingDeliveryUser(
          uid: doc.id,
          name: name,
          email: email.isNotEmpty ? email : (prev?.email ?? ''),
          phone: phone.isNotEmpty ? phone : (prev?.phone ?? ''),
          source: prev != null ? 'users+admins' : 'admins',
        );
      }
    }

    final list = byUid.values.toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return list;
  }

  // ───────────────────────── mutation plumbing ─────────────────────────

  String _newId(String prefix) {
    final t = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = List.generate(5, (_) => chars[_rng.nextInt(chars.length)]).join();
    return '${prefix}_$t$r';
  }

  /// قراءة المستندين ثم تطبيق التعديل داخل `WriteBatch` (بدون
  /// `runTransaction` — معاملة Firestore الأصلية تُسقط تطبيق ويندوز لأن
  /// إضافة cloud_firestore تعيد ضبط إعدادات نسخة Firestore المشغّلة).
  Future<FoodActionResult> _run(
    Future<FoodActionResult> Function(
      _FoodDraft draft,
      WriteBatch batch,
      DocumentSnapshot<Map<String, dynamic>> pickupSnap,
    ) fn,
  ) async {
    try {
      Diag.trace('mut: read start');
      final results = await Future.wait<DocumentSnapshot<Map<String, dynamic>>>([
        foodRef.get(),
        pickupRef.get(),
      ]);
      final draft = _FoodDraft.fromData(FoodData.fromDoc(results[0].data()));
      final batch = db.batch();
      final result = await fn(draft, batch, results[1]);
      if (!result.isOk) {
        Diag.trace('mut: aborted ${result.error}');
        return result;
      }
      Diag.trace('mut: commit start drivers=${draft.drivers.length}');
      await batch.commit();
      Diag.trace('mut: commit ok');
      return result;
    } catch (e) {
      Diag.trace('mut: error $e');
      return FoodActionResult.fail(friendlyError(e));
    }
  }

  /// يضيف سجل النشاط داخل المستند ثم يكتب المستند + `activity_log` معاً.
  void _commit(
    WriteBatch batch,
    _FoodDraft draft,
    AccountProfile actor, {
    required String action,
    required String summary,
    required Map<String, dynamic> details,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entry = DeliveryLogEntry(
      id: _newId('log'),
      action: action,
      summary: summary,
      actorName: actor.name,
      actorRole: actor.role,
      at: nowMs,
    );
    draft.log.insert(0, entry);
    if (draft.log.length > maxLogEntries) {
      draft.log.removeRange(maxLogEntries, draft.log.length);
    }

    // بدون merge: استبدال المستند كاملاً حتى تُحذف فعلياً مفاتيح
    // `assignments` للمناطق التي لم يعد فيها سواقون (merge لا يحذف
    // المفاتيح المتداخلة داخل الخرائط).
    batch.set(
      foodRef,
      <String, dynamic>{
        'schema': 1,
        'drivers': draft.drivers.map((d) => d.toMap()).toList(),
        'assignments': <String, dynamic>{
          for (final e in draft.assignments.entries)
            if (e.value.isNotEmpty)
              e.key: e.value.map((a) => a.toMap()).toList(),
        },
        'storeAssignments': <String, dynamic>{
          for (final e in draft.storeAssignments.entries)
            if (e.value.isNotEmpty)
              e.key: e.value.map((a) => a.toMap()).toList(),
        },
        'storeFees': <String, dynamic>{
          for (final e in draft.storeFees.entries) e.key: e.value,
        },
        'log': draft.log.map((e) => e.toMap()).toList(),
        'updatedAtMs': nowMs,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedByName': actor.name,
        'updatedByRole': actor.role,
        'updatedByUid': actor.uid,
      },
    );

    batch.set(
      db.collection('activity_log').doc(),
      <String, dynamic>{
        'type': 'food_delivery',
        'action': action,
        'actorUid': actor.uid,
        'actorRole': actor.role,
        'actorName': actor.name,
        'summary': summary,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'tsMs': nowMs,
      },
    );
  }

  // ───────────────────────── drivers ─────────────────────────

  Future<FoodActionResult> addDriver(
    AccountProfile actor, {
    required String name,
    required String phone,
    String vehicle = '',
    String plate = '',
    String notes = '',
  }) {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanVehicle = vehicle.trim();
    final cleanPlate = plate.trim();
    final cleanNotes = notes.trim();

    if (cleanName.length < 2) {
      return Future.value(FoodActionResult.fail('أدخل اسم السواق (حرفان على الأقل)'));
    }
    final pk = phoneKey(cleanPhone);
    if (pk.length < 7) {
      return Future.value(FoodActionResult.fail('أدخل رقم هاتف صحيحاً للسواق'));
    }

    return _run((draft, batch, _pickup) async {
      final dup = draft.drivers.any((d) => phoneKey(d.phone) == pk && pk.isNotEmpty);
      if (dup) {
        return FoodActionResult.fail('يوجد سواق مسجّل بنفس رقم الهاتف ($cleanPhone)');
      }
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final driver = DriverRecord(
        id: _newId('drv'),
        name: cleanName,
        phone: cleanPhone,
        vehicle: cleanVehicle,
        plate: cleanPlate,
        notes: cleanNotes,
        active: true,
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      draft.drivers.add(driver);
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driverAdded,
        summary: 'إضافة السواق «$cleanName»',
        details: <String, dynamic>{
          'driverId': driver.id,
          'name': cleanName,
          'phone': cleanPhone,
          'vehicle': cleanVehicle,
          'plate': cleanPlate,
        },
      );
      return FoodActionResult.ok(message: 'تمت إضافة السواق «$cleanName»');
    });
  }

  Future<FoodActionResult> updateDriver(
    AccountProfile actor, {
    required String driverId,
    required String name,
    required String phone,
    String vehicle = '',
    String plate = '',
    String notes = '',
  }) {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanVehicle = vehicle.trim();
    final cleanPlate = plate.trim();
    final cleanNotes = notes.trim();

    if (cleanName.length < 2) {
      return Future.value(FoodActionResult.fail('أدخل اسم السواق (حرفان على الأقل)'));
    }
    final pk = phoneKey(cleanPhone);
    if (pk.length < 7) {
      return Future.value(FoodActionResult.fail('أدخل رقم هاتف صحيحاً للسواق'));
    }

    return _run((draft, batch, _pickup) async {
      final idx = draft.drivers.indexWhere((d) => d.id == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('السواق غير موجود — ربما حُذف من جهاز آخر');
      }
      final dup = draft.drivers.any(
        (d) => d.id != driverId && phoneKey(d.phone) == pk && pk.isNotEmpty,
      );
      if (dup) {
        return FoodActionResult.fail('يوجد سواق آخر مسجّل بنفس رقم الهاتف ($cleanPhone)');
      }
      final prev = draft.drivers[idx];
      final updated = prev.copyWith(
        name: cleanName,
        phone: cleanPhone,
        vehicle: cleanVehicle,
        plate: cleanPlate,
        notes: cleanNotes,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      draft.drivers[idx] = updated;
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driverUpdated,
        summary: 'تعديل بيانات السواق «$cleanName»',
        details: <String, dynamic>{
          'driverId': driverId,
          'name': cleanName,
          'phone': cleanPhone,
          'vehicle': cleanVehicle,
          'plate': cleanPlate,
          'before': <String, dynamic>{
            'name': prev.name,
            'phone': prev.phone,
            'vehicle': prev.vehicle,
            'plate': prev.plate,
          },
        },
      );
      return FoodActionResult.ok(message: 'تم تحديث بيانات السواق «$cleanName»');
    });
  }

  Future<FoodActionResult> setDriverActive(
    AccountProfile actor,
    String driverId,
    bool active,
  ) {
    return _run((draft, batch, _pickup) async {
      final idx = draft.drivers.indexWhere((d) => d.id == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('السواق غير موجود — ربما حُذف من جهاز آخر');
      }
      final prev = draft.drivers[idx];
      if (prev.active == active) {
        return FoodActionResult.ok(message: active ? 'السواق نشط بالفعل' : 'السواق موقوف بالفعل');
      }
      draft.drivers[idx] = prev.copyWith(
        active: active,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      _commit(
        batch,
        draft,
        actor,
        action: active ? FoodActions.driverActivated : FoodActions.driverDeactivated,
        summary: active
            ? 'تفعيل السواق «${prev.name}»'
            : 'إيقاف السواق «${prev.name}»',
        details: <String, dynamic>{
          'driverId': driverId,
          'name': prev.name,
          'active': active,
        },
      );
      return FoodActionResult.ok(
        message: active
            ? 'تم تفعيل السواق «${prev.name}»'
            : 'تم إيقاف السواق «${prev.name}»',
      );
    });
  }

  Future<FoodActionResult> deleteDriver(AccountProfile actor, String driverId) {
    return _run((draft, batch, _pickup) async {
      final idx = draft.drivers.indexWhere((d) => d.id == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('السواق غير موجود — ربما حُذف من جهاز آخر');
      }
      final prev = draft.drivers.removeAt(idx);
      final removedCities = <String>[];
      final cities = draft.assignments.keys.toList();
      for (final city in cities) {
        final list = draft.assignments[city]!;
        final before = list.length;
        list.removeWhere((a) => a.driverId == driverId);
        if (list.length != before) removedCities.add(city);
        if (list.isEmpty) draft.assignments.remove(city);
      }
      final storeKeys = draft.storeAssignments.keys.toList();
      for (final key in storeKeys) {
        final list = draft.storeAssignments[key]!;
        final before = list.length;
        list.removeWhere((a) => a.driverId == driverId);
        if (list.length != before) {
          final p = FoodStoreKey.parse(key);
          final label = p.storeId.isEmpty ? p.city : '${p.city} / ${p.storeId}';
          if (!removedCities.contains(label)) removedCities.add(label);
        }
        if (list.isEmpty) draft.storeAssignments.remove(key);
      }
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driverDeleted,
        summary: removedCities.isEmpty
            ? 'حذف السواق «${prev.name}»'
            : 'حذف السواق «${prev.name}» وإزالته من ${removedCities.length} منطقة',
        details: <String, dynamic>{
          'driverId': driverId,
          'name': prev.name,
          'phone': prev.phone,
          'removedFromCities': removedCities,
        },
      );
      return FoodActionResult.ok(
        message: removedCities.isEmpty
            ? 'تم حذف السواق «${prev.name}»'
            : 'تم حذف السواق «${prev.name}» وإزالته من ${removedCities.length} منطقة',
      );
    });
  }

  /// استيراد المندوبين المحددين إلى قائمة سواقين شيزن فود (مع منع التكرار
  /// عبر `sourceUid` أو رقم الهاتف).
  Future<FoodActionResult> importDrivers(
    AccountProfile actor,
    List<ExistingDeliveryUser> candidates,
  ) {
    if (candidates.isEmpty) {
      return Future.value(FoodActionResult.fail('اختر مندوباً واحداً على الأقل للاستيراد'));
    }
    return _run((draft, batch, _pickup) async {
      final knownUids = draft.drivers
          .map((d) => d.sourceUid.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
      final knownPhones = draft.drivers
          .map((d) => phoneKey(d.phone))
          .where((s) => s.isNotEmpty)
          .toSet();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final added = <String>[];
      final skipped = <String>[];
      for (final c in candidates) {
        final pk = phoneKey(c.phone);
        final dupUid = c.uid.isNotEmpty && knownUids.contains(c.uid);
        final dupPhone = pk.isNotEmpty && knownPhones.contains(pk);
        if (dupUid || dupPhone) {
          skipped.add(c.displayName);
          continue;
        }
        final d = DriverRecord(
          id: _newId('drv'),
          name: c.displayName,
          phone: c.phone.trim(),
          email: c.email.trim(),
          sourceUid: c.uid,
          notes: 'مستورد من مندوبي التوصيل الحاليين (delivery_mgr)',
          active: true,
          createdAt: nowMs,
          updatedAt: nowMs,
        );
        draft.drivers.add(d);
        added.add(c.displayName);
        if (c.uid.isNotEmpty) knownUids.add(c.uid);
        if (pk.isNotEmpty) knownPhones.add(pk);
      }
      if (added.isEmpty) {
        return FoodActionResult.fail('كل المندوبين المحددين موجودون مسبقاً في قائمة السواقين');
      }
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driversImported,
        summary: 'استيراد ${added.length} مندوب توصيل من الحسابات الحالية'
            '${skipped.isEmpty ? '' : ' (تخطّي ${skipped.length} موجودين)'}',
        details: <String, dynamic>{
          'added': added,
          'skipped': skipped,
        },
      );
      return FoodActionResult.ok(
        message: skipped.isEmpty
            ? 'تم استيراد ${added.length} مندوب'
            : 'تم استيراد ${added.length} مندوب وتخطّي ${skipped.length} موجودين مسبقاً',
      );
    });
  }

  // ───────────────────────── assignments ─────────────────────────

  Future<FoodActionResult> assignDriver(
    AccountProfile actor, {
    required String city,
    required String driverId,
    required double amount,
  }) {
    final cleanCity = city.trim();
    if (cleanCity.isEmpty) {
      return Future.value(FoodActionResult.fail('اختر المدينة أولاً'));
    }
    final amt = amount < 0 ? 0.0 : amount;
    return _run((draft, batch, _pickup) async {
      final driverIdx = draft.drivers.indexWhere((d) => d.id == driverId);
      if (driverIdx < 0) {
        return FoodActionResult.fail('السواق غير موجود — اختر سواقاً من القائمة');
      }
      final driver = draft.drivers[driverIdx];
      final list = draft.assignments.putIfAbsent(cleanCity, () => <Assignment>[]);
      if (list.any((a) => a.driverId == driverId)) {
        return FoodActionResult.fail(
          'السواق «${driver.name}» معيّن مسبقاً على منطقة «$cleanCity» — يمكنك تعديل المبلغ',
        );
      }
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      list.add(
        Assignment(
          driverId: driverId,
          amount: amt,
          assignedAt: nowMs,
          updatedAt: nowMs,
          assignedByName: actor.name,
        ),
      );
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driverAssigned,
        summary: 'تعيين السواق «${driver.name}» على منطقة «$cleanCity» بمبلغ ${formatMoney(amt)}',
        details: <String, dynamic>{
          'city': cleanCity,
          'driverId': driverId,
          'driverName': driver.name,
          'amount': amt,
          'driverActive': driver.active,
        },
      );
      return FoodActionResult.ok(
        message: 'تم تعيين «${driver.name}» على منطقة «$cleanCity» بمبلغ ${formatMoney(amt)}',
      );
    });
  }

  Future<FoodActionResult> updateAssignmentAmount(
    AccountProfile actor, {
    required String city,
    required String driverId,
    required double amount,
  }) {
    final cleanCity = city.trim();
    final amt = amount < 0 ? 0.0 : amount;
    return _run((draft, batch, _pickup) async {
      final list = draft.assignments[cleanCity];
      if (list == null) {
        return FoodActionResult.fail('لا يوجد تعيينات على منطقة «$cleanCity»');
      }
      final idx = list.indexWhere((a) => a.driverId == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('التعيين غير موجود — ربما أُزيل من جهاز آخر');
      }
      final prev = list[idx];
      final driverName = _nameOfDriver(draft, driverId);
      if ((prev.amount - amt).abs() < 0.005) {
        return FoodActionResult.fail('المبلغ لم يتغير');
      }
      list[idx] = prev.copyWith(
        amount: amt,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.assignmentUpdated,
        summary:
            'تعديل مبلغ توصيل السواق «$driverName» في «$cleanCity» من ${formatMoney(prev.amount)} إلى ${formatMoney(amt)}',
        details: <String, dynamic>{
          'city': cleanCity,
          'driverId': driverId,
          'driverName': driverName,
          'oldAmount': prev.amount,
          'newAmount': amt,
        },
      );
      return FoodActionResult.ok(
        message: 'تم تحديث مبلغ «$driverName» في «$cleanCity» إلى ${formatMoney(amt)}',
      );
    });
  }

  Future<FoodActionResult> removeAssignment(
    AccountProfile actor, {
    required String city,
    required String driverId,
  }) {
    final cleanCity = city.trim();
    return _run((draft, batch, _pickup) async {
      final list = draft.assignments[cleanCity];
      if (list == null) {
        return FoodActionResult.fail('لا يوجد تعيينات على منطقة «$cleanCity»');
      }
      final idx = list.indexWhere((a) => a.driverId == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('التعيين غير موجود — ربما أُزيل من جهاز آخر');
      }
      final driverName = _nameOfDriver(draft, driverId);
      final removed = list.removeAt(idx);
      if (list.isEmpty) draft.assignments.remove(cleanCity);
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.assignmentRemoved,
        summary: 'إزالة السواق «$driverName» من منطقة «$cleanCity»',
        details: <String, dynamic>{
          'city': cleanCity,
          'driverId': driverId,
          'driverName': driverName,
          'amount': removed.amount,
        },
      );
      return FoodActionResult.ok(message: 'تمت إزالة «$driverName» من منطقة «$cleanCity»');
    });
  }

  // ───────────────────────── store assignments (city + restaurant) ─────────────────────────

  Future<FoodActionResult> assignDriverToStore(
    AccountProfile actor, {
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
    required double amount,
    double? customerFee,
  }) {
    final cleanCity = city.trim();
    final cleanStoreId = storeId.trim();
    final cleanStoreName = storeName.trim();
    if (cleanCity.isEmpty) {
      return Future.value(FoodActionResult.fail('اختر المدينة أولاً'));
    }
    if (cleanStoreId.isEmpty) {
      return Future.value(FoodActionResult.fail('اختر المطعم أولاً'));
    }
    final amt = amount < 0 ? 0.0 : amount;
    final fee = customerFee == null ? null : (customerFee < 0 ? 0.0 : customerFee);
    return _run((draft, batch, _pickup) async {
      final driverIdx = draft.drivers.indexWhere((d) => d.id == driverId);
      if (driverIdx < 0) {
        return FoodActionResult.fail('السواق غير موجود — اختر سواقاً من القائمة');
      }
      final driver = draft.drivers[driverIdx];
      final key = FoodStoreKey.make(cleanCity, cleanStoreId);
      final list = draft.storeAssignments.putIfAbsent(key, () => <Assignment>[]);
      if (list.any((a) => a.driverId == driverId)) {
        return FoodActionResult.fail(
          'السواق «${driver.name}» معيّن مسبقاً على «$cleanStoreName» في «$cleanCity» — يمكنك تعديل المبلغ',
        );
      }
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      list.add(
        Assignment(
          driverId: driverId,
          amount: amt,
          city: cleanCity,
          storeId: cleanStoreId,
          storeName: cleanStoreName,
          assignedAt: nowMs,
          updatedAt: nowMs,
          assignedByName: actor.name,
        ),
      );
      if (fee != null) {
        draft.storeFees[key] = fee;
      }
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.driverAssigned,
        summary:
            'تعيين السواق «${driver.name}» على «$cleanStoreName» ($cleanCity) بمبلغ ${formatMoney(amt)}'
            '${fee == null ? '' : ' — سعر العميل ${formatMoney(fee)}'}',
        details: <String, dynamic>{
          'city': cleanCity,
          'storeId': cleanStoreId,
          'storeName': cleanStoreName,
          'driverId': driverId,
          'driverName': driver.name,
          'amount': amt,
          if (fee != null) 'customerFee': fee,
          'driverActive': driver.active,
        },
      );
      return FoodActionResult.ok(
        message:
            'تم تعيين «${driver.name}» على «$cleanStoreName» ($cleanCity) بمبلغ ${formatMoney(amt)}',
      );
    });
  }

  Future<FoodActionResult> updateStoreAssignmentAmount(
    AccountProfile actor, {
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
    required double amount,
  }) {
    final cleanCity = city.trim();
    final cleanStoreId = storeId.trim();
    final cleanStoreName = storeName.trim();
    final amt = amount < 0 ? 0.0 : amount;
    return _run((draft, batch, _pickup) async {
      final key = FoodStoreKey.make(cleanCity, cleanStoreId);
      final list = draft.storeAssignments[key];
      if (list == null) {
        return FoodActionResult.fail('لا يوجد تعيينات على «$cleanStoreName» في «$cleanCity»');
      }
      final idx = list.indexWhere((a) => a.driverId == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('التعيين غير موجود — ربما أُزيل من جهاز آخر');
      }
      final prev = list[idx];
      final driverName = _nameOfDriver(draft, driverId);
      if ((prev.amount - amt).abs() < 0.005) {
        return FoodActionResult.fail('المبلغ لم يتغير');
      }
      list[idx] = prev.copyWith(
        amount: amt,
        city: cleanCity,
        storeId: cleanStoreId,
        storeName: cleanStoreName,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.assignmentUpdated,
        summary:
            'تعديل مبلغ توصيل السواق «$driverName» في «$cleanStoreName» ($cleanCity) من ${formatMoney(prev.amount)} إلى ${formatMoney(amt)}',
        details: <String, dynamic>{
          'city': cleanCity,
          'storeId': cleanStoreId,
          'storeName': cleanStoreName,
          'driverId': driverId,
          'driverName': driverName,
          'oldAmount': prev.amount,
          'newAmount': amt,
        },
      );
      return FoodActionResult.ok(
        message: 'تم تحديث مبلغ «$driverName» في «$cleanStoreName» إلى ${formatMoney(amt)}',
      );
    });
  }

  Future<FoodActionResult> removeStoreAssignment(
    AccountProfile actor, {
    required String city,
    required String storeId,
    required String storeName,
    required String driverId,
  }) {
    final cleanCity = city.trim();
    final cleanStoreId = storeId.trim();
    final cleanStoreName = storeName.trim();
    return _run((draft, batch, _pickup) async {
      final key = FoodStoreKey.make(cleanCity, cleanStoreId);
      final list = draft.storeAssignments[key];
      if (list == null) {
        return FoodActionResult.fail('لا يوجد تعيينات على «$cleanStoreName» في «$cleanCity»');
      }
      final idx = list.indexWhere((a) => a.driverId == driverId);
      if (idx < 0) {
        return FoodActionResult.fail('التعيين غير موجود — ربما أُزيل من جهاز آخر');
      }
      final driverName = _nameOfDriver(draft, driverId);
      final removed = list.removeAt(idx);
      if (list.isEmpty) draft.storeAssignments.remove(key);
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.assignmentRemoved,
        summary: 'إزالة السواق «$driverName» من «$cleanStoreName» ($cleanCity)',
        details: <String, dynamic>{
          'city': cleanCity,
          'storeId': cleanStoreId,
          'storeName': cleanStoreName,
          'driverId': driverId,
          'driverName': driverName,
          'amount': removed.amount,
        },
      );
      return FoodActionResult.ok(
        message: 'تمت إزالة «$driverName» من «$cleanStoreName» ($cleanCity)',
      );
    });
  }

  Future<FoodActionResult> updateStoreFee(
    AccountProfile actor, {
    required String city,
    required String storeId,
    required String storeName,
    required double newFee,
  }) {
    final cleanCity = city.trim();
    final cleanStoreId = storeId.trim();
    final cleanStoreName = storeName.trim();
    final fee = newFee < 0 ? 0.0 : newFee;
    if (cleanCity.isEmpty || cleanStoreId.isEmpty) {
      return Future.value(FoodActionResult.fail('المدينة أو المطعم غير محدد'));
    }
    return _run((draft, batch, _pickup) async {
      final key = FoodStoreKey.make(cleanCity, cleanStoreId);
      final oldFee = draft.storeFees[key];
      if (oldFee != null && (oldFee - fee).abs() < 0.005) {
        return FoodActionResult.fail('سعر التوصيل لم يتغير');
      }
      draft.storeFees[key] = fee;
      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.storeFeeUpdated,
        summary:
            'تعديل سعر توصيل «$cleanStoreName» في «$cleanCity» للعميل من ${formatMoney(oldFee ?? 0)} إلى ${formatMoney(fee)}',
        details: <String, dynamic>{
          'city': cleanCity,
          'storeId': cleanStoreId,
          'storeName': cleanStoreName,
          'oldFee': oldFee ?? 0,
          'newFee': fee,
        },
      );
      return FoodActionResult.ok(
        message: 'تم تحديث سعر توصيل «$cleanStoreName» في «$cleanCity» إلى ${formatMoney(fee)}',
      );
    });
  }

  // ───────────────────────── city fee ─────────────────────────

  /// تحديث سعر توصيل شيزن فود للعميل في منطقة من مناطق عدن
  /// (`foodShippingFee` داخل `config/pickup_areas.aden`) مع الحفاظ على
  /// بقية الحقول، وتسجيل التغيير في سجل النشاط.
  Future<FoodActionResult> updateCityFee(
    AccountProfile actor, {
    required String city,
    required double newFee,
  }) {
    final cleanCity = city.trim();
    final fee = newFee < 0 ? 0.0 : newFee;
    if (cleanCity.isEmpty) {
      return Future.value(FoodActionResult.fail('المدينة غير محددة'));
    }
    return _run((draft, batch, pickupSnap) async {
      if (!pickupSnap.exists) {
        return FoodActionResult.fail('إعدادات مناطق التوصيل غير موجودة في قاعدة البيانات');
      }
      final raw = pickupSnap.data() ?? const <String, dynamic>{};
      final rawAden = raw['aden'];
      if (rawAden is! List) {
        return FoodActionResult.fail('قائمة مناطق عدن غير موجودة في إعدادات التوصيل');
      }
      var oldFee = 0.0;
      var found = false;
      final updatedAden = <dynamic>[];
      for (final item in rawAden) {
        if (item is Map) {
          final m = asStringMap(item);
          if (asText(m['name']).trim() == cleanCity) {
            oldFee = asNum(m['foodShippingFee']);
            found = true;
            final copy = Map<String, dynamic>.from(m);
            copy['foodShippingFee'] = (fee - fee.roundToDouble()).abs() < 0.005
                ? fee.round()
                : fee;
            updatedAden.add(copy);
            continue;
          }
          updatedAden.add(item);
        } else {
          updatedAden.add(item);
        }
      }
      if (!found) {
        return FoodActionResult.fail('المنطقة «$cleanCity» غير موجودة في قائمة مناطق عدن');
      }
      if ((oldFee - fee).abs() < 0.005) {
        return FoodActionResult.fail('سعر التوصيل لم يتغير');
      }

      batch.set(
        pickupRef,
        <String, dynamic>{
          'aden': updatedAden,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      _commit(
        batch,
        draft,
        actor,
        action: FoodActions.cityFeeUpdated,
        summary:
            'تعديل سعر توصيل منطقة «$cleanCity» للعميل من ${formatMoney(oldFee)} إلى ${formatMoney(fee)}',
        details: <String, dynamic>{
          'city': cleanCity,
          'oldFee': oldFee,
          'newFee': fee,
        },
      );
      return FoodActionResult.ok(
        message: 'تم تحديث سعر توصيل «$cleanCity» إلى ${formatMoney(fee)}',
      );
    });
  }

  // ───────────────────────── إدارة شيزن فود (للمدير العام) ─────────────────────────

  /// قراءة مستند إعدادات من `config/{docName}` (مثل `food_banners`،
  /// `food_restaurants`، `pickup_areas`). تُرجع خريطة فارغة إذا لم يوجد.
  Future<Map<String, dynamic>> fetchConfig(String docName) async {
    final snap = await db.collection('config').doc(docName).get();
    if (!snap.exists) return <String, dynamic>{};
    return Map<String, dynamic>.from(snap.data() ?? const <String, dynamic>{});
  }

  /// حفظ قائمة داخل `config/{docName}` بالحقل `list` مع دمج بقية الحقول.
  Future<String?> saveConfigList(
    String docName,
    List<Map<String, dynamic>> list,
  ) async {
    try {
      await db.collection('config').doc(docName).set(
        <String, dynamic>{
          'list': list,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return null;
    } catch (e) {
      return 'فشل حفظ البيانات: ${friendlyError(e)}';
    }
  }

  /// حفظ مناطق إقليم داخل `config/pickup_areas` (مثل `aden`) مع الحفاظ على
  /// بقية المناطق والحقول الأخرى.
  Future<String?> savePickupRegion(
    String region,
    List<Map<String, dynamic>> list,
  ) async {
    try {
      await db.collection('config').doc('pickup_areas').set(
        <String, dynamic>{
          region: list,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return null;
    } catch (e) {
      return 'فشل حفظ مناطق التسليم: ${friendlyError(e)}';
    }
  }

  // ───────────────────────── food orders ─────────────────────────

  Future<List<Map<String, dynamic>>> fetchFoodOrders({int limit = 120}) async {
    // طلبات شيزن فود: نجلب الأحدث ثم نرشّح محلياً (تجنب قيود الفهارس المركبة).
    final snap = await db.collection('orders').orderBy('createdAt', descending: true).limit(limit).get();
    final out = <Map<String, dynamic>>[];
    for (final doc in snap.docs) {
      final m = Map<String, dynamic>.from(doc.data());
      m['id'] = doc.id;
      final isFood = m['isFoodOrder'] == true || asText(m['orderScope']).trim() == 'food';
      if (!isFood) continue;
      out.add(m);
    }
    out.sort((a, b) => asMillis(b['createdAt']).compareTo(asMillis(a['createdAt'])));
    return out;
  }

  Stream<List<Map<String, dynamic>>> watchFoodOrders({int limit = 120}) {
    if (FirebaseBootstrap.noEventChannels) {
      return _pollFoodOrders(limit: limit);
    }
    return db.collection('orders').orderBy('createdAt', descending: true).limit(limit).snapshots().map((snap) {
      final out = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final m = Map<String, dynamic>.from(doc.data());
        m['id'] = doc.id;
        final isFood = m['isFoodOrder'] == true || asText(m['orderScope']).trim() == 'food';
        if (!isFood) continue;
      out.add(m);
      }
      out.sort((a, b) => asMillis(b['createdAt']).compareTo(asMillis(a['createdAt'])));
      return out;
    });
  }

  Stream<List<Map<String, dynamic>>> _pollFoodOrders({int limit = 120}) async* {
    try { yield await fetchFoodOrders(limit: limit); } catch (_) {}
    await for (final _ in Stream<void>.periodic(pollInterval)) {
      try { yield await fetchFoodOrders(limit: limit); } catch (_) {}
    }
  }

  Future<FoodActionResult> confirmFoodOrderPayment(AccountProfile actor, {required String orderId}) async {
    try {
      final ref = db.collection('orders').doc(orderId);
      final snap = await ref.get();
      if (!snap.exists) return FoodActionResult.fail('الطلب غير موجود');
      final data = asStringMap(snap.data());
      final isFood = data['isFoodOrder'] == true || asText(data['orderScope']).trim() == 'food';
      if (!isFood) return FoodActionResult.fail('هذا ليس طلب شيزن فود');
      final payment = asStringMap(data['payment']);
      final pStatus = asText(payment['status']).trim().toLowerCase();
      if (pStatus == 'verified' || pStatus == 'paid' || pStatus == 'confirmed') {
        return FoodActionResult.ok(message: 'الدفع مؤكد بالفعل');
      }
      final receipt = asText(payment['receiptUrl']).trim();
      final isCod = pStatus == 'cod';
      if (!isCod && receipt.isEmpty) return FoodActionResult.fail('لا يوجد سند دفع لهذا الطلب');
      await ref.update(<String, dynamic>{
        'payment.status': 'verified',
        'payment.verifiedBy': actor.uid,
        'payment.verifiedAt': FieldValue.serverTimestamp(),
        'payment.verifiedByName': actor.name,
        'status': 'payment_verified',
        'workflowStatus': 'payment_confirmed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return FoodActionResult.ok(message: 'تم تأكيد الدفع');
    } catch (e) {
      return FoodActionResult.fail(friendlyError(e));
    }
  }

  Future<FoodActionResult> confirmAndDispatchFoodOrder(
    AccountProfile actor, {
    required String orderId,
    required DriverRecord driver,
    required String storeName,
    required String city,
  }) async {
    try {
      final ref = db.collection('orders').doc(orderId);
      final snap = await ref.get();
      if (!snap.exists) return FoodActionResult.fail('الطلب غير موجود');
      final data = asStringMap(snap.data());
      final isFood = data['isFoodOrder'] == true || asText(data['orderScope']).trim() == 'food';
      if (!isFood) return FoodActionResult.fail('هذا ليس طلب شيزن فود');

      final payment = asStringMap(data['payment']);
      final pStatus = asText(payment['status']).trim().toLowerCase();
      final isCod = pStatus == 'cod';
      final isVerified = pStatus == 'verified' || pStatus == 'paid' || pStatus == 'confirmed';
      final receipt = asText(payment['receiptUrl']).trim();
      if (!isCod && !isVerified && receipt.isEmpty) {
        return FoodActionResult.fail('لا يوجد سند دفع. لا يمكن التأكيد قبل رفع/تأكيد السند.');
      }

      // تأكيد الأقسام (فود) حتى يظهر الطلب جاهزاً في تدفق التوصيل
      final catsRaw = data['categories'];
      final updates = <String, dynamic>{
        'status': 'preparing',
        'workflowStatus': 'preparing',
        'fulfillmentStage': 'preparing',
        'allCategoriesConfirmed': true,
        'deliveryMgrId': driver.sourceUid.isNotEmpty ? driver.sourceUid : driver.id,
        'deliveryMgrName': driver.name,
        'deliveryMgrPhone': driver.phone,
        'foodDispatch': <String, dynamic>{
          'driverId': driver.id,
          'driverSourceUid': driver.sourceUid,
          'driverName': driver.name,
          'driverPhone': driver.phone,
          'city': city,
          'storeName': storeName,
          'dispatchedAt': DateTime.now().millisecondsSinceEpoch,
          'dispatchedBy': actor.uid,
          'dispatchedByName': actor.name,
        },
        'foodDispatchAt': FieldValue.serverTimestamp(),
        'foodDispatchedBy': actor.uid,
        'foodDispatchedByName': actor.name,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (catsRaw is Map) {
        catsRaw.forEach((k, v) {
          updates['categories.$k.status'] = 'confirmed';
          updates['categoryStatus.$k'] = 'confirmed';
        });
      }
      if (!isCod && !isVerified) {
        updates['payment.status'] = 'verified';
        updates['payment.verifiedBy'] = actor.uid;
        updates['payment.verifiedAt'] = FieldValue.serverTimestamp();
        updates['payment.verifiedByName'] = actor.name;
        updates['payment.note'] = 'تم التأكيد من تطبيق شيزن فود';
      }

      await ref.update(updates);

      // إشعار السائق (إذا كان لديه حساب/uid)
      final driverUid = driver.sourceUid.trim();
      final customerName = asText(data['customerName'] ?? data['name']).trim();
      final address = asText(data['deliveryAddress'] ?? data['address']).trim();
      final area = asText(data['pickupArea'] ?? data['foodDeliveryArea']).trim();
      final mapUrl = asText(data['deliveryMapUrl'] ?? asStringMap(data['deliveryInfo'])['mapUrl']).trim();
      final total = asNum(data['total']);
      final body = 'طلب #${orderId.length > 8 ? orderId.substring(orderId.length - 8).toUpperCase() : orderId} — $storeName\nالعميل: $customerName\nالمنطقة: $area\nالعنوان: $address\nالإجمالي: ${formatMoney(total)}${mapUrl.isNotEmpty ? '\nالخريطة: $mapUrl' : ''}';
      if (driverUid.isNotEmpty) {
        await db.collection('notifications').add(<String, dynamic>{
          'userId': driverUid,
          'title': '🛵 طلب شيزن فود جديد',
          'body': body,
          'type': 'order',
          'event': 'food_order_assigned',
          'icon': '🛵',
          'read': false,
          'orderId': orderId,
          'mapUrl': mapUrl,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await db.collection('push_queue').add(<String, dynamic>{
          'userId': driverUid,
          'title': '🛵 طلب شيزن فود جديد',
          'body': body,
          'type': 'order',
          'status': 'pending',
          'data': <String, dynamic>{'orderId': orderId, 'event': 'food_order_assigned', 'mapUrl': mapUrl, 'deepLink': 'orders/$orderId'},
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return FoodActionResult.ok(message: 'تم تأكيد الطلب وإرساله للسائق${driverUid.isEmpty ? ' (بدون حساب دفع — سيتم التواصل يدوياً)' : ''}');
    } catch (e) {
      return FoodActionResult.fail(friendlyError(e));
    }
  }

  Future<FoodActionResult> markRestaurantNotified(AccountProfile actor, {required String orderId, required String storeName, required String message}) async {
    try {
      await db.collection('orders').doc(orderId).update(<String, dynamic>{
        'restaurantNotifiedAt': FieldValue.serverTimestamp(),
        'restaurantNotifyStatus': 'sent',
        'restaurantNotifyMessage': message,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return FoodActionResult.ok(message: 'تم تسجيل إشعار المطعم');
    } catch (e) {
      return FoodActionResult.fail(friendlyError(e));
    }
  }
}

String _nameOfDriver(_FoodDraft draft, String driverId) {
  for (final d in draft.drivers) {
    if (d.id == driverId) return d.name;
  }
  return 'السواق';
}

/// نسخة عمل قابلة للتعديل من محتوى `config/food_delivery` قبل الكتابة بـ`WriteBatch`.
class _FoodDraft {
  _FoodDraft({
    required this.drivers,
    required this.assignments,
    required this.storeAssignments,
    required this.storeFees,
    required this.log,
  });

  final List<DriverRecord> drivers;
  final Map<String, List<Assignment>> assignments;
  final Map<String, List<Assignment>> storeAssignments;
  final Map<String, double> storeFees;
  final List<DeliveryLogEntry> log;

  factory _FoodDraft.fromData(FoodData data) {
    return _FoodDraft(
      drivers: List<DriverRecord>.from(data.drivers),
      assignments: <String, List<Assignment>>{
        for (final e in data.assignments.entries)
          e.key: List<Assignment>.from(e.value),
      },
      storeAssignments: <String, List<Assignment>>{
        for (final e in data.storeAssignments.entries)
          e.key: List<Assignment>.from(e.value),
      },
      storeFees: Map<String, double>.from(data.storeFees),
      log: List<DeliveryLogEntry>.from(data.log),
    );
  }
}
