package id.itphang.temanangka

import android.content.Context
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.itphang.temanangka.core.HistoryItem
import id.itphang.temanangka.core.HistoryRecord
import id.itphang.temanangka.core.Question
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

/* --------------------------------------------------------------------- hasil */

@Composable
fun ResultScreen(vm: AppViewModel) {
    val record = vm.lastRecord
    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            GhostTile("Beranda", Modifier.width(110.dp)) { vm.go(Screen.Home) }
            Spacer(Modifier.weight(1f))
            record?.let { Text("⭐ ${vm.score(it).independent}", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp) }
        }
        if (record == null) {
            Text("Belum ada hasil.", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Bold)
            return@Column
        }
        val summary = remember(record) { vm.score(record) }
        LazyColumn(
            Modifier.fillMaxSize(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                ToyCard(contentPadding = 16.dp) {
                    Image(
                        painter = painterResource(R.drawable.mascot_celebrate),
                        contentDescription = "Kiko gembira",
                        modifier = Modifier.fillMaxWidth().height(170.dp)
                    )
                    Text(
                        when {
                            summary.score == 100 -> "Luar Biasa!"
                            summary.score >= 70 -> "Kerja Bagus!"
                            else -> "Sudah Berlatih!"
                        },
                        color = Color(0xFFF57F17),
                        fontFamily = ToyFont,
                        fontWeight = FontWeight.Black,
                        fontSize = 24.sp,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = TextAlign.Center
                    )
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center) {
                        Text("${summary.score}", color = Color(0xFFF57F17), fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 44.sp)
                        Text("/100", color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.Bold, fontSize = 14.sp, modifier = Modifier.padding(top = 20.dp))
                    }
                    Text(
                        "${vm.mode(record.mode)?.title ?: "Latihan"} · ${vm.mode(record.mode)?.levels?.firstOrNull { it.id == record.level }?.title ?: "Latihan"}",
                        color = Toy.InkSoft,
                        fontFamily = ToyFont,
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 12.sp,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = TextAlign.Center
                    )
                    Spacer(Modifier.height(10.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        StatPill("${summary.independent}/${summary.total}", "Mandiri", Modifier.weight(1f), Toy.BorderGreen)
                        StatPill("${summary.solved}/${summary.total}", "Benar", Modifier.weight(1f), Toy.BorderBlue)
                        StatPill("${summary.practice}", "Perlu ulang", Modifier.weight(1f), Toy.BorderYellow)
                    }
                    Spacer(Modifier.height(12.dp))
                    if (summary.practice > 0) {
                        ToyButton("Ulang Soal yang Sulit", leading = { Text("🔁", fontSize = 16.sp) }, tone = ToyTone.Orange, modifier = Modifier.fillMaxWidth()) {
                            vm.go(Screen.LevelPicker("review"))
                        }
                    } else {
                        ToyButton("Latihan Lagi", leading = { Text("🔁", fontSize = 16.sp) }, modifier = Modifier.fillMaxWidth()) {
                            vm.go(Screen.LevelPicker(record.mode))
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        GhostTile("🏆 Riwayat", Modifier.weight(1f)) { vm.go(Screen.History) }
                        GhostTile("🏠 Beranda", Modifier.weight(1f)) { vm.go(Screen.Home) }
                    }
                }
            }
            item { SectionTitle("CATATAN SOAL") }
            items(record.items.size) { idx -> QuestionRow(record.items[idx]) }
        }
    }
}

@Composable
fun QuestionRow(item: HistoryItem) {
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(Color.White.copy(alpha = 0.96f))
            .border(2.dp, Toy.BorderBlue, RoundedCornerShape(16.dp))
            .padding(10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            Modifier
                .size(28.dp)
                .clip(CircleShape)
                .background(if (item.independent) Toy.GreenBottom else Toy.OrangeBottom),
            contentAlignment = Alignment.Center
        ) {
            Text(if (item.independent) "✓" else "✦", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp)
        }
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            Text(
                "${questionText(item.question)} ${item.question.answer}",
                color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 15.sp
            )
            Text(
                if (item.independent) "Benar pada percobaan pertama"
                else if (item.revealed) "Melihat cara menghitung"
                else if (item.usedHint) "Menggunakan petunjuk"
                else "${item.attempts} percobaan",
                color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 10.sp
            )
        }
        Text(
            if (item.independent) "Mandiri" else "Latih lagi",
            color = Color.White,
            fontFamily = ToyFont,
            fontWeight = FontWeight.ExtraBold,
            fontSize = 8.sp,
            modifier = Modifier
                .clip(RoundedCornerShape(999.dp))
                .background(if (item.independent) Toy.GreenBottom else Toy.OrangeBottom)
                .padding(horizontal = 8.dp, vertical = 4.dp)
        )
    }
}

