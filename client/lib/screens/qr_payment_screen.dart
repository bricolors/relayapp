import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/payment_provider.dart';
import '../widgets/qr_view.dart';

class QrPaymentScreen extends StatefulWidget {
  const QrPaymentScreen({super.key});

  @override
  State<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends State<QrPaymentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PaymentProvider>(context, listen: false).createSession('tablet_01');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaymentProvider>(
      builder: (context, provider, child) {
        // UI states (loading, waiting, paid, expired, error)
        
        // Handle success navigation
        if (provider.status == PaymentStatus.paid) {
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/success');
              }
            });
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('결제 진행 중'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                provider.reset();
                Navigator.pop(context);
              },
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _getStatusHeader(provider.status),
                  const SizedBox(height: 30),
                  _getCenterContent(provider),
                  const SizedBox(height: 30),
                  if (provider.status == PaymentStatus.waiting) 
                    _buildPollingIndicator(),
                  const SizedBox(height: 20),
                  if (provider.status == PaymentStatus.waiting)
                    Text(
                      '남은 시간: ${provider.expiresInSec}초',
                      style: const TextStyle(fontSize: 18, color: Colors.orangeAccent),
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    '계좌번호로 입금하시면 결제가 자동으로 완료됩니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPollingIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.indigo.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.indigoAccent),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            '실시간 입금 확인 중...',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Colors.indigoAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _getStatusHeader(PaymentStatus status) {
    String text;
    Color color;

    switch (status) {
      case PaymentStatus.loading:
        text = '결제 세션을 생성 중입니다...';
        color = Colors.blue;
        break;
      case PaymentStatus.waiting:
        text = 'QR 코드를 스캔하여 입금해 주세요';
        color = Colors.indigo;
        break;
      case PaymentStatus.paid:
        final noti = Provider.of<PaymentProvider>(context, listen: false).lastNotification;
        text = noti != null ? '🎉 입금이 확인되었습니다!\n(${noti.text})' : '🎉 입금이 확인되었습니다!';
        color = Colors.green;
        break;
      case PaymentStatus.expired:
        text = '⌛ 결제 시간이 만료되었습니다.';
        color = Colors.red;
        break;
      case PaymentStatus.error:
        text = '⚠️ 오류가 발생했습니다.';
        color = Colors.red;
        break;
      default:
        text = '';
        color = Colors.transparent;
    }

    return Text(
      text,
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
    );
  }

  Widget _getCenterContent(PaymentProvider provider) {
    switch (provider.status) {
      case PaymentStatus.loading:
        return const CircularProgressIndicator();
      case PaymentStatus.waiting:
        return provider.qrValue != null
            ? QrView(qrData: provider.qrValue!)
            : const CircularProgressIndicator();
      case PaymentStatus.paid:
        return const Icon(Icons.check_circle_outline, size: 150, color: Colors.green);
      case PaymentStatus.expired:
        return Column(
          children: [
            const Icon(Icons.timer_off_outlined, size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => provider.createSession('tablet_01'),
              child: const Text('다시 시도하기'),
            ),
          ],
        );
      case PaymentStatus.error:
        return Column(
          children: [
            const Icon(Icons.error_outline, size: 100, color: Colors.red),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => provider.createSession('tablet_01'),
              child: const Text('다시 시도하기'),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
