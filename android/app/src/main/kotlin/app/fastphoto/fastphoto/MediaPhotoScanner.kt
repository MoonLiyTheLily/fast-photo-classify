package app.fastphoto.fastphoto

import android.app.Activity
import android.content.ContentResolver
import android.media.MediaScannerConnection
import android.os.Environment
import android.os.storage.StorageManager
import android.provider.MediaStore
import java.io.File
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class MediaPhotoScanner(
    private val activity: Activity,
    private val resolver: ContentResolver,
    private val permissions: MediaPermissions
) {
    @Suppress("DEPRECATION")
    fun rescan(): Int {
        if (permissions.status() != "full") return 0
        val indexed = mutableSetOf<String>()
        resolver.query(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            arrayOf(MediaStore.Images.Media.DATA),
            null,
            null,
            null
        )?.use { c ->
            while (c.moveToNext()) c.getString(0)?.let { indexed.add(it) }
        }
        val storage = activity.getSystemService(StorageManager::class.java)
        val roots = storage.storageVolumes.mapNotNull { it.directory }.ifEmpty {
            listOf(Environment.getExternalStorageDirectory())
        }
        val extensions = setOf(
            "jpg", "jpeg", "png", "webp", "gif", "bmp", "heic", "heif",
            "avif", "dng", "tif", "tiff"
        )
        val missing = mutableSetOf<String>()
        for (root in roots) {
            for (name in listOf(
                Environment.DIRECTORY_PICTURES,
                Environment.DIRECTORY_DCIM,
                Environment.DIRECTORY_DOWNLOADS
            )) {
                val directory = File(root, name)
                if (!directory.isDirectory) continue
                directory.walkTopDown().onEnter { dir ->
                    !dir.name.startsWith(".") &&
                        !File(dir, ".nomedia").exists() &&
                        dir.canonicalFile == dir.absoluteFile
                }.forEach { file ->
                    if (file.isFile &&
                        file.extension.lowercase(Locale.ROOT) in extensions &&
                        file.absolutePath !in indexed &&
                        file.canRead()
                    ) missing.add(file.absolutePath)
                }
            }
        }
        var scanned = 0
        for (batch in missing.chunked(200)) {
            val latch = CountDownLatch(batch.size)
            MediaScannerConnection.scanFile(activity, batch.toTypedArray(), null) { _, _ ->
                latch.countDown()
            }
            if (!latch.await(30, TimeUnit.SECONDS)) break
            scanned += batch.size
        }
        return scanned
    }
}
