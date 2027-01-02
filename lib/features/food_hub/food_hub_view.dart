import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import 'food_hub_widgets.dart';

const String _kSecRestaurants = 'restaurants';
const String _kSecFastFood = 'fast_food';
const String _kSecCafes = 'cafes';
const String _kSecSupermarkets = 'supermarkets';
const String _kSecPharmacies = 'pharmacies';
const String _kSecHomeProjects = 'home_projects';
const String _kSecBakeries = 'bakeries';

/// كل أقسام «شيزن فود» بالترتيب المعتمد في تطبيق العميل.
const List<String> _kSections = [
  _kSecRestaurants,
  _kSecFastFood,
  _kSecCafes,
  _kSecSupermarkets,
  _kSecPharmacies,
  _kSecHomeProjects,
  _kSecBakeries,
];

const Map<String, String> _kSectionLabels = {
  _kSecRestaurants: 'المطاعم',
  _kSecFastFood: 'الوجبات السريعة',
  _kSecCafes: 'المقاهي والمشروبات',
  _kSecSupermarkets: 'السوبر ماركت',
  _kSecPharmacies: 'الصيدليات',
  _kSecHomeProjects: 'المشاريع المنزلية',
  _kSecBakeries: 'المخابز والحلويات',
};

const Map<String, String> _kSectionEmoji = {
  _kSecRestaurants: '🍽️',
  _kSecFastFood: '🍔',
  _kSecCafes: '☕',
  _kSecSupermarkets: '🛒',
  _kSecPharmacies: '💊',
  _kSecHomeProjects: '🏠',
  _kSecBakeries: '🥐',
};

const Map<String, Color> _kSectionColors = {
  _kSecRestaurants: Color(0xFFEC4899),
  _kSecFastFood: Color(0xFFFF6A00),
  _kSecCafes: Color(0xFFB45309),
  _kSecSupermarkets: Color(0xFF059669),
  _kSecPharmacies: Color(0xFF0284C7),
  _kSecHomeProjects: Color(0xFF7C3AED),
  _kSecBakeries: Color(0xFFD97706),
};

const List<Map<String, dynamic>> _kDefaultFoodBanners = [
  {
    'id': 'food_banner_1',
    'img':
        'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1200&q=80',
    'title': 'شيزن فود',
    'subtitle': 'مطاعم ومقاهي وسوبر ماركت وصيدليات ومشاريع منزلية ومخابز',
    'link': '',
    'order': 1,
    'active': true,
  },
  {
    'id': 'food_banner_2',
    'img':
        'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=1200&q=80',
    'title': 'برجر ووجبات سريعة',
    'subtitle': 'شبسات وألذ الوجبات السريعة تصلك ساخنة',
    'link': '',
    'order': 2,
    'active': true,
  },
  {
    'id': 'food_banner_3',
    'img':
        'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=1200&q=80',
    'title': 'بيتزا طازجة',
    'subtitle': 'من الفرن إلى بابك بسرعة',
    'link': '',
    'order': 3,
    'active': true,
  },
  {
    'id': 'food_banner_4',
    'img':
        'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1200&q=80',
    'title': 'مشاوي ووجبات شعبية',
    'subtitle': 'نكهات أصيلة من مطاعم عدن',
    'link': '',
    'order': 4,
    'active': true,
  },
];

const List<Map<String, dynamic>> _kDefaultFoodRestaurants = [
  {
    'id': 'altaweel',
    'name': 'الطويل',
    'description': 'مندي ومظبي ومشاوي يمنية على الأصول',
    'image':
        'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.8,
    'deliveryTime': '25–35 د',
    'section': _kSecRestaurants,
    'active': true,
    'order': 1,
  },
  {
    'id': 'almaraseem',
    'name': 'المراسيم',
    'description': 'وجبات ومشاوي وولائم للمناسبات',
    'image':
        'https://images.unsplash.com/photo-1552566626-52f8b828add9?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.6,
    'deliveryTime': '30–40 د',
    'section': _kSecRestaurants,
    'active': true,
    'order': 2,
  },
  {
    'id': 'shawa6et_aden',
    'name': 'شواطئ عدن',
    'description': 'مأكولات بحرية وسمك طازج وأطباق مشوية',
    'image':
        'https://images.unsplash.com/photo-1559339352-11d035aa65de?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.7,
    'deliveryTime': '30–45 د',
    'section': _kSecRestaurants,
    'active': true,
    'order': 3,
  },
  {
    'id': 'rowad_albrega',
    'name': 'رواد البريقة',
    'description': 'وجبات شعبية ومشاوي وطلبات العائلة',
    'image':
        'https://images.unsplash.com/photo-1514933651103-005eec06c04b?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — البريقة',
    'rating': 4.5,
    'deliveryTime': '25–40 د',
    'section': _kSecRestaurants,
    'active': true,
    'order': 4,
  },
  {
    'id': 'shabsat',
    'name': 'شبسات',
    'description': 'برجر وبطاطس ووجبات سريعة طازجة',
    'image':
        'https://images.unsplash.com/photo-1561758033-d89a9ad46330?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.6,
    'deliveryTime': '20–30 د',
    'section': _kSecFastFood,
    'active': true,
    'order': 1,
  },
  {
    'id': 'burger_time',
    'name': 'برجر تايم',
    'description': 'برجر لحم ودجاج مع الصوصات المميزة',
    'image':
        'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.5,
    'deliveryTime': '20–30 د',
    'section': _kSecFastFood,
    'active': true,
    'order': 2,
  },
  {
    'id': 'pizza_shawarma',
    'name': 'بيتزا وشاورما',
    'description': 'بيتزا ساخنة وشاورما دجاج ولحم',
    'image':
        'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن',
    'rating': 4.4,
    'deliveryTime': '25–35 د',
    'section': _kSecFastFood,
    'active': true,
    'order': 3,
  },
  {
    'id': 'cafe_almansoura',
    'name': 'كافيه المنصورة',
    'description': 'قهوة مختصة ومشروبات ساخنة وباردة وحلويات خفيفة',
    'image':
        'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.7,
    'deliveryTime': '20–30 د',
    'section': _kSecCafes,
    'active': true,
    'order': 1,
  },
  {
    'id': 'cafe_alkorneesh',
    'name': 'كافيه الكورنيش',
    'description': 'قهوة وعصائر طازجة وجلسات مطلة على البحر',
    'image':
        'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — التواهي',
    'rating': 4.6,
    'deliveryTime': '25–35 د',
    'section': _kSecCafes,
    'active': true,
    'order': 2,
  },
  {
    'id': 'qahwa_almualla',
    'name': 'قهوة المعلا',
    'description': 'قهوة مختصة وكولد برو ومشروبات منعشة',
    'image':
        'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المعلا',
    'rating': 4.5,
    'deliveryTime': '20–30 د',
    'section': _kSecCafes,
    'active': true,
    'order': 3,
  },
  {
    'id': 'cafe_crater',
    'name': 'كافيه كريتر',
    'description': 'قهوة تركية وكابتشينو وحلويات خفيفة',
    'image':
        'https://images.unsplash.com/photo-1445116572660-236099ec97a0?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — كريتر',
    'rating': 4.6,
    'deliveryTime': '25–35 د',
    'section': _kSecCafes,
    'active': true,
    'order': 4,
  },
  {
    'id': 'cafeteria_khormaksar',
    'name': 'كافتيريا خور مكر',
    'description': 'عصائر طبيعية وكوكتيلات فواكه وموهيتو',
    'image':
        'https://images.unsplash.com/photo-1544145945-f90425340c7e?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — خور مكر',
    'rating': 4.5,
    'deliveryTime': '15–25 د',
    'section': _kSecCafes,
    'active': true,
    'order': 5,
  },
  {
    'id': 'cafeteria_alburaika',
    'name': 'كافتيريا البريقة',
    'description': 'عصائر وسموذي ومثلجات منعشة',
    'image':
        'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — البريقة',
    'rating': 4.4,
    'deliveryTime': '20–35 د',
    'section': _kSecCafes,
    'active': true,
    'order': 6,
  },
  {
    'id': 'cafe_sheikh_othman',
    'name': 'كافيه الشيخ عثمان',
    'description': 'شاي عدني وقهوة ومشروبات ساخنة',
    'image':
        'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — الشيخ عثمان',
    'rating': 4.5,
    'deliveryTime': '20–30 د',
    'section': _kSecCafes,
    'active': true,
    'order': 7,
  },
  {
    'id': 'cafeteria_darsad',
    'name': 'كافتيريا دار سعد',
    'description': 'عصائر فريش ومشروبات باردة وساخنة',
    'image':
        'https://images.unsplash.com/photo-1600093463592-8e36ae95ef56?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — دار سعد',
    'rating': 4.4,
    'deliveryTime': '20–35 د',
    'section': _kSecCafes,
    'active': true,
    'order': 8,
  },
  {
    'id': 'supermarket_alkhudairi',
    'name': 'الخضيري',
    'description': 'سوبر ماركت — مواد غذائية ومعلبات ومنظفات',
    'image':
        'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.7,
    'deliveryTime': '30–45 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 1,
  },
  {
    'id': 'souq_almansoura',
    'name': 'سوق المنصورة المركزي',
    'description': 'مواد غذائية وألبان وأجبان ومخبوزات',
    'image':
        'https://images.unsplash.com/photo-1578916171728-46686eac8d58?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.6,
    'deliveryTime': '30–50 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 2,
  },
  {
    'id': 'supermarket_alnoor',
    'name': 'سوبر ماركت النور',
    'description': 'كل احتياجات البيت من مواد غذائية ومنظفات',
    'image':
        'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المعلا',
    'rating': 4.5,
    'deliveryTime': '30–45 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 3,
  },
  {
    'id': 'supermarket_almadina',
    'name': 'سوبر ماركت المدينة',
    'description': 'مواد غذائية طازجة ومعلبات ومشروبات',
    'image':
        'https://images.unsplash.com/photo-1534723452862-4c874018d66d?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — كريتر',
    'rating': 4.4,
    'deliveryTime': '30–45 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 4,
  },
  {
    'id': 'baqala_alamal',
    'name': 'بقالة الأمل',
    'description': 'بقالة حي — احتياجات يومية ومشروبات',
    'image':
        'https://images.unsplash.com/photo-1583258292688-d0213dc5a3a8?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — التواهي',
    'rating': 4.3,
    'deliveryTime': '20–35 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 5,
  },
  {
    'id': 'supermarket_alwafa',
    'name': 'سوبر ماركت الوفاء',
    'description': 'مواد غذائية ومنظفات وعناية شخصية',
    'image':
        'https://images.unsplash.com/photo-1601598851547-4302969d0614?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — البريقة',
    'rating': 4.4,
    'deliveryTime': '30–50 د',
    'section': _kSecSupermarkets,
    'active': true,
    'order': 6,
  },
  {
    'id': 'pharmacy_alhariri',
    'name': 'صيدلية الحريري',
    'description': 'أدوية ومستلزمات طبية ومنتجات عناية',
    'image':
        'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.8,
    'deliveryTime': '20–35 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 1,
  },
  {
    'id': 'pharmacy_alshifa',
    'name': 'صيدلية الشفاء',
    'description': 'أدوية موصوفة وفيتامينات ومستلزمات الأطفال',
    'image':
        'https://images.unsplash.com/photo-1576602976047-174e57a47881?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المعلا',
    'rating': 4.6,
    'deliveryTime': '20–35 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 2,
  },
  {
    'id': 'pharmacy_alnoor',
    'name': 'صيدلية النور',
    'description': 'أدوية وعناية بالبشرة ومستلزمات صحية',
    'image':
        'https://images.unsplash.com/photo-1585435557343-3b092031a831?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — كريتر',
    'rating': 4.5,
    'deliveryTime': '20–40 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 3,
  },
  {
    'id': 'pharmacy_alhayah',
    'name': 'صيدلية الحياة',
    'description': 'أدوية ومكملات غذائية ومستلزمات العناية',
    'image':
        'https://images.unsplash.com/photo-1631549916768-4119b2e5f926?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — خور مكر',
    'rating': 4.6,
    'deliveryTime': '20–35 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 4,
  },
  {
    'id': 'pharmacy_alsalam',
    'name': 'صيدلية السلام',
    'description': 'أدوية ومسكنات وفيتامينات',
    'image':
        'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — الشيخ عثمان',
    'rating': 4.5,
    'deliveryTime': '25–40 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 5,
  },
  {
    'id': 'pharmacy_alrahma',
    'name': 'صيدلية الرحمة',
    'description': 'أدوية ومستلزمات طبية وعناية شخصية',
    'image':
        'https://images.unsplash.com/photo-1584017911766-d451b3d0e843?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — دار سعد',
    'rating': 4.4,
    'deliveryTime': '25–45 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 6,
  },
  {
    'id': 'pharmacy_alburaika',
    'name': 'صيدلية البريقة',
    'description': 'أدوية ووصفات طبية ومنتجات صحة',
    'image':
        'https://images.unsplash.com/photo-1607619056574-7b8d3ee536b2?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — البريقة',
    'rating': 4.5,
    'deliveryTime': '25–45 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 7,
  },
  {
    'id': 'pharmacy_altawahi',
    'name': 'صيدلية التواهي',
    'description': 'أدوية ومستلزمات الأم والطفل',
    'image':
        'https://images.unsplash.com/photo-1471864190281-a93a3070b6de?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — التواهي',
    'rating': 4.5,
    'deliveryTime': '20–35 د',
    'section': _kSecPharmacies,
    'active': true,
    'order': 8,
  },
  {
    'id': 'home_kitchen_aden',
    'name': 'مطبخ بيتي عدن',
    'description': 'أكل بيتي طازج — سلتة وفحسة ومندي بيتي وطلبات العائلة',
    'image':
        'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.8,
    'deliveryTime': '30–45 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 1,
  },
  {
    'id': 'home_sweets_baytiya',
    'name': 'حلويات بيتية',
    'description': 'حلويات ومعجنات بيتية طازجة حسب الطلب',
    'image':
        'https://images.unsplash.com/photo-1517433670267-08bbd4be890f?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المعلا',
    'rating': 4.7,
    'deliveryTime': '30–45 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 2,
  },
  {
    'id': 'home_pastries_om_ahmad',
    'name': 'معجنات أم أحمد',
    'description': 'فطائر ومعجنات بيتية ساخنة',
    'image':
        'https://images.unsplash.com/photo-1509365465985-25d11c17e812?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — كريتر',
    'rating': 4.6,
    'deliveryTime': '25–40 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 3,
  },
  {
    'id': 'home_cake_bayti',
    'name': 'كيك بيتي عدن',
    'description': 'كيك وتورتات منزلية للمناسبات',
    'image':
        'https://images.unsplash.com/photo-1486427944299-d1955d23e34d?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — خور مكر',
    'rating': 4.7,
    'deliveryTime': '30–45 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 4,
  },
  {
    'id': 'home_juices_bayti',
    'name': 'عصائر بيتي الطازجة',
    'description': 'عصائر طبيعية وسموذي ومثلجات منزلية',
    'image':
        'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — الشيخ عثمان',
    'rating': 4.5,
    'deliveryTime': '20–35 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 5,
  },
  {
    'id': 'home_spices_baytiya',
    'name': 'بهارات ومخللات بيتية',
    'description': 'بهارات ومخللات وتمور منزلية',
    'image':
        'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — التواهي',
    'rating': 4.5,
    'deliveryTime': '25–40 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 6,
  },
  {
    'id': 'home_handmade_aden',
    'name': 'مشغولات يدوية منزلية',
    'description': 'كروشيه وتطريز وتوزيعات يدوية منزلية',
    'image':
        'https://images.unsplash.com/photo-1611085583191-a3b181a88401?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — دار سعد',
    'rating': 4.6,
    'deliveryTime': '30–50 د',
    'section': _kSecHomeProjects,
    'active': true,
    'order': 7,
  },
  {
    'id': 'bakery_aden',
    'name': 'مخبز وحلويات عدن',
    'description': 'خبز طازج ومعجنات وحلويات يومية',
    'image':
        'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المنصورة',
    'rating': 4.7,
    'deliveryTime': '20–35 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 1,
  },
  {
    'id': 'halawiyat_alrayyan',
    'name': 'حلويات الريان',
    'description': 'كنافة وبقلاوة وحلويات شرقية طازجة',
    'image':
        'https://images.unsplash.com/photo-1517433670267-08bbd4be890f?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — المعلا',
    'rating': 4.6,
    'deliveryTime': '25–40 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 2,
  },
  {
    'id': 'makhbaz_alfajr',
    'name': 'مخبز الفجر',
    'description': 'خبز ومعجنات فطائر ساخنة',
    'image':
        'https://images.unsplash.com/photo-1509365465985-25d11c17e812?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — كريتر',
    'rating': 4.5,
    'deliveryTime': '15–30 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 3,
  },
  {
    'id': 'halawiyat_alsham',
    'name': 'حلويات الشام',
    'description': 'حلويات شرقية وغربية وكيك للمناسبات',
    'image':
        'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — خور مكر',
    'rating': 4.6,
    'deliveryTime': '25–40 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 4,
  },
  {
    'id': 'makhbaz_alkhair',
    'name': 'مخبز الخير',
    'description': 'خبز أبيض وأسمر ومعجنات طازجة',
    'image':
        'https://images.unsplash.com/photo-1555507036-ab1f4038808a?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — الشيخ عثمان',
    'rating': 4.4,
    'deliveryTime': '20–35 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 5,
  },
  {
    'id': 'cake_boutique_aden',
    'name': 'كيك بوتيك عدن',
    'description': 'كيك وكب كيك وتصاميم للمناسبات',
    'image':
        'https://images.unsplash.com/photo-1486427944299-d1955d23e34d?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — التواهي',
    'rating': 4.7,
    'deliveryTime': '30–45 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 6,
  },
  {
    'id': 'makhbaz_alburaika',
    'name': 'مخبز البريقة',
    'description': 'خبز طازج وفطائر وحلويات خفيفة',
    'image':
        'https://images.unsplash.com/photo-1549931319-a545dcf3bc73?auto=format&fit=crop&w=800&q=80',
    'phone': '',
    'address': 'عدن — البريقة',
    'rating': 4.4,
    'deliveryTime': '20–35 د',
    'section': _kSecBakeries,
    'active': true,
    'order': 7,
  },
];

