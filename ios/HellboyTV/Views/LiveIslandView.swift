import SwiftUI

struct LiveIslandView: View {
    @EnvironmentObject private var island: HellboyLiveIslandController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HellboyTheme.Spacing.md + 2) {
                header
                statusCard
                previewCard
                modeCard
                contentCard
                actionsCard
                InfoNote(
                    icon: "info.circle.fill",
                    text: L10n(
                        "island.note",
                        "جزیرهٔ پویا (Dynamic Island) فقط روی آیفون‌های دارای جزیره (iPhone 14 Pro و بالاتر) نمایش داده می‌شود؛ روی بقیهٔ مدل‌ها همین کارت در صفحهٔ قفل و StandBy دیده می‌شود. لایو اکتیویتی محلی تا وقتی اپ باز است به‌روزرسانی می‌شود و آپدیت از راه دور به APNs و حساب پولی نیاز دارد."
                    )
                )
            }
            .padding(.horizontal, HellboyTheme.Spacing.screenHorizontal)
            .padding(.top, HellboyTheme.Spacing.sm)
            .padding(.bottom, 104)
        }
        .background(HellboyTheme.background.ignoresSafeArea())
        .onAppear {
            island.refreshAuthorization()
            island.reattach()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: HellboyTheme.Spacing.md) {
            HellboyMark(size: HellboyTheme.Size.headerIcon, symbol: "dot.radiowaves.left.and.right")
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n("island.header.title", "لایو آیلند فارسی"))
                    .font(HellboyTheme.Typography.xl)
                    .foregroundColor(HellboyTheme.textPrimary)
                Text(L10n("island.header.subtitle", "نمای Dynamic Island و صفحهٔ قفل، راست‌به‌چپ"))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Status

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: HellboyTheme.Spacing.sm) {
                LivePulseDot(color: island.isActive ? HellboyTheme.success : HellboyTheme.textDim, size: 8)
                Text(island.isActive
                    ? L10n("island.status.active", "لایو آیلند فعال است")
                    : L10n("island.status.inactive", "لایو آیلند فعال نیست"))
                    .font(HellboyTheme.Typography.md)
                    .foregroundColor(HellboyTheme.textPrimary)
                Spacer(minLength: 4)
                Text(island.isEnabled
                    ? L10n("island.status.allowed", "مجاز در سیستم")
                    : L10n("island.status.blocked", "غیرفعال در سیستم"))
                    .font(HellboyTheme.Typography.xs.weight(.semibold))
                    .foregroundColor(island.isEnabled ? HellboyTheme.success : HellboyTheme.warning)
                    .padding(.horizontal, HellboyTheme.Spacing.sm)
                    .padding(.vertical, HellboyTheme.Spacing.xs)
                    .background(Capsule().fill((island.isEnabled ? HellboyTheme.success : HellboyTheme.warning).opacity(0.14)))
            }
            if let id = island.activeActivityID {
                Text(String(format: L10n("island.status.id", "شناسه: %@…"), String(id.prefix(8))))
                    .font(HellboyTheme.Typography.mono)
                    .foregroundColor(HellboyTheme.textDim)
            }
            if let error = island.lastError {
                HStack(alignment: .top, spacing: HellboyTheme.Spacing.sm) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(HellboyTheme.warning)
                    Text(error)
                        .font(HellboyTheme.Typography.sm)
                        .foregroundColor(HellboyTheme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if island.lastUpdated != nil {
                Text(String(format: L10n("island.status.updated", "آخرین به‌روزرسانی: %@"), timeText(island.lastUpdated)))
                    .font(HellboyTheme.Typography.xs)
                    .foregroundColor(HellboyTheme.textDim)
            }
        }
        .hellboyCard()
    }

    // MARK: - Live preview

    private var previewState: HellboyActivityAttributes.ContentState {
        HellboyActivityAttributes.ContentState(
            mode: island.mode,
            title: island.title.isEmpty ? island.mode.persianName : island.title,
            subtitle: island.subtitle.isEmpty ? "Hellboy TV" : island.subtitle,
            status: island.status.isEmpty ? island.tone.persianName : island.status,
            compactText: island.compactText.isEmpty ? "…" : island.compactText,
            tone: island.tone,
            symbolName: island.mode.defaultSymbol,
            startedAt: Date(),
            showsTimer: island.showsTimer,
            progress: nil
        )
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n("island.preview", "پیش‌نمایش"))
                .font(HellboyTheme.Typography.captionBold)
                .foregroundColor(HellboyTheme.textSecondary)
            HStack(spacing: HellboyTheme.Spacing.sm + 2) {
                HellboyModeBadge(state: previewState, size: HellboyTheme.Size.islandBadge)
                VStack(alignment: .leading, spacing: 2) {
                    Text(previewState.title)
                        .font(HellboyTheme.Typography.md)
                        .foregroundColor(HellboyTheme.textPrimary)
                        .lineLimit(1)
                    Text(previewState.subtitle)
                        .font(HellboyTheme.Typography.xs)
                        .foregroundColor(HellboyTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                HellboyStatusPill(tone: island.tone, text: previewState.status)
            }
            HStack {
                Text(L10n("island.preview.compact", "نمایش فشرده:"))
                    .font(HellboyTheme.Typography.xs)
                    .foregroundColor(HellboyTheme.textDim)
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
                .padding(.horizontal, HellboyTheme.Spacing.md)
                .padding(.vertical, 6)
                .background(Capsule().fill(HellboyTheme.background))
                .overlay(Capsule().stroke(HellboyTheme.border, lineWidth: 1))
            }
        }
        .hellboyCard()
    }

    // MARK: - Mode picker

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(
                L10n("island.mode.title", "حالت نمایش"),
                subtitle: L10n("island.mode.subtitle", "یکی از سه حالت را انتخاب کنید؛ متن‌ها را می‌توانید پایین‌تر ویرایش کنید.")
            )
            HStack(spacing: HellboyTheme.Spacing.sm) {
                ForEach(IslandMode.allCases, id: \.self) { item in
                    let active = island.mode == item
                    Button {
                        withAnimation(.easeInOut(duration: HellboyTheme.Motion.fast)) {
                            island.applyPreset(item)
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.defaultSymbol)
                                .font(.system(size: 16, weight: .bold))
                            Text(item.persianName)
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundColor(active ? HellboyTheme.onAccent : HellboyTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(active
                                    ? AnyShapeStyle(HellboyTheme.crimsonGradient)
                                    : AnyShapeStyle(HellboyTheme.surfaceHigh))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(active ? HellboyTheme.ember.opacity(0.55) : HellboyTheme.border, lineWidth: 1)
                        )
                        .shadow(color: active ? HellboyTheme.accent.opacity(0.5) : .clear, radius: 10, x: 0, y: 0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? [.isSelected] : [])
                }
            }
        }
        .hellboyCard()
    }

    // MARK: - Content editor

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: HellboyTheme.Spacing.md) {
            SectionTitle(L10n("island.content.title", "متن‌های آیلند"))
            field(label: L10n("island.field.title", "عنوان"), placeholder: island.mode.persianName, text: $island.title)
            field(label: L10n("island.field.subtitle", "زیرعنوان"), placeholder: "Hellboy TV", text: $island.subtitle)
            field(label: L10n("island.field.status", "وضعیت"), placeholder: island.tone.persianName, text: $island.status)
            field(label: L10n("island.field.compact", "متن کوتاه (compactTrailing)"), placeholder: L10n("island.default.compact", "زنده"), text: $island.compactText)

            VStack(alignment: .leading, spacing: HellboyTheme.Spacing.sm) {
                Text(L10n("island.field.tone", "لحن وضعیت"))
                    .font(HellboyTheme.Typography.sm)
                    .foregroundColor(HellboyTheme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: HellboyTheme.Spacing.sm) {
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
                                .foregroundColor(active ? HellboyTheme.onAccent : HellboyTheme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(active ? item.color : HellboyTheme.surfaceHigh))
                                .overlay(Capsule().stroke(active ? Color.clear : HellboyTheme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(active ? [.isSelected] : [])
                        }
                    }
                }
            }

            Toggle(isOn: $island.showsTimer) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n("island.toggle.timer", "نمایش تایمر زنده"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(HellboyTheme.textPrimary)
                    Text(L10n("island.toggle.timer.hint", "از زمان شروع لایو آیلند در صفحهٔ قفل و حالت گسترده"))
                        .font(HellboyTheme.Typography.xs)
                        .foregroundColor(HellboyTheme.textDim)
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: HellboyTheme.accent))
        }
        .hellboyCard()
    }

    private func field(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(HellboyTheme.Typography.sm)
                .foregroundColor(HellboyTheme.textSecondary)
            TextField(placeholder, text: text)
                .font(HellboyTheme.Typography.base)
                .foregroundColor(HellboyTheme.textPrimary)
                .padding(.horizontal, HellboyTheme.Spacing.md)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                        .fill(HellboyTheme.surfaceHigh)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: HellboyTheme.Radius.md, style: .continuous)
                        .stroke(HellboyTheme.borderInput, lineWidth: 1)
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
                Label(
                    island.isActive
                        ? L10n("island.action.update", "به‌روزرسانی لایو آیلند")
                        : L10n("island.action.show", "نمایش در لایو آیلند"),
                    systemImage: "play.circle.fill"
                )
            }
            .buttonStyle(PillButtonStyle(color: HellboyTheme.accent))

            HStack(spacing: 10) {
                Button {
                    island.update()
                } label: {
                    Label(L10n("island.action.updateOnly", "فقط به‌روزرسانی"), systemImage: "arrow.clockwise")
                }
                .buttonStyle(PillButtonStyle(color: HellboyTheme.ember, filled: false))
                .disabled(!island.isActive)
                .opacity(island.isActive ? 1 : 0.45)

                Button {
                    island.end()
                } label: {
                    Label(L10n("island.action.end", "پایان"), systemImage: "stop.circle.fill")
                }
                .buttonStyle(PillButtonStyle(color: HellboyTheme.danger, filled: false))
                .disabled(!island.isActive)
                .opacity(island.isActive ? 1 : 0.45)
            }
        }
        .hellboyCard()
    }

    private func timeText(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fa_IR")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}
