import 'package:flutter/material.dart';

import '../../widgets/food_widgets.dart';
import 'food_hub_view.dart';

/// صفحة «شيزن فود» داخل تطبيق CHIZEN Food — إدارة بنرات الطعام، المتاجر
/// والأقسام، الوجبات والمنتجات، وأسعار توصيل عدن (للمدير العام فقط).
class FoodHubPage extends StatelessWidget {
  const FoodHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          PageHeader(
            title: 'شيزن فود',
            subtitle: 'بنرات الطعام، المتاجر والأقسام، الوجبات والمنتجات، وأسعار توصيل عدن',
            icon: '🍔',
          ),
          SizedBox(height: 14),
          FoodHubView(),
        ],
      ),
    );
  }
}
