import SwiftUI

// MARK: - Warna

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

enum Palette {
    static let skyTop = Color(hex: 0x4FC3F7)
    static let skyMid = Color(hex: 0x81D4FA)
    static let skyBottom = Color(hex: 0xE1F5FE)

    static let brandBlue = Color(hex: 0x0288D1)
    static let brandBlueDark = Color(hex: 0x01579B)
    static let brandBlueSoft = Color(hex: 0xE1F5FE)

    static let textDark = Color(hex: 0x263238)
    static let textMuted = Color(hex: 0x546E7A)
    static let cream = Color(hex: 0xFFFDF7)

    static let pastelBorder = Color(hex: 0xB3E5FC)
    static let shadow = Color(hex: 0x01579B).opacity(0.16)

    static let yellow = Color(hex: 0xFFCA28)
    static let green = Color(hex: 0x43A047)
    static let orange = Color(hex: 0xFB8C00)
    static let red = Color(hex: 0xE53935)
    static let purple = Color(hex: 0x8E24AA)
}

// MARK: - Font

extension Font {
    static func toy(_ size: CGFloat, _ weight: Font.Weight = .black) -> Font {
        Font.system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Nada tombol 3D

enum ToyTone {
    case green, orange, blue, purple, red, yellow

    var top: Color {
        switch self {
        case .green: return Color(hex: 0x81C784)
        case .orange: return Color(hex: 0xFFB74D)
        case .blue: return Color(hex: 0x4FC3F7)
        case .purple: return Color(hex: 0xCE93D8)
        case .red: return Color(hex: 0xEF9A9A)
        case .yellow: return Color(hex: 0xFFD54F)
        }
    }

    var bottom: Color {
        switch self {
        case .green: return Color(hex: 0x43A047)
        case .orange: return Color(hex: 0xFB8C00)
        case .blue: return Color(hex: 0x0288D1)
        case .purple: return Color(hex: 0x8E24AA)
        case .red: return Color(hex: 0xE53935)
        case .yellow: return Color(hex: 0xFFB300)
        }
    }

    var edge: Color {
        switch self {
        case .green: return Color(hex: 0x1B5E20)
        case .orange: return Color(hex: 0xE65100)
        case .blue: return Color(hex: 0x01579B)
        case .purple: return Color(hex: 0x4A148C)
        case .red: return Color(hex: 0xB71C1C)
        case .yellow: return Color(hex: 0xF57F17)
        }
    }

    /// Warna aksen lembut untuk border kartu / badge.
    var soft: Color {
        switch self {
        case .green: return Color(hex: 0xC8E6C9)
        case .orange: return Color(hex: 0xFFE0B2)
        case .blue: return Color(hex: 0xB3E5FC)
        case .purple: return Color(hex: 0xE1BEE7)
        case .red: return Color(hex: 0xFFCDD2)
        case .yellow: return Color(hex: 0xFFF3C4)
        }
    }

    var solid: Color {
        switch self {
        case .green: return Palette.green
        case .orange: return Palette.orange
        case .blue: return Palette.brandBlue
        case .purple: return Palette.purple
        case .red: return Palette.red
        case .yellow: return Color(hex: 0xF57F17)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [top, bottom]),
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Tombol 3D

struct ToyButtonStyle: ButtonStyle {
    var tone: ToyTone
    var height: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(tone.edge)
                .frame(height: height + 6)

            configuration.label
                .frame(height: height)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(tone.gradient)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(tone.edge, lineWidth: 3)
                )
                .offset(y: configuration.isPressed ? 5 : 0)
        }
        .frame(height: height + 6)
        .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct ToyButton: View {
    var title: String
    var icon: String? = nil
    var systemIcon: Bool = false
    var tone: ToyTone = .green
    var fontSize: CGFloat = 19
    var height: CGFloat = 56
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    if systemIcon {
                        Image(systemName: icon)
                            .font(.system(size: fontSize, weight: .black))
                    } else {
                        Text(icon)
                            .font(.system(size: fontSize + 2, weight: .black))
                    }
                }
                Text(title)
                    .font(.toy(fontSize))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .shadow(color: Color.black.opacity(0.18), radius: 0, x: 0, y: 2)
        }
        .buttonStyle(ToyButtonStyle(tone: tone, height: height))
        .opacity(enabled ? 1 : 0.55)
        .disabled(!enabled)
    }
}

struct GhostButton: View {
    var title: String
    var icon: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon = icon {
                    Text(icon).font(.system(size: 16, weight: .black))
                }
                Text(title)
                    .font(.toy(15, .heavy))
                    .lineLimit(1)
            }
            .foregroundColor(Palette.brandBlueDark)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.85))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Palette.brandBlue.opacity(0.55), lineWidth: 2.5)
            )
            .shadow(color: Palette.shadow, radius: 6, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Kartu

struct ToyCard<Content: View>: View {
    var padding: CGFloat = 18
    var radius: CGFloat = 24
    var border: Color = Palette.pastelBorder
    var depth: CGFloat = 6
    var alignment: Alignment = .leading
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: alignment)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(border, lineWidth: 3)
            )
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(border)
                    .offset(y: depth)
            )
            .shadow(color: Palette.shadow, radius: 10, x: 0, y: 7)
    }
}

