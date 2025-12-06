// lib/screens/patient/gio_hang_hoa_don_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_client.dart';
import '../../auth/auth_provider.dart';

// (Models)
class HoaDon {
  final String maHD;
  final double tongTien;
  final String trangThai;
  final String ngayLap;
  HoaDon({required this.maHD, required this.tongTien, required this.trangThai, required this.ngayLap});

  factory HoaDon.fromJson(Map<String, dynamic> json) {
    String fNgay = json['ngayLap'] ?? '';
    try { fNgay = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(json['ngayLap'])); } catch (_) {}
    return HoaDon(
      maHD: json['maHD'],
      tongTien: double.tryParse(json['tongTien'].toString()) ?? 0.0,
      trangThai: json['trangThai'],
      ngayLap: fNgay,
    );
  }
}
class ChiTietGioHang {
  final String maCTGH;
  final String loaiDichVu;
  final String maDichVu;
  final double thanhTien;
  ChiTietGioHang({required this.maCTGH, required this.loaiDichVu, required this.maDichVu, required this.thanhTien});

  factory ChiTietGioHang.fromJson(Map<String, dynamic> json) {
    return ChiTietGioHang(
      maCTGH: json['maCTGH'],
      loaiDichVu: json['loaiDichVu'],
      maDichVu: json['maDichVu'],
      thanhTien: double.tryParse(json['thanhTien'].toString()) ?? 0.0,
    );
  }
}

class GioHangHoaDonScreen extends StatefulWidget {
  @override
  _GioHangHoaDonScreenState createState() => _GioHangHoaDonScreenState();
}

class _GioHangHoaDonScreenState extends State<GioHangHoaDonScreen> {
  final ApiClient _api = ApiClient();
  String? _maBN;

  List<ChiTietGioHang> _cartItems = [];
  List<HoaDon> _hoaDonList = [];
  bool _isLoadingCart = true;
  bool _isLoadingHD = true;

  // Form thanh toán
  final _thanhToanFormKey = GlobalKey<FormState>();
  String? _selectedHD;
  String? _selectedPhuongThuc;
  double _tongTienHD = 0.0;

  @override
  void initState() {
    super.initState();
    _maBN = Provider.of<AuthProvider>(context, listen: false).maBN;
    if (_maBN != null) {
      _loadGioHang();
      _loadHoaDon();
    } else {
      setState(() {
        _isLoadingCart = false;
        _isLoadingHD = false;
      });
    }
  }

  Future<void> _loadGioHang() async {
    setState(() => _isLoadingCart = true);
    try {
      // API: GET /api/hoadon/giohang/:maBN
      final res = await _api.get('/hoadon/giohang/$_maBN');
      final data = jsonDecode(res.body)['data']['chiTiet'] as List;
      setState(() {
        _cartItems = data.map((json) => ChiTietGioHang.fromJson(json)).toList();
      });
    } catch (e) {
      _cartItems = []; // Không có giỏ hàng
    } finally {
      setState(() => _isLoadingCart = false);
    }
  }

  Future<void> _loadHoaDon() async {
    setState(() => _isLoadingHD = true);
    try {
      // API: GET /api/hoadon/myhoadon/:maBN
      final res = await _api.get('/hoadon/myhoadon/$_maBN');
      final data = jsonDecode(res.body)['data'] as List;
      setState(() {
        _hoaDonList = data.map((json) => HoaDon.fromJson(json)).toList();
      });
    } catch (e) {
      _hoaDonList = [];
    } finally {
      setState(() => _isLoadingHD = false);
    }
  }

  Future<void> _handleConfirmCart() async {
    try {
      // API: POST /api/hoadon/giohang/confirm
      final res = await _api.post('/hoadon/giohang/confirm', {'maBN': _maBN});
      if (res.statusCode == 201) {
        _showSuccess('Đã xác nhận giỏ hàng và tạo hóa đơn!');
        _loadGioHang();
        _loadHoaDon();
      } else {
        _showError(jsonDecode(res.body)['message'] ?? 'Lỗi xác nhận');
      }
    } catch(e) {
      _showError('Lỗi kết nối');
    }
  }

