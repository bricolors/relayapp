import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';

enum PaymentStatus { idle, loading, waiting, paid, expired, error }
enum AppMode { kiosk, notifier }

class PaymentProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppMode _mode = AppMode.kiosk;
  String? _sessionId;
  String? _qrValue;
  PaymentStatus _status = PaymentStatus.idle;
  int _expiresInSec = 0;
  Timer? _expiryTimer;
  Timer? _countdownTimer;
  StreamSubscription? _notificationSubscription;
  StreamSubscription<QuerySnapshot>? _sessionSubscription;
  KakaoNotificationEvent? _lastNotification;

  AppMode get mode => _mode;
  String? get sessionId => _sessionId;
  String? get qrValue => _qrValue;
  PaymentStatus get status => _status;
  int get expiresInSec => _expiresInSec;
  NotificationService get notificationService => _notificationService;
  KakaoNotificationEvent? get lastNotification => _lastNotification;

  /// 세션 생성 및 카카오뱅크 알림 리스닝 시작
  Future<void> createSession(String deviceId) async {
    _status = PaymentStatus.loading;
    notifyListeners();

    try {
      _sessionId = 'sess_${DateTime.now().millisecondsSinceEpoch}';
      _qrValue = 'https://payment-qr.example.com/pay?acc=dedicated_01';
      _expiresInSec = 180;

      await _firestore.collection('payment_sessions').doc(_sessionId).set({
        'session_id': _sessionId,
        'status': 'WAITING',
        'account_id': 'dedicated_account_01',
        'started_at': FieldValue.serverTimestamp(),
        'paid_at': null,
        'expires_in_sec': _expiresInSec,
        'client_device_id': deviceId,
        'qr_value': _qrValue,
      });

      _status = PaymentStatus.waiting;
      notifyListeners();

      _startExpiryCountdown();
      
      // 키오스크 모드인 경우 Firestore 상태 감시 시작
      if (_mode == AppMode.kiosk) {
        _startListeningToSessionStatus();
      }
    } catch (e) {
      debugPrint('Create session error: $e');
      _status = PaymentStatus.error;
      notifyListeners();
    }
  }

  /// 앱 실행 모드 설정 (Kiosk 또는 Notifier)
  void setMode(AppMode mode) {
    _mode = mode;
    notifyListeners();
    
    // 모드 변경 시 알림 리스닝 상태 조정
    if (_mode == AppMode.notifier) {
      _startListeningForNotifications();
    } else {
      _notificationSubscription?.cancel();
    }
  }

  /// 카카오뱅크 알림 이벤트 구독 (Notifier 전용)
  void _startListeningForNotifications() {
    _notificationSubscription?.cancel();
    _notificationSubscription =
        _notificationService.notificationStream.listen((event) {
          
      // TODO: 카카오뱅크 입금 알림에 맞게 필터링 로직 추가 (예: 패키지명 비교 등)
      // if (event.packageName == 'com.kakaobank.channel') { ... }
      
      _lastNotification = event;
      notifyListeners();
      
      debugPrint('🔔 [Notifier] 알림 감지 완료!');
      debugPrint('   > 데이터 내용: $event');
      
      // 알림 감지 시 즉시 Firebase에 보고
      _reportExternalNotification(event);
    });
  }

  /// 결제 알림 시뮬레이션 (테스트용)
  void simulateNotification() {
    final testEvent = KakaoNotificationEvent(
      packageName: 'com.kakaobank.channel',
      title: '[카카오뱅크] 입금',
      text: '테스트 입금 500원이 확인되었습니다.',
      bigText: '',
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    
    _lastNotification = testEvent;
    notifyListeners();
    _reportExternalNotification(testEvent);
  }

  /// 텍스트에서 금액 추출 (예: 1,000원 -> 1000)
  int _extractAmount(String text) {
    try {
      // 1,000원 또는 1000원 형태를 찾음 (숫자와 콤마 조합 뒤에 '원')
      final regex = RegExp(r'([\d,]+)\s*원');
      final match = regex.firstMatch(text);
      if (match != null) {
        final amountStr = match.group(1)!.replaceAll(',', '');
        return int.tryParse(amountStr) ?? 0;
      }
    } catch (e) {
      debugPrint('Amount extraction error: $e');
    }
    return 0;
  }

  /// 외부 알림 서버(Firebase) 보고 (순수 업로드)
  Future<void> _reportExternalNotification(KakaoNotificationEvent event) async {
    debugPrint('🚀 [Notifier] Firebase 연동: 감지된 알림을 업로드합니다... (제목: ${event.title})');
    
    final int amount = _extractAmount('${event.title} ${event.text}');
    debugPrint('   > 추출된 금액(fee): $amount');

    try {
      final docRef = await _firestore.collection('bank_notifications').add({
        'text': event.text, // 은행 알림 문자 전문 또는 입금자명
        'fee': amount, // 실제 입금 금액 (int)
        'timestamp': FieldValue.serverTimestamp(), // 알림 발생 시간 (Firestore 서버 시간 권장)
        'processed': false, // 처음 전송 시 반드시 false로 설정
        // 기존 필드 유지 (디버깅 및 관리용)
        'title': event.title,
        'packageName': event.packageName,
        'reported_at': FieldValue.serverTimestamp(),
      });
      
      debugPrint('✅ [Notifier] Firebase 업로드 성공! (ID: ${docRef.id})');
    } catch (e) {
      debugPrint('❌ [Notifier] Firebase 업로드 실패: $e');
    }
  }
  /// Firebase 결제 상태 실시간 감시 (Kiosk 전용)
  Future<void> _startListeningToSessionStatus() async {
    _sessionSubscription?.cancel();
    if (_sessionId == null) return;

    // 세션의 서버 시작 시간을 가져옵니다.
    final sessionDoc = await _firestore.collection('payment_sessions').doc(_sessionId).get();
    final startedAt = sessionDoc.data()?['started_at'] as Timestamp?;
    
    if (startedAt == null) {
      debugPrint('⚠️ [Kiosk] 세션 시작 시간을 찾을 수 없어 리스닝을 중단합니다.');
      return;
    }

    debugPrint('📡 [Kiosk] 알림 감지 시작 (기준 시간: ${startedAt.toDate()})');

    _sessionSubscription = _firestore
        .collection('bank_notifications')
        .where('reported_at', isGreaterThanOrEqualTo: startedAt)
        .snapshots()
        .listen((snapshot) {
      
      // 새로 추가된 알림 문서를 찾습니다.
      final newNotifications = snapshot.docChanges
          .where((change) => change.type == DocumentChangeType.added)
          .toList();

      if (newNotifications.isNotEmpty && _status == PaymentStatus.waiting) {
        final doc = newNotifications.first.doc;
        final notiData = doc.data() as Map<String, dynamic>?;
        if (notiData != null) {
          _lastNotification = KakaoNotificationEvent(
            packageName: notiData['packageName'] ?? '',
            title: notiData['title'] ?? '',
            text: notiData['text'] ?? '',
            bigText: '',
            timestamp: notiData['timestamp'] ?? 0,
          );
        }

        _status = PaymentStatus.paid;
        
        // 해당 알림을 처리됨으로 표시 및 내 세션 상태 업데이트
        doc.reference.update({'processed': true});
        
        _firestore.collection('payment_sessions').doc(_sessionId).update({
          'status': 'PAID',
          'paid_at': FieldValue.serverTimestamp(),
        });

        _sessionSubscription?.cancel();
        _countdownTimer?.cancel();
        _expiryTimer?.cancel();
        notifyListeners();
      }
    }, onError: (e) {
      debugPrint('Listen error: $e');
    });
  }

  /// 타임아웃 카운트다운
  void _startExpiryCountdown() {
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();

    // 1초마다 남은 시간 갱신
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_expiresInSec > 0) {
        _expiresInSec--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });

    // 만료 타이머
    _expiryTimer = Timer(Duration(seconds: _expiresInSec), () {
      if (_status == PaymentStatus.waiting) {
        _status = PaymentStatus.expired;
        
        // Firebase 상에도 만료로 업데이트
        if (_sessionId != null) {
          _firestore.collection('payment_sessions').doc(_sessionId).update({
            'status': 'EXPIRED'
          });
        }

        _notificationSubscription?.cancel();
        _sessionSubscription?.cancel();
        _countdownTimer?.cancel();
        notifyListeners();
      }
    });
  }

  void reset() {
    _notificationSubscription?.cancel();
    _sessionSubscription?.cancel();
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();
    _sessionId = null;
    _qrValue = null;
    _status = PaymentStatus.idle;
    _expiresInSec = 0;
    _expiresInSec = 0;
    _lastNotification = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _sessionSubscription?.cancel();
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}
