// lib/screens/patient/ket_qua_xet_nghiem_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_client.dart';
import '../../auth/auth_provider.dart';
// SỬA: Import thanh bottom nav
import 'patient_bottom_nav_bar.dart';

// Model
class PhieuXN {
  final String maPhieuXN;
  final String? tenXN;
  final String? tenLoai;
  final String? ketQua;
  final String? tenNS;
  final String ngayThucHien;

  PhieuXN({
    required this.maPhieuXN,
    this.tenXN,
    this.tenLoai,
    this.ketQua,
    this.tenNS,
    required this.ngayThucHien,
  });

  factory PhieuXN.fromJson(Map<String, dynamic> json) {
    String fNgay = json['ngayThucHien'] ?? '';
    try {
      // SỬA: Dùng toLocal() để xử lý múi giờ
      fNgay = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(json['ngayThucHien']).toLocal());
    } catch (_) {}

    return PhieuXN(
      maPhieuXN: json['maPhieuXN'],
      tenXN: json['XetNghiem']?['tenXN'] ?? 'N/A',
      // SỬA: Đảm bảo key 'LoaiXetNghiem' đúng (nếu có)
      tenLoai: json['XetNghiem']?['LoaiXetNghiem']?['tenLoai'] ?? 'N/A',
      ketQua: json['ketQua'], // Giữ nguyên, có thể null
      tenNS: json['NhanSuYTe']?['hoTen'] ?? 'N/A',
      ngayThucHien: fNgay,
    );
  }
}

class KetQuaXetNghiemScreen extends StatefulWidget {
  @override
  _KetQuaXetNghiemScreenState createState() => _KetQuaXetNghiemScreenState();
}

class _KetQuaXetNghiemScreenState extends State<KetQuaXetNghiemScreen> {
  final ApiClient _api = ApiClient();
  List<PhieuXN> _list = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final maBN = Provider.of<AuthProvider>(context, listen: false).maBN;
    if (maBN == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // API: GET /api/phieuxetnghiem
      final response = await _api.get('/phieuxetnghiem');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'] as List;
        setState(() {
          // === SỬA LỖI TẠI ĐÂY ===
          // Xóa điều kiện '&& item['ketQua'] != null'
          _list = data
              .where((item) => item['YeuCau']?['maBN'] == maBN)
              .map((json) => PhieuXN.fromJson(json))
              .toList();
          // === KẾT THÚC SỬA ===
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi tải dữ liệu: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Kết quả xét nghiệm'),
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
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _list.isEmpty
          ? Center(child: Text('Bạn chưa có kết quả xét nghiệm nào.'))
          : RefreshIndicator( // Thêm RefreshIndicator
        onRefresh: _fetchData,
        child: ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: _list.length,
          itemBuilder: (context, index) {
            final item = _list[index];
            return Card(
              margin: EdgeInsets.only(bottom: 10),
              elevation: 2,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange[100],
                  child: FaIcon(FontAwesomeIcons.flaskVial, color: Colors.orange[700], size: 20),
                ),
                title: Text(item.tenXN ?? 'N/A', style: TextStyle(fontWeight: FontWeight.bold)),
                // SỬA: Hiển thị 'Chưa có' nếu ketQua là null
                subtitle: Text('Kết quả: ${item.ketQua ?? "Chưa có"}\nNgười TH: ${item.tenNS ?? "N/A"}'),
                trailing: Text(item.ngayThucHien),
                isThreeLine: true,
              ),
            );
          },
        ),
      ),
      // SỬA: Thêm Bottom Nav Bar
      bottomNavigationBar: PatientBottomNavBar(currentIndex: 2), // index 2 là Hồ sơ
    );
  }
}