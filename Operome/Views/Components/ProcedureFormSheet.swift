import SwiftUI

struct ProcedureFormSheet: View {
    enum Mode {
        case add
        case edit(ProcedureDTO)

        var title: String {
            switch self {
            case .add: return "Add Procedure"
            case .edit: return "Edit Procedure"
            }
        }
    }

    let mode: Mode
    var onSave: (String, Specialty) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var category: Specialty

    init(mode: Mode, onSave: @escaping (String, Specialty) -> Void) {
        self.mode = mode
        self.onSave = onSave
        switch mode {
        case .add:
            _name = State(initialValue: "")
            _category = State(initialValue: .cranial)
        case .edit(let procedure):
            _name = State(initialValue: procedure.name)
            _category = State(initialValue: procedure.category)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Procedure name") {
                    TextField("e.g. Craniotomy, TLIF, VP Shunt", text: $name)
                }

                Section {
                    Picker("Specialty", selection: $category) {
                        ForEach(Specialty.allCases) { specialty in
                            Label(specialty.rawValue, systemImage: specialty.symbol)
                                .tag(specialty)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Specialty / subsection")
                } footer: {
                    Text("Choose the neurosurgery domain this procedure belongs to.")
                }
            }
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(name, category)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ProcedureRowView: View {
    let procedure: ProcedureDTO

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: procedure.category.symbol)
                .font(OperomeTheme.iconMedium)
                .imageScale(.small)
                .foregroundStyle(procedure.category.tint)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(procedure.name)
                Text(procedure.category.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if procedure.isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }

            if procedure.isCustom {
                Text("Custom")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.12), in: Capsule())
            }
        }
    }
}
