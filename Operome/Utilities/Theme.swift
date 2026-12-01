import SwiftUI
import Observation

enum OperomeAccentOption: String, CaseIterable, Identifiable {
    case classic = "Classic Blue"
    case teal = "Surgical Teal"
    case amber = "Clinical Amber"
    case indigo = "Neuro Indigo"
    case crimson = "Crimson"
    case graphite = "Graphite"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .classic: return Color.operomeAccent
        case .teal: return Color.operomeTeal
        case .amber: return Color.operomeAmber
        case .indigo: return Color(red: 0.48, green: 0.34, blue: 0.86)
        case .crimson: return Color.crimson
        case .graphite: return Color(red: 0.34, green: 0.38, blue: 0.44)
        }
    }
}

@Observable
final class ThemeSettings: @unchecked Sendable {
    static let shared = ThemeSettings()
    private static let key = "operome.theme.accent"

    var selectedAccent: OperomeAccentOption {
        didSet {
            UserDefaults.standard.set(selectedAccent.rawValue, forKey: Self.key)
        }
    }

    var accentColor: Color { selectedAccent.color }

    private init() {
        let raw = UserDefaults.standard.string(forKey: Self.key) ?? ""
        self.selectedAccent = OperomeAccentOption(rawValue: raw) ?? .classic
    }
}

enum OperomeTheme {
    static var accent: Color { ThemeSettings.shared.accentColor }
    static let secondaryAccent = Color.operomeTeal
    static let danger = Color.crimson

    static let screenPadding: CGFloat = 16
    static let cardPadding: CGFloat = 12
    static let gridSpacing: CGFloat = 10
    static let cardRadius: CGFloat = 16
    static let compactRadius: CGFloat = 12

    static let iconSmall: Font = .caption2.weight(.semibold)
    static let iconMedium: Font = .footnote.weight(.semibold)

    static let heroTitle: Font = .title2.weight(.bold)
    static let cardTitle: Font = .headline.weight(.semibold)
    static let bodyText: Font = .subheadline
    static let metricNumber: Font = .system(.largeTitle, design: .rounded).weight(.bold)
    static let metricNumberCompact: Font = .system(.title2, design: .rounded).weight(.bold)
    static let captionLabel: Font = .caption.weight(.semibold)

    static let metricValue: Font = metricNumber
    static let sectionTitle: Font = cardTitle

    static func initials(from name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "?" }
        let parts = trimmed.split(separator: " ").prefix(2)
        if parts.count >= 2 {
            return parts.map { String($0.prefix(1)) }.joined().uppercased()
        }
        return String(trimmed.prefix(2)).uppercased()
    }
}

struct OperomeSearchBar: View {
    @Binding var text: String
    var prompt: String = "Search cases…"
    var onSubmit: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { onSubmit?() }
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
    }
}

struct OperomeToastBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(OperomeTheme.accent.gradient, in: Capsule())
        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}

struct OperomeFloatingAddButton: View {
    let onNewCase: () -> Void
    let onQuickEmergency: () -> Void

    var body: some View {
        Menu {
            Button {
                Haptics.light()
                onNewCase()
            } label: {
                Label("New Case", systemImage: "plus.circle")
            }

            Button {
                Haptics.light()
                onQuickEmergency()
            } label: {
                Label("Quick Emergency", systemImage: "bolt.fill")
            }
        } label: {
            Image(systemName: "plus")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(OperomeTheme.accent.gradient, in: Circle())
                .shadow(color: OperomeTheme.accent.opacity(0.35), radius: 12, y: 6)
        }
        .accessibilityLabel("Add new case")
    }
}

struct ProfileAvatarView: View {
    let name: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(OperomeTheme.accent.opacity(0.18))
            Text(OperomeTheme.initials(from: name))
                .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                .foregroundStyle(OperomeTheme.accent)
        }
        .frame(width: size, height: size)
    }
}

struct NotificationStatusPill: View {
    let label: String
    let isOn: Bool

    var body: some View {
        Text("\(label): \(isOn ? "on" : "off")")
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                (isOn ? OperomeTheme.accent : Color.secondary).opacity(isOn ? 0.16 : 0.10),
                in: Capsule()
            )
            .foregroundStyle(isOn ? OperomeTheme.accent : .secondary)
    }
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = OperomeTheme.cardPadding
    var backgroundTint: Color? = nil
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: OperomeTheme.cardRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay {
                        if let backgroundTint {
                            RoundedRectangle(cornerRadius: OperomeTheme.cardRadius, style: .continuous)
                                .fill(backgroundTint.opacity(colorScheme == .dark ? 0.16 : 0.08))
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: OperomeTheme.cardRadius, style: .continuous)
                            .strokeBorder(
                                (backgroundTint ?? Color.secondary).opacity(
                                    backgroundTint != nil
                                        ? (colorScheme == .dark ? 0.30 : 0.22)
                                        : (colorScheme == .dark ? 0.24 : 0.14)
                                ),
                                lineWidth: 0.8
                            )
                    }
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.20 : 0.04), radius: 6, y: 2)
            }
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    var symbol: String = "circle.fill"
    var tint: Color = OperomeTheme.accent
    var isInteractive: Bool = false

    var body: some View {
        GlassCard(padding: 10) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: symbol)
                        .font(OperomeTheme.iconMedium)
                        .imageScale(.small)
                        .foregroundStyle(tint)
                        .symbolRenderingMode(.hierarchical)
                    Spacer(minLength: 0)
                    if isInteractive {
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                Text(value)
                    .font(OperomeTheme.metricNumberCompact)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(title)
                    .font(OperomeTheme.captionLabel)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        }
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(OperomeTheme.iconMedium)
                            .imageScale(.small)
                            .foregroundStyle(OperomeTheme.accent)
                            .symbolRenderingMode(.hierarchical)
                    }
                    Text(title)
                        .font(OperomeTheme.sectionTitle)
                }
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    var systemImage: String = "tray"
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(message)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .tint(OperomeTheme.accent)
            }
        }
    }
}

