import SwiftUI

struct HellboyTVView: View {
    @EnvironmentObject private var store: ChannelStore
    @State private var selected: HelboyChannel?

    var body: some View {
        VStack(spacing: 0) {
            header
            searchBar
            categoryStrip
            content
        }
        .background(HTheme.bg.ignoresSafeArea())
        .fullScreenCover(item: $selected) { channel in
            PlayerScreen(channel: channel)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [HTheme.accent, HTheme.purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "tv.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n("app.name", "هلگرام"))
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(HTheme.textPrimary)
                Text("Hellboy TV • \(store.channels.count.faDigits) کانال فارسی و ایرانی")
                    .font(.system(size: 12))
                    .foregroundColor(HTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if !store.channels.isEmpty {
                Text("LIVE")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(HTheme.live)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(HTheme.live.opacity(0.15)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(HTheme.textDim)
            TextField("جستجوی کانال…", text: $store.query)
                .font(.system(size: 14))
                .foregroundColor(HTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
            if !store.query.isEmpty {
                Button {
                    store.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(HTheme.textDim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(HTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HTheme.stroke, lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.categoryChips) { chip in
                    let active = chip.id == store.selectedCategory
                    Button {
                        store.selectedCategory = chip.id
                    } label: {
                        HStack(spacing: 5) {
                            Text(chip.title)
                                .font(.system(size: 13, weight: .semibold))
                            Text(chip.count.faDigits)
                                .font(.system(size: 11, weight: .medium))
                                .opacity(0.75)
                        }
                        .foregroundColor(active ? Color.black : HTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule().fill(active ? HTheme.accent : HTheme.surface)
                        )
                        .overlay(
                            Capsule().stroke(active ? Color.clear : HTheme.stroke, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var content: some View {
        if let error = store.loadError {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(HTheme.warn)
                Text(error)
                    .font(.system(size: 14))
                    .foregroundColor(HTheme.textSecondary)
                    .multilineTextAlignment(.center)
                Button("تلاش دوباره") {
                    store.load()
                }
                .buttonStyle(PillButtonStyle(color: HTheme.accent))
                .frame(maxWidth: 180)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.filtered.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 26))
                    .foregroundColor(HTheme.textDim)
                Text("کانالی با این جستجو پیدا نشد.")
                    .font(.system(size: 14))
                    .foregroundColor(HTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 9) {
                    ForEach(store.filtered) { channel in
                        Button {
                            selected = channel
                        } label: {
                            ChannelRow(channel: channel)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 96)
            }
        }
    }
}

struct ChannelRow: View {
    let channel: HelboyChannel

    var body: some View {
        HStack(spacing: 12) {
            logoView
            VStack(alignment: .leading, spacing: 4) {
                Text(channel.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(HTheme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if !channel.flag.isEmpty {
                        Text(channel.flag)
                            .font(.system(size: 13))
                    }
                    Text(HelboyCategory.label(channel.category))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(HTheme.accent)
                    Text("•")
                        .foregroundColor(HTheme.textDim)
                    Text("HLS")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(HTheme.textDim)
                }
            }
            Spacer(minLength: 8)
            ZStack {
                Circle()
                    .fill(HTheme.accentSoft)
                    .frame(width: 36, height: 36)
                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(HTheme.accent)
                    .padding(.leading, 2)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(HTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(HTheme.stroke, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var logoView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(HTheme.surfaceHigh)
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
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var initialsView: some View {
        Text(String(channel.name.prefix(2)))
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(HTheme.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(4)
    }
}
