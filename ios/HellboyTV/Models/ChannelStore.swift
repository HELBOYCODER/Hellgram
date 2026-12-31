import Combine
import Foundation

final class ChannelStore: ObservableObject {
    @Published private(set) var channels: [HelboyChannel] = []
    @Published private(set) var loadError: String?
    @Published var query: String = ""
    @Published var selectedCategory: String = "all"

    init() {
        load()
    }

    func load() {
        guard let url = Bundle.main.url(forResource: "HelboyChannels", withExtension: "json") else {
            loadError = L10n("store.error.missingFile", "فایل فهرست کانال‌ها در بستهٔ اپ پیدا نشد.")
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let database = try JSONDecoder().decode(HelboyDatabase.self, from: data)
            channels = database.channels.filter { $0.playableURL != nil }
            loadError = channels.isEmpty
                ? L10n("store.error.empty", "هیچ کانال قابل‌پخشی در فهرست نیست.")
                : nil
        } catch {
            loadError = String(
                format: L10n("store.error.decode", "خواندن فهرست کانال‌ها ناموفق بود: %@"),
                error.localizedDescription
            )
        }
    }

    struct CategoryChip: Identifiable {
        let id: String
        let title: String
        let count: Int
    }

    var categoryChips: [CategoryChip] {
        let grouped = Dictionary(grouping: channels, by: { $0.category })
        var result: [CategoryChip] = [
            CategoryChip(id: "all", title: L10n("category.all", "همه"), count: channels.count)
        ]
        for slug in HelboyCategory.displayOrder {
            guard let list = grouped[slug], !list.isEmpty else { continue }
            result.append(CategoryChip(id: slug, title: HelboyCategory.label(slug), count: list.count))
        }
        return result
    }

    var filtered: [HelboyChannel] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedQuery = ChannelStore.normalize(trimmed)
        return channels.filter { channel in
            if selectedCategory != "all" && channel.category != selectedCategory {
                return false
            }
            if normalizedQuery.isEmpty { return true }
            if ChannelStore.normalize(channel.name).contains(normalizedQuery) { return true }
            return ChannelStore.normalize(HelboyCategory.label(channel.category)).contains(normalizedQuery)
        }
    }

    /// Folds Arabic/Persian letter variants and half-spaces so Persian search works as expected.
    static func normalize(_ text: String) -> String {
        var value = text.lowercased()
        value = value.replacingOccurrences(of: "ي", with: "ی")
        value = value.replacingOccurrences(of: "ك", with: "ک")
        value = value.replacingOccurrences(of: "ة", with: "ه")
        value = value.replacingOccurrences(of: "\u{200c}", with: "")
        value = value.replacingOccurrences(of: "\u{200f}", with: "")
        value = value.replacingOccurrences(of: "\u{200e}", with: "")
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
