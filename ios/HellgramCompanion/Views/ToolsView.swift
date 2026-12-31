import SwiftUI

enum STTProvider: String, CaseIterable, Identifiable {
    case groq
    case openai
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .groq: return "Groq"
        case .openai: return "OpenAI"
        case .custom: return "سرویس سازگار (سفارشی)"
        }
    }

    var defaultEndpoint: String {
        switch self {
        case .groq: return "https://api.groq.com/openai/v1/audio/transcriptions"
        case .openai: return "https://api.openai.com/v1/audio/transcriptions"
        case .custom: return ""
        }
    }

    var defaultModel: String {
        switch self {
        case .groq: return "whisper-large-v3"
        case .openai: return "whisper-1"
        case .custom: return "whisper-1"
        }
    }

    var accountKey: String { "stt.apiKey.\(rawValue)" }
}

struct ToolsView: View {
    @AppStorage("stt.provider") private var providerRaw: String = STTProvider.groq.rawValue
    @AppStorage("stt.endpoint") private var endpoint: String = ""
    @AppStorage("stt.model") private var modelName: String = ""

    @State private var apiKeyInput: String = ""
    @State private var hasStoredKey: Bool = false
    @State private var showKey: Bool = false
    @State private var statusMessage: String?
    @State private var statusIsError: Bool = false

