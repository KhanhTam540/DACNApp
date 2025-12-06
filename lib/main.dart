import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'routes/app_router.dart';
import 'auth/auth_provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // THÊM IMPORT

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (context) => AuthProvider(),
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  // Lấy GoRouter đã được cấu hình từ app_router.dart
  // Lưu ý: Cần đảm bảo file app_router.dart đã import và khai báo adminRouter/appRouter
  late final GoRouter router = appRouter;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // Sử dụng Router Config sau khi AuthProvider đã tải xong
    if (authProvider.isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false, // Giữ nguyên để không hiển thị banner DEBUG
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    // GoRouter cần lắng nghe sự thay đổi của Provider để tự động redirect
    final GoRouter router = appRouter;

    return MaterialApp.router(
      // ✅ Đã xóa banner DEBUG
      debugShowCheckedModeBanner: false,
      title: 'Hospital Admin Management',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Color(0xFFF3F4F6), // Màu nền tổng thể (gray-100)
        appBarTheme: AppBarTheme(
          color: Color(0xFF1F2937), // Màu nền AppBar (gray-900)
        ),
      ),

      // === FIX LOCALE DATA EXCEPTION ===
      // Khai báo các delegate và hỗ trợ tiếng Việt (vi)
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: [
        const Locale('en', 'US'), // English
        const Locale('vi', 'VN'), // Vietnamese (đảm bảo 'vi' là code ngôn ngữ)
      ],
      locale: const Locale('vi', 'VN'), // Đặt mặc định là tiếng Việt
      // === END FIX ===

      // Sử dụng Router Config
      routerConfig: router,
    );
  }
}