import Foundation

/// External Hellboy links shown inside the app.
///
/// `officialTelegramChannelURL` points to the official Hellgram / Hellboy TV Telegram
/// **channel** (`t.me/hell_coder`). When set, `TelegramChannelCTA` shows itself.
public enum AppLinks {
    public static let officialTelegramChannelURL: URL? = URL(string: "https://t.me/hell_coder")

    /// Repository of the Hellboy TV / Hellgram project.
    public static let sourceRepositoryURL = URL(string: "https://github.com/HELBOYCODER/Hellgram")
}