struct SpecialtyChip: View {
    let specialty: Specialty

    var body: some View {
        Label(specialty.rawValue, systemImage: specialty.symbol)
            .font(.caption.weight(.semibold))
            .symbolRenderingMode(.hierarchical)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(specialty.tint.opacity(0.14), in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(specialty.tint.opacity(0.28), lineWidth: 0.8)
            }
            .foregroundStyle(specialty.tint)
    }
}

struct RoleBadge: View {
    let role: SurgicalRole

    var body: some View {
        Label(role.shortName, systemImage: role.symbol)
            .labelStyle(.titleAndIcon)
            .font(.caption2.weight(.bold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.primary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(.tertiarySystemFill), in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(Color.secondary.opacity(0.24), lineWidth: 0.8)
            }
    }
}

struct UrgencyBadge: View {
    let urgency: CaseUrgency

    var body: some View {
        Text(urgency.rawValue.uppercased())
            .font(.caption2.weight(.bold))
            .tracking(0.5)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(urgency == .emergency ? Color.white : Color.primary)
            .background(
                urgency == .emergency ? OperomeTheme.danger : Color.secondary.opacity(0.15),
                in: Capsule()
            )
    }
}

struct CaseTagChip: View {
    let tag: CaseTag
    let isSelected: Bool
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) {
                    chipContent
                }
                .buttonStyle(.plain)
            } else {
                chipContent
            }
        }
    }

    private var chipContent: some View {
        HStack(spacing: 6) {
            Image(systemName: tag.symbol)
                .font(.caption.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .frame(width: 16)
            Text(tag.rawValue)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(OperomeTheme.accent)
            }
        }
        .foregroundStyle(isSelected ? OperomeTheme.accent : .primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
        .background(
            isSelected ? OperomeTheme.accent.opacity(0.14) : Color.secondary.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isSelected ? OperomeTheme.accent.opacity(0.35) : Color.clear, lineWidth: 1)
        }
    }
}

struct ComplicationChip: View {
    let kind: ComplicationKind
    let isSelected: Bool
    var action: (() -> Void)? = nil

    var body: some View {
        Group {
            if let action {
                Button(action: action) {
                    chipContent
                }
                .buttonStyle(.plain)
            } else {
                chipContent
            }
        }
    }

    private var chipContent: some View {
        HStack(spacing: 6) {
            Image(systemName: kind.symbol)
                .font(.caption2.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .frame(width: 14)
            Text(kind.rawValue)
                .font(.caption2.weight(.semibold))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption2)
                    .foregroundStyle(OperomeTheme.danger)
            }
        }
        .foregroundStyle(isSelected ? OperomeTheme.danger : .primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(
            isSelected ? OperomeTheme.danger.opacity(0.12) : Color.secondary.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isSelected ? OperomeTheme.danger.opacity(0.35) : Color.clear, lineWidth: 1)
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: nil)
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            width = max(width, x - spacing)
        }

        return (CGSize(width: width, height: y + rowHeight), frames)
    }
}

struct ComplexityScalePicker: View {
    @Binding var score: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Complexity")
                Spacer()
                Text("\(score)/10")
                    .font(OperomeTheme.metricNumberCompact)
                    .foregroundStyle(color(for: score))
            }
            HStack(spacing: 4) {
                ForEach(1...10, id: \.self) { level in
                    Button {
                        score = level
                        Haptics.light()
                    } label: {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(level <= score ? color(for: level) : Color.secondary.opacity(0.12))
                            .frame(height: 30)
                            .overlay {
                                if level == score {
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .strokeBorder(color(for: level), lineWidth: 2)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Complexity \(level) of 10")
                    .accessibilityAddTraits(level == score ? .isSelected : [])
                }
            }
            HStack {
                Text("Straightforward")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Highly complex")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func color(for level: Int) -> Color {
        switch level {
        case 1...3: return .mint
        case 4...6: return .orange
        default: return OperomeTheme.danger
        }
    }
}

struct OperomeFormSectionHeader: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(OperomeTheme.captionLabel)
            .foregroundStyle(OperomeTheme.accent)
            .symbolRenderingMode(.hierarchical)
            .textCase(nil)
    }
}

enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

extension View {
    func operomeScreenBackground() -> some View {
        modifier(ScreenBackgroundModifier())
    }

    func operomeScrollSurface() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.clear)
    }

    func operomeNavigationChrome() -> some View {
        toolbarBackground(.hidden, for: .navigationBar)
    }

    func operomeFormListSurface() -> some View {
        listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .listRowBackground(
                RoundedRectangle(cornerRadius: OperomeTheme.compactRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
    }
}

private struct ScreenBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
            }
    }
}
