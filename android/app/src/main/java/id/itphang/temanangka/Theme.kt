package id.itphang.temanangka

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.Typography
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.itphang.temanangka.core.Question
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/* ---------------------------------------------------------------- palette */

object Toy {
    val SkyTop = Color(0xFF4FC3F7)
    val SkyMid = Color(0xFF81D4FA)
    val SkyBottom = Color(0xFFE1F5FE)

    val GreenTop = Color(0xFF81C784)
    val GreenBottom = Color(0xFF43A047)
    val GreenShadow = Color(0xFF1B5E20)

    val OrangeTop = Color(0xFFFFB74D)
    val OrangeBottom = Color(0xFFFB8C00)
    val OrangeShadow = Color(0xFFE65100)

    val BlueTop = Color(0xFF4FC3F7)
    val BlueBottom = Color(0xFF0288D1)
    val BlueShadow = Color(0xFF01579B)

    val PurpleTop = Color(0xFFCE93D8)
    val PurpleBottom = Color(0xFF8E24AA)
    val PurpleShadow = Color(0xFF4A148C)

    val RedTop = Color(0xFFEF9A9A)
    val RedBottom = Color(0xFFE53935)
    val RedShadow = Color(0xFFB71C1C)

    val Ink = Color(0xFF1B3A57)
    val InkSoft = Color(0xFF5B7A99)

    val BorderYellow = Color(0xFFFFE082)
    val BorderBlue = Color(0xFFB3E5FC)
    val BorderGreen = Color(0xFFC8E6C9)
    val BorderPink = Color(0xFFF8BBD0)
    val BorderPurple = Color(0xFFD1C4E9)

    val CardShadow = Color(0x33000000)
    val Gold = Color(0xFFFFC107)
}

enum class ToyTone(
    val top: Color,
    val bottom: Color,
    val shadow: Color,
    val pastel: Color
) {
    Green(Toy.GreenTop, Toy.GreenBottom, Toy.GreenShadow, Toy.BorderGreen),
    Orange(Toy.OrangeTop, Toy.OrangeBottom, Toy.OrangeShadow, Toy.BorderYellow),
    Blue(Toy.BlueTop, Toy.BlueBottom, Toy.BlueShadow, Toy.BorderBlue),
    Purple(Toy.PurpleTop, Toy.PurpleBottom, Toy.PurpleShadow, Toy.BorderPurple),
    Red(Toy.RedTop, Toy.RedBottom, Toy.RedShadow, Toy.BorderPink)
}

val ToyFont: FontFamily = FontFamily.SansSerif

@Composable
fun TemanAngkaTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = lightColorScheme(
            primary = Toy.GreenBottom,
            onPrimary = Color.White,
            secondary = Toy.OrangeBottom,
            onSecondary = Color.White,
            background = Toy.SkyMid,
            onBackground = Toy.Ink,
            surface = Color.White,
            onSurface = Toy.Ink
        ),
        typography = Typography(),
        content = content
    )
}

/* ---------------------------------------------------------- background art */

@Composable
fun SkyBackground(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(Toy.SkyTop, Toy.SkyMid, Toy.SkyBottom)))
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height

            fun puff(cx: Float, cy: Float, r: Float, alpha: Float) {
                drawCircle(color = Color.White.copy(alpha = alpha), radius = r, center = Offset(cx, cy))
            }

            fun cloud(cx: Float, cy: Float, s: Float, alpha: Float) {
                puff(cx, cy, s, alpha)
                puff(cx - s * 0.9f, cy + s * 0.25f, s * 0.72f, alpha)
                puff(cx + s * 0.95f, cy + s * 0.22f, s * 0.66f, alpha)
                puff(cx + s * 0.35f, cy - s * 0.45f, s * 0.6f, alpha)
            }

            cloud(w * 0.22f, h * 0.09f, 26f, 0.85f)
            cloud(w * 0.78f, h * 0.16f, 20f, 0.7f)
            cloud(w * 0.55f, h * 0.05f, 15f, 0.55f)
            cloud(w * 0.08f, h * 0.34f, 16f, 0.4f)

            // hills
            drawRoundRect(
                color = Color(0xFFA5D6A7),
                topLeft = Offset(-w * 0.35f, h * 0.88f),
                size = Size(w * 0.95f, h * 0.5f),
                cornerRadius = CornerRadius(w * 0.5f)
            )
            drawRoundRect(
                color = Color(0xFF81C784),
                topLeft = Offset(w * 0.42f, h * 0.9f),
                size = Size(w * 0.95f, h * 0.5f),
                cornerRadius = CornerRadius(w * 0.5f)
            )
            drawRoundRect(
                color = Color(0xFF66BB6A),
                topLeft = Offset(w * 0.1f, h * 1.02f),
                size = Size(w * 0.8f, h * 0.4f),
                cornerRadius = CornerRadius(w * 0.4f)
            )
        }
        content()
    }
}

