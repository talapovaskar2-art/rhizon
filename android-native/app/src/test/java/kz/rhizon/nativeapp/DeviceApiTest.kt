package kz.rhizon.nativeapp

import kz.rhizon.nativeapp.network.*
import kotlinx.coroutines.runBlocking
import okhttp3.mockwebserver.*
import okio.Buffer
import org.junit.*
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.concurrent.TimeUnit

@RunWith(RobolectricTestRunner::class)
@Config(sdk=[35], application=android.app.Application::class)
class DeviceApiTest {
    private val server=MockWebServer()
    private lateinit var api: HttpDeviceApi
    @Before fun start() { server.start(); api=HttpDeviceApi({HttpDeviceApi.baseClient()},server.url("/capture").toString(),server.url("/").toString().trimEnd('/')) }
    @After fun stop() { server.shutdown() }
    @Test fun readsActualSensorFieldsAndNeverUsesDemoTemperature() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"device":"RHIZON","status":"on","soil_raw":2500,"soil_moisture":39,"temperature":24.5,"temperature_demo":true,"measurement_id":2}"""))
        val data=api.sensors("192.168.4.2")
        assertEquals(2500,data.raw); assertEquals(39.0,data.moisture!!,0.0); assertNull(data.temperature)
        assertEquals("/api/sensors",server.takeRequest().path)
    }
    @Test fun offClearsEvenStaleNumericValues() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"device":"RHIZON","status":"off","soil_raw":2500,"soil_moisture":39,"temperature":null,"measurement_id":2}"""))
        val data=api.sensors("192.168.4.2"); assertFalse(data.active); assertNull(data.raw); assertNull(data.moisture); assertNull(data.temperature)
    }
    @Test fun validatesIndependentSensorIdentity() = runBlocking {
        server.enqueue(MockResponse().setBody("""{"device":"RHIZON-CAM","online":true,"active":true,"measurement_id":1}"""))
        try { api.status("192.168.4.2"); fail() } catch(expected: IllegalArgumentException) { }
    }
    @Test fun cameraRequestsOnlyCaptureAndPreservesBytes() = runBlocking {
        val jpeg=byteArrayOf(0xff.toByte(),0xd8.toByte(),1,2,0xff.toByte(),0xd9.toByte())
        server.enqueue(MockResponse().setHeader("Content-Type","image/jpeg").setBody(Buffer().write(jpeg)))
        assertArrayEquals(jpeg,api.capture()); assertEquals("/capture",server.takeRequest().path)
    }
    @Test fun rejectsHtmlAndTruncatedJpeg() = runBlocking {
        server.enqueue(MockResponse().setHeader("Content-Type","text/html").setBody("error page"))
        try { api.capture(); fail() } catch(expected: java.io.IOException) { }
        server.enqueue(MockResponse().setHeader("Content-Type","image/jpeg").setBody(Buffer().write(byteArrayOf(-1,-40,1,2))))
        try { api.capture(); fail() } catch(expected: java.io.IOException) { }
    }
    @Test fun timeoutAndDisconnectDoNotCreateFallbackRequests() = runBlocking {
        val short=HttpDeviceApi({HttpDeviceApi.baseClient().newBuilder().callTimeout(150,TimeUnit.MILLISECONDS).build()},server.url("/capture").toString())
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.NO_RESPONSE))
        try { short.capture(); fail() } catch(expected: java.io.IOException) { }
        assertEquals(1,server.requestCount)
        server.enqueue(MockResponse().setSocketPolicy(SocketPolicy.DISCONNECT_AT_START))
        try { short.capture(); fail() } catch(expected: java.io.IOException) { }
    }
}