// MARK: - Balon ucapan Kiko

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

enum BubbleTail {
    case left, right, none
}

struct SpeechBubble: View {
    var text: String
    var tail: BubbleTail = .left

    var body: some View {
        HStack(spacing: -2) {
            if tail == .left {
                Triangle()
                    .fill(Color.white)
                    .frame(width: 13, height: 22)
                    .overlay(
                        Triangle()
                            .stroke(Palette.pastelBorder, lineWidth: 3)
                            .frame(width: 13, height: 22)
                            .mask(Rectangle().frame(width: 6, height: 22).offset(x: -3))
                    )
            }

            Text(text)
                .font(.toy(15, .semibold))
                .foregroundColor(Palette.textDark)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Palette.pastelBorder, lineWidth: 3)
                )
                .shadow(color: Palette.shadow, radius: 8, x: 0, y: 5)

            if tail == .right {
                Triangle()
                    .fill(Color.white)
                    .frame(width: 13, height: 22)
                    .rotationEffect(.degrees(180))
            }
        }
    }
}

// MARK: - Latar langit

struct HillShape: Shape {
    var crest: CGFloat = 0.5

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.maxY))
        p.addLine(to: CGPoint(x: 0, y: rect.height * 0.62))
        p.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.height * (0.62 - crest * 0.55)),
            control: CGPoint(x: rect.width * 0.25, y: rect.height * (0.62 - crest * 0.62))
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.height * 0.66),
            control: CGPoint(x: rect.width * 0.78, y: rect.height * (0.66 - crest * 0.45))
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct CloudView: View {
    var opacity: Double = 0.85

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            ZStack {
                Capsule()
                    .fill(Color.white.opacity(opacity))
                    .frame(width: w, height: h * 0.5)
                    .position(x: w * 0.5, y: h * 0.72)
                Circle()
                    .fill(Color.white.opacity(opacity))
                    .frame(width: h * 0.78, height: h * 0.78)
                    .position(x: w * 0.28, y: h * 0.45)
                Circle()
                    .fill(Color.white.opacity(opacity))
                    .frame(width: h * 0.95, height: h * 0.95)
                    .position(x: w * 0.52, y: h * 0.38)
                Circle()
                    .fill(Color.white.opacity(opacity))
                    .frame(width: h * 0.66, height: h * 0.66)
                    .position(x: w * 0.76, y: h * 0.52)
            }
        }
    }
}

struct SkyBackground<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background(
                GeometryReader { geo in
                    ZStack {
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Palette.skyTop,
                                Palette.skyMid,
                                Palette.skyBottom
                            ]),
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        CloudView(opacity: 0.75)
                            .frame(width: geo.size.width * 0.40, height: geo.size.width * 0.17)
                            .position(x: geo.size.width * 0.22, y: geo.size.height * 0.10)

                        CloudView(opacity: 0.9)
                            .frame(width: geo.size.width * 0.52, height: geo.size.width * 0.22)
                            .position(x: geo.size.width * 0.76, y: geo.size.height * 0.19)

                        CloudView(opacity: 0.65)
                            .frame(width: geo.size.width * 0.34, height: geo.size.width * 0.15)
                            .position(x: geo.size.width * 0.62, y: geo.size.height * 0.32)

                        HillShape(crest: 0.8)
                            .fill(Color(hex: 0xB9E4A6).opacity(0.75))
                            .frame(height: geo.size.height * 0.20)
                            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.955)

                        HillShape(crest: 1)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color(hex: 0x9CCC8B),
                                        Color(hex: 0x6FB85F)
                                    ]),
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: geo.size.height * 0.14)
                            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.975)
                    }
                    .ignoresSafeArea()
                }
            )
    }
}

// MARK: - Avatar & sprite

struct Avatar: View {
    var image: String = "mascot_wave"
    var size: CGFloat = 56

    var body: some View {
        Image(image)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white, lineWidth: 3))
            .background(Circle().fill(Color.white))
            .shadow(color: Palette.shadow, radius: 6, x: 0, y: 4)
    }
}

struct NumberSprite: View {
    var value: Int
    var size: CGFloat = 42

    var body: some View {
        Group {
            if value >= 1 && value <= 10 {
                Image("num_\(value)")
                    .resizable()
                    .scaledToFit()
                    .frame(height: size)
            } else {
                Text("\(value)")
                    .font(.toy(size))
                    .foregroundColor(Palette.textDark)
            }
        }
    }
}

struct SymbolSprite: View {
    var name: String
    var size: CGFloat = 32

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(height: size)
    }
}

// MARK: - Badge & statistik kecil

