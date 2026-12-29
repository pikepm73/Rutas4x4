package com.example.rutas4x4
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
class MainActivity: FlutterActivity() {
  private var canal: MethodChannel? = null
  private fun leer(i: Intent?): String? {
    val u: Uri = i?.data ?: (i?.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri) ?: return null
    return try { contentResolver.openInputStream(u)?.bufferedReader()?.readText() } catch (e: Exception) { null }
  }
  override fun configureFlutterEngine(e: FlutterEngine) {
    super.configureFlutterEngine(e)
    canal = MethodChannel(e.dartExecutor.binaryMessenger, "rutas4x4/gpx")
    canal?.setMethodCallHandler { c, r -> if (c.method=="getGpx") r.success(leer(intent)) else r.notImplemented() }
  }
  override fun onNewIntent(i: Intent) { super.onNewIntent(i); setIntent(i); leer(i)?.let { canal?.invokeMethod("gpx", it) } }
}
