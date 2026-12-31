# Hellboy TV — Component Specs

Single theme source: `ios/Shared/HellboyTheme.swift` (mirrors `ios/design/tokens.json`).
Every screen — Channels list, category chips, channel cards, player overlay, Live Island
preview/editor, Tools/STT, Lock Screen card and the Persian Dynamic Island — reads colors,
radii, spacing, typography and glow from `HellboyTheme`. No raw hex in views.

## Roles

| Role | Token | Hex | Use |
| --- | --- | --- | --- |
| Obsidian background | `bg` | `#09090B` | Root canvas, scroll backgrounds |
| Elevated obsidian | `bg-elevated` | `#110D10` | Tab bar, sheets, island/Lock Screen background |
| Smoked glass surface | `surface` | `#171316` | Cards, channel rows, search field |
| Raised surface | `surface-high` | `#1F181C` | Inputs, secondary chips, logo wells |
| Ember hairline | `border` | `#2A1A1D` | 1pt card/chip stroke |
| Ember hairline strong | `border-strong` | `#3A2226` | Pressed/featured card stroke |
| Input boundary | `border-input` | `#9F5563` | TextField/SecureField stroke (3.46:1 UI contrast) |
| Text primary | `text` | `#F8FAFC` | Titles, channel name |
| Text muted | `text-muted` | `#A1A1AA` | Body, subtitles |
| Text dim | `text-dim` | `#8B8B96` | Meta labels, inactive tabs (5.46:1 on surface) |
| Hellboy crimson | `accent` | `#E11D48` | Active pill fill, glow, live dot, scrubber |
| Deep crimson | `accent-deep` | `#C8102E` | Gradient end, pressed fill |
| Crimson text | `accent-text` | `#FB7185` | Small accent text on dark (7.39:1) |
| Ember highlight | `ember` | `#F97316` | Flame mark, live glow, hover highlight |
| On accent | `on-accent` | `#FFFFFF` | Label on filled crimson (4.70:1) |
| Danger | `danger` | `#F87171` | Stop/end, errors |
| Success | `success` | `#4ADE80` | Connected / saved states |
| Warning | `warning` | `#FBBF24` | Reconnecting, cautions |

## Components

### HellboyMark (brand tile + flame badge)
- variants: `tile` 42×42 (header), `flame` 18pt (inline), `glow` (player/island)
- tokens: gradient `accent → ember`, radius `lg`, glow `HellboyTheme.Glow.crimson`
- a11y: decorative (`accessibilityHidden(true)`); title text carries the name.

### CategoryChip
- states: default (`surface` fill + `border` stroke, `text-muted` label), active (`accent → accent-deep` gradient fill, `on-accent` label, `Glow.crimson` shadow)
- size: height 34, horizontal padding 12, radius pill, caption 13/600
- a11y: real `Button`, `accessibilityAddTraits(.isSelected)` on active.

### ChannelCard (ChannelRow)
- surface `surface`, radius `lg` (16), padding 12, stroke `border` (featured/selected: `accent` 55% + ember highlight)
- logo well 52×52 radius `md` `surface-high`, initials in `accent-text`
- live pulse dot 6pt `accent` with ember halo
- play affordance 36pt circle `accent` 18% fill, `accent-text` glyph
- a11y: one combined button label «نام کانال، دسته، پخش زنده».

### SearchField
- fill `surface`, stroke `border`, focused stroke `accent`, radius 14, height 42
- placeholder `text-dim`, clear button 24pt hit area (`text-dim`)

### PrimaryButton / PillButtonStyle
- filled: gradient `accent → accent-deep`, text `on-accent` 14/700, radius 14, vertical 12, glow while pressed off
- outlined: `accent`/`danger`/`success` 12% fill, 40% stroke, label in role color
- pressed opacity 0.78; disabled opacity 0.45
- a11y: min height 44 for primary actions.

### PlayerOverlay
- glass pills 38pt circle: `bg-elevated` 72% + `border` stroke
- scrubber tint `accent`, live pill `accent` 18% fill with `accent-text` label + pulsing dot
- status card: `bg-elevated` 88% fill, radius `xl` (20), `border` stroke
- close/retry buttons: pill style; retry is filled crimson.

### StatCard / SectionTitle / InfoNote
- `hellboyCard`: `surface` + `border` hairline + radius 18 + shadow `card`
- section title 17/700 `text`, subtitle 12 `text-muted`
- info note: accent/ember icon + 12.5 `text-muted`

### Live Island Preview & Lock Screen card
- background `bg-elevated`, radius `lg`, hairline `border`
- status pill: role color 16% fill, role color text 11/600, 6pt dot
- timer monospacedDigit in tone color; progress tint tone color

### Dynamic Island (ActivityKit)
- compact leading: mode symbol in tone color + 5pt live dot (crimson/ember for live)
- compact trailing: `compactText` up to 4 chars, bold 12, tone color
- expanded: icon badge 34 (role 22% fill, radius 30%), title 14/700 `text`, subtitle 12 `text-muted`, status pill trailing, timer bottom-right, progress tint role color
- minimal: symbol 13/700 tone color
- keylineTint: tone color (`IslandTone.color` → `HellboyTheme` roles)

### Tools / STT screen
- provider segmented pills: active gradient crimson with `on-accent`; inactive `surface-high` + `border`
- key field boundary `border-input`; stored badge `success`; errors `warning`
- tunnel/sideload bullets: role icon + 12.5 `text-muted`
- Telegram channel CTA (`TelegramChannelCTA`): shown when `AppLinks.officialTelegramChannelURL` is set (`https://t.me/hell_coder`); displays ember-outlined card «عضویت در کانال رسمی تلگرام» with arrow icon.

## Motion
- chip/tab selection: `easeInOut 0.15s`; player controls fade `0.22s`; live pulse: opacity 1.0↔0.35, 1.1s repeat.

## Contrast
`python3 contrast.py tokens.json` — zero AA failures. Normal text ≥ 4.5:1, UI boundaries ≥ 3:1.
