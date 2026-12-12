package id.itphang.temanangka

import android.app.Application
import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import id.itphang.temanangka.core.Engine
import id.itphang.temanangka.core.HistoryItem
import id.itphang.temanangka.core.HistoryRecord
import id.itphang.temanangka.core.ModeInfo
import id.itphang.temanangka.core.Profile
import id.itphang.temanangka.core.Question
import java.io.File

data class QuizSettings(
    val mode: String,
    val level: String,
    val count: Int,
    val table: Int
)

sealed class Screen {
    object Login : Screen()
    object Home : Screen()
    data class LevelPicker(val mode: String) : Screen()
    data class Quiz(val settings: QuizSettings) : Screen()
    object Result : Screen()
    object History : Screen()
    data class Detail(val id: String) : Screen()
    object Guide : Screen()
}

class AppViewModel(app: Application) : AndroidViewModel(app) {
    private val prefs = app.getSharedPreferences("teman-angka", Context.MODE_PRIVATE)
    private val dir = File(app.filesDir, "teman-angka").apply { mkdirs() }

    val engine: Engine = Engine(dataDir = dir.absolutePath)

    var screen by mutableStateOf<Screen>(Screen.Login)
        private set
    var profile by mutableStateOf<Profile?>(null)
        private set
    var modes by mutableStateOf<List<ModeInfo>>(runCatching { engine.modes() }.getOrDefault(emptyList()))
        private set
    var history by mutableStateOf<List<HistoryRecord>>(emptyList())
        private set

    fun replaceHistory(records: List<HistoryRecord>) {
        history = records
        profile?.let { runCatching { engine.saveHistory(it.token, records) } }
    }
    var lastRecord by mutableStateOf<HistoryRecord?>(null)
        private set
    var toast by mutableStateOf<String?>(null)
        private set

    init {
        val token = prefs.getString("token", null)
        if (!token.isNullOrBlank()) {
            runCatching {
                val restored = engine.restore(token)
                profile = restored
                history = engine.history(restored.token)
                screen = Screen.Home
            }.onFailure {
                prefs.edit().remove("token").apply()
            }
        }
    }

    fun go(target: Screen) {
        screen = target
    }

    fun notify(message: String) {
        toast = message
    }

    fun dismissToast() {
        toast = null
    }

    fun mode(key: String): ModeInfo? = modes.firstOrNull { it.key == key }

    fun login(name: String, pin: String): String? {
        return try {
            val result = engine.login(name, pin)
            profile = result
            prefs.edit().putString("token", result.token).apply()
            history = engine.history(result.token)
            screen = Screen.Home
            notify(if (result.created) "Halo ${result.name}! Profil baru siap." else "Selamat datang kembali, ${result.name}!")
            null
        } catch (t: Throwable) {
            pesanError(t)
        }
    }

    fun logout() {
        profile?.let { runCatching { engine.logout(it.token) } }
        prefs.edit().remove("token").apply()
        profile = null
        history = emptyList()
        lastRecord = null
        screen = Screen.Login
    }

    fun save(record: HistoryRecord) {
        val current = profile ?: return
        val updated = (listOf(record) + history.filterNot { it.id == record.id })
        history = updated
        lastRecord = record
        runCatching { engine.saveHistory(current.token, updated) }
            .onFailure { notify("Gagal menyimpan riwayat.") }
    }

    fun stats(): id.itphang.temanangka.core.ScoreSummary =
        runCatching { engine.stats(history) }.getOrElse {
            id.itphang.temanangka.core.ScoreSummary(0, 0, 0, 0, 0)
        }

    fun score(record: HistoryRecord) = engine.score(record.items)

    fun reviewQuestions(): List<Question> = runCatching { engine.reviewQuestions(history) }.getOrDefault(emptyList())

    fun exportJson(): String {
        val sb = StringBuilder()
        sb.append("{\"app\":\"teman-angka\",\"version\":1,\"history\":[")
        history.forEachIndexed { index, record ->
            if (index > 0) sb.append(",")
            sb.append("{\"id\":\"").append(record.id).append("\",\"date\":\"").append(record.date)
            sb.append("\",\"mode\":\"").append(record.mode).append("\",\"level\":\"").append(record.level)
            sb.append("\",\"table\":").append(record.table).append(",\"items\":[")
            record.items.forEachIndexed { itemIndex, item ->
                if (itemIndex > 0) sb.append(",")
                val q = item.question
                sb.append("{\"q\":{\"type\":\"").append(q.kind).append("\",\"nums\":[")
                q.nums.forEachIndexed { nIndex, n ->
                    if (nIndex > 0) sb.append(",")
                    sb.append(n)
                }
                sb.append("],\"answer\":").append(q.answer).append("},")
                sb.append("\"solved\":").append(item.solved).append(",\"revealed\":").append(item.revealed)
                sb.append(",\"attempts\":").append(item.attempts).append(",\"usedHint\":").append(item.usedHint)
                sb.append(",\"independent\":").append(item.independent)
                sb.append(",\"firstAnswer\":").append(item.firstAnswer?.toString() ?: "null")
                sb.append("}")
            }
            sb.append("]}")
        }
        sb.append("]}")
        return sb.toString()
    }

    fun exportCsv(): String {
        val sb = StringBuilder()
        sb.append("Nama,Tanggal,Latihan,Level,Jumlah soal,Benar mandiri,Benar total,Perlu ulang,Nilai\r\n")
        history.forEach { record ->
            val summary = score(record)
            val level = mode(record.mode)?.levels?.firstOrNull { it.id == record.level }?.title ?: record.level
            sb.append("\"").append(profile?.name ?: "").append("\",\"")
                .append(formatTanggalId(record.date)).append("\",\"")
                .append(mode(record.mode)?.title ?: record.mode).append("\",\"")
                .append(level).append("\",")
                .append(summary.total).append(",").append(summary.independent).append(",")
                .append(summary.solved).append(",").append(summary.practice).append(",")
                .append(summary.score).append("\r\n")
        }
        return sb.toString()
    }

    fun summaryOf(items: List<HistoryItem>) = engine.score(items)
}
