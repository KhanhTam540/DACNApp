// lib/screens/nhansu/phieu_xet_nghiem_ns_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../../../auth/auth_provider.dart';
import '../../../services/api_client.dart';
// THÊM: Import cho upload
import 'dart:io';
import 'package:image_picker/image_picker.dart';

// --- MODELS ---
class YeuCauSimple {
  final String maYeuCau;
  final String maBN;
  YeuCauSimple({required this.maYeuCau, required this.maBN});
  factory YeuCauSimple.fromJson(Map<String, dynamic> json) => YeuCauSimple(maYeuCau: json['maYeuCau'], maBN: json['maBN']);
}
class XetNghiemSimple {
  final String maXN;
  final String tenXN;
  XetNghiemSimple({required this.maXN, required this.tenXN});
  factory XetNghiemSimple.fromJson(Map<String, dynamic> json) => XetNghiemSimple(maXN: json['maXN'], tenXN: json['tenXN']);
}
class HSBASimple {
  final String maHSBA;
  final String maBN;
  HSBASimple({required this.maHSBA, required this.maBN});
  factory HSBASimple.fromJson(Map<String, dynamic> json) => HSBASimple(maHSBA: json['maHSBA'], maBN: json['maBN']);
}
class PhieuXNModel {
  final String maPhieuXN;
  final String maYeuCau;
  final String? tenXN;
  final String maHSBA;
  final String ngay;
  final String? ketQua;
  final String? ghiChu;
  final String? tenNguoiNhap;

  PhieuXNModel({
    required this.maPhieuXN, required this.maYeuCau, this.tenXN, required this.maHSBA, required this.ngay, this.ketQua, this.ghiChu, this.tenNguoiNhap,
  });

  factory PhieuXNModel.fromJson(Map<String, dynamic> json) {
    String fNgay = json['ngayThucHien'] ?? '';
    try {
      fNgay = DateFormat('yyyy-MM-dd').format(DateTime.parse(json['ngayThucHien']).toLocal());
    } catch (_) {}

    return PhieuXNModel(
      maPhieuXN: json['maPhieuXN'],
      maYeuCau: json['maYeuCau'],
      tenXN: json['XetNghiem']?['tenXN'] ?? 'N/A',
      maHSBA: json['maHSBA'] ?? 'N/A',
      ngay: fNgay,
      ketQua: json['ketQua'],
      ghiChu: json['ghiChu'],
      tenNguoiNhap: json['NhanSuYTe']?['hoTen'] ?? 'N/A',
    );
  }
}
// --- END MODELS ---

class PhieuXetNghiemNSScreen extends StatefulWidget {
  @override
  _PhieuXetNghiemNSScreenState createState() => _PhieuXetNghiemNSScreenState();
}

class _PhieuXetNghiemNSScreenState extends State<PhieuXetNghiemNSScreen> {
  final ApiClient _api = ApiClient();
  final _formKey = GlobalKey<FormState>();
  final _ketQuaController = TextEditingController();
  final _ghiChuController = TextEditingController();

  List<PhieuXNModel> _list = [];
  List<YeuCauSimple> _dsYeuCau = [];
  List<XetNghiemSimple> _dsXN = [];
  List<HSBASimple> _dsHSBA = [];
  bool _isLoading = true;

  // Form State
  String? _selectedYeuCau;
  String? _selectedXN;
  String? _selectedHSBA;
  DateTime _selectedDate = DateTime.now();

  // THÊM: State và Controller cho chức năng Upload
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  // KẾT THÚC THÊM


  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final responses = await Future.wait([
        _api.get('/phieuxetnghiem'), // List Phiếu đã có
        _api.get('/yeucauxetnghiem'), // List Yêu cầu
        _api.get('/xetnghiem'), // List Xét nghiệm
        _api.get('/hsba'), // List HSBA
      ]);

