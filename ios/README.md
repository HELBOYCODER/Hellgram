# Hellgram Companion (iOS) — Hellboy TV + لایو آیلند فارسی

اپ مستقل SwiftUI برای iOS 16.2+ که سه بخش دارد:

| تب | کار |
|---|---|
| **Hellboy TV** | فهرست کانال‌های فارسی/ایرانی (۲۰۹ کانال از دادهٔ عمومی iptv-org و Helboy TV / Suni TV)، فیلتر دسته‌بندی، جستجوی فارسی (نرمال‌سازی ی/ک و نیم‌فاصله) و پخش HLS با `AVPlayer` و کنترل‌های فارسی |
| **لایو آیلند** | شروع / به‌روزرسانی / پایان یک Live Activity واقعی `ActivityKit` با نمای Dynamic Island راست‌به‌چپ (حالت‌های Hellboy TV، وضعیت اتصال، تبدیل ویس) + پیش‌نمایش داخل اپ |
| **ابزارها** | رابط STT با ذخیرهٔ امن کلید API در iOS Keychain (بدون هیچ کلید hard-code) + توضیح صریح محدودیت‌های تونل و سایدلود |

ساختار پروژه با **XcodeGen** (`project.yml`) ساخته می‌شود و یک workflow آماده در
`.github/workflows/ios-companion-ipa.yml` روی runner مک `macos-15-intel` (همان macOS 15 با Xcode 16.4) بیلد بدون امضا و بسته‌بندی `.ipa` را انجام می‌دهد.

## ساختار

```
ios/
├── project.yml                          # XcodeGen — دو target: اپ + افزونهٔ ActivityKit
├── HellgramCompanion/                   # اپ SwiftUI
│   ├── HellgramCompanionApp.swift
│   ├── Theme.swift
│   ├── Info.plist                       # NSSupportsLiveActivities, UIBackgroundModes=audio, ...
│   ├── Models/
│   │   ├── HelboyChannel.swift          # مدل کانال (هم‌راستا با HelboyModels.kt اندروید)
│   │   ├── ChannelStore.swift           # بارگذاری JSON، فیلتر و جستجو
│   │   ├── PlayerViewModel.swift        # AVPlayer + retry/backoff سقف‌دار (بدون حلقهٔ بی‌نهایت)
│   │   ├── LiveIslandController.swift   # Activity.request / update / end
│   │   └── KeychainStore.swift          # ذخیرهٔ کلید API در Keychain
│   ├── Views/                           # HellboyTV, Player, LiveIsland, Tools, Root
│   └── Resources/
│       ├── HelboyChannels.json          # فهرست کانال‌ها (HLS عمومی، بدون کلید خصوصی)
│       └── fa.lproj/Localizable.strings
├── HellgramLiveIslandExtension/         # WidgetKit / ActivityKit Extension
│   ├── HellgramLiveIslandWidget.swift   # expanded (leading/trailing/center/bottom)، compact، minimal، Lock Screen
│   └── Info.plist                       # NSExtensionPointIdentifier = com.apple.widgetkit-extension
└── Shared/
    ├── HellgramActivityAttributes.swift # ActivityAttributes + ContentState مشترک هر دو target
    ├── IslandTone+Color.swift
    └── Color+Hex.swift
```

شناسه‌ها: `ir.kalaqertas.hellgram` (اپ) و `ir.kalaqertas.hellgram.liveisland` (افزونه، داخل `PlugIns/`).
هیچ App Group استفاده نمی‌شود؛ وضعیت لایو آیلند کامل داخل `ContentState` است تا سایدلود ساده بماند.

## بیلد محلی (macOS + Xcode 15/16)

```bash
brew install xcodegen          # اگر نصب نیست
cd ios
xcodegen generate
open HellgramCompanion.xcodeproj
```

بیلد بدون امضا از خط فرمان:

```bash
cd ios
xcodegen generate
xcodebuild \
  -project HellgramCompanion.xcodeproj \
  -scheme HellgramCompanion \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build
```

## بیلد در GitHub Actions

Workflow: `.github/workflows/ios-companion-ipa.yml`

