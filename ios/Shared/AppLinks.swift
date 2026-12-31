import Foundation

/// External Hellboy links shown inside the app.
///
/// `officialTelegramChannelURL` stays `nil` until a verified official Telegram **channel**
/// handle is supplied: no channel URL exists in the repository (the only Telegram link in
/// HELBOYCODER/Hellgram is `https://t.me/HellboyBot`, referenced by
/// `src/kotlin/ui/settings/InuSettingsActivity.kt` as a bot, not a channel), so nothing is
/// guessed here. While it is `nil`, `TelegramChannelCTA` hides itself.
public enum AppLinks {
    public static let officialTelegramChannelURL: URL? = URL(string: "https://t.me/hell_coder")

    /// Repository of the Hellboy TV / Hellgram project.
    public static let sourceRepositoryURL = URL(string: "https://github.com/HELBOYCODER/Hellgram")
}
