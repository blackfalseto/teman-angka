import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 0

    private var stats: ScoreSummary {
        AppState.engine.stats(records: app.history)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    header
                    banner
                    menuGrid
                    quickRow
                    statsRow
                    Color.clear.frame(height: 6)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }
            BottomNav(selection: $tab)
                .onChange(of: tab) { value in
                    if value == 1 { app.route = .history }
                    if value == 2 { app.route = .guide }
                }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Avatar(image: "mascot_wave", size: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.profile?.name ?? "Teman").font(.toy(17)).foregroundColor(Palette.textDark).lineLimit(1)
                Text("Level \(Progress.level(stats.independent)) • \(Progress.levelTitle(stats.independent))")
                    .font(.toy(11, .heavy)).foregroundColor(Palette.brandBlue)
            }
            Spacer()
            StarBadge(value: stats.independent)
            Button(action: { app.logout() }) {
                Text("🔄").font(.system(size: 17))
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.white.opacity(0.9)))
                    .overlay(Circle().stroke(Palette.pastelBorder, lineWidth: 2.5))
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.white.opacity(0.95)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Palette.pastelBorder, lineWidth: 3))
        .shadow(color: Palette.shadow, radius: 10, x: 0, y: 6)
    }

    private var banner: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("MISI HARI INI")
                    .font(.toy(10, .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.25)))
                Text("Ayo kumpulkan 3 bintang!")
                    .font(.toy(18)).foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Selesaikan 5 soal pertama tanpa petunjuk.")
                    .font(.toy(11, .semibold)).foregroundColor(.white.opacity(0.95))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image("mascot_teach").resizable().scaledToFit().frame(height: 92)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(gradient: Gradient(colors: [Palette.brandBlue, Color(hex: 0x26C6DA)]), startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .background(RoundedRectangle(cornerRadius: 24).fill(Palette.brandBlueDark).offset(y: 6))
        .shadow(color: Palette.shadow, radius: 14, x: 0, y: 8)
    }

    private var menuGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            modeCard("addition", symbol: "sym_plus", title: "Tambah", subtitle: "Hasil sampai 170", tone: .green)
            modeCard("subtraction", symbol: "sym_minus", title: "Kurang", subtitle: "Angka 0–170", tone: .red)
            modeCard("multiply", symbol: "sym_multiply", title: "Kali", subtitle: "Tabel 1–10", tone: .orange)
            modeCard("division", symbol: "sym_divide", title: "Bagi", subtitle: "Pembagi 1–10", tone: .purple)
        }
    }

    private func modeCard(_ mode: String, symbol: String, title: String, subtitle: String, tone: ToyTone) -> some View {
        Button(action: { app.route = .levelPicker(mode) }) {
            VStack(spacing: 6) {
                SymbolSprite(name: symbol, size: 58)
                    .frame(height: 64)
                Text(title).font(.toy(17)).foregroundColor(Palette.textDark)
                Text(subtitle).font(.toy(11, .semibold)).foregroundColor(Palette.textMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(tone.soft, lineWidth: 3))
            .background(RoundedRectangle(cornerRadius: 24).fill(tone.soft).offset(y: 6))
            .shadow(color: Palette.shadow, radius: 8, x: 0, y: 5)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var quickRow: some View {
        HStack(spacing: 10) {
            GhostButton(title: "Campuran", icon: "🎲") { app.route = .levelPicker("mixed") }
            GhostButton(title: "Ulang (\(app.reviewQuestions().count))", icon: "🔁") { app.route = .levelPicker("review") }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            StatCard(value: "\(app.history.count)", label: "Sesi", tone: .blue, icon: "📘")
            StatCard(value: "\(stats.total > 0 ? stats.score : 0)%", label: "Nilai mandiri", tone: .green, icon: "⭐")
            StatCard(value: Fmt.number(stats.total), label: "Soal", tone: .orange, icon: "✏️")
        }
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
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    HStack {
                        Button(action: { app.route = .home }) {
                            Text("Kembali").font(.toy(13, .heavy))
                                .padding(.horizontal, 14).frame(height: 40)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.pastelBorder, lineWidth: 2.5))
                        }
                        Spacer()
                        Text(info?.title ?? "Latihan").font(.toy(15)).foregroundColor(.white)
                    }
                    .padding(.top, 8)

                    ToyCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            if modeKey == "review" {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(reviewCount > 0 ? "Siap mencoba lagi?" : "Belum ada soal ulangan")
                                        .font(.toy(18)).foregroundColor(Palette.brandBlueDark)
                                    Text(reviewCount > 0 ? "Ada \(reviewCount) soal yang perlu dilatih kembali." : "Selesaikan latihan biasa dulu ya.")
                                        .font(.toy(12, .semibold)).foregroundColor(Palette.textMuted)
                                }
                            } else {
                                ForEach(info?.levels ?? [], id: \.id) { level in
                                    levelRow(level)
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
                                        Text("\(value)").font(.toy(16))
                                            .foregroundColor(count == value ? .white : Palette.brandBlueDark)
                                            .frame(maxWidth: .infinity).frame(height: 44)
                                            .background(RoundedRectangle(cornerRadius: 14).fill(count == value ? Palette.orange : Color.white))
                                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(count == value ? Palette.orange : Palette.pastelBorder, lineWidth: 2.5))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }

                            ToyButton(title: "Mulai Latihan", icon: "🚀", tone: .green) {
                                start()
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            if selectedLevel.isEmpty {
                selectedLevel = info?.levels.first?.id ?? "review"
            }
        }
    }

    private func levelRow(_ level: LevelInfo) -> some View {
        let selected = selectedLevel == level.id
        return Button(action: { selectedLevel = level.id }) {
            HStack(spacing: 10) {
                Text(level.tag.isEmpty ? "⭐" : "🌱").font(.system(size: 20))
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.title).font(.toy(15)).foregroundColor(Palette.textDark)
                    Text("\(level.detail) · contoh \(level.example)")
                        .font(.toy(11, .semibold)).foregroundColor(Palette.textMuted)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if !level.tag.isEmpty {
                    Text(level.tag).font(.toy(9, .heavy)).foregroundColor(.white)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Capsule().fill(selected ? Palette.orange : Palette.brandBlue))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 18).fill(selected ? Color(hex: 0xFFF8E1) : Palette.brandBlueSoft.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(selected ? Palette.orange : Palette.pastelBorder, lineWidth: 2.5))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func start() {
        app.route = .quiz(QuizSettings(mode: modeKey, level: modeKey == "review" ? "review" : selectedLevel, count: modeKey == "review" ? max(1, reviewCount) : count, table: table))
    }
}
