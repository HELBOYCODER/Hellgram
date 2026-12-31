import SwiftUI

struct HellboyTVView: View {
    @EnvironmentObject private var store: ChannelStore
    @EnvironmentObject private var island: HellboyLiveIslandController
    @State private var selected: HelboyChannel?
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            searchBar
            categoryStrip
            content
        }
        .background(HellboyTheme.background.ignoresSafeArea())
        .fullScreenCover(item: $selected) { channel in
            PlayerScreen(channel: channel)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: HellboyTheme.Spacing.md) {
            HellboyMark(size: HellboyTheme.Size.headerIcon)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n("app.name", "Hellboy TV"))
                    .font(HellboyTheme.Typography.xl)
                    .foregroundColor(HellboyTheme.textPrimary)
                Text(String(format: L10n("tv.subtitle", "پخش زندهٔ %@ کانال فارسی و ایرانی"), store.channels.count.faDigits))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            if !store.channels.isEmpty {
                LiveBadge(text: L10n("tv.live", "پخش زنده"))
            }
        }
        .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
        .padding(.top, HellboyTheme.Spacing.sm)
        .padding(.bottom, HellboyTheme.Spacing.md)
    }

    private var searchBar: some View {
        HStack(spacing: HellboyTheme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(searchFocused ? HellboyTheme.accentText : HellboyTheme.textDim)
            TextField(L10n("tv.search.placeholder", "جست‌وجوی کانال…"), text: $store.query)
                .font(HellboyTheme.Typography.base)
                .foregroundColor(HellboyTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .focused($searchFocused)
            if !store.query.isEmpty {
                Button {
                    store.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(HellboyTheme.textDim)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n("tv.search.clear", "پاک کردن جست‌وجو"))
            }
        }
        .padding(.horizontal, HellboyTheme.Spacing.md)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(HellboyTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(searchFocused ? HellboyTheme.accentBorder : HellboyTheme.border, lineWidth: searchFocused ? 1.4 : 1)
        )
        .shadow(color: searchFocused ? HellboyTheme.accent.opacity(0.22) : .clear, radius: 10, x: 0, y: 0)
        .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: HellboyTheme.Spacing.sm) {
                ForEach(store.categoryChips) { chip in
                    let active = chip.id == store.selectedCategory
                    Button {
                        withAnimation(.easeInOut(duration: HellboyTheme.Motion.fast)) {
                            store.selectedCategory = chip.id
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(chip.title)
                                .font(.system(size: 13, weight: .semibold))
                            Text(chip.count.faDigits)
                                .font(.system(size: 11, weight: .medium))
                                .opacity(0.8)
                        }
                        .foregroundColor(active ? HellboyTheme.onAccent : HellboyTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule().fill(
                                active
                                    ? AnyShapeStyle(HellboyTheme.crimsonGradient)
                                    : AnyShapeStyle(HellboyTheme.surface)
                            )
                        )
                        .overlay(
                            Capsule().stroke(
                                active ? HellboyTheme.ember.opacity(0.55) : HellboyTheme.border,
                                lineWidth: 1
                            )
                        )
                        .shadow(color: active ? HellboyTheme.accent.opacity(0.55) : .clear, radius: 10, x: 0, y: 0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(chip.title)، \(chip.count.faDigits)")
                    .accessibilityAddTraits(active ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
            .padding(.vertical, 2)
        }
        .padding(.top, 10)
        .padding(.bottom, HellboyTheme.Spacing.sm)
    }

    @ViewBuilder
    private var content: some View {
        if let error = store.loadError {
            VStack(spacing: HellboyTheme.Spacing.md) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(HellboyTheme.warning)
                Text(error)
                    .font(HellboyTheme.Typography.base)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .multilineTextAlignment(.center)
                Button(L10n("tv.error.retry", "تلاش دوباره")) {
                    store.load()
                }
                .buttonStyle(PillButtonStyle(color: HellboyTheme.accent))
                .frame(maxWidth: 180)
            }
            .padding(HellboyTheme.Spacing.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.filtered.isEmpty {
            VStack(spacing: HellboyTheme.Spacing.sm + 2) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 26))
                    .foregroundColor(HellboyTheme.textDim)
                Text(L10n("tv.empty", "کانالی با این جست‌وجو پیدا نشد."))
                    .font(HellboyTheme.Typography.base)
                    .foregroundColor(HellboyTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: HellboyTheme.Spacing.sm + 1) {
                    ForEach(store.filtered) { channel in
                        let featured = island.isActive && island.mode == .hellboyTV && island.title == channel.name
                        Button {
                            selected = channel
                        } label: {
                            ChannelRow(channel: channel, featured: featured)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            String(
                                format: L10n("tv.channel.a11y", "کانال %@، دسته %@، پخش زنده"),
                                channel.name,
                                HelboyCategory.label(channel.category)
                            )
                        )
                    }
                    TelegramChannelCTA()
                        .padding(.top, HellboyTheme.Spacing.xs)
                }
                .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
                .padding(.top, 4)
                .padding(.bottom, 96)
            }
        }
    }
}

struct ChannelRow: View {
    let channel: HelboyChannel
    var featured: Bool = false

    var body: some View {
        HStack(spacing: HellboyTheme.Spacing.md) {
            logoView
            VStack(alignment: .leading, spacing: 4) {
                Text(channel.name)
                    .font(HellboyTheme.Typography.md)
                    .foregroundColor(HellboyTheme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if !channel.flag.isEmpty {
                        Text(channel.flag)
                            .font(.system(size: 13))
                    }
                    Text(HelboyCategory.label(channel.category))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(HellboyTheme.accentText)
                    Text("•")
                        .foregroundColor(HellboyTheme.textDim)
                    HStack(spacing: 4) {
                        LivePulseDot(color: HellboyTheme.accent, size: 5)
                        Text("HLS")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(HellboyTheme.textDim)
                    }
                }
            }
            Spacer(minLength: 8)
            ZStack {
                Circle()
                    .fill(HellboyTheme.accentSoft)
                Circle()
                    .stroke(featured ? HellboyTheme.accentBorder : HellboyTheme.accent.opacity(0.25), lineWidth: 1)
                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(HellboyTheme.accentText)
                    .padding(.leading, 2)
            }
            .frame(width: HellboyTheme.Size.playButton, height: HellboyTheme.Size.playButton)
        }
        .padding(HellboyTheme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: HellboyTheme.Radius.lg, style: .continuous)
                .fill(featured ? HellboyTheme.surfaceGradient : LinearGradient(
                    colors: [HellboyTheme.surface, HellboyTheme.surface],
                    startPoint: .top,
                    endPoint: .bottom
                ))
        )
        .overlay(
            RoundedRectangle(cornerRadius: HellboyTheme.Radius.lg, style: .continuous)
                .stroke(featured ? HellboyTheme.accentBorder : HellboyTheme.border, lineWidth: featured ? 1.4 : 1)
        )
        .shadow(color: featured ? HellboyTheme.accent.opacity(0.28) : .clear, radius: 10, x: 0, y: 0)
        .contentShape(RoundedRectangle(cornerRadius: HellboyTheme.Radius.lg, style: .continuous))
    }

    private var logoView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                .fill(HellboyTheme.surfaceHigh)
                .overlay(
                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                        .stroke(HellboyTheme.border, lineWidth: 1)
                )
            if let logo = channel.logo, let url = URL(string: logo) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(6)
                    case .failure:
                        initialsView
                    case .empty:
                        initialsView.opacity(0.6)
                    @unknown default:
                        initialsView
                    }
                }
            } else {
                initialsView
            }
        }
        .frame(width: HellboyTheme.Size.channelLogo, height: HellboyTheme.Size.channelLogo)
        .clipShape(RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous))
    }

    private var initialsView: some View {
        Text(String(channel.name.prefix(2)))
            .font(HellboyTheme.Typography.roundedBadge)
            .foregroundColor(HellboyTheme.accentText)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(4)
    }
}
