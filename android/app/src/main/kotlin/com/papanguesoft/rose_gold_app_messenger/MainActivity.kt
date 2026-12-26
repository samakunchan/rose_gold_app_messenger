package com.papanguesoft.rose_gold_app_messenger

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val generalChannel = NotificationChannel(
                "general_notifications",
                "Notifications générales",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications générales de l'application"
                enableVibration(true)
            }

            val invitationsChannel = NotificationChannel(
                "room_invitations",
                "Invitations aux salons",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications reçues lorsqu'un utilisateur vous invite à rejoindre un salon"
                enableVibration(true)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannels(listOf(generalChannel, invitationsChannel))
        }
    }
}
