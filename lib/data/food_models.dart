import 'package:cloud_firestore/cloud_firestore.dart';

// ───────────────────────── helpers ─────────────────────────

String asText(dynamic v) {
  if (v == null) return '';
  if (v is String) return v;
  return v.toString();
}

double asNum(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  if (v is String) {
    return double.tryParse(v.trim().replaceAll(',', '')) ?? 0;
  }
  return 0;
}

int asIntVal(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v.trim()) ?? double.tryParse(v.trim())?.round() ?? 0;
  return 0;
}

int asMillis(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.round();
  if (v is Timestamp) return v.millisecondsSinceEpoch;
  if (v is DateTime) return v.millisecondsSinceEpoch;
  if (v is String) return DateTime.tryParse(v.trim())?.millisecondsSinceEpoch ?? 0;
  return 0;
}

/// تحويل أي Map<dynamic, dynamic> إلى Map<String, dynamic>.
Map<String, dynamic> asStringMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), val));
  }
  return const <String, dynamic>{};
}

/// مفاتيح الإجراءات المسجّلة في سجل النشاط.
abstract final class FoodActions {
  static const String driverAdded = 'driver_added';
  static const String driverUpdated = 'driver_updated';
  static const String driverDeleted = 'driver_deleted';
  static const String driverActivated = 'driver_activated';
  static const String driverDeactivated = 'driver_deactivated';
  static const String driversImported = 'drivers_imported';
  static const String driverAssigned = 'driver_assigned';
  static const String assignmentUpdated = 'assignment_updated';
  static const String assignmentRemoved = 'assignment_removed';
  static const String cityFeeUpdated = 'city_fee_updated';
}

/// أيقونة الإجراء في سجل النشاط.
String actionIcon(String action) {
  switch (action) {
    case FoodActions.driverAdded:
      return '➕';
    case FoodActions.driverUpdated:
      return '✏️';
    case FoodActions.driverDeleted:
      return '🗑️';
    case FoodActions.driverActivated:
      return '▶️';
    case FoodActions.driverDeactivated:
      return '⏸️';
    case FoodActions.driversImported:
      return '📥';
    case FoodActions.driverAssigned:
      return '📍';
    case FoodActions.assignmentUpdated:
      return '💵';
    case FoodActions.assignmentRemoved:
      return '➖';
    case FoodActions.cityFeeUpdated:
      return '🏷️';
    default:
      return '📝';
  }
}

/// لون الإجراء (tone) في سجل النشاط.
String actionTone(String action) {
  switch (action) {
    case FoodActions.driverAdded:
    case FoodActions.driverActivated:
      return 'green';
    case FoodActions.driverDeleted:
    case FoodActions.driverDeactivated:
      return 'red';
    case FoodActions.driverAssigned:
      return 'amber';
    case FoodActions.assignmentUpdated:
    case FoodActions.cityFeeUpdated:
      return 'blue';
    case FoodActions.driversImported:
      return 'teal';
    default:
      return 'violet';
  }
}

// ───────────────────────── account ─────────────────────────

class AccountProfile {
  const AccountProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isSuper,
    required this.isDeliveryMgr,
    required this.isFoodMgr,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool isSuper;
  final bool isDeliveryMgr;
  final bool isFoodMgr;

  String get roleLabel {
    if (isSuper) return 'المدير العام';
    if (isFoodMgr) return 'مدير شيزن فود';
    if (isDeliveryMgr) return 'مدير التوصيل';
    if (role.isEmpty) return 'مستخدم';
    return role;
  }
}

class AccountResolution {
  const AccountResolution({this.profile, this.reason, this.role});

  final AccountProfile? profile;
  final String? reason;
  final String? role;
}

// ───────────────────────── driver ─────────────────────────

