package kz.rhizon.nativeapp

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import kz.rhizon.nativeapp.ui.*
import org.junit.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.*
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk=[35],application=RhizonApplication::class,qualifiers="w412dp-h915dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class ScreenTest {
    @get:Rule val compose=createAndroidComposeRule<ComponentActivity>()
    @Test fun rendersRealEmptyDashboardAndDeviceConnection() {
        val model=RhizonViewModel(compose.activity.application)
        compose.setContent { RhizonTheme { RhizonApp(model,{}) } }
        compose.onNodeWithText("Welcome back\nto RHIZON").assertExists()
        compose.onNodeWithText("Снимков пока нет").assertExists()
        capture("home-phone")
        compose.onNodeWithContentDescription("Подключение приборов").performClick()
        compose.onNodeWithText("Подключение",useUnmergedTree=true).assertExists()
        compose.onNodeWithText("IP датчиков").performScrollTo().assertExists()
        capture("devices-phone")
    }
    private fun capture(name:String) {
        val output=File("build/review/$name.png"); output.parentFile!!.mkdirs()
        compose.runOnIdle {
            val view=compose.activity.window.decorView
            val bitmap=Bitmap.createBitmap(view.width,view.height,Bitmap.Config.ARGB_8888)
            view.draw(Canvas(bitmap))
            output.outputStream().use { stream -> bitmap.compress(Bitmap.CompressFormat.PNG,100,stream) }
        }
    }
}
