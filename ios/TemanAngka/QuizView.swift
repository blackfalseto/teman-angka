import SwiftUI

enum QuizPhase {
    case answering, correct, revealed
}

final class QuizSession: ObservableObject {
    @Published var questions: [Question] = []
    @Published var index = 0
    @Published var results: [HistoryItem] = []
    @Published var entry = ""
    @Published var phase: QuizPhase = .answering
    @Published var hintText: String?
    @Published var solutionLines: [String] = []
    @Published var attempts = 0
    @Published var firstAnswer: Int32?
    @Published var usedHint = false
    @Published var lastWrong = false

    let id = UUID().uuidString
    let settings: QuizSettings
    var onFinish: ((HistoryRecord) -> Void)?

    init(settings: QuizSettings, review: [Question]) {
        self.settings = settings
        if let generated = try? AppState.engine.generate(mode: settings.mode, level: settings.level, count: UInt32(max(1, settings.count)), table: Int32(settings.table), review: review) {
            questions = generated
        }
    }

    var current: Question? { questions.indices.contains(index) ? questions[index] : nil }

    func prepare(review: [Question]) {
        guard questions.isEmpty else { return }
        if let generated = try? AppState.engine.generate(mode: settings.mode, level: settings.level, count: UInt32(max(1, settings.count)), table: Int32(settings.table), review: review) {
            questions = generated
        }
    }
    var independentCount: Int { results.filter { $0.independent }.count }
    var progress: Double { questions.isEmpty ? 0 : Double(results.count) / Double(questions.count) }
    var isLast: Bool { index == questions.count - 1 }

    func press(_ digit: String) {
        guard phase == .answering, entry.count < 4, digit.count == 1, digit.first?.isNumber == true else { return }
        entry = entry == "0" ? digit : entry + digit
    }

    func backspace() {
        guard phase == .answering else { return }
        if !entry.isEmpty { entry.removeLast() }
    }

    func clear() {
        guard phase == .answering else { return }
        entry = ""
    }

    func check() {
        guard phase == .answering, let q = current, let value = Int32(entry) else { return }
        attempts += 1
        if firstAnswer == nil { firstAnswer = value }
        if value == q.answer {
            results.append(HistoryItem(question: q, solved: true, revealed: false, attempts: Int32(attempts), usedHint: usedHint, independent: attempts == 1 && !usedHint, firstAnswer: firstAnswer))
            phase = .correct
            lastWrong = false
        } else {
            lastWrong = true
            entry = ""
        }
    }

    func hint() {
        guard phase == .answering, let q = current else { return }
        usedHint = true
        hintText = AppState.engine.hint(question: q)
    }

    func reveal() {
        guard phase == .answering, let q = current else { return }
        usedHint = true
        results.append(HistoryItem(question: q, solved: false, revealed: true, attempts: Int32(attempts), usedHint: true, independent: false, firstAnswer: firstAnswer))
        solutionLines = AppState.engine.solution(question: q)
        phase = .revealed
        lastWrong = false
    }

    func next() {
        guard phase != .answering else { return }
        if isLast {
            finish()
            return
        }
        index += 1
        entry = ""
        attempts = 0
        firstAnswer = nil
        usedHint = false
        hintText = nil
        solutionLines = []
        lastWrong = false
        phase = .answering
    }

    private func finish() {
        let record = HistoryRecord(id: id, date: ISO8601DateFormatter().string(from: Date()), mode: settings.mode, level: settings.level, table: Int32(settings.table), items: results)
        onFinish?(record)
    }
}

