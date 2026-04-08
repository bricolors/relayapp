import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 카카오뱅크 알림 이벤트 데이터
class KakaoNotificationEvent {
  final String packageName;
  final String title;
  final String text;
  final String bigText;
  final int timestamp;

  KakaoNotificationEvent({
    required this.packageName,
    required this.title,
    required this.text,
    required this.bigText,
    required this.timestamp,
  });

  factory KakaoNotificationEvent.fromJson(String jsonStr) {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return KakaoNotificationEvent(
      packageName: map['package'] ?? '',
      title: map['title'] ?? '',
      text: map['text'] ?? '',
      bigText: map['bigText'] ?? '',
      timestamp: map['timestamp'] ?? 0,
    );
  }

  @override
  String toString() =>
      'KakaoNotification(title: $title, text: $text, time: $timestamp)';
}

/// Android Native와 통신하여 카카오뱅크 알림을 수신하는 서비스
class NotificationService {
  static const _methodChannel =
      MethodChannel('com.relayapp/notification_permission');
  static const _eventChannel =
      EventChannel('com.relayapp/kakao_notifications');

  Stream<KakaoNotificationEvent>? _notificationStream;

  /// 알림 접근 권한이 허용되어 있는지 확인
  Future<bool> isNotificationAccessGranted() async {
    try {
      final result =
          await _methodChannel.invokeMethod<bool>('isNotificationAccessGranted');
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('Permission check error: $e');
      return false;
    }
  }

  /// 알림 접근 허용 설정 화면 열기
  Future<void> openNotificationAccessSettings() async {
    try {
      await _methodChannel.invokeMethod('openNotificationAccessSettings');
    } on PlatformException catch (e) {
      debugPrint('Open settings error: $e');
    }
  }

  /// 카카오뱅크 알림 이벤트 스트림
  Stream<KakaoNotificationEvent> get notificationStream {
    _notificationStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((event) => KakaoNotificationEvent.fromJson(event as String));
    return _notificationStream!;
  }
}
