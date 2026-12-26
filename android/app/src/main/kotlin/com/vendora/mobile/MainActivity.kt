package com.vendora.mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Push messages name this channel in the manifest. Creating it again only renames it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(
                    getString(R.string.news_channel_id),
                    getString(R.string.news_channel),
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
    }
}
