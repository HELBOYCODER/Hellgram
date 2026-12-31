import Foundation

/// Shared localization helper. Compiled into both the app and the Live Island extension;
/// each target bundles `Shared/Resources/fa.lproj/Localizable.strings`.
/// Every user-visible string in the app and the widget goes through this helper so the
/// Persian base localization is the single source of copy.
public func L10n(_ key: String, _ fallback: String) -> String {
    Bundle.main.localizedString(forKey: key, value: fallback, table: "Localizable")
}
