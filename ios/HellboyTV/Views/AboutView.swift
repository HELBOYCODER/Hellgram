import SwiftUI

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HellboyTheme.Spacing.md + 2) {
                header
                TelegramChannelCTA()
                voiceCard
                tunnelCard
                sideloadCard
                aboutCard
            }
            .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
            .padding(.top, HellboyTheme.Spacing.sm)
            .padding(.bottom, 104)
        }
        .background(HellboyTheme.background.ignoresSafeArea())
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: HellboyTheme.Spacing.md) {
            HellboyMark(size: HellboyTheme.Size.headerIcon, symbol: "info.circle.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n("about.header.title", "درباره و راهنمای Hellgram"))
                    .font(HellboyTheme.Typography.xl)
                    .foregroundColor(HellboyTheme.textPrimary)
                Text(L10n("about.header.subtitle", "کانال رسمی • وضعیت تونل • نصب و سایدلود"))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Native voice transcription & translation

    private var voiceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                L10n("about.voice.title", "تبدیل گفتار به متن و ترجمه"),
                subtitle: L10n("about.voice.subtitle", "بدون کلید API، داخل خود تلگرام")
            )
            bullet(
                icon: "waveform",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "about.voice.b1",
                    "تلگرام ۱۳.۵.۰ رونویسی صوتی (با پشتیبانی بهتر از فارسی) و ترجمهٔ متن، زیرنویس و پیام صوتی را رایگان و روی خود دستگاه انجام می‌دهد."
                )
            )
            bullet(
                icon: "lock.shield.fill",
                tint: HellboyTheme.success,
                text: L10n(
                    "about.voice.b2",
                    "هیچ سرویس یا کلید STT جداگانه‌ای در Hellgram نیست؛ در این نسخه هیچ صدا یا کلیدی از اپ به بیرون فرستاده نمی‌شود."
                )
            )
        }
        .hellboyCard()
    }

    // MARK: - Tunnel reality check

    private var tunnelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                L10n("about.tunnel.title", "تونل Hell Tunnel روی iOS"),
                subtitle: L10n("about.tunnel.subtitle", "وضعیت صریح و واقعی")
            )
            bullet(
                icon: "xmark.octagon.fill",
                tint: HellboyTheme.danger,
                text: L10n(
                    "about.tunnel.b1",
                    "تونل سیستمی VPN در iOS به افزونهٔ Network Extension و entitlement اختصاصی com.apple.developer.networking.networkextension نیاز دارد که فقط با Apple Developer Program پولی قابل امضا است."
                )
            )
            bullet(
                icon: "iphone",
                tint: HellboyTheme.warning,
                text: L10n(
                    "about.tunnel.b2",
                    "با Apple ID رایگان یا IPA بدون امضا، تونل واقعی سیستم‌عامل در این اپ فعال نیست؛ بنابراین وضعیت «تونل» در لایو آیلند فعلاً نمایشی/دستی است."
                )
            )
            bullet(
                icon: "dot.radiowaves.left.and.right",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "about.tunnel.b3",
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
                L10n("about.sideload.title", "نصب و محدودیت‌های نسخهٔ بدون امضا"),
                subtitle: L10n("about.sideload.subtitle", "قبل از نصب بخوانید")
            )
            bullet(
                icon: "square.and.arrow.down.fill",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "about.sideload.b1",
                    "فایل Hellgram-unsigned.ipa را با AltStore، SideStore یا Sideloadly امضا و نصب کنید؛ iOS استوک IPA بدون امضا را مستقیم نصب نمی‌کند."
                )
            )
            bullet(
                icon: "clock.fill",
                tint: HellboyTheme.warning,
                text: L10n(
                    "about.sideload.b2",
                    "با Apple ID رایگان، اپ و افزونهٔ ویجت هر ۷ روز منقضی می‌شوند و باید دوباره امضا شوند."
                )
            )
            bullet(
                icon: "puzzlepiece.extension.fill",
                tint: HellboyTheme.accentText,
                text: L10n(
                    "about.sideload.b3",
                    "افزونهٔ HellboyLiveIslandExtension.appex باید همراه اپ دوباره امضا شود؛ اگر ابزار سایدلود افزونه را امضا نکند، Dynamic Island و صفحهٔ قفل ظاهر نمی‌شود."
                )
            )
            bullet(
                icon: "antenna.radiowaves.left.and.right",
                tint: HellboyTheme.textSecondary,
                text: L10n(
                    "about.sideload.b4",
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
                L10n("about.about.title", "درباره"),
                subtitle: L10n("about.about.subtitle", "Hellgram 1.0.0")
            )
            Text(L10n(
                "about.about.body",
                "اپ مستقل SwiftUI برای Hellgram با بخش تلویزیون Hellboy TV، لایو آیلند فارسی و راهنمای همراه. فهرست کانال‌ها از دادهٔ عمومی iptv-org (فارسی/ایران) و پایگاه‌دادهٔ Helboy TV / Suni TV (MIT) ساخته شده و داخل بستهٔ اپ است؛ هیچ کلید خصوصی یا اطلاعات شخصی در اپ قرار ندارد."
            ))
                .font(HellboyTheme.Typography.sm)
                .foregroundColor(HellboyTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12))
                    .foregroundColor(HellboyTheme.success)
                Text(L10n("about.about.tagline", "بدون ردیابی • بدون تبلیغات • بدون کلید API"))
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
