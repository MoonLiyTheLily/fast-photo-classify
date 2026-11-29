package app.fastphoto.fastphoto

import android.net.Uri

object MediaContract {
    fun isSupportedDestination(path: String): Boolean =
        path.endsWith('/') &&
            (path.startsWith("Pictures/") || path.startsWith("DCIM/")) &&
            path.split('/').none { it == ".." || it == "." } &&
            !path.contains('\\')

    fun validAlbumName(rawName: String): String {
        val name = rawName.trim()
        require(name.isNotEmpty() && name.length <= 60 &&
            !Regex("[\\\\/:*?\"<>|\\p{Cntrl}]").containsMatchIn(name) &&
            name != "." && name != "..") { "nativeInvalidAlbumName" }
        return name
    }

    fun photoUri(value: String): Uri {
        val uri = Uri.parse(value)
        require(uri.scheme == "content" && uri.authority == "media" && uri.pathSegments.contains("images")) {
            "invalidPhotoUri"
        }
        return uri
    }
}
