// lib/screens/patient/layouts/patient_bottom_nav_bar.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PatientBottomNavBar extends StatelessWidget {
  final int currentIndex;

  PatientBottomNavBar({Key? key, required this.currentIndex}) : super(key: key);

  void _onItemTapped(int index, BuildContext context) {
    // Không điều hướng nếu đã ở trang hiện tại
    if (index == currentIndex) return;

    switch (index) {
      case 0: // Trang chủ
        context.go('/patient');
        break;
      case 1: // Lịch hẹn
        context.go('/patient/lich-hen-cua-toi');
        break;
      case 2: // Hồ sơ
          context.go('/patient/hoso');
        break;
      case 3: // Cá nhân
        context.go('/patient/taikhoan');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const <BottomNavigationBarItem>[
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home), // Icon khi được chọn
          label: 'Trang chủ',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_month_outlined),
          activeIcon: Icon(Icons.calendar_month),
          label: 'Lịch hẹn',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet_rounded),
          activeIcon: Icon(Icons.account_balance_wallet),
          label: 'Hồ sơ bệnh án',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Cá nhân',
        ),
      ],
      currentIndex: currentIndex,
      selectedItemColor: Color(0xFF0D6EFD), // Màu xanh dương (giống ảnh)
      unselectedItemColor: Colors.grey[600],
      onTap: (index) => _onItemTapped(index, context),
      type: BottomNavigationBarType.fixed, // Luôn hiển thị label
      showUnselectedLabels: true,
      backgroundColor: Colors.white,
      elevation: 8.0,
    );
  }
}