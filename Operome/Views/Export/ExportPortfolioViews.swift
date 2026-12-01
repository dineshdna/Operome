import SwiftUI

struct ExportView: View {
    @Environment(AppStore.self) private var store
    @State private var viewModel = ExportViewModel()
    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showAdvancedFilters = false
    @State private var executiveSummary: String?
    @State private var isGeneratingSummary = false
    @State private var summaryError: String?

    private var filteredCount: Int {
        viewModel.filteredCount(from: store.cases)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                aiExecutiveSummaryCard
                rangeSection
                formatSection
                contentSection
                advancedFiltersSection

                if let message = viewModel.errorMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(OperomeTheme.danger)
                        .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 100)
        }
        .operomeScrollSurface()
        .operomeNavigationChrome()
        .navigationTitle("Export")
        .navigationBarTitleDisplayMode(.inline)
        .operomeScreenBackground()
        .safeAreaInset(edge: .bottom) {
            exportFooter
        }
        .sheet(isPresented: $showShare) {
            if let shareURL {
                ShareSheet(items: [shareURL])
            }
        }
        .onAppear {
            if viewModel.rangePreset == .allCases {
                viewModel.applyPreset(.allCases)
            }
        }
    }

    private var summaryCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Ready to Share",
                    subtitle: "Choose a format, then share via AirDrop, Files, or Mail",
                    systemImage: "square.and.arrow.up"
                )
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(filteredCount)")
                        .font(OperomeTheme.metricNumber)
                        .foregroundStyle(OperomeTheme.accent)
                    Text(filteredCount == 1 ? "case" : "cases")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                Text(viewModel.rangeSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if filteredCount == 0 {
                    Text("Adjust the date range or filters below to include cases.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var aiExecutiveSummaryCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "AI Executive Summary",
                    subtitle: "Optional cover paragraph for your exported portfolio",
                    systemImage: "sparkles"
                )

                HStack(spacing: 10) {
                    Button {
                        Task { await generateExecutiveSummary() }
                    } label: {
                        Label(executiveSummary == nil ? "Draft Summary" : "Regenerate", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(OperomeTheme.accent)
                    .disabled(isGeneratingSummary || filteredCount == 0)

                    if let executiveSummary {
                        Button {
                            UIPasteboard.general.string = executiveSummary
                            Haptics.success()
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if isGeneratingSummary {
                    ProgressView("Drafting executive summary…")
                        .font(.subheadline)
                } else if let summaryError {
                    Text(summaryError)
                        .font(.caption)
                        .foregroundStyle(OperomeTheme.danger)
                } else if let executiveSummary {
                    Text(executiveSummary)
                        .font(.subheadline)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private func generateExecutiveSummary() async {
        isGeneratingSummary = true
        summaryError = nil
        defer { isGeneratingSummary = false }
        do {
            let filtered = viewModel.filteredCases(from: store.cases)
            executiveSummary = try await OperomeAIAnalyzer.shared.generatePortfolioExecutiveSummary(
                cases: filtered,
                rangeSummary: viewModel.rangeSummary
            )
            Haptics.success()
        } catch {
            summaryError = error.localizedDescription
        }
    }

    private var rangeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Date Range", systemImage: "calendar")
            FlowLayout {
                ForEach(ExportViewModel.RangePreset.allCases) { preset in
                    Button {
                        viewModel.applyPreset(preset)
                        if preset == .custom {
                            showAdvancedFilters = true
                        }
                    } label: {
                        Text(preset.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                viewModel.rangePreset == preset
                                    ? OperomeTheme.accent.opacity(0.16)
                                    : Color.secondary.opacity(0.10),
                                in: Capsule()
                            )
                            .foregroundStyle(viewModel.rangePreset == preset ? OperomeTheme.accent : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Format", subtitle: "Pick how you want to share the logbook", systemImage: "doc")
            Picker("Accreditation Template", selection: $viewModel.preset) {
                ForEach(ExportViewModel.AccreditationPreset.allCases) { preset in
                    Text(preset.rawValue).tag(preset)
                }
            }
            .pickerStyle(.menu)
            VStack(spacing: 10) {
                ForEach(ExportViewModel.ExportFormat.allCases) { format in
                    ExportFormatOption(
                        format: format,
                        isSelected: viewModel.format == format
                    ) {
                        viewModel.format = format
                        Haptics.light()
                    }
                }
            }
        }
    }

    private var contentSection: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Include in Export", systemImage: "text.append")
                Toggle("Learning notes", isOn: $viewModel.includeLearningNotes)
                Toggle("Outcomes & complications", isOn: $viewModel.includeOutcomes)
                Toggle("Redact patient IDs (UHID / Initials)", isOn: $viewModel.redactPatientIDs)
            }
        }
    }

    private var advancedFiltersSection: some View {
        DisclosureGroup(isExpanded: $showAdvancedFilters) {
            advancedFiltersContent
                .padding(.top, 8)
        } label: {
            advancedFiltersLabel
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var advancedFiltersContent: some View {
        if viewModel.rangePreset == .custom {
            customDateFilters
        }
        TextField("Hospital contains", text: $viewModel.hospital)
            .textInputAutocapitalization(.words)
        Picker("Specialty", selection: $viewModel.specialty) {
            Text("All").tag(Specialty?.none)
            ForEach(Specialty.allCases) { Text($0.rawValue).tag(Optional($0)) }
        }
        Picker("Role", selection: $viewModel.role) {
            Text("All").tag(SurgicalRole?.none)
            ForEach(SurgicalRole.allCases) { Text($0.rawValue).tag(Optional($0)) }
        }
        Picker("Urgency", selection: $viewModel.urgency) {
            Text("All").tag(CaseUrgency?.none)
            ForEach(CaseUrgency.allCases) { Text($0.rawValue).tag(Optional($0)) }
        }
    }

    private var customDateFilters: some View {
        Group {
            DatePicker("From", selection: Binding(
                get: { viewModel.dateFrom ?? Calendar.current.date(byAdding: .year, value: -1, to: .now)! },
                set: { viewModel.dateFrom = $0 }
            ), displayedComponents: .date)
            Toggle("Use From date", isOn: Binding(
                get: { viewModel.dateFrom != nil },
                set: { viewModel.dateFrom = $0 ? (viewModel.dateFrom ?? .now) : nil }
            ))
            DatePicker("To", selection: Binding(
                get: { viewModel.dateTo ?? .now },
                set: { viewModel.dateTo = $0 }
            ), displayedComponents: .date)
            Toggle("Use To date", isOn: Binding(
                get: { viewModel.dateTo != nil },
                set: { viewModel.dateTo = $0 ? (viewModel.dateTo ?? .now) : nil }
            ))
        }
    }

    private var advancedFiltersLabel: some View {
        HStack {
            SectionHeader(title: "Advanced Filters", systemImage: "line.3.horizontal.decrease.circle")
            if viewModel.hasAdvancedFilters {
                Text("Active")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(OperomeTheme.accent.opacity(0.14), in: Capsule())
                    .foregroundStyle(OperomeTheme.accent)
            }
        }
    }

    private var exportFooter: some View {
        VStack(spacing: 8) {
            Button {
                Task { await export() }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isExporting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text(viewModel.exportButtonTitle(caseCount: filteredCount))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(OperomeTheme.accent)
            .disabled(viewModel.isExporting || filteredCount == 0)

            Text("Opens the iOS share sheet so you can save or send the file.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, OperomeTheme.screenPadding)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial)
    }

    private func export() async {
        viewModel.isExporting = true
        defer { viewModel.isExporting = false }
        viewModel.errorMessage = nil
        let cases = viewModel.filteredCases(from: store.cases)
        do {
            let url: URL
            switch viewModel.format {
            case .pdf:
                url = try await ExportService.exportPDF(
                    cases: cases,
                    residentName: store.preferences.pdfSubtitle,
                    includeLearning: viewModel.includeLearningNotes,
                    includeOutcomes: viewModel.includeOutcomes,
                    redactPatientIDs: viewModel.redactPatientIDs,
                    preset: viewModel.preset
                )
            case .csv:
                url = try await ExportService.exportCSV(
                    cases: cases,
                    includeLearning: viewModel.includeLearningNotes,
                    includeOutcomes: viewModel.includeOutcomes,
                    redactPatientIDs: viewModel.redactPatientIDs,
                    preset: viewModel.preset
                )
            case .excel:
                url = try await ExportService.exportExcelCompatible(
                    cases: cases,
                    includeLearning: viewModel.includeLearningNotes,
                    includeOutcomes: viewModel.includeOutcomes,
                    redactPatientIDs: viewModel.redactPatientIDs,
                    preset: viewModel.preset
                )
            }
            shareURL = url
            showShare = true
            Haptics.success()
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

private struct ExportFormatOption: View {
    let format: ExportViewModel.ExportFormat
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: format.symbol)
                    .font(.title3)
                    .foregroundStyle(isSelected ? OperomeTheme.accent : .secondary)
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(format.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(format.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? OperomeTheme.accent : Color.secondary.opacity(0.6))
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected ? OperomeTheme.accent.opacity(0.35) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct PortfolioView: View {
    @Environment(AppStore.self) private var store
    @State private var portfolioPDFURL: URL?
    @State private var showPortfolioShare = false
    @State private var isExportingPortfolio = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Surgical Portfolio", subtitle: "Residency-ready operative summary", systemImage: "doc.richtext")
                        Text("ACGME-style counts and NMC-compatible procedure tallies generated from your log.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                procedureCountsCard
                roleSummaryCard
                consultantSignatureCard

                Button {
                    Task { await exportPortfolio() }
                } label: {
                    Label(isExportingPortfolio ? "Generating Portfolio PDF…" : "Export Portfolio PDF (with Signatures)", systemImage: "doc.richtext")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(OperomeTheme.accent)
                .disabled(isExportingPortfolio || store.cases.isEmpty)

                NavigationLink {
                    ExportView()
                } label: {
                    Label("Export Case-by-Case Logbook", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(OperomeTheme.accent)
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .operomeScrollSurface()
        .operomeNavigationChrome()
        .navigationTitle("Portfolio")
        .navigationBarTitleDisplayMode(.large)
        .operomeScreenBackground()
        .sheet(isPresented: $showPortfolioShare) {
            if let portfolioPDFURL {
                ShareSheet(items: [portfolioPDFURL])
            }
        }
    }

    private func exportPortfolio() async {
        isExportingPortfolio = true
        defer { isExportingPortfolio = false }
        if let url = try? await ExportService.exportPortfolioPDF(
            cases: store.cases,
            metrics: store.dashboardMetrics,
            consultants: store.analytics.byConsultant,
            residentName: store.preferences.pdfSubtitle
        ) {
            portfolioPDFURL = url
            showPortfolioShare = true
            Haptics.success()
        }
    }

    private var procedureCountsCard: some View {
        let counts = Dictionary(grouping: store.cases, by: \.procedureName)
            .map { NamedCount(name: $0.key, count: $0.value.count) }
            .filter { !$0.name.isEmpty }
            .sorted { $0.count > $1.count }

        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Procedure Counts", systemImage: "list.number")
                ForEach(counts.prefix(15)) { item in
                    HStack {
                        Text(item.name)
                        Spacer()
                        Text("\(item.count)")
                            .fontWeight(.bold)
                            .foregroundStyle(OperomeTheme.accent)
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var roleSummaryCard: some View {
        let metrics = store.dashboardMetrics
        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "ACGME-style Role Summary", systemImage: "person.crop.rectangle.stack")
                detail("Observer / Scrubbed", "\(metrics.scrubbedCases)")
                detail("Assistant", "\(metrics.assistedCases)")
                detail("Primary / Independent", "\(metrics.independentCases)")
                detail("Total Cases", "\(metrics.totalCases)")
                detail("Total Hours", DateFormatting.hours(metrics.totalOperativeHours))
            }
        }
    }

    private var consultantSignatureCard: some View {
        let consultants = store.analytics.byConsultant
        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Consultant Verification", subtitle: "Signature lines for printed log", systemImage: "signature")
                ForEach(consultants.prefix(6)) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(item.name) — \(item.count) cases")
                            .font(.subheadline.weight(.semibold))
                        RoundedRectangle(cornerRadius: 1)
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [4]))
                            .foregroundStyle(.secondary)
                            .frame(height: 28)
                        Text("Signature / Date")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.subheadline)
    }
}
