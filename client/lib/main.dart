import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'providers/payment_provider.dart';
import 'screens/start_screen.dart';
import 'screens/qr_payment_screen.dart';
import 'screens/success_screen.dart';
import 'screens/permission_screen.dart';
import 'screens/notifier_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
      ],
      child: const RelayApp(),
    ),
  );
}

class RelayApp extends StatelessWidget {
  const RelayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RelayApp Payment',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // 앱 시작 시 운영 모드 선택부터 시작
      initialRoute: '/mode_selection',
      routes: {
        '/mode_selection': (context) => const ModeSelectionScreen(),
        '/permission': (context) => const PermissionScreen(),
        '/': (context) => const StartScreen(),
        '/qr': (context) => const QrPaymentScreen(),
        '/success': (context) => const SuccessScreen(),
        '/notifier': (context) => const NotifierScreen(),
      },
    );
  }
}


class ModeSelectionScreen extends StatelessWidget {
  const ModeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sync_alt, size: 80, color: Colors.indigo),
              const SizedBox(height: 20),
              const Text(
                'RelayApp 운영 모드',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                '현재 기기의 역할을 선택해 주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 60),
              _buildModeButton(
                context,
                title: '🖥️ 키오스크 모드 (태블릿)',
                subtitle: '주문 및 결제 세션을 생성합니다.',
                color: Colors.indigo,
                mode: AppMode.kiosk,
                targetRoute: '/',
              ),
              const SizedBox(height: 20),
              _buildModeButton(
                context,
                title: '📱 알림 감지기 모드 (휴대폰)',
                subtitle: '은행 알림을 감지하여 서버로 전달합니다.',
                color: Colors.orange,
                mode: AppMode.notifier,
                targetRoute: '/permission',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Color color,
    required AppMode mode,
    required String targetRoute,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          Provider.of<PaymentProvider>(context, listen: false).setMode(mode);
          Navigator.pushReplacementNamed(context, targetRoute);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(subtitle, style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}