- Triggers: `pull_request` به مقصد `main` (مسیرهای `ios/**` و خود workflow)، `push` فقط روی `main`، و `workflow_dispatch` برای اجرای دستی روی هر برنچ. این تنظیم برای هر تغییر فقط یک اجرا می‌سازد و اجرای تکراری `push` و `pull_request` روی یک کامیت نمی‌سازد.
- Runner: `macos-15-intel` (macOS 15 اینتل با Xcode 16.4؛ خروجی برنامه هم arm64 است چون برای `generic/platform=iOS` بیلد می‌شود). ابتدا `macos-15` (arm64) تنظیم بود، اما به‌خاطر کمبود ظرفیت runnerهای arm64 گیت‌هاب، job بعد از حدود ۱۵ دقیقه با پیام «The job was not acquired by Runner of type hosted even after multiple attempts» لغو شد؛ روی `macos-15-intel` بلافاصله اجرا و سبز شد.
- مراحل: نصب `xcodegen` (اگر لازم باشد) → `xcodegen generate` → `xcodebuild` برای `generic/platform=iOS` Release با `CODE_SIGNING_ALLOWED=NO` → بررسی وجود `HellgramCompanion.app` و `HellgramCompanion.app/PlugIns/HellgramLiveIslandExtension.appex` → ساخت `Payload/` و `zip -qry HellgramCompanion-unsigned.ipa` → آپلود به‌عنوان artifact گیت‌هاب.

خروجی artifact: **`HellgramCompanion-unsigned-ipa`** (فایل `HellgramCompanion-unsigned.ipa`).

## نصب روی iPhone (فایل unsigned)

> **مهم:** فایل `.ipa` بدون امضا روی iOS استوک **مستقیم نصب نمی‌شود**. باید آن را با یک ابزار سایدلود که با Apple ID خودتان امضا می‌کند نصب کنید.

### AltStore / SideStore
1. AltServer (ویندوز/مک) یا SideStore را طبق راهنمای رسمی روی دستگاه راه‌اندازی کنید (SideStore به StosVPN یا روش جفت‌سازی نیاز دارد).
2. فایل `HellgramCompanion-unsigned.ipa` را در Files / iCloud Drive دستگاه قرار دهید یا لینک artifact را در AltStore باز کنید.
3. در AltStore روی `+` بزنید و فایل IPA را انتخاب کنید. AltStore کل بسته — هم اپ و هم افزونهٔ `PlugIns/HellgramLiveIslandExtension.appex` — را با شناسه و Apple ID شما دوباره امضا می‌کند.
4. بعد از نصب، اپ را یک بار باز کنید تا Live Activity مجاز شود؛ در iOS: **Settings → Hellgram → Live Activities** باید روشن باشد.

### Sideloadly
1. Sideloadly را روی مک/ویندوز نصب کنید، IPA را بکشید داخل پنجره، Apple ID خود را وارد کنید.
2. مطمئن شوید گزینهٔ re-sign افزونه‌ها (پیش‌فرض) خاموش نشده باشد؛ در غیر این صورت Dynamic Island کار نمی‌کند.
3. نصب و Trust کردن پروفایل Developer در Settings → General → VPN & Device Management.