class DriverRecord {
  const DriverRecord({
    required this.id,
    required this.name,
    required this.phone,
    this.vehicle = '',
    this.plate = '',
    this.notes = '',
    this.email = '',
    this.sourceUid = '',
    this.active = true,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  final String id;
  final String name;
  final String phone;
  final String vehicle;
  final String plate;
  final String notes;

  /// بريد الحساب المرتبط (للمندوبين المستوردين من delivery_mgr).
  final String email;

  /// uid حساب delivery_mgr الذي استُورد منه السواق (إن وُجد).
  final String sourceUid;
  final bool active;
  final int createdAt;
  final int updatedAt;

  bool get imported => sourceUid.isNotEmpty;

  factory DriverRecord.fromMap(Map<String, dynamic> map, {String id = ''}) {
    return DriverRecord(
      id: asText(map['id']).trim().isNotEmpty ? asText(map['id']).trim() : id,
      name: asText(map['name']).trim(),
      phone: asText(map['phone']).trim(),
      vehicle: asText(map['vehicle']).trim(),
      plate: asText(map['plate']).trim(),
      notes: asText(map['notes']).trim(),
      email: asText(map['email']).trim(),
      sourceUid: asText(map['sourceUid']).trim(),
      active: map['active'] is bool ? map['active'] as bool : true,
      createdAt: asMillis(map['createdAt']),
      updatedAt: asMillis(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'phone': phone,
      'vehicle': vehicle,
      'plate': plate,
      'notes': notes,
      'email': email,
      'sourceUid': sourceUid,
      'active': active,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  DriverRecord copyWith({
    String? id,
    String? name,
    String? phone,
    String? vehicle,
    String? plate,
    String? notes,
    String? email,
    String? sourceUid,
    bool? active,
    int? createdAt,
    int? updatedAt,
  }) {
    return DriverRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      vehicle: vehicle ?? this.vehicle,
      plate: plate ?? this.plate,
      notes: notes ?? this.notes,
      email: email ?? this.email,
      sourceUid: sourceUid ?? this.sourceUid,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// مندوب توصيل حالي (delivery_mgr) يمكن استيراده إلى قائمة سواقين شيزن فود.
class ExistingDeliveryUser {
  const ExistingDeliveryUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.alreadyExists = false,
    this.source = 'users',
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final bool alreadyExists;
  final String source;

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (email.trim().isNotEmpty) return email.trim();
    if (phone.trim().isNotEmpty) return phone.trim();
    return 'مندوب';
  }

  ExistingDeliveryUser copyWith({bool? alreadyExists}) {
    return ExistingDeliveryUser(
      uid: uid,
      name: name,
      email: email,
      phone: phone,
      alreadyExists: alreadyExists ?? this.alreadyExists,
      source: source,
    );
  }
}

// ───────────────────────── assignment ─────────────────────────

/// تعيين سواق على مدينة معيّنة مع مبلغ توصيل خاص به.
class Assignment {
  const Assignment({
    required this.driverId,
    required this.amount,
    this.assignedAt = 0,
    this.updatedAt = 0,
    this.assignedByName = '',
  });

  final String driverId;
  final double amount;
  final int assignedAt;
  final int updatedAt;
  final String assignedByName;

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      driverId: asText(map['driverId']).trim(),
      amount: asNum(map['amount']),
      assignedAt: asMillis(map['assignedAt']),
      updatedAt: asMillis(map['updatedAt']),
      assignedByName: asText(map['assignedByName']).trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'driverId': driverId,
      'amount': amount,
      'assignedAt': assignedAt,
      'updatedAt': updatedAt,
      'assignedByName': assignedByName,
    };
  }

  Assignment copyWith({
    String? driverId,
    double? amount,
    int? assignedAt,
    int? updatedAt,
    String? assignedByName,
  }) {
    return Assignment(
      driverId: driverId ?? this.driverId,
      amount: amount ?? this.amount,
      assignedAt: assignedAt ?? this.assignedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedByName: assignedByName ?? this.assignedByName,
    );
  }
}

// ───────────────────────── city ─────────────────────────

/// منطقة/مدينة توصيل من `config/pickup_areas` (مناطق عدن).
class CityInfo {
  const CityInfo({
    required this.name,
    required this.city,
    required this.icon,
    required this.fee,
    this.deliveryTime = '',
    this.index = 0,
  });

  final String name;
  final String city;
  final String icon;

  /// سعر توصيل شيزن فود للعميل لهذه المنطقة (`foodShippingFee`).
  final double fee;
  final String deliveryTime;
  final int index;

  static const CityInfo fallback = CityInfo(
    name: '',
    city: 'عدن',
    icon: '📍',
    fee: 0,
  );

  factory CityInfo.fromArea(Map<String, dynamic> map, int index) {
    final rawIcon = asText(map['icon']).trim();
    return CityInfo(
      name: asText(map['name']).trim(),
      city: asText(map['city']).trim(),
      icon: rawIcon.isEmpty ? '📍' : rawIcon,
      fee: asNum(map['foodShippingFee']),
      deliveryTime: asText(map['deliveryTime']).trim(),
      index: index,
    );
  }

  /// قراءة مناطق عدن من مستند `config/pickup_areas`.
  static List<CityInfo> listFromPickup(Map<String, dynamic>? raw) {
    if (raw == null) return const <CityInfo>[];
    final rawAden = raw['aden'];
    if (rawAden is! List) return const <CityInfo>[];
    final list = <CityInfo>[];
    for (final item in rawAden) {
      if (item is! Map) continue;
      final info = CityInfo.fromArea(asStringMap(item), list.length);
      if (info.name.isEmpty) continue;
      list.add(info);
    }
    return list;
  }
}

// ───────────────────────── activity log ─────────────────────────

class DeliveryLogEntry {
  const DeliveryLogEntry({
    required this.id,
    required this.action,
    required this.summary,
    required this.actorName,
    required this.actorRole,
    required this.at,
  });

  final String id;
  final String action;
  final String summary;
  final String actorName;
  final String actorRole;

  /// ميلي ثانية منذ epoch.
  final int at;

  DateTime? get atDate => at > 0 ? DateTime.fromMillisecondsSinceEpoch(at) : null;

  factory DeliveryLogEntry.fromMap(Map<String, dynamic> map) {
    return DeliveryLogEntry(
      id: asText(map['id']),
      action: asText(map['action']),
      summary: asText(map['summary']),
      actorName: asText(map['actorName']),
      actorRole: asText(map['actorRole']),
      at: asMillis(map['at']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'action': action,
      'summary': summary,
      'actorName': actorName,
      'actorRole': actorRole,
      'at': at,
    };
  }
}

// ───────────────────────── aggregated data ─────────────────────────

/// محتوى مستند `config/food_delivery`.
class FoodData {
  const FoodData({
    required this.drivers,
    required this.assignments,
    required this.log,
    this.updatedAtMs = 0,
    this.updatedByName = '',
    this.updatedByRole = '',
  });

  final List<DriverRecord> drivers;

  /// اسم المدينة → قائمة تعيينات السواقين عليها.
  final Map<String, List<Assignment>> assignments;

  /// سجل النشاط (الأحدث أولاً).
  final List<DeliveryLogEntry> log;
  final int updatedAtMs;
  final String updatedByName;
  final String updatedByRole;

  static const FoodData empty = FoodData(
    drivers: <DriverRecord>[],
    assignments: <String, List<Assignment>>{},
    log: <DeliveryLogEntry>[],
  );

  factory FoodData.fromDoc(Map<String, dynamic>? raw) {
    if (raw == null) return empty;

    final drivers = <DriverRecord>[];
    final rawDrivers = raw['drivers'];
    if (rawDrivers is List) {
      for (final item in rawDrivers) {
        if (item is! Map) continue;
        final d = DriverRecord.fromMap(asStringMap(item));
        if (d.id.isNotEmpty) drivers.add(d);
      }
    }

    final assignments = <String, List<Assignment>>{};
    final rawAssignments = raw['assignments'];
    if (rawAssignments is Map) {
      rawAssignments.forEach((key, value) {
        final city = key.toString().trim();
        if (city.isEmpty || value is! List) return;
        final list = <Assignment>[];
        for (final item in value) {
          if (item is! Map) continue;
          final a = Assignment.fromMap(asStringMap(item));
          if (a.driverId.isNotEmpty) list.add(a);
        }
        if (list.isNotEmpty) assignments[city] = list;
      });
    }

    final log = <DeliveryLogEntry>[];
    final rawLog = raw['log'];
    if (rawLog is List) {
      for (final item in rawLog) {
        if (item is! Map) continue;
        final e = DeliveryLogEntry.fromMap(asStringMap(item));
        if (e.summary.isNotEmpty || e.action.isNotEmpty) log.add(e);
      }
    }
    log.sort((a, b) => b.at.compareTo(a.at));

    return FoodData(
      drivers: drivers,
      assignments: assignments,
      log: log,
      updatedAtMs: asMillis(raw['updatedAtMs'] ?? raw['updatedAt']),
      updatedByName: asText(raw['updatedByName']).trim(),
      updatedByRole: asText(raw['updatedByRole']).trim(),
    );
  }

  List<Assignment> assignmentsFor(String cityName) {
    return assignments[cityName.trim()] ?? const <Assignment>[];
  }
}
