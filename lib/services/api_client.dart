import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io'; // Import cho File

// Lưu ý: Nếu dùng Android Emulator, cần dùng 10.0.2.2 thay vì localhost
// Nếu dùng thiết bị vật lý, dùng IP cục bộ của máy tính bạn (ví dụ: 192.168.1.x)
const String _baseUrl = 'http://10.0.2.2:4000/api';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  String? _token;

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token != null) {
      await prefs.setString('token', token);
    } else {
      await prefs.remove('token');
    }
  }

  Future<String?> getToken() async {
    if (_token == null) {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token');
    }
    return _token;
  }

  Future<Map<String, String>> _getHeaders({bool isMultipart = false}) async {
    final token = await getToken();
    final Map<String, String> headers = {};

    if (!isMultipart) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<http.Response> post(String path, dynamic body) async {
    final headers = await _getHeaders();
    final url = Uri.parse('$_baseUrl$path');
    return http.post(url, headers: headers, body: jsonEncode(body));
  }

  // ✅ HÀM MỚI: XỬ LÝ UPLOAD MULTIPART
  Future<http.Response> postMultipart(String path, Map<String, String> fields, {File? file, String? fileFieldName = 'hinhAnh'}) async {
    final url = Uri.parse('$_baseUrl$path');
    final request = http.MultipartRequest('POST', url);

    // Thêm Headers (chỉ cần Authorization)
    request.headers.addAll(await _getHeaders(isMultipart: true));

    // Thêm các trường dữ liệu (JSON fields)
    request.fields.addAll(fields);

    // Thêm file nếu có
    if (file != null && await file.exists()) {
      request.files.add(
        await http.MultipartFile.fromPath(
          fileFieldName!, // Tên trường file mà backend mong đợi (thường là 'hinhAnh')
          file.path,
          // content-type sẽ được tự động suy luận
        ),
      );
    }

    // Gửi request
    final streamedResponse = await request.send();

    // Chuyển StreamedResponse thành http.Response thông thường
    return await http.Response.fromStream(streamedResponse);
  }

  Future<http.Response> get(String path) async {
    final headers = await _getHeaders();
    final url = Uri.parse('$_baseUrl$path');
    return http.get(url, headers: headers);
  }
  // 🔹 Thêm hàm PUT
  Future<http.Response> put(String path, dynamic body) async {
    final headers = await _getHeaders();
    final url = Uri.parse('$_baseUrl$path');
    return http.put(url, headers: headers, body: jsonEncode(body));
  }

  // 🔹 Thêm hàm DELETE
  Future<http.Response> delete(String path, {dynamic body}) async {
    final headers = await _getHeaders();
    final url = Uri.parse('$_baseUrl$path');
    // Nếu API yêu cầu body (một số backend hỗ trợ body trong DELETE)
    if (body != null) {
      return http.delete(url, headers: headers, body: jsonEncode(body));
    }
    // Nếu không cần body
    return http.delete(url, headers: headers);
  }
}