List<Map<String, dynamic>> _copyMaps(List<Map<String, dynamic>> src) =>
    src.map((e) => Map<String, dynamic>.from(e)).toList();

List<Map<String, dynamic>> _readConfigList(
  Map<String, dynamic> doc,
  List<String> keys,
) {
  for (final key in keys) {
    final raw = doc[key];
    if (raw is List) {
      final out = <Map<String, dynamic>>[];
      for (final item in raw) {
        if (item is Map) out.add(Map<String, dynamic>.from(item));
      }
      return out;
    }
  }
  return const <Map<String, dynamic>>[];
}

bool _activeOf(Map<String, dynamic> m) {
  final v = m['active'];
  if (v == null) return true;
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = v.toString().trim().toLowerCase();
  return !(s == 'false' || s == '0' || s == 'no' || s == 'مخفي' || s == 'لا');
}

String _bannerImgOf(Map<String, dynamic> m) {
  for (final k in const ['img', 'image', 'imgUrl', 'imageUrl']) {
    final v = asString(m[k]).trim();
    if (v.isNotEmpty) return v;
  }
  return '';
}

bool _bannerVisible(Map<String, dynamic> m) =>
    _activeOf(m) && _bannerImgOf(m).isNotEmpty;

String _sectionOf(Map<String, dynamic> m) {
  final s = asString(m['section'] ?? m['type']).trim().toLowerCase();
  if (s.isEmpty) return _kSecRestaurants;
  if (s == 'fast_food' ||
      s == 'fastfood' ||
      s == 'fast' ||
      s == 'fast-food' ||
      s == 'fast food' ||
      s.contains('سريع') ||
      s.contains('وجبات')) {
    return _kSecFastFood;
  }
  if (s == 'cafe' ||
      s == 'cafes' ||
      s == 'coffee' ||
      s == 'coffee_shop' ||
      s == 'coffeeshop' ||
      s == 'drinks' ||
      s == 'beverages' ||
      s == 'juice' ||
      s == 'juices' ||
      s == 'cafeteria' ||
      s == 'cafeterias' ||
      s.contains('مقاه') ||
      s.contains('مقه') ||
      s.contains('كافيه') ||
      s.contains('كافتيريا') ||
      s.contains('مشروب')) {
    return _kSecCafes;
  }
  if (s == 'supermarket' ||
      s == 'supermarkets' ||
      s == 'super_market' ||
      s == 'grocery' ||
      s == 'groceries' ||
      s == 'market' ||
      s == 'mini_market' ||
      s == 'baqala' ||
      s == 'hypermarket' ||
      s.contains('سوبر') ||
      s.contains('بقال')) {
    return _kSecSupermarkets;
  }
  if (s == 'pharmacy' ||
      s == 'pharmacies' ||
      s == 'drugstore' ||
      s == 'medical' ||
      s == 'health' ||
      s.contains('صيدلي')) {
    return _kSecPharmacies;
  }
  if (s == 'home_projects' ||
      s == 'home_project' ||
      s == 'homeprojects' ||
      s == 'home_business' ||
      s == 'home_businesses' ||
      s == 'home_kitchen' ||
      s == 'homemade' ||
      s == 'home_made' ||
      s == 'homebased' ||
      s == 'home_based' ||
      s.contains('منزلي') ||
      s.contains('بيتي') ||
      s.contains('مشاريع')) {
    return _kSecHomeProjects;
  }
  if (s == 'bakery' ||
      s == 'bakeries' ||
      s == 'bakery_sweets' ||
      s == 'sweets' ||
      s == 'sweet' ||
      s == 'dessert' ||
      s == 'desserts' ||
      s == 'pastry' ||
      s == 'patisserie' ||
      s == 'cake' ||
      s == 'cakes' ||
      s.contains('مخابز') ||
      s.contains('مخبز') ||
      s.contains('حلويات') ||
      s.contains('معجنات')) {
    return _kSecBakeries;
  }
  return _kSecRestaurants;
}

String _sectionLabel(String s) => _kSectionLabels[s] ?? 'المطاعم';

