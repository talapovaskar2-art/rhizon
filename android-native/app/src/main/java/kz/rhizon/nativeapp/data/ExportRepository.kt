package kz.rhizon.nativeapp.data

import java.io.File
import java.io.OutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

object ExportRepository {
    suspend fun write(rows: List<Measurement>, destination: OutputStream) = withContext(Dispatchers.IO) {
        fun quote(value: Any?): String {
            val text = value?.toString() ?: ""
            val safe = if(value is String && text.trimStart().firstOrNull() in listOf('=','+','-','@')) "'$text" else text
            return "\"${safe.replace("\"", "\"\"")}\""
        }
        ZipOutputStream(destination).use { zip ->
            zip.putNextEntry(ZipEntry("measurements.csv"))
            zip.write(byteArrayOf(0xef.toByte(),0xbb.toByte(),0xbf.toByte()))
            val header = "id,timestamp_ms,sensor_timestamp_ms,photo_timestamp_ms,plant,note,sensor_ip,device_measurement_id,soil_relative_uncalibrated_percent,soil_raw,temperature_c,sensor_state,photo_state,photo_error,photo_file\r\n"
            zip.write(header.toByteArray())
            rows.forEach { row ->
                val values = listOf(row.id,row.createdAt,row.sensorAt,row.photoAt,row.plant,row.note,row.sensorIp,row.measurementId,row.moisture,row.raw,row.temperature,row.sensorState,row.photoState,row.photoError,if(row.photoPath != null) "photos/${row.id}.jpg" else null)
                zip.write((values.joinToString(",",transform=::quote)+"\r\n").toByteArray())
            }
            zip.closeEntry()
            rows.filter { it.photoPath != null }.forEach { row ->
                val file = File(row.photoPath!!)
                if (file.exists()) { zip.putNextEntry(ZipEntry("photos/${row.id}.jpg")); file.inputStream().use { it.copyTo(zip) }; zip.closeEntry() }
            }
        }
    }
}
