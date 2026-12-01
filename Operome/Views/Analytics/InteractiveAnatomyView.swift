import SwiftUI

struct InteractiveAnatomyCard: View {
    let cases: [SurgicalCaseDTO]
    let spinalRegions: [NamedCount]
    var onSelectFilter: (DashboardFilter) -> Void

    @State private var selectedRegion: AnatomyRegion = .cranial

    enum AnatomyRegion: String, CaseIterable, Identifiable {
        case cranial = "Cranial"
        case cvj = "CVJ / Occipitocervical"
        case cervical = "Cervical"
        case thoracic = "Thoracic"
        case lumbar = "Lumbar / Sacral"

        var id: String { rawValue }

        var shortLabel: String {
            switch self {
            case .cranial: return "Cranial"
            case .cvj: return "CVJ (C0–C2)"
            case .cervical: return "Cervical (C3–C7)"
            case .thoracic: return "Thoracic (T1–T12)"
            case .lumbar: return "Lumbar / Sacral"
            }
        }

        var tint: Color {
            switch self {
            case .cranial: return Specialty.cranial.tint
            case .cvj: return .purple
            case .cervical: return Specialty.spine.tint
            case .thoracic: return .indigo
            case .lumbar: return .mint
            }
        }
    }

    private func count(for region: AnatomyRegion) -> Int {
        switch region {
        case .cranial:
            return cases.filter(CaseMetrics.isCranial).count
        default:
            return spinalRegions.first(where: { $0.name == region.rawValue })?.count ?? 0
        }
    }

    private var maxCount: Int {
        max(1, AnatomyRegion.allCases.map { count(for: $0) }.max() ?? 1)
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Anatomical & Spinal Map",
                    subtitle: "Tap a region to inspect case distribution",
                    systemImage: "figure.stand"
                )

                HStack(alignment: .center, spacing: 16) {
                    // Interactive schematic column
                    VStack(spacing: 6) {
                        ForEach(AnatomyRegion.allCases) { region in
                            let regionCount = count(for: region)
                            let intensity = Double(regionCount) / Double(maxCount)
                            let isSelected = selectedRegion == region

                            Button {
                                withAnimation(.snappy) {
                                    selectedRegion = region
                                }
                                Haptics.light()
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(region.tint.opacity(0.25 + 0.65 * intensity))
                                        .frame(width: region == .cranial ? 28 : 18, height: region == .cranial ? 28 : 18)
                                        .overlay {
                                            if isSelected {
                                                Circle().strokeBorder(region.tint, lineWidth: 2)
                                            }
                                        }
                                    Text(region.shortLabel)
                                        .font(.caption.weight(isSelected ? .bold : .medium))
                                        .foregroundStyle(isSelected ? .primary : .secondary)
                                    Spacer()
                                    Text("\(regionCount)")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .foregroundStyle(region.tint)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    isSelected ? region.tint.opacity(0.14) : Color.secondary.opacity(0.06),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedRegion.rawValue)
                            .font(.subheadline.weight(.semibold))
                        Text("\(count(for: selectedRegion)) logged cases")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        onSelectFilter(selectedRegion == .cranial ? .cranial : .spine)
                    } label: {
                        Label("View Cases", systemImage: "arrow.right.circle.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(selectedRegion.tint)
                    .disabled(count(for: selectedRegion) == 0)
                }
            }
        }
    }
}
