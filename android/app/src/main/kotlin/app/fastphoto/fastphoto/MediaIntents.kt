package app.fastphoto.fastphoto

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.plugin.common.MethodCall

class MediaIntents(private val activity: Activity) {
    fun openSettings() {
        activity.startActivity(Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:${activity.packageName}")
        ))
    }

    fun openMap(call: MethodCall) {
        val lat = call.argument<Double>("latitude")!!
        val lon = call.argument<Double>("longitude")!!
        require(lat.isFinite() && lon.isFinite() && lat in -90.0..90.0 && lon in -180.0..180.0)
        val label = call.argument<String>("label") ?: activity.getString(R.string.photo_location)
        val url = if (call.argument<String>("provider") == "amap") {
            "https://uri.amap.com/marker?position=$lon,$lat&coordinate=wgs84&name=${Uri.encode(label)}&src=fastphoto&callnative=1"
        } else {
            "https://www.google.com/maps/search/?api=1&query=$lat,$lon"
        }
        activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
    }
}
