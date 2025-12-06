import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // Thêm import
import 'package:go_router/go_router.dart'; // Thêm import
import 'package:provider/provider.dart'; // Thêm import
import '../../auth/auth_provider.dart'; // Thêm import

class TiepNhanHome extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Color appBarColor = Colors.amber[700]!; // Màu Tiếp Nhận

    return Scaffold(
      appBar: AppBar(
        title: Text("Trang Tiếp Nhận"),
        backgroundColor: appBarColor, // Sửa màu
        actions: [
          IconButton(
            icon: Icon(FontAwesomeIcons.house, color: Colors.white, size: 20),
            tooltip: 'Trang chủ',
            onPressed: () => context.go('/tiepnhan'), // Trang chủ Tiếp Nhận
          ),
          IconButton(
            icon: Icon(FontAwesomeIcons.rightFromBracket, color: Colors.white, size: 20),
            tooltip: 'Đăng xuất',
            onPressed: () async {
              await Provider.of<AuthProvider>(context, listen: false).logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: Center(
        child: Text("Giao diện Nhân Sự Tiếp Nhận", style: TextStyle(fontSize: 20)),
      ),
    );
  }
}