/* ------------------------------------------------------------- components */

@Composable
fun ToyCard(
    modifier: Modifier = Modifier,
    borderColor: Color = Toy.BorderBlue,
    contentPadding: Dp = 16.dp,
    onClick: (() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit
) {
    Box(modifier = modifier) {
        Box(
            Modifier
                .matchParentSize()
                .offset(y = 6.dp)
                .background(Toy.CardShadow, RoundedCornerShape(24.dp))
        )
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(24.dp))
                .background(Color.White)
                .then(if (onClick != null) Modifier.clickable { onClick() } else Modifier)
                .border(3.dp, borderColor, RoundedCornerShape(24.dp))
                .padding(contentPadding),
            content = content
        )
    }
}

@Composable
fun ToyButton(
    text: String,
    modifier: Modifier = Modifier,
    tone: ToyTone = ToyTone.Green,
    enabled: Boolean = true,
    fontSize: TextUnit = 18.sp,
    leading: (@Composable () -> Unit)? = null,
    onClick: () -> Unit
) {
    Box(modifier = modifier.height(66.dp)) {
        Box(
            Modifier
                .fillMaxWidth()
                .height(60.dp)
                .offset(y = 6.dp)
                .background(tone.shadow, RoundedCornerShape(20.dp))
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .height(60.dp)
                .clip(RoundedCornerShape(20.dp))
                .background(Brush.verticalGradient(listOf(tone.top, tone.bottom)))
                .clickable(enabled = enabled) { onClick() }
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (leading != null) {
                leading()
                Spacer(Modifier.width(8.dp))
            }
            Text(
                text = text,
                color = if (enabled) Color.White else Color.White.copy(alpha = 0.7f),
                fontFamily = ToyFont,
                fontWeight = FontWeight.Black,
                fontSize = fontSize,
                textAlign = TextAlign.Center,
                maxLines = 1
            )
        }
    }
}

@Composable
fun ToyChip(
    text: String,
    selected: Boolean,
    modifier: Modifier = Modifier,
    tone: ToyTone = ToyTone.Blue,
    onClick: () -> Unit
) {
    val bg = if (selected) Brush.verticalGradient(listOf(tone.top, tone.bottom))
    else Brush.verticalGradient(listOf(Color.White, Color(0xFFF2F8FC)))
    val txt = if (selected) Color.White else Toy.Ink
    Box(
        modifier = modifier
            .height(48.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(bg)
            .border(2.dp, if (selected) tone.shadow else Toy.BorderBlue, RoundedCornerShape(16.dp))
            .clickable { onClick() },
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = text,
            color = txt,
            fontFamily = ToyFont,
            fontWeight = FontWeight.ExtraBold,
            fontSize = 16.sp
        )
    }
}

@Composable
fun ToyProgressBar(
    progress: Float,
    modifier: Modifier = Modifier,
    tone: ToyTone = ToyTone.Green
) {
    Box(
        modifier = modifier
            .height(16.dp)
            .clip(RoundedCornerShape(8.dp))
            .background(Color(0xFFD6ECF7))
            .border(2.dp, Color.White, RoundedCornerShape(8.dp))
    ) {
        Box(
            Modifier
                .fillMaxHeight()
                .fillMaxWidth(progress.coerceIn(0f, 1f))
                .clip(RoundedCornerShape(8.dp))
                .background(Brush.horizontalGradient(listOf(tone.top, tone.bottom)))
        )
    }
}

@Composable
fun Avatar(size: Dp = 58.dp, ring: Color = Color.White) {
    Box(
        modifier = Modifier
            .size(size)
            .clip(CircleShape)
            .background(Brush.verticalGradient(listOf(Color.White, Toy.SkyBottom)))
            .border(3.dp, ring, CircleShape),
        contentAlignment = Alignment.Center
    ) {
        Image(
            painter = painterResource(R.drawable.mascot_wave),
            contentDescription = "Kiko",
            modifier = Modifier.fillMaxSize().padding(3.dp),
            contentScale = ContentScale.Fit
        )
    }
}

@Composable
fun SpeechBubble(
    text: String,
    modifier: Modifier = Modifier,
    borderColor: Color = Toy.BorderYellow
) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(20.dp))
            .background(Color.White)
            .border(3.dp, borderColor, RoundedCornerShape(20.dp))
            .padding(horizontal = 14.dp, vertical = 10.dp)
    ) {
        Text(
            text = text,
            color = Toy.Ink,
            fontFamily = ToyFont,
            fontWeight = FontWeight.Bold,
            fontSize = 15.sp
        )
    }
}

