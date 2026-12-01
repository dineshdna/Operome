import SwiftUI

struct SpinalLevelPickerSheet: View {
    @Binding var spinalLevel: String
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLevels: Set<String> = []

    private let groups: [(title: String, levels: [String])] = [
        ("CVJ", ["C0", "C1", "C2"]),
        ("Cervical", ["C3", "C4", "C5", "C6", "C7"]),
        ("Thoracic", ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12"]),
        ("Lumbar / Sacral", ["L1", "L2", "L3", "L4", "L5", "S1"])
    ]

    private var orderedLevels: [String] {
        groups.flatMap(\.levels)
    }

    var body: some View {
        NavigationStack {
            List {
                if !selectedLevels.isEmpty {
                    Section("Preview") {
                        Text(formattedSelection)
                            .font(.headline.monospaced())
                            .foregroundStyle(OperomeTheme.accent)
                    }
                }

                ForEach(groups, id: \.title) { group in
                    Section(group.title) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 8)], spacing: 8) {
                            ForEach(group.levels, id: \.self) { level in
                                let isSelected = selectedLevels.contains(level)
                                Button {
                                    if isSelected {
                                        selectedLevels.remove(level)
                                    } else {
                                        selectedLevels.insert(level)
                                    }
                                    Haptics.light()
                                } label: {
                                    Text(level)
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            isSelected ? OperomeTheme.accent.opacity(0.20) : Color.secondary.opacity(0.10),
                                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        )
                                        .foregroundStyle(isSelected ? OperomeTheme.accent : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Spinal Level")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear") {
                        selectedLevels.removeAll()
                        spinalLevel = ""
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if !selectedLevels.isEmpty {
                            spinalLevel = formattedSelection
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                let tokens = spinalLevel
                    .replacingOccurrences(of: "–", with: "-")
                    .split(whereSeparator: { $0 == "-" || $0 == "," || $0 == " " })
                    .map { String($0).uppercased() }
                selectedLevels = Set(tokens.filter { orderedLevels.contains($0) })
            }
        }
    }

    private var formattedSelection: String {
        let sorted = orderedLevels.filter { selectedLevels.contains($0) }
        guard let first = sorted.first else { return "" }
        if sorted.count == 1 { return first }
        if sorted.count == 2 { return "\(sorted[0])-\(sorted[1])" }
        return "\(first)-\(sorted.last ?? first)"
    }
}

struct CranialApproachPickerRow: View {
    @Binding var approach: String

    private let presets = [
        "Pterional",
        "Orbitozygomatic",
        "Bifrontobasal",
        "Subtemporal",
        "Retrosigmoid",
        "Suboccipital",
        "Far Lateral",
        "Endonasal Transsphenoidal",
        "Transcallosal",
        "Burr Hole"
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(presets, id: \.self) { item in
                    let isSelected = approach.caseInsensitiveCompare(item) == .orderedSame
                    Button {
                        approach = item
                        Haptics.light()
                    } label: {
                        Text(item)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                isSelected ? OperomeTheme.accent.opacity(0.18) : Color.secondary.opacity(0.10),
                                in: Capsule()
                            )
                            .foregroundStyle(isSelected ? OperomeTheme.accent : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct NeuroGradingSheet: View {
    @Binding var gradingSummary: String
    @Environment(\.dismiss) private var dismiss

    @State private var simpson = "None"
    @State private var eor = "None"
    @State private var spetzlerMartin = 0
    @State private var huntHess = "None"
    @State private var fisher = "None"
    @State private var houseBrackmann = "None"
    @State private var asia = "None"

    private let simpsonOptions = ["None", "Grade I", "Grade II", "Grade III", "Grade IV", "Grade V"]
    private let eorOptions = ["None", "GTR (Gross Total)", "NTR (Near Total)", "STR (Subtotal)", "Biopsy"]
    private let huntHessOptions = ["None", "Grade I", "Grade II", "Grade III", "Grade IV", "Grade V"]
    private let fisherOptions = ["None", "Grade 0", "Grade 1", "Grade 2", "Grade 3", "Grade 4"]
    private let hbOptions = ["None", "Grade I", "Grade II", "Grade III", "Grade IV", "Grade V", "Grade VI"]
    private let asiaOptions = ["None", "ASIA A", "ASIA B", "ASIA C", "ASIA D", "ASIA E"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Tumor & Meningioma") {
                    Picker("Extent of Resection", selection: $eor) {
                        ForEach(eorOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Simpson Grade", selection: $simpson) {
                        ForEach(simpsonOptions, id: \.self) { Text($0).tag($0) }
                    }
                }

                Section("Vascular (SAH / AVM)") {
                    Picker("Hunt & Hess", selection: $huntHess) {
                        ForEach(huntHessOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Modified Fisher", selection: $fisher) {
                        ForEach(fisherOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Stepper("Spetzler-Martin: \(spetzlerMartin == 0 ? "None" : "Grade \(spetzlerMartin)")", value: $spetzlerMartin, in: 0...5)
                }

                Section("Cranial Nerve & Spine") {
                    Picker("House-Brackmann", selection: $houseBrackmann) {
                        ForEach(hbOptions, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("ASIA Impairment", selection: $asia) {
                        ForEach(asiaOptions, id: \.self) { Text($0).tag($0) }
                    }
                }

                if !builtSummary.isEmpty {
                    Section("Summary Preview") {
                        Text(builtSummary)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(OperomeTheme.accent)
                    }
                }
            }
            .navigationTitle("Neurosurgical Grading")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear") {
                        gradingSummary = ""
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        gradingSummary = builtSummary
                        Haptics.success()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var builtSummary: String {
        var parts: [String] = []
        if eor != "None" { parts.append("EOR: \(eor)") }
        if simpson != "None" { parts.append("Simpson \(simpson)") }
        if huntHess != "None" { parts.append("Hunt & Hess \(huntHess)") }
        if fisher != "None" { parts.append("mFisher \(fisher)") }
        if spetzlerMartin > 0 { parts.append("Spetzler-Martin \(spetzlerMartin)") }
        if houseBrackmann != "None" { parts.append("HB \(houseBrackmann)") }
        if asia != "None" { parts.append(asia) }
        return parts.joined(separator: " · ")
    }
}

struct ICD10PickerSheet: View {
    @Binding var selectedCode: String
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filtered: [ICD10CodeEntry] {
        ICD10NeurosurgeryCatalog.search(query)
    }

    var body: some View {
        NavigationStack {
            List(filtered) { entry in
                Button {
                    selectedCode = "\(entry.code) — \(entry.title)"
                    Haptics.light()
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(entry.code)
                                .font(.subheadline.weight(.bold).monospaced())
                                .foregroundStyle(OperomeTheme.accent)
                            Spacer()
                            Text(entry.specialty.rawValue)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Text(entry.title)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                    }
                    .padding(.vertical, 2)
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $query, prompt: "Search ICD-10 code or diagnosis")
            .navigationTitle("Neurosurgery ICD-10")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