/* ------------------------------------------------------------------- riwayat */

@Composable
fun HistoryScreen(vm: AppViewModel) {
    val stats = remember(vm.history) { vm.stats() }
    var filter by remember { mutableStateOf("all") }
    val filtered = remember(vm.history, filter) { if (filter == "all") vm.history else vm.history.filter { it.mode == filter } }
    val context = LocalContext.current
    var pendingText by remember { mutableStateOf("") }

    val saveCsv = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("text/csv")) { uri ->
        uri?.let { target -> writeText(context, target, pendingText) }
    }
    val saveJson = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        uri?.let { target -> writeText(context, target, pendingText) }
    }
    val openJson = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) {
            val text = runCatching { context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() } }.getOrNull()
            if (text != null) importJson(vm, text)
        }
    }

    Column(Modifier.fillMaxSize()) {
        LazyColumn(
            Modifier.weight(1f).fillMaxWidth(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 10.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            item {
                Text("Riwayat", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 26.sp)
            }
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    StatPill("${vm.history.size}", "Sesi", Modifier.weight(1f), Toy.BorderBlue)
                    StatPill("${stats.score}%", "Mandiri", Modifier.weight(1f), Toy.BorderGreen)
                    StatPill("${stats.independent}", "Bintang", Modifier.weight(1f), Toy.BorderYellow)
                }
            }
            if (filtered.isNotEmpty()) {
                item { ChartCard(vm, filtered.take(7).reversed()) }
            }
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    SectionTitle("CATATAN LATIHAN", Modifier.weight(1f))
                    FilterMenu(vm, filter) { filter = it }
                }
            }
            if (filtered.isEmpty()) {
                item {
                    ToyCard(contentPadding = 18.dp) {
                        Text("📘", fontSize = 34.sp, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
                        Text("Belum ada latihan", color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 16.sp, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
                        Text("Selesaikan satu sesi untuk melihat nilai di sini.", color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 11.sp, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
                    }
                }
            } else {
                items(filtered.size) { idx ->
                    val record = filtered[idx]
                    HistoryRow(vm, record) { vm.go(Screen.Detail(record.id)) }
                }
            }
            item { SectionTitle("CADANGKAN") }
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    GhostTile("📄 CSV", Modifier.weight(1f)) {
                        pendingText = vm.exportCsv()
                        saveCsv.launch("teman-angka-riwayat.csv")
                    }
                    GhostTile("💾 JSON", Modifier.weight(1f)) {
                        pendingText = vm.exportJson()
                        saveJson.launch("teman-angka-cadangan.json")
                    }
                    GhostTile("📥 Impor", Modifier.weight(1f)) { openJson.launch(arrayOf("application/json")) }
                }
            }
        }
        BottomBar(current = 1, onSelect = { index ->
            when (index) {
                0 -> vm.go(Screen.Home)
                2 -> vm.go(Screen.Guide)
            }
        })
    }
}

private fun writeText(context: Context, target: android.net.Uri, text: String) {
    runCatching {
        context.contentResolver.openOutputStream(target)?.use { stream -> stream.write(text.toByteArray()) }
    }
}

@Composable
fun ChartCard(vm: AppViewModel, records: List<HistoryRecord>) {
    ToyCard(contentPadding = 14.dp) {
        Text("Perkembangan Nilai", color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 15.sp)
        Spacer(Modifier.height(8.dp))
        Row(Modifier.fillMaxWidth().height(120.dp), verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            records.forEach { record ->
                val score = vm.score(record).score
                Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("$score", color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 10.sp)
                    Box(
                        Modifier
                            .fillMaxWidth()
                            .height((score.coerceAtLeast(10) * 0.7f).dp)
                            .clip(RoundedCornerShape(8.dp))
                            .background(androidx.compose.ui.graphics.Brush.verticalGradient(listOf(Toy.GreenTop, Color(0xFF26C6DA))))
                    )
                    Text(formatTanggalSingkat(record.date), color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 8.sp, maxLines = 1)
                }
            }
        }
    }
}

@Composable
fun FilterMenu(vm: AppViewModel, current: String, onSelect: (String) -> Unit) {
    var open by remember { mutableStateOf(false) }
    Box {
        Box(
            Modifier
                .clip(RoundedCornerShape(14.dp))
                .background(Color.White)
                .border(2.dp, Toy.BorderBlue, RoundedCornerShape(14.dp))
                .clickable { open = true }
                .padding(horizontal = 12.dp, vertical = 8.dp)
        ) {
            Text(if (current == "all") "Semua" else (vm.mode(current)?.title ?: current), color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 12.sp)
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
            DropdownMenuItem(text = { Text("Semua", fontFamily = ToyFont, fontWeight = FontWeight.Bold) }, onClick = { open = false; onSelect("all") })
            vm.modes.filter { it.key != "review" }.forEach { mode ->
                DropdownMenuItem(text = { Text(mode.title, fontFamily = ToyFont, fontWeight = FontWeight.Bold) }, onClick = { open = false; onSelect(mode.key) })
            }
        }
    }
}

