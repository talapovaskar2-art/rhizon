package kz.rhizon.nativeapp.ui

import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.*
import androidx.compose.ui.unit.sp
import kz.rhizon.nativeapp.R

val Ink = Color(0xFF081520)
val Panel = Color(0xFF132632)
val Mint = Color(0xFF79E8C3)
val Paper = Color(0xFFF0F6F6)
val Quiet = Color(0xFFB2C3CA)
val Coral = Color(0xFFFFAA8E)
private val Manrope = FontFamily(Font(R.font.manrope_regular, FontWeight.Normal), Font(R.font.manrope_bold, FontWeight.Bold))
@Composable fun RhizonTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(primary = Mint, onPrimary = Color(0xFF09271F), primaryContainer = Color(0xFF24483D), onPrimaryContainer = Mint,
            secondary = Coral, secondaryContainer = Color(0xFF24483D), onSecondaryContainer = Mint, background = Ink, surface = Panel,
            onBackground = Paper, onSurface = Paper, onSurfaceVariant = Quiet, outline = Color(0xFF46616F), error = Color(0xFFFFB4AB)),
        typography = Typography(
            headlineLarge = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 30.sp, lineHeight = 38.sp),
            headlineSmall = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 24.sp, lineHeight = 32.sp),
            titleLarge = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 21.sp, lineHeight = 29.sp),
            titleMedium = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 16.sp, lineHeight = 24.sp),
            bodyLarge = TextStyle(fontFamily = Manrope, fontSize = 16.sp, lineHeight = 25.sp),
            bodyMedium = TextStyle(fontFamily = Manrope, fontSize = 14.sp, lineHeight = 22.sp),
            labelLarge = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 14.sp, lineHeight = 20.sp)), content = content)
}
