package app.fastphoto.fastphoto

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.MethodChannel

class MediaPermissions(private val activity: Activity) {
    private var photoResult: MethodChannel.Result? = null
    private var locationResult: MethodChannel.Result? = null

    fun granted(permission: String): Boolean =
        activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    fun status(): String = when {
        Build.VERSION.SDK_INT >= 33 && granted(Manifest.permission.READ_MEDIA_IMAGES) -> "full"
        Build.VERSION.SDK_INT < 33 && granted(Manifest.permission.READ_EXTERNAL_STORAGE) -> "full"
        Build.VERSION.SDK_INT >= 34 && granted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) -> "limited"
        else -> "denied"
    }

    fun requestPhotos(result: MethodChannel.Result) {
        if (photoResult != null) {
            result.error("busy", "photoPermissionBusy", null)
            return
        }
        photoResult = result
        val permissions = when {
            Build.VERSION.SDK_INT >= 34 -> arrayOf(
                Manifest.permission.READ_MEDIA_IMAGES,
                Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
            )
            Build.VERSION.SDK_INT >= 33 -> arrayOf(Manifest.permission.READ_MEDIA_IMAGES)
            else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        activity.requestPermissions(permissions, 101)
    }

    fun requestLocation(result: MethodChannel.Result) {
        if (granted(Manifest.permission.ACCESS_MEDIA_LOCATION)) {
            result.success(true)
            return
        }
        if (locationResult != null) {
            result.error("busy", "locationPermissionBusy", null)
            return
        }
        locationResult = result
        activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_MEDIA_LOCATION), 102)
    }

    fun onPermissions(code: Int) {
        if (code == 101) {
            photoResult?.success(status())
            photoResult = null
        }
        if (code == 102) {
            locationResult?.success(granted(Manifest.permission.ACCESS_MEDIA_LOCATION))
            locationResult = null
        }
    }
}
