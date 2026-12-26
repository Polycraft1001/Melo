package org.francestudent.melo.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily

// "Vinyle" theme: same colors as `AppSkin.vinyl` on iOS.
private val Amber = Color(0xFFE9A23B)
private val OnAmber = Color(0xFF2A1703)

private val LightColors = lightColorScheme(
    primary = Color(0xFF9A430D),
    onPrimary = Color(0xFFFFF9EE),
    primaryContainer = Amber,
    onPrimaryContainer = OnAmber,
    secondaryContainer = Amber,
    onSecondaryContainer = OnAmber,
    background = Color(0xFFF5EBDA),
    onBackground = Color(0xFF241710),
    surface = Color(0xFFF5EBDA),
    onSurface = Color(0xFF241710),
    onSurfaceVariant = Color(0xFF6B5443),
    surfaceVariant = Color(0xFFE8D9C0),
    surfaceContainer = Color(0xFFFFF9EE),
    surfaceContainerHigh = Color(0xFFEFE3CF),
    surfaceContainerHighest = Color(0xFFE8D9C0),
    error = Color(0xFFA83E1C),
    outline = Color(0xFF8A6A4E),
    outlineVariant = Color(0x598A6A4E),
)

private val DarkColors = darkColorScheme(
    primary = Amber,
    onPrimary = OnAmber,
    primaryContainer = Amber,
    onPrimaryContainer = OnAmber,
    secondaryContainer = Amber,
    onSecondaryContainer = OnAmber,
    background = Color(0xFF1A120D),
    onBackground = Color(0xFFF7EDE0),
    surface = Color(0xFF1A120D),
    onSurface = Color(0xFFF7EDE0),
    onSurfaceVariant = Color(0xFFC2AC96),
    surfaceVariant = Color(0xFF3A2A1F),
    surfaceContainer = Color(0xFF281C14),
    surfaceContainerHigh = Color(0xFF2F2219),
    surfaceContainerHighest = Color(0xFF3A2A1F),
    error = Color(0xFFE07B57),
    outline = Color(0xFFC79B6B),
    outlineVariant = Color(0x59C79B6B),
)

private fun TextStyle.serif() = copy(fontFamily = FontFamily.Serif)

private val SerifTypography = Typography().run {
    copy(
        headlineMedium = headlineMedium.serif(),
        headlineSmall = headlineSmall.serif(),
        titleLarge = titleLarge.serif(),
        titleMedium = titleMedium.serif(),
        bodyLarge = bodyLarge.serif(),
        bodyMedium = bodyMedium.serif(),
        labelLarge = labelLarge.serif(),
    )
}

@Composable
fun MeloTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = if (isSystemInDarkTheme()) DarkColors else LightColors,
        typography = SerifTypography,
        content = content,
    )
}
