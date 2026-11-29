package app.fastphoto.fastphoto

import android.app.Activity
import org.json.JSONArray
import org.json.JSONObject

class MediaSettingsStore(activity: Activity) {
    private val prefs = activity.getSharedPreferences("fastphoto", 0)

    fun loadSettings(): Map<String, Any?> =
        jsonMap(JSONObject(prefs.getString("settings", "{}")!!))

    fun saveSettings(arguments: Any?) {
        prefs.edit().putString("settings", JSONObject(arguments as Map<*, *>).toString()).apply()
    }

    fun createAlbum(rawName: String) {
        val name = MediaContract.validAlbumName(rawName)
        val albums = prefs.getStringSet("albums", emptySet())!!.toMutableSet()
        albums.add("Pictures/$name/")
        prefs.edit().putStringSet("albums", albums).apply()
    }

    fun emptyAlbums(): List<Map<String, String>> =
        prefs.getStringSet("albums", emptySet())!!.map {
            mapOf("path" to it, "volume" to android.provider.MediaStore.VOLUME_EXTERNAL_PRIMARY)
        }

    fun copyReferences(): Map<String, List<String>> {
        val links = JSONObject(prefs.getString("copies", "{}")!!)
        return links.keys().asSequence().associateWith { source ->
            val refs = links.optJSONArray(source) ?: JSONArray()
            (0 until refs.length()).map { refs.getString(it) }
        }
    }

    fun recordCopy(source: String, destination: String) {
        val links = JSONObject(prefs.getString("copies", "{}")!!)
        val refs = links.optJSONArray(source) ?: JSONArray()
        refs.put(destination)
        links.put(source, refs)
        prefs.edit().putString("copies", links.toString()).commit()
    }
}

private fun jsonValue(value: Any?): Any? = when (value) {
    null, JSONObject.NULL -> null
    is JSONObject -> jsonMap(value)
    is JSONArray -> (0 until value.length()).map { jsonValue(value.opt(it)) }
    else -> value
}

private fun jsonMap(json: JSONObject): Map<String, Any?> =
    json.keys().asSequence().associateWith { jsonValue(json.opt(it)) }