struct StarBadge: View {
    var value: Int32

    var body: some View {
        HStack(spacing: 4) {
            Text("⭐").font(.system(size: 13))
            Text("\(value)")
                .font(.toy(15, .black))
                .foregroundColor(Color(hex: 0x8D5A00))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(Color(hex: 0xFFF3C4))
        )
        .overlay(Capsule().stroke(Color(hex: 0xFFD54F), lineWidth: 2.5))
    }
}

struct StatCard: View {
    var value: String
    var label: String
    var tone: ToyTone = .blue
    var icon: String? = nil

    var body: some View {
        VStack(spacing: 4) {
            if let icon = icon {
                Text(icon).font(.system(size: 18))
            }
            Text(value)
                .font(.toy(22))
                .foregroundColor(tone.solid)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.toy(11, .semibold))
                .foregroundColor(Palette.textMuted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(tone.soft, lineWidth: 3)
        )
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(tone.soft)
                .offset(y: 5)
        )
        .shadow(color: Palette.shadow, radius: 8, x: 0, y: 5)
    }
}

struct SectionTitle: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.toy(13, .heavy))
            .foregroundColor(Palette.brandBlueDark)
            .kerning(1.2)
    }
}

// MARK: - Navigasi bawah

struct BottomNav: View {
    @Binding var selection: Int

    private let items: [(icon: String, label: String)] = [
        ("house.fill", "Beranda"),
        ("clock.arrow.circlepath", "Riwayat"),
        ("book.fill", "Panduan")
    ]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<items.count, id: \.self) { index in
                Button(action: {
                    selection = index
                }) {
                    VStack(spacing: 3) {
                        Image(systemName: items[index].icon)
                            .font(.system(size: 18, weight: .black))
                        Text(items[index].label)
                            .font(.toy(11, .heavy))
                    }
                    .foregroundColor(selection == index ? .white : Palette.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(selection == index ? Palette.brandBlue : Color.clear)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Palette.pastelBorder, lineWidth: 3)
        )
        .shadow(color: Palette.shadow, radius: 12, x: 0, y: 7)
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, 4)
    }
}

// MARK: - Helper format & label

enum Fmt {
    static let months: [String] = [
        "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
        "Jul", "Agu", "Sep", "Okt", "Nov", "Des"
    ]

    static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static let isoPlain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func date(_ raw: String) -> Date {
        if let d = isoFractional.date(from: raw) { return d }
        if let d = isoPlain.date(from: raw) { return d }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        if let d = df.date(from: raw) { return d }
        df.dateFormat = "yyyy-MM-dd"
        if let d = df.date(from: raw) { return d }
        return Date()
    }

    static func longDate(_ raw: String) -> String {
        let parts = Calendar.current.dateComponents(
            [.day, .month, .year, .hour, .minute],
            from: date(raw)
        )
        let day = parts.day ?? 1
        let month = months[max(0, min(11, (parts.month ?? 1) - 1))]
        let year = parts.year ?? 2026
        let hour = parts.hour ?? 0
        let minute = parts.minute ?? 0
        return String(format: "%d %@ %d %02d.%02d", day, month, year, hour, minute)
    }

    static func shortDate(_ raw: String) -> String {
        let parts = Calendar.current.dateComponents(
            [.day, .month],
            from: date(raw)
        )
        let day = parts.day ?? 1
        let month = months[max(0, min(11, (parts.month ?? 1) - 1))]
        return "\(day) \(month)"
    }

    static func number(_ value: Int32) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

enum Progress {
    static func level(_ independent: Int32) -> Int {
        Int(max(0, independent) / 30) + 1
    }

    static func levelTitle(_ independent: Int32) -> String {
        let level = self.level(independent)
        if level <= 1 { return "Pemula" }
        if level == 2 { return "Penjelajah" }
        return "Juara"
    }
}

// MARK: - Soal & tanda operasi

enum Equation {
    static func sign(for kind: String) -> String {
        switch kind {
        case "sub": return "−"
        case "mul": return "×"
        case "div": return "÷"
        default: return "+"
        }
    }

    static func symbolAsset(for kind: String) -> String {
        switch kind {
        case "sub": return "sym_minus"
        case "mul": return "sym_multiply"
        case "div": return "sym_divide"
        default: return "sym_plus"
        }
    }

    static func text(for question: Question) -> String {
        let parts = question.nums.map { String($0) }
        return parts.joined(separator: " \(sign(for: question.kind)) ")
    }

    static func full(for question: Question) -> String {
        "\(text(for: question)) = \(question.answer)"
    }
}


// MARK: - Judul layar dengan plat putih (kontras di atas langit)

struct ScreenTitle: View {
    var title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.toy(26))
                .foregroundColor(Palette.brandBlueDark)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.toy(12, .semibold))
                    .foregroundColor(Palette.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.9))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Palette.pastelBorder, lineWidth: 2.5)
        )
    }
}
