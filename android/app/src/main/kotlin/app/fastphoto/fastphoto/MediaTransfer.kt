package app.fastphoto.fastphoto

import android.Manifest
import android.app.Activity
import android.content.ContentResolver
import android.content.ContentValues
import android.net.Uri
import android.os.Handler
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executor

class MediaTransfer(
    private val activity: Activity,
    private val resolver: ContentResolver,
    private val permissions: MediaPermissions,
    private val store: MediaSettingsStore,
    private val operations: Executor,
    private val main: Handler,
    private val isDisposed: () -> Boolean
) {
    private var job: MoveJob? = null
    private var copying = false

    private data class Source(
        val uri: Uri,
        val path: String,
        val volume: String,
        val name: String,
        val mime: String,
        val date: Long
    )

    private class MoveJob(
        val result: MethodChannel.Result,
        val sources: List<Source>,
        val path: String,
        val failures: MutableList<Map<String, String>>,
        val skipped: MutableList<String>
    ) {
        var offset = 0
        var batchEnd = 0
        val success = mutableListOf<String>()
    }

    fun transfer(call: MethodCall, result: MethodChannel.Result) {
        check(job == null && !copying) { "transferBusy" }
        val ids = call.argument<List<String>>("ids")!!.distinct()
        require(ids.isNotEmpty()) { "selectPhotosFirst" }
        val path = call.argument<String>("path")!!
        val volume = call.argument<String>("volume")!!
        require(MediaContract.isSupportedDestination(path)) { "unsupportedDestination" }
        require(MediaStore.getExternalVolumeNames(activity).contains(volume)) {
            "storageDisconnected"
        }
        copying = true
        operations.execute {
            val failures = mutableListOf<Map<String, String>>()
            val skipped = mutableListOf<String>()
            val sources = mutableListOf<Source>()
            val copy = call.argument<Boolean>("copy") == true
            ids.forEach { id ->
                try {
                    val item = source(MediaContract.photoUri(id))
                    if (item.path == path && item.volume == volume) {
                        skipped.add(id)
                    } else if (!copy && item.volume != volume) {
                        failures.add(mapOf(
                            "id" to id,
                            "reason" to "crossVolumeMoveUnsupported"
                        ))
                    } else {
                        sources.add(item)
                    }
                } catch (e: Exception) {
                    failures.add(mapOf("id" to id, "reason" to (e.message ?: "readFailed")))
                }
            }
            if (copy) {
                val success = mutableListOf<String>()
                sources.forEach { item ->
                    try {
                        val copied = copyPhoto(item, path, volume)
                        store.recordCopy(item.uri.toString(), copied.toString())
                        success.add(item.uri.toString())
                    } catch (e: Exception) {
                        failures.add(mapOf(
                            "id" to item.uri.toString(),
                            "reason" to (e.message ?: "copyFailed")
                        ))
                    }
                }
                main.post {
                    copying = false
                    if (!isDisposed()) result.success(report(success, skipped, failures, false))
                }
            } else {
                main.post {
                    copying = false
                    if (!isDisposed()) {
                        job = MoveJob(result, sources, path, failures, skipped)
                        authorizeNext()
                    }
                }
            }
        }
    }

    private fun source(uri: Uri): Source {
        val columns = arrayOf(
            MediaStore.Images.Media.RELATIVE_PATH,
            MediaStore.Images.Media.VOLUME_NAME,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.MIME_TYPE,
            MediaStore.Images.Media.DATE_TAKEN
        )
        resolver.query(uri, columns, null, null, null)?.use { c ->
            require(c.moveToFirst()) { "photoUnavailable" }
            return Source(
                uri,
                c.getString(0) ?: "",
                c.getString(1) ?: MediaStore.VOLUME_EXTERNAL_PRIMARY,
                c.getString(2) ?: "photo.jpg",
                c.getString(3) ?: "image/jpeg",
                c.getLong(4)
            )
        }
        error("cannotReadPhoto")
    }

    private fun copyPhoto(item: Source, path: String, volume: String): Uri {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, item.name)
            put(MediaStore.Images.Media.MIME_TYPE, item.mime)
            put(MediaStore.Images.Media.RELATIVE_PATH, path)
            put(MediaStore.Images.Media.DATE_TAKEN, item.date)
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val destination = resolver.insert(
            MediaStore.Images.Media.getContentUri(volume),
            values
        ) ?: error("createDestinationFailed")
        try {
            val readable = if (permissions.granted(Manifest.permission.ACCESS_MEDIA_LOCATION)) {
                MediaStore.setRequireOriginal(item.uri)
            } else {
                item.uri
            }
            resolver.openInputStream(readable)?.use { input ->
                resolver.openOutputStream(destination, "w")?.use { output ->
                    input.copyTo(output)
                } ?: error("writeDestinationFailed")
            } ?: error("readOriginalFailed")
            val published = resolver.update(
                destination,
                ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) },
                null,
                null
            )
            check(published == 1) { "finishCopyFailed" }
            return destination
        } catch (e: Exception) {
            resolver.delete(destination, null, null)
            throw e
        }
    }

    private fun authorizeNext() {
        val active = job ?: return
        if (active.offset >= active.sources.size) {
            finishMove(false)
            return
        }
        active.batchEnd = (active.offset + 500).coerceAtMost(active.sources.size)
        val uris = active.sources.subList(active.offset, active.batchEnd).map { it.uri }
        try {
            val request = MediaStore.createWriteRequest(resolver, uris)
            activity.startIntentSenderForResult(request.intentSender, 201, null, 0, 0, 0)
        } catch (e: Exception) {
            active.sources.subList(active.offset, active.sources.size).forEach {
                active.failures.add(mapOf(
                    "id" to it.uri.toString(),
                    "reason" to (e.message ?: "movePermissionFailed")
                ))
            }
            finishMove(false)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode != 201) return
        val active = job ?: return
        if (resultCode != Activity.RESULT_OK) {
            finishMove(true)
            return
        }
        operations.execute {
            for (index in active.offset until active.batchEnd) {
                val item = active.sources[index]
                try {
                    val changed = resolver.update(
                        item.uri,
                        ContentValues().apply {
                            put(MediaStore.Images.Media.RELATIVE_PATH, active.path)
                        },
                        null,
                        null
                    )
                    check(changed == 1 && source(item.uri).path == active.path) {
                        "systemMoveFailed"
                    }
                    active.success.add(item.uri.toString())
                } catch (e: Exception) {
                    active.failures.add(mapOf(
                        "id" to item.uri.toString(),
                        "reason" to (e.message ?: "moveFailed")
                    ))
                }
            }
            main.post {
                active.offset = active.batchEnd
                if (!isDisposed()) authorizeNext()
            }
        }
    }

    private fun report(
        success: List<String>,
        skipped: List<String>,
        failures: List<Map<String, String>>,
        cancelled: Boolean
    ) = mapOf(
        "success" to success,
        "skipped" to skipped,
        "failures" to failures,
        "cancelled" to cancelled
    )

    private fun finishMove(cancelled: Boolean) {
        val active = job ?: return
        job = null
        active.result.success(report(active.success, active.skipped, active.failures, cancelled))
    }
}
