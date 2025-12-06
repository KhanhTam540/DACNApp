// lib/screens/patient/lich_hen_bn_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:go_router/go_router.dart';
import '../../services/api_client.dart';
import '../../auth/auth_provider.dart';
import 'patient_bottom_nav_bar.dart'; // Import thanh điều hướng

// --- BẮT ĐẦU MODELS ---
class Khoa {
  final String maKhoa;
  final String tenKhoa;
  Khoa({required this.maKhoa, required this.tenKhoa});
  factory Khoa.fromJson(Map<String, dynamic> json) => Khoa(maKhoa: json['maKhoa'], tenKhoa: json['tenKhoa']);
}

class BacSi {
  final String maBS;
  final String hoTen;
  final String maKhoa;
  BacSi({required this.maBS, required this.hoTen, required this.maKhoa});
  factory BacSi.fromJson(Map<String, dynamic> json) => BacSi(maBS: json['maBS'], hoTen: json['hoTen'], maKhoa: json['maKhoa']);
}

class LichHenModel {
  final String maLich;
  final String? tenBS;
  final String? phong; // Thêm trường phòng
  final String? ghiChu; // Thêm trường ghi chú
  final String ngayKham;
  final String gioKham;
  final String trangThai; // Thêm trạng thái

  LichHenModel({
    required this.maLich,
    this.tenBS,
    this.phong,
    this.ghiChu,
    required this.ngayKham,
    required this.gioKham,
    this.trangThai = 'CHO_THANH_TOAN', // Mặc định là chờ TT
  });

  factory LichHenModel.fromJson(Map<String, dynamic> json) {
    String formattedDate = json['ngayKham'] ?? '';
    try {
      formattedDate = DateFormat('dd/MM/yyyy').format(DateTime.parse(json['ngayKham']));
    } catch (_) {}

    return LichHenModel(
      maLich: json['maLich'],
      tenBS: json['BacSi']?['hoTen'] ?? 'N/A',
      phong: json['phong'] ?? '-', // Lấy phòng
      ghiChu: json['ghiChu'] ?? 'N/A', // Lấy ghi chú
      ngayKham: formattedDate,
      gioKham: json['gioKham'] ?? '--:--',
      trangThai: json['trangThai'] ?? 'CHO_THANH_TOAN',
    );
  }
}
// --- KẾT THÚC MODELS ---


class LichHenBNScreen extends StatefulWidget {
  @override
  _LichHenBNScreenState createState() => _LichHenBNScreenState();
}

class _LichHenBNScreenState extends State<LichHenBNScreen> {
  final ApiClient _api = ApiClient();
  String? _maBN;

  // State cho Form
  final _formKey = GlobalKey<FormState>();
  bool _isLoadingForm = true;
  bool _isSubmitting = false;
  List<Khoa> _khoaList = [];
  List<BacSi> _allBacSiList = [];
  String? _selectedKhoa;
  String? _selectedBacSi;
  String? _selectedGio;
  String? _selectedPhut;
  DateTime? _selectedDate;

  // ✅ CONTROLLERS MỚI CHO LOGIC ĐẶT LỊCH
  final _trieuChungController = TextEditingController();
  final _maGioiThieuController = TextEditingController();

  // Danh sách bác sĩ đã lọc theo Khoa (dùng cho dropdown)
  List<BacSi> get _filteredBacSiList {
    if (_selectedKhoa == null) return [];

    final maGioiThieuTrimmed = _maGioiThieuController.text.trim();
    // Sử dụng _isMaGioiThieuValid an toàn hơn
    final isMaGTValid = _isMaGioiThieuValid(maGioiThieuTrimmed);

    // 1. Lọc theo Khoa
    final byKhoa = _allBacSiList.where((bs) => bs.maKhoa == _selectedKhoa).toList();

    // 2. Nếu mã giới thiệu hợp lệ, chỉ hiển thị BS đó
    if (isMaGTValid) {
      return byKhoa.where((bs) => bs.maBS == maGioiThieuTrimmed).toList();
    }

    // 3. Nếu mã giới thiệu không hợp lệ, không hiển thị gì (vì ô chọn disabled)
    return [];
  }

