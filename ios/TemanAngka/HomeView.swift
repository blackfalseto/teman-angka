import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 0

    private var stats: ScoreSummary {
        AppState.engine.stats(records: app.history)
    }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 700
            let gap: CGFloat = compact ? 9 : 12
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: gap) {
                        HomeHeader(app: app, stats: stats, compact: compact)
                        MissionBanner(compact: compact)
                        modeGrid(width: geo.size.width, compact: compact)
                        quickRow(compact: compact)
                        statsRow(compact: compact)
                        Color.clear.frame(height: compact ? 4 : 8)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, compact ? 8 : 10)
                }
                BottomNav(selection: $tab)
                    .onChange(of: tab) { value in
                        if value == 1 { app.route = .history }
                        if value == 2 { app.route = .guide }
                    }
            }
        }
    }

    private func modeGrid(width: CGFloat, compact: Bool) -> some View {
        let cellWidth = max(120, (width - 44) / 2)
        let cellHeight = max(112, min(150, cellWidth * 0.80))
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ModeCard(mode: "addition", symbol: "sym_plus", title: "Tambah", subtitle: "Hasil sampai 170", tone: .green, height: cellHeight) { app.route = .levelPicker("addition") }
            ModeCard(mode: "subtraction", symbol: "sym_minus", title: "Kurang", subtitle: "Angka 0–170", tone: .red, height: cellHeight) { app.route = .levelPicker("subtraction") }
            ModeCard(mode: "multiply", symbol: "sym_multiply", title: "Kali", subtitle: "Tabel 1–10", tone: .orange, height: cellHeight) { app.route = .levelPicker("multiply") }
            ModeCard(mode: "division", symbol: "sym_divide", title: "Bagi", subtitle: "Pembagi 1–10", tone: .purple, height: cellHeight) { app.route = .levelPicker("division") }
        }
    }

    private func quickRow(compact: Bool) -> some View {
        HStack(spacing: 10) {
            GhostButton(title: "Campuran", icon: "🎲") { app.route = .levelPicker("mixed") }
            GhostButton(title: "Ulang (\(app.reviewQuestions().count))", icon: "🔁") { app.route = .levelPicker("review") }
        }
        .frame(height: compact ? 44 : 46)
    }

    private func statsRow(compact: Bool) -> some View {
        HStack(spacing: 8) {
            StatCard(value: "\(app.history.count)", label: "Sesi", tone: .blue, icon: "📘")
            StatCard(value: "\(stats.total > 0 ? stats.score : 0)%", label: "Nilai mandiri", tone: .green, icon: "⭐")
            StatCard(value: Fmt.number(stats.total), label: "Soal", tone: .orange, icon: "✏️")
        }
    }
}

struct HomeHeader: View {
    @ObservedObject var app: AppState
    let stats: ScoreSummary
    let compact: Bool

    var body: some View {
        HStack(spacing: compact ? 8 : 10) {
            Avatar(image: "mascot_wave", size: compact ? 40 : 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.profile?.name ?? "Teman")
                    .font(.toy(compact ? 16 : 17))
                    .foregroundColor(Palette.textDark)
                    .lineLimit(1)
                Text("Level \(Progress.level(stats.independent)) • \(Progress.levelTitle(stats.independent))")
                    .font(.toy(11, .heavy))
                    .foregroundColor(Palette.brandBlue)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            StarBadge(value: stats.independent)
            Button(action: { app.logout() }) {
                Text("🔄")
                    .font(.system(size: 15))
                    .frame(width: compact ? 34 : 38, height: compact ? 34 : 38)
                    .background(Circle().fill(Color.white.opacity(0.95)))
                    .overlay(Circle().stroke(Palette.pastelBorder, lineWidth: 2.5))
            }
        }
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 8 : 10)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.pastelBorder, lineWidth: 3))
        .shadow(color: Palette.shadow, radius: 10, x: 0, y: 6)
    }
}

