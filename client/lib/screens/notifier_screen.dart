import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/payment_provider.dart';

class NotifierScreen extends StatelessWidget {
  const NotifierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('알림 감지기'),
        backgroundColor: Colors.orange,
      ),
      body: Consumer<PaymentProvider>(
        builder: (context, provider, child) {
          final lastNoti = provider.lastNotification;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.radar,
                    size: 100,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    '결제 대기 중인 키오스크를 위해\n알림을 감시하고 있습니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.orange.withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '최근 감지된 알림',
                          style: TextStyle(
                            color: Colors.orangeAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (lastNoti == null)
                          const Text('아직 감지된 알림이 없습니다.', style: TextStyle(color: Colors.grey))
                        else ...[
                          Text('제목: ${lastNoti.title}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('내용: ${lastNoti.text}'),
                          const SizedBox(height: 4),
                          Text(
                            '수신 시간: ${DateTime.fromMillisecondsSinceEpoch(lastNoti.timestamp)}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ]
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: () => provider.simulateNotification(),
                    icon: const Icon(Icons.flash_on),
                    label: const Text('테스트 입금 확인 (시뮬레이션)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[400],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      provider.reset();
                      Navigator.pushReplacementNamed(context, '/mode_selection');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[800],
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('홈으로 돌아가기'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
