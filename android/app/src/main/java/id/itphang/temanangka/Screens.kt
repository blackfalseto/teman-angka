package id.itphang.temanangka

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.itphang.temanangka.core.HistoryItem
import id.itphang.temanangka.core.HistoryRecord
import id.itphang.temanangka.core.LevelInfo
import id.itphang.temanangka.core.Question
import kotlinx.coroutines.delay

@Composable
fun RootScreen(vm: AppViewModel) {
    SkyBackground {
        Box(Modifier.fillMaxSize()) {
            Column(Modifier.fillMaxSize().statusBarsPadding()) {
                when (val screen = vm.screen) {
                    is Screen.Login -> LoginScreen(vm)
                    is Screen.Home -> HomeScreen(vm)
                    is Screen.LevelPicker -> LevelPickerScreen(vm, screen.mode)
                    is Screen.Quiz -> QuizScreen(vm, screen.settings)
                    is Screen.Result -> ResultScreen(vm)
                    is Screen.History -> HistoryScreen(vm)
                    is Screen.Detail -> DetailScreen(vm, screen.id)
                    is Screen.Guide -> GuideScreen(vm)
                }
            }
            vm.toast?.let { message ->
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.BottomCenter) {
                    Text(
                        text = message,
                        color = Color.White,
                        fontFamily = ToyFont,
                        fontWeight = FontWeight.Bold,
                        fontSize = 14.sp,
                        textAlign = TextAlign.Center,
                        modifier = Modifier
                            .padding(bottom = 36.dp, start = 24.dp, end = 24.dp)
                            .clip(RoundedCornerShape(999.dp))
                            .background(Toy.BlueShadow.copy(alpha = 0.95f))
                            .padding(horizontal = 18.dp, vertical = 12.dp)
                    )
                }
                LaunchedEffect(message) {
                    delay(3200)
                    vm.dismissToast()
                }
            }
        }
    }
}

/* ------------------------------------------------------------------ login */

@Composable
fun LoginScreen(vm: AppViewModel) {
    var name by remember { mutableStateOf("") }
    var pin by remember { mutableStateOf("") }
    var error by remember { mutableStateOf<String?>(null) }
    var busy by remember { mutableStateOf(false) }
    val canSubmit = name.trim().length >= 2 && pin.length == 6 && !busy

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 18.dp)
    ) {
        Spacer(Modifier.height(16.dp))
        Column(
            Modifier
                .clip(RoundedCornerShape(20.dp))
                .background(Color.White.copy(alpha = 0.88f))
                .padding(horizontal = 18.dp, vertical = 10.dp)
        ) {
            Text("Teman Angka", color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 30.sp)
            Text(
                "Belajar berhitung bersama Kiko",
                color = Color(0xFFB35F00),
                fontFamily = ToyFont,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 13.sp
            )
        }
        Spacer(Modifier.height(10.dp))
        SpeechBubble("Hai! Aku Kiko 🦉 Siapa yang mau belajar hari ini? Tulis nama panggilan dan PIN rahasiamu ya!")
        Image(
            painter = painterResource(R.drawable.mascot_wave),
            contentDescription = "Kiko",
            modifier = Modifier
                .fillMaxWidth()
                .height(160.dp)
                .padding(vertical = 6.dp)
        )
        ToyCard(contentPadding = 16.dp) {
            Text("Nama panggilan", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp)
            Spacer(Modifier.height(6.dp))
            KidField(value = name, placeholder = "Contoh: Dzikri", onChange = { name = it.take(40) })
            Spacer(Modifier.height(12.dp))
            Text("PIN rahasia (6 angka)", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp)
            Spacer(Modifier.height(6.dp))
            KidField(
                value = pin,
                placeholder = "••••••",
                secret = true,
                numeric = true,
                onChange = { pin = it.filter { ch -> ch.isDigit() }.take(6) }
            )
            error?.let {
                Spacer(Modifier.height(8.dp))
                Text(it, color = Color(0xFFC62828), fontFamily = ToyFont, fontWeight = FontWeight.Bold, fontSize = 12.sp)
            }
            Spacer(Modifier.height(14.dp))
            ToyButton(text = if (busy) "Memeriksa…" else "Mulai Belajar", enabled = canSubmit, modifier = Modifier.fillMaxWidth()) {
                busy = true
                error = vm.login(name, pin)
                busy = false
            }
            Spacer(Modifier.height(8.dp))
            Text(
                "Profil baru dibuat otomatis. Semua data tersimpan di perangkat ini.",
                color = Toy.InkSoft,
                fontFamily = ToyFont,
                fontWeight = FontWeight.SemiBold,
                fontSize = 11.sp,
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )
        }
        Spacer(Modifier.height(24.dp))
    }
}

