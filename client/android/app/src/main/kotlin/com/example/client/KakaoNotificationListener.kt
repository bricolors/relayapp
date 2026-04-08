package com.example.client

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONObject

class KakaoNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "KakaoNotiListener"

        // 카카오뱅크 관련 패키지 리스트 (다양한 버전 대응)
        private val KAKAO_BANK_PACKAGES = listOf(
            "com.kakaobank.channel",
            "com.kakao.bank",
            "com.kakaobank.mini"
        )

        // 입금 감지 키워드 (사용자 요청 반영)
        private val DEPOSIT_KEYWORDS = listOf(
            "카카오뱅크",
            "입금"
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return

        val packageName = sbn.packageName
        Log.d(TAG, "🔍 New notification from package: $packageName")

        // 카카오뱅크 관련 패키지인지 확인
        if (!KAKAO_BANK_PACKAGES.contains(packageName)) {
            Log.d(TAG, "⏩ Ignored: Not a KakaoBank package.")
            return
        }

        val extras = sbn.notification.extras
        val title = extras.getCharSequence("android.title")?.toString() ?: ""
        val text = extras.getCharSequence("android.text")?.toString() ?: ""
        val bigText = extras.getCharSequence("android.bigText")?.toString() ?: ""

        val fullText = "$title $text $bigText"

        Log.d(TAG, "KakaoBank notification received — title: $title, text: $text")

        // 입금 관련 키워드 매칭
        val hitKeyword = DEPOSIT_KEYWORDS.find { keyword ->
            fullText.contains(keyword, ignoreCase = true)
        }
        val isDeposit = hitKeyword != null

        if (isDeposit) {
            Log.i(TAG, "✅ Deposit notification detected! (Matched keyword: $hitKeyword)")
            Log.d(TAG, "   > Content: $fullText")

            val eventData = JSONObject().apply {
                put("package", packageName)
                put("title", title)
                put("text", text)
                put("bigText", bigText)
                put("timestamp", sbn.postTime)
            }

            // MainActivity의 static eventSink를 통해 Flutter로 전달
            try {
                if (MainActivity.eventSink == null) {
                    Log.e(TAG, "❌ MainActivity.eventSink is NULL! Check if EventChannel is assigned in Flutter.")
                } else {
                    MainActivity.eventSink?.success(eventData.toString())
                    Log.i(TAG, "🚀 Successfully pushed deposit event to Flutter: ${eventData.toString()}")
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error sending event to Flutter: ${e.message}")
            }
        } else {
            Log.d(TAG, "⏩ Ignored: Notification does not contain deposit keywords.")
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        // 필요 시 알림 제거 이벤트 처리
    }
}
