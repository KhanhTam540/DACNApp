import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../auth/auth_provider.dart';
import '../../services/api_client.dart';

class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(text: ''); // Default for testing
  final _passwordController = TextEditingController(text: ''); // Default for testing
  bool _showPassword = false;
  bool _isLoading = false;

  void _showSnackbar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().post('/auth/login', {
        'tenDangNhap': _usernameController.text,
        'matKhau': _passwordController.text,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final authProvider = Provider.of<AuthProvider>(context, listen: false);

        await authProvider.login(data);

        _showSnackbar('Đăng nhập thành công!', isError: false);

        final role = authProvider.role;
        final loaiNS = authProvider.loaiNS;

        switch (role) {
          case 'ADMIN':
            context.go('/admin');
            break;
          case 'BACSI':
            context.go('/doctor');
            break;
          case 'BENHNHAN':
            context.go('/patient');
            break;
          case 'NHANSU':
            if (loaiNS == 'YT') context.go('/yta');
            else if (loaiNS == 'XN') context.go('/xetnghiem');
            else if (loaiNS == 'TN') context.go('/tiepnhan');
            else context.go('/login');
            break;
          default:
            context.go('/login');
        }

      } else {
        final errorBody = jsonDecode(response.body);
        _showSnackbar(errorBody['message'] ?? 'Sai tài khoản hoặc mật khẩu!');
      }
    } catch (e) {
      _showSnackbar('Lỗi kết nối hoặc server: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Color(0xFFD6EAF8)),
        child: Center(
          child: Container(
            width: 400,
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 18)],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '🔑 Đăng nhập tài khoản',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF21618C)),
                  ),
                  SizedBox(height: 30),

                  // Tên đăng nhập
                  TextFormField(
                    controller: _usernameController,
                    decoration: InputDecoration(
                      labelText: 'Tên đăng nhập',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    validator: (v) => v!.isEmpty ? 'Vui lòng nhập tên đăng nhập' : null,
                  ),
                  SizedBox(height: 18),

                  // Mật khẩu
                  TextFormField(
                    controller: _passwordController,
                    obscureText: !_showPassword,
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      suffixIcon: IconButton(
                        icon: Icon(_showPassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () {
                          setState(() => _showPassword = !_showPassword);
                        },
                      ),
                    ),
                    validator: (v) => v!.isEmpty ? 'Vui lòng nhập mật khẩu' : null,
                  ),

                  // === FIX: LINK QUÊN MẬT KHẨU ===
                  // Thay thế Align/TextButton bằng Row/Spacer/TextButton tiêu chuẩn
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => context.go('/forgot-password'),
                        child: Text(
                          'Quên mật khẩu?',
                          style: TextStyle(fontSize: 14, color: Color(0xFF21618C)),
                        ),
                        // Thêm style để đảm bảo padding/vùng bấm chuẩn
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.only(right: 0), // Giảm padding trái/phải mặc định
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 15), // Giảm khoảng cách

                  // Nút đăng nhập
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF3498DB),
                      minimumSize: Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _isLoading
                        ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                        : Text('Đăng nhập', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(height: 18),

                  // Link đăng ký
                  GestureDetector(
                    onTap: () => context.go('/register'),
                    child: Text.rich(
                      TextSpan(
                        text: 'Chưa có tài khoản? ',
                        style: TextStyle(color: Color(0xFF566573), fontSize: 14),
                        children: [
                          TextSpan(
                            text: 'Đăng ký ngay',
                            style: TextStyle(color: Color(0xFF2E86C1), fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}