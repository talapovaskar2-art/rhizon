package kz.rhizon.nativeapp.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kz.rhizon.nativeapp.RhizonApplication
import kz.rhizon.nativeapp.data.*
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.io.IOException

data class DeviceUi(
    val sensorIp: String = "", val sensorConnected: Boolean = false, val active: Boolean? = null,
    val reading: SensorReading? = null, val sensorUpdatedAt: Long? = null, val sensorError: String? = null,
    val cameraConnected: Boolean? = null, val cameraUpdatedAt: Long? = null, val cameraError: String? = null,
    val preview: ByteArray? = null, val busy: Boolean = false, val connecting: Boolean = false
)

class RhizonViewModel(application: Application) : AndroidViewModel(application) {
    private val graph = application as RhizonApplication
    val wifi = graph.wifi.state
    private val mutable = MutableStateFlow(DeviceUi())
    val state = mutable.asStateFlow()
    val measurements = graph.repository.measurements.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    val messages = MutableSharedFlow<String>(extraBufferCapacity = 8)
    private val operation = Mutex()
    private var polling: Job? = null
    private var baseline = true
    private var checkpoint = EventCheckpoint()
    private var resumed = false
    private val ready = viewModelScope.async {
        graph.repository.recoverInterrupted()
        checkpoint = graph.settings.checkpoint()
        mutable.update { it.copy(sensorIp = graph.settings.sensorIp.first()) }
    }
    fun foreground() {
        resumed = true; graph.wifi.start()
        if (polling?.isActive == true) return
        baseline = true
        polling = viewModelScope.launch {
            ready.await()
            while (isActive) { operation.withLock { poll() }; delay(1500) }
        }
    }
    fun background() {
        resumed = false; polling?.cancel(); polling = null; baseline = true; graph.wifi.stop()
        mutable.update { it.copy(sensorConnected = false, active = null, reading = null, cameraConnected = null) }
    }
    private suspend fun poll() {
        graph.wifi.refresh()
        if (!wifi.value.available) {
            baseline = true
            mutable.update { it.copy(sensorConnected = false, active = null, reading = null, cameraConnected = null, sensorError = wifi.value.message) }
            return
        }
        val host = state.value.sensorIp
        if (host.isEmpty()) return
        try {
            val status = graph.api.status(host)
            mutable.update { it.copy(sensorConnected = true, active = status.active, reading = if(status.active) it.reading else null, sensorUpdatedAt = System.currentTimeMillis(), sensorError = null) }
            val wasBaseline = baseline
            val decision = EventPolicy.observe(checkpoint, host, status, baseline)
            if (baseline || decision.reset || !status.active) {
                checkpoint = decision.checkpoint; graph.settings.saveCheckpoint(checkpoint); baseline = false
            }
            val reading = graph.api.sensors(host)
            mutable.update { it.copy(reading = reading, active = reading.active) }
            // A switch may change between the two endpoints: use the sensor response's event, never pair mismatched IDs.
            val latest = EventPolicy.observe(checkpoint, host, DeviceStatus(reading.active, reading.measurementId), wasBaseline || decision.reset)
            if (latest.eventKey != null) {
                val row = graph.repository.save(reading, host, latest.eventKey)
                photoResult(row)
                messages.emit(if (row.photoPath == null) "Показания сохранены. Фото недоступно — можно повторить." else "Новое измерение и снимок сохранены")
            }
            checkpoint = latest.checkpoint; graph.settings.saveCheckpoint(checkpoint); baseline = false
        } catch (cancelled: CancellationException) { throw cancelled }
        catch (error: Exception) {
            mutable.update { it.copy(sensorConnected = false, active = null, reading = null, sensorError = friendly(error)) }
            // Keep checkpoint on ordinary endpoint failures. Reconnect in the same foreground session can observe a newer event.
        }
    }
    fun connect(hostInput: String) = viewModelScope.launch {
        val host = hostInput.trim()
        if (!validSensorIp(host)) { messages.emit("Введите IP DevKit: 192.168.4.2–254. Адрес .1 принадлежит камере."); return@launch }
        ready.await()
        mutable.update { it.copy(connecting = true) }
        try { operation.withLock {
            graph.wifi.refresh()
            val status = graph.api.status(host)
            graph.settings.saveIp(host)
            checkpoint = EventPolicy.observe(checkpoint, host, status, true).checkpoint
            graph.settings.saveCheckpoint(checkpoint); baseline = false
            mutable.update { it.copy(sensorIp = host, sensorConnected = true, active = status.active, reading = null, sensorError = null, sensorUpdatedAt = System.currentTimeMillis()) }
            messages.emit("DevKit подтверждён. IP сохранён; текущее событие принято за исходное.")
        } } catch (cancelled: CancellationException) { throw cancelled }
        catch (error: Exception) { mutable.update { it.copy(sensorError = friendly(error)) }; messages.emit(friendly(error)) }
        finally { mutable.update { it.copy(connecting = false) } }
    }
    fun capture() = viewModelScope.launch {
        ready.await()
        mutable.update { it.copy(busy = true) }
        try { operation.withLock {
            graph.wifi.refresh()
            var reading: SensorReading? = null
            val host = state.value.sensorIp
            if (host.isNotBlank()) {
                // A configured board must respond: an outage is never interpreted as an active device.
                val status = graph.api.status(host)
                if (!status.active) throw IOException("Прибор неактивен. Включите физический выключатель.")
                reading = graph.api.sensors(host)
                if (!reading.active) throw IOException("Прибор выключен во время запроса")
                mutable.update { it.copy(reading = reading, active = true, sensorConnected = true, sensorUpdatedAt = reading.receivedAt, sensorError = null) }
            }
            val row = graph.repository.save(reading, host)
            photoResult(row)
            messages.emit(if (row.photoPath != null) "Измерение сохранено на телефоне" else "Показания сохранены; фото недоступно. Повторите в истории.")
        } } catch (cancelled: CancellationException) { throw cancelled }
        catch (error: Exception) { messages.emit(friendly(error)) }
        finally { mutable.update { it.copy(busy = false) } }
    }
    fun checkCamera() = viewModelScope.launch {
        mutable.update { it.copy(busy = true) }
        try { operation.withLock {
            graph.wifi.refresh()
            val bytes = graph.api.capture()
            val size = android.graphics.BitmapFactory.Options().apply { inJustDecodeBounds = true }
            android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.size, size)
            if(size.outWidth <= 0 || size.outHeight <= 0) throw IOException("Полученный JPEG не декодируется. Повторите запрос камеры.")
            mutable.update { it.copy(preview = bytes, cameraConnected = true, cameraUpdatedAt = System.currentTimeMillis(), cameraError = null) }
            messages.emit("Камера вернула JPEG. Предпросмотр не добавлен в историю.")
        } } catch (cancelled: CancellationException) { throw cancelled }
        catch (error: Exception) { mutable.update { it.copy(cameraConnected = false, cameraError = friendly(error), preview = null) }; messages.emit(friendly(error)) }
        finally { mutable.update { it.copy(busy = false) } }
    }
    fun retryPhoto(id: String) = viewModelScope.launch {
        mutable.update { it.copy(busy = true) }
        try { operation.withLock {
            graph.repository.attachPhoto(id)
            graph.repository.dao.get(id)?.let { photoResult(it) }
            messages.emit("Запрос фото завершён. Время нового снимка указано отдельно от показаний.")
        } } finally { mutable.update { it.copy(busy = false) } }
    }
    fun annotate(id: String, plant: String, note: String) = viewModelScope.launch { graph.repository.dao.annotate(id, plant.trim().take(120), note.take(4000)); messages.emit("Заметка сохранена") }
    fun delete(id: String) = viewModelScope.launch { operation.withLock { graph.repository.delete(id) }; messages.emit("Измерение удалено") }
    private fun photoResult(row: Measurement) { mutable.update { it.copy(preview = null, cameraConnected = row.photoPath != null, cameraUpdatedAt = row.photoAt ?: it.cameraUpdatedAt, cameraError = row.photoError) } }
    private fun friendly(error: Exception): String = when (error) {
        is java.net.SocketTimeoutException -> "Прибор не ответил вовремя. Проверьте питание и Wi-Fi RHIZON-CAM; повторите."
        is java.net.ConnectException -> "Нет ответа по IP. Проверьте адрес DevKit в Serial Monitor и его питание."
        else -> error.message?.take(260) ?: "Ошибка подключения. Проверьте сеть и повторите."
    }
    override fun onCleared() { graph.wifi.stop() }
}