String _sectionEmoji(String s) => _kSectionEmoji[s] ?? '🍽️';

Color _sectionColor(String s) => _kSectionColors[s] ?? const Color(0xFFEC4899);

/// مفتاح تصنيف المنتج في مجموعة products المقابل لقسم شيزن فود.
/// يستخدمه تطبيق العميل (OrderCategorySpec) لعرض المنتج داخل قسمه الصحيح.
String _productCategoryForSection(String section) {
  switch (section) {
    case _kSecFastFood:
      return 'fast_food';
    case _kSecCafes:
      return 'cafes';
    case _kSecSupermarkets:
      return 'supermarket';
    case _kSecPharmacies:
      return 'pharmacies';
    case _kSecHomeProjects:
      return 'home_projects';
    case _kSecBakeries:
      return 'bakeries';
    default:
      return 'restaurants';
  }
}

String _normalizeStoreName(String raw) {
  var s = raw.trim().toLowerCase();
  s = s.replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
  s = s
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');
  s = s.replaceAll(RegExp(r'^(مطعم|مطاعم|محل|متجر)\s+'), '');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s;
}

bool _foodNamesMatch(String a, String b) {
  final na = _normalizeStoreName(a);
  final nb = _normalizeStoreName(b);
  if (na.isEmpty || nb.isEmpty) return false;
  if (na == nb) return true;
  if (na.length >= 3 && nb.contains(na)) return true;
  if (nb.length >= 3 && na.contains(nb)) return true;
  return false;
}

String _foodStoreNameOf(Map<String, dynamic> p) {
  final m = asString(p['merchantStoreName'] ?? p['storeName']).trim();
  if (m.isNotEmpty) return m;
  final s = asString(p['supplierName']).trim();
  if (s.isNotEmpty) return s;
  return 'منتجات شيزن';
}

/// هل ينتمي المنتج إلى متجر شيزن فود المحدد؟
/// الأولوية لمعرّف المتجر foodStoreId، ثم مطابقة اسم المتجر للمنتجات القديمة.
bool _foodProductBelongsTo(
  Map<String, dynamic> p,
  String storeId,
  String storeName,
) {
  final sid = asString(p['foodStoreId']).trim();
  if (sid.isNotEmpty) return sid == storeId;
  return _foodNamesMatch(storeName, _foodStoreNameOf(p));
}