      setState(() {
        _list = (jsonDecode(responses[0].body)['data'] as List).map((j) => PhieuXNModel.fromJson(j)).toList();
        _dsYeuCau = (jsonDecode(responses[1].body)['data'] as List).map((j) => YeuCauSimple.fromJson(j)).toList();
        _dsXN = (jsonDecode(responses[2].body)['data'] as List).map((j) => XetNghiemSimple.fromJson(j)).toList();
        _dsHSBA = (jsonDecode(responses[3].body)['data'] as List).map((j) => HSBASimple.fromJson(j)).toList();
      });

    } catch (e) {
      _showError('Lỗi tải dữ liệu: $e');
    } finally {
      setState(() => _isLoading = false);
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

  // THÊM: Hàm chọn ảnh
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }
  // KẾT THÚC THÊM

  // SỬA: HÀM TẠO PHIẾU HOÀN CHỈNH (Ghi 1 lần)
  Future<void> _handleCreatePhieuHoanChinh() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedYeuCau == null || _selectedXN == null || _selectedHSBA == null) {
      _showError("Vui lòng chọn đủ Yêu cầu, Xét nghiệm và HSBA.");
      return;
    }

    final payload = {
      'maYeuCau': _selectedYeuCau,
      'maXN': _selectedXN,
      'maHSBA': _selectedHSBA,
      'ngayThucHien': DateFormat('yyyy-MM-dd').format(_selectedDate),
      'ghiChu': _ghiChuController.text,
      'ketQua': _ketQuaController.text,
    };

    setState(() => _isLoading = true);
    final endpoint = '/phieuxetnghiem'; // Endpoint chính

    try {
      dynamic response;
      if (_selectedImage != null) {
        // Dùng MULTIPART
        final Map<String, String> fields = payload.map((k, v) => MapEntry(k, v?.toString() ?? ''));

        response = await _api.postMultipart(
          endpoint,
          fields,
          file: _selectedImage,
          fileFieldName: 'file', // <--- SỬA THÀNH 'file'
        );
      } else {
        // Dùng JSON POST
        response = await _api.post(endpoint, payload);
      }

      if (response.statusCode == 201) {
        _showSuccess('✅ Đã lưu Phiếu Hoàn Chỉnh (Block) thành công!');
        _loadAllData();
        _formKey.currentState?.reset();
        _ketQuaController.clear();
        _ghiChuController.clear();
        setState(() {
          _selectedYeuCau = null;
          _selectedXN = null;
          _selectedHSBA = null;
          _selectedDate = DateTime.now();
          _selectedImage = null; // Reset ảnh
        });
      } else {
        String errorMessage = 'Lỗi lưu phiếu: ${response.statusCode}';
        try {
          final errorBody = jsonDecode(response.body);
          errorMessage = errorBody['message'] ?? errorMessage;
        } catch (_) {}
        _showError(errorMessage);
      }
    } catch (e) {
      _showError('Lỗi kết nối: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Phiếu Xét nghiệm (NS)'),
        backgroundColor: Colors.indigo[700], // Màu XN
        actions: [
          IconButton(icon: Icon(FontAwesomeIcons.house, color: Colors.white, size: 20), tooltip: 'Trang chủ', onPressed: () => context.go('/xetnghiem')),
          IconButton(icon: Icon(FontAwesomeIcons.rightFromBracket, color: Colors.white, size: 20), tooltip: 'Đăng xuất', onPressed: () async {
            await Provider.of<AuthProvider>(context, listen: false).logout();
            context.go('/login');
          }),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- FORM GHI PHIẾU HOÀN CHỈNH ---
            Text('📄 Phiếu xét nghiệm (Nhân viên XN)', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Hàng 1: Dropdowns và Ngày
                      Row(
                        children: [
                          Expanded(child: _buildDropdown(
                              'Chọn Yêu cầu', _dsYeuCau.map((e) => DropdownMenuItem(value: e.maYeuCau, child: Text(e.maYeuCau))).toList(), (v) => setState(() => _selectedYeuCau = v), _selectedYeuCau)),
                          SizedBox(width: 8),
                          Expanded(child: _buildDropdown(
                              'Chọn Xét nghiệm', _dsXN.map((e) => DropdownMenuItem(value: e.maXN, child: Text(e.tenXN))).toList(), (v) => setState(() => _selectedXN = v), _selectedXN)),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildDropdown(
                              'Chọn HSBA', _dsHSBA.map((e) => DropdownMenuItem(value: e.maHSBA, child: Text(e.maHSBA))).toList(), (v) => setState(() => _selectedHSBA = v), _selectedHSBA)),
                          SizedBox(width: 8),
                          Expanded(child: _buildDateField(context)),
                        ],
                      ),
                      SizedBox(height: 16),

                      // Hàng 2: Kết quả
                      TextFormField(
                        controller: _ketQuaController,
                        decoration: InputDecoration(labelText: 'Kết quả xét nghiệm', border: OutlineInputBorder()),
                        maxLines: 3,
                        validator: (v) => v!.isEmpty ? 'Vui lòng nhập kết quả' : null,
                      ),
                      SizedBox(height: 12),

                      // Hàng 3: Ghi chú
                      TextFormField(
                        controller: _ghiChuController,
                        decoration: InputDecoration(labelText: 'Ghi chú', border: OutlineInputBorder()),
                        maxLines: 2,
                      ),

                      // THÊM: Vùng chọn ảnh
                      SizedBox(height: 16),
                      Text('Hình ảnh Kết quả XN (Tùy chọn):', style: TextStyle(fontWeight: FontWeight.w500)),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _pickImage,
                              icon: Icon(Icons.photo_library),
                              label: Text(_selectedImage == null ? 'Chọn ảnh' : 'Đổi ảnh'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey[200],
                                foregroundColor: Colors.black87,
                              ),
                            ),
                          ),
                          if (_selectedImage != null) ...[
                            SizedBox(width: 10),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Flexible(child: Text('Đã chọn: ${_selectedImage!.path.split('/').last}', overflow: TextOverflow.ellipsis)),
                                  IconButton(
                                    icon: Icon(Icons.close, color: Colors.red),
                                    onPressed: () => setState(() => _selectedImage = null),
                                  ),
                                ],
                              ),
                            ),
                          ]
                        ],
                      ),
                      // KẾT THÚC THÊM

                      SizedBox(height: 20),

                      // Nút Lưu
                      ElevatedButton.icon(
                        onPressed: _handleCreatePhieuHoanChinh,
                        icon: Icon(Icons.save),
                        label: Text('Lưu Phiếu Hoàn Chỉnh (Ghi 1 lần)'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(double.infinity, 48),
                          backgroundColor: Colors.blue[800],
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 30),

            // --- BẢNG DANH SÁCH PHIẾU ĐÃ CÓ ---
            Text('Lịch sử Phiếu Xét nghiệm', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            _buildListPhieu(),
          ],
        ),
      ),
    );
  }
