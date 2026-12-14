package com.cms.esic.esic_demo_app

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val facerdChannel = "com.cms.esic/aadhaar_face_rd"
    private val requestCodeFaceRd = 1234
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            facerdChannel
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isFaceRDInstalled" -> {
                    val packageName = "in.gov.uidai.facerd"
                    try {
                        packageManager.getPackageInfo(packageName, PackageManager.GET_ACTIVITIES)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "launchFaceRD" -> {
                    val xml = call.argument<String>("xml")
                    if (xml == null) {
                        result.error("INVALID_ARGS", "XML argument is null", null)
                        return@setMethodCallHandler
                    }

                    val intent = Intent("in.gov.uidai.rdservice.face.CAPTURE")
                    intent.putExtra("request", xml)
                    intent.setPackage("in.gov.uidai.facerd")

                    try {
                        pendingResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, requestCodeFaceRd)
                    } catch (e: Exception) {
                        pendingResult = null
                        result.error(
                            "LAUNCH_FAILED",
                            "Failed to launch Aadhaar FaceRD app: ${e.message}",
                            null
                        )
                    }
                }
                "openExternalUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == requestCodeFaceRd) {
            val response = data?.getStringExtra("response")
            if (!response.isNullOrEmpty()) {
                pendingResult?.success(response)
            } else {
                pendingResult?.error(
                    "CAPTURE_FAILED",
                    "No response received from Aadhaar FaceRD app",
                    null
                )
            }
            pendingResult = null
        }
    }
}
