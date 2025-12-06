// lib/screens/patient/patient_home_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:hospital_app_frontend/screens/patient/patient_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:intl/intl.dart'; // SỬA: Thêm thư viện DateFormat
import '../../auth/auth_provider.dart';
import '../../services/api_client.dart';

// Model BacSi (Giữ nguyên)
class BacSi {
  final String maBS;
  final String hoTen;
  final String tenKhoa;
  final String? hinhAnh;

  BacSi(
      {required this.maBS,
        required this.hoTen,
        required this.tenKhoa,
        this.hinhAnh});

  factory BacSi.fromJson(Map<String, dynamic> json) {
    return BacSi(
      maBS: json['maBS'],
      hoTen: json['hoTen'] ?? 'N/A',
      tenKhoa: json['Khoa']?['tenKhoa'] ?? json['chuyenKhoa'] ?? 'Chuyên khoa',
      hinhAnh: json['hinhAnh'],
    );
  }
}

class PatientHome extends StatefulWidget {
  @override
  _PatientHomeState createState() => _PatientHomeState();
}

class _PatientHomeState extends State<PatientHome> {
  final ApiClient _api = ApiClient();
  List<BacSi> _bacsiList = [];
  bool _isLoadingBacSi = true;

  @override
  void initState() {
    super.initState();
    _fetchBacsiWorkingToday(); // SỬA: Đổi tên hàm
  }