/// قوائم افتراضية لكل قسم — تُستخدم لإضافة وجبات/منتجات لمتجر جديد أو فارغ
/// بضغطة واحدة من «إدارة شيزن فود»، ويمكن تعديل كل وجبة أو حذفها بعد الإضافة.
const Map<String, List<Map<String, dynamic>>> _kDefaultMenuTemplates = {
  _kSecRestaurants: [
    {
      'name': 'مندي لحم ضاني',
      'desc': 'أرز بسمتي وأرز شعبي مع لحم ضاني طازج على الطريقة الحضرمية',
      'price': 8500,
      'oldPrice': 9500,
      'image':
          'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كبسة دجاج',
      'desc': 'دجاج محمر مع أرز بسمتي بالبهارات اليمنية',
      'price': 5500,
      'image':
          'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'مظبي دجاج',
      'desc': 'نصف دجاجة مظبي مع أرز وسلطة حارة',
      'price': 6000,
      'image':
          'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'مشاوي مشكلة',
      'desc': 'أسياخ لحم ودجاج وكفتة مع الخبز والصوص',
      'price': 7000,
      'image':
          'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'سلطة فتوش',
      'desc': 'خضروات طازجة مقرمشة مع خبز محمص ودبس الرمان',
      'price': 1500,
      'image':
          'https://images.unsplash.com/photo-1540189549336-e6e99c3679fe?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecFastFood: [
    {
      'name': 'برجر دبل لحم',
      'desc': 'قطعتا لحم مشوي مع الجبن والخس والصوص الخاص',
      'price': 3500,
      'image':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'برجر دجاج مقرمش',
      'desc': 'صدر دجاج مقرمش مع المايونيز والخس والطماطم',
      'price': 3000,
      'image':
          'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'شاورما دجاج',
      'desc': 'شاورما دجاج طازجة مع الثومية والمخلل في خبز صاج',
      'price': 2500,
      'image':
          'https://images.unsplash.com/photo-1529006557810-274b9b2fc783?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'بيتزا مشكلة',
      'desc': 'بيتزا بالجبن والخضار والزيتون مع صوص الطماطم',
      'price': 5000,
      'image':
          'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'بطاطس مقلية',
      'desc': 'أصابع بطاطس ذهبية مقرمشة مع الصوص المفضل',
      'price': 1000,
      'image':
          'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'بروستد نصف دجاج',
      'desc': 'دجاج مقرمش بالخلطة السرية مع الخبز والصوصات',
      'price': 4000,
      'image':
          'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecCafes: [
    {
      'name': 'قهوة تركية',
      'desc': 'قهوة تركية غنية بالرغوة محضرة على الرمل',
      'price': 1200,
      'image':
          'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كابتشينو',
      'desc': 'إسبريسو مع حليب مبخر ورغوة ناعمة',
      'price': 1800,
      'image':
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'لاتيه مثلج',
      'desc': 'إسبريسو بارد مع الحليب والثلج',
      'price': 2000,
      'image':
          'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'عصير برتقال طازج',
      'desc': 'برتقال طبيعي 100% معصور عند الطلب',
      'price': 1500,
      'image':
          'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'موهيتو فراولة',
      'desc': 'مشروب منعش بالفراولة والنعنع والليمون',
      'price': 2000,
      'image':
          'https://images.unsplash.com/photo-1553530666-ba11a7da3888?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'شاي عدني',
      'desc': 'شاي عدني بالحليب والهيل والقرفة',
      'price': 800,
      'image':
          'https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecSupermarkets: [
    {
      'name': 'رز بسمتي 5 كجم',
      'desc': 'أرز بسمتي هندي فاخر طويل الحبة',
      'price': 9500,
      'oldPrice': 10500,
      'image':
          'https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'زيت دوار الشمس 1.5 لتر',
      'desc': 'زيت طهي نقي خفيف على المعدة',
      'price': 3500,
      'image':
          'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'حليب مجفف 900 جم',
      'desc': 'حليب كامل الدسم غني بالكالسيوم والحديد',
      'price': 5500,
      'image':
          'https://images.unsplash.com/photo-1550583724-b2692b85b150?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'سكر أبيض 2 كجم',
      'desc': 'سكر أبيض ناعم للاستخدام اليومي',
      'price': 2500,
      'image':
          'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'مياه معدنية 6 قوارير',
      'desc': 'مياه شرب نقية 1.5 لتر × 6',
      'price': 1200,
      'image':
          'https://images.unsplash.com/photo-1548839140-29a749e1cf4d?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'بيض طازج 30 حبة',
      'desc': 'بيض مزارع طازج غني بالبروتين',
      'price': 4500,
      'image':
          'https://images.unsplash.com/photo-1506976785307-8732e854ad03?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecPharmacies: [
    {
      'name': 'مسكن للألم وخافض للحرارة',
      'desc': 'أقراص لعلاج الصداع وآلام الجسم والحمى',
      'price': 1200,
      'image':
          'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'فيتامين سي 1000 ملغ',
      'desc': 'مكمل غذائي لدعم المناعة والوقاية من نزلات البرد',
      'price': 1800,
      'image':
          'https://images.unsplash.com/photo-1471864190281-a93a3070b6de?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'شراب للكحة والرشح',
      'desc': 'مهدئ للسعال ومساعد على التنفس الهادئ',
      'price': 1500,
      'image':
          'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'مطهر للجروح 250 مل',
      'desc': 'مطهر موضعي للجروح والخدوش',
      'price': 1000,
      'image':
          'https://images.unsplash.com/photo-1585435557343-3b092031a831?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'ضمادات جروح معقمة',
      'desc': 'مجموعة ضمادات لاصقة بأحجام مختلفة',
      'price': 600,
      'image':
          'https://images.unsplash.com/photo-1584017911766-d451b3d0e843?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'محلول معالجة الجفاف',
      'desc': 'أكياس أملاح لتعويض السوائل عند الإسهال أو الحمى',
      'price': 500,
      'image':
          'https://images.unsplash.com/photo-1631549916768-4119b2e5f926?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecHomeProjects: [
    {
      'name': 'وجبة مندي بيتي',
      'desc': 'أرز ولحم بلدي مطبوخ في البيت على نار هادئة',
      'price': 5000,
      'image':
          'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'حلويات بيتية مشكلة (كيلو)',
      'desc': 'تشكيلة حلويات منزلية طازجة بالعسل والمكسرات',
      'price': 4500,
      'image':
          'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'معجنات منزلية طازجة',
      'desc': 'فطائر ومعجنات محشوة بالجبن والزعتر واللحم',
      'price': 2500,
      'image':
          'https://images.unsplash.com/photo-1509365465985-25d11c17e812?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كيك بيتي بالشوكولاتة',
      'desc': 'كيك منزلي هش بطبقات شوكولاتة غنية',
      'price': 6000,
      'image':
          'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'عصير مانجو طازج',
      'desc': 'عصير مانجو طبيعي بدون إضافات',
      'price': 1500,
      'image':
          'https://images.unsplash.com/photo-1600271886742-f049cd451bba?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'بهارات ومخللات بيتية',
      'desc': 'خلطة بهارات منزلية ومخلل طازج',
      'price': 2000,
      'image':
          'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?auto=format&fit=crop&w=800&q=80',
    },
  ],
  _kSecBakeries: [
    {
      'name': 'خبز طازج (5 أرغفة)',
      'desc': 'خبز أبيض طازج من الفرن',
      'price': 500,
      'image':
          'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كرواسون بالزبدة',
      'desc': 'كرواسون فرنسي هش بطبقات الزبدة',
      'price': 800,
      'image':
          'https://images.unsplash.com/photo-1555507036-ab1f4038808a?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كيك إسفنجي',
      'desc': 'كيك مخبوز طازج مناسب مع الشاي',
      'price': 3500,
      'image':
          'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'دونات مشكلة (6 حبات)',
      'desc': 'دونات مزينة بالشوكولاتة والسكر الملون',
      'price': 2000,
      'image':
          'https://images.unsplash.com/photo-1551024506-0bccd828d307?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'حلى شرقي مشكل (كيلو)',
      'desc': 'بقلاوة وكنافة وحلى شرقية بالمكسرات',
      'price': 5000,
      'image':
          'https://images.unsplash.com/photo-1517433670267-08bbd4be890f?auto=format&fit=crop&w=800&q=80',
    },
    {
      'name': 'كب كيك (4 حبات)',
      'desc': 'كب كيك ناعم بكريمة الزبدة',
      'price': 2500,
      'image':
          'https://images.unsplash.com/photo-1563729784474-d77dbb933a9e?auto=format&fit=crop&w=800&q=80',
    },
  ],
};

class FoodHubView extends StatefulWidget {
  const FoodHubView({super.key});

  @override
  State<FoodHubView> createState() => _FoodHubViewState();
}

class _FoodHubViewState extends State<FoodHubView> {
  bool _loading = true;
  String? _error;
  int _tab = 0; // 0 = بنرات الطعام، 1 = المطاعم والأقسام، 2 = الوجبات والمنتجات، 3 = توصيل عدن
  String _sectionFilter = 'all';
  List<Map<String, dynamic>> _banners = [];
  List<Map<String, dynamic>> _restaurants = [];
  List<Map<String, dynamic>> _menuProducts = [];
  List<Map<String, dynamic>> _adenAreas = [];
  String? _menuStoreId;
  bool _bannersSaved = false;
  bool _restaurantsSaved = false;
  int _previewIndex = 0;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ctrl = FoodScope.read(context);
      final results = await Future.wait<dynamic>([
        ctrl.loadConfig('food_banners'),
        ctrl.loadConfig('food_restaurants'),
        ctrl.loadConfig('pickup_areas'),
        _fetchMenuProducts(),
      ]);
      final docs = results[0] as Map<String, dynamic>;
      final docs2 = results[1] as Map<String, dynamic>;
      final pickupDocs = results[2] as Map<String, dynamic>;
      final menuProducts = results[3] as List<Map<String, dynamic>>;
      final banners = _readConfigList(
        docs,
        const ['list', 'items', 'banners'],
      );
      final restaurants = _readConfigList(
        docs2,
        const ['list', 'restaurants', 'items'],
      );
      final adenAreas = _readConfigList(pickupDocs, const ['aden']);
      final nextBanners = banners.isEmpty
          ? _copyMaps(_kDefaultFoodBanners)
          : banners;
      final nextRestaurants = restaurants.isEmpty
          ? _copyMaps(_kDefaultFoodRestaurants)
          : restaurants;
      _sortBanners(nextBanners);
      _sortRestaurants(nextRestaurants);
      if (!mounted) return;
      setState(() {
        _banners = nextBanners;
        _restaurants = nextRestaurants;
        _adenAreas = adenAreas;
        _menuProducts = menuProducts;
        _bannersSaved = banners.isNotEmpty;
        _restaurantsSaved = restaurants.isNotEmpty;
        _previewIndex = 0;
        _loading = false;
      });
      _restartPreviewTimer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'فشل تحميل إعدادات شيزن فود: $e';
        _loading = false;
      });
    }
  }

  void _sortBanners(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      final byOrder = moreNum(a['order']).compareTo(moreNum(b['order']));
      if (byOrder != 0) return byOrder;
      return asString(a['title']).compareTo(asString(b['title']));
    });
  }

  void _sortRestaurants(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      final sa = _kSections.indexOf(_sectionOf(a));
      final sb = _kSections.indexOf(_sectionOf(b));
      if (sa != sb) return sa.compareTo(sb);
      final byOrder = moreNum(a['order']).compareTo(moreNum(b['order']));
      if (byOrder != 0) return byOrder;
      return asString(a['name']).compareTo(asString(b['name']));
    });
  }

  List<Map<String, dynamic>> _activeBanners() =>
      _banners.where(_bannerVisible).toList(growable: false);

  void _restartPreviewTimer() {
    _previewTimer?.cancel();
    _previewTimer = null;
    if (_activeBanners().length <= 1) return;
    _previewTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final count = _activeBanners().length;
      if (count <= 1) return;
      setState(() => _previewIndex = (_previewIndex + 1) % count);
    });
  }

  Future<String?> _saveBanners(List<Map<String, dynamic>> next) async {
    final sorted = _copyMaps(next);
    _sortBanners(sorted);
    final err = await FoodScope.read(context).saveConfigList(
      'food_banners',
      sorted,
    );
    if (err != null) return err;
    if (mounted) {
      final visible = sorted.where(_bannerVisible).length;
      setState(() {
        _banners = sorted;
        _bannersSaved = true;
        if (_previewIndex >= visible) _previewIndex = 0;
      });
      _restartPreviewTimer();
    }
    return null;
  }

  Future<String?> _saveRestaurants(List<Map<String, dynamic>> next) async {
    final sorted = _copyMaps(next);
    _sortRestaurants(sorted);
    final err = await FoodScope.read(context).saveConfigList(
      'food_restaurants',
      sorted,
    );
    if (err != null) return err;
    if (mounted) {
      setState(() {
        _restaurants = sorted;
        _restaurantsSaved = true;
      });
    }
    return null;
  }

  Future<void> _openBannerEditor([int? index]) async {
    final existing = index != null && index >= 0 && index < _banners.length
        ? _banners[index]
        : null;
    final nextOrder = _banners.isEmpty
        ? 1
        : _banners
                .map((e) => moreNum(e['order']))
                .reduce((a, b) => a > b ? a : b)
                .round() +
            1;
    final initial = existing ??
        <String, dynamic>{
          'img': '',
          'title': '',
          'subtitle': '',
          'link': '',
          'order': nextOrder,
          'active': true,
        };
    await showChzDialog(
      context,
      title: existing == null ? '➕ بانر طعام جديد' : '✏️ تعديل بانر الطعام',
      maxWidth: 560,
      child: _FoodBannerForm(
        initial: initial,
        isEdit: existing != null,
        onSave: (m) async {
          if (existing == null && _banners.length >= 4) {
            return 'الحد الأقصى 4 بنرات لهيدر شيزن فود — عدّل أو احذف بانراً أولاً';
          }
          final next = _copyMaps(_banners);
          if (existing != null && index != null && index < next.length) {
            next[index] = m;
          } else {
            next.add(m);
          }
          final err = await _saveBanners(next);
          if (err == null && mounted) {
            showChzSnack(context, '✅ تم حفظ بانرات شيزن فود');
          }
          return err;
        },
      ),
    );
  }

  Future<void> _deleteBanner(int index) async {
    if (index < 0 || index >= _banners.length) return;
    final b = _banners[index];
    final title = asString(b['title']).trim();
    final ok = await showConfirmDialog(
      context,
      title: 'حذف بانر الطعام',
      message: 'حذف "${title.isEmpty ? 'هذا البانر' : title}" نهائياً؟',
      confirmLabel: 'حذف',
      danger: true,
    );
    if (!ok || !mounted) return;
    final next = _copyMaps(_banners)..removeAt(index);
    final err = await _saveBanners(next);
    if (!mounted) return;
    if (err != null) {
      showChzSnack(context, '❌ $err', error: true);
      return;
    }
    showChzSnack(context, '✅ تم حذف البانر');
  }

  Future<void> _restoreDefaultBanners() async {
    final ok = await showConfirmDialog(
      context,
      title: 'استعادة بنرات الطعام الافتراضية',
      message:
          'سيتم استبدال البنرات الحالية بالبنرات الأربعة الافتراضية (صور طعام حية). هل تريد المتابعة؟',
      confirmLabel: 'استعادة',
    );
    if (!ok || !mounted) return;
    final err = await _saveBanners(_copyMaps(_kDefaultFoodBanners));
    if (!mounted) return;
    if (err != null) {
      showChzSnack(context, '❌ $err', error: true);
      return;
    }
    _restartPreviewTimer();
    showChzSnack(context, '✅ تمت استعادة البنرات الافتراضية');
  }

  Future<void> _openRestaurantEditor([int? index]) async {
    final existing =
        index != null && index >= 0 && index < _restaurants.length
            ? _restaurants[index]
            : null;
    final defaultSection = _sectionFilter != 'all' &&
            _kSections.contains(_sectionFilter)
        ? _sectionFilter
        : _kSecRestaurants;
    final sameSection = _restaurants
        .where((e) => _sectionOf(e) == defaultSection)
        .toList();
    final nextOrder = sameSection.isEmpty
        ? 1
        : sameSection
                .map((e) => moreNum(e['order']))
                .reduce((a, b) => a > b ? a : b)
                .round() +
            1;
    final initial = existing ??
        <String, dynamic>{
          'id': 'food_rest_${DateTime.now().millisecondsSinceEpoch}',
          'name': '',
          'description': '',
          'image': '',
          'phone': '',
          'address': 'عدن',
          'rating': 4.5,
          'deliveryTime': '25–35 د',
          'section': defaultSection,
          'order': nextOrder,
          'active': true,
        };
    await showChzDialog(
      context,
      title: existing == null
          ? '➕ إضافة ${_sectionLabel(defaultSection)} — متجر جديد'
          : '✏️ تعديل بيانات ${_sectionLabel(_sectionOf(existing))}',
      maxWidth: 580,
      child: _FoodRestaurantForm(
        initial: initial,
        isEdit: existing != null,
        onSave: (m) async {
          final next = _copyMaps(_restaurants);
          if (existing != null && index != null && index < next.length) {
            next[index] = m;
          } else {
            next.add(m);
          }
          final err = await _saveRestaurants(next);
          if (err == null && mounted) {
            showChzSnack(context, '✅ تم حفظ البيانات');
          }
          return err;
        },
      ),
    );
  }

  Future<void> _deleteRestaurant(int index) async {
    if (index < 0 || index >= _restaurants.length) return;
    final r = _restaurants[index];
    final name = asString(r['name']).trim();
    final ok = await showConfirmDialog(
      context,
      title: 'حذف المتجر / المطعم',
      message: 'حذف "${name.isEmpty ? 'هذا المتجر' : name}" نهائياً من شيزن فود؟',
      confirmLabel: 'حذف',
      danger: true,
    );
    if (!ok || !mounted) return;
    final next = _copyMaps(_restaurants)..removeAt(index);
    final err = await _saveRestaurants(next);
    if (!mounted) return;
    if (err != null) {
      showChzSnack(context, '❌ $err', error: true);
      return;
    }
    showChzSnack(context, '✅ تم حذف السجل');
  }

  Future<void> _restoreDefaultRestaurants() async {
    final ok = await showConfirmDialog(
      context,
      title: 'استعادة افتراضيات شيزن فود',
      message:
          'سيتم استبدال القائمة الحالية بالقائمة الافتراضية لكل الأقسام: المطاعم والوجبات السريعة، المقاهي والمشروبات، السوبر ماركت، الصيدليات، المشاريع المنزلية، والمخابز والحلويات. هل تريد المتابعة؟',
      confirmLabel: 'استعادة',
    );
    if (!ok || !mounted) return;
    final err = await _saveRestaurants(_copyMaps(_kDefaultFoodRestaurants));
    if (!mounted) return;
    if (err != null) {
      showChzSnack(context, '❌ $err', error: true);
      return;
    }
    showChzSnack(context, '✅ تمت استعادة القائمة الافتراضية');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const MoreLoading(label: 'جاري تحميل إعدادات شيزن فود...');
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineError(text: _error!),
          GradientButton(
            label: 'إعادة المحاولة',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _infoBox(),
        const SizedBox(height: 12),
        _tabs(),
        const SizedBox(height: 12),
        if (_tab == 0)
          ..._bannersTab()
        else if (_tab == 1)
          ..._restaurantsTab()
        else if (_tab == 2)
          ..._menuTab()
        else
          _FoodDeliveryFeesTab(
            areas: _adenAreas,
            onSaved: (updated) {
              if (mounted) setState(() => _adenAreas = updated);
            },
          ),
      ],
    );
  }

  Widget _infoBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: ChzColors.darkGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ChzColors.borderSoft),
      ),
      child: const Text(
        '🍔 من هنا تتحكم في «شيزن فود» في تطبيق العميل: بنرات هيدر الطعام الأربعة '
        'المتحركة، وصفحات الأقسام المخصصة (المطاعم والوجبات السريعة، المقاهي '
        'والمشروبات، السوبر ماركت، الصيدليات، المشاريع المنزلية، المخابز '
        'والحلويات) مع صور حية بجانب كل متجر، والوجبات والمنتجات. '
        'وفي تبويب «توصيل عدن» تحدد سعر توصيل شيزن فود لكل منطقة داخل عدن '
        'بشكل منفصل عن توصيل السوق العام. '
        'التغييرات تُحفظ في إعدادات Firestore وتظهر مباشرة للعملاء.',
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: ChzColors.violetSoft,
          height: 1.65,
        ),
      ),
    );
  }

  Widget _tabs() {
    Widget tab(int index, String emoji, String label, int? count) {
      final active = _tab == index;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _tab = index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: active ? ChzColors.purple : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      count == null ? label : '$label ($count)',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: active ? Colors.white : ChzColors.violet,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x590D0A24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChzColors.border),
      ),
      child: Row(
        children: [
          tab(0, '🖼️', 'بنرات الطعام', _banners.length),
          const SizedBox(width: 3),
          tab(1, '🍽️', 'المتاجر والأقسام', _restaurants.length),
          const SizedBox(width: 3),
          tab(2, '🥘', 'الوجبات والمنتجات', _menuProducts.length),
          const SizedBox(width: 3),
          tab(3, '🚚', 'توصيل عدن', _adenAreas.length),
        ],
      ),
    );
  }

  List<Widget> _bannersTab() {
    final active = _activeBanners();
    final idx = active.isEmpty ? 0 : _previewIndex.clamp(0, active.length - 1);
    return [
      Row(
        children: [
          const Expanded(
            child: Text(
              '👁️ معاينة حية (كما تظهر في هيدر شيزن فود)',
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          if (!_bannersSaved)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x339B4DFF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'افتراضي — لم يُحفظ بعد',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: ChzColors.violetSoft,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (active.isEmpty)
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ChzColors.borderSoft),
          ),
          alignment: Alignment.center,
          child: const Text(
            'لا توجد بنرات طعام نشطة — أضف بانراً أو استعد الافتراضي',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ChzColors.violet,
            ),
          ),
        )
      else
        _FoodBannerPreview(data: active[idx]),
      if (active.length > 1) ...[
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < active.length; i++)
              GestureDetector(
                onTap: () => setState(() => _previewIndex = i),
                child: Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == idx ? Colors.white : Colors.white38,
                  ),
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: Text(
              '🖼️ بنرات هيدر شيزن فود (${_banners.length}/4)',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          MoreActionButton(
            label: '↩️ افتراضي',
            onTap: _restoreDefaultBanners,
          ),
          const SizedBox(width: 6),
          GradientButton(
            label: '➕ جديد',
            fontSize: 12,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            onPressed: _banners.length >= 4 ? null : () => _openBannerEditor(null),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (_banners.isEmpty)
        const MoreEmpty(icon: '🖼️', text: 'لا توجد بنرات طعام — أضف أول بانر')
      else
        for (var i = 0; i < _banners.length; i++) _bannerCard(i),
    ];
  }

  Widget _bannerCard(int index) {
    final b = _banners[index];
    final active = _activeOf(b) && _bannerImgOf(b).isNotEmpty;
    final title = asString(b['title']).trim();
    final subtitle = asString(b['subtitle']).trim();
    final img = _bannerImgOf(b);
    final order = moreNum(b['order']).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: ChzColors.darkGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ChzColors.borderSoft),
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 104,
                height: 62,
                child: _NetThumb(url: img, emoji: '🍽️'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title.isEmpty ? 'بدون عنوان' : title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: title.isEmpty
                                ? ChzColors.violet.withValues(alpha: 0.6)
                                : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _StatusBadge(active: active),
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        color: ChzColors.violet,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    '🔢 الترتيب: $order',
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: ChzColors.violet,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            ChzIconButton(
              icon: Icons.edit_rounded,
              size: 32,
              iconSize: 15,
              tooltip: 'تعديل',
              onTap: () => _openBannerEditor(index),
            ),
            const SizedBox(width: 5),
            ChzIconButton(
              icon: Icons.delete_outline_rounded,
              size: 32,
              iconSize: 15,
              color: ChzColors.redLight,
              background: const Color(0x26EF4444),
              borderColor: const Color(0x4DEF4444),
              tooltip: 'حذف',
              onTap: () => _deleteBanner(index),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _restaurantsTab() {
    final counts = <String, int>{
      for (final s in _kSections)
        s: _restaurants.where((r) => _sectionOf(r) == s).length,
    };
    final shown = _sectionFilter == 'all'
        ? _restaurants
        : _restaurants
            .where((r) => _sectionOf(r) == _sectionFilter)
            .toList(growable: false);
    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          MoreSelectChip(
            label: 'الكل (${_restaurants.length})',
            selected: _sectionFilter == 'all',
            onTap: () => setState(() => _sectionFilter = 'all'),
          ),
          for (final s in _kSections)
            MoreSelectChip(
              label: '${_kSectionEmoji[s]} ${_sectionLabel(s)} (${counts[s] ?? 0})',
              selected: _sectionFilter == s,
              color: _sectionColor(s),
              onTap: () => setState(() => _sectionFilter = s),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Text(
              _restaurantsSaved
                  ? '🍽️ متاجر ومطاعم شيزن فود (${shown.length})'
                  : '🍽️ القائمة الافتراضية لمتاجر ومطاعم شيزن فود (${shown.length})',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          MoreActionButton(
            label: '↩️ افتراضي',
            onTap: _restoreDefaultRestaurants,
          ),
          const SizedBox(width: 6),
          GradientButton(
            label: '➕ إضافة',
            fontSize: 12,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            onPressed: () => _openRestaurantEditor(null),
          ),
        ],
      ),
      const SizedBox(height: 4),
      if (!_restaurantsSaved)
        const Padding(
          padding: EdgeInsets.only(top: 4, bottom: 6),
          child: Text(
            '💡 هذه القائمة الافتراضية تظهر في التطبيق تلقائياً. أي تعديل هنا يُحفظ في '
            'config/food_restaurants ويستبدلها.',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 10.5,
              color: ChzColors.violet,
              height: 1.55,
            ),
          ),
        ),
      const SizedBox(height: 6),
      if (_restaurants.isEmpty)
        const MoreEmpty(
          icon: '🍽️',
          text: 'لا توجد متاجر — أضف متجراً أو استعد القائمة الافتراضية',
        )
      else if (_sectionFilter == 'all') ...[
        for (final s in _kSections) ...[
          if ((counts[s] ?? 0) > 0) ...[
            _sectionHeader('${_kSectionEmoji[s]} ${_sectionLabel(s)}', counts[s] ?? 0),
            for (var i = 0; i < _restaurants.length; i++)
              if (_sectionOf(_restaurants[i]) == s) _restaurantCard(i),
            const SizedBox(height: 4),
          ],
        ],
      ] else ...[
        for (var i = 0; i < _restaurants.length; i++)
          if (_sectionOf(_restaurants[i]) == _sectionFilter)
            _restaurantCard(i),
      ],
    ];
  }

  Widget _sectionHeader(String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(
        children: [
          Text(
            '$label ($count)',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: ChzColors.violetSoft,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Divider(color: ChzColors.borderSoft, height: 1),
          ),
        ],
      ),
    );
  }

  Widget _restaurantCard(int index) {
    final r = _restaurants[index];
    final active = _activeOf(r);
    final name = asString(r['name']).trim();
    final desc = asString(r['description']).trim();
    final image = asString(r['image'] ?? r['img']).trim();
    final section = _sectionOf(r);
    final rating = moreNum(r['rating'], 4.5).clamp(0, 5).toDouble();
    final delivery = asString(r['deliveryTime']).trim();
    final address = asString(r['address']).trim();
    final phone = asString(r['phone']).trim();
    final order = moreNum(r['order']).round();
    final accent = _sectionColor(section);
    final meta = <String>[
      '⭐ ${rating.toStringAsFixed(1)}',
      if (delivery.isNotEmpty) '🛵 $delivery',
      if (address.isNotEmpty) '📍 $address',
      if (phone.isNotEmpty) '📱 $phone',
      '🔢 $order',
    ].join('  ·  ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: ChzColors.darkGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ChzColors.borderSoft),
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 84,
                child: _NetThumb(
                  url: image,
                  emoji: _sectionEmoji(section),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name.isEmpty ? 'بدون اسم' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _sectionLabel(section),
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      _StatusBadge(active: active),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: ChzColors.violet,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 9.8,
                      fontWeight: FontWeight.w700,
                      color: ChzColors.violetSoft,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openMenuForStore(r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '🥘',
                            style: TextStyle(fontSize: 11),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'إدارة الوجبات والمنتجات (${_menuOf(r).length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 10.2,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            ChzIconButton(
              icon: Icons.edit_rounded,
              size: 32,
              iconSize: 15,
              tooltip: 'تعديل',
              onTap: () => _openRestaurantEditor(index),
            ),
            const SizedBox(width: 5),
            ChzIconButton(
              icon: Icons.delete_outline_rounded,
              size: 32,
              iconSize: 15,
              color: ChzColors.redLight,
              background: const Color(0x26EF4444),
              borderColor: const Color(0x4DEF4444),
              tooltip: 'حذف',
              onTap: () => _deleteRestaurant(index),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── الوجبات والمنتجات (products) ─────────────────────────

  Future<List<Map<String, dynamic>>> _fetchMenuProducts() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('products').get();
      final out = <Map<String, dynamic>>[];
      for (final d in snap.docs) {
        final data = Map<String, dynamic>.from(d.data());
        data['id'] = d.id;
        out.add(data);
      }
      out.sort((a, b) => asString(a['name']).compareTo(asString(b['name'])));
      return out;
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  Future<void> _reloadMenuProducts() async {
    final list = await _fetchMenuProducts();
    if (!mounted) return;
    setState(() => _menuProducts = list);
  }

  List<Map<String, dynamic>> _menuOf(Map<String, dynamic> store) {
    final id = asString(store['id']).trim();
    final name = asString(store['name']).trim();
    return _menuProducts
        .where((p) => _foodProductBelongsTo(p, id, name))
        .toList(growable: false);
  }

  Map<String, dynamic>? _menuStoreById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final r in _restaurants) {
      if (asString(r['id']).trim() == id) return r;
    }
    return null;
  }

  void _openMenuForStore(Map<String, dynamic> store) {
    setState(() {
      _sectionFilter = _sectionOf(store);
      _menuStoreId = asString(store['id']).trim();
      _tab = 2;
    });
  }

  Map<String, dynamic> _menuPayload({
    required Map<String, dynamic> store,
    required String name,
    required String desc,
    required double priceYer,
    required String image,
    double oldPriceYer = 0,
    String availability = 'available',
    Map<String, dynamic>? existing,
  }) {
    final storeId = asString(store['id']).trim();
    final storeName = asString(store['name']).trim();
    final section = _sectionOf(store);
    final sectionCategory = _productCategoryForSection(section);
    // المنتجات القديمة المرتبطة بالمتجر باسم المورد قد تحمل تصنيفاً من تصنيفات
    // «السوق» (مثل beauty)؛ لا نغيّر تصنيفها عند تعديل الاسم/السعر من هنا.
    final existingCategory = existing == null
        ? ''
        : asString(existing['category']).trim();
    const foodCategories = <String>{
      'restaurants',
      'fast_food',
      'cafes',
      'supermarket',
      'pharmacies',
      'home_projects',
      'bakeries',
    };
    final category = existingCategory.isNotEmpty &&
            !foodCategories.contains(existingCategory)
        ? existingCategory
        : sectionCategory;
    final hidden = availability == 'hidden';
    final soldOut = availability == 'soldout';
    final stock = soldOut ? 0 : 50;
    final now = FieldValue.serverTimestamp();
    final payload = <String, dynamic>{
      'name': name,
      'desc': desc,
      'description': desc,
      'image': image,
      'img': image,
      'images': image.isEmpty ? <String>[] : <String>[image],
      'price': priceYer,
      'priceYER': priceYer,
      'oldPrice': oldPriceYer > 0 ? oldPriceYer : 0,
      'oldPriceYER': oldPriceYer > 0 ? oldPriceYer : 0,
      'currency': 'YER',
      'category': category,
      'categories': <String>[category],
      'subcat': category,
      'active': !hidden,
      'isActive': !hidden,
      'status': 'live',
      'stock': stock,
      'stockMode': 'total',
      'lowStockThreshold': 5,
      'threshold': 5,
      'merchantStoreName': storeName,
      'supplierName': storeName,
      'merchantActivity': category,
      'foodStoreId': storeId,
      'foodSection': section,
      'source': 'food_hub',
      'updatedAt': now,
    };
    if (existing == null) {
      payload['rating'] = 4.6;
      payload['reviews'] = 0;
      payload['boxes'] = 1;
      payload['saleType'] = 'box_only';
      payload['freeShip'] = false;
      payload['codEnabled'] = true;
      payload['createdAt'] = now;
    }
    return payload;
  }

  Future<void> _openMenuItemEditor(
    Map<String, dynamic> store, [
    Map<String, dynamic>? existing,
  ]) async {
    final initial = existing != null
        ? <String, dynamic>{
            'name': asString(existing['name']),
            'desc': asString(existing['desc'] ?? existing['description']),
            'priceYER': moreNum(existing['priceYER'] ?? existing['price']),
            'oldPriceYER':
                moreNum(existing['oldPriceYER'] ?? existing['oldPrice']),
            'image': asString(existing['image'] ?? existing['img']),
            'availability': !_activeOf(existing)
                ? 'hidden'
                : (moreNum(existing['stock']) <= 0 ? 'soldout' : 'available'),
          }
        : <String, dynamic>{
            'name': '',
            'desc': '',
            'priceYER': 0,
            'oldPriceYER': 0,
            'image': '',
            'availability': 'available',
          };
    final storeName = asString(store['name']).trim();
    final section = _sectionOf(store);
    await showChzDialog(
      context,
      title: existing == null
          ? '➕ وجبة / منتج جديد — $storeName'
          : '✏️ تعديل ${asString(existing['name'])}',
      maxWidth: 580,
      child: _FoodMenuItemForm(
        initial: initial,
        isEdit: existing != null,
        contextLabel:
            '${_sectionEmoji(section)} ${_sectionLabel(section)} · $storeName',
        onSave: (m) async {
          final name = asString(m['name']).trim();
          if (name.isEmpty) return '⚠️ اسم الوجبة / المنتج مطلوب';
          final price = moreNum(m['priceYER']);
          if (price <= 0) return '⚠️ اكتب سعراً صحيحاً بالريال اليمني';
          final availability = asString(m['availability']).trim();
          final payload = _menuPayload(
            store: store,
            name: name,
            desc: asString(m['desc']).trim(),
            priceYer: price,
            image: asString(m['image']).trim(),
            oldPriceYer: moreNum(m['oldPriceYER']),
            availability:
                availability.isEmpty ? 'available' : availability,
            existing: existing,
          );
          try {
            final db = FirebaseFirestore.instance;
            if (existing == null) {
              await db.collection('products').add(payload);
            } else {
              final pid = asString(existing['id']).trim();
              if (pid.isEmpty) return 'معرّف الوجبة / المنتج غير معروف';
              await db.collection('products').doc(pid).update(payload);
            }
          } catch (e) {
            return 'فشل حفظ الوجبة / المنتج: $e';
          }
          await _reloadMenuProducts();
          if (mounted) showChzSnack(context, '✅ تم حفظ الوجبة / المنتج');
          return null;
        },
      ),
    );
  }

  Future<void> _deleteMenuItem(Map<String, dynamic> product) async {
    final id = asString(product['id']).trim();
    final name = asString(product['name']).trim();
    if (id.isEmpty) return;
    final ok = await showConfirmDialog(
      context,
      title: 'حذف الوجبة / المنتج',
      message:
          'حذف "${name.isEmpty ? 'هذا المنتج' : name}" نهائياً من قائمة المتجر؟',
      confirmLabel: 'حذف',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await FirebaseFirestore.instance.collection('products').doc(id).delete();
    } catch (e) {
      if (mounted) showChzSnack(context, '❌ فشل حذف الوجبة / المنتج: $e', error: true);
      return;
    }
    await _reloadMenuProducts();
    if (mounted) showChzSnack(context, '✅ تم حذف الوجبة / المنتج');
  }

  Future<int> _addDefaultMenuForStore(
    Map<String, dynamic> store, {
    bool notify = true,
  }) async {
    final section = _sectionOf(store);
    final existingNames = _menuOf(store)
        .map((p) => asString(p['name']).trim())
        .where((n) => n.isNotEmpty)
        .toSet();
    final template = _kDefaultMenuTemplates[section] ??
        const <Map<String, dynamic>>[];
    final pending = <Map<String, dynamic>>[];
    for (final item in template) {
      final name = asString(item['name']).trim();
      if (name.isEmpty || existingNames.contains(name)) continue;
      pending.add(
        _menuPayload(
          store: store,
          name: name,
          desc: asString(item['desc']).trim(),
          priceYer: moreNum(item['price']),
          image: asString(item['image']).trim(),
          oldPriceYer: moreNum(item['oldPrice']),
        ),
      );
    }
    var added = 0;
    if (pending.isNotEmpty) {
      try {
        final db = FirebaseFirestore.instance;
        final batch = db.batch();
        for (final payload in pending) {
          batch.set(db.collection('products').doc(), payload);
        }
        await batch.commit();
        added = pending.length;
      } catch (_) {
        added = 0;
      }
      if (added > 0) await _reloadMenuProducts();
    }
    if (notify && mounted) {
      showChzSnack(
        context,
        added > 0
            ? '✅ أُضيفت $added وجبة / منتج إلى قائمة المتجر'
            : 'ℹ️ القائمة الافتراضية موجودة بالفعل أو تعذر الحفظ',
      );
    }
    return added;
  }

  Future<void> _openDefaultMenuForStore(Map<String, dynamic> store) async {
    final name = asString(store['name']).trim();
    final ok = await showConfirmDialog(
      context,
      title: 'إضافة القائمة الافتراضية',
      message:
          'إضافة وجبات / منتجات القسم الافتراضية إلى "$name"؟ لن تُكرر الوجبات الموجودة حالياً، ويمكنك تعديل كل وجبة بعد إضافتها.',
      confirmLabel: 'إضافة',
    );
    if (!ok || !mounted) return;
    await _addDefaultMenuForStore(store);
  }

  Future<void> _seedEmptyStores() async {
    final empty = _restaurants.where((r) => _menuOf(r).isEmpty).toList();
    if (empty.isEmpty) {
      showChzSnack(context, 'ℹ️ كل المتاجر لديها وجبات / منتجات بالفعل');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'توليد قوائم افتراضية',
      message:
          'سيتم إضافة قائمة افتراضية مناسبة لقسم كل متجر إلى ${empty.length} متجراً بدون وجبات. يمكنك تعديلها أو حذفها لاحقاً.',
      confirmLabel: 'توليد',
    );
    if (!ok || !mounted) return;
    var total = 0;
    for (final store in empty) {
      total += await _addDefaultMenuForStore(store, notify: false);
      if (!mounted) return;
    }
    if (!mounted) return;
    showChzSnack(
      context,
      total > 0
          ? '✅ تمت إضافة $total وجبة / منتج إلى المتاجر الفارغة'
          : 'ℹ️ لم تتم إضافة أي وجبات — تحقق من الاتصال',
    );
  }

  List<Widget> _menuTab() {
    final stores = _sectionFilter == 'all'
        ? _restaurants
        : _restaurants
            .where((r) => _sectionOf(r) == _sectionFilter)
            .toList(growable: false);
    Map<String, dynamic>? picked = _menuStoreById(_menuStoreId);
    if (picked != null) {
      final pickedId = asString(picked['id']).trim();
      final stillThere =
          stores.any((r) => asString(r['id']).trim() == pickedId);
      if (!stillThere) picked = null;
    }
    if (picked == null && stores.isNotEmpty) {
      picked = stores.firstWhere(
        (r) => _menuOf(r).isNotEmpty,
        orElse: () => stores.first,
      );
    }
    final chosen = picked;
    final chosenId = chosen == null ? '' : asString(chosen['id']).trim();
    final items =
        chosen == null ? const <Map<String, dynamic>>[] : _menuOf(chosen);
    final emptyCount = _restaurants.where((r) => _menuOf(r).isEmpty).length;

    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          MoreSelectChip(
            label: 'الكل (${_restaurants.length})',
            selected: _sectionFilter == 'all',
            onTap: () => setState(() => _sectionFilter = 'all'),
          ),
          for (final s in _kSections)
            MoreSelectChip(
              label:
                  '${_kSectionEmoji[s]} ${_sectionLabel(s)} (${_restaurants.where((r) => _sectionOf(r) == s).length})',
              selected: _sectionFilter == s,
              color: _sectionColor(s),
              onTap: () => setState(() => _sectionFilter = s),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Text(
              '🥘 وجبات ومنتجات شيزن فود (${_menuProducts.length})',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          if (emptyCount > 0) ...[
            MoreActionButton(
              label: '⚡ توليد للفارغة ($emptyCount)',
              onTap: _seedEmptyStores,
            ),
            const SizedBox(width: 6),
          ],
          GradientButton(
            label: '➕ إضافة',
            fontSize: 12,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            onPressed: chosen == null ? null : () => _openMenuItemEditor(chosen),
          ),
        ],
      ),
      const SizedBox(height: 6),
      const Text(
        '💡 لكل متجر أو مطعم في شيزن فود قائمة وجبات / منتجات خاصة تُحفظ في مجموعة products، '
        'وتظهر في التطبيق داخل صفحة المتجر وقسمه في شيزن فود فقط (لا تظهر في «السوق»). '
        'اختر المتجر ثم أضف أو عدّل أو احذف وجباته.',
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 10.5,
          color: ChzColors.violet,
          height: 1.55,
        ),
      ),
      const SizedBox(height: 10),
      if (_restaurants.isEmpty)
        const MoreEmpty(
          icon: '🍽️',
          text: 'لا توجد متاجر بعد — أضف متجراً من تبويب «المتاجر والأقسام» أولاً',
        )
      else if (chosen == null)
        const MoreEmpty(icon: '🍽️', text: 'لا توجد متاجر في هذا القسم')
      else ...[
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: stores.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final r = stores[i];
              final id = asString(r['id']).trim();
              final active = id == chosenId;
              final color = _sectionColor(_sectionOf(r));
              final count = _menuOf(r).length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _menuStoreId = id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: active
                        ? color.withValues(alpha: 0.32)
                        : ChzColors.fieldFill,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: active ? color : ChzColors.borderSoft,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _sectionEmoji(_sectionOf(r)),
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${asString(r['name']).trim().isEmpty ? 'بدون اسم' : asString(r['name']).trim()} ($count)',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: active ? Colors.white : ChzColors.violetSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: ChzColors.darkGradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ChzColors.borderSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 74,
                      height: 66,
                      child: _NetThumb(
                        url: asString(chosen['image'] ?? chosen['img']).trim(),
                        emoji: _sectionEmoji(_sectionOf(chosen)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asString(chosen['name']).trim().isEmpty
                              ? 'متجر بدون اسم'
                              : asString(chosen['name']).trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_sectionEmoji(_sectionOf(chosen))} ${_sectionLabel(_sectionOf(chosen))} · ${items.length} وجبة / منتج',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: ChzColors.violet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  MoreActionButton(
                    label: '⚡ قائمة افتراضية',
                    onTap: () => _openDefaultMenuForStore(chosen),
                  ),
                  GradientButton(
                    label: '➕ وجبة / منتج جديد',
                    fontSize: 11.5,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                    onPressed: () => _openMenuItemEditor(chosen),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          MoreEmpty(
            icon: '🥘',
            text:
                'لا توجد وجبات / منتجات لهذا المتجر بعد — أضف أول وجبة أو استخدم «قائمة افتراضية»',
          )
        else
          for (final p in items) _menuItemCard(p, chosen),
      ],
    ];
  }

  Widget _menuItemCard(Map<String, dynamic> p, Map<String, dynamic> store) {
    final name = asString(p['name']).trim();
    final desc = asString(p['desc'] ?? p['description']).trim();
    final image = asString(p['img'] ?? p['image']).trim();
    final price = moreNum(p['priceYER'] ?? p['price']);
    final oldPrice = moreNum(p['oldPriceYER'] ?? p['oldPrice']);
    final active = _activeOf(p);
    final stock = moreNum(p['stock']);
    final soldOut = active && stock <= 0;
    final section = _sectionOf(store);
    final legacy = asString(p['foodStoreId']).trim().isEmpty;
    final statusLabel = !active
        ? 'مخفي'
        : (soldOut ? 'غير متوفر حالياً' : 'متوفر');
    final statusColor = !active
        ? ChzColors.violet
        : (soldOut ? ChzColors.redLight : ChzColors.greenLight);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          gradient: ChzColors.darkGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ChzColors.borderSoft),
        ),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 84,
                height: 74,
                child: _NetThumb(url: image, emoji: _sectionEmoji(section)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name.isEmpty ? 'بدون اسم' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: ChzColors.violet,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${price.round()} YER'
                    '${oldPrice > price ? '  ·  قبل الخصم ${oldPrice.round()} YER' : ''}'
                    '${legacy ? '  ·  منتج مرتبط باسم المتجر' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: ChzColors.violetSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            ChzIconButton(
              icon: Icons.edit_rounded,
              size: 32,
              iconSize: 15,
              tooltip: 'تعديل',
              onTap: () => _openMenuItemEditor(store, p),
            ),
            const SizedBox(width: 5),
            ChzIconButton(
              icon: Icons.delete_outline_rounded,
              size: 32,
              iconSize: 15,
              color: ChzColors.redLight,
              background: const Color(0x26EF4444),
              borderColor: const Color(0x4DEF4444),
              tooltip: 'حذف',
              onTap: () => _deleteMenuItem(p),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodDeliveryFeesTab extends StatefulWidget {
  const _FoodDeliveryFeesTab({required this.areas, required this.onSaved});

  final List<Map<String, dynamic>> areas;
  final ValueChanged<List<Map<String, dynamic>>> onSaved;

  @override
  State<_FoodDeliveryFeesTab> createState() => _FoodDeliveryFeesTabState();
}

class _FoodDeliveryFeesTabState extends State<_FoodDeliveryFeesTab> {
  final Map<String, TextEditingController> _controllers = {};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant _FoodDeliveryFeesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.areas, widget.areas)) _syncControllers();
  }

  void _syncControllers() {
    final names = widget.areas.map((a) => asString(a['name'])).toSet();
    _controllers.removeWhere((key, controller) {
      final drop = !names.contains(key);
      if (drop) controller.dispose();
      return drop;
    });
    for (final area in widget.areas) {
      final name = asString(area['name']);
      if (name.isEmpty) continue;
      _controllers.putIfAbsent(
        name,
        () => TextEditingController(
          text: moreFmtNum(moreNum(area['foodShippingFee'])),
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final updated = <Map<String, dynamic>>[];
    for (final area in widget.areas) {
      final copy = Map<String, dynamic>.from(area);
      final name = asString(area['name']);
      final raw = (_controllers[name]?.text ?? '').trim();
      final fee = moreNum(raw);
      if (fee < 0) {
        setState(() => _error = 'سعر التوصيل لا يمكن أن يكون سالباً ($name)');
        return;
      }
      copy['foodShippingFee'] = fee;
      updated.add(copy);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err =
        await FoodScope.read(context).savePickupRegion('aden', updated);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err != null) _error = err;
    });
    if (err != null) {
      showChzSnack(context, '❌ $err', error: true);
      return;
    }
    widget.onSaved(updated);
    showChzSnack(context, '✅ تم حفظ أسعار توصيل شيزن فود لمناطق عدن');
  }

  @override
  Widget build(BuildContext context) {
    if (widget.areas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0x0D9B4DFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ChzColors.borderSoft),
        ),
        child: const Text(
          'لا توجد مناطق محفوظة داخل عدن حالياً. أضف مناطق عدن من لوحة الإدارة (مواقع التسليم) ثم عد إلى هنا لتحديد أسعار توصيل شيزن فود.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: ChzColors.violetSoft,
            height: 1.6,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: ChzColors.darkGradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ChzColors.borderSoft),
          ),
          child: const Text(
            '🚚 توصيل شيزن فود داخل عدن:\n'
            'لكل منطقة داخل عدن سعر توصيل خاص بشيزن فود، ويُحسب منفصلاً عن توصيل '
            'منتجات السوق العام (الأقسام الثمانية). عند اختيار العميل منتجاً من '
            'السوق ومنتجاً من شيزن فود معاً، يظهر كل حساب على حدة في ملخص الطلب. '
            'اكتب 0 لجعل التوصيل مجانياً لهذه المنطقة.',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ChzColors.violetSoft,
              height: 1.65,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_error != null) ...[
          InlineError(text: _error!),
          const SizedBox(height: 8),
        ],
        for (final area in widget.areas) _feeRow(area),
        const SizedBox(height: 6),
        GradientButton(
          label: '💾 حفظ أسعار توصيل شيزن فود',
          gradient: ChzColors.greenGradient,
          expand: true,
          busy: _busy,
          onPressed: _save,
        ),
      ],
    );
  }

  Widget _feeRow(Map<String, dynamic> area) {
    final name = asString(area['name']);
    final city = asString(area['city']);
    final rawIcon = asString(area['icon']).trim();
    final icon = rawIcon.isEmpty ? '📍' : rawIcon;
    final controller = _controllers[name];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x0D9B4DFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ChzColors.borderSoft),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$icon $name',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  city.isEmpty ? 'عدن' : city,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: ChzColors.violet,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: '0',
                hintStyle: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: ChzColors.violet,
                ),
                suffixText: 'ريال',
                suffixStyle: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: ChzColors.violet,
                ),
                filled: true,
                fillColor: const Color(0x660D0A24),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: ChzColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: ChzColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: ChzColors.violet,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: active ? const Color(0x3322C55E) : const Color(0x336B7280),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        active ? '● نشط' : '○ مخفي',
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: active ? ChzColors.greenLight : ChzColors.violet,
        ),
      ),
    );
  }
}

