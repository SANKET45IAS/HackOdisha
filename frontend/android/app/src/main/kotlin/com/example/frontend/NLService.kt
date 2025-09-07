package com.example.frontend

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.content.Intent

class NLService : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: extras.getCharSequence("android.summaryText")?.toString()
        val title = extras.getCharSequence("android.title")?.toString()
        if (!text.isNullOrBlank()) {
            val i = Intent("com.example.frontend.NEW_MESSAGE")
            i.putExtra("package", sbn.packageName)
            i.putExtra("title", title)
            i.putExtra("text", text)
            sendBroadcast(i)
        }
    }
}
