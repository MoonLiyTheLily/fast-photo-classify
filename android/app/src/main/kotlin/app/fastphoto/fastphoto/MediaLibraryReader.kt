package app.fastphoto.fastphoto

import android.app.Activity
import android.content.ContentResolver
import android.content.ContentUris
import android.icu.text.Transliterator
import android.provider.MediaStore

class MediaLibraryReader(
    private val activity: Activity,
    private val resolver: ContentResolver,
    private val permissions: MediaPermissions,
    private val store: MediaSettingsStore
) {
    private val sortNames = HashMap<String, String>()
    private val transliterator by lazy {
        Transliterator.getInstance("Han-Latin; Latin-ASCII; Lower")
    }
    private val projection = arrayOf(
        MediaStore.Images.Media._ID,
        MediaStore.Images.Media.DISPLAY_NAME,
        MediaStore.Images.Media.RELATIVE_PATH,
        MediaStore.Images.Media.VOLUME_NAME,
        MediaStore.Images.Media.DATE_TAKEN,
        MediaStore.Images.Media.DATE_ADDED,
        MediaStore.Images.Media.WIDTH,
        MediaStore.Images.Media.HEIGHT,
        MediaStore.Images.Media.SIZE,
        MediaStore.Images.Media.DATE_MODIFIED,
        MediaStore.Images.Media.ORIENTATION
    )

    fun library(): Map<String, Any> {
        val access = permissions.status()
        val photos = mutableListOf<MutableMap<String, Any>>()
        if (access != "denied") {
            val volumes = MediaStore.getExternalVolumeNames(activity).ifEmpty {
                setOf(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            }
            var queried = false
            var lastError: Exception? = null
            for (queriedVolume in volumes) {
                try {
                    resolver.query(
                        MediaStore.Images.Media.getContentUri(queriedVolume),
                        projection,
                        "(${MediaStore.Images.Media.IS_PENDING} = 0 OR ${MediaStore.Images.Media.IS_PENDING} IS NULL) AND (${MediaStore.Images.Media.IS_TRASHED} = 0 OR ${MediaStore.Images.Media.IS_TRASHED} IS NULL)",
                        null,
                        null
                    )?.use { c ->
                        queried = true
                        while (c.moveToNext()) {
                            val volume = c.getString(3) ?: queriedVolume
                            val uri = ContentUris.withAppendedId(
                                MediaStore.Images.Media.getContentUri(volume),
                                c.getLong(0)
                            )
                            photos.add(mutableMapOf(
                                "id" to uri.toString(),
                                "name" to (c.getString(1) ?: ""),
                                "path" to (c.getString(2) ?: ""),
                                "volume" to volume,
                                "date" to (if (c.getLong(4) > 0) c.getLong(4) else c.getLong(5) * 1000),
                                "width" to c.getInt(6),
                                "height" to c.getInt(7),
                                "size" to c.getLong(8),
                                "modified" to c.getLong(9) * 1000,
                                "rotation" to c.getInt(10)
                            ))
                        }
                    }
                } catch (e: Exception) {
                    lastError = e
                }
            }
            if (!queried && lastError != null) throw lastError
        }
        photos.sortByDescending { it["date"] as Long }
        val byId = photos.associateBy { it["id"] as String }
        val links = store.copyReferences()
        photos.forEach { photo ->
            photo["copyAlbumKeys"] = links[photo["id"] as String].orEmpty().mapNotNull { reference ->
                byId[reference]?.let { "${it["volume"]}|${it["path"]}" }
            }.distinct()
        }
        val albums = store.emptyAlbums()
        val names = (photos.map { it["path"] as String } + albums.map { it["path"]!! })
            .map { it.trimEnd('/').substringAfterLast('/') }
            .distinct()
        val sorting = synchronized(sortNames) {
            names.associateWith { name ->
                sortNames.getOrPut(name) {
                    transliterator.transliterate(name).replace(" ", "")
                }
            }
        }
        return mapOf(
            "photos" to photos,
            "albums" to albums,
            "permission" to access,
            "sortNames" to sorting
        )
    }
}