### TrollStore (محدود)
TrollStore فقط روی iOS 14.0–16.6.1، 16.7 RC و 17.0 کار می‌کند و دیگر به‌روزرسانی نمی‌شود. Widget Extensionها روی TrollStore ممکن است به‌خاطر sandbox کار نکنند (issue #873). روی iOS 17.0.1+ گزینه نیست.

## محدودیت‌های واقعی (صریح)

1. **اپ بدون امضا نصب نمی‌شود.** IPA خروجی فقط بستهٔ خام برای امضای مجدد است.
2. **Apple ID رایگان = ۷ روز.** پروفایل اپ و افزونهٔ ویجت هر ۷ روز منقضی می‌شود و باید دوباره امضا شود (سقف App ID/دستگاه هم محدود است).
3. **افزونهٔ ویجت امضای جدا دارد.** `HellgramLiveIslandExtension.appex` باید همراه اپ دوباره امضا شود. با Apple ID رایگان، Bundle ID فرزند ساخته می‌شود و باید سهمیهٔ App ID کافی باشد. اگر ابزار سایدلود افزونه را حذف یا امضا نکند، Live Activity/Dynamic Island ظاهر نمی‌شود.
4. **Dynamic Island سخت‌افزاری** فقط روی iPhoneهای دارای جزیره (iPhone 14 Pro/Pro Max، iPhone 15/16/17 Pro و مدل‌های دارای جزیره) نمایش داده می‌شود؛ روی بقیه فقط Lock Screen و StandBy.
5. **آپدیت از راه دور لایو آیلند** (APNs push نوع `liveactivity`) نیازمند حساب Apple Developer پولی و Push Notifications capability است. در این اپ همهٔ به‌روزرسانی‌ها **محلی** و تا وقتی اپ باز/فعال است انجام می‌شوند (`Activity.update`).
6. **لایو اکتیویتی طول عمر محدود دارد:** حداکثر حدود ۸ ساعت فعال و تا حدود ۱۲ ساعت روی صفحهٔ قفل می‌ماند (ActivityKit).
7. **تونل Hell Tunnel روی iOS در دسترس نیست.** تونل سیستمی VPN نیازمند `NEPacketTunnelProvider` و entitlement `com.apple.developer.networking.networkextension` است که فقط با Apple Developer Program پولی قابل امضا است. در نتیجه حالت «وضعیت اتصال» در لایو آیلند فقط نمایش دستی وضعیت است، نه اتصال VPN واقعی.
8. **App Group استفاده نمی‌شود** تا سایدلود ساده بماند؛ پس اگر بعداً ویجت Home Screen اضافه شود یا دادهٔ مشترک لازم شود، باید App Group تنظیم و هنگام سایدلود بازنویسی شود.
9. **STT:** این نسخه فقط رابط + ذخیرهٔ امن کلید در Keychain است. هیچ کلید Google یا سرویس دیگری در اپ hard-code نشده و هیچ فایل صوتی ارسال نمی‌شود. ارسال واقعی ویس در نسخهٔ بعدی اضافه می‌شود.
10. **کانال‌ها:** فهرست ۲۰۹ کانال HLS فارسی/ایرانی از دادهٔ عمومی iptv-org (`languages/fas` + `countries/ir`) و پایگاه‌دادهٔ Helboy TV / Suni TV (MIT) داخل `HelboyChannels.json` است. کانال‌های DASH (`.mpd`) و YouTube-only حذف شده‌اند چون `AVPlayer` آن‌ها را پخش نمی‌کند. برخی آدرس‌ها ممکن است از ایران یا خارج ایران در دسترس نباشند یا موقتاً خراب باشند؛ خطای پخش با حداکثر ۵ تلاش نمایی (۱، ۲، ۴، ۸، ۱۶ ثانیه) و سپس صفحهٔ خطای نهایی + دکمهٔ «تلاش مجدد» مدیریت می‌شود.
11. **ATS:** فقط `NSAllowsArbitraryLoadsForMedia = true` تنظیم شده (برای استریم‌های HTTP عمومی پلیر)؛ دور زدن سراسری TLS انجام نشده و پروب/WebView ناامن وجود ندارد.
12. **لوگوها:** بعضی لوگوها SVG هستند و `AsyncImage` آن‌ها را نشان نمی‌دهد؛ در این حالت حروف اول نام کانال نمایش داده می‌شود.

## نکات پیاده‌سازی

- **جهت فارسی:** کل UI با `.environment(\.layoutDirection, .rightToLeft)` و `.environment(\.locale, Locale(identifier: "fa_IR"))` اجرا می‌شود؛ رشته‌ها در `fa.lproj/Localizable.strings` هستند و در کد fallback فارسی دارند.
- **بدون حلقهٔ reconnect:** `PlayerViewModel` حداکثر ۵ تلاش با backoff نمایی انجام می‌دهد؛ شمارندهٔ خطا فقط بعد از ۱۰ ثانیه پخش پایدار صفر می‌شود و در پایان، وضعیت نهایی `failed` با دکمه‌های «تلاش مجدد» و «بستن» نشان داده می‌شود.
- **صدا در پس‌زمینه:** `AVAudioSession` با دستهٔ `.playback` و `UIBackgroundModes = [audio]`.
- **مدل کانال:** هم‌راستا با `HelboyModels.kt` (id، name، country، logo، streams، دسته‌بندی، زبان) — بدون هیچ credential.
