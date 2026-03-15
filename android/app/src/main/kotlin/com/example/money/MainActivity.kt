package com.example.money

import android.Manifest
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.money/sms"
    private val SMS_PERMISSION_CODE = 1001

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSms" -> {
                        if (hasSmsPermission()) {
                            result.success(readSms())
                        } else {
                            pendingResult = result
                            requestSmsPermission()
                        }
                    }
                    "hasPermission" -> {
                        result.success(hasSmsPermission())
                    }
                    "requestPermission" -> {
                        if (hasSmsPermission()) {
                            result.success(true)
                        } else {
                            pendingResult = result
                            requestSmsPermission()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasSmsPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this, Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestSmsPermission() {
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.READ_SMS),
            SMS_PERMISSION_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_PERMISSION_CODE) {
            val granted = grantResults.isNotEmpty() &&
                          grantResults[0] == PackageManager.PERMISSION_GRANTED
            val result = pendingResult
            pendingResult = null

            if (result != null) {
                if (granted) {
                    // If this was a getSms call, return the SMS data
                    result.success(readSms())
                } else {
                    result.error("PERMISSION_DENIED", "SMS permission denied", null)
                }
            }
        }
    }

    private fun readSms(): List<Map<String, Any?>> {
        val smsList = mutableListOf<Map<String, Any?>>()
        val uri = Uri.parse("content://sms/inbox")

        val cursor: Cursor? = contentResolver.query(
            uri,
            arrayOf("_id", "address", "body", "date"),
            null, null,
            "date DESC"
        )

        cursor?.use {
            val bodyIndex = it.getColumnIndex("body")
            val addressIndex = it.getColumnIndex("address")
            val dateIndex = it.getColumnIndex("date")

            var count = 0
            while (it.moveToNext() && count < 500) {
                val body = it.getString(bodyIndex) ?: continue
                val address = it.getString(addressIndex) ?: ""
                val date = it.getLong(dateIndex)

                // Only include messages that might be bank transactions
                val lower = body.lowercase()
                if (lower.contains("etb") ||
                    lower.contains("telebirr") ||
                    lower.contains("cbe")) {
                    smsList.add(
                        mapOf(
                            "body" to body,
                            "address" to address,
                            "date" to date
                        )
                    )
                }
                count++
            }
        }

        return smsList
    }
}
