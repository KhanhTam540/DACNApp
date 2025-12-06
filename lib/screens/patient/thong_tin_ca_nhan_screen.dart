// lib/screens/patient/thong_tin_ca_nhan_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:hospital_app_frontend/screens/patient/patient_bottom_nav_bar.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_client.dart';
import '../../auth/auth_provider.dart';
import '../../models/user_model.dart';

class ThongTinCaNhanScreen extends StatefulWidget {
  @override
  _ThongTinCaNhanScreenState createState() => _ThongTinCaNhanScreenState();
}

class _ThongTinCaNhanScreenState extends State<ThongTinCaNhanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _formKeyPass = GlobalKey<FormState>(); // Key mới cho form đổi mật khẩu
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  String? _maTK;
  String? _maBN;

  // Controllers cho thông tin cá nhân
  final _hoTen = TextEditingController();
  final _soDienThoai = TextEditingController();
  final _diaChi = TextEditingController();
  final _bhyt = TextEditingController();
  String? _gioiTinh;
  DateTime? _ngaySinh;

  // Controllers cho đổi mật khẩu
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();


  // Thông tin tài khoản
  String _tenDangNhap = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _maTK = Provider.of<AuthProvider>(context, listen: false).maTK;
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (_maTK == null) return;
    setState(() => _isLoading = true);
    try {
      // API: GET /api/benhnhan/findByMaTK/:maTK
      final res = await _api.get('/benhnhan/findByMaTK/$_maTK');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        final user = UserModel.fromJson(data);

        setState(() {
          _maBN = user.maBN;
          _hoTen.text = user.hoTen ?? '';
          _soDienThoai.text = user.soDienThoai ?? '';
          _diaChi.text = user.diaChi ?? '';
          _bhyt.text = user.bhyt ?? '';
          _gioiTinh = user.gioiTinh;
          if (user.ngaySinh != null) {
            _ngaySinh = DateTime.tryParse(user.ngaySinh!);
          }
          _tenDangNhap = data['TaiKhoan']?['tenDangNhap'] ?? '';
          _email = data['TaiKhoan']?['email'] ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      _showError('Lỗi tải thông tin cá nhân');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final payload = {
      'hoTen': _hoTen.text,
      'soDienThoai': _soDienThoai.text,
      'diaChi': _diaChi.text,
      'bhyt': _bhyt.text,
      'gioiTinh': _gioiTinh,
      'ngaySinh': _ngaySinh?.toIso8601String().split('T').first,
    };

    try {
      // API: PUT /api/benhnhan/:id
      final res = await _api.put('/benhnhan/$_maBN', payload);
      if (res.statusCode == 200) {
        _showSuccess('✅ Cập nhật thông tin thành công!');
      } else {
        _showError('Lỗi: ${jsonDecode(res.body)['message']}');
      }
    } catch (e) {
      _showError('Lỗi kết nối');
    }
  }

  // === HÀM XỬ LÝ ĐỔI MẬT KHẨU MỚI ===
  Future<void> _handleChangePassword() async {
    if (!_formKeyPass.currentState!.validate()) return;
    if (_maTK == null) {
      _showError('Lỗi: Không tìm thấy mã tài khoản.');
      return;
    }

    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showError('Mật khẩu mới và xác nhận mật khẩu không khớp.');
      return;
    }

    try {
      final payload = {
        'maTK': _maTK,
        'matKhauCu': _oldPasswordController.text,
        'matKhauMoi': _newPasswordController.text,
      };

      // API: POST /api/auth/doi-mat-khau
      final res = await _api.post('/auth/doi-mat-khau', payload);

      if (res.statusCode == 200) {
        _showSuccess('✅ Đổi mật khẩu thành công!');
        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      } else {
        _showError(jsonDecode(res.body)['message'] ?? 'Đổi mật khẩu thất bại.');
      }

    } catch (e) {
      _showError('Lỗi kết nối');
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Thông tin cá nhân'),
        backgroundColor: Color(0xFF15803D),
        actions: [
          IconButton(
            icon: Icon(FontAwesomeIcons.house, color: Colors.white, size: 20),
            tooltip: 'Trang chủ',
            onPressed: () => context.go('/patient'),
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
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Card 1: Thông tin đăng nhập
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Thông tin đăng nhập', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FaIcon(FontAwesomeIcons.user, size: 20, color: Colors.grey[700]),
                      title: Text('Tên đăng nhập: $_tenDangNhap'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FaIcon(FontAwesomeIcons.solidEnvelope, size: 20, color: Colors.grey[700]),
                      title: Text('Email: $_email'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FaIcon(FontAwesomeIcons.idCard, size: 20, color: Colors.grey[700]),
                      title: Text('Mã tài khoản: $_maTK'),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),

            // Card 3: Thông tin cá nhân (ĐÃ DI CHUYỂN LÊN TRƯỚC ĐỔI MẬT KHẨU)
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Thông tin cá nhân', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      SizedBox(height: 16),
                      _buildTextField('Họ tên', controller: _hoTen),
                      _buildDateField(context, 'Ngày sinh', _ngaySinh, (v) => setState(() => _ngaySinh = v)),
                      _buildDropdown('Giới tính', ['Nam', 'Nữ', 'Khác'], _gioiTinh, (v) => setState(() => _gioiTinh = v)),
                      _buildTextField('Số điện thoại', controller: _soDienThoai, keyboardType: TextInputType.phone),
                      _buildTextField('Địa chỉ', controller: _diaChi),
                      _buildTextField('Số thẻ BHYT (nếu có)', controller: _bhyt, isRequired: false),
                      SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _handleSubmit,
                        icon: Icon(Icons.save),
                        label: Text('Lưu thông tin'),
                        style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44), backgroundColor: Colors.blue[700], foregroundColor: Colors.white),
                      )
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 20),

            // Card 2: Đổi mật khẩu (ĐÃ DI CHUYỂN XUỐNG DƯỚI)
            _buildPasswordChangeCard(),
          ],
        ),
      ),
      bottomNavigationBar: PatientBottomNavBar(currentIndex: 3),
    );
  }

  // === WIDGET MỚI: ĐỔI MẬT KHẨU ===
  Widget _buildPasswordChangeCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKeyPass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('🔐 Đổi mật khẩu', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              SizedBox(height: 16),
              _buildTextField('Mật khẩu hiện tại', controller: _oldPasswordController, isPassword: true),
              _buildTextField('Mật khẩu mới', controller: _newPasswordController, isPassword: true, validator: (v) => v != null && v.length < 6 ? 'Mật khẩu tối thiểu 6 ký tự' : null),
              _buildTextField('Xác nhận mật khẩu mới', controller: _confirmPasswordController, isPassword: true, validator: (v) => v != _newPasswordController.text ? 'Mật khẩu không khớp' : null),
              SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _handleChangePassword,
                icon: FaIcon(FontAwesomeIcons.key, size: 20),
                label: Text('Đổi mật khẩu'),
                style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44), backgroundColor: Colors.red[600], foregroundColor: Colors.white),
              )
            ],
          ),
        ),
      ),
    );
  }


  // (Copy 3 hàm helper: _buildTextField, _buildDropdown, _buildDateField)
  Widget _buildTextField(String label, {TextEditingController? controller, bool isPassword = false, String? hint, bool isRequired = true, TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator, bool readOnly = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          filled: readOnly,
          fillColor: readOnly ? Colors.grey[100] : Colors.white,
          suffixIcon: isPassword ? Icon(Icons.visibility_off) : null,
        ),
        obscureText: isPassword,
        validator: validator ?? (value) {
          if (isRequired && (value == null || value.isEmpty)) return '$label là bắt buộc';
          return null;
        },
      ),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? currentValue, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
        value: currentValue,
        items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
        onChanged: onChanged,
        validator: (v) => v == null || v.isEmpty ? 'Vui lòng chọn $label' : null,
      ),
    );
  }

  Widget _buildDateField(BuildContext context, String label, DateTime? date, Function(DateTime?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        readOnly: true,
        controller: TextEditingController(
          text: date == null ? '' : DateFormat('dd/MM/yyyy').format(date),
        ),
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          suffixIcon: Icon(Icons.calendar_today),
        ),
        onTap: () async {
          DateTime? picked = await showDatePicker(
            context: context,
            initialDate: date ?? DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (picked != null) onChanged(picked);
        },
        validator: (v) => (v == null || v.isEmpty) && label == 'Ngày sinh' ? '$label là bắt buộc' : null,
      ),
    );
  }
}