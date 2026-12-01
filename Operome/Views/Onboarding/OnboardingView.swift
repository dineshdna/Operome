import SwiftUI

struct OnboardingView: View {
    @State private var residentName = ""
    @State private var residencyYear = ""
    @State private var defaultHospital = ""
    @State private var includeDemoCases = false
    @State private var isFinishing = false

    let onComplete: (_ name: String, _ year: String, _ hospital: String, _ includeDemoCases: Bool) async -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 36))
                            .foregroundStyle(OperomeTheme.accent)
                        Text("Welcome to Operome")
                            .font(.title2.weight(.bold))
                        Text("Your private, on-device neurosurgical operative logbook.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }

                Section("Your Profile") {
                    TextField("Resident Name (e.g., Dr. A. Sharma)", text: $residentName)
                    TextField("Residency Year (e.g., PGY-3, MCh Year 2)", text: $residencyYear)
                    TextField("Primary Hospital", text: $defaultHospital)
                }

                Section {
                    Toggle("Load Sample Demo Cases", isOn: $includeDemoCases)
                } header: {
                    Text("Starting Data")
                } footer: {
                    Text(includeDemoCases
                         ? "Seeds sample neurosurgical cases so you can explore charts and exports right away. You can clear them anytime in More."
                         : "Starts with an empty logbook and pre-loaded neurosurgical procedure templates.")
                }

                Section {
                    Button {
                        Task {
                            isFinishing = true
                            await onComplete(
                                residentName.trimmingCharacters(in: .whitespacesAndNewlines),
                                residencyYear.trimmingCharacters(in: .whitespacesAndNewlines),
                                defaultHospital.trimmingCharacters(in: .whitespacesAndNewlines),
                                includeDemoCases
                            )
                            isFinishing = false
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if isFinishing {
                                ProgressView()
                            } else {
                                Text("Get Started")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(isFinishing)
                }
            }
            .navigationTitle("Setup")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
