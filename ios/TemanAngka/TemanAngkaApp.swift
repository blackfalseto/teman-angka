import SwiftUI

enum Route: Equatable {
    case login
    case home
    case levelPicker(String)
    case quiz(QuizSettings)
    case result
    case history
    case detail(String)
    case guide

    static func == (lhs: Route, rhs: Route) -> Bool {
        switch (lhs, rhs) {
        case (.login, .login), (.home, .home), (.result, .result), (.history, .history), (.guide, .guide):
            return true
        case let (.levelPicker(a), .levelPicker(b)):
            return a == b
        case let (.quiz(a), .quiz(b)):
            return a.mode == b.mode && a.level == b.level && a.count == b.count && a.table == b.table
        case let (.detail(a), .detail(b)):
            return a == b
        default:
            return false
        }
    }
}

struct QuizSettings: Equatable {
    var mode: String
    var level: String
    var count: Int
    var table: Int
}

final class AppState: ObservableObject {
    static let engine = Engine(dataDir: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].path)
    static let tokenKey = "ta.session.v1"

    @Published var profile: Profile?
    @Published var modes: [ModeInfo] = []
    @Published var history: [HistoryRecord] = []
    @Published var route: Route = .login
    @Published var booting = true
    @Published var toast: String?
    @Published var lastRecord: HistoryRecord?

    private var toastTask: DispatchWorkItem?

    init() {
        modes = AppState.engine.modes()
        if let token = UserDefaults.standard.string(forKey: AppState.tokenKey), !token.isEmpty {
            do {
                let profile = try AppState.engine.restore(token: token)
                self.profile = profile
                loadHistory(token: profile.token)
                route = .home
            } catch {
                UserDefaults.standard.removeObject(forKey: AppState.tokenKey)
            }
        }
        booting = false
    }

    var independentStars: Int32 {
        AppState.engine.stats(records: history).independent
    }

    var modeInfo: (String) -> ModeInfo? {
        { key in self.modes.first { $0.key == key } }
    }

    func loadHistory(token: String) {
        history = (try? AppState.engine.history(token: token)) ?? []
    }

    func login(name: String, pin: String) -> String? {
        do {
            let profile = try AppState.engine.login(name: name, pin: pin)
            self.profile = profile
            UserDefaults.standard.set(profile.token, forKey: AppState.tokenKey)
            loadHistory(token: profile.token)
            route = .home
            show(profile.created ? "Halo \(profile.name)! Profil baru siap." : "Selamat datang kembali, \(profile.name)!")
            return nil
        } catch {
            return message(for: error)
        }
    }

    func logout() {
        if let profile = profile {
            try? AppState.engine.logout(token: profile.token)
        }
        UserDefaults.standard.removeObject(forKey: AppState.tokenKey)
        profile = nil
        history = []
        lastRecord = nil
        route = .login
    }

    func save(_ record: HistoryRecord) {
        guard let profile = profile else { return }
        var records = history
        records.removeAll { $0.id == record.id }
        records.insert(record, at: 0)
        history = records
        lastRecord = record
        do {
            try AppState.engine.saveHistory(token: profile.token, records: records)
        } catch {
            show("Gagal menyimpan riwayat.")
        }
    }

    func reviewQuestions() -> [Question] {
        AppState.engine.reviewQuestions(records: history)
    }

    func message(for error: Error) -> String {
        if case let AppError.Message(message) = error { return message }
        return "Terjadi kesalahan. Coba lagi."
    }

    func show(_ text: String) {
        toast = text
        toastTask?.cancel()
        let task = DispatchWorkItem { [weak self] in self?.toast = nil }
        toastTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2, execute: task)
    }
}

struct RootView: View {
    @StateObject var app = AppState()

    var body: some View {
        ZStack {
            SkyBackground {
                Group {
                    if app.booting {
                        SplashView()
                    } else {
                        switch app.route {
                        case .login:
                            LoginView().environmentObject(app)
                        case .home:
                            HomeView().environmentObject(app)
                        case let .levelPicker(mode):
                            LevelPickerView(modeKey: mode).environmentObject(app)
                        case let .quiz(settings):
                            QuizView(settings: settings).environmentObject(app)
                        case .result:
                            ResultView().environmentObject(app)
                        case .history:
                            HistoryView().environmentObject(app)
                        case let .detail(id):
                            HistoryDetailView(recordID: id).environmentObject(app)
                        case .guide:
                            GuideView().environmentObject(app)
                        }
                    }
                }
            }
            if let toast = app.toast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.toy(15, .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Palette.brandBlueDark.opacity(0.95)))
                        .padding(.bottom, 30)
                        .transition(.opacity)
                }
                .allowsHitTesting(false)
            }
        }
    }
}

struct SplashView: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image("app_icon_rounded")
                .resizable()
                .scaledToFit()
                .frame(width: 150, height: 150)
                .shadow(color: Palette.shadow, radius: 18, x: 0, y: 12)
            VStack(spacing: 2) {
                Text("Teman Angka").font(.toy(32)).foregroundColor(Palette.brandBlueDark)
                Text("bersama Kiko").font(.toy(15, .heavy)).foregroundColor(Palette.orange)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color.white))
            ToyCard(padding: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Menyiapkan latihan…").font(.toy(13, .heavy)).foregroundColor(Palette.brandBlueDark)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.brandBlueSoft).frame(height: 14)
                        Capsule().fill(ToyTone.orange.gradient).frame(width: 150, height: 14)
                    }
                }
            }
            .padding(.horizontal, 36)
            Spacer()
        }
    }
}

@main
struct TemanAngkaApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
    }
}
