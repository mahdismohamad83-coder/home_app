import 'package:flutter/material.dart';

class HomeItem {
  final String id;
  final String name;
  final String note;
  final IconData icon;

  const HomeItem({
    required this.id,
    required this.name,
    required this.note,
    required this.icon,
  });
}

class RoomZone {
  final String id;
  final String title;
  final String subtitle;
  final Color color;
  final Color borderColor;
  final IconData icon;
  final List<HomeItem> items;

  const RoomZone({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.borderColor,
    required this.icon,
    required this.items,
  });
}

final List<RoomZone> initialRooms = [
  RoomZone(
    id: 'kitchen',
    title: 'آشپزخانه',
    subtitle: 'ظروف، ادویه و وسایل پخت‌وپز',
    color: const Color(0xFFFFE0B2),
    borderColor: const Color(0xFFF57C00),
    icon: Icons.kitchen_rounded,
    items: [
      HomeItem(id: 'k1', name: 'تابه نچسب', note: 'کابینت پایین اجاق', icon: Icons.soup_kitchen_rounded),
      HomeItem(id: 'k2', name: 'جاادویه‌ای', note: 'کنار گاز', icon: Icons.restaurant_rounded),
      HomeItem(id: 'k3', name: 'مخلوط‌کن', note: 'کابینت بالایی', icon: Icons.blender_rounded),
      HomeItem(id: 'k4', name: 'ماگ و لیوان', note: 'قفسه دوم', icon: Icons.local_cafe_rounded),
    ],
  ),
  RoomZone(
    id: 'living_room',
    title: 'پذیرایی',
    subtitle: 'کنترل‌ها، شارژرها و وسایل نشیمن',
    color: const Color(0xFFC5CAE9),
    borderColor: const Color(0xFF3F51B5),
    icon: Icons.weekend_rounded,
    items: [
      HomeItem(id: 'l1', name: 'کنترل تلویزیون', note: 'روی میز جلو مبلی', icon: Icons.tv_rounded),
      HomeItem(id: 'l2', name: 'پاوربانک', note: 'کشوی کنار مبل', icon: Icons.battery_charging_full_rounded),
      HomeItem(id: 'l3', name: 'پتو سبک', note: 'سبد بافتنی', icon: Icons.bed_rounded),
    ],
  ),
  RoomZone(
    id: 'bedroom',
    title: 'اتاق خواب',
    subtitle: 'لباس‌ها، عینک و وسایل شخصی',
    color: const Color(0xFFF8BBD0),
    borderColor: const Color(0xFFD81B60),
    icon: Icons.bedtime_rounded,
    items: [
      HomeItem(id: 'b1', name: 'عینک مطالعه', note: 'پاتختی کنار تخت', icon: Icons.visibility_rounded),
      HomeItem(id: 'b2', name: 'هودی و سویشرت', note: 'کمد سمت راست', icon: Icons.checkroom_rounded),
      HomeItem(id: 'b3', name: 'شارژر گوشی', note: 'پریز کنار تخت', icon: Icons.power_rounded),
    ],
  ),
  RoomZone(
    id: 'study_closet',
    title: 'کمد و کار',
    subtitle: 'مدارک، دفترچه و ابزار کوچک',
    color: const Color(0xFFB2DFDB),
    borderColor: const Color(0xFF00897B),
    icon: Icons.folder_copy_rounded,
    items: [
      HomeItem(id: 's1', name: 'دفترچه یادداشت', note: 'طبقه وسط میز', icon: Icons.menu_book_rounded),
      HomeItem(id: 's2', name: 'فلش مموری و کابل', note: 'باکس ابزار', icon: Icons.usb_rounded),
      HomeItem(id: 's3', name: 'کلید یدک', note: 'جا‌کلیدی دیواری', icon: Icons.key_rounded),
    ],
  ),
];
