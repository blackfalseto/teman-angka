import SwiftUI

struct LoginView: View {
    @EnvironmentObject var app: AppState
    @State private var name = ""
    @State private var pin = ""
    @State private var error: String?
    @State private var busy = false

    private var canSubmit: Bool {
        name.trimmingCharacters(in: .whitespaces).count >= 2 && pin.count == 6 && !busy
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text("Teman Angka").font(.toy(34)).foregroundColor(.white)
                        .shadow(color: Palette.brandBlueDark.opacity(0.5), radius: 0, x: 0, y: 3)
                    Text("Belajar berhitung bersama Kiko").font(.toy(14, .heavy)).foregroundColor(.white.opacity(0.95))
                }
                .padding(.top, 18)

                HStack(alignment: .bottom, spacing: 8) {
                    SpeechBubble(text: "Hai! Aku Kiko 🦉 Siapa yang mau belajar hari ini? Tulis nama panggilan dan PIN rahasiamu ya!")
                    Spacer(minLength: 0)
                }

                Image("mascot_wave")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 165)
                    .shadow(color: Palette.shadow, radius: 14, x: 0, y: 10)

                ToyCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        fieldLabel("Nama panggilan")
                        TextField("Contoh: Bintang", text: $name)
                            .font(.toy(17, .bold))
                            .foregroundColor(Palette.textDark)
                            .padding(.horizontal, 14)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Palette.brandBlueSoft.opacity(0.7)))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.pastelBorder, lineWidth: 3))
                            .autocapitalization(.words)
                            .disableAutocorrection(true)

                        fieldLabel("PIN rahasia (6 angka)")
                        SecureField("••••••", text: $pin)
                            .font(.toy(20, .black))
                            .foregroundColor(Palette.textDark)
                            .keyboardType(.numberPad)
                            .padding(.horizontal, 14)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Palette.brandBlueSoft.opacity(0.7)))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.pastelBorder, lineWidth: 3))
                            .onChange(of: pin) { newValue in
                                let digits = newValue.filter { $0.isNumber }
                                pin = String(digits.prefix(6))
                            }

                        if let error = error {
                            Text(error)
                                .font(.toy(13, .bold))
                                .foregroundColor(Color(hex: 0xC62828))
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        ToyButton(title: busy ? "Memeriksa…" : "Mulai Belajar", icon: "🚀", tone: .green, enabled: canSubmit) {
                            submit()
                        }
                    }
                }
                .padding(.horizontal, 2)

                Text("Profil baru dibuat otomatis. Semua data tersimpan di perangkat ini.")
                    .font(.toy(12, .semibold))
                    .foregroundColor(.white.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 18)
            }
            .padding(.horizontal, 18)
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text).font(.toy(13, .heavy)).foregroundColor(Palette.brandBlueDark)
    }

    private func submit() {
        guard canSubmit else { return }
        busy = true
        error = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            let failure = app.login(name: name, pin: pin)
            busy = false
            error = failure
        }
    }
}
