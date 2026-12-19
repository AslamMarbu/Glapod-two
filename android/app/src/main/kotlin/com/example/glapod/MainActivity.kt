
package com.edmaster.learning

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.edmaster.learning/downloads"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "savePdfToDownloads" -> {

                    val sourcePath = call.argument<String>("sourcePath")
                    val fileName = call.argument<String>("fileName")
                    val folderPath =
                        call.argument<String>("folderPath")
                            ?.trim()
                            ?.trim('/')
                            ?.takeIf { it.isNotEmpty() }
                            ?: "General"

                    if (sourcePath.isNullOrBlank() ||
                        fileName.isNullOrBlank()
                    ) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "PDF path or filename is missing.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    // Run file operations in the background.
                    thread {
                        try {
                            val savedLocation = savePdfToDownloads(
                                sourcePath,
                                fileName,
                                folderPath
                            )

                            runOnUiThread {
                                result.success(savedLocation)
                            }

                        } catch (e: Exception) {

                            runOnUiThread {
                                result.error(
                                    "DOWNLOAD_FAILED",
                                    e.message ?: "Unable to save PDF.",
                                    null
                                )
                            }
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun savePdfToDownloads(
        sourcePath: String,
        fileName: String,
        folderPath: String
    ): String {

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            throw IOException(
                "Direct Downloads saving requires Android 10 or later."
            )
        }

        val sourceFile = File(sourcePath)

        if (!sourceFile.exists()) {
            throw IOException("Downloaded PDF file not found.")
        }

        // Sanitize filename.
        val safeFileName = fileName
            .replace(Regex("[\\\\/:*?\"<>|]"), "_")
            .trim()
            .let {
                if (it.isEmpty()) "textbook.pdf"
                else if (it.endsWith(".pdf", ignoreCase = true)) it
                else "$it.pdf"
            }

        // Sanitize each folder name separately.
        val safeFolders = folderPath
            .split("/")
            .map {
                it.replace(Regex("[\\\\:*?\"<>|]"), "_").trim()
            }
            .filter {
                it.isNotEmpty() && it != "." && it != ".."
            }
            .joinToString("/")

        // Example:
        // Download/EdMaster/Class 10/Mathematics/Chapter 1
        val relativePath = buildString {
            append(Environment.DIRECTORY_DOWNLOADS)
            append("/EdMaster")

            if (safeFolders.isNotEmpty()) {
                append("/")
                append(safeFolders)
            }
        }

        val values = ContentValues().apply {
            put(
                MediaStore.MediaColumns.DISPLAY_NAME,
                safeFileName
            )

            put(
                MediaStore.MediaColumns.MIME_TYPE,
                "application/pdf"
            )

            put(
                MediaStore.MediaColumns.RELATIVE_PATH,
                relativePath
            )

            put(
                MediaStore.MediaColumns.IS_PENDING,
                1
            )
        }

        val resolver = contentResolver

        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI

        val destinationUri = resolver.insert(collection, values)
            ?: throw IOException(
                "Unable to create the Downloads file."
            )

        try {

            val outputStream = resolver.openOutputStream(destinationUri)
                ?: throw IOException(
                    "Unable to open the Downloads file."
                )

            sourceFile.inputStream().use { input ->
                outputStream.use { output ->
                    input.copyTo(output)
                }
            }

            // Make the PDF visible in the Downloads folder.
            val completedValues = ContentValues().apply {
                put(
                    MediaStore.MediaColumns.IS_PENDING,
                    0
                )
            }

            val updatedRows = resolver.update(
                destinationUri,
                completedValues,
                null,
                null
            )

            if (updatedRows <= 0) {
                throw IOException("Unable to complete saving the PDF.")
            }

            val savedPath = "$relativePath/$safeFileName"

            android.util.Log.d(
                "EdMasterDownloads",
                "PDF saved successfully: $savedPath"
            )

            return savedPath

            return "$relativePath/$safeFileName"

        } catch (e: Exception) {

            // Remove incomplete file if saving fails.
            resolver.delete(
                destinationUri,
                null,
                null
            )

            throw e
        }
    }
}