  // Danh sách giờ/phút
  final List<String> _gioOptions = ["07", "08", "09", "10", "11", "13", "14", "15", "16", "17"];
  final List<String> _phutOptions = ["00", "15", "30", "45"];


  // State cho List
  List<LichHenModel> _lichList = [];
  bool _isLoadingList = true;

  @override
  void initState() {
    super.initState();
    _maBN = Provider.of<AuthProvider>(context, listen: false).maBN;
    _selectedDate = DateTime.now();
    _loadAllData();
  }

  @override
  void dispose() {
    _trieuChungController.dispose();
    _maGioiThieuController.dispose();
    super.dispose();
  }

  // ✅ HÀM KIỂM TRA MÃ GIỚI THIỆU TỒN TẠI VÀ KHỚP
  bool _isMaGioiThieuValid(String ma) {
    if (_allBacSiList.isEmpty) return false;
    if (ma.trim().isEmpty) return false;

    final maGioiThieuTrimmed = ma.trim();
    // Kiểm tra xem mã nhập vào có trùng với maBS của bất kỳ bác sĩ nào trong danh sách không
    return _allBacSiList.any((bs) => bs.maBS == maGioiThieuTrimmed);
  }


  // Hàm tải tất cả dữ liệu cho cả form và list
  Future<void> _loadAllData() async {
    if (_maBN == null) {
      _showError("Không tìm thấy mã bệnh nhân. Vui lòng đăng nhập lại.");
      setState(() { _isLoadingForm = false; _isLoadingList = false; });
      return;
    }
    await Future.wait([
      _fetchDropdownData(),
      _fetchLichHen(),
    ]);
  }

  // Tải dữ liệu cho Form (Khoa, Bác Sĩ)
  Future<void> _fetchDropdownData() async {
    setState(() => _isLoadingForm = true);
    try {
      final responses = await Future.wait([
        _api.get('/khoa'),
        _api.get('/bacsi'),
      ]);

      if (!mounted) return;
      setState(() {
        _khoaList = (jsonDecode(responses[0].body)['data'] as List).map((j) => Khoa.fromJson(j)).toList();
        _allBacSiList = (jsonDecode(responses[1].body)['data'] as List).map((j) => BacSi.fromJson(j)).toList();
        _isLoadingForm = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingForm = false);
      _showError('Lỗi tải dữ liệu form: $e');
    }
  }

  // Tải dữ liệu cho List (Lịch hẹn đã đặt)
  Future<void> _fetchLichHen() async {
    setState(() => _isLoadingList = true);
    try {
      final response = await _api.get('/lichkham/benhnhan/$_maBN');
      if (!mounted) return;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'] as List;
        setState(() {
          _lichList = data.map((json) => LichHenModel.fromJson(json)).toList();
        });
      } else {
        _showError("Lỗi tải lịch hẹn từ máy chủ.");
      }
    } catch (e) {
      _showError('Lỗi kết nối: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingList = false);
      }
    }
  }

  // Lọc bác sĩ khi chọn khoa
  void _onKhoaChanged(String? maKhoa) {
    if (maKhoa == null) return;

    final maGioiThieuTrimmed = _maGioiThieuController.text.trim();
    final isValid = _isMaGioiThieuValid(maGioiThieuTrimmed);
    String? newSelectedBacSi = _selectedBacSi;

    if (isValid) {
      final targetBS = _allBacSiList.firstWhere((bs) => bs.maBS == maGioiThieuTrimmed,
          orElse: () => BacSi(maBS: '', hoTen: '', maKhoa: ''));

      if (targetBS.maKhoa == maKhoa) {
        newSelectedBacSi = maGioiThieuTrimmed;
      } else {
        newSelectedBacSi = null; // Reset nếu BS được GT không thuộc khoa mới
        // Chỉ reset maBS đã chọn nếu nó không khớp với khoa mới
        if (_selectedBacSi != null) {
          final selectedDoctor = _allBacSiList.firstWhere((bs) => bs.maBS == _selectedBacSi);
          if (selectedDoctor.maKhoa != maKhoa) {
            _selectedBacSi = null;
          }
        }
      }
    } else {
      newSelectedBacSi = null; // Reset nếu mã GT không hợp lệ
    }

    setState(() {
      _selectedKhoa = maKhoa;
      _selectedBacSi = newSelectedBacSi;
    });
  }