    private var provider: STTProvider {
        STTProvider(rawValue: providerRaw) ?? .groq
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                sttCard
                tunnelCard
                sideloadCard
                aboutCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 104)
        }
        .background(HTheme.bg.ignoresSafeArea())
        .onAppear {
            if endpoint.isEmpty {
                endpoint = provider.defaultEndpoint
            }
            if modelName.isEmpty {
                modelName = provider.defaultModel
            }
            refreshKeyState()
        }
        .onChange(of: providerRaw) { _ in
            endpoint = provider.defaultEndpoint
            modelName = provider.defaultModel
            apiKeyInput = ""
            statusMessage = nil
            refreshKeyState()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [HTheme.purple, HTheme.accent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text("ابزارها و وضعیت واقعی")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(HTheme.textPrimary)
                Text("STT با کلید خودتان • تونل • سایدلود")
                    .font(.system(size: 12))
                    .foregroundColor(HTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - STT

    private var sttCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(
                "تبدیل گفتار به متن (STT)",
                subtitle: "کلید API شما فقط در Keychain دستگاه ذخیره می‌شود؛ هیچ کلیدی در کد اپ نیست."
            )

            VStack(alignment: .leading, spacing: 8) {
                Text("سرویس‌دهنده")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(HTheme.textSecondary)
                HStack(spacing: 8) {
                    ForEach(STTProvider.allCases) { item in
                        let active = provider == item
                        Button {
                            providerRaw = item.rawValue
                        } label: {
                            Text(item.title)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundColor(active ? Color.black : HTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .padding(.horizontal, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(active ? HTheme.accent : HTheme.surfaceHigh)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            inputField(label: "آدرس Endpoint", placeholder: "https://…/audio/transcriptions", text: $endpoint)
            inputField(label: "نام مدل", placeholder: provider.defaultModel, text: $modelName)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("کلید API")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(HTheme.textSecondary)
                    Spacer()
                    Text(hasStoredKey ? "ذخیره‌شده در Keychain ✓" : "ذخیره نشده")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(hasStoredKey ? HTheme.ok : HTheme.textDim)
                }
                HStack(spacing: 8) {
                    Group {
                        if showKey {
                            TextField("کلید API (هرگز در کد ذخیره نمی‌شود)", text: $apiKeyInput)
                        } else {
                            SecureField("کلید API (هرگز در کد ذخیره نمی‌شود)", text: $apiKeyInput)
                        }
                    }
                    .font(.system(size: 13))
                    .foregroundColor(HTheme.textPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(HTheme.surfaceHigh)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(HTheme.stroke, lineWidth: 1)
                    )

                    Button {
                        showKey.toggle()
                    } label: {
                        Image(systemName: showKey ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(HTheme.textSecondary)
                            .frame(width: 40, height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(HTheme.surfaceHigh)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            if let message = statusMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: statusIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(statusIsError ? HTheme.warn : HTheme.ok)
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundColor(statusIsError ? HTheme.warn : HTheme.ok)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 10) {
                Button {
                    saveKey()
                } label: {
                    Label("ذخیره در Keychain", systemImage: "key.fill")
                }
                .buttonStyle(PillButtonStyle(color: HTheme.accent))

                Button {
                    deleteKey()
                } label: {
                    Label("حذف کلید", systemImage: "trash")
                }
                .buttonStyle(PillButtonStyle(color: HTheme.danger, filled: false))
                .disabled(!hasStoredKey)
                .opacity(hasStoredKey ? 1 : 0.45)
            }

            InfoNote(
                icon: "clock.badge.exclamationmark",
                text: "وضعیت این نسخه: رابط STT و ذخیرهٔ امن کلید آماده است، اما ارسال فایل صوتی هنوز فعال نشده و دکمهٔ «رونویسی» در نسخهٔ بعدی اضافه می‌شود. در این بیلد هیچ داده‌ای به بیرون ارسال نمی‌شود.",
                tint: HTheme.textSecondary
            )
        }
        .hellgramCard()
    }

    private func inputField(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(HTheme.textSecondary)
            TextField(placeholder, text: text)
                .font(.system(size: 13))
                .foregroundColor(HTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(HTheme.surfaceHigh)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(HTheme.stroke, lineWidth: 1)
                )
        }
    }

    private func refreshKeyState() {
        hasStoredKey = KeychainStore.exists(account: provider.accountKey)
    }

    private func saveKey() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            statusIsError = true
            statusMessage = "ابتدا کلید API را وارد کنید."
            return
        }
        if KeychainStore.save(trimmed, account: provider.accountKey) {
            apiKeyInput = ""
            hasStoredKey = true
            statusIsError = false
            statusMessage = "کلید برای «\(provider.title)» در Keychain این دستگاه ذخیره شد."
        } else {
            statusIsError = true
            statusMessage = "ذخیره در Keychain ناموفق بود."
        }
    }

    private func deleteKey() {
        let removed = KeychainStore.delete(account: provider.accountKey)
        apiKeyInput = ""
        refreshKeyState()
        statusIsError = !removed
        statusMessage = removed ? "کلید از Keychain حذف شد." : "حذف کلید ناموفق بود."
    }

    // MARK: - Tunnel reality check

    private var tunnelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("تونل Hell Tunnel روی iOS", subtitle: "وضعیت صریح و واقعی")
            bullet(
                icon: "xmark.octagon.fill",
                tint: HTheme.danger,
                text: "تونل سیستمی VPN در iOS به افزونهٔ Network Extension و entitlement اختصاصی com.apple.developer.networking.networkextension نیاز دارد که فقط با Apple Developer Program پولی قابل امضا است."
            )
            bullet(
                icon: "iphone",
                tint: HTheme.warn,
                text: "با Apple ID رایگان یا IPA بدون امضا، تونل واقعی سیستم‌عامل در این اپ فعال نیست؛ بنابراین وضعیت «تونل» در لایو آیلند فعلاً نمایشی/دستی است."
            )
            bullet(
                icon: "dot.radiowaves.left.and.right",
                tint: HTheme.accent,
                text: "Hellboy TV مستقیماً با AVPlayer پخش می‌شود؛ برای شبکه‌های فیلترشده اگر استریم باز نشد، از خطای اپ یا شبکهٔ دیگری استفاده کنید."
            )
        }
        .hellgramCard()
    }

    // MARK: - Sideload notes

    private var sideloadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("نصب و محدودیت‌های نسخهٔ بدون امضا", subtitle: "قبل از نصب بخوانید")
            bullet(
                icon: "square.and.arrow.down.fill",
                tint: HTheme.accent,
                text: "فایل HellgramCompanion-unsigned.ipa را با AltStore، SideStore یا Sideloadly امضا و نصب کنید؛ iOS استوک IPA بدون امضا را مستقیم نصب نمی‌کند."
            )
            bullet(
                icon: "clock.fill",
                tint: HTheme.warn,
                text: "با Apple ID رایگان، اپ و افزونهٔ ویجت هر ۷ روز منقضی می‌شوند و باید دوباره امضا شوند."
            )
            bullet(
                icon: "puzzlepiece.extension.fill",
                tint: HTheme.accent,
                text: "افزونهٔ HellgramLiveIslandExtension.appex باید همراه اپ دوباره امضا شود؛ اگر ابزار سایدلود افزونه را امضا نکند، Dynamic Island و صفحهٔ قفل ظاهر نمی‌شود."
            )
            bullet(
                icon: "antenna.radiowaves.left.and.right",
                tint: HTheme.textSecondary,
                text: "آپدیت از راه دور Live Activity (APNs) و تونل Network Extension نیازمند حساب Developer پولی هستند."
            )
        }
        .hellgramCard()
    }

    // MARK: - About

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("درباره", subtitle: "Hellgram Companion 1.0.0")
            Text("اپ مستقل SwiftUI برای Hellboy TV، لایو آیلند فارسی و ابزارهای همراه Hellgram. فهرست کانال‌ها از دادهٔ عمومی iptv-org (فارسی/ایران) و پایگاه‌دادهٔ Helboy TV / Suni TV (MIT) ساخته شده و داخل بستهٔ اپ است؛ هیچ کلید خصوصی یا اطلاعات شخصی در اپ قرار ندارد.")
                .font(.system(size: 12))
                .foregroundColor(HTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12))
                    .foregroundColor(HTheme.ok)
                Text("بدون ردیابی • بدون تبلیغات • بدون کلید hard-code")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(HTheme.textSecondary)
            }
        }
        .hellgramCard()
    }

    private func bullet(icon: String, tint: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(tint)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12.5))
                .foregroundColor(HTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
