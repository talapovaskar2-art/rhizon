package kz.rhizon.nativeapp

import android.app.Application
import androidx.room.Room
import kz.rhizon.nativeapp.data.*
import kz.rhizon.nativeapp.network.*

class RhizonApplication : Application() {
    val database by lazy { Room.databaseBuilder(this, RhizonDatabase::class.java, "rhizon-wifi.db").build() }
    val settings by lazy { SettingsStore(this) }
    val wifi by lazy { WifiConnection(this) }
    val api: DeviceApi by lazy { HttpDeviceApi({ wifi.client() }) }
    val repository by lazy { MeasurementRepository(this, database.measurements(), api) }
}
