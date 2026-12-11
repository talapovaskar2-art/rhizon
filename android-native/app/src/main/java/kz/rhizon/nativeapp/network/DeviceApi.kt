package kz.rhizon.nativeapp.network

import kz.rhizon.nativeapp.data.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.suspendCancellableCoroutine
import okhttp3.*
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

interface DeviceApi {
    suspend fun status(host: String): DeviceStatus
    suspend fun sensors(host: String): SensorReading
    suspend fun capture(): ByteArray
}

class HttpDeviceApi(private val client: () -> OkHttpClient, private val cameraUrl: String = "http://192.168.4.1/capture", private val baseOverride: String? = null) : DeviceApi {
    private fun url(host: String, path: String): String {
        require(validSensorIp(host)) { "Укажите IP DevKit вида 192.168.4.2–254" }
        return (baseOverride ?: "http://$host") + path
    }
    private suspend fun get(url: String, max: Int): Pair<ByteArray, String> = withContext(Dispatchers.IO) {
        val request = Request.Builder().url(url).header("Cache-Control", "no-cache").build()
        val call = client().newCall(request)
        val response = suspendCancellableCoroutine<Response> { continuation ->
            continuation.invokeOnCancellation { call.cancel() }
            call.enqueue(object : Callback {
                override fun onFailure(call: Call, e: IOException) { if (continuation.isActive) continuation.resumeWithException(e) }
                override fun onResponse(call: Call, response: Response) {
                    continuation.resume(response, onCancellation = { response.close() })
                }
            })
        }
        response.use {
            if (!it.isSuccessful) throw IOException("Прибор вернул HTTP ${it.code}")
            val body = it.body ?: throw IOException("Пустой ответ прибора")
            if (body.contentLength() > max) throw IOException("Ответ прибора слишком большой")
            val bytes = body.byteStream().use { stream ->
                val output = java.io.ByteArrayOutputStream()
                val buffer = ByteArray(8192)
                while (true) { val count = stream.read(buffer, 0, minOf(buffer.size, max + 1 - output.size())); if(count < 0) break; output.write(buffer,0,count); if(output.size() > max) break }
                output.toByteArray()
            }
            if (bytes.size > max) throw IOException("Ответ прибора слишком большой")
            bytes to (it.header("Content-Type") ?: "")
        }
    }
    override suspend fun status(host: String): DeviceStatus {
        val j = JSONObject(get(url(host, "/api/status"), 16384).first.toString(Charsets.UTF_8))
        require(j.getString("device") == "RHIZON" && j.getBoolean("online")) { "По этому IP не найден RHIZON DevKit" }
        val id = j.getLong("measurement_id"); require(id >= 0)
        return DeviceStatus(j.getBoolean("active"), id)
    }
    override suspend fun sensors(host: String): SensorReading {
        val j = JSONObject(get(url(host, "/api/sensors"), 16384).first.toString(Charsets.UTF_8))
        require(j.getString("device") == "RHIZON") { "Ответ другого устройства" }
        val active = when (j.getString("status")) { "on" -> true; "off" -> false; else -> error("Некорректный статус DevKit") }
        fun number(key: String, range: ClosedFloatingPointRange<Double>): Double? =
            if (!active || j.isNull(key)) null else j.getDouble(key).takeIf { it.isFinite() && it in range }
        val id = j.getLong("measurement_id"); require(id >= 0)
        return SensorReading(active, id, number("soil_raw", 0.0..4095.0)?.toInt(), number("soil_moisture", 0.0..100.0),
            if (j.optBoolean("temperature_demo", false)) null else number("temperature", -55.0..125.0), System.currentTimeMillis())
    }
    override suspend fun capture(): ByteArray {
        val (bytes, type) = get(cameraUrl, 8 * 1024 * 1024)
        if (!type.substringBefore(';').equals("image/jpeg", true) || bytes.size < 4 || bytes[0] != 0xff.toByte() || bytes[1] != 0xd8.toByte() || bytes[bytes.size-2] != 0xff.toByte() || bytes.last() != 0xd9.toByte())
            throw IOException("Камера не вернула полный JPEG")
        return bytes
    }
    companion object {
        fun baseClient() = OkHttpClient.Builder().connectTimeout(3, TimeUnit.SECONDS).readTimeout(8, TimeUnit.SECONDS)
            .callTimeout(12, TimeUnit.SECONDS).followRedirects(false).followSslRedirects(false).retryOnConnectionFailure(false).build()
    }
}
