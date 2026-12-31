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
        case .custom: return L10n("provider.custom", "سرویس سازگار (سفارشی)")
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
            VStack(alignment: .leading, spacing: HellboyTheme.Spacing.md + 2) {
                header
                TelegramChannelCTA()
                sttCard
                tunnelCard
                sideloadCard
                aboutCard
            }
            .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
            .padding(.top, HellboyTheme.Spacing.sm)
            .padding(.bottom, 104)
        }
        .background(HellboyTheme.background.ignoresSafeArea())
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
        HStack(spacing: HellboyTheme.Spacing.md) {
            HellboyMark(size: HellboyTheme.Size.headerIcon, symbol: "wrench.and.screwdriver.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n("tools.header.title", "ابزارها و وضعیت واقعی"))
                    .font(HellboyTheme.Typography.xl)
                    .foregroundColor(HellboyTheme.textPrimary)
                Text(L10n("tools.header.subtitle", "تبدیل گفتار با کلید خودتان • تونل • سایدلود"))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - STT

    private var sttCard: some View {
        VStack(alignment: .leading, spacing: HellboyTheme.Spacing.md) {
            SectionTitle(
                L10n("tools.stt.title", "تبدیل گفتار به متن (STT)"),
                subtitle: L10n("tools.stt.subtitle", "کلید API شما فقط در Keychain دستگاه ذخیره می‌شود؛ هیچ کلیدی در کد اپ نیست.")
            )

            VStack(alignment: .leading, spacing: HellboyTheme.Spacing.sm) {
                Text(L10n("tools.provider", "سرویس‌دهنده"))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                HStack(spacing: HellboyTheme.Spacing.sm) {
                    ForEach(STTProvider.allCases) { item in
                        let active = provider == item
                        Button {
                            providerRaw = item.rawValue
                        } label: {
                            Text(item.title)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundColor(active ? HellboyTheme.onAccent : HellboyTheme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .padding(.horizontal, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                                        .fill(active
                                            ? AnyShapeStyle(HellboyTheme.crimsonGradient)
                                            : AnyShapeStyle(HellboyTheme.surfaceHigh))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                                        .stroke(active ? HellboyTheme.ember.opacity(0.55) : HellboyTheme.border, lineWidth: 1)
                                )
                                .shadow(color: active ? HellboyTheme.accent.opacity(0.45) : .clear, radius: 8, x: 0, y: 0)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(active ? [.isSelected] : [])
                    }
                }
            }

            inputField(label: L10n("tools.endpoint", "آدرس Endpoint"), placeholder: "https://…/audio/transcriptions", text: $endpoint)
            inputField(label: L10n("tools.model", "نام مدل"), placeholder: provider.defaultModel, text: $modelName)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(L10n("tools.apikey", "کلید API"))
                        .font(HellboyTheme.Typography.sm)
                        .foregroundColor(HellboyTheme.textSecondary)
                    Spacer()
                    Text(hasStoredKey
                        ? L10n("tools.apikey.stored", "ذخیره‌شده در Keychain ✓")
                        : L10n("tools.apikey.notStored", "ذخیره نشده"))
                        .font(HellboyTheme.Typography.xs.weight(.semibold))
                        .foregroundColor(hasStoredKey ? HellboyTheme.success : HellboyTheme.textDim)
                }
                HStack(spacing: HellboyTheme.Spacing.sm) {
                    Group {
                        if showKey {
                            TextField(L10n("tools.apikey.placeholder", "کلید API (هرگز در کد ذخیره نمی‌شود)"), text: $apiKeyInput)
                        } else {
                            SecureField(L10n("tools.apikey.placeholder", "کلید API (هرگز در کد ذخیره نمی‌شود)"), text: $apiKeyInput)
                        }
                    }
                    .font(.system(size: 13))
                    .foregroundColor(HellboyTheme.textPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .padding(.horizontal, HellboyTheme.Spacing.md)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                            .fill(HellboyTheme.surfaceHigh)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                            .stroke(HellboyTheme.borderInput, lineWidth: 1)
                    )

                    Button {
                        showKey.toggle()
                    } label: {
                        Image(systemName: showKey ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(HellboyTheme.accentText)
                            .frame(width: 40, height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                                    .fill(HellboyTheme.surfaceHigh)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                                    .stroke(HellboyTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showKey
                        ? L10n("tools.apikey.hide", "پنهان کردن کلید")
                        : L10n("tools.apikey.show", "نمایش کلید"))
                }
            }

            if let message = statusMessage {
                HStack(alignment: .top, spacing: HellboyTheme.Spacing.sm) {
                    Image(systemName: statusIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(statusIsError ? HellboyTheme.warning : HellboyTheme.success)
                    Text(message)
                        .font(HellboyTheme.Typography.sm)
                        .foregroundColor(statusIsError ? HellboyTheme.warning : HellboyTheme.success)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 10) {
                Button {
                    saveKey()
                } label: {
                    Label(L10n("tools.save", "ذخیره در Keychain"), systemImage: "key.fill")
                }
                .buttonStyle(PillButtonStyle(color: HellboyTheme.accent))

                Button {
                    deleteKey()
                } label: {
                    Label(L10n("tools.delete", "حذف کلید"), systemImage: "trash")
                }
                .buttonStyle(PillButtonStyle(color: HellboyTheme.danger, filled: false))
                .disabled(!hasStoredKey)
                .opacity(hasStoredKey ? 1 : 0.45)
            }

            InfoNote(
                icon: "clock.badge.exclamationmark",
                text: L10n(
                    "tools.stt.note",
                    "وضعیت این نسخه: رابط STT و ذخیرهٔ امن کلید آماده است، اما ارسال فایل صوتی هنوز فعال نشده و دکمهٔ «رونویسی» در نسخهٔ بعدی اضافه می‌شود. در این بیلد هیچ داده‌ای به بیرون ارسال نمی‌شود."
                ),
                tint: HellboyTheme.textSecondary
            )
        }
        .hellboyCard()
    }

    private func inputField(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(HellboyTheme.Typography.sm)
                .foregroundColor(HellboyTheme.textSecondary)
            TextField(placeholder, text: text)
                .font(.system(size: 13))
                .foregroundColor(HellboyTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .padding(.horizontal, HellboyTheme.Spacing.md)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                        .fill(HellboyTheme.surfaceHigh)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                        .stroke(HellboyTheme.borderInput, lineWidth: 1)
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
            statusMessage = L10n("tools.status.enterKey", "ابتدا کلید API را وارد کنید.")
            return
        }
        if KeychainStore.save(trimmed, account: provider.accountKey) {
            apiKeyInput = ""
            hasStoredKey = true
            statusIsError = false
            statusMessage = String(
                format: L10n("tools.status.saved", "کلید برای «%@» در Keychain این دستگاه ذخیره شد."),
                provider.title
            )
        } else {
            statusIsError = true
            statusMessage = L10n("tools.status.saveFailed", "ذخیره در Keychain ناموفق بود.")
        }
    }

    private func deleteKey() {
        let removed = KeychainStore.delete(account: provider.accountKey)
        apiKeyInput = ""
        refreshKeyState()
        statusIsError = !removed
        statusMessage = removed
            ? L10n("tools.status.deleted", "کلید از Keychain حذف شد.")
            : L10n("tools.status.deleteFailed", "حذف کلید ناموفق بود.")
    }

    // MARK: - Tunnel reality check

    private var tunnelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                L10n("tools.tunnel.title", "تونل Hell Tunnel روی iOS"),
                subtitle: L10n("tools.tunnel.subtitle", "وضعیت صریح و واقعی")
            )
            bullet(
                icon: "xmark.octagon.fill",
                tint: HellboyTheme.danger,
                text: L10n(
                    "tools.tunnel.b1",
                    "تونل سیستمی VPN در iOS به افزونهٔ Network Extension و entitlement اختصاصی com.apple.developer.networking.networkextension نیاز دارد که فقط با Apple Developer Program پولی قابل امضا است."
                )
            )
            bullet(
                icon: "iphone",
                tint: HellboyTheme.warning,
                text: L10n(
                    "tools.tunnel.b2",
                    "با Apple ID رایگان یا IPA بدون امضا، تونل واقعی سیستم‌عامل در این اپ فعال نیست؛ بنابراین وضعیت «تونل» در لایو آیلند فعلاً نمایشی/دستی است."
                )
            )
            bullet(
                icon: "dot.radiowaves.left.and.right",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "tools.tunnel.b3",
                    "پخش Hellboy TV مستقیماً با AVPlayer انجام می‌شود؛ برای شبکه‌های فیلترشده اگر استریم باز نشد، از خطای اپ یا شبکهٔ دیگری استفاده کنید."
                )
            )
        }
        .hellboyCard()
    }

    // MARK: - Sideload notes

    private var sideloadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                L10n("tools.sideload.title", "نصب و محدودیت‌های نسخهٔ بدون امضا"),
                subtitle: L10n("tools.sideload.subtitle", "قبل از نصب بخوانید")
            )
            bullet(
                icon: "square.and.arrow.down.fill",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "tools.sideload.b1",
                    "فایل Hellgram-unsigned.ipa را با AltStore، SideStore یا Sideloadly امضا و نصب کنید؛ iOS استوک IPA بدون امضا را مستقیم نصب نمی‌کند."
                )
            )
            bullet(
                icon: "clock.fill",
                tint: HellboyTheme.warning,
                text: L10n(
                    "tools.sideload.b2",
                    "با Apple ID رایگان، اپ و افزونهٔ ویجت هر ۷ روز منقضی می‌شوند و باید دوباره امضا شوند."
                )
            )
            bullet(
                icon: "puzzlepiece.extension.fill",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "tools.sideload.b3",
                    "افزونهٔ HellboyLiveIslandExtension.appex باید همراه اپ دوباره امضا شود؛ اگر ابزار سایدلود افزونه را امضا نکند، Dynamic Island و صفحهٔ قفل ظاهر نمی‌شود."
                )
            )
            bullet(
                icon: "antenna.radiowaves.left.and.right",
                tint: HellboyTheme.textSecondary,
                text: L10n(
                    "tools.sideload.b4",
                    "آپدیت از راه دور Live Activity (APNs) و تونل Network Extension نیازمند حساب Developer پولی هستند."
                )
            )
        }
        .hellboyCard()
    }

    // MARK: - About

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: HellboyTheme.Spacing.sm) {
            SectionTitle(
                L10n("tools.about.title", "درباره"),
                subtitle: L10n("tools.about.subtitle", "Hellgram 1.0.0")
            )
            Text(L10n(
                "tools.about.body",
                "اپ مستقل SwiftUI برای Hellgram با بخش تلویزیون Hellboy TV، لایو آیلند فارسی و ابزارهای همراه. فهرست کانال‌ها از دادهٔ عمومی iptv-org (فارسی/ایران) و پایگاه‌دادهٔ Helboy TV / Suni TV (MIT) ساخته شده و داخل بستهٔ اپ است؛ هیچ کلید خصوصی یا اطلاعات شخصی در اپ قرار ندارد."
            ))
                .font(HellboyTheme.Typography.sm)
                .foregroundColor(HellboyTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12))
                    .foregroundColor(HellboyTheme.success)
                Text(L10n("tools.about.tagline", "بدون ردیابی • بدون تبلیغات • بدون کلید hard-code"))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(HellboyTheme.textSecondary)
            }
        }
        .hellboyCard()
    }

    private func bullet(icon: String, tint: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(tint)
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12.5))
                .foregroundColor(HellboyTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
