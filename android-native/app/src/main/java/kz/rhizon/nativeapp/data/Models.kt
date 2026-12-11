package kz.rhizon.nativeapp.data

import androidx.room.*
import kotlinx.coroutines.flow.Flow
import java.util.UUID

data class DeviceStatus(val active: Boolean, val measurementId: Long)
data class SensorReading(val active: Boolean, val measurementId: Long, val raw: Int?, val moisture: Double?, val temperature: Double?, val receivedAt: Long)

@Entity(tableName = "measurements", indices = [Index(value = ["eventKey"], unique = true)])
data class Measurement(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val eventKey: String? = null,
    val createdAt: Long = System.currentTimeMillis(),
    val sensorAt: Long? = null,
    val photoAt: Long? = null,
    val sensorIp: String = "",
    val measurementId: Long? = null,
    val raw: Int? = null,
    val moisture: Double? = null,
    val temperature: Double? = null,
    val sensorState: String = "unavailable",
    val photoPath: String? = null,
    val photoState: String = "pending",
    val photoError: String? = null,
    val note: String = "",
    val plant: String = ""
)

@Dao
interface MeasurementDao {
    @Query("SELECT * FROM measurements ORDER BY createdAt DESC") fun observe(): Flow<List<Measurement>>
    @Query("SELECT * FROM measurements ORDER BY createdAt DESC") suspend fun all(): List<Measurement>
    @Query("SELECT * FROM measurements WHERE id = :id") suspend fun get(id: String): Measurement?
    @Query("SELECT * FROM measurements WHERE eventKey = :key LIMIT 1") suspend fun findEvent(key: String): Measurement?
    @Insert(onConflict = OnConflictStrategy.IGNORE) suspend fun insert(row: Measurement): Long
    @Query("UPDATE measurements SET photoPath=:path, photoAt=:at, photoState=:state, photoError=:error WHERE id=:id")
    suspend fun setPhoto(id: String, path: String?, at: Long?, state: String, error: String?)
    @Query("UPDATE measurements SET plant=:plant, note=:note WHERE id=:id") suspend fun annotate(id: String, plant: String, note: String)
    @Query("DELETE FROM measurements WHERE id=:id") suspend fun delete(id: String)
}

@Database(entities = [Measurement::class], version = 1, exportSchema = true)
abstract class RhizonDatabase : RoomDatabase() { abstract fun measurements(): MeasurementDao }

/** The supplied firmware has no boot UUID. Only observable counter resets can be identified. */
data class EventCheckpoint(val host: String = "", val session: String = UUID.randomUUID().toString(), val lastId: Long = -1)
data class EventDecision(val checkpoint: EventCheckpoint, val eventKey: String? = null, val reset: Boolean = false)
object EventPolicy {
    fun observe(previous: EventCheckpoint, host: String, status: DeviceStatus, baseline: Boolean): EventDecision {
        require(status.measurementId >= 0)
        val changed = host != previous.host
        val reset = !changed && previous.lastId >= 0 && status.measurementId < previous.lastId
        val next = EventCheckpoint(host, if (changed || reset) UUID.randomUUID().toString() else previous.session, status.measurementId)
        val event = !baseline && !changed && !reset && previous.lastId >= 0 && status.active && status.measurementId > previous.lastId
        return EventDecision(next, if (event) "$host/${next.session}/${status.measurementId}" else null, reset)
    }
}

fun validSensorIp(input: String): Boolean {
    val parts = input.trim().split('.')
    return parts.size == 4 && parts.take(3) == listOf("192", "168", "4") &&
        parts[3].toIntOrNull()?.let { it in 2..254 && it.toString() == parts[3] } == true
}