class _NetThumb extends StatelessWidget {
  const _NetThumb({required this.url, required this.emoji});

  final String url;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final u = url.trim();
    if (u.isEmpty) {
      return Container(
        color: const Color(0xFF1A1230),
        alignment: Alignment.center,
        child: Text(emoji, style: const TextStyle(fontSize: 24)),
      );
    }
    return Image.network(
      u,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => Container(
        color: const Color(0xFF1A1230),
        alignment: Alignment.center,
        child: Text(emoji, style: const TextStyle(fontSize: 24)),
      ),
    );
  }
}

class _FoodBannerPreview extends StatelessWidget {
  const _FoodBannerPreview({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final title = asString(data['title']).trim();
    final subtitle = asString(data['subtitle']).trim();
    final img = _bannerImgOf(data);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x669B4DFF)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _NetThumb(url: img, emoji: '🍽️'),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Color(0xE60A0825),
                    Color(0x730A0825),
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.42, 0.78],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                      ),
                    ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xD9FFFFFF),
                        shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodBannerForm extends StatefulWidget {
  const _FoodBannerForm({
    required this.initial,
    required this.isEdit,
    required this.onSave,
  });

  final Map<String, dynamic> initial;
  final bool isEdit;
  final Future<String?> Function(Map<String, dynamic> data) onSave;

  @override
  State<_FoodBannerForm> createState() => _FoodBannerFormState();
}