struct QuizView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var session: QuizSession
    @State private var finished = false

    init(settings: QuizSettings) {
        _session = StateObject(wrappedValue: QuizSession(settings: settings, review: []))
    }

    var body: some View {
        VStack(spacing: 10) {
            topBar
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    helper
                    board
                    if session.phase == .answering {
                        keypad
                        ToyButton(title: "Cek Jawaban", icon: "✓", tone: .green, enabled: !session.entry.isEmpty) {
                            session.check()
                        }
                        HStack(spacing: 10) {
                            ToyButton(title: "Petunjuk", icon: "💡", tone: .orange, fontSize: 16, height: 50) { session.hint() }
                            ToyButton(title: "Lihat Cara", icon: "📖", tone: .blue, fontSize: 16, height: 50) { session.reveal() }
                        }
                    } else if let q = session.current {
                        feedback(for: q)
                        ToyButton(title: session.isLast ? "Lihat Hasil" : "Soal Berikutnya", icon: session.isLast ? "🏆" : "→", tone: .green) {
                            session.next()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
        }
        .onAppear {
            if session.questions.isEmpty && session.settings.mode == "review" {
                session.prepare(review: app.reviewQuestions())
            }
            session.onFinish = { record in
                app.save(record)
                app.route = .result
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button(action: { app.route = .home }) {
                Text("Jeda").font(.toy(13, .heavy))
                    .padding(.horizontal, 14).frame(height: 40)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pastelBorder, lineWidth: 2.5))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.9))
                    Capsule()
                        .fill(LinearGradient(gradient: Gradient(colors: [Palette.green, Color(hex: 0x26C6DA)]), startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(12, geo.size.width * session.progress))
                }
            }
            .frame(height: 18)
            StarBadge(value: Int32(session.independentCount))
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
    }

    private var helper: some View {
        HStack(alignment: .center, spacing: 8) {
            Image(session.phase == .correct ? "mascot_celebrate" : session.phase == .answering && session.hintText == nil ? "mascot_think" : "mascot_teach")
                .resizable().scaledToFit().frame(width: 74, height: 74)
            SpeechBubble(text: bubbleText)
            Spacer(minLength: 0)
        }
    }

    private var bubbleText: String {
        if session.phase == .correct { return "Hebat! Jawabanmu benar! 🎉" }
        if session.phase == .revealed { return "Ini jawabannya. Ayo pelajari caranya, lalu coba lagi nanti. 😊" }
        if let hint = session.hintText { return hint }
        if session.lastWrong { return "Belum tepat. Coba hitung sekali lagi, kamu pasti bisa! ☺" }
        return "Berapa hasilnya? Ketuk angka jawabanmu ya! 💡"
    }

    private var board: some View {
        VStack(spacing: 10) {
            if let q = session.current {
                Text("\(Equation.text(for: q)) =")
                    .font(.toy(34))
                    .foregroundColor(Palette.brandBlueDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(displayed)
                    .font(.toy(36))
                    .foregroundColor(displayColor)
                    .frame(minWidth: 104, minHeight: 66)
                    .padding(.horizontal, 16)
                    .background(RoundedRectangle(cornerRadius: 18).fill(fillColor))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(strokeColor, style: StrokeStyle(lineWidth: 3.5, dash: session.phase == .answering ? [7, 5] : [])))
                Text("Soal \(session.index + 1) dari \(session.questions.count)")
                    .font(.toy(12, .heavy)).foregroundColor(Palette.textMuted)
            } else {
                Text("Menyiapkan soal…").font(.toy(16)).foregroundColor(Palette.textMuted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(RoundedRectangle(cornerRadius: 28).fill(Palette.cream))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Palette.orange, lineWidth: 5))
        .background(RoundedRectangle(cornerRadius: 28).fill(Palette.orange.opacity(0.85)).offset(y: 6))
        .shadow(color: Palette.shadow, radius: 14, x: 0, y: 8)
    }

    private var displayed: String {
        if session.phase == .answering { return session.entry.isEmpty ? "?" : session.entry }
        return "\(session.current?.answer ?? 0)"
    }

    private var displayColor: Color {
        if session.phase == .correct { return Palette.green }
        if session.phase == .revealed { return Palette.orange }
        return Palette.brandBlue
    }

    private var fillColor: Color {
        if session.phase == .correct { return Color(hex: 0xE8F5E9) }
        if session.phase == .revealed { return Color(hex: 0xFFF3E0) }
        return Palette.brandBlueSoft
    }

    private var strokeColor: Color {
        if session.phase == .correct { return Palette.green }
        if session.phase == .revealed { return Palette.orange }
        return Palette.brandBlue
    }

    private var keypad: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3), spacing: 9) {
            ForEach(1...9, id: \.self) { value in key("\(value)") { session.press("\(value)") } }
            key("Hapus", small: true) { session.clear() }
            key("0") { session.press("0") }
            key("⌫", small: true) { session.backspace() }
        }
    }

    private func key(_ label: String, small: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(small ? .toy(15) : .toy(24))
                .foregroundColor(small ? Palette.textMuted : Palette.brandBlueDark)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(RoundedRectangle(cornerRadius: 18).fill(small ? Palette.brandBlueSoft.opacity(0.7) : Color.white))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.pastelBorder, lineWidth: 3))
                .background(RoundedRectangle(cornerRadius: 18).fill(Palette.pastelBorder).offset(y: 5))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func feedback(for q: Question) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if session.phase == .correct {
                SpeechBubble(text: "Benar! \(session.results.last?.independent == true ? "Jawaban pertama tanpa petunjuk." : "Berhasil setelah berlatih.")")
            } else {
                ToyCard(padding: 14, border: Palette.orange) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cara menghitung").font(.toy(14)).foregroundColor(Palette.orange)
                        ForEach(Array(session.solutionLines.enumerated()), id: \.offset) { pair in
                            Text("• \(pair.element)")
                                .font(.toy(15, .bold)).foregroundColor(Palette.textDark)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text("Jawaban: \(Equation.full(for: q))").font(.toy(14, .bold)).foregroundColor(Palette.textMuted)
                    }
                }
            }
        }
    }
}