@Composable
fun HistoryRow(vm: AppViewModel, record: HistoryRecord, onClick: () -> Unit) {
    val summary = remember(record) { vm.score(record) }
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(Color.White)
            .border(2.5.dp, Toy.BorderBlue, RoundedCornerShape(18.dp))
            .clickable { onClick() }
            .padding(10.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Image(
            painter = painterResource(questionSymbolRes(record.mode)),
            contentDescription = null,
            modifier = Modifier.size(34.dp)
        )
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            Text(vm.mode(record.mode)?.title ?: "Latihan", color = Toy.Ink, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 15.sp)
            Text(
                "${formatTanggalId(record.date)} · ${vm.mode(record.mode)?.levels?.firstOrNull { it.id == record.level }?.title ?: "Latihan"}",
                color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 10.sp, maxLines = 1
            )
        }
        Column(horizontalAlignment = Alignment.End) {
            Text("${summary.score}", color = Toy.GreenBottom, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 18.sp)
            Text("${summary.independent}/${summary.total}", color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.Bold, fontSize = 9.sp)
        }
    }
}

/* -------------------------------------------------------------------- detail */

@Composable
fun DetailScreen(vm: AppViewModel, id: String) {
    val record = vm.history.firstOrNull { it.id == id }
    val summary = remember(record) { record?.let { vm.score(it) } }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 10.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item {
            Row(verticalAlignment = Alignment.CenterVertically) {
                GhostTile("Riwayat", Modifier.width(110.dp)) { vm.go(Screen.History) }
                Spacer(Modifier.weight(1f))
                summary?.let { Text("⭐ ${it.independent}", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 13.sp) }
            }
        }
        if (record != null && summary != null) {
            item {
                ToyCard(contentPadding = 14.dp) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        StatPill("${summary.independent}/${summary.total}", "Mandiri", Modifier.weight(1f), Toy.BorderGreen)
                        StatPill("${summary.solved}/${summary.total}", "Benar", Modifier.weight(1f), Toy.BorderBlue)
                        StatPill("${summary.practice}", "Perlu ulang", Modifier.weight(1f), Toy.BorderYellow)
                    }
                    if (summary.practice > 0) {
                        Spacer(Modifier.height(10.dp))
                        ToyButton("Ulang Soal Sulit", leading = { Text("🔁", fontSize = 16.sp) }, tone = ToyTone.Orange, modifier = Modifier.fillMaxWidth()) {
                            vm.go(Screen.LevelPicker("review"))
                        }
                    }
                }
            }
            item { SectionTitle("RINCIAN JAWABAN") }
            items(record.items.size) { idx -> QuestionRow(record.items[idx]) }
        }
    }
}

/* ------------------------------------------------------------------- panduan */

@Composable
fun GuideScreen(vm: AppViewModel) {
    Column(Modifier.fillMaxSize()) {
        LazyColumn(
            Modifier.weight(1f).fillMaxWidth(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 10.dp, bottom = 10.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            item { Text("Panduan", color = Color.White, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 26.sp) }
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Image(painterResource(R.drawable.mascot_wave), contentDescription = "Kiko", modifier = Modifier.size(80.dp))
                    SpeechBubble("Halo, Ayah dan Bunda! Latihan 5–10 soal setiap hari lebih nyaman daripada mengejar waktu. Dampingi, bukan membandingkan.")
                }
            }
            item {
                GuideCard("🔢 Kenal angka 1–10", "Hitung benda di sekitar rumah, lalu tunjuk angka yang sama.") {
                    Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                        (1..10).forEach { value ->
                            Image(
                                painter = painterResource(numberDrawable(value)),
                                contentDescription = "$value",
                                modifier = Modifier.height(34.dp)
                            )
                        }
                    }
                }
            }
            item {
                GuideCard("➕ Tambah dan kurang", "Mulai dari hasil sampai 20, lalu dua digit, lalu 170.") {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.Bottom) {
                        Image(painterResource(R.drawable.num_1), contentDescription = null, modifier = Modifier.height(38.dp))
                        Image(painterResource(R.drawable.sym_plus), contentDescription = null, modifier = Modifier.height(28.dp))
                        Image(painterResource(R.drawable.num_2), contentDescription = null, modifier = Modifier.height(38.dp))
                        Image(painterResource(R.drawable.sym_equals), contentDescription = null, modifier = Modifier.height(24.dp))
                        Image(painterResource(R.drawable.num_3), contentDescription = null, modifier = Modifier.height(38.dp))
                    }
                }
            }
            item {
                GuideCard("✖️ Kali dan bagi", "Perkalian adalah penjumlahan berulang; pembagian adalah kebalikannya. Mulai tabel 1, 2, 5, dan 10.") {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        Image(painterResource(R.drawable.sym_multiply), contentDescription = null, modifier = Modifier.height(32.dp))
                        Image(painterResource(R.drawable.sym_divide), contentDescription = null, modifier = Modifier.height(32.dp))
                    }
                }
            }
            item {
                GuideCard("⭐ Cara menilai", "Nilai 0–100 dihitung dari jawaban benar pada percobaan pertama tanpa petunjuk. Jawaban yang dibantu tetap dicatat sebagai latihan, bukan kegagalan.") {}
            }
            item {
                GuideCard("🔒 Riwayat dan privasi", "Setiap anak punya profil PIN sendiri. Semua data tersimpan di perangkat ini, tanpa internet dan tanpa iklan.") {}
            }
        }
        BottomBar(current = 2, onSelect = { index ->
            when (index) {
                0 -> vm.go(Screen.Home)
                1 -> vm.go(Screen.History)
            }
        })
    }
}

