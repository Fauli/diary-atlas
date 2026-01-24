package com.memoryatlas.diary_atlas

import android.content.Intent
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.memoryatlas.diary_atlas/saf"
    private val DEEP_LINK_CHANNEL = "com.memoryatlas.diary_atlas/deeplink"

    private var deepLinkEventSink: EventChannel.EventSink? = null
    private var initialDeepLink: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // Send deep link to Flutter when app is already running
        intent.data?.toString()?.let { uri ->
            if (uri.startsWith("memoryatlas://")) {
                deepLinkEventSink?.success(uri)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Check for initial deep link
        intent.data?.toString()?.let { uri ->
            if (uri.startsWith("memoryatlas://")) {
                initialDeepLink = uri
            }
        }

        // Set up deep link event channel
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, DEEP_LINK_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    deepLinkEventSink = events
                    // Send initial deep link if there was one
                    initialDeepLink?.let {
                        events?.success(it)
                        initialDeepLink = null
                    }
                }

                override fun onCancel(arguments: Any?) {
                    deepLinkEventSink = null
                }
            }
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "copyFileToSaf" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val targetPath = call.argument<String>("treeUri") // Can be path or URI
                    val fileName = call.argument<String>("fileName")

                    if (sourcePath == null || targetPath == null || fileName == null) {
                        result.error("INVALID_ARGS", "Missing required arguments", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val success = copyFile(sourcePath, targetPath, fileName)
                        if (success) {
                            result.success(true)
                        } else {
                            result.error("COPY_FAILED", "Failed to copy file to selected folder", null)
                        }
                    } catch (e: Exception) {
                        result.error("COPY_FAILED", e.message ?: "Unknown error", null)
                    }
                }
                "checkSafAccess" -> {
                    val targetPath = call.argument<String>("treeUri")
                    if (targetPath == null) {
                        result.error("INVALID_ARGS", "Missing treeUri", null)
                        return@setMethodCallHandler
                    }
                    result.success(canAccessPath(targetPath))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun copyFile(sourcePath: String, targetPath: String, fileName: String): Boolean {
        val sourceFile = File(sourcePath)
        if (!sourceFile.exists()) {
            throw Exception("Source file does not exist: $sourcePath")
        }

        // Check if targetPath is a content URI or a file path
        return if (targetPath.startsWith("content://")) {
            copyFileToSafDirectory(sourceFile, targetPath, fileName)
        } else {
            copyFileToDirectory(sourceFile, targetPath, fileName)
        }
    }

    private fun copyFileToDirectory(sourceFile: File, targetDirPath: String, fileName: String): Boolean {
        val targetDir = File(targetDirPath)
        if (!targetDir.exists()) {
            if (!targetDir.mkdirs()) {
                throw Exception("Cannot create directory: $targetDirPath")
            }
        }
        if (!targetDir.canWrite()) {
            throw Exception("Cannot write to directory: $targetDirPath. Please choose Downloads or Documents folder.")
        }

        val targetFile = File(targetDir, fileName)

        // Delete existing file
        if (targetFile.exists()) {
            targetFile.delete()
        }

        // Copy file
        FileInputStream(sourceFile).use { input ->
            FileOutputStream(targetFile).use { output ->
                input.copyTo(output)
            }
        }

        // Delete source temp file
        sourceFile.delete()

        return targetFile.exists()
    }

    private fun copyFileToSafDirectory(sourceFile: File, treeUriString: String, fileName: String): Boolean {
        val treeUri = Uri.parse(treeUriString)

        // Take persistent permission
        val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        try {
            contentResolver.takePersistableUriPermission(treeUri, takeFlags)
        } catch (e: Exception) {
            // Permission might already be taken or not available
        }

        val directory = DocumentFile.fromTreeUri(this, treeUri)
            ?: throw Exception("Cannot access selected folder")

        // Delete existing file with same name
        directory.findFile(fileName)?.delete()

        // Create new file
        val newFile = directory.createFile("application/octet-stream", fileName)
            ?: throw Exception("Cannot create file in selected folder")

        // Copy content
        contentResolver.openOutputStream(newFile.uri)?.use { outputStream ->
            FileInputStream(sourceFile).use { inputStream ->
                inputStream.copyTo(outputStream)
            }
        } ?: throw Exception("Cannot write to file")

        // Delete source temp file
        sourceFile.delete()

        return true
    }

    private fun canAccessPath(targetPath: String): Boolean {
        return try {
            if (targetPath.startsWith("content://")) {
                val treeUri = Uri.parse(targetPath)
                val persistedUris = contentResolver.persistedUriPermissions
                persistedUris.any { it.uri == treeUri && it.isWritePermission }
            } else {
                val dir = File(targetPath)
                dir.exists() && dir.canWrite()
            }
        } catch (e: Exception) {
            false
        }
    }
}
