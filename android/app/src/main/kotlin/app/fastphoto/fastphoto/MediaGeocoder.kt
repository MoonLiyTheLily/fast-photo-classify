package app.fastphoto.fastphoto

import android.app.Activity
import android.location.Address
import android.location.Geocoder
import android.os.Build
import android.os.Handler
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class MediaGeocoder(
    private val activity: Activity,
    private val main: Handler,
    private val isDisposed: () -> Boolean
) {
    private val geocoding = Executors.newSingleThreadExecutor()
    private val addressCache = LinkedHashMap<String, String>()

    fun reverseGeocode(call: MethodCall, result: MethodChannel.Result) {
        val lat = call.argument<Double>("latitude")!!
        val lon = call.argument<Double>("longitude")!!
        require(lat.isFinite() && lon.isFinite() && lat in -90.0..90.0 && lon in -180.0..180.0)
        val locale = call.argument<String>("locale")
            ?.let { Locale.forLanguageTag(it.replace('_', '-')) }
            ?: activity.resources.configuration.locales[0]
        val key = locale.toLanguageTag() + ":" + String.format(Locale.ROOT, "%.4f,%.4f", lat, lon)
        addressCache[key]?.let {
            result.success(it)
            return
        }
        if (!Geocoder.isPresent()) {
            result.success(null)
            return
        }
        val done = AtomicBoolean(false)
        fun finish(address: String?) {
            main.post {
                if (done.compareAndSet(false, true) && !isDisposed()) {
                    if (!address.isNullOrBlank()) {
                        addressCache[key] = address
                        if (addressCache.size > 64) addressCache.remove(addressCache.keys.first())
                    }
                    result.success(address)
                }
            }
        }
        main.postDelayed({ finish(null) }, 6000)
        val geocoder = Geocoder(activity, locale)
        fun label(addresses: List<Address>?) = addresses?.firstOrNull()?.let {
            it.getAddressLine(0) ?: listOfNotNull(
                it.countryName,
                it.adminArea,
                it.locality,
                it.subLocality
            ).distinct().joinToString(" ")
        }
        try {
            if (Build.VERSION.SDK_INT >= 33) {
                geocoder.getFromLocation(lat, lon, 1, object : Geocoder.GeocodeListener {
                    override fun onGeocode(addresses: MutableList<Address>) {
                        finish(label(addresses))
                    }

                    override fun onError(errorMessage: String?) {
                        finish(null)
                    }
                })
            } else {
                geocoding.execute {
                    try {
                        @Suppress("DEPRECATION")
                        val addresses = geocoder.getFromLocation(lat, lon, 1)
                        finish(label(addresses))
                    } catch (_: Exception) {
                        finish(null)
                    }
                }
            }
        } catch (_: Exception) {
            finish(null)
        }
    }

    fun dispose() {
        geocoding.shutdownNow()
    }
}