  // ✅ HÀM XỬ LÝ KHI THAY ĐỔI MÃ GIỚI THIỆU
  void _onMaGioiThieuChanged(String value) {
    final maGioiThieu = value.trim();
    final isValid = _isMaGioiThieuValid(maGioiThieu);

    setState(() {
      _maGioiThieuController.text = value;

      if (!isValid) {
        // Nếu mã không hợp lệ, reset lựa chọn BS
        _selectedBacSi = null;
      } else {
        // Nếu mã hợp lệ, tự động chọn BS đó nếu BS đó thuộc khoa đang chọn
        final selectedDoctor = _allBacSiList.firstWhere(
                (bs) => bs.maBS == maGioiThieu,
            orElse: () => BacSi(maBS: '', hoTen: '', maKhoa: '')
        );

        if (_selectedKhoa != null && selectedDoctor.maKhoa == _selectedKhoa) {
          _selectedBacSi = selectedDoctor.maBS;
        } else {
          // Mã hợp lệ nhưng BS không thuộc khoa đã chọn
          if (_selectedKhoa != null) {
            final khoaName = _khoaList.firstWhere((k) => k.maKhoa == _selectedKhoa!).tenKhoa;
            _showError('BS ${maGioiThieu} không thuộc khoa $khoaName');
          }
          _selectedBacSi = null;
        }
      }
    });
  }