struct ResultView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let record = app.lastRecord {
                let summary = AppState.engine.score(items: record.items)
                VStack(spacing: 12) {
                    HStack {
                        Button(action: { app.route = .home }) {
                            Text("Beranda").font(.toy(13, .heavy))
                                .padding(.horizontal, 14).frame(height: 40)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pastelBorder, lineWidth: 2.5))
                        }
                        Spacer()
                        StarBadge(value: summary.independent)
                    }
                    .padding(.top, 8)

                    ToyCard(padding: 16) {
                        VStack(spacing: 8) {
                            Image("mascot_celebrate").resizable().scaledToFit().frame(height: 170)
                            Text(headline(summary.score)).font(.toy(24)).foregroundColor(Color(hex: 0xF57F17))
                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                Text("\(summary.score)").font(.toy(46)).foregroundColor(Color(hex: 0xF57F17))
                                Text("/100").font(.toy(14, .heavy)).foregroundColor(Palette.textMuted)
                            }
                            Text("\(modeTitle(record.mode)) · \(levelTitle(record))")
                                .font(.toy(12, .semibold)).foregroundColor(Palette.textMuted)
                            HStack(spacing: 8) {
                                StatCard(value: "\(summary.independent)/\(summary.total)", label: "Mandiri", tone: .green)
                                StatCard(value: "\(summary.solved)/\(summary.total)", label: "Benar", tone: .blue)
                                StatCard(value: "\(summary.practice)", label: "Perlu ulang", tone: .orange)
                            }
                            if summary.practice > 0 {
                                ToyButton(title: "Ulang Soal yang Sulit", icon: "🔁", tone: .orange) { app.route = .levelPicker("review") }
                            } else {
                                ToyButton(title: "Latihan Lagi", icon: "🔁", tone: .green) { app.route = .levelPicker(record.mode) }
                            }
                            HStack(spacing: 10) {
                                GhostButton(title: "Riwayat", icon: "🏆") { app.route = .history }
                                GhostButton(title: "Beranda", icon: "🏠") { app.route = .home }
                            }
                        }
                    }

                    SectionTitle(text: "CATATAN SOAL")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    QuestionList(items: record.items)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            } else {
                Text("Belum ada hasil.").font(.toy(16)).foregroundColor(Palette.textMuted)
            }
        }
    }

    private func headline(_ score: Int32) -> String {
        if score == 100 { return "Luar Biasa!" }
        if score >= 70 { return "Kerja Bagus!" }
        return "Sudah Berlatih!"
    }

    private func modeTitle(_ mode: String) -> String {
        app.modeInfo(mode)?.title ?? "Latihan"
    }

    private func levelTitle(_ record: HistoryRecord) -> String {
        let info = app.modeInfo(record.mode)
        return info?.levels.first { $0.id == record.level }?.title ?? "Latihan"
    }
}

struct QuestionList: View {
    let items: [HistoryItem]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { pair in
                let item = pair.element
                HStack(spacing: 10) {
                    Text(item.independent ? "✓" : "✦")
                        .font(.toy(15))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(item.independent ? Palette.green : Palette.orange))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Equation.full(for: item.question)).font(.toy(15)).foregroundColor(Palette.textDark)
                        Text(detail(item)).font(.toy(11, .semibold)).foregroundColor(Palette.textMuted)
                    }
                    Spacer(minLength: 0)
                    Text(item.independent ? "Mandiri" : "Latih lagi")
                        .font(.toy(9, .heavy)).foregroundColor(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(item.independent ? Palette.green : Palette.orange))
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.95)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.pastelBorder, lineWidth: 2))
            }
        }
    }

    private func detail(_ item: HistoryItem) -> String {
        if item.independent { return "Benar pada percobaan pertama" }
        if item.revealed { return item.firstAnswer == nil ? "Melihat cara menghitung" : "Jawaban pertama: \(item.firstAnswer!) · lihat cara" }
        if item.usedHint { return "Menggunakan petunjuk" }
        return "\(item.attempts) percobaan"
    }
}
