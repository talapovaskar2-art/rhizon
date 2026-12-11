package kz.rhizon.nativeapp

import android.content.Context
import android.graphics.Bitmap
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import kz.rhizon.nativeapp.data.*
import kz.rhizon.nativeapp.network.DeviceApi
import kotlinx.coroutines.runBlocking
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.*
import java.util.zip.ZipInputStream

@RunWith(RobolectricTestRunner::class)
@Config(sdk=[35],application=android.app.Application::class)
class StorageTest {
    private lateinit var db: RhizonDatabase
    private lateinit var repo: MeasurementRepository
    private var captures=0
    private var failCamera=false
    private val reading=SensorReading(true,3,2500,39.0,null,1234)
    @Before fun setup() {
        val context=ApplicationProvider.getApplicationContext<Context>()
        db=Room.inMemoryDatabaseBuilder(context,RhizonDatabase::class.java).allowMainThreadQueries().build()
        repo=MeasurementRepository(context,db.measurements(),object:DeviceApi {
            override suspend fun status(host:String)=DeviceStatus(true,3)
            override suspend fun sensors(host:String)=reading
            override suspend fun capture():ByteArray {
                captures++; if(failCamera) throw IOException("Test camera offline")
                return ByteArrayOutputStream().also { Bitmap.createBitmap(8,8,Bitmap.Config.ARGB_8888).compress(Bitmap.CompressFormat.JPEG,90,it) }.toByteArray()
            }
        })
    }
    @After fun cleanup() { db.close() }
    @Test fun durableUniqueEventPreventsRepeatedPhotoAndRecord() = runBlocking {
        val a=repo.save(reading,"192.168.4.2","event-3"); val b=repo.save(reading,"192.168.4.2","event-3")
        assertEquals(a.id,b.id); assertEquals(1,captures); assertEquals(1,db.measurements().all().size)
        assertNotNull(a.photoPath); assertTrue(File(a.photoPath!!).exists())
    }
    @Test fun unavailablePhotoKeepsSensorsAndCanRetryWithoutDuplicate() = runBlocking {
        failCamera=true; val row=repo.save(reading,"192.168.4.2","retry-3")
        assertEquals("unavailable",row.photoState); assertEquals(2500,row.raw); assertNull(row.photoPath)
        failCamera=false; repo.attachPhoto(row.id)
        assertEquals("ready",db.measurements().get(row.id)!!.photoState); assertEquals(1,db.measurements().all().size)
    }
    @Test fun inactiveSwitchCannotInsertMeasurement() = runBlocking {
        try { repo.save(reading.copy(active=false),"192.168.4.2"); fail() } catch(expected:IOException) { }
        assertEquals(0,db.measurements().all().size); assertEquals(0,captures)
    }
    @Test fun notesExportAndDeletionKeepFilesConsistent() = runBlocking {
        val row=repo.save(reading,"192.168.4.2")
        db.measurements().annotate(row.id,"Wheat","=dangerous,\"note\"")
        val bytes=ByteArrayOutputStream(); ExportRepository.write(db.measurements().all(),bytes)
        val names=mutableListOf<String>()
        ZipInputStream(ByteArrayInputStream(bytes.toByteArray())).use { zip ->
            while(true) { val entry=zip.nextEntry ?: break; names+=entry.name; if(entry.name.endsWith("csv")) assertTrue(zip.readBytes().toString(Charsets.UTF_8).contains("'=dangerous")) }
        }
        assertTrue("photos/${row.id}.jpg" in names)
        repo.delete(row.id); assertFalse(File(row.photoPath!!).exists()); assertTrue(db.measurements().all().isEmpty())
    }
    @Test fun interruptedCaptureIsRecoveredAsRetryable() = runBlocking {
        val row=Measurement(); db.measurements().insert(row); repo.recoverInterrupted()
        assertEquals("unavailable",db.measurements().get(row.id)!!.photoState)
    }
    @Test fun diskDatabaseRetainsEventAfterReopen() = runBlocking {
        val context=ApplicationProvider.getApplicationContext<Context>()
        val name="test-${java.util.UUID.randomUUID()}.db"
        val first=Room.databaseBuilder(context,RhizonDatabase::class.java,name).allowMainThreadQueries().build()
        val row=Measurement(eventKey="persisted-event",raw=2311)
        first.measurements().insert(row); first.close()
        val reopened=Room.databaseBuilder(context,RhizonDatabase::class.java,name).allowMainThreadQueries().build()
        try { assertEquals(2311,reopened.measurements().findEvent("persisted-event")!!.raw); assertEquals(-1L,reopened.measurements().insert(row.copy(id="other"))) }
        finally { reopened.close(); context.deleteDatabase(name) }
    }
}