  Future<void> _handleThanhToan() async {
    if (!_thanhToanFormKey.currentState!.validate()) return;
    try {
      // API: POST /api/hoadon/thanhtoan
      await _api.post('/hoadon/thanhtoan', {
        'maHD': _selectedHD,
        'soTien': _tongTienHD,
        'phuongThuc': _selectedPhuongThuc,
      });
      // API: PUT /api/hoadon/:maHD
      await _api.put('/hoadon/$_selectedHD', {'trangThai': 'DA_THANH_TOAN'});

      _showSuccess('Thanh toán thành công!');
      setState(() {
        _selectedHD = null;
        _selectedPhuongThuc = null;
        _tongTienHD = 0.0;
      });
      _loadHoaDon();
    } catch(e) {
      _showError('Lỗi thanh toán');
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

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    double tongGioHang = _cartItems.fold(0, (sum, item) => sum + item.thanhTien);

    // SỬA: Thêm Scaffold và AppBar (Đã có sẵn trong file gốc)
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Giỏ hàng & Hóa đơn'),
        backgroundColor: Color(0xFF15803D), // Màu Bệnh nhân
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
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Giỏ hàng
            _buildCartSection(formatCurrency, tongGioHang),
            SizedBox(height: 24),
            // 2. Hóa đơn
            _buildInvoiceSection(formatCurrency),
            SizedBox(height: 24),
            // 3. Thanh toán (Hoàn thiện phần bị thiếu)
            _buildPaymentSection(formatCurrency),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSection(NumberFormat formatCurrency, double tongGioHang) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1️⃣ Giỏ hàng dịch vụ', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            if (_isLoadingCart) Center(child: CircularProgressIndicator())
            else if (_cartItems.isEmpty) Center(child: Text('Giỏ hàng trống.'))
            else ..._cartItems.map((item) => ListTile(
                leading: FaIcon(FontAwesomeIcons.cartShopping, size: 20, color: Colors.blue[700]),
                title: Text('${item.loaiDichVu}: ${item.maDichVu}'),
                trailing: Text(formatCurrency.format(item.thanhTien)),
              )),
            Divider(height: 20),
            Text('Tổng giỏ hàng: ${formatCurrency.format(tongGioHang)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 12),
            if (_cartItems.isNotEmpty)
              ElevatedButton.icon(
                onPressed: _handleConfirmCart,
                icon: Icon(Icons.check),
                label: Text('Xác nhận & Tạo Hóa đơn'),
                style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44), backgroundColor: Colors.orange, foregroundColor: Colors.white),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceSection(NumberFormat formatCurrency) {
    return Card(
        elevation: 2,
        child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('2️⃣ Hóa đơn', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  SizedBox(height: 12),
                  if (_isLoadingHD) Center(child: CircularProgressIndicator())
                  else if (_hoaDonList.isEmpty) Center(child: Text('Không có hóa đơn nào.'))
                  else ..._hoaDonList.map((hd) => ListTile(
                      leading: FaIcon(FontAwesomeIcons.fileInvoice, color: hd.trangThai == 'DA_THANH_TOAN' ? Colors.green : Colors.red),
                      title: Text(hd.maHD, style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(hd.ngayLap),
                      trailing: Text(
                        '${formatCurrency.format(hd.tongTien)} (${hd.trangThai})',
                        style: TextStyle(color: hd.trangThai == 'DA_THANH_TOAN' ? Colors.green : Colors.red, fontWeight: FontWeight.w500),
                      ),
                    )),
                ]
            )
        )
    );
  }

  // --- HOÀN THIỆN PHẦN BỊ THIẾU ---
  Widget _buildPaymentSection(NumberFormat formatCurrency) {
    // Lọc ra các hóa đơn chưa thanh toán
    final fHoaDonChuaThanhToan = _hoaDonList.where((hd) => hd.trangThai == 'CHUA_THANH_TOAN').toList();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _thanhToanFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('3️⃣ Thanh toán Hóa đơn', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: InputDecoration(labelText: 'Chọn hóa đơn cần thanh toán', border: OutlineInputBorder()),
                value: _selectedHD,
                items: fHoaDonChuaThanhToan.map((hd) => DropdownMenuItem(
                  value: hd.maHD,
                  child: Text('${hd.maHD} - ${formatCurrency.format(hd.tongTien)}'),
                )).toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedHD = v;
                    _tongTienHD = fHoaDonChuaThanhToan.firstWhere((hd) => hd.maHD == v).tongTien;
                  });
                },
                validator: (v) => v == null ? 'Vui lòng chọn hóa đơn' : null,
              ),

              SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: InputDecoration(labelText: 'Phương thức thanh toán', border: OutlineInputBorder()),
                value: _selectedPhuongThuc,
                items: ['TIEN_MAT', 'CHUYEN_KHOAN', 'THE_TIN_DUNG'].map((pt) => DropdownMenuItem(
                  value: pt,
                  child: Text(pt.replaceAll('_', ' ')),
                )).toList(),
                onChanged: (v) => setState(() => _selectedPhuongThuc = v),
                validator: (v) => v == null ? 'Vui lòng chọn PTTT' : null,
              ),

              SizedBox(height: 16),

              Text('Số tiền thanh toán: ${formatCurrency.format(_tongTienHD)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),

              SizedBox(height: 16),

              ElevatedButton.icon(
                onPressed: _selectedHD == null ? null : _handleThanhToan,
                icon: Icon(Icons.payment),
                label: Text('Xác nhận Thanh toán'),
                style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 44), backgroundColor: Colors.green, foregroundColor: Colors.white),
              )
            ],
          ),
        ),
      ),
    );
  }
}