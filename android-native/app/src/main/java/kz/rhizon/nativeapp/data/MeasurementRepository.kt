package kz.rhizon.nativeapp.data

import android.content.Context
import android.graphics.BitmapFactory
import kz.rhizon.nativeapp.network.DeviceApi
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.io.File
import java.io.IOException

class MeasurementRepository(private val context: Context, val dao: MeasurementDao, private val api: DeviceApi) {
    private val photos = File(context.filesDir, "photos").apply { mkdirs() }
    private val captureLock = Mutex()
    val measurements = dao.observe()
    suspend fun save(reading: SensorReading?, host: String, eventKey: String? = null): Measurement {
        if (reading != null && !reading.active) throw IOException("Прибор неактивен. Включите физический выключатель.")
        val row = Measurement(eventKey = eventKey, sensorAt = reading?.receivedAt, sensorIp = host,
            measurementId = reading?.measurementId, raw = reading?.raw, moisture = reading?.moisture, temperature = reading?.temperature,
            sensorState = if (reading == null) "unavailable" else "on")
        if (dao.insert(row) == -1L) return dao.findEvent(eventKey ?: error("Duplicate id")) ?: error("Record missing")
        attachPhoto(row.id)
        return dao.get(row.id) ?: row
    }
    suspend fun attachPhoto(id: String) = captureLock.withLock {
        val row = dao.get(id) ?: return@withLock
        if (row.photoPath != null) return@withLock
        dao.setPhoto(id, null, null, "pending", null)
        val file = File(photos, "$id.jpg")
        val temp = File(photos, "$id.part")
        try {
            val bytes = api.capture()
            val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
            if (options.outWidth <= 0 || options.outHeight <= 0) throw IOException("JPEG не декодируется")
            withContext(Dispatchers.IO) { temp.outputStream().use { it.write(bytes); it.flush() }; if (!temp.renameTo(file)) throw IOException("Не удалось сохранить JPEG") }
            dao.setPhoto(id, file.absolutePath, System.currentTimeMillis(), "ready", null)
        } catch (cancelled: CancellationException) {
            withContext(NonCancellable + Dispatchers.IO) { temp.delete(); dao.setPhoto(id, null, null, "unavailable", "Съёмка прервана; повторите запрос") }
            throw cancelled
        } catch (error: Exception) {
            withContext(Dispatchers.IO) { temp.delete(); file.delete() }
            dao.setPhoto(id, null, null, "unavailable", error.message ?: "Камера недоступна")
        }
    }
    suspend fun recoverInterrupted() = withContext(Dispatchers.IO) {
        dao.all().filter { it.photoState == "pending" }.forEach { row ->
            val file = File(photos, "${row.id}.jpg")
            val dimensions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            if (file.exists()) BitmapFactory.decodeFile(file.path, dimensions)
            if (file.exists() && dimensions.outWidth > 0 && dimensions.outHeight > 0)
                dao.setPhoto(row.id, file.path, file.lastModified(), "ready", null)
            else dao.setPhoto(row.id, null, null, "unavailable", "Съёмка прервалась. Можно повторить.")
        }
        photos.listFiles()?.filter { it.extension == "part" }?.forEach { it.delete() }
    }
    suspend fun delete(id: String) = captureLock.withLock { withContext(Dispatchers.IO) {
        val row = dao.get(id) ?: return@withContext
        dao.delete(id)
        row.photoPath?.let { File(it).delete() }
    } }
}
