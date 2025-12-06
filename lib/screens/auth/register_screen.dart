import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // Thêm import
import '../../services/api_client.dart';

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKeyStep1 = GlobalKey<FormState>();
  final _formKeyStep2 = GlobalKey<FormState>(); // Form cho bước 2
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController(); // Controller cho OTP

  int _currentStep = 1; // 1: Nhập thông tin, 2: Xác thực OTP
  bool _isLoading = false;

  void _showSnackbar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  // --- BƯỚC 1: XỬ LÝ YÊU CẦU GỬI OTP ---
  Future<void> _handleRequestOtp() async {
    if (!_formKeyStep1.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackbar('Mật khẩu xác nhận không khớp!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().post('/auth/request-otp', {
        'tenDangNhap': _usernameController.text,
        'email': _emailController.text,
      });

      if (response.statusCode == 200) {
        _showSnackbar('✅ Mã OTP đã được gửi đến email!', isError: false);
        setState(() => _currentStep = 2); // Chuyển sang bước 2
      } else {
        final errorBody = jsonDecode(response.body);
        _showSnackbar(errorBody['message'] ?? 'Lỗi gửi OTP.');
      }
    } catch (e) {
      _showSnackbar('Lỗi kết nối hoặc server: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- BƯỚC 2: XỬ LÝ ĐĂNG KÝ HOÀN CHỈNH (Gửi kèm OTP) ---
  Future<void> _handleRegister() async {
    if (!_formKeyStep2.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await ApiClient().post('/auth/register', {
        'tenDangNhap': _usernameController.text,
        'matKhau': _passwordController.text,
        'email': _emailController.text,
        'maNhom': 'BENHNHAN',
        'otpCode': _otpController.text, // GỬI MÃ OTP ĐI
      });

      if (response.statusCode == 201) {
        _showSnackbar('✅ Đăng ký thành công! Vui lòng đăng nhập.', isError: false);
        context.go('/login');
      } else {
        final errorBody = jsonDecode(response.body);
        String errorMessage = 'Đăng ký thất bại.';
        if (errorBody['message'] != null) {
          errorMessage = errorBody['message']; // Lỗi từ controller (ví dụ: OTP sai)
        }
        _showSnackbar(errorMessage);
      }
    } catch (e) {
      _showSnackbar('Lỗi kết nối hoặc server: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sửa: Lấy trạng thái khớp mật khẩu
    final matKhauKhop = _passwordController.text == _confirmPasswordController.text && _passwordController.text.isNotEmpty;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Color(0xFFD6EAF8)),
        child: Center(
          child: Container(
            width: 400,
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
            ),
            child: SingleChildScrollView( // Thêm SingleChildScrollView
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '🔐 Đăng ký tài khoản',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
                  ),
                  SizedBox(height: 20),

                  // --- STEP 1: FORM NHẬP THÔNG TIN ---
                  if (_currentStep == 1)
                    Form(
                      key: _formKeyStep1,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildTextField('Tên đăng nhập', _usernameController, (v) => v!.isEmpty ? 'Bắt buộc' : null, readOnly: _isLoading),
                          _buildTextField('Email', _emailController, (v) => (v!.isEmpty || !v.contains('@')) ? 'Email không hợp lệ' : null, keyboardType: TextInputType.emailAddress, readOnly: _isLoading),
                          _buildTextField('Mật khẩu', _passwordController, (v) => v!.length < 6 ? 'Tối thiểu 6 ký tự' : null, isPassword: true, readOnly: _isLoading),
                          _buildTextField('Xác nhận mật khẩu', _confirmPasswordController, (v) => v != _passwordController.text ? 'Mật khẩu không khớp' : null, isPassword: true, readOnly: _isLoading),
                          SizedBox(height: 15),

                          ElevatedButton(
                            onPressed: _isLoading ? null : _handleRequestOtp, // GỌI HÀM GỬI OTP
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isLoading ? Color(0xFF95A5A6) : Color(0xFF3498DB),
                              minimumSize: Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: _isLoading
                                ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                : Text('Gửi mã OTP', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),

                  // --- STEP 2: FORM NHẬP OTP VÀ HOÀN TẤT ---
                  if (_currentStep == 2)
                    Form(
                      key: _formKeyStep2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Mã OTP đã được gửi tới: ${_emailController.text}', style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.w500, fontSize: 15)),
                          SizedBox(height: 15),
                          _buildTextField('Mã OTP (6 chữ số)', _otpController, (v) => v!.length != 6 ? 'Mã OTP phải có 6 chữ số' : null, keyboardType: TextInputType.number),
                          SizedBox(height: 15),

                          ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isLoading ? Color(0xFF95A5A6) : Color(0xFFABEBC6),
                              minimumSize: Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: _isLoading
                                ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Color(0xFF2C3E50), strokeWidth: 3))
                                : Text('Đăng ký tài khoản', style: TextStyle(color: Color(0xFF2C3E50), fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                          SizedBox(height: 10),
                          TextButton(
                            onPressed: _isLoading ? null : () => setState(() => _currentStep = 1),
                            child: Text('← Quay lại nhập thông tin / Gửi lại OTP'),
                          ),
                        ],
                      ),
                    ),

                  // --- PHẦN KHÁC (Chỉ hiển thị ở Step 1) ---
                  if (_currentStep == 1) ...[
                    SizedBox(height: 20),
                    Text('hoặc', style: TextStyle(color: Color(0xFF7F8C8D))),
                    SizedBox(height: 10),
                    Container(
                      height: 50,
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: FaIcon(FontAwesomeIcons.google, size: 20, color: Colors.blue[600]),
                        label: Text('Đăng nhập bằng Google', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                        onPressed: () {
                          _showSnackbar('Chức năng Google đăng ký qua App đang được phát triển.', isError: false);
                        },
                      ),
                    ),
                    SizedBox(height: 15),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: Text(
                        'Đã có tài khoản? Đăng nhập',
                        style: TextStyle(color: Color(0xFF3498DB), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper function for TextFormField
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