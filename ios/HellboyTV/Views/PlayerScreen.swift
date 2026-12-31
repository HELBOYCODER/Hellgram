import AVFoundation
import SwiftUI

struct PlayerScreen: View {
    let channel: HelboyChannel

    @EnvironmentObject private var island: HellboyLiveIslandController
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = PlayerViewModel()

    @State private var showControls = true
    @State private var fillScreen = false
    @State private var islandToast: String?

    private var gravity: AVLayerVideoGravity {
        fillScreen ? .resizeAspectFill : .resizeAspect
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            PlayerSurface(player: model.player, gravity: gravity)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: HellboyTheme.Motion.base)) {
                        showControls.toggle()
                    }
                }
            if showControls {
                controlsLayer
            }
            statusOverlay
            if let toast = islandToast {
                toastView(toast)
            }
        }
        .statusBarHidden(true)
        .onAppear {
            model.load(channel)
        }
        .onDisappear {
            model.stop()
        }
    }

    // MARK: - Controls

    private var controlsLayer: some View {
        VStack(spacing: 0) {
            topBar
            Spacer()
            if showCenterButton {
                Button {
                    model.togglePlayPause()
                } label: {
                    Image(systemName: centerIcon)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(HellboyTheme.textPrimary)
                        .frame(width: 64, height: 64)
                        .background(Circle().fill(HellboyTheme.playerGlass))
                        .overlay(Circle().stroke(HellboyTheme.accentBorder, lineWidth: 1.4))
                        .hellboyGlow(HellboyTheme.accent, radius: 14)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(centerIcon == "pause.fill"
                    ? L10n("player.a11y.pause", "توقف")
                    : L10n("player.a11y.play", "پخش"))
            }
            Spacer()
            bottomBar
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(HellboyTheme.textPrimary)
                    .frame(width: HellboyTheme.Size.playerControl, height: HellboyTheme.Size.playerControl)
                    .background(Circle().fill(HellboyTheme.playerGlass))
                    .overlay(Circle().stroke(HellboyTheme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n("player.a11y.close", "بستن پلیر"))

            VStack(alignment: .leading, spacing: 1) {
                Text(channel.name)
                    .font(HellboyTheme.Typography.md)
                    .foregroundColor(HellboyTheme.textPrimary)
                    .lineLimit(1)
                Text(String(format: L10n("player.subtitle", "%@ %@ • Hellboy TV"), channel.flag, HelboyCategory.label(channel.category)))
                    .font(HellboyTheme.Typography.xs)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Button {
                island.presentTV(channelName: channel.name)
                islandToast = island.lastError ?? L10n("player.island.shown", "روی لایو آیلند نمایش داده شد")
                autoHideToast()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 12, weight: .bold))
                    Text(L10n("player.island", "آیلند"))
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(HellboyTheme.accentText)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Capsule().fill(HellboyTheme.playerGlass))
                .overlay(Capsule().stroke(HellboyTheme.accentBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n("player.a11y.island", "نمایش روی لایو آیلند"))
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            if !model.isLive && model.duration > 0 {
                Slider(
                    value: Binding(
                        get: { min(max(model.currentTime, 0), max(model.duration, 0.1)) },
                        set: { model.seek(to: $0) }
                    ),
                    in: 0...max(model.duration, 0.1)
                )
                .tint(HellboyTheme.accent)
                .accessibilityLabel(L10n("player.a11y.scrubber", "نوار زمان پخش"))
            }
            HStack(spacing: HellboyTheme.Spacing.lg) {
                controlButton(icon: centerIcon, label: centerIcon == "pause.fill"
                    ? L10n("player.a11y.pause", "توقف")
                    : L10n("player.a11y.play", "پخش")) {
                    model.togglePlayPause()
                }

                controlButton(icon: model.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill", label: model.isMuted
                    ? L10n("player.a11y.unmute", "باصدا")
                    : L10n("player.a11y.mute", "بی‌صدا")) {
                    model.toggleMute()
                }

                controlButton(icon: "arrow.clockwise", label: L10n("player.a11y.retry", "تلاش دوباره")) {
                    model.retry()
                }

                controlButton(
                    icon: fillScreen ? "rectangle.arrowtriangle.2.inward" : "rectangle.arrowtriangle.2.outward",
                    label: L10n("player.a11y.fill", "پر کردن صفحه")
                ) {
                    fillScreen.toggle()
                }

                Spacer(minLength: 4)

                if model.isLive {
                    HStack(spacing: 6) {
                        LivePulseDot(color: HellboyTheme.ember, size: 6)
                        Text(L10n("player.live", "پخش زنده"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(HellboyTheme.accentText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(HellboyTheme.accent.opacity(0.20)))
                    .overlay(Capsule().stroke(HellboyTheme.accentBorder, lineWidth: 1))
                } else {
                    Text("\(model.currentTime.clockText) / \(model.duration.clockText)")
                        .font(HellboyTheme.Typography.timer)
                        .foregroundColor(HellboyTheme.textSecondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(.horizontal, HellboyTheme.Spacing.lg)
        .padding(.top, HellboyTheme.Spacing.md + 2)
        .padding(.bottom, HellboyTheme.Spacing.md + 2)
        .background(
            LinearGradient(
                colors: [HellboyTheme.background.opacity(0), HellboyTheme.background.opacity(0.88)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func controlButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(HellboyTheme.textPrimary)
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var centerIcon: String {
        switch model.phase {
        case .playing, .buffering, .reconnecting:
            return "pause.fill"
        default:
            return "play.fill"
        }
    }

    private var showCenterButton: Bool {
        switch model.phase {
        case .loading, .failed, .idle:
            return false
        default:
            return true
        }
    }

    // MARK: - Status overlays

    @ViewBuilder
    private var statusOverlay: some View {
        switch model.phase {
        case .loading:
            overlayCard {
                ProgressView()
                    .tint(HellboyTheme.accentText)
                Text(String(format: L10n("player.connecting", "در حال اتصال به «%@»…"), channel.name))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(HellboyTheme.textPrimary)
                    .multilineTextAlignment(.center)
            }
        case .buffering:
            VStack(spacing: HellboyTheme.Spacing.sm) {
                ProgressView()
                    .tint(HellboyTheme.accentText)
                Text(L10n("player.buffering", "در حال بافر…"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(HellboyTheme.textSecondary)
            }
            .padding(14)
            .background(Circle().fill(HellboyTheme.overlayCard))
            .overlay(Circle().stroke(HellboyTheme.border, lineWidth: 1))
            .frame(maxWidth: 96, maxHeight: 96)
        case .reconnecting(let attempt, let max):
            overlayCard {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(HellboyTheme.warning)
                Text(L10n("player.reconnecting.title", "اتصال قطع شد"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(HellboyTheme.textPrimary)
                Text(String(
                    format: L10n("player.reconnecting.detail", "تلاش دوباره %@ از %@، با تأخیر فزاینده"),
                    attempt.faDigits,
                    max.faDigits
                ))
                    .font(.system(size: 12.5))
                    .foregroundColor(HellboyTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        case .failed(let message):
            overlayCard {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(HellboyTheme.warning)
                Text(L10n("player.failed.title", "پخش این کانال برقرار نشد"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(HellboyTheme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.system(size: 12))
                    .foregroundColor(HellboyTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                HStack(spacing: 10) {
                    Button(L10n("player.retry", "تلاش دوباره")) {
                        model.retry()
                    }
                    .buttonStyle(PillButtonStyle(color: HellboyTheme.accent))
                    Button(L10n("player.close", "بستن")) {
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle(color: HellboyTheme.textSecondary, filled: false))
                }
                .padding(.top, 4)
            }
        default:
            EmptyView()
        }
    }

    private func overlayCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: HellboyTheme.Spacing.sm + 2) {
            content()
        }
        .padding(HellboyTheme.Spacing.xl)
        .frame(maxWidth: 300)
        .background(
            RoundedRectangle(cornerRadius: HellboyTheme.Radius.xl, style: .continuous)
                .fill(HellboyTheme.overlayCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: HellboyTheme.Radius.xl, style: .continuous)
                .stroke(HellboyTheme.border, lineWidth: 1)
        )
        .shadow(color: HellboyTheme.accent.opacity(0.22), radius: 16, x: 0, y: 0)
        .padding(.horizontal, 28)
    }

    private func toastView(_ message: String) -> some View {
        VStack {
            Spacer()
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(HellboyTheme.onAccent)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(HellboyTheme.crimsonGradient))
                .overlay(Capsule().stroke(HellboyTheme.ember.opacity(0.5), lineWidth: 1))
                .padding(.bottom, 92)
        }
        .transition(.opacity)
    }

    private func autoHideToast() {
        let message = islandToast
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if islandToast == message {
                islandToast = nil
            }
        }
    }
}
