package app.fastphoto.fastphoto

import android.Manifest
import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.media.ExifInterface
import android.net.Uri
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

class MediaImageReader(
    private val resolver: ContentResolver,
    private val permissions: MediaPermissions
) {
    fun thumbnail(value: String, requestedSize: Int): ByteArray {
        val uri = MediaContract.photoUri(value)
        val size = requestedSize.coerceIn(96, 3200)
        val bitmap = if (size <= 600) {
            resolver.loadThumbnail(uri, Size(size, size), null)
        } else {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val ratio = size.toDouble() / max(info.size.width, info.size.height)
                if (ratio < 1) decoder.setTargetSize(
                    max(1, (info.size.width * ratio).roundToInt()),
                    max(1, (info.size.height * ratio).roundToInt())
                )
            }
        }
        return try {
            ByteArrayOutputStream().use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, if (size > 600) 94 else 82, out)
                out.toByteArray()
            }
        } finally {
            bitmap.recycle()
        }
    }

    fun details(value: String, location: Boolean): Map<String, Any> {
        val uri = MediaContract.photoUri(value)
        val data = mutableMapOf<String, Any>()
        if (!location) return data
        if (!permissions.granted(Manifest.permission.ACCESS_MEDIA_LOCATION)) {
            data["locationStatus"] = "locationPermissionRequired"
            return data
        }
        try {
            resolver.openInputStream(MediaStore.setRequireOriginal(uri))?.use { stream ->
                val coordinates = FloatArray(2)
                val exif = ExifInterface(stream)
                if (exif.getLatLong(coordinates)) {
                    data["latitude"] = coordinates[0].toDouble()
                    data["longitude"] = coordinates[1].toDouble()
                } else {
                    data["locationStatus"] = "noPhotoLocation"
                }
            }
        } catch (_: Exception) {
            data["locationStatus"] = "photoLocationReadFailed"
        }
        return data
    }
}
