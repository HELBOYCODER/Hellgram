import Foundation

struct HelboyChannel: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let country: String
    let logo: String?
    let category: String
    let languages: [String]
    let streams: [String]

    /// First stream that AVPlayer can open (HLS .m3u8 over https/http).
    var playableURL: URL? {
        for stream in streams {
            guard let url = URL(string: stream),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "https" || scheme == "http" else { continue }
            return url
        }
        return nil
    }

    var flag: String {
        let code = country.uppercased()
        guard code.count == 2 else { return "" }
        var out = ""
        for scalar in code.unicodeScalars {
            let value = scalar.value
            guard value >= 65, value <= 90,
                  let regional = UnicodeScalar(0x1F1E6 + (value - 65)) else { continue }
            out.unicodeScalars.append(regional)
        }
        return out
    }
}

struct HelboyDatabase: Codable {
    let updated: String?
    let source: String?
    let channels: [HelboyChannel]
}

enum HelboyCategory {
    /// Persian labels for the iptv-org / Helboy TV category slugs.
    static let labels: [String: String] = [
        "all": "همه",
        "news": "خبری",
        "movies": "فیلم",
        "series": "سریال",
        "entertainment": "سرگرمی",
        "music": "موسیقی",
        "sports": "ورزشی",
        "kids": "کودک",
        "animation": "انیمیشن",
        "documentary": "مستند",
        "religious": "مذهبی",
        "family": "خانواده",
        "culture": "فرهنگ",
        "education": "آموزشی",
        "general": "عمومی",
        "classic": "کلاسیک",
        "comedy": "کمدی",
        "business": "اقتصادی",
        "cooking": "آشپزی",
        "lifestyle": "سبک زندگی",
        "auto": "خودرو",
        "outdoor": "طبیعت",
        "legislative": "پارلمانی"
    ]

    static let displayOrder: [String] = [
        "news", "movies", "series", "entertainment", "music", "sports", "kids",
        "documentary", "religious", "family", "culture", "education", "classic",
        "comedy", "business", "general"
    ]

    static func label(_ slug: String) -> String {
        labels[slug] ?? "عمومی"
    }
}
