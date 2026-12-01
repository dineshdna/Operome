import SwiftUI

struct ResidentProfileView: View {
    @Environment(AppStore.self) private var store
    @State private var draft = ResidentPreferences()
    @State private var isSaving = false

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $draft.residentName)
                TextField("Residency year", text: $draft.residencyYear, prompt: Text("PGY-3, Year 2, etc."))
                TextField("Default hospital", text: $draft.defaultHospital)
            } header: {
                Text("Profile")
            } footer: {
                Text("Your name and year appear on PDF exports and portfolio summaries.")
            }

            Section("Reminders") {
                Toggle("Daily reminder if no case logged", isOn: $draft.remindIfNoCaseToday)
                Toggle("Weekly summary", isOn: $draft.weeklySummaryEnabled)
                Toggle("Monthly summary", isOn: $draft.monthlySummaryEnabled)
            }

            Section {
                Picker("Default Surgical Role", selection: Binding(
                    get: { draft.defaultRole },
                    set: { draft.defaultRole = $0 }
                )) {
                    Text("None").tag(SurgicalRole?.none)
                    ForEach(SurgicalRole.allCases) { role in
                        Text(role.rawValue).tag(SurgicalRole?.some(role))
                    }
                }
                TextField("Default Consultant", text: $draft.defaultConsultant, prompt: Text("Optional attending name"))
            } header: {
                Text("Default Case Template")
            } footer: {
                Text("Pre-fills new cases with your usual role and attending.")
            }

            Section {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text("Save Profile")
                    }
                }
                .disabled(isSaving)
            }
        }
        .navigationTitle("Resident Profile")
        .onAppear {
            draft = store.preferences
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        await store.savePreferences(draft)
    }
}