@Composable
fun KidField(
    value: String,
    placeholder: String,
    secret: Boolean = false,
    numeric: Boolean = false,
    onChange: (String) -> Unit
) {
    TextField(
        value = value,
        onValueChange = onChange,
        placeholder = { Text(placeholder, color = Toy.InkSoft.copy(alpha = 0.7f), fontFamily = ToyFont, fontWeight = FontWeight.SemiBold) },
        singleLine = true,
        visualTransformation = if (secret) PasswordVisualTransformation() else androidx.compose.ui.text.input.VisualTransformation.None,
        keyboardOptions = KeyboardOptions(keyboardType = if (numeric) KeyboardType.Number else KeyboardType.Text),
        textStyle = androidx.compose.ui.text.TextStyle(
            color = Toy.Ink,
            fontFamily = ToyFont,
            fontWeight = FontWeight.Bold,
            fontSize = 16.sp
        ),
        colors = TextFieldDefaults.colors(
            focusedContainerColor = Color(0xFFE1F5FE),
            unfocusedContainerColor = Color(0xFFE1F5FE),
            focusedIndicatorColor = Color.Transparent,
            unfocusedIndicatorColor = Color.Transparent
        ),
        shape = RoundedCornerShape(16.dp),
        modifier = Modifier
            .fillMaxWidth()
            .border(3.dp, Toy.BorderBlue, RoundedCornerShape(16.dp))
    )
}

/* ------------------------------------------------------------------- home */

@Composable
fun HomeScreen(vm: AppViewModel) {
    val stats = remember(vm.history) { vm.stats() }
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val compact = maxHeight < 700.dp
        val gap = if (compact) 9.dp else 12.dp
        val cardHeight = if (compact) 116.dp else 140.dp
        Column(Modifier.fillMaxSize()) {
            LazyColumn(
                Modifier.weight(1f).fillMaxWidth(),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = if (compact) 8.dp else 10.dp, bottom = 8.dp),
                verticalArrangement = Arrangement.spacedBy(gap)
            ) {
                item { HomeHeader(vm, stats, compact) }
                item { MissionBanner(compact) }
                item {
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        ModeCard("addition", "sym_plus", "Tambah", "Hasil sampai 170", ToyTone.Green, vm, Modifier.weight(1f), cardHeight)
                        ModeCard("subtraction", "sym_minus", "Kurang", "Angka 0–170", ToyTone.Red, vm, Modifier.weight(1f), cardHeight)
                    }
                }
                item {
                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        ModeCard("multiply", "sym_multiply", "Kali", "Tabel 1–10", ToyTone.Orange, vm, Modifier.weight(1f), cardHeight)
                        ModeCard("division", "sym_divide", "Bagi", "Pembagi 1–10", ToyTone.Purple, vm, Modifier.weight(1f), cardHeight)
                    }
                }
                item {
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        GhostTile("🎲 Campuran", Modifier.weight(1f)) { vm.go(Screen.LevelPicker("mixed")) }
                        GhostTile("🔁 Ulang (${vm.reviewQuestions().size})", Modifier.weight(1f)) { vm.go(Screen.LevelPicker("review")) }
                    }
                }
                item {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        StatPill(value = "${vm.history.size}", label = "Sesi", modifier = Modifier.weight(1f), borderColor = Toy.BorderBlue)
                        StatPill(value = "${stats.score}%", label = "Nilai mandiri", modifier = Modifier.weight(1f), borderColor = Toy.BorderGreen)
                        StatPill(value = "${stats.total}", label = "Soal", modifier = Modifier.weight(1f), borderColor = Toy.BorderYellow)
                    }
                }
            }
            BottomBar(current = 0, onSelect = { index ->
                when (index) {
                    1 -> vm.go(Screen.History)
                    2 -> vm.go(Screen.Guide)
                }
            })
        }
    }
}

@Composable
fun HomeHeader(vm: AppViewModel, stats: id.itphang.temanangka.core.ScoreSummary, compact: Boolean = false) {
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(22.dp))
            .background(Color.White.copy(alpha = 0.95f))
            .border(3.dp, Toy.BorderBlue, RoundedCornerShape(22.dp))
            .padding(10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Avatar(size = if (compact) 40.dp else 46.dp)
        Spacer(Modifier.width(if (compact) 8.dp else 10.dp))
        Column(Modifier.weight(1f)) {
            Text(vm.profile?.name ?: "Teman", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 17.sp, maxLines = 1)
            Text(
                "Level ${(stats.independent / 30) + 1} • " + when {
                    stats.independent < 30 -> "Pemula"
                    stats.independent < 60 -> "Penjelajah"
                    else -> "Juara"
                },
                color = Toy.BlueBottom,
                fontFamily = ToyFont,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 11.sp
            )
        }
        Row(
            Modifier
                .clip(RoundedCornerShape(999.dp))
                .background(Color(0xFFFFF3C4))
                .border(2.dp, Toy.Gold, RoundedCornerShape(999.dp))
                .padding(horizontal = 10.dp, vertical = 6.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("⭐", fontSize = 12.sp)
            Spacer(Modifier.width(4.dp))
            Text("${stats.independent}", color = Color(0xFF8D5A00), fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 14.sp)
        }
        Spacer(Modifier.width(6.dp))
        Box(
            Modifier
                .size(38.dp)
                .clip(CircleShape)
                .background(Color.White)
                .border(2.dp, Toy.BorderBlue, CircleShape)
                .clickable { vm.logout() },
            contentAlignment = Alignment.Center
        ) { Text("🔄", fontSize = 16.sp) }
    }
}