struct MissionBanner: View {
    let compact: Bool

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 3) {
                Text("MISI HARI INI")
                    .font(.toy(9, .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Capsule().fill(Color.white.opacity(0.26)))
                Text("Ayo kumpulkan 3 bintang!")
                    .font(.toy(compact ? 15 : 17))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text("Selesaikan 5 soal pertama tanpa petunjuk.")
                    .font(.toy(10, .semibold))
                    .foregroundColor(.white.opacity(0.95))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Image("mascot_teach")
                .resizable()
                .scaledToFit()
                .frame(height: compact ? 70 : 88)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, compact ? 9 : 11)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(LinearGradient(gradient: Gradient(colors: [Palette.brandBlue, Color(hex: 0x26C6DA)]), startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .background(RoundedRectangle(cornerRadius: 22).fill(Palette.brandBlueDark).offset(y: 5))
        .shadow(color: Palette.shadow, radius: 12, x: 0, y: 7)
    }
}

struct ModeCard: View {
    let mode: String
    let symbol: String
    let title: String
    let subtitle: String
    let tone: ToyTone
    let height: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                SymbolSprite(name: symbol, size: min(54, height * 0.38))
                Text(title).font(.toy(16)).foregroundColor(Palette.textDark).lineLimit(1)
                Text(subtitle).font(.toy(10, .semibold)).foregroundColor(Palette.textMuted)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(RoundedRectangle(cornerRadius: 22).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(tone.soft, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: 22).fill(tone.soft).offset(y: 5))
            .shadow(color: Palette.shadow, radius: 8, x: 0, y: 5)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct LevelPickerView: View {
    @EnvironmentObject var app: AppState
    let modeKey: String

    @State private var selectedLevel: String = ""
    @State private var table = 6
    @State private var count = 10

    private var info: ModeInfo? { app.modeInfo(modeKey) }
    private var customTable: Bool {
        (modeKey == "multiply" && selectedLevel == "m-custom") || (modeKey == "division" && selectedLevel == "d-custom")
    }
    private var reviewCount: Int { app.reviewQuestions().count }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 700
            VStack(spacing: 0) {
                HStack {
                    Button(action: { app.route = .home }) {
                        Text("← Kembali").font(.toy(13, .heavy))
                            .padding(.horizontal, 14).frame(height: 38)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pastelBorder, lineWidth: 2.5))
                    }
                    Spacer()
                    Text(info?.title ?? "Latihan")
                        .font(.toy(15)).foregroundColor(Palette.brandBlueDark)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.9)))
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    ToyCard(padding: compact ? 13 : 14) {
                        VStack(alignment: .leading, spacing: compact ? 9 : 11) {
                            if modeKey == "review" {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(reviewCount > 0 ? "Siap mencoba lagi?" : "Belum ada soal ulangan")
                                        .font(.toy(17)).foregroundColor(Palette.brandBlueDark)
                                    Text(reviewCount > 0 ? "Ada \(reviewCount) soal yang perlu dilatih kembali." : "Selesaikan latihan biasa dulu ya.")
                                        .font(.toy(12, .semibold)).foregroundColor(Palette.textMuted)
                                }
                            } else {
                                ForEach(info?.levels ?? [], id: \.id) { level in
                                    levelRow(level, compact: compact)
                                }
                            }

                            if customTable {
                                HStack {
                                    Text(modeKey == "division" ? "Pilih pembagi" : "Pilih tabel")
                                        .font(.toy(13, .heavy)).foregroundColor(Palette.brandBlueDark)
                                    Spacer()
                                    Picker("", selection: $table) {
                                        ForEach(1...10, id: \.self) { value in Text("\(value)").tag(value) }
                                    }
                                    .pickerStyle(MenuPickerStyle())
                                }
                            }

                            Text("Jumlah soal").font(.toy(13, .heavy)).foregroundColor(Palette.brandBlueDark)
                            HStack(spacing: 8) {
                                ForEach([5, 10, 15, 20], id: \.self) { value in
                                    Button(action: { count = value }) {
                                        Text("\(value)").font(.toy(15))
                                            .foregroundColor(count == value ? .white : Palette.brandBlueDark)
                                            .frame(maxWidth: .infinity).frame(height: 42)
                                            .background(RoundedRectangle(cornerRadius: 14).fill(count == value ? Palette.orange : Color.white))
                                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(count == value ? Palette.orange : Palette.pastelBorder, lineWidth: 2.5))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }

                            ToyButton(title: "Mulai Latihan", icon: "🚀", tone: .green) { start() }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                }
            }
        }
        .onAppear {
            if selectedLevel.isEmpty { selectedLevel = info?.levels.first?.id ?? "review" }
        }
    }

    private func levelRow(_ level: LevelInfo, compact: Bool) -> some View {
        let selected = selectedLevel == level.id
        return Button(action: { selectedLevel = level.id }) {
            HStack(spacing: 9) {
                Text(level.tag.isEmpty ? "⭐" : "🌱").font(.system(size: 18))
                VStack(alignment: .leading, spacing: 1) {
                    Text(level.title).font(.toy(14)).foregroundColor(Palette.textDark).lineLimit(1)
                    Text("\(level.detail) · contoh \(level.example)")
                        .font(.toy(10, .semibold)).foregroundColor(Palette.textMuted)
                        .lineLimit(2).minimumScaleFactor(0.85)
                }
                Spacer(minLength: 0)
                if !level.tag.isEmpty {
                    Text(level.tag).font(.toy(9, .heavy)).foregroundColor(.white)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(selected ? Palette.orange : Palette.brandBlue))
                }
            }
            .padding(.horizontal, 11).padding(.vertical, compact ? 7 : 9)
            .background(RoundedRectangle(cornerRadius: 17).fill(selected ? Color(hex: 0xFFF8E1) : Palette.brandBlueSoft.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(selected ? Palette.orange : Palette.pastelBorder, lineWidth: 2.5))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func start() {
        app.route = .quiz(QuizSettings(mode: modeKey, level: modeKey == "review" ? "review" : selectedLevel, count: modeKey == "review" ? max(1, reviewCount) : count, table: table))
    }
}