@Composable
fun StatPill(
    value: String,
    label: String,
    modifier: Modifier = Modifier,
    borderColor: Color = Toy.BorderGreen
) {
    Box(modifier = modifier) {
        Box(
            Modifier
                .matchParentSize()
                .offset(y = 4.dp)
                .background(Toy.CardShadow, RoundedCornerShape(18.dp))
        )
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(18.dp))
                .background(Color.White)
                .border(3.dp, borderColor, RoundedCornerShape(18.dp))
                .padding(vertical = 10.dp, horizontal = 6.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text(
                text = value,
                color = Toy.Ink,
                fontFamily = ToyFont,
                fontWeight = FontWeight.Black,
                fontSize = 22.sp,
                textAlign = TextAlign.Center
            )
            Text(
                text = label,
                color = Toy.InkSoft,
                fontFamily = ToyFont,
                fontWeight = FontWeight.Bold,
                fontSize = 12.sp,
                textAlign = TextAlign.Center
            )
        }
    }
}

@Composable
fun SectionTitle(text: String, modifier: Modifier = Modifier) {
    Text(
        text = text,
        modifier = modifier,
        color = Toy.Ink,
        fontFamily = ToyFont,
        fontWeight = FontWeight.Black,
        fontSize = 18.sp
    )
}

/* ------------------------------------------------------------------ utils */

fun formatTanggalId(raw: String): String {
    val iso = raw.trim()
    if (iso.isEmpty()) return "-"
    val withZone = listOf(
        "yyyy-MM-dd'T'HH:mm:ss.SSSXXX",
        "yyyy-MM-dd'T'HH:mm:ssXXX",
        "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
        "yyyy-MM-dd'T'HH:mm:ss'Z'",
        "yyyy-MM-dd'T'HH:mm:ss.SSS",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd"
    )
    val out = SimpleDateFormat("d MMM yyyy HH.mm", Locale("id", "ID"))
    for (pattern in withZone) {
        try {
            val parser = SimpleDateFormat(pattern, Locale.US)
            parser.isLenient = false
            if (pattern.endsWith("'Z'")) parser.timeZone = TimeZone.getTimeZone("UTC")
            val date: Date = parser.parse(iso) ?: continue
            return out.format(date)
        } catch (_: Throwable) {
            // coba pola berikutnya
        }
    }
    return iso
}

fun formatTanggalSingkat(raw: String): String {
    val full = formatTanggalId(raw)
    if (full == "-") return "-"
    val parts = full.split(" ")
    return if (parts.size >= 2) "${parts[0]} ${parts[1]}" else full
}

fun isoNow(): String {
    val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US)
    fmt.timeZone = TimeZone.getTimeZone("UTC")
    return fmt.format(Date())
}

fun questionText(q: Question): String {
    val n = q.nums
    fun at(i: Int): String = n.getOrNull(i)?.toString() ?: "?"
    val k = q.kind.lowercase(Locale.US)
    return when {
        k.contains("tambah") || k.contains("add") || k.contains("plus") -> "${at(0)} + ${at(1)} ="
        k.contains("kurang") || k.contains("sub") || k.contains("minus") -> "${at(0)} - ${at(1)} ="
        k.contains("kali") || k.contains("mult") || k.contains("mul") || k.contains("times") -> "${at(0)} × ${at(1)} ="
        k.contains("bagi") || k.contains("div") -> "${at(0)} ÷ ${at(1)} ="
        k.contains("persen") || k.contains("percent") || k.contains("pct") -> "${at(0)}% dari ${at(1)} ="
        k.contains("akar") || k.contains("sqrt") || k.contains("root") -> "√${at(0)} ="
        k.contains("lebih") || k.contains("banding") || k.contains("compare") ||
            k.contains("kurangdari") || k.contains("less") || k.contains("greater") -> "${at(0)} ? ${at(1)}"
        k.contains("campur") || k.contains("mix") || k.contains("acak") -> n.joinToString(" · ")
        else -> if (n.isEmpty()) "Soal" else n.joinToString(" ") 
    }
}

fun questionSymbolRes(kind: String): Int {
    val k = kind.lowercase(Locale.US)
    return when {
        k.contains("tambah") || k.contains("add") -> R.drawable.sym_plus
        k.contains("kurang") || k.contains("sub") -> R.drawable.sym_minus
        k.contains("kali") || k.contains("mul") -> R.drawable.sym_multiply
        k.contains("bagi") || k.contains("div") -> R.drawable.sym_divide
        k.contains("persen") || k.contains("percent") -> R.drawable.sym_percent
        k.contains("akar") || k.contains("sqrt") -> R.drawable.sym_sqrt
        k.contains("lebih") || k.contains("banding") -> R.drawable.sym_greater
        else -> R.drawable.sym_equals
    }
}

fun pesanError(t: Throwable): String {
    val m = t.message
    return if (m.isNullOrBlank()) "Ada yang salah. Coba lagi ya." else m
}
