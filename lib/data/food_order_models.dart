import '../core/format.dart';

/// نموذج طلب شيزن فود (للوحة إدارة شيزن فود).
class FoodOrder {
  FoodOrder(this.id, this.raw);

  final String id;
  final Map<String, dynamic> raw;

  String get shortId {
    final v = id.trim();
    if (v.isEmpty) return '—';
    return v.length > 8 ? v.substring(v.length - 8).toUpperCase() : v.toUpperCase();
  }

  String get status => asText(raw['status']).trim().toLowerCase();
  String get workflowStatus => asText(raw['workflowStatus']).trim().toLowerCase();
  String get fulfillmentStage => asText(raw['fulfillmentStage']).trim().toLowerCase();

  bool get isCancelled => status == 'cancelled' || workflowStatus == 'cancelled';
  bool get isDelivered => status == 'delivered' || workflowStatus == 'delivered';

  Map<String, dynamic> get payment => asStringMap(raw['payment']);
  String get paymentStatus => asText(payment['status']).trim().toLowerCase();
  String get paymentMethod => asText(payment['method']).trim();
  String get receiptUrl => asText(payment['receiptUrl']).trim();
  bool get isCod => paymentStatus == 'cod' || paymentMethod.toLowerCase().contains('cod') || paymentMethod.contains('استلام');
  bool get isPaidVerified => const {'verified', 'paid', 'confirmed'}.contains(paymentStatus);
  bool get needsPaymentVerification => !isCod && !isPaidVerified && receiptUrl.isNotEmpty;

  String get customerName => asText(raw['customerName'] ?? raw['name']).trim();
  String get customerPhone => asText(raw['customerPhone'] ?? raw['phone']).trim();
  String get address => asText(raw['deliveryAddress'] ?? raw['address']).trim();
  String get city => asText(raw['city'] ?? asStringMap(raw['deliveryInfo'])['city']).trim();
  String get area => asText(raw['pickupArea'] ?? raw['foodDeliveryArea'] ?? asStringMap(raw['deliveryInfo'])['area']).trim();
  String get mapUrl => asText(raw['deliveryMapUrl'] ?? asStringMap(raw['deliveryInfo'])['mapUrl']).trim();

  double get total => asNum(raw['total']);
  double get deliveryFee => asNum(raw['deliveryFee'] ?? raw['foodDeliveryFee']);

  String get foodStoreId => asText(raw['foodStoreId']).trim();
  String get foodStoreName => asText(raw['foodStoreName'] ?? raw['merchantStoreName']).trim();

  String get deliveryMgrId => asText(raw['deliveryMgrId']).trim();
  String get deliveryMgrName => asText(raw['deliveryMgrName']).trim();
  String get deliveryMgrPhone => asText(raw['deliveryMgrPhone']).trim();

  bool get isDispatched => deliveryMgrId.isNotEmpty || asStringMap(raw['foodDispatch']).isNotEmpty;
  bool get restaurantNotified =>
      raw['restaurantNotifiedAt'] != null || asText(raw['restaurantNotifyStatus']).trim().isNotEmpty;

  int get createdAtMs => asMillis(raw['createdAt']);

  List<Map<String, dynamic>> get items {
    final out = <Map<String, dynamic>>[];
    void addList(dynamic v) {
      if (v is! List) return;
      for (final e in v) {
        if (e is Map) out.add(asStringMap(e));
      }
    }

    addList(raw['items']);
    // أحياناً تكون الأصناف داخل categories.<key>.items
    final cats = raw['categories'];
    if (out.isEmpty && cats is Map) {
      cats.forEach((_, v) {
        if (v is Map) addList(v['items']);
      });
    }
    return out;
  }

  int get itemCount {
    int n = 0;
    for (final it in items) {
      final q = asNum(it['qty']);
      n += q <= 0 ? 1 : q.round();
    }
    return n == 0 ? items.length : n;
  }

  String get stageLabel {
    if (isCancelled) return 'ملغي';
    if (isDelivered) return 'تم التسليم';
    if (restaurantNotified && isDispatched) return 'تم الإرسال للمطعم والسائق';
    if (isDispatched) return 'تم الإرسال للسائق';
    if (isPaidVerified) return 'الدفع مؤكد';
    if (needsPaymentVerification) return 'بانتظار تأكيد السند';
    if (isCod) return 'دفع عند الاستلام';
    if (workflowStatus == 'awaiting_verification') return 'بانتظار مراجعة الدفع';
    if (status == 'pending' || status.isEmpty) return 'طلب جديد';
    return 'قيد المعالجة';
  }

  /// لون دلالي بسيط للاستخدام في الواجهة.
  /// green/orange/red/blue/neutral
  String get stageTone {
    if (isCancelled) return 'red';
    if (isDelivered) return 'green';
    if (isDispatched) return 'green';
    if (isPaidVerified) return 'blue';
    if (needsPaymentVerification) return 'orange';
    return 'neutral';
  }
}
