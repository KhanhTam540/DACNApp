import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class PaymentQRScreen extends StatefulWidget {
  final String maLich;
  const PaymentQRScreen({Key? key, required this.maLich}) : super(key: key);

  @override
  _PaymentQRScreenState createState() => _PaymentQRScreenState();
}

class _PaymentQRScreenState extends State<PaymentQRScreen> {
  final double amount = 100000;
  bool _isProcessing = false;

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  void _handlePaymentComplete() {
    setState(() => _isProcessing = true);

    // Giả lập giao dịch thành công sau 2 giây
    Future.delayed(Duration(seconds: 2), () {
      if (!mounted) return;
      _showSuccess('✅ Thanh toán thành công! Lịch hẹn của bạn đã được xác nhận.');

      // Chuyển hướng về trang lịch hẹn (hoặc trang chủ) và tải lại dữ liệu
      context.go('/patient/lich');
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Thanh toán Phí đặt chỗ'),
        backgroundColor: Colors.blue[800],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mã Lịch hẹn: ${widget.maLich}', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: 10),
            Text('Số tiền cần thanh toán:', style: TextStyle(fontSize: 16)),
            Text(
              formatCurrency.format(amount),
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.red[700]),
            ),
            SizedBox(height: 30),

            // --- Vùng hiển thị Mã QR (Mô phỏng) ---
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  FaIcon(FontAwesomeIcons.qrcode, size: 150, color: Colors.blue[700]),
                  SizedBox(height: 10),
                  Text('Quét mã QR để thanh toán 100.000 VNĐ', style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('(Mô phỏng tích hợp cổng thanh toán)', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
            ),
            SizedBox(height: 30),

            // --- Hướng dẫn & Giới hạn thời gian ---
            Card(
              color: Colors.yellow[100],
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lưu ý về thời gian:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange[800])),
                    SizedBox(height: 5),
                    Text('Bạn có 15 phút để hoàn tất thanh toán. Sau thời gian này, lịch hẹn sẽ tự động bị hủy.', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),

            // --- Nút Xác nhận Thanh toán (Giả lập) ---
            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _handlePaymentComplete,
              icon: _isProcessing
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : FaIcon(FontAwesomeIcons.circleCheck, size: 18),
              label: Text(_isProcessing ? 'Đang xử lý...' : 'Xác nhận Thanh toán'),
              style: ElevatedButton.styleFrom(
                  minimumSize: Size(double.infinity, 50),
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
              ),
            ),
            SizedBox(height: 10),
            TextButton(
              onPressed: _isProcessing ? null : () => context.go('/patient/lich'),
              child: Text('Hủy bỏ và trở về lịch hẹn'),
            )
          ],
        ),
      ),
    );
  }
}