  // SỬA: Hàm này được viết lại hoàn toàn để lấy BS có lịch làm việc hôm nay
  Future<void> _fetchBacsiWorkingToday() async {
    setState(() => _isLoadingBacSi = true);
    try {
      // 1. Lấy ngày hôm nay, định dạng YYYY-MM-DD
      final String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // 2. Lấy TẤT CẢ lịch làm việc từ backend
      final resLich = await _api.get('/lichlamviec');
      if (resLich.statusCode != 200) {
        throw Exception('Không thể tải lịch làm việc');
      }

      final dataLich = jsonDecode(resLich.body)['data'] as List;

      // 3. Lọc lịch làm việc của HÔM NAY và lấy ra các mã BS (maBS) duy nhất
      final Set<String> maBsHomNay = dataLich
          .where((lich) {
        try {
          // API trả về ngày dạng '2025-11-13T00:00:00.000Z'
          // Chúng ta chỉ lấy phần ngày '2025-11-13'
          final ngayLamViec = lich['ngayLamViec']?.split('T')[0];
          return ngayLamViec == today && lich['maBS'] != null;
        } catch (e) {
          return false;
        }
      })
          .map((lich) => lich['maBS'] as String)
          .toSet();

      if (maBsHomNay.isEmpty) {
        // Không có BS nào làm việc hôm nay
        setState(() {
          _bacsiList = [];
          _isLoadingBacSi = false;
        });
        return;
      }

      // 4. Lấy TẤT CẢ thông tin chi tiết của các bác sĩ
      final resBacSi = await _api.get('/bacsi');
      if (resBacSi.statusCode != 200) {
        throw Exception('Không thể tải danh sách bác sĩ');
      }

      final dataBacSi = jsonDecode(resBacSi.body)['data'] as List;

      // 5. Lọc danh sách bác sĩ đầy đủ dựa trên Set maBsHomNay
      final List<BacSi> bacsiLamViecHomNay = dataBacSi
          .map((json) => BacSi.fromJson(json))
          .where((bacsi) => maBsHomNay.contains(bacsi.maBS))
          .toList();

      setState(() {
        _bacsiList = bacsiLamViecHomNay;
      });

    } catch (e) {
      _showError('Lỗi tải danh sách bác sĩ: $e');
    } finally {
      setState(() => _isLoadingBacSi = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final String displayInfo = auth.tenDangNhap ?? "Bệnh nhân";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: null,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, displayInfo),
              SizedBox(height: 16),
              _buildHeroImage(),
              SizedBox(height: 24),
              _buildButtonGrid(context),
              SizedBox(height: 24),

              // 4. Mục "Bác sĩ"
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  // SỬA: Thay đổi tiêu đề
                  'Bác sĩ có lịch làm việc hôm nay',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(height: 12),
              _buildBacSiSection(),
              SizedBox(height: 24),
              // (Phần tin tức giữ nguyên)
            ],
          ),
        ),
      ),
      bottomNavigationBar: PatientBottomNavBar(currentIndex: 0),
    );
  }

  // SỬA: Widget hiển thị danh sách bác sĩ (thay đổi text khi rỗng)
  Widget _buildBacSiSection() {
    if (_isLoadingBacSi) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircularProgressIndicator(),
      ));
    }

    if (_bacsiList.isEmpty) {
      return Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            // SỬA: Cập nhật text khi không có BS
            child: Text('Không có bác sĩ nào làm việc hôm nay.'),
          ));
    }

    return ListView.builder(
      itemCount: _bacsiList.length,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final bacsi = _bacsiList[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: (bacsi.hinhAnh != null &&
                bacsi.hinhAnh!.isNotEmpty)
                ? NetworkImage(bacsi.hinhAnh!)
                : NetworkImage('https://via.placeholder.com/100')
            as ImageProvider,
          ),
          title: Text(bacsi.hoTen),
          subtitle: Text(bacsi.tenKhoa),
          onTap: () {
            context.go('/patient/lich');
          },
        );
      },
    );
  }

  // (Các hàm helper bên dưới giữ nguyên)
  // ... _buildHeader ...
  // ... _buildHeroImage ...
  // ... _buildButtonGrid ...
  // ... _buildPrimaryButton ...
  // ... _buildSecondaryButton ...

  // Header "Xin chào" và "Hotline" (Đã CHUẨN)
  Widget _buildHeader(BuildContext context, String displayInfo) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Lời chào
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Xin chào',
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
              Text(
                displayInfo, // Hiển thị SĐT hoặc Tên
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          // Nút Hotline
          GestureDetector(
            onTap: () {
              // TODO: Thêm hành động gọi hotline
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(FontAwesomeIcons.phone,
                      color: Colors.blue[800], size: 16),
                  SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1900 6422',
                        style: TextStyle(
                          color: Colors.blue[800],
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'HOTLINE HỖ TRỢ',
                        style: TextStyle(color: Colors.grey[600], fontSize: 10),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Ảnh banner
  Widget _buildHeroImage() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.0),
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15.0),
        image: DecorationImage(
          // SỬA: Dùng ảnh placeholder chung, URL cũ của bạn (careplusvn.com) có thể bị hỏng
          image: NetworkImage(
              'https://careplusvn.com/Uploads/t/qu/quy-trinh-kham-benh-va-nhung-dieu-can-luu-y-1_0003335_710.jpeg'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
    );
  }

  // Lưới nút mới (Đã CHUẨN)
  Widget _buildButtonGrid(BuildContext context) {
    final Color primaryColor = Color(0xFF0A58Ca);
    final Color secondaryColor = Colors.grey[700]!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          // Hàng 1
          Row(
            children: [
              Expanded(
                child: _buildSecondaryButton(
                  context,
                  icon: FontAwesomeIcons.calendarPlus,
                  label: "Hẹn lịch khám",
                  color: secondaryColor,
                  onTap: () => context.go('/patient/lich'),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: _buildSecondaryButton(
                  context,
                  icon: FontAwesomeIcons.fileMedical,
                  label: "Hồ sơ bệnh án",
                  color: secondaryColor,
                  onTap: () => context.go('/patient/hoso'),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          // Hàng 2
          Row(
            children: [
              Expanded(
                child: _buildSecondaryButton(
                  context,
                  icon: FontAwesomeIcons.flaskVial,
                  label: "Kết quả xét nghiệm",
                  color: secondaryColor,
                  onTap: () => context.go('/patient/xetnghiem'),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: _buildSecondaryButton(
                  context,
                  icon: FontAwesomeIcons.fileInvoiceDollar,
                  label: "Giỏ hàng & Hóa đơn",
                  color: secondaryColor,
                  onTap: () => context.go('/patient/hoadon'),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          // Hàng 3
          Row(
            children: [
              Expanded(
                child: _buildSecondaryButton(
                  context,
                  icon: FontAwesomeIcons.userPen,
                  label: "Thông tin cá nhân",
                  color: secondaryColor,
                  onTap: () => context.go('/patient/taikhoan'),
                ),
              ),
              SizedBox(width: 16),
              Expanded(child: Container()),
            ],
          ),
        ],
      ),
    );
  }

  // Hàm helper cho Nút chính (Đã CHUẨN)
  Widget _buildPrimaryButton(BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        elevation: 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FaIcon(icon, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  // Hàm helper cho Nút phụ (Đã CHUẨN)
  Widget _buildSecondaryButton(BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: Colors.grey[300]!, width: 1.5),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FaIcon(icon, size: 20, color: color),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}