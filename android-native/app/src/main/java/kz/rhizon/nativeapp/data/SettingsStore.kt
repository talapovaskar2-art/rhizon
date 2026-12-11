package kz.rhizon.nativeapp.data

import android.content.Context
import androidx.datastore.preferences.core.*
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

private val Context.rhizonSettings by preferencesDataStore("rhizon_wifi")
class SettingsStore(context: Context) {
    private val store = context.rhizonSettings
    private val ip = stringPreferencesKey("sensor_ip")
    private val host = stringPreferencesKey("event_host")
    private val session = stringPreferencesKey("event_session")
    private val last = longPreferencesKey("event_last")
    val sensorIp = store.data.map { it[ip] ?: "" }
    suspend fun saveIp(value: String) { require(validSensorIp(value)); store.edit { it[ip] = value } }
    suspend fun checkpoint(): EventCheckpoint = store.data.first().let {
        EventCheckpoint(it[host] ?: "", it[session] ?: java.util.UUID.randomUUID().toString(), it[last] ?: -1)
    }
    suspend fun saveCheckpoint(value: EventCheckpoint) { store.edit { it[host] = value.host; it[session] = value.session; it[last] = value.lastId } }
}
