package com.bashar.bashar_gifts

import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bashar_gifts/whatsapp")
      .setMethodCallHandler { call, result ->
        if (call.method != "shareWhatsApp") { result.notImplemented(); return@setMethodCallHandler }
        try {
          val paths = call.argument<List<String>>("paths") ?: emptyList()
          val text = call.argument<String>("text") ?: ""
          val uris = ArrayList<Uri>()
          paths.forEach { path ->
            val file = File(path)
            if (file.exists()) uris.add(FileProvider.getUriForFile(this, "$packageName.fileprovider", file))
          }
          if (uris.isEmpty()) throw IllegalStateException("No image")
          val intent = if (uris.size == 1) Intent(Intent.ACTION_SEND).apply {
            type = "image/*"; putExtra(Intent.EXTRA_STREAM, uris[0])
          } else Intent(Intent.ACTION_SEND_MULTIPLE).apply {
            type = "image/*"; putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
          }
          intent.putExtra(Intent.EXTRA_TEXT, text)
          intent.setPackage("com.whatsapp")
          intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
          startActivity(intent)
          result.success(true)
        } catch (e: Exception) { result.error("WHATSAPP_SHARE", e.message, null) }
      }
  }
}