@Composable
fun GuideCard(title: String, text: String, extra: @Composable () -> Unit) {
    ToyCard(contentPadding = 14.dp) {
        Text(title, color = Toy.BlueShadow, fontFamily = ToyFont, fontWeight = FontWeight.Black, fontSize = 16.sp)
        Text(text, color = Toy.InkSoft, fontFamily = ToyFont, fontWeight = FontWeight.SemiBold, fontSize = 12.sp)
        Spacer(Modifier.height(6.dp))
        extra()
    }
}

fun numberDrawable(value: Int): Int = when (value) {
    1 -> R.drawable.num_1
    2 -> R.drawable.num_2
    3 -> R.drawable.num_3
    4 -> R.drawable.num_4
    5 -> R.drawable.num_5
    6 -> R.drawable.num_6
    7 -> R.drawable.num_7
    8 -> R.drawable.num_8
    9 -> R.drawable.num_9
    else -> R.drawable.num_10
}

/* ---------------------------------------------------------------- impor JSON */

private fun importJson(vm: AppViewModel, text: String) {
    val root = runCatching { JSONObject(text) }.getOrNull()
    if (root == null || root.optString("app") != "teman-angka" || root.optInt("version", -1) != 1) {
        vm.notify("File bukan cadangan Teman Angka yang valid.")
        return
    }
    val array = root.optJSONArray("history") ?: JSONArray()
    val known = vm.history.map { it.id }.toSet()
    val parsed = ArrayList<HistoryRecord>()
    for (i in 0 until array.length()) {
        val obj = array.optJSONObject(i) ?: continue
        val id = obj.optString("id")
        if (id.isEmpty() || known.contains(id)) continue
        val itemsArray = obj.optJSONArray("items") ?: continue
        val items = ArrayList<HistoryItem>()
        for (j in 0 until itemsArray.length()) {
            val itemObj = itemsArray.optJSONObject(j) ?: continue
            val questionObj = itemObj.optJSONObject("q") ?: itemObj.optJSONObject("question") ?: continue
            val kind = questionObj.optString("type").ifEmpty { questionObj.optString("kind") }
            val numsArray = questionObj.optJSONArray("nums") ?: continue
            val nums = ArrayList<Int>()
            for (k in 0 until numsArray.length()) nums.add(numsArray.optInt(k))
            if (kind.isEmpty() || nums.isEmpty()) continue
            val question = Question(kind, nums, questionObj.optInt("answer"))
            items.add(
                HistoryItem(
                    question = question,
                    solved = itemObj.optBoolean("solved"),
                    revealed = itemObj.optBoolean("revealed"),
                    attempts = itemObj.optInt("attempts", 1),
                    usedHint = itemObj.optBoolean("usedHint"),
                    independent = itemObj.optBoolean("independent"),
                    firstAnswer = if (itemObj.has("firstAnswer") && !itemObj.isNull("firstAnswer")) itemObj.optInt("firstAnswer") else null
                )
            )
        }
        if (items.isEmpty()) continue
        parsed.add(
            HistoryRecord(
                id = id,
                date = obj.optString("date", isoNow()),
                mode = obj.optString("mode", "mixed"),
                level = obj.optString("level", "mix-start"),
                table = obj.optInt("table", 6),
                items = items
            )
        )
    }
    if (parsed.isEmpty()) {
        vm.notify("Tidak ada sesi baru di file ini.")
        return
    }
    val merged = (parsed + vm.history).distinctBy { it.id }
    vm.replaceHistory(merged)
    vm.notify("${parsed.size} sesi dimuat.")
}