@Composable
fun MissionBanner(compact: Boolean) {
    val bannerHeight = if (compact) 104.dp else 116.dp
    val titleSize = if (compact) 15.sp else 17.sp
    Box(Modifier.fillMaxWidth().height(bannerHeight + 6.dp)) {
        Box(
            Modifier
                .fillMaxWidth()
                .height(bannerHeight)
                .offset(y = 6.dp)
                .clip(RoundedCornerShape(24.dp))
                .background(Toy.BlueShadow)
        )
        Row(
            Modifier
                .fillMaxWidth()
                .height(bannerHeight)
                .clip(RoundedCornerShape(24.dp))
                .background(Brush.linearGradient(listOf(Toy.BlueBottom, Color(0xFF26C6DA))))
                .padding(horizontal = 13.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    "MISI HARI INI",
                    color = Color.White,
                    fontFamily = ToyFont,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 9.sp,
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(Color.White.copy(alpha = 0.25f))
                        .padding(horizontal = 8.dp, vertical = 2.dp)
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    "Ayo kumpulkan 3 bintang!",
                    color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = titleSize, maxLines = 2
                )
                Text(
                    "Selesaikan 5 soal pertama tanpa petunjuk.",
                    color = Color.White.copy(alpha = 0.95f), fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 10.sp, maxLines = 2
                )
            }
            Image(
                painter = painterResource(R.drawable.mascot_teach),
                contentDescription = "Kiko mengajar",
                modifier = Modifier.height(if (compact) 68.dp else 88.dp)
            )
        }
    }
}

@Composable
fun ModeCard(mode: String, symbol: String, title: String, subtitle: String, tone: ToyTone, vm: AppViewModel, modifier: Modifier = Modifier, cardHeight: Dp = 140.dp) {
    val symbolRes = remember(symbol) {
        when (symbol) {
            "sym_plus" -> R.drawable.sym_plus
            "sym_minus" -> R.drawable.sym_minus
            "sym_multiply" -> R.drawable.sym_multiply
            else -> R.drawable.sym_divide
        }
    }
    Box(modifier.height(cardHeight + 6.dp)) {
        Box(
            Modifier
                .fillMaxWidth()
                .height(cardHeight)
                .offset(y = 6.dp)
                .clip(RoundedCornerShape(24.dp))
                .background(tone.pastel)
        )
        Column(
            Modifier
                .fillMaxWidth()
                .height(cardHeight)
                .clip(RoundedCornerShape(24.dp))
                .background(Color.White)
                .border(3.dp, tone.pastel, RoundedCornerShape(24.dp))
                .clickable { vm.go(Screen.LevelPicker(mode)) }
                .padding(horizontal = 10.dp, vertical = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Image(painterResource(symbolRes), contentDescription = title, modifier = Modifier.height(46.dp))
            Spacer(Modifier.height(4.dp))
            Text(title, color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 16.sp, maxLines = 1)
            Text(subtitle, color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 10.sp, maxLines = 1)
        }
    }
}

@Composable
fun GhostTile(label: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Box(
        modifier
            .height(46.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(Color.White.copy(alpha = 0.9f))
            .border(2.5.dp, Toy.BlueBottom.copy(alpha = 0.6f), RoundedCornerShape(16.dp))
            .clickable { onClick() },
        contentAlignment = Alignment.Center
    ) {
        Text(label, color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 14.sp)
    }
}

@Composable
fun BottomBar(current: Int, onSelect: (Int) -> Unit) {
    val items = listOf("🏠" to "Beranda", "🏆" to "Riwayat", "📖" to "Panduan")
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 14.dp, vertical = 8.dp)
            .clip(RoundedCornerShape(24.dp))
            .background(Color.White.copy(alpha = 0.95f))
            .border(2.5.dp, Toy.BorderBlue, RoundedCornerShape(24.dp))
            .padding(6.dp),
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        items.forEachIndexed { index, item ->
            val active = index == current
            Column(
                Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(18.dp))
                    .background(if (active) Toy.BlueBottom else Color.Transparent)
                    .clickable { onSelect(index) }
                    .padding(vertical = 8.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(item.first, fontSize = 16.sp)
                Text(
                    item.second,
                    color = if (active) Color.White else Toy.InkSoft,
                    fontFamily = ToyFont,
                    fontWeight = FontWeight.ExtraBold,
                    fontSize = 10.sp
                )
            }
        }
    }
}


@Composable
fun ScreenTitle(title: String, subtitle: String? = null, modifier: Modifier = Modifier) {
    Column(
        modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(Color.White.copy(alpha = 0.9f))
            .border(2.5.dp, Toy.BorderBlue, RoundedCornerShape(18.dp))
            .padding(horizontal = 14.dp, vertical = 8.dp)
    ) {
        Text(title, color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 24.sp)
        if (subtitle != null) {
            Text(subtitle, color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 11.sp)
        }
    }
}
