package id.itphang.temanangka

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.itphang.temanangka.core.HistoryItem
import id.itphang.temanangka.core.HistoryRecord
import id.itphang.temanangka.core.LevelInfo
import id.itphang.temanangka.core.Question

/* --------------------------------------------------------------- pemilih level */

@Composable
fun LevelPickerScreen(vm: AppViewModel, modeKey: String) {
    val info = vm.mode(modeKey)
    var selected by remember { mutableStateOf(info?.levels?.firstOrNull()?.id ?: "review") }
    var table by remember { mutableStateOf(6) }
    var count by remember { mutableStateOf(10) }
    val reviewCount = vm.reviewQuestions().size
    val custom = (modeKey == "multiply" && selected == "m-custom") || (modeKey == "division" && selected == "d-custom")

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            GhostTile("← Kembali", Modifier.width(120.dp)) { vm.go(Screen.Home) }
            Spacer(Modifier.weight(1f))
            Text(info?.title ?: "Latihan", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 16.sp)
        }
        LazyColumn(
            Modifier.fillMaxSize(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            item {
                ToyCard(contentPadding = 16.dp) {
                    if (modeKey == "review") {
                        Text(
                            if (reviewCount > 0) "Siap mencoba lagi?" else "Belum ada soal ulangan",
                            color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 19.sp
                        )
                        Text(
                            if (reviewCount > 0) "Ada $reviewCount soal yang perlu dilatih kembali." else "Selesaikan latihan biasa dulu ya.",
                            color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 12.sp
                        )
                        Spacer(Modifier.height(6.dp))
                    } else {
                        info?.levels?.forEach { level ->
                            LevelRow(level, selected == level.id) { selected = level.id }
                            Spacer(Modifier.height(8.dp))
                        }
                    }
                    if (custom) {
                        Text(
                            if (modeKey == "division") "Pilih pembagi" else "Pilih tabel",
                            color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp
                        )
                        Spacer(Modifier.height(6.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            (1..10).forEach { value ->
                                Box(
                                    Modifier
                                        .weight(1f)
                                        .height(42.dp)
                                        .clip(RoundedCornerShape(12.dp))
                                        .background(if (table == value) Toy.OrangeBottom else Color.White)
                                        .border(2.dp, if (table == value) Toy.OrangeShadow else Toy.BorderBlue, RoundedCornerShape(12.dp))
                                        .clickable { table = value },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text("$value", color = if (table == value) Color.White else Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black)
                                }
                            }
                        }
                        Spacer(Modifier.height(10.dp))
                    }
                    Text("Jumlah soal", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp)
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(5, 10, 15, 20).forEach { value ->
                            ToyChip("$value", count == value, Modifier.weight(1f), tone = ToyTone.Orange) { count = value }
                        }
                    }
                    Spacer(Modifier.height(12.dp))
                    ToyButton(
                        text = "Mulai Latihan",
                        leading = { Text("🚀", fontSize = 17.sp) },
                        enabled = modeKey != "review" || reviewCount > 0,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        vm.go(
                            Screen.Quiz(
                                QuizSettings(
                                    mode = modeKey,
                                    level = if (modeKey == "review") "review" else selected,
                                    count = if (modeKey == "review") maxOf(1, reviewCount) else count,
                                    table = table
                                )
                            )
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun LevelRow(level: LevelInfo, selected: Boolean, onClick: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(if (selected) Color(0xFFFFF8E1) else Color(0xFFF0F9FF))
            .border(2.5.dp, if (selected) Toy.OrangeTop else Toy.BorderBlue, RoundedCornerShape(18.dp))
            .clickable { onClick() }
            .padding(horizontal = 12.dp, vertical = 9.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(if (level.tag.isEmpty()) "⭐" else "🌱", fontSize = 18.sp)
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            Text(level.title, color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 15.sp)
            Text(
                "${level.detail} · contoh ${level.example}",
                color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 11.sp
            )
        }
        if (level.tag.isNotEmpty()) {
            Text(
                level.tag,
                color = Color.White,
                fontFamily = ToyFont,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 8.sp,
                modifier = Modifier
                    .clip(RoundedCornerShape(999.dp))
                    .background(if (selected) Toy.OrangeTop else Toy.BlueBottom)
                    .padding(horizontal = 7.dp, vertical = 3.dp)
            )
        }
    }
}

/* ----------------------------------------------------------------------- quiz */

class QuizState(val settings: QuizSettings) {
    var questions by mutableStateOf<List<Question>>(emptyList())
    var index by mutableStateOf(0)
    var results by mutableStateOf<List<HistoryItem>>(emptyList())
    var entry by mutableStateOf("")
    var phase by mutableStateOf(0) // 0 answering, 1 correct, 2 revealed
    var hintText by mutableStateOf<String?>(null)
    var solutionLines by mutableStateOf<List<String>>(emptyList())
    var attempts by mutableStateOf(0)
    var firstAnswer by mutableStateOf<Int?>(null)
    var usedHint by mutableStateOf(false)
    var lastWrong by mutableStateOf(false)

    val current: Question? get() = questions.getOrNull(index)
    val independentCount: Int get() = results.count { it.independent }
    val isLast: Boolean get() = index == questions.lastIndex

    fun prepare(vm: AppViewModel) {
        if (questions.isNotEmpty()) return
        questions = runCatching {
            vm.engine.generate(settings.mode, settings.level, settings.count.toUInt(), settings.table, vm.reviewQuestions())
        }.getOrDefault(emptyList())
    }

    fun press(digit: String) {
        if (phase != 0 || entry.length >= 4) return
        entry = if (entry == "0") digit else entry + digit
    }

    fun backspace() {
        if (phase == 0 && entry.isNotEmpty()) entry = entry.dropLast(1)
    }

    fun clear() {
        if (phase == 0) entry = ""
    }

    fun check() {
        val q = current ?: return
        if (phase != 0 || entry.isEmpty()) return
        val value = entry.toIntOrNull() ?: return
        attempts += 1
        if (firstAnswer == null) firstAnswer = value
        if (value == q.answer) {
            results = results + HistoryItem(
                question = q,
                solved = true,
                revealed = false,
                attempts = attempts,
                usedHint = usedHint,
                independent = attempts == 1 && !usedHint,
                firstAnswer = firstAnswer
            )
            phase = 1
            lastWrong = false
        } else {
            lastWrong = true
            entry = ""
        }
    }

    fun hint(vm: AppViewModel) {
        val q = current ?: return
        if (phase != 0) return
        usedHint = true
        hintText = runCatching { vm.engine.hint(q) }.getOrDefault("Coba pecah angkanya jadi puluhan dan satuan.")
    }

    fun reveal(vm: AppViewModel) {
        val q = current ?: return
        if (phase != 0) return
        usedHint = true
        results = results + HistoryItem(
            question = q,
            solved = false,
            revealed = true,
            attempts = attempts,
            usedHint = true,
            independent = false,
            firstAnswer = firstAnswer
        )
        solutionLines = runCatching { vm.engine.solution(q) }.getOrDefault(emptyList())
        phase = 2
        lastWrong = false
    }

    fun next(vm: AppViewModel) {
        if (phase == 0) return
        if (isLast) {
            val record = HistoryRecord(
                id = java.util.UUID.randomUUID().toString(),
                date = isoNow(),
                mode = settings.mode,
                level = settings.level,
                table = settings.table,
                items = results
            )
            vm.save(record)
            vm.go(Screen.Result)
            return
        }
        index += 1
        entry = ""
        attempts = 0
        firstAnswer = null
        usedHint = false
        hintText = null
        solutionLines = emptyList()
        lastWrong = false
        phase = 0
    }
}

@Composable
fun QuizScreen(vm: AppViewModel, settings: QuizSettings) {
    val session = remember(settings) { QuizState(settings) }
    LaunchedEffect(session) { session.prepare(vm) }

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            GhostTile("Jeda", Modifier.width(96.dp)) { vm.go(Screen.Home) }
            Spacer(Modifier.weight(1f))
            ToyProgressBar(session.results.size.toFloat() / maxOf(1, session.questions.size), Modifier.weight(1f), tone = ToyTone.Green)
            Spacer(Modifier.weight(0.4f))
            Text("⭐ ${session.independentCount}", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp)
        }

        LazyColumn(
            Modifier.fillMaxSize(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 20.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item { HelperRow(session) }
            item { QuestionBoard(session) }
            if (session.phase == 0) {
                item { Keypad(session) }
                item {
                    ToyButton("Cek Jawaban", leading = { Text("✓", fontSize = 16.sp) }, enabled = session.entry.isNotEmpty(), modifier = Modifier.fillMaxWidth()) {
                        session.check()
                    }
                }
                item {
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        ToyButton("Petunjuk", tone = ToyTone.Orange, fontSize = 15.sp, modifier = Modifier.weight(1f), enabled = session.hintText == null) { session.hint(vm) }
                        ToyButton("Lihat Cara", tone = ToyTone.Blue, fontSize = 15.sp, modifier = Modifier.weight(1f)) { session.reveal(vm) }
                    }
                }
            } else {
                item { Feedback(session) }
                item {
                    ToyButton(
                        text = if (session.isLast) "Lihat Hasil" else "Soal Berikutnya",
                        leading = { Text(if (session.isLast) "🏆" else "→", fontSize = 16.sp) },
                        modifier = Modifier.fillMaxWidth()
                    ) { session.next(vm) }
                }
            }
        }
    }
}

@Composable
fun HelperRow(session: QuizState) {
    val mascot = when (session.phase) {
        1 -> R.drawable.mascot_celebrate
        2 -> R.drawable.mascot_teach
        else -> R.drawable.mascot_think
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
        Image(painterResource(mascot), contentDescription = "Kiko", modifier = Modifier.size(76.dp))
        Spacer(Modifier.width(6.dp))
        SpeechBubble(text = bubbleText(session), borderColor = Toy.BorderBlue)
    }
}

private fun bubbleText(session: QuizState): String = when {
    session.phase == 1 -> "Hebat! Jawabanmu benar! 🎉"
    session.phase == 2 -> "Ini jawabannya. Ayo pelajari caranya, lalu coba lagi nanti. 😊"
    session.hintText != null -> session.hintText ?: ""
    session.lastWrong -> "Belum tepat. Coba hitung sekali lagi, kamu pasti bisa! ☺"
    else -> "Berapa hasilnya? Ketuk angka jawabanmu ya! 💡"
}

@Composable
fun QuestionBoard(session: QuizState) {
    val q = session.current
    ToyCard(contentPadding = 18.dp, borderColor = Toy.OrangeTop) {
        if (q == null) {
            Text("Menyiapkan soal…", color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.Bold)
        } else {
            Text(
                questionText(q),
                color = Toy.BlueShadow,
                fontFamily = ToyFont,
                fontWeight = FontWeight.Black,
                fontSize = 34.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
                maxLines = 1
            )
            Spacer(Modifier.height(10.dp))
            val shown = if (session.phase == 0) session.entry.ifEmpty { "?" } else "${q.answer}"
            val border = when (session.phase) {
                1 -> Toy.GreenBottom
                2 -> Toy.OrangeShadow
                else -> Toy.BlueBottom
            }
            val fill = when (session.phase) {
                1 -> Color(0xFFE8F5E9)
                2 -> Color(0xFFFFF3E0)
                else -> Color(0xFFE1F5FE)
            }
            Text(
                shown,
                color = border,
                fontFamily = ToyFont,
                fontWeight = FontWeight.Black,
                fontSize = 34.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(66.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(fill)
                    .border(3.dp, border, RoundedCornerShape(18.dp)),
            )
            Spacer(Modifier.height(8.dp))
            Text(
                "Soal ${session.index + 1} dari ${session.questions.size}",
                color = Toy.InkSoft,
                fontFamily = ToyFont,
                fontWeight = FontWeight.ExtraBold,
                fontSize = 11.sp,
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )
        }
    }
}

@Composable
fun Keypad(session: QuizState) {
    Column(verticalArrangement = Arrangement.spacedBy(9.dp)) {
        val rows = listOf(
            listOf("1" to { session.press("1") }, "2" to { session.press("2") }, "3" to { session.press("3") }),
            listOf("4" to { session.press("4") }, "5" to { session.press("5") }, "6" to { session.press("6") }),
            listOf("7" to { session.press("7") }, "8" to { session.press("8") }, "9" to { session.press("9") }),
            listOf("Hapus" to { session.clear() }, "0" to { session.press("0") }, "⌫" to { session.backspace() })
        )
        rows.forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                row.forEach { (label, action) ->
                    Box(
                        Modifier
                            .weight(1f)
                            .height(58.dp)
                            .clip(RoundedCornerShape(18.dp))
                            .background(if (label == "Hapus") Color(0xFFE1F5FE) else Color.White)
                            .border(2.5.dp, Toy.BorderBlue, RoundedCornerShape(18.dp))
                            .clickable { action() },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            label,
                            color = if (label.length > 1 && label != "0") Toy.InkSoft else Toy.BlueShadow,
                            fontFamily = ToyFont,
                            fontWeight = FontWeight.Black,
                            fontSize = if (label.length > 1 && label != "0") 14.sp else 22.sp
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun Feedback(session: QuizState) {
    if (session.phase == 1) {
        SpeechBubble("Benar! " + if (session.results.lastOrNull()?.independent == true) "Jawaban pertama tanpa petunjuk." else "Berhasil setelah berlatih.", borderColor = Toy.BorderGreen)
    } else {
        ToyCard(contentPadding = 14.dp, borderColor = Toy.OrangeTop) {
            Text("Cara menghitung", color = Toy.OrangeShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 14.sp)
            session.solutionLines.forEach { line ->
                Text("• $line", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Bold, fontSize = 14.sp)
            }
            session.current?.let {
                Text("Jawaban: ${questionText(it)} ${it.answer}", color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 12.sp)
            }
        }
    }
}