  // Xử lý Đặt lịch
  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate() || _maBN == null) return;
    if (_selectedGio == null || _selectedPhut == null || _selectedDate == null) {
      _showError("Vui lòng chọn đầy đủ ngày, giờ và phút.");
      return;
    }

    // --- BƯỚC KIỂM TRA THỜI GIAN 15 PHÚT ---
    final int hour = int.parse(_selectedGio!);
    final int minute = int.parse(_selectedPhut!);

    final DateTime appointmentTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      hour,
      minute,
    );

    final DateTime currentTimePlus15Minutes = DateTime.now().add(Duration(minutes: 15));

    if (appointmentTime.isBefore(currentTimePlus15Minutes)) {
      _showError("❌ Lịch hẹn phải được đặt trước ít nhất 15 phút so với thời gian hiện tại.");
      return;
    }
    // --- KẾT THÚC KIỂM TRA THỜI GIAN ---


    final ngayStr = DateFormat('yyyy-MM-dd').format(_selectedDate!);
    final gioStr = '${_selectedGio!}:${_selectedPhut!}';
    final maGioiThieu = _maGioiThieuController.text.trim();

    String maBSToSend = _selectedBacSi ?? '';
    String finalGhiChu = _trieuChungController.text.trim();

    final isValidMaGT = _isMaGioiThieuValid(maGioiThieu);

    if (isValidMaGT) {
      final extractedMaBS = maGioiThieu;

      if (maBSToSend.isNotEmpty && maBSToSend != extractedMaBS) {
        _showError('❌ Mã giới thiệu không khớp với Bác sĩ đã chọn.');
        return;
      }

      if (maBSToSend.isEmpty) {
        maBSToSend = extractedMaBS;
      }

      finalGhiChu = (finalGhiChu.isEmpty ? '' : finalGhiChu + ' ') + '[GT: $extractedMaBS]';

    } else if (maBSToSend.isNotEmpty) {
      _showError('❌ Vui lòng nhập mã giới thiệu hợp lệ để chọn bác sĩ thủ công.');
      return;

    } else {
      // Không có Mã GT và không chọn BS -> Tự động sắp xếp ở Backend
      maBSToSend = '';
    }


    setState(() => _isSubmitting = true);

    try {
      final payload = {
        'maBN': _maBN,
        'tenKhoa': _selectedKhoa,
        'maBS': maBSToSend,
        'ngayKham': ngayStr,
        'gioKham': gioStr,
        'ghiChu': finalGhiChu,
        'phong': '',
      };

      final createRes = await _api.post('/lichkham', payload);

      if (createRes.statusCode == 201) {
        // --- BƯỚC MỚI: YÊU CẦU THANH TOÁN ---

        // 1. Lấy thông tin cần thiết
        final data = jsonDecode(createRes.body)['data'];
        final maLich = data['maLich'] ?? 'N/A';

        // 2. Thông báo và chuyển hướng
        // Dựa vào cấu trúc route, trang Giỏ hàng & Hóa đơn thường là /patient/hoadon
        _showPaymentDialog(context, maLich); // Gọi hàm hiển thị dialog thanh toán

        // Cần reset form và fetch lịch hẹn trong dialog sau khi người dùng TT/Đóng
      } else {
        final errorBody = jsonDecode(createRes.body);
        _showError('Lỗi: ${errorBody['message']}');
      }
    } catch (e) {
      _showError('Lỗi kết nối: $e');
    } finally {
      if(mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  // ✅ HÀM MỚI: HIỂN THỊ YÊU CẦU THANH TOÁN (Giống Web)
  void _showPaymentDialog(BuildContext context, String maLich) {
    showDialog(
      context: context,
      barrierDismissible: false, // Bắt buộc phải nhấn nút
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('⚠️ Yêu cầu Thanh toán Đặt lịch'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lịch hẹn của bạn ($maLich) đã được tạo với trạng thái **CHỜ THANH TOÁN**.'),
              const SizedBox(height: 8),
              const Text('Vui lòng thanh toán số tiền **100.000 VNĐ** (Phí đặt chỗ) trong vòng **15 PHÚT** để hoàn tất đăng ký.'),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  // Đóng dialog
                  Navigator.of(context).pop();
                  // Reset form và tải lại danh sách lịch hẹn
                  _resetForm();
                  _fetchLichHen();
                  // ✅ CHUYỂN SANG TRANG QUÉT MÃ QR CODE
                  context.go('/patient/payment/qr/$maLich');
                  _showSnackbar('Đang chuyển đến trang thanh toán QR...', isError: false);
                },
                icon: const Icon(Icons.qr_code_2),
                label: const Text('THANH TOÁN QR/SCAN (100.000 VNĐ)'),
              ),
              const SizedBox(height: 8),
              Text('Lịch hẹn sẽ tự động bị hủy nếu không thanh toán kịp thời.', style: TextStyle(color: Colors.red[700], fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
  // --- KẾT THÚC HÀM MỚI ---

  void _resetForm() {
    _formKey.currentState?.reset();
    _trieuChungController.clear();
    _maGioiThieuController.clear();
    setState(() {
      _selectedKhoa = null;
      _selectedBacSi = null;
      _selectedGio = null;
      _selectedPhut = null;
      _selectedDate = DateTime.now();
    });
  }

  // Xử lý Hủy lịch
  Future<void> _handleDelete(String maLich) async {
    // (Logic xóa giữ nguyên)
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xác nhận hủy'),
        content: Text('Bạn có chắc chắn muốn hủy lịch hẹn này?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text('Không')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text('Đồng ý')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final res = await _api.delete('/lichkham/$maLich');
      if (res.statusCode == 200) {
        _showSnackbar("Hủy lịch thành công!", isError: false);
        _fetchLichHen();
      } else {
        _showError("Lỗi: Không thể hủy lịch.");
      }
    } catch (e) {
      _showError("Lỗi kết nối khi hủy lịch.");
    }
  }


  // --- Helpers ---
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }
  void _showSnackbar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maGioiThieu = _maGioiThieuController.text.trim();
    final isValidAndExists = _isMaGioiThieuValid(maGioiThieu);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Đặt lịch khám bệnh'),
        backgroundColor: Color(0xFF15803D),
        actions: [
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
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCreateForm(isValidAndExists),
              SizedBox(height: 24),
              Text(
                'Lịch hẹn đã đặt',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              _buildAppointmentList(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: PatientBottomNavBar(currentIndex: 1),
    );
  }

  // Widget build Form đặt lịch
  Widget _buildCreateForm(bool isMaGTValid) {
    final maGioiThieuTrimmed = _maGioiThieuController.text.trim();
    final List<BacSi> displayBacSiList = isMaGTValid
        ? _filteredBacSiList.where((bs) => bs.maBS == maGioiThieuTrimmed).toList()
        : [];

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoadingForm
            ? Center(child: CircularProgressIndicator())
            : Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Đặt lịch hẹn mới', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              SizedBox(height: 16),

              // 1. CHỌN KHOA
              DropdownButtonFormField<String>(
                decoration: InputDecoration(labelText: 'Chọn khoa', border: OutlineInputBorder()),
                value: _selectedKhoa,
                items: _khoaList.map((k) => DropdownMenuItem(value: k.maKhoa, child: Text(k.tenKhoa))).toList(),
                onChanged: _onKhoaChanged,
                validator: (v) => v == null ? 'Vui lòng chọn khoa' : null,
              ),
              SizedBox(height: 16),

              // 2. MÃ GIỚI THIỆU
              TextFormField(
                controller: _maGioiThieuController,
                decoration: InputDecoration(
                  labelText: 'Mã giới thiệu (Mã Bác sĩ)',
                  hintText: 'VD: 565434BB',
                  border: OutlineInputBorder(),
                  // SỬA: Suffix Icon hiển thị kết quả kiểm tra
                  suffixIcon: maGioiThieuTrimmed.isNotEmpty
                      ? (isMaGTValid ? Icon(Icons.check_circle, color: Colors.green) : Icon(Icons.warning, color: Colors.red))
                      : null,
                ),
                onChanged: _onMaGioiThieuChanged,
              ),
              SizedBox(height: 16),

              // 3. CHỌN BÁC SĨ
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Chọn bác sĩ (Tùy chọn)',
                  border: OutlineInputBorder(),
                  // ✅ HIỆN TRẠNG THÁI DISABLED/ENABLED dựa trên Mã GT hợp lệ
                  enabled: isMaGTValid,
                  fillColor: isMaGTValid ? Colors.white : Colors.grey[100],
                  filled: true,
                  hintText: isMaGTValid ? 'Chọn BS trùng với Mã giới thiệu' : 'Nhập mã giới thiệu hợp lệ',
                ),
                value: _selectedBacSi,
                // ✅ CHỈ HIỂN THỊ BS KHỚP VỚI MÃ GIỚI THIỆU ĐÃ NHẬP
                items: displayBacSiList.map((bs) => DropdownMenuItem(
                    value: bs.maBS,
                    child: Text('${bs.hoTen} (${bs.maBS})')
                )).toList(),
                // SỬA: Nếu danh sách displayBacSiList chỉ có 1 phần tử, tự động chọn nó
                onChanged: (v) {
                  if (isMaGTValid) {
                    setState(() => _selectedBacSi = v);
                  }
                },
                validator: (v) => isMaGTValid && displayBacSiList.isNotEmpty && v == null ? 'Vui lòng chọn BS đã được lọc' : null,
              ),
              SizedBox(height: 16),

              // 4. NGÀY KHÁM
              _buildDateField(context, 'Chọn ngày', _selectedDate, (v) => setState(() => _selectedDate = v)),
              SizedBox(height: 16),

              // 5. GIỜ/PHÚT KHÁM
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: InputDecoration(labelText: 'Giờ', border: OutlineInputBorder()),
                      value: _selectedGio,
                      items: _gioOptions.map((gio) => DropdownMenuItem(value: gio, child: Text('$gio giờ'))).toList(),
                      onChanged: (v) => setState(() => _selectedGio = v),
                      validator: (v) => v == null ? 'Chọn giờ' : null,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: InputDecoration(labelText: 'Phút', border: OutlineInputBorder()),
                      value: _selectedPhut,
                      items: _phutOptions.map((phut) => DropdownMenuItem(value: phut, child: Text('$phut phút'))).toList(),
                      onChanged: (v) => setState(() => _selectedPhut = v),
                      validator: (v) => v == null ? 'Chọn phút' : null,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // 6. TRIỆU CHỨNG (GHI CHÚ)
              TextFormField(
                controller: _trieuChungController,
                decoration: InputDecoration(
                  labelText: 'Triệu chứng bệnh, yêu cầu đặc biệt...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              SizedBox(height: 20),

              // 7. NÚT ĐẶT LỊCH
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _handleCreate,
                icon: _isSubmitting ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) : Icon(Icons.check_circle_outline),
                label: Text(_isSubmitting ? 'Đang kiểm tra...' : 'Đặt lịch ngay'),
                style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 48),
                    backgroundColor: Colors.blue[800],
                    foregroundColor: Colors.white
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // Widget build Danh sách lịch hẹn
  Widget _buildAppointmentList() {
    if (_isLoadingList) {
      return Center(child: CircularProgressIndicator());
    }
    if (_lichList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32.0),
          child: Text(
            'Bạn chưa có lịch hẹn nào.',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ),
      );
    }

    return ListView.builder(
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: _lichList.length,
      itemBuilder: (context, index) {
        final item = _lichList[index];
        // Xác định màu trạng thái
        Color statusColor;
        String statusText;
        if (item.trangThai == 'DA_THANH_TOAN') {
          statusColor = Colors.green;
          statusText = 'Đã Thanh Toán';
        } else if (item.trangThai == 'CHO_THANH_TOAN') {
          statusColor = Colors.orange;
          statusText = 'Chờ Thanh Toán';
        } else {
          statusColor = Colors.grey;
          statusText = 'Chờ Xử Lý';
        }

        return Card(
          margin: EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: statusColor.withOpacity(0.2),
              child: FaIcon(FontAwesomeIcons.calendarCheck, color: statusColor, size: 20),
            ),
            title: Text(
              'BS: ${item.tenBS}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Thời gian: ${item.gioKham} - ${item.ngayKham} | Phòng: ${item.phong}\nTrạng thái: $statusText',
              style: TextStyle(color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: item.trangThai == 'CHO_THANH_TOAN' ?
            ElevatedButton(
              onPressed: () {
                // ✅ Sửa nút TT Ngay để chuyển đến trang QR
                context.go('/patient/payment/qr/${item.maLich}');
                _showSnackbar('Đang chuyển đến trang thanh toán QR...', isError: false);
              },
              child: Text('TT Ngay', style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[800], foregroundColor: Colors.white),
            )
                : IconButton(
              icon: Icon(Icons.cancel_outlined, color: Colors.red[700]),
              tooltip: 'Hủy lịch',
              onPressed: () => _handleDelete(item.maLich),
            ),
          ),
        );
      },
    );
  }

  // (Helper cho DateField)
  Widget _buildDateField(BuildContext context, String label, DateTime? date, Function(DateTime?) onChanged) {
    return TextFormField(
      readOnly: true,
      controller: TextEditingController(
        text: date == null ? '' : DateFormat('dd/MM/yyyy').format(date),
      ),
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_today)),
      onTap: () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(Duration(days: 60)),
        );
        if (picked != null) onChanged(picked);
      },
      validator: (v) => v == null || v.isEmpty ? '$label là bắt buộc' : null,
    );
  }
}