// ... (Các hàm helper khác giữ nguyên)

  Widget _buildDropdown(String label, List<DropdownMenuItem<String>> items, Function(String?) onChanged, String? currentValue) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder()),
      value: currentValue,
      items: items,
      onChanged: onChanged,
      validator: (v) => v == null ? 'Vui lòng chọn' : null,
    );
  }

  Widget _buildDateField(BuildContext context) {
    return TextFormField(
      readOnly: true,
      controller: TextEditingController(
        text: DateFormat('dd/MM/yyyy').format(_selectedDate),
      ),
      decoration: InputDecoration(labelText: 'Ngày thực hiện', border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_today)),
      onTap: () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (picked != null) setState(() => _selectedDate = picked);
      },
      validator: (v) => v!.isEmpty ? 'Bắt buộc' : null,
    );
  }

  Widget _buildListPhieu() {
    if (_list.isEmpty) {
      return Center(child: Text('Không có phiếu xét nghiệm nào.'));
    }

    // SỬ DỤNG DATATABLE ĐỂ HIỂN THỊ DỮ LIỆU CÓ CẤU TRÚC
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 18,
          dataRowHeight: 50,
          headingRowColor: MaterialStateProperty.all(Colors.indigo[50]),
          columns: [
            DataColumn(label: Text('Mã')),
            DataColumn(label: Text('YC')),
            DataColumn(label: Text('Xét nghiệm')),
            DataColumn(label: Text('HSBA')),
            DataColumn(label: Text('Ngày')),
            DataColumn(label: Text('Kết quả')),
            DataColumn(label: Text('Người nhập')),
            DataColumn(label: Text('Xoá')),
          ],
          rows: _list.map((phieu) => DataRow(cells: [
            DataCell(Text(phieu.maPhieuXN.substring(0, 7))),
            DataCell(Text(phieu.maYeuCau.substring(0, 7))),
            DataCell(Text(phieu.tenXN ?? '-')),
            DataCell(Text(phieu.maHSBA)),
            DataCell(Text(phieu.ngay)),
            DataCell(Text(phieu.ketQua ?? '-')),
            DataCell(Text(phieu.tenNguoiNhap ?? '-')),
            DataCell(IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () {
                // Không thể xóa phiếu đã ghi vào Blockchain!
              },
            )),
          ])).toList(),
        ),
      ),
    );
  }
}