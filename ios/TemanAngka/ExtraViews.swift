import SwiftUI
import UniformTypeIdentifiers

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct HistoryView: View {
    @EnvironmentObject var app: AppState
    @State private var filter = "all"
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var showImporter = false
    @State private var tab = 1

    private var stats: ScoreSummary { AppState.engine.stats(records: app.history) }

    private var filtered: [HistoryRecord] {
        filter == "all" ? app.history : app.history.filter { $0.mode == filter }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Text("Riwayat").font(.toy(28)).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 12)

                    HStack(spacing: 8) {
                        StatCard(value: "\(app.history.count)", label: "Sesi", tone: .blue)
                        StatCard(value: "\(stats.score)%", label: "Mandiri", tone: .green)
                        StatCard(value: Fmt.number(stats.independent), label: "Bintang", tone: .orange)
                    }

                    if !filtered.isEmpty { chart }

                    HStack {
                        SectionTitle(text: "CATATAN LATIHAN")
                        Spacer()
                        Picker("", selection: $filter) {
                            Text("Semua").tag("all")
                            ForEach(app.modes.filter { $0.key != "review" }, id: \.key) { mode in
                                Text(mode.title).tag(mode.key)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }

                    if filtered.isEmpty {
                        ToyCard(padding: 18) {
                            VStack(spacing: 6) {
                                Text("📘").font(.system(size: 38))
                                Text("Belum ada latihan").font(.toy(16)).foregroundColor(Palette.brandBlueDark)
                                Text("Selesaikan satu sesi untuk melihat nilai di sini.")
                                    .font(.toy(12, .semibold)).foregroundColor(Palette.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(filtered, id: \.id) { record in
                            row(record)
                        }
                    }

                    SectionTitle(text: "CADANGKAN")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        GhostButton(title: "CSV", icon: "📄") { exportCsv() }
                        GhostButton(title: "JSON", icon: "💾") { exportJson() }
                        GhostButton(title: "Impor", icon: "📥") { showImporter = true }
                    }
                    Color.clear.frame(height: 8)
                }
                .padding(.horizontal, 16)
            }
            BottomNav(selection: $tab)
                .onChange(of: tab) { value in
                    if value == 0 { app.route = .home }
                    if value == 2 { app.route = .guide }
                }
        }
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            handleImport(result)
        }
    }

    private var chart: some View {
        let recent = Array(filtered.prefix(7).reversed())
        return ToyCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Perkembangan Nilai").font(.toy(15)).foregroundColor(Palette.brandBlueDark)
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(recent.enumerated()), id: \.offset) { pair in
                        let score = AppState.engine.score(items: pair.element.items).score
                        VStack(spacing: 4) {
                            Text("\(score)").font(.toy(10, .heavy)).foregroundColor(Palette.brandBlueDark)
                            RoundedRectangle(cornerRadius: 8)
                                .fill(LinearGradient(gradient: Gradient(colors: [Palette.green, Color(hex: 0x26C6DA)]), startPoint: .top, endPoint: .bottom))
                                .frame(height: max(14, CGFloat(score) * 0.8))
                            Text(Fmt.shortDate(pair.element.date)).font(.toy(9, .semibold)).foregroundColor(Palette.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 110, alignment: .bottom)
            }
        }
    }

    private func row(_ record: HistoryRecord) -> some View {
        let summary = AppState.engine.score(items: record.items)
        let info = app.modeInfo(record.mode)
        let levelText = info?.levels.first { $0.id == record.level }?.title ?? "Latihan"
        return Button(action: { app.route = .detail(record.id) }) {
            HStack(spacing: 10) {
                Text(symbol(record.mode)).font(.toy(22)).foregroundColor(Palette.brandBlueDark)
                VStack(alignment: .leading, spacing: 1) {
                    Text(info?.title ?? "Latihan").font(.toy(15)).foregroundColor(Palette.textDark)
                    Text("\(Fmt.longDate(record.date)) · \(levelText)")
                        .font(.toy(10, .semibold)).foregroundColor(Palette.textMuted)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    Text("\(summary.score)").font(.toy(20)).foregroundColor(Palette.green)
                    Text("\(summary.independent)/\(summary.total)").font(.toy(9, .heavy)).foregroundColor(Palette.textMuted)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.pastelBorder, lineWidth: 2.5))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func symbol(_ mode: String) -> String {
        switch mode {
        case "multiply": return "×"
        case "addition": return "+"
        case "subtraction": return "−"
        case "division": return "÷"
        case "mixed": return "🎲"
        default: return "🔁"
        }
    }

    private func writeTemp(_ name: String, _ content: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch { return nil }
    }

    private func exportCsv() {
        guard !app.history.isEmpty else { return }
        var lines = ["Nama,Tanggal,Latihan,Level,Jumlah soal,Benar mandiri,Benar total,Perlu ulang,Nilai"]
        for record in app.history {
            let summary = AppState.engine.score(items: record.items)
            let name = app.profile?.name ?? ""
            let level = app.modeInfo(record.mode)?.levels.first { $0.id == record.level }?.title ?? record.level
            lines.append("\"\(name)\",\"\(Fmt.longDate(record.date))\",\"\(record.mode)\",\"\(level)\",\(summary.total),\(summary.independent),\(summary.solved),\(summary.practice),\(summary.score)")
        }
        if let url = writeTemp("teman-angka-riwayat.csv", lines.joined(separator: "\r\n")) {
            present(url)
        }
    }

    private func exportJson() {
        struct Backup: Codable {
            let app: String
            let version: Int
            let history: [RecordDTO]
        }
        struct RecordDTO: Codable {
            let id: String
            let date: String
            let mode: String
            let level: String
            let table: Int
            let items: [ItemDTO]
        }
        struct ItemDTO: Codable {
            let kind: String
            let nums: [Int]
            let answer: Int
            let solved: Bool
            let revealed: Bool
            let attempts: Int
            let independent: Bool
            let usedHint: Bool
            let firstAnswer: Int?
        }
        let records = app.history.map { record in
            RecordDTO(id: record.id, date: record.date, mode: record.mode, level: record.level, table: Int(record.table), items: record.items.map { item in
                ItemDTO(kind: item.question.kind, nums: item.question.nums.map { Int($0) }, answer: Int(item.question.answer), solved: item.solved, revealed: item.revealed, attempts: Int(item.attempts), independent: item.independent, usedHint: item.usedHint, firstAnswer: item.firstAnswer.map { Int($0) })
            })
        }
        guard let data = try? JSONEncoder().encode(Backup(app: "teman-angka", version: 1, history: records)),
              let text = String(data: data, encoding: .utf8),
              let url = writeTemp("teman-angka-cadangan.json", text) else { return }
        present(url)
    }

    private func present(_ url: URL) {
        shareItems = [url]
        showShare = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        guard let url = try? result.get() else { return }
        guard url.startAccessingSecurityScopedResource() || FileManager.default.isReadableFile(atPath: url.path) else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["app"] as? String == "teman-angka",
              json["version"] as? Int == 1,
              let records = json["history"] as? [[String: Any]] else {
            app.show("File bukan cadangan Teman Angka yang valid.")
            return
        }
        var added = 0
        var merged = app.history
        let existing = Set(merged.map { $0.id })
        for raw in records {
            guard let record = decodeRecord(raw), !existing.contains(record.id) else { continue }
            merged.append(record)
            added += 1
        }
        merged.sort { $0.date > $1.date }
        if let profile = app.profile {
            try? AppState.engine.saveHistory(token: profile.token, records: merged)
        }
        app.history = merged
        app.show(added > 0 ? "\(added) sesi dimuat." : "Tidak ada sesi baru di file ini.")
    }

    private func decodeRecord(_ raw: [String: Any]) -> HistoryRecord? {
        guard let id = raw["id"] as? String,
              let date = raw["date"] as? String,
              let mode = raw["mode"] as? String,
              let level = raw["level"] as? String,
              let itemsRaw = raw["items"] as? [[String: Any]] else { return nil }
        let table = Int32(raw["table"] as? Int ?? 6)
        var items: [HistoryItem] = []
        for itemRaw in itemsRaw {
            guard let questionRaw = itemRaw["q"] as? [String: Any] ?? itemRaw["question"] as? [String: Any],
                  let kind = questionRaw["type"] as? String ?? questionRaw["kind"] as? String,
                  let nums = questionRaw["nums"] as? [Int],
                  let answer = questionRaw["answer"] as? Int else { return nil }
            let question = Question(kind: kind, nums: nums.map { Int32($0) }, answer: Int32(answer))
            items.append(HistoryItem(
                question: question,
                solved: itemRaw["solved"] as? Bool ?? false,
                revealed: itemRaw["revealed"] as? Bool ?? false,
                attempts: Int32(itemRaw["attempts"] as? Int ?? 1),
                usedHint: itemRaw["usedHint"] as? Bool ?? false,
                independent: itemRaw["independent"] as? Bool ?? false,
                firstAnswer: (itemRaw["firstAnswer"] as? Int).map { Int32($0) }
            ))
        }
        return HistoryRecord(id: id, date: date, mode: mode, level: level, table: table, items: items)
    }
}

struct HistoryDetailView: View {
    @EnvironmentObject var app: AppState
    let recordID: String

    private var record: HistoryRecord? { app.history.first { $0.id == recordID } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let record = record {
                let summary = AppState.engine.score(items: record.items)
                let info = app.modeInfo(record.mode)
                VStack(spacing: 12) {
                    HStack {
                        Button(action: { app.route = .history }) {
                            Text("Riwayat").font(.toy(13, .heavy))
                                .padding(.horizontal, 14).frame(height: 40)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pastelBorder, lineWidth: 2.5))
                        }
                        Spacer()
                        StarBadge(value: summary.independent)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 1) {
                        Text(info?.title ?? "Latihan").font(.toy(22)).foregroundColor(.white)
                        Text("\(Fmt.longDate(record.date)) · \(info?.levels.first { $0.id == record.level }?.title ?? "Latihan")")
                            .font(.toy(12, .semibold)).foregroundColor(.white.opacity(0.95))
                    }

                    ToyCard(padding: 14) {
                        HStack(spacing: 8) {
                            StatCard(value: "\(summary.independent)/\(summary.total)", label: "Mandiri", tone: .green)
                            StatCard(value: "\(summary.solved)/\(summary.total)", label: "Benar", tone: .blue)
                            StatCard(value: "\(summary.practice)", label: "Perlu ulang", tone: .orange)
                        }
                    }

                    if summary.practice > 0 {
                        ToyButton(title: "Ulang Soal Sulit", icon: "🔁", tone: .orange) { app.route = .levelPicker("review") }
                    }

                    SectionTitle(text: "RINCIAN JAWABAN")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    QuestionList(items: record.items)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
    }
}

struct GuideView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 2

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Text("Panduan").font(.toy(28)).foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 12)

                    HStack(alignment: .center, spacing: 8) {
                        Image("mascot_wave").resizable().scaledToFit().frame(width: 78, height: 78)
                        SpeechBubble(text: "Halo, Ayah dan Bunda! Latihan 5–10 soal setiap hari lebih nyaman daripada mengejar waktu. Dampingi, bukan membandingkan.")
                        Spacer(minLength: 0)
                    }

                    card("🔢 Kenal angka 1–10", "Hitung benda di sekitar rumah, lalu tunjuk angka yang sama.") {
                        HStack(spacing: 2) {
                            ForEach(1...10, id: \.self) { value in
                                Image("num_\(value)").resizable().scaledToFit().frame(height: 38)
                            }
                        }
                    }

                    card("➕ Tambah dan kurang", "Mulai dari hasil sampai 20, lalu dua digit, lalu 170.") {
                        HStack(spacing: 6) {
                            Image("num_1").resizable().scaledToFit().frame(height: 40)
                            Image("sym_plus").resizable().scaledToFit().frame(height: 30)
                            Image("num_2").resizable().scaledToFit().frame(height: 40)
                            Image("sym_equals").resizable().scaledToFit().frame(height: 26)
                            Image("num_3").resizable().scaledToFit().frame(height: 40)
                        }
                    }

                    card("✖️ Kali dan bagi", "Perkalian adalah penjumlahan berulang; pembagian kebalikannya. Mulai tabel 1, 2, 5, dan 10.") {
                        HStack(spacing: 6) {
                            Image("sym_multiply").resizable().scaledToFit().frame(height: 34)
                            Image("sym_divide").resizable().scaledToFit().frame(height: 34)
                        }
                    }

                    card("⭐ Cara menilai", "Nilai 0–100 dihitung dari jawaban benar pada percobaan pertama tanpa petunjuk. Jawaban yang dibantu tetap dicatat sebagai latihan, bukan kegagalan.") {
                        HStack(spacing: 6) {
                            Image("sym_percent").resizable().scaledToFit().frame(height: 32)
                            Image("sym_sqrt").resizable().scaledToFit().frame(height: 32)
                        }
                    }

                    card("🔒 Riwayat dan privasi", "Setiap anak punya profil PIN sendiri. Semua data tersimpan di perangkat ini, tanpa internet dan tanpa iklan.") { EmptyView() }
                    Color.clear.frame(height: 8)
                }
                .padding(.horizontal, 16)
            }
            BottomNav(selection: $tab)
                .onChange(of: tab) { value in
                    if value == 0 { app.route = .home }
                    if value == 1 { app.route = .history }
                }
        }
    }

    private func card<C: View>(_ title: String, _ text: String, @ViewBuilder extra: () -> C) -> some View {
        ToyCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.toy(16)).foregroundColor(Palette.brandBlueDark)
                Text(text).font(.toy(12, .semibold)).foregroundColor(Palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                extra()
            }
        }
    }
}
