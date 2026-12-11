package kz.rhizon.nativeapp

import android.graphics.Bitmap
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.*
import org.junit.runner.RunWith
import java.io.File

/** Uses the real installed APK. No fake network, device or readings are inserted. */
@RunWith(AndroidJUnit4::class)
class NativeSmokeTest {
    @get:Rule val compose=createAndroidComposeRule<MainActivity>()
    @Test fun allDestinationsOpenWithoutHardwareAndNeverInventReadings() {
        compose.onNodeWithText("Welcome back\nto RHIZON").assertExists()
        compose.onNodeWithText("Снимков пока нет").assertExists()
        capture("phone-home")
        navigate("Приборы"); compose.onNodeWithText("Подключение").assertExists(); capture("phone-devices")
        compose.onNodeWithText("IP датчиков").performScrollTo().assertExists(); capture("phone-devices-ip")
        navigate("Измерения"); compose.onNodeWithText("0 сохранено на этом телефоне").assertExists(); capture("phone-history")
        navigate("Камера"); compose.onNodeWithText("Снимков пока нет").assertExists(); capture("phone-camera")
        navigate("ИИ-анализ"); compose.onNodeWithText("Анализ пока недоступен").assertExists(); capture("phone-analysis")
        navigate("ИИ-ассистент"); compose.onNodeWithText("Провайдер пока не подключён").assertExists()
        navigate("Настройки"); compose.onNodeWithText("На этом телефоне").assertExists(); capture("phone-settings")
    }
    private fun navigate(label:String) {
        compose.onNodeWithContentDescription("Все разделы").performClick()
        compose.onAllNodesWithText(label).filterToOne(hasAnyAncestor(hasTestTag("drawer"))).performClick()
        compose.waitForIdle()
    }
    private fun capture(name:String) {
        compose.waitForIdle()
        val instrumentation=InstrumentationRegistry.getInstrumentation()
        // Let the Android launch/system-bar transition finish before taking a static review capture.
        android.os.SystemClock.sleep(1000)
        val image=instrumentation.uiAutomation.takeScreenshot() ?: error("No emulator screenshot")
        val root=File(instrumentation.targetContext.filesDir,"native-review").apply { mkdirs() }
        File(root,"$name.png").outputStream().use { image.compress(Bitmap.CompressFormat.PNG,100,it) }
    }
}
