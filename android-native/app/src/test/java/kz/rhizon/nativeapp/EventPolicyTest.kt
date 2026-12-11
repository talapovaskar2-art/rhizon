package kz.rhizon.nativeapp

import kz.rhizon.nativeapp.data.*
import org.junit.Assert.*
import org.junit.Test

class EventPolicyTest {
    private val previous = EventCheckpoint("192.168.4.3", "boot-a", 4)
    @Test fun initialConnectionNeverImportsExistingEvent() {
        assertNull(EventPolicy.observe(previous,previous.host,DeviceStatus(true,9),true).eventKey)
    }
    @Test fun newActiveEventHasStableDeduplicationKey() {
        val decision = EventPolicy.observe(previous,previous.host,DeviceStatus(true,5),false)
        assertEquals("192.168.4.3/boot-a/5",decision.eventKey)
        assertNull(EventPolicy.observe(decision.checkpoint,previous.host,DeviceStatus(true,5),false).eventKey)
    }
    @Test fun offDoesNotCreateRecord() { assertNull(EventPolicy.observe(previous,previous.host,DeviceStatus(false,5),false).eventKey) }
    @Test fun resetStartsNewSessionAndBaseline() {
        val decision=EventPolicy.observe(previous,previous.host,DeviceStatus(true,0),false)
        assertTrue(decision.reset); assertNotEquals(previous.session,decision.checkpoint.session); assertNull(decision.eventKey)
        assertNotNull(EventPolicy.observe(decision.checkpoint,previous.host,DeviceStatus(true,1),false).eventKey)
    }
    @Test fun restoredCheckpointDoesNotDuplicateOldEvent() {
        assertNull(EventPolicy.observe(previous.copy(lastId=5),previous.host,DeviceStatus(true,5),true).eventKey)
    }
    @Test fun hostChangeCannotReplayEvent() { assertNull(EventPolicy.observe(previous,"192.168.4.8",DeviceStatus(true,7),false).eventKey) }
    @Test fun localAddressValidationRejectsCameraPublicAndInjectedUrls() {
        assertTrue(validSensorIp("192.168.4.254"))
        listOf("192.168.4.1","192.168.4.0","192.168.4.255","192.168.4.03","8.8.8.8","https://192.168.4.2","192.168.4.2/path").forEach { assertFalse(it,validSensorIp(it)) }
    }
}
