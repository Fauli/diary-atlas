package com.memoryatlas.diary_atlas

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import java.io.File
import java.io.FileInputStream

/**
 * Helper class for writing backups to SAF (Storage Access Framework) directories.
 */
object BackupHelper {

    /**
     * Copies a file to a SAF directory using the persisted URI.
     *
     * @param context Application context
     * @param sourceFile The source file to copy
     * @param treeUriString The persisted tree URI string
     * @param targetFileName The target file name
     * @return true if successful, false otherwise
     */
    fun copyToSafDirectory(
        context: Context,
        sourceFile: File,
        treeUriString: String,
        targetFileName: String
    ): Boolean {
        return try {
            val treeUri = Uri.parse(treeUriString)

            // Take persistent permission if not already taken
            val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            try {
                context.contentResolver.takePersistableUriPermission(treeUri, takeFlags)
            } catch (e: Exception) {
                // Permission might already be taken
            }

            val directory = DocumentFile.fromTreeUri(context, treeUri)
                ?: return false

            // Delete existing file with same name
            directory.findFile(targetFileName)?.delete()

            // Create new file
            val newFile = directory.createFile("application/octet-stream", targetFileName)
                ?: return false

            // Copy content
            context.contentResolver.openOutputStream(newFile.uri)?.use { outputStream ->
                FileInputStream(sourceFile).use { inputStream ->
                    inputStream.copyTo(outputStream)
                }
            }

            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    /**
     * Checks if we have persistent access to the given tree URI.
     */
    fun hasAccessToUri(context: Context, treeUriString: String): Boolean {
        return try {
            val treeUri = Uri.parse(treeUriString)
            val persistedUris = context.contentResolver.persistedUriPermissions
            persistedUris.any { it.uri == treeUri && it.isWritePermission }
        } catch (e: Exception) {
            false
        }
    }
}
