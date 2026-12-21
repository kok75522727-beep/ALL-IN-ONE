package com.example.utility_box_global

import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val pdfChannelName = "utilitybox/pdf_renderer"
    private val securityChannelName = "utilitybox/security"

    private var descriptor: ParcelFileDescriptor? = null
    private var renderer: PdfRenderer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pdfChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openPdf" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "PDF path is missing", null)
                            return@setMethodCallHandler
                        }
                        try {
                            closeRenderer()
                            val file = File(path)
                            if (!file.exists()) {
                                result.error("NOT_FOUND", "PDF file does not exist", null)
                                return@setMethodCallHandler
                            }
                            val pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
                            val pdf = PdfRenderer(pfd)
                            descriptor = pfd
                            renderer = pdf
                            result.success(pdf.pageCount)
                        } catch (e: Exception) {
                            closeRenderer()
                            result.error("OPEN_FAILED", e.message, null)
                        }
                    }
                    "renderPage" -> {
                        val index = call.argument<Int>("index") ?: -1
                        val pdf = renderer
                        if (pdf == null || index < 0 || index >= pdf.pageCount) {
                            result.error("INVALID_PAGE", "Invalid page index", null)
                            return@setMethodCallHandler
                        }
                        var page: PdfRenderer.Page? = null
                        try {
                            page = pdf.openPage(index)
                            val scale = 2
                            val width = (page.width * scale).coerceAtLeast(1)
                            val height = (page.height * scale).coerceAtLeast(1)
                            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            val stream = ByteArrayOutputStream()
                            bitmap.compress(Bitmap.CompressFormat.JPEG, 85, stream)
                            bitmap.recycle()
                            result.success(stream.toByteArray())
                        } catch (e: Exception) {
                            result.error("RENDER_FAILED", e.message, null)
                        } finally {
                            page?.close()
                        }
                    }
                    "closePdf" -> {
                        closeRenderer()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureFlag" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun closeRenderer() {
        try {
            renderer?.close()
        } catch (_: Exception) {
        }
        try {
            descriptor?.close()
        } catch (_: Exception) {
        }
        renderer = null
        descriptor = null
    }

    override fun onDestroy() {
        closeRenderer()
        super.onDestroy()
    }
}
