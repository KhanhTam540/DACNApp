// lib/screens/layouts/app_shell.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../auth/auth_provider.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final String title;
  final List<Map<String, dynamic>> menuItems;
  final Color? backgroundColor;

  const AppShell({
    Key? key,
    required this.child,
    required this.title,
    required this.menuItems,
    this.backgroundColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userRole = authProvider.role ?? 'USER';
    final Color effectiveBackgroundColor = backgroundColor ?? Color(0xFF2C3E50);

    return Scaffold(
      drawer: Drawer(
        // ... (Giữ nguyên toàn bộ nội dung Drawer)
        child: Container(
          color: effectiveBackgroundColor,
          child: Column(
            children: [
              DrawerHeader(
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.1)),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$userRole MENU',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: FaIcon(FontAwesomeIcons.house, color: Colors.white, size: 20),
                title: Text('Trang chủ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onTap: () {
                  context.go('/admin/home');
                  Navigator.of(context).pop();
                },
              ),
              Divider(color: Colors.white24, height: 1),
              ListTile(
                leading: FaIcon(FontAwesomeIcons.robot, color: Colors.white, size: 20),
                title: Text('Trợ lý AI', style: TextStyle(color: Colors.white)),
                onTap: () {
                  context.go('/admin/chatbot');
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: FaIcon(FontAwesomeIcons.comments, color: Colors.white, size: 20),
                title: Text('Chat nội bộ', style: TextStyle(color: Colors.white)),
                onTap: () {
                  context.go('/admin/chat/list');
                  Navigator.of(context).pop();
                },
              ),
              Divider(color: Colors.white24, height: 1),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: menuItems.map((block) => _buildMenuBlock(context, block)).toList(),
                ),
              ),
              ListTile(
                leading: FaIcon(FontAwesomeIcons.rightFromBracket, color: Colors.white, size: 20),
                title: Text('Đăng xuất', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onTap: () async {
                  Navigator.of(context).pop();
                  await authProvider.logout();
                  context.go('/login');
                },
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
      // --- SỬA ĐỔI 1: CHUYỂN BODY VÀO STACK ---
      body: Stack(
        children: [
          child, // Nội dung của trang hiện tại

          // --- THÊM NÚT CHAT (FloatingActionButton) VÀO ĐÂY ---
          Positioned(
            bottom: 100.0, // <-- Điều chỉnh độ cao ở đây (ví dụ: 30)
            right: 20.0,
            child: PopupMenuButton<String>(
              tooltip: 'Mở Chat',
              offset: Offset(0, -120), // Dịch menu lên trên nút
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'ai',
                  child: ListTile(
                    leading: FaIcon(FontAwesomeIcons.robot, color: Colors.purple),
                    title: Text('Trợ lý AI'),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'socket',
                  child: ListTile(
                    leading: FaIcon(FontAwesomeIcons.comments, color: Colors.lightBlue),
                    title: Text('Chat nội bộ'),
                  ),
                ),
              ],
              onSelected: (String value) {
                if (value == 'ai') {
                  context.go('/chatbot');
                } else if (value == 'socket') {
                  context.go('/chat/list');
                }
              },
              // Đây là nút FAB
              child: FloatingActionButton(
                onPressed: null, // Bắt buộc phải là null khi dùng trong PopupMenuButton
                backgroundColor: Colors.blue[600],
                foregroundColor: Colors.white,
                child: FaIcon(FontAwesomeIcons.solidCommentDots),
              ),
            ),
          ),
        ],
      ),

      // --- SỬA ĐỔI 2: XÓA FAB Ở ĐÂY ---
      floatingActionButton: null,
    );
  }

  // ... (Giữ nguyên các hàm _buildMenuBlock và _buildMenuItem)
  Widget _buildMenuBlock(BuildContext context, Map<String, dynamic> block) {
    final title = block['title'] as String;
    final items = block['items'] as List<Map<String, dynamic>>;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: ExpansionTile(
        initiallyExpanded: true,
        iconColor: Colors.white70,
        collapsedIconColor: Colors.white70,
        shape: Border(), // Bỏ viền
        collapsedShape: Border(),
        title: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
            letterSpacing: 0.5,
          ),
        ),
        // Sửa: Lấy 'icon' từ router
        children: items.map((item) => _buildMenuItem(
          context,
          item['label']!,
          item['route']!,
          item['icon'] as IconData? ?? FontAwesomeIcons.circle,
        )).toList(),
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, String label, String route, IconData icon) {
    final isSelected = GoRouterState.of(context).matchedLocation == route;
    final Color selectedColor = Colors.amber;
    final Color defaultColor = Colors.white70;
    final Color defaultTextColor = Colors.white;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 4.0, 12.0, 4.0),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16.0),
        leading: FaIcon(icon, color: isSelected ? selectedColor : defaultColor, size: 20),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? selectedColor : defaultTextColor,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        tileColor: isSelected ? Colors.white.withOpacity(0.15) : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: () {
          context.go(route);
          Navigator.of(context).pop();
        },
        trailing: FaIcon(
          FontAwesomeIcons.solidCircle,
          color: isSelected ? selectedColor : Colors.transparent,
          size: 8,
        ),
      ),
    );
  }
}