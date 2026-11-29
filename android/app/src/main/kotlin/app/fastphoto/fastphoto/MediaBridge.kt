package app.fastphoto.fastphoto

import android.app.Activity
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MediaBridge(
    activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {
    private val resolver = activity.contentResolver
    private val io = Executors.newFixedThreadPool(4)
    private val operations = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, "app.fastphoto/media")
    private val events = EventChannel(messenger, "app.fastphoto/changes")
    private var sink: EventChannel.EventSink? = null
    private var disposed = false

    private val permissions = MediaPermissions(activity)
    private val store = MediaSettingsStore(activity)
    private val reader = MediaLibraryReader(activity, resolver, permissions, store)
    private val scanner = MediaPhotoScanner(activity, resolver, permissions)
    private val images = MediaImageReader(resolver, permissions)
    private val geocoder = MediaGeocoder(activity, main) { disposed }
    private val intents = MediaIntents(activity)
    private val transfer = MediaTransfer(
        activity,
        resolver,
        permissions,
        store,
        operations,
        main
    ) { disposed }

    private val changed = Runnable { sink?.success(true) }
    private val observer = object : ContentObserver(main) {
        override fun onChange(selfChange: Boolean) {
            main.removeCallbacks(changed)
            main.postDelayed(changed, 700)
        }
    }

    init {
        channel.setMethodCallHandler(this)
        events.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink) {
                sink = eventSink
            }

            override fun onCancel(arguments: Any?) {
                sink = null
            }
        })
        resolver.registerContentObserver(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            true,
            observer
        )
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "loadSettings" -> result.success(store.loadSettings())
                "saveSettings" -> {
                    store.saveSettings(call.arguments)
                    result.success(null)
                }
                "requestPermission" -> permissions.requestPhotos(result)
                "requestLocation" -> permissions.requestLocation(result)
                "openSettings" -> {
                    intents.openSettings()
                    result.success(null)
                }
                "loadLibrary" -> background(result) { reader.library() }
                "rescanPhotos" -> background(result) { scanner.rescan() }
                "thumbnail" -> background(result) {
                    images.thumbnail(
                        call.argument<String>("id")!!,
                        call.argument<Int>("size") ?: 360
                    )
                }
                "details" -> background(result) {
                    images.details(
                        call.argument<String>("id")!!,
                        call.argument<Boolean>("location") == true
                    )
                }
                "reverseGeocode" -> geocoder.reverseGeocode(call, result)
                "openMap" -> {
                    intents.openMap(call)
                    result.success(null)
                }
                "createAlbum" -> {
                    store.createAlbum(call.argument<String>("name")!!)
                    result.success(null)
                }
                "transfer" -> transfer.transfer(call, result)
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("media_error", e.message ?: "mediaOperationFailed", null)
        }
    }

    private fun background(result: MethodChannel.Result, task: () -> Any?) {
        io.execute {
            try {
                val value = task()
                main.post { if (!disposed) result.success(value) }
            } catch (e: Exception) {
                main.post {
                    if (!disposed) {
                        result.error("media_error", e.message ?: "photoReadFailed", null)
                    }
                }
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        transfer.onActivityResult(requestCode, resultCode)
    }

    fun onPermissions(code: Int) {
        permissions.onPermissions(code)
    }

    fun dispose() {
        disposed = true
        resolver.unregisterContentObserver(observer)
        main.removeCallbacks(changed)
        channel.setMethodCallHandler(null)
        events.setStreamHandler(null)
        io.shutdown()
        operations.shutdown()
        geocoder.dispose()
    }
}