class _FoodBannerFormState extends State<_FoodBannerForm> {
  late final TextEditingController _img;
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _link;
  late final TextEditingController _order;
  late bool _active;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.initial;
    _img = TextEditingController(text: _bannerImgOf(b));
    _title = TextEditingController(text: asString(b['title']));
    _subtitle = TextEditingController(text: asString(b['subtitle']));
    _link = TextEditingController(text: asString(b['link']));
    _order = TextEditingController(
      text: b['order'] == null ? '0' : moreText(b['order']),
    );
    _active = _activeOf(b);
  }

  @override
  void dispose() {
    _img.dispose();
    _title.dispose();
    _subtitle.dispose();
    _link.dispose();
    _order.dispose();
    super.dispose();
  }

  Map<String, dynamic> _previewMap() => {
        'img': _img.text.trim(),
        'title': _title.text.trim(),
        'subtitle': _subtitle.text.trim(),
      };

  Future<void> _save() async {
    final img = _img.text.trim();
    if (img.isEmpty) {
      setState(() => _error = '⚠️ رابط صورة الطعام مطلوب');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final m = <String, dynamic>{
      'img': img,
      'title': _title.text.trim(),
      'subtitle': _subtitle.text.trim(),
      'link': _link.text.trim(),
      'order': moreNum(_order.text).round(),
      'active': _active,
      'scale': 1,
      'posX': 50,
      'posY': 50,
    };
    final oldId = asString(widget.initial['id']).trim();
    if (oldId.isNotEmpty) m['id'] = oldId;
    final err = await widget.onSave(m);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '👁️ معاينة مباشرة (كما تظهر في الهيدر)',
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: ChzColors.violet,
          ),
        ),
        const SizedBox(height: 6),
        _FoodBannerPreview(data: _previewMap()),
        const SizedBox(height: 12),
        if (_error != null) InlineError(text: _error!),
        MoreInput(
          controller: _img,
          label: 'رابط صورة الطعام *',
          hint: 'https://images.unsplash.com/...',
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
          note: 'استخدم رابط صورة مباشر (jpg/png/webp) — يُفضّل أطباق طعام شهية بعرض مناسب.',
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _title,
          label: 'العنوان (اختياري)',
          hint: 'مثال: شيزن فود',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _subtitle,
          label: 'العنوان الفرعي (اختياري)',
          hint: 'مثال: كل ما تشتهيه من مطاعم ووجبات سريعة',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _link,
          label: 'الرابط عند النقر (اختياري)',
          hint: '/food/restaurants أو /commerce',
          textDirection: TextDirection.ltr,
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _order,
          label: 'الترتيب (الأصغر أولاً)',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 10),
        Material(
          color: const Color(0x1A9B4DFF),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _active = !_active),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                children: [
                  Checkbox(
                    value: _active,
                    onChanged: (v) => setState(() => _active = v == true),
                    activeColor: ChzColors.green,
                    side: const BorderSide(color: ChzColors.violet),
                  ),
                  const Expanded(
                    child: Text(
                      'نشط (يظهر في هيدر شيزن فود)',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        GradientButton(
          label: widget.isEdit ? '💾 حفظ التعديلات' : '💾 إضافة البانر',
          gradient: ChzColors.greenGradient,
          expand: true,
          busy: _busy,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _FoodRestaurantForm extends StatefulWidget {
  const _FoodRestaurantForm({
    required this.initial,
    required this.isEdit,
    required this.onSave,
  });

  final Map<String, dynamic> initial;
  final bool isEdit;
  final Future<String?> Function(Map<String, dynamic> data) onSave;

  @override
  State<_FoodRestaurantForm> createState() => _FoodRestaurantFormState();
}

class _FoodRestaurantFormState extends State<_FoodRestaurantForm> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late final TextEditingController _image;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _rating;
  late final TextEditingController _delivery;
  late final TextEditingController _order;
  late String _section;
  late bool _active;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    _name = TextEditingController(text: asString(r['name']));
    _desc = TextEditingController(text: asString(r['description']));
    _image = TextEditingController(
      text: asString(r['image'] ?? r['img']).trim(),
    );
    _phone = TextEditingController(text: asString(r['phone']));
    _address = TextEditingController(text: asString(r['address']));
    final existingCity = asString(r['city'] ?? r['area'] ?? r['zone']).trim();
    String inferred = existingCity;
    if (inferred.isEmpty) {
      final addr = asString(r['address']).trim();
      for (final sep in const ['—', '–', '-', '|']) {
        final i = addr.indexOf(sep);
        if (i > 0) { inferred = addr.substring(i + sep.length).trim(); break; }
      }
    }
    _city = TextEditingController(text: inferred);
    _rating = TextEditingController(
      text: r['rating'] == null ? '4.5' : moreText(r['rating']),
    );
    _delivery = TextEditingController(text: asString(r['deliveryTime']));
    _order = TextEditingController(
      text: r['order'] == null ? '0' : moreText(r['order']),
    );
    _section = _sectionOf(r);
    _active = _activeOf(r);
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _image.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    _rating.dispose();
    _delivery.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final image = _image.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '⚠️ اسم المتجر / المطعم مطلوب');
      return;
    }
    if (image.isEmpty) {
      setState(() => _error = '⚠️ رابط الصورة الحية مطلوب');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final rating = moreNum(_rating.text, 4.5).clamp(0.0, 5.0).toDouble();
    final m = <String, dynamic>{
      'id': asString(widget.initial['id']).trim().isEmpty
          ? 'food_rest_${DateTime.now().millisecondsSinceEpoch}'
          : asString(widget.initial['id']).trim(),
      'name': name,
      'description': _desc.text.trim(),
      'image': image,
      'phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'city': _city.text.trim(),
      'rating': rating,
      'deliveryTime': _delivery.text.trim(),
      'section': _section,
      'active': _active,
      'order': moreNum(_order.text).round(),
    };
    final err = await widget.onSave(m);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final emoji = _sectionEmoji(_section);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: ChzColors.darkGradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ChzColors.borderSoft),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 96,
                  height: 78,
                  child: _NetThumb(
                    url: _image.text.trim(),
                    emoji: emoji,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name.text.trim().isEmpty
                          ? '${_sectionLabel(_section)} — سجل جديد'
                          : _name.text.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_sectionLabel(_section)}${_delivery.text.trim().isEmpty ? '' : ' · 🛵 ${_delivery.text.trim()}'}',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: ChzColors.violet,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _desc.text.trim().isEmpty
                          ? 'سيظهر وصف المتجر هنا'
                          : _desc.text.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: ChzColors.violetSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const MoreFieldLabel('القسم'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _kSections)
              MoreSelectChip(
                label: '${_kSectionEmoji[s]} ${_sectionLabel(s)}',
                selected: _section == s,
                color: _sectionColor(s),
                onTap: () => setState(() => _section = s),
              ),
          ],
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _name,
          label: 'اسم المتجر / المطعم *',
          hint: 'مثال: الطويل، كافيه المنصورة، صيدلية الحريري',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _image,
          label: 'رابط الصورة الحية *',
          hint: 'https://images.unsplash.com/...',
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
          note:
              'صورة حية من الإنترنت تظهر بجانب اسم المتجر. إن تعذر تحميلها يعرض التطبيق بديلاً أنيقاً.',
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _desc,
          label: 'الوصف (اختياري)',
          hint: 'مثال: مندي ومظبي ومشاوي يمنية',
          maxLines: 2,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: MoreInput(
                controller: _address,
                label: 'الموقع (اختياري)',
                hint: 'عدن — البريقة',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MoreInput(
                controller: _phone,
                label: 'الهاتف (اختياري)',
                hint: '77xxxxxxx',
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _city,
          label: 'المدينة / المنطقة (مهم للتعيين والتسعير)',
          hint: 'مثال: المنصورة / كريتر / البريقة',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: MoreInput(
                controller: _rating,
                label: 'التقييم (0–5)',
                hint: '4.5',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MoreInput(
                controller: _delivery,
                label: 'مدة التوصيل',
                hint: '25–35 د',
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 92,
              child: MoreInput(
                controller: _order,
                label: 'الترتيب',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: const Color(0x1A9B4DFF),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _active = !_active),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                children: [
                  Checkbox(
                    value: _active,
                    onChanged: (v) => setState(() => _active = v == true),
                    activeColor: ChzColors.green,
                    side: const BorderSide(color: ChzColors.violet),
                  ),
                  const Expanded(
                    child: Text(
                      'نشط (يظهر في صفحة القسم بشيزن فود)',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        GradientButton(
          label: widget.isEdit ? '💾 حفظ التعديلات' : '💾 إضافة السجل',
          gradient: ChzColors.greenGradient,
          expand: true,
          busy: _busy,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _FoodMenuItemForm extends StatefulWidget {
  const _FoodMenuItemForm({
    required this.initial,
    required this.isEdit,
    required this.contextLabel,
    required this.onSave,
  });

  final Map<String, dynamic> initial;
  final bool isEdit;
  final String contextLabel;
  final Future<String?> Function(Map<String, dynamic> data) onSave;

  @override
  State<_FoodMenuItemForm> createState() => _FoodMenuItemFormState();
}

class _FoodMenuItemFormState extends State<_FoodMenuItemForm> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late final TextEditingController _price;
  late final TextEditingController _oldPrice;
  late final TextEditingController _image;
  late String _availability;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    _name = TextEditingController(text: asString(m['name']));
    _desc = TextEditingController(
      text: asString(m['desc'] ?? m['description']),
    );
    _price = TextEditingController(
      text: moreNum(m['priceYER']) > 0 ? moreText(m['priceYER']) : '',
    );
    _oldPrice = TextEditingController(
      text: moreNum(m['oldPriceYER']) > 0 ? moreText(m['oldPriceYER']) : '',
    );
    _image = TextEditingController(text: asString(m['image'] ?? m['img']));
    final a = asString(m['availability']).trim();
    _availability = a.isEmpty ? 'available' : a;
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _price.dispose();
    _oldPrice.dispose();
    _image.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '⚠️ اسم الوجبة / المنتج مطلوب');
      return;
    }
    final price = moreNum(_price.text);
    if (price <= 0) {
      setState(() => _error = '⚠️ اكتب سعراً صحيحاً بالريال اليمني');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onSave(<String, dynamic>{
      'name': name,
      'desc': _desc.text.trim(),
      'priceYER': price,
      'oldPriceYER': moreNum(_oldPrice.text),
      'image': _image.text.trim(),
      'availability': _availability,
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final previewPrice = moreNum(_price.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: ChzColors.darkGradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ChzColors.borderSoft),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 84,
                  height: 72,
                  child: _NetThumb(
                    url: _image.text.trim(),
                    emoji: '🥘',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name.text.trim().isEmpty
                          ? 'وجبة / منتج جديد'
                          : _name.text.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.contextLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: ChzColors.violet,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      previewPrice > 0
                          ? '${previewPrice.round()} YER'
                          : 'أدخل سعر البيع بالريال اليمني',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: previewPrice > 0
                            ? ChzColors.greenLight
                            : ChzColors.violet,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MoreInput(
          controller: _name,
          label: 'اسم الوجبة / المنتج *',
          hint: 'مثال: مندي لحم ضاني، برجر دبل، قهوة تركية',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _desc,
          label: 'الوصف (اختياري)',
          hint: 'مكونات الوجبة أو وصف المنتج',
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: MoreInput(
                controller: _price,
                label: 'السعر (YER) *',
                hint: '2500',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MoreInput(
                controller: _oldPrice,
                label: 'السعر قبل الخصم (اختياري)',
                hint: '3000',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MoreInput(
          controller: _image,
          label: 'رابط الصورة (اختياري)',
          hint: 'https://images.unsplash.com/...',
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        const MoreFieldLabel('حالة التوفر'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MoreSelectChip(
              label: '✅ متوفر',
              selected: _availability == 'available',
              color: ChzColors.green,
              onTap: () => setState(() => _availability = 'available'),
            ),
            MoreSelectChip(
              label: '⛔ غير متوفر حالياً',
              selected: _availability == 'soldout',
              color: ChzColors.red,
              onTap: () => setState(() => _availability = 'soldout'),
            ),
            MoreSelectChip(
              label: '🙈 مخفي من القائمة',
              selected: _availability == 'hidden',
              color: ChzColors.violet,
              onTap: () => setState(() => _availability = 'hidden'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          '💡 «غير متوفر حالياً» يبقي الوجبة ظاهرة في القائمة ويظهر تنبيه عند فتحها، أما «مخفي» فيُخفيها من القائمة.',
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 10.5,
            color: ChzColors.violet,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        GradientButton(
          label: widget.isEdit ? '💾 حفظ التعديلات' : '💾 إضافة الوجبة / المنتج',
          gradient: ChzColors.greenGradient,
          expand: true,
          busy: _busy,
          onPressed: _save,
        ),
      ],
    );
  }
}
