import SwiftUI

struct LiveIslandView: View {
    @EnvironmentObject private var island: LiveIslandController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                statusCard
                previewCard
                modeCard
                contentCard
                actionsCard
                InfoNote(
                    icon: "info.circle.fill",
                    text: "Dynamic Island فقط روی iPhoneهای دارای جزیره (iPhone 14 Pro و بالاتر) نمایش داده می‌شود؛ روی بقیهٔ مدل‌ها همین کارت در صفحهٔ قفل و StandBy دیده می‌شود. لایو اکتیویتی محلی تا وقتی اپ باز است به‌روزرسانی می‌شود و آپدیت از راه دور به APNs و حساب پولی نیاز دارد."
                )
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 104)
        }
        .background(HTheme.bg.ignoresSafeArea())
        .onAppear {
            island.refreshAuthorization()
            island.reattach()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [HTheme.live, HTheme.purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text("لایو آیلند فارسی")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(HTheme.textPrimary)
                Text("Dynamic Island و صفحهٔ قفل — راست‌به‌چپ")
                    .font(.system(size: 12))
                    .foregroundColor(HTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Status

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(island.isActive ? HTheme.ok : HTheme.textDim)
                    .frame(width: 8, height: 8)
                Text(island.isActive ? "لایو آیلند فعال است" : "لایو آیلندی فعال نیست")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(HTheme.textPrimary)
                Spacer(minLength: 4)
                Text(island.isEnabled ? "مجاز در سیستم" : "غیرفعال در سیستم")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(island.isEnabled ? HTheme.ok : HTheme.warn)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill((island.isEnabled ? HTheme.ok : HTheme.warn).opacity(0.14))
                    )
            }
            if let id = island.activeActivityID {
                Text("شناسه: \(String(id.prefix(8)))…")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(HTheme.textDim)
            }
            if let error = island.lastError {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(HTheme.warn)
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundColor(HTheme.warn)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if island.lastUpdated != nil {
                Text("آخرین به‌روزرسانی: \(timeText(island.lastUpdated))")
                    .font(.system(size: 11))
                    .foregroundColor(HTheme.textDim)
            }
        }
        .hellgramCard()
    }

    // MARK: - Live preview

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("پیش‌نمایش")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(HTheme.textSecondary)
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(island.tone.color.opacity(0.22))
                    Image(systemName: island.mode.defaultSymbol)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(island.tone.color)
                }
                .frame(width: 38, height: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(island.title.isEmpty ? island.mode.persianName : island.title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HTheme.textPrimary)
                        .lineLimit(1)
                    Text(island.subtitle.isEmpty ? "Hellgram" : island.subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(HTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle()
                        .fill(island.tone.color)
                        .frame(width: 6, height: 6)
                    Text(island.status.isEmpty ? island.tone.persianName : island.status)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(island.tone.color)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(island.tone.color.opacity(0.16)))
            }
            HStack {
                Text("نمایش فشرده:")
                    .font(.system(size: 11))
                    .foregroundColor(HTheme.textDim)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: island.mode.defaultSymbol)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(island.tone.color)
                    Text(island.compactText.isEmpty ? "…" : island.compactText)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(island.tone.color)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.black))
            }
        }
        .hellgramCard()
    }

    // MARK: - Mode picker

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("حالت نمایش", subtitle: "یکی از سه حالت را انتخاب کنید؛ متن‌ها را می‌توانید پایین‌تر ویرایش کنید.")
            HStack(spacing: 8) {
                ForEach(IslandMode.allCases, id: \.self) { item in
                    let active = island.mode == item
                    Button {
                        island.applyPreset(item)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.defaultSymbol)
                                .font(.system(size: 16, weight: .bold))
                            Text(item.persianName)
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundColor(active ? Color.black : HTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(active ? HTheme.accent : HTheme.surfaceHigh)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .hellgramCard()
    }

    // MARK: - Content editor

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("متن‌های آیلند")
            field(label: "عنوان", placeholder: island.mode.persianName, text: $island.title)
            field(label: "زیرعنوان", placeholder: "Hellgram", text: $island.subtitle)
            field(label: "وضعیت", placeholder: island.tone.persianName, text: $island.status)
            field(label: "متن کوتاه (compactTrailing)", placeholder: "زنده", text: $island.compactText)

            VStack(alignment: .leading, spacing: 8) {
                Text("لحن وضعیت")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(HTheme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(IslandTone.allCases, id: \.self) { item in
                            let active = island.tone == item
                            Button {
                                island.tone = item
                            } label: {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(item.color)
                                        .frame(width: 7, height: 7)
                                    Text(item.persianName)
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundColor(active ? Color.black : HTheme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(active ? item.color : HTheme.surfaceHigh))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Toggle(isOn: $island.showsTimer) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("نمایش تایمر زنده")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(HTheme.textPrimary)
                    Text("از زمان شروع لایو آیلند در صفحهٔ قفل و حالت گسترده")
                        .font(.system(size: 11))
                        .foregroundColor(HTheme.textDim)
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: HTheme.accent))
        }
        .hellgramCard()
    }

    private func field(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(HTheme.textSecondary)
            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundColor(HTheme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(HTheme.surfaceHigh)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(HTheme.stroke, lineWidth: 1)
                )
        }
    }

    // MARK: - Actions

    private var actionsCard: some View {
        VStack(spacing: 10) {
            Button {
                if island.isActive {
                    island.update()
                } else {
                    island.start()
                }
            } label: {
                Label(island.isActive ? "به‌روزرسانی لایو آیلند" : "نمایش در لایو آیلند", systemImage: "play.circle.fill")
            }
            .buttonStyle(PillButtonStyle(color: HTheme.accent))

            HStack(spacing: 10) {
                Button {
                    island.update()
                } label: {
                    Label("فقط به‌روزرسانی", systemImage: "arrow.clockwise")
                }
                .buttonStyle(PillButtonStyle(color: HTheme.purple, filled: false))
                .disabled(!island.isActive)
                .opacity(island.isActive ? 1 : 0.45)

                Button {
                    island.end()
                } label: {
                    Label("پایان", systemImage: "stop.circle.fill")
                }
                .buttonStyle(PillButtonStyle(color: HTheme.danger, filled: false))
                .disabled(!island.isActive)
                .opacity(island.isActive ? 1 : 0.45)
            }
        }
        .hellgramCard()
    }

    private func timeText(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fa_IR")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}
