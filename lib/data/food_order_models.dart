import 'food_models.dart';

class FoodOrder {
  FoodOrder(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get shortId => id.length > 8 ? id.substring(id.length - 8).toUpperCase() : id.toUpperCase();
  String get status => asText(data['status']).trim();
  String get workflowStatus => asText(data['workflowStatus']).trim();
  String get fulfillmentStage => asText(data['fulfillmentStage']).trim();
  String get customerName => asText(data['customerName'] ?? data['name']).trim();
  String get customerPhone => asText(data['phone'] ?? data['customerPhone']).trim();
  String get address => asText(data['deliveryAddress'] ?? data['address']).trim();
  String get area => asText(data['pickupArea'] ?? data['foodDeliveryArea'] ?? data['pickup']).trim();
  String get city => asText(data['pickupCity'] ?? '').trim();
  double get total => asNum(data['total']);
  double get deliveryFee => asNum(data['deliveryFee'] ?? data['foodShipping'] ?? data['foodDeliveryFee']);
  String get currency => asText(data['currency']).trim().isEmpty ? 'YER' : asText(data['currency']).trim();
  bool get isFoodOrder => data['isFoodOrder'] == true || asText(data['orderScope']).trim() == 'food';

  Map<String, dynamic> get payment => asStringMap(data['payment']);
  String get paymentStatus => asText(payment['status']).trim().toLowerCase();
  String get paymentMethod => asText(payment['method'] ?? payment['bankName']).trim();
  String get receiptUrl => asText(payment['receiptUrl'] ?? data['receiptUrl']).trim();
  double get paymentAmount => asNum(payment['amount']);
  String get paymentCurrency => asText(payment['currency']).trim().isEmpty ? currency : asText(payment['currency']).trim();
  bool get isCod => paymentStatus == 'cod' || paymentMethod.toLowerCase().contains('cod') || paymentMethod.contains('??? ????????');
  bool get isPaidVerified => paymentStatus == 'verified' || paymentStatus == 'paid' || paymentStatus == 'confirmed';
  bool get hasReceipt => receiptUrl.isNotEmpty;
  bool get needsPaymentVerification => !isCod && !isPaidVerified && hasReceipt;

  bool get allCategoriesConfirmed {
    final v = data['allCategoriesConfirmed'];
    if (v is bool) return v;
    final cats = data['categories'];
    if (cats is! Map) return false;
    for (final entry in cats.entries) {
      if (entry.value is! Map) continue;
      final m = asStringMap(entry.value);
      final st = asText(m['status']).trim().toLowerCase();
      if (st != 'confirmed' && st != 'ready' && st != 'approved') return false;
    }
    return cats.isNotEmpty;
  }

  String get foodStoreId {
    final direct = asText(data['foodStoreId']).trim();
    if (direct.isNotEmpty) return direct;
    for (final item in items) {
      final sid = asText(item['foodStoreId']).trim();
      if (sid.isNotEmpty) return sid;
    }
    return '';
  }

  String get foodStoreName {
    final direct = asText(data['foodStoreName'] ?? data['merchantStoreName']).trim();
    if (direct.isNotEmpty) return direct;
    for (final item in items) {
      final n = asText(item['merchantStoreName'] ?? item['foodStoreName']).trim();
      if (n.isNotEmpty) return n;
    }
    return '';
  }

  String get deliveryMgrId => asText(data['deliveryMgrId']).trim();
  String get deliveryMgrName => asText(data['deliveryMgrName']).trim();
  String get deliveryMgrPhone => asText(data['deliveryMgrPhone']).trim();

  double? get deliveryLat {
    final v = data['deliveryLat'] ?? asStringMap(data['deliveryInfo'])['lat'];
    if (v == null) return null;
    final n = asNum(v);
    return n == 0 && asText(v).trim().isEmpty ? null : n;
  }
  double? get deliveryLng {
    final v = data['deliveryLng'] ?? asStringMap(data['deliveryInfo'])['lng'];
    if (v == null) return null;
    final n = asNum(v);
    return n == 0 && asText(v).trim().isEmpty ? null : n;
  }
  String get mapUrl {
    final u = asText(data['deliveryMapUrl'] ?? asStringMap(data['deliveryInfo'])['mapUrl']).trim();
    if (u.isNotEmpty) return u;
    final lat = deliveryLat; final lng = deliveryLng;
    if (lat != null && lng != null && lat != 0 && lng != 0) {
      return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    }
    final q = address.isNotEmpty ? address : area;
    if (q.isEmpty) return '';
    return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}';
  }

  List<Map<String, dynamic>> get items {
    final raw = data['items'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.whereType<Map>().map((e) => asStringMap(e)).toList();
  }

  int get itemCount {
    var n = 0;
    for (final it in items) {
      final q = asNum(it['qty']);
      n += q <= 0 ? 1 : q.round();
    }
    return n == 0 ? items.length : n;
  }

  DateTime? get createdAt {
    final ms = asMillis(data['createdAt'] ?? data['timestamp']);
    return ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  bool get isDispatched => deliveryMgrId.isNotEmpty;
  bool get restaurantNotified => asMillis(data['restaurantNotifiedAt']) > 0 || asText(data['restaurantNotifyStatus']).trim() == 'sent';

  String get stageLabel {
    if (status == 'cancelled' || workflowStatus == 'cancelled') return '????';
    if (status == 'delivered' || workflowStatus == 'delivered') return '?? ???????';
    if (restaurantNotified && isDispatched) return '?? ??????? ?????? ???????';
    if (isDispatched) return '?? ??????? ??????';
    if (isPaidVerified && allCategoriesConfirmed) return '?? ???????';
    if (isPaidVerified) return '????? ????';
    if (hasReceipt) return '??????? ????? ?????';
    if (isCod) return '??? ??? ????????';
    return '??????? ????????';
  }

  String get stageTone {
    if (status == 'cancelled' || workflowStatus == 'cancelled') return 'red';
    if (status == 'delivered' || workflowStatus == 'delivered') return 'green';
    if (isDispatched) return 'teal';
    if (isPaidVerified) return 'blue';
    if (hasReceipt) return 'amber';
    return 'violet';
  }
}
