package com.example.frontend

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.frontend/overlay"
    private lateinit var methodChannel: MethodChannel

    // Receiver for messages coming from NLService
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val text = intent?.getStringExtra("text") ?: return
            if (::methodChannel.isInitialized) {
                methodChannel.invokeMethod("onNewMessage", mapOf("text" to text))
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Initialize MethodChannel
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        methodChannel = MethodChannel(messenger, CHANNEL)

        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startOverlay" -> {
                    val intent = Intent(this, OverlayService::class.java)
                    startService(intent)
                    result.success(null)
                }
                "stopOverlay" -> {
                    val intent = Intent(this, OverlayService::class.java)
                    stopService(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Register BroadcastReceiver
        registerReceiver(receiver, IntentFilter("com.example.frontend.NEW_MESSAGE"))
    }

    override fun onDestroy() {
        // Unregister receiver to prevent leaks
        unregisterReceiver(receiver)
        super.onDestroy()
    }
}
