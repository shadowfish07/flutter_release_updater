package me.zqydev.flutter_release_updater

import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Environment
import java.io.File

internal enum class ApkDownloadState { RUNNING, SUCCESSFUL, FAILED }

internal data class ApkDownloadTask(
    val id: Long,
    val state: ApkDownloadState,
    val progress: Double?,
    val path: String,
)

internal class ApkDownloadManager(private val context: Context) {
    private val manager = context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun enqueueOrRecover(url: String, fileName: String, userAgent: String): ApkDownloadTask {
        val existingId = preferences.getLong(KEY_ID, NO_ID)
        val existingUrl = preferences.getString(KEY_URL, null)
        val existingName = preferences.getString(KEY_FILE_NAME, null)
        if (existingId != NO_ID && existingUrl == url && existingName == fileName) {
            query(existingId)?.let { return it }
            clearMetadata()
        } else if (existingId != NO_ID) {
            remove(existingId)
        }

        val directory = File(
            requireNotNull(context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)),
            DIRECTORY_NAME,
        ).apply { mkdirs() }
        val destination = File(directory, fileName)
        if (destination.exists()) destination.delete()
        val request = DownloadManager.Request(Uri.parse(url)).apply {
            setTitle(fileName)
            setDescription("正在下载更新")
            setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            setAllowedOverMetered(true)
            setAllowedOverRoaming(true)
            addRequestHeader("User-Agent", userAgent)
            setDestinationUri(Uri.fromFile(destination))
        }
        val id = manager.enqueue(request)
        preferences.edit()
            .putLong(KEY_ID, id)
            .putString(KEY_URL, url)
            .putString(KEY_FILE_NAME, fileName)
            .putString(KEY_PATH, destination.path)
            .apply()
        return ApkDownloadTask(id, ApkDownloadState.RUNNING, 0.0, destination.path)
    }

    fun query(id: Long): ApkDownloadTask? {
        val path = preferences.getString(KEY_PATH, null) ?: return null
        manager.query(DownloadManager.Query().setFilterById(id)).use { cursor ->
            if (!cursor.moveToFirst()) return null
            val status = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
            val received = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
            val total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
            return ApkDownloadTask(
                id = id,
                state = when (status) {
                    DownloadManager.STATUS_SUCCESSFUL -> ApkDownloadState.SUCCESSFUL
                    DownloadManager.STATUS_FAILED -> ApkDownloadState.FAILED
                    else -> ApkDownloadState.RUNNING
                },
                progress = if (total > 0) received.toDouble() / total else null,
                path = path,
            )
        }
    }

    fun recover(url: String, fileName: String): ApkDownloadTask? {
        val id = preferences.getLong(KEY_ID, NO_ID)
        if (id == NO_ID || preferences.getString(KEY_URL, null) != url ||
            preferences.getString(KEY_FILE_NAME, null) != fileName
        ) return null
        return query(id)
    }

    fun remove(id: Long) {
        manager.remove(id)
        preferences.getString(KEY_PATH, null)?.let { path -> File(path).delete() }
        clearMetadata()
    }

    private fun clearMetadata() {
        preferences.edit().clear().apply()
    }

    private companion object {
        const val PREFERENCES_NAME = "flutter_release_updater.download"
        const val KEY_ID = "id"
        const val KEY_URL = "url"
        const val KEY_FILE_NAME = "fileName"
        const val KEY_PATH = "path"
        const val NO_ID = -1L
        const val DIRECTORY_NAME = "flutter_release_updater"
    }
}
