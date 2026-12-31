import AVFoundation
import SwiftUI

struct PlayerScreen: View {
    let channel: HelboyChannel

    @EnvironmentObject private var island: LiveIslandController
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
                    withAnimation(.easeInOut(duration: 0.2)) {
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
                        .foregroundColor(.white)
                        .frame(width: 64, height: 64)
                        .background(Circle().fill(Color.black.opacity(0.45)))
                }
                .buttonStyle(.plain)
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
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color.black.opacity(0.45)))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 1) {
                Text(channel.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text("\(channel.flag) \(HelboyCategory.label(channel.category)) • Hellboy TV")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Button {
                island.presentTV(channelName: channel.name)
                islandToast = island.lastError ?? "روی لایو آیلند نمایش داده شد"
                autoHideToast()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 12, weight: .bold))
                    Text("آیلند")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.black.opacity(0.45)))
            }
            .buttonStyle(.plain)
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
                .tint(HTheme.accent)
            }
            HStack(spacing: 16) {
                Button {
                    model.togglePlayPause()
                } label: {
                    Image(systemName: centerIcon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)

                Button {
                    model.toggleMute()
                } label: {
                    Image(systemName: model.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)

                Button {
                    model.retry()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)

                Button {
                    fillScreen.toggle()
                } label: {
                    Image(systemName: fillScreen ? "rectangle.arrowtriangle.2.inward" : "rectangle.arrowtriangle.2.outward")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                if model.isLive {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(HTheme.live)
                            .frame(width: 7, height: 7)
                        Text("پخش زنده")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(HTheme.live)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(HTheme.live.opacity(0.18)))
                } else {
                    Text("\(model.currentTime.clockText) / \(model.duration.clockText)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.85))
                        .monospacedDigit()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 14)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0), Color.black.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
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
                    .tint(.white)
                Text("در حال اتصال به «\(channel.name)»…")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
        case .buffering:
            VStack(spacing: 8) {
                ProgressView()
                    .tint(.white)
                Text("در حال بافر…")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(14)
            .background(Circle().fill(Color.black.opacity(0.45)))
            .frame(maxWidth: 90, maxHeight: 90)
        case .reconnecting(let attempt, let max):
            overlayCard {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(HTheme.warn)
                Text("اتصال قطع شد")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text("تلاش مجدد \(attempt.faDigits) از \(max.faDigits) — با تأخیر فزاینده")
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
        case .failed(let message):
            overlayCard {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(HTheme.warn)
                Text("پخش این کانال برقرار نشد")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                HStack(spacing: 10) {
                    Button("تلاش مجدد") {
                        model.retry()
                    }
                    .buttonStyle(PillButtonStyle(color: HTheme.accent))
                    Button("بستن") {
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle(color: HTheme.textSecondary, filled: false))
                }
                .padding(.top, 4)
            }
        default:
            EmptyView()
        }
    }

    private func overlayCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 10) {
            content()
        }
        .padding(20)
        .frame(maxWidth: 300)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.black.opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal, 28)
    }

    private func toastView(_ message: String) -> some View {
        VStack {
            Spacer()
            Text(message)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(HTheme.accent.opacity(0.9)))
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
