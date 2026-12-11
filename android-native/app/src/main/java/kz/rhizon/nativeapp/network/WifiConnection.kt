package kz.rhizon.nativeapp.network

import android.annotation.SuppressLint
import android.content.Context
import android.net.*
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import okhttp3.OkHttpClient
import java.io.IOException

data class WifiState(val available: Boolean = false, val ssid: String? = null, val message: String = "Подключите телефон к Wi-Fi RHIZON-CAM")

/** Only local-device HTTP uses a Wi-Fi-bound socket factory. No process-wide or cloud routing fallback. */
class WifiConnection(private val context: Context) {
    private val manager = context.getSystemService(ConnectivityManager::class.java)
    private val mutable = MutableStateFlow(WifiState())
    val state = mutable.asStateFlow()
    private var network: Network? = null
    private var cached: Pair<Network, OkHttpClient>? = null
    private var registered = false
    private val base = HttpDeviceApi.baseClient()
    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) { refresh() }
        override fun onLost(network: Network) { refresh() }
        override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) { refresh() }
        override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) { refresh() }
    }
    fun start() {
        if (!registered) {
            manager.registerNetworkCallback(NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET).build(), callback)
            registered = true
        }
        refresh()
    }
    fun stop() {
        if (registered) { manager.unregisterNetworkCallback(callback); registered = false }
        network = null; cached = null
    }
    @SuppressLint("MissingPermission")
    @Synchronized fun refresh() {
        val found = manager.allNetworks.firstOrNull { candidate ->
            val caps = manager.getNetworkCapabilities(candidate)
            caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true &&
                manager.getLinkProperties(candidate)?.linkAddresses?.any { it.address.hostAddress?.startsWith("192.168.4.") == true } == true
        }
        val ssid = runCatching {
            val info = if (Build.VERSION.SDK_INT >= 31 && found != null) manager.getNetworkCapabilities(found)?.transportInfo as? WifiInfo
                else @Suppress("DEPRECATION") (context.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager).connectionInfo
            info?.ssid?.trim('"')?.takeUnless { it == "<unknown ssid>" || it.isBlank() }
        }.getOrNull()
        network = found
        if (cached?.first != found) cached = null
        mutable.value = WifiState(found != null, ssid, when {
            found == null -> "Нет Wi-Fi в сети прибора. Откройте настройки и подключитесь к RHIZON-CAM."
            ssid == "RHIZON-CAM" -> "RHIZON-CAM подключён · интернет не требуется"
            ssid == null -> "Локальный Wi-Fi доступен · Android скрыл имя сети"
            else -> "Wi-Fi: $ssid · проверьте, что это RHIZON-CAM"
        })
    }
    @Synchronized fun client(): OkHttpClient {
        val current = network ?: throw IOException("Нет подключения к локальному Wi-Fi RHIZON-CAM")
        cached?.takeIf { it.first == current }?.let { return it.second }
        return base.newBuilder().socketFactory(current.socketFactory).dns(object : okhttp3.Dns {
            override fun lookup(hostname: String) = current.getAllByName(hostname).toList()
        }).build().also { cached = current to it }
    }
}
