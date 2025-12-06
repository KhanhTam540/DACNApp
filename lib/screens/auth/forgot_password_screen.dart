import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/api_client.dart';

class ForgotPasswordScreen extends StatefulWidget {
  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiClient _api = ApiClient();

  // 1: Nhập Email, 2: Nhập OTP & Mật khẩu mới
  int _currentStep = 1;
  bool _isLoading = false;
  String _email = '';

  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  void _showSnackbar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // --- HÀM XỬ LÝ BƯỚC 1: YÊU CẦU OTP ---
  Future<void> _handleRequestOtp() async {
    if (!_formKey.currentState!.validate()) return;
    if (_emailController.text.isEmpty || !_emailController.text.contains('@')) {
      _showSnackbar('Vui lòng nhập Email hợp lệ.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // API: POST /auth/forgot-password (gửi OTP)
      final response = await _api.post('/auth/forgot-password', {
        'email': _emailController.text,
      });

      if (response.statusCode == 200) {
        _email = _emailController.text; // Lưu email đã xác thực
        _showSnackbar('✅ Mã OTP đã được gửi đến Email!', isError: false);
        setState(() => _currentStep = 2);
      } else {
        final errorBody = jsonDecode(response.body);
        _showSnackbar(errorBody['message'] ?? 'Lỗi gửi mã xác thực.');
      }
    } catch (e) {
      _showSnackbar('Lỗi kết nối hoặc server: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- HÀM XỬ LÝ BƯỚC 2: RESET MẬT KHẨU ---
  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showSnackbar('Mật khẩu mới không khớp.');
      return;
    }
    if (_newPasswordController.text.length < 6) {
      _showSnackbar('Mật khẩu tối thiểu 6 ký tự.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // API: POST /auth/reset-password (xác thực và đổi mật khẩu)
      final response = await _api.post('/auth/reset-password', {
        'email': _email, // Sử dụng email đã lưu từ bước 1
        'otpCode': _otpController.text,
        'newPassword': _newPasswordController.text,
      });

      if (response.statusCode == 200) {
        _showSnackbar('✅ Đặt lại mật khẩu thành công! Vui lòng đăng nhập.', isError: false);
        context.go('/login'); // Chuyển về trang đăng nhập
      } else {
        final errorBody = jsonDecode(response.body);
        _showSnackbar(errorBody['message'] ?? 'Đặt lại mật khẩu thất bại.');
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
        decoration: BoxDecoration(color: Color(0xFFD6EAF8)), // Màu nền giống các trang Auth
        child: Center(
          child: Container(
            width: 400,
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
            ),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _currentStep == 1 ? '🔑 Quên mật khẩu' : '🔐 Đặt lại mật khẩu',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF21618C)),
                    ),
                    SizedBox(height: 20),

                    // --- STEP 1: NHẬP EMAIL ---
                    if (_currentStep == 1) ...[
                      _buildTextField('Email đăng ký', _emailController,
                              (v) => (v!.isEmpty || !v.contains('@')) ? 'Email không hợp lệ' : null,
                          keyboardType: TextInputType.emailAddress
                      ),
                      SizedBox(height: 15),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleRequestOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading ? Color(0xFF95A5A6) : Color(0xFF3498DB),
                          minimumSize: Size(double.infinity, 50),
                        ),
                        child: _isLoading
                            ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                            : Text('Gửi mã xác thực', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],

                    // --- STEP 2: NHẬP OTP & MẬT KHẨU MỚI ---
                    if (_currentStep == 2) ...[
                      Text('Mã OTP đã được gửi tới: $_email', style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.w500, fontSize: 15)),
                      SizedBox(height: 15),
                      _buildTextField('Mã OTP (6 chữ số)', _otpController,
                              (v) => v!.length != 6 ? 'Mã OTP phải có 6 chữ số' : null,
                          keyboardType: TextInputType.number
                      ),
                      _buildTextField('Mật khẩu mới (Tối thiểu 6 ký tự)', _newPasswordController,
                              (v) => v!.length < 6 ? 'Tối thiểu 6 ký tự' : null,
                          isPassword: true
                      ),
                      _buildTextField('Xác nhận mật khẩu mới', _confirmPasswordController,
                              (v) => v != _newPasswordController.text ? 'Mật khẩu không khớp' : null,
                          isPassword: true
                      ),
                      SizedBox(height: 15),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleResetPassword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading ? Color(0xFF95A5A6) : Color(0xFF28B463), // Màu xanh lá cho Reset
                          minimumSize: Size(double.infinity, 50),
                        ),
                        child: _isLoading
                            ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                            : Text('Đặt lại mật khẩu', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      SizedBox(height: 10),
                      TextButton(
                        onPressed: _isLoading ? null : () {
                          // Quay lại bước 1 và gửi lại OTP
                          _emailController.text = _email;
                          _handleRequestOtp();
                        },
                        child: Text('Gửi lại mã?', style: TextStyle(color: Color(0xFF3498DB))),
                      ),
                    ],

                    SizedBox(height: 20),
                    // Link quay lại
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Text(
                        '← Quay lại Đăng nhập',
                        style: TextStyle(color: Color(0xFF566573), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper function for TextFormField (copied from register_screen)
  Widget _buildTextField(String label, TextEditingController controller, String? Function(String?)? validator, {bool isPassword = false, TextInputType keyboardType = TextInputType.text, bool readOnly = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15.0),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          fillColor: Colors.grey[50],
          filled: readOnly,
        ),
        validator: validator,
      ),
    );
  }
}