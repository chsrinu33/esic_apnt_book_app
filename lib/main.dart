import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';
import 'services/esic_api_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  runApp(const EsicDemoApp());
}

class EsicDemoApp extends StatelessWidget {
  final EsicApiService? apiService;

  const EsicDemoApp({super.key, this.apiService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESIC Demo App',
      debugShowCheckedModeBanner: false,
      theme: EsicTheme.lightTheme,
      home: LoginScreen(apiService: apiService),
    );
  }
}
