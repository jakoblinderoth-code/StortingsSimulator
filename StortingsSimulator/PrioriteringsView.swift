//
//  PrioriteringsView.swift
//  Stortingssimulator
//
//  Created by Jakob on 23/04/2026.
//


import SwiftUI
import Charts

/// Lets the user adjust political priorities with sliders.
struct PrioritiesView: View {
    @Bindable var simulator: Simulator
    @Binding var selectedTab: AppTab
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Introduksjon
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedText.string("priorities.title", language: appLanguage))
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(LocalizedText.string("priorities.subtitle", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(LocalizedText.string("priorities.caption", language: appLanguage))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if simulator.showsElectionResult2025 {
                            Label(LocalizedText.string("priorities.electionResult", language: appLanguage), systemImage: "checkmark.seal.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                    LiveParliamentStatusCard(
                        simulator: simulator,
                        language: appLanguage,
                        buildCoalition: {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                selectedTab = .negotiations
                            }
                        }
                    )
                    .padding(.horizontal)

                    ScenarioPickerCard(
                        simulator: simulator,
                        language: appLanguage
                    )
                    .padding(.horizontal)
                    // Main loop controls: revenue side, political direction, then spending priorities.
                    PrioritySlider(
                        iconName: "banknote",
                        title: LocalizedText.string("slider.tax.title", language: appLanguage),
                        description: LocalizedText.string("slider.tax.desc", language: appLanguage),
                        detailText: LocalizedText.string("slider.tax.detail", language: appLanguage),
                        value: binding(for: \.taxLevel),
                        referenceValue: Simulator.statsbudsjett2026Priorities.taxLevel,
                        affectedCategories: [.businessAndTaxIncentives, .welfareAndInclusion],
                        color: .blue
                    )

                    PrioritySlider(
                        iconName: "scale.3d",
                        title: LocalizedText.string("slider.ideology.title", language: appLanguage),
                        description: LocalizedText.string("slider.ideology.desc", language: appLanguage),
                        detailText: LocalizedText.string("slider.ideology.detail", language: appLanguage),
                        value: binding(for: \.ideologicalPosition),
                        referenceValue: Simulator.statsbudsjett2026Priorities.ideologicalPosition,
                        affectedCategories: [.businessAndTaxIncentives, .welfareAndInclusion],
                        color: .purple
                    )

                    CompactBudgetPriorityCard(
                        simulator: simulator,
                        language: appLanguage
                    )
                    .padding(.horizontal)

                    AdvancedBudgetToolsCard(
                        simulator: simulator,
                        language: appLanguage,
                        totalBudgetBinding: totalBudgetBinding
                    )
                    .padding(.horizontal)
                    
                    // Live oppsummering
                    if !simulator.topThreeMatchingParties.isEmpty {
                        TopThreeMatchView(
                            parties: simulator.topThreeMatchingParties,
                            showsElectionResult: simulator.showsElectionResult2025
                        )
                            .padding(.horizontal)
                            .padding(.top, 12)
                    }

                    ModelConfidenceCard(
                        confidence: simulator.modelConfidence,
                        language: appLanguage
                    )
                    .padding(.horizontal)
                    
                    Button {
                        withAnimation {
                            simulator.useElectionResult2025()
                            selectedTab = .results
                        }
                    } label: {
                        Label(LocalizedText.string("button.use2025", language: appLanguage), systemImage: "calendar.badge.clock")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal)

                    Text(appLanguage == .norwegian ? "Bruker 2025-resultatet som startpunkt, men beholder dine slider- og budsjettendringer." : "Uses the 2025 result as the starting point, while keeping your slider and budget changes.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal)

                    Button {
                        withAnimation {
                            simulator.reset()
                        }
                    } label: {
                        Label(LocalizedText.string("button.resetBaseline", language: appLanguage), systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .padding(.horizontal)
                    .padding(.top, 8)

                    Text(appLanguage == .norwegian ? "Nullstiller alle endringer og viser det eksakte 2025-resultatet." : "Clears all changes and shows the exact 2025 result.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle(LocalizedText.string("nav.simulator", language: appLanguage))
        }
    }

    private func binding(for keyPath: ReferenceWritableKeyPath<Simulator, Double>) -> Binding<Double> {
        Binding(
            get: { simulator[keyPath: keyPath] },
            set: { simulator.updatePriority(keyPath, to: $0) }
        )
    }

    private var totalBudgetBinding: Binding<Double> {
        Binding(
            get: { simulator.totalBudget },
            set: { simulator.updateTotalBudget(to: $0) }
        )
    }
}

private struct LiveParliamentStatusCard: View {
    @Bindable var simulator: Simulator
    let language: AppLanguage
    let buildCoalition: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 13)

    private var seatSequence: [Party] {
        simulator.seatDistribution.seatDetails.flatMap { detail in
            Array(repeating: detail.party, count: detail.totalSeats)
        }
    }

    private var leadingParties: [SeatDetail] {
        Array(simulator.seatDistribution.seatDetails.prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label(language == .norwegian ? "Live mandatfordeling" : "Live seat distribution", systemImage: "building.columns.fill")
                    .font(.headline)
                Spacer()
                Text("\(simulator.seatDistribution.totalSeats) / 169")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(seatSequence.enumerated()), id: \.offset) { _, party in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(party.color)
                        .frame(height: 8)
                        .accessibilityHidden(true)
                }
            }

            HStack(spacing: 10) {
                ForEach(leadingParties) { detail in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(detail.party.color)
                            .frame(width: 8, height: 8)
                        Text("\(detail.party.shortName) \(detail.totalSeats)")
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Button(action: buildCoalition) {
                Label(language == .norwegian ? "Bygg koalisjon" : "Build coalition", systemImage: "person.3.sequence.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(language == .norwegian ? "Gå til koalisjonsbyggeren" : "Go to coalition builder")
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

private struct CompactBudgetPriorityCard: View {
    @Bindable var simulator: Simulator
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(language == .norwegian ? "Budsjettprioriteringer" : "Budget priorities", systemImage: "chart.pie.fill")
                .font(.headline)

            Text(language == .norwegian
                 ? "Juster utgiftssiden direkte. Når én post økes, presses andre poster ned innenfor samme ramme."
                 : "Adjust spending directly. Raising one line pushes other lines down inside the same frame.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(BudgetCategory.allCases) { category in
                    CompactBudgetPriorityRow(
                        simulator: simulator,
                        category: category,
                        language: language
                    )
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct CompactBudgetPriorityRow: View {
    @Bindable var simulator: Simulator
    let category: BudgetCategory
    let language: AppLanguage

    private var value: Double {
        simulator.budgetPostAdjustment(for: category)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(localizedBudgetCategory)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(adjustmentLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(category.color)
                    .lineLimit(1)
            }

            Slider(
                value: Binding(
                    get: { simulator.budgetPostAdjustment(for: category) },
                    set: { simulator.updateBudgetPostAdjustment(for: category, to: $0) }
                ),
                in: 0...1
            )
            .tint(category.color)
            .accessibilityLabel(localizedBudgetCategory)
            .accessibilityValue("\(Int((value * 100).rounded())) percent. \(adjustmentLabel)")
        }
    }

    private var localizedBudgetCategory: String {
        switch category {
        case .healthAndCare:
            return LocalizedText.string("budget.category.healthAndCare", language: language)
        case .climateAndEnvironment:
            return LocalizedText.string("budget.category.climateAndEnvironment", language: language)
        case .educationAndResearch:
            return LocalizedText.string("budget.category.educationAndResearch", language: language)
        case .transportAndRegionalPolicy:
            return LocalizedText.string("budget.category.transportAndRegionalPolicy", language: language)
        case .defenseAndPreparedness:
            return LocalizedText.string("budget.category.defenseAndPreparedness", language: language)
        case .policeAndJustice:
            return LocalizedText.string("budget.category.policeAndJustice", language: language)
        case .businessAndTaxIncentives:
            return LocalizedText.string("budget.category.businessAndTaxIncentives", language: language)
        case .welfareAndInclusion:
            return LocalizedText.string("budget.category.welfareAndInclusion", language: language)
        }
    }

    private var adjustmentLabel: String {
        if abs(value - 0.5) < 0.03 {
            return language == .norwegian ? "Nøytral" : "Neutral"
        }
        if value > 0.62 {
            return language == .norwegian ? "Høyere prioritet" : "Higher priority"
        }
        if value > 0.53 {
            return language == .norwegian ? "Litt høyere" : "Slightly higher"
        }
        if value < 0.38 {
            return language == .norwegian ? "Lavere prioritet" : "Lower priority"
        }
        return language == .norwegian ? "Litt lavere" : "Slightly lower"
    }
}

private struct AdvancedBudgetToolsCard: View {
    @Bindable var simulator: Simulator
    let language: AppLanguage
    let totalBudgetBinding: Binding<Double>

    var body: some View {
        DisclosureGroup {
            VStack(spacing: 16) {
                BudgetImpactMatrixView(simulator: simulator)
                BudgetMenuView(
                    simulator: simulator,
                    posts: simulator.budgetDistribution,
                    consequences: simulator.budgetConsequences,
                    total: simulator.totalBudget,
                    basis2026: Simulator.statsbudsjett2026Total,
                    totalBinding: totalBudgetBinding,
                    comparisons: simulator.budgetComparison2026,
                    referencePosts: simulator.statsbudsjett2026Reference
                )
            }
            .padding(.top, 12)
        } label: {
            Label(language == .norwegian ? "Avanserte budsjettverktøy" : "Advanced budget tools", systemImage: "slider.horizontal.below.square.filled.and.square")
                .font(.headline)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct PartyGuideEntryCard: View {
    let appLanguage: AppLanguage

    var body: some View {
        NavigationLink {
            PartyProgramListView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 42, height: 42)
                    .background(Color.blue.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(appLanguage == .norwegian ? "Partiguider" : "Party guides")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(appLanguage == .norwegian ? "Søk og les partiprogrammene før du justerer prioriteringene." : "Search and read party programs before adjusting priorities.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(appLanguage == .norwegian ? "Åpne partiguider" : "Open party guides")
    }
}

private struct ScenarioPickerCard: View {
    @Bindable var simulator: Simulator
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(language == .norwegian ? "Raske scenarioer" : "Quick scenarios", systemImage: "sparkles")
                .font(.headline)

            Text(language == .norwegian ? "Test et realistisk startpunkt med ett trykk. Du kan finjustere sliderne etterpå." : "Try a realistic starting point with one tap. You can fine-tune the sliders afterwards.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(PriorityScenario.allCases) { scenario in
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            simulator.applyScenario(scenario)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: scenario.systemImage)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.blue)

                            Text(scenario.title(language: language))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.75)

                            Text(scenario.subtitle(language: language))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(scenario.title(language: language))
                    .accessibilityHint(scenario.subtitle(language: language))
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ModelConfidenceCard: View {
    let confidence: ModelConfidence
    let language: AppLanguage

    private var color: Color {
        switch confidence {
        case .high: return .green
        case .medium: return .orange
        case .low: return .red
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "waveform.path.ecg.rectangle")
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(confidence.title(language: language))
                    .font(.headline)
                Text(confidence.explanation(language: language))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct FirstVisitHintCard: View {
    let title: String
    let bodyText: String
    let systemImage: String
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.blue)
                .frame(width: 34, height: 34)
                .background(Color.blue.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(bodyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: dismiss) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct OpeningStoryReplayCard: View {
    let appLanguage: AppLanguage
    let startOpeningStory: () -> Void

    var body: some View {
        Button(action: startOpeningStory) {
            HStack(spacing: 14) {
                Image(systemName: "play.rectangle.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.purple)
                    .frame(width: 42, height: 42)
                    .background(Color.purple.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(appLanguage == .norwegian ? "Start introduksjonen på nytt" : "Replay the introduction")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(appLanguage == .norwegian ? "Se den korte gjennomgangen av Stortinget, koalisjoner og flertall igjen." : "Watch the short walkthrough of parliament, coalitions, and majorities again.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "arrow.clockwise")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(appLanguage == .norwegian ? "Start introduksjonen på nytt" : "Replay the introduction")
    }
}

/// Reusable slider component for political priorities.
struct PrioritySlider: View {
    let iconName: String
    let title: String
    let description: String
    let detailText: String?
    @Binding var value: Double
    let referenceValue: Double
    let affectedCategories: [BudgetCategory]
    let color: Color
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    init(
        iconName: String,
        title: String,
        description: String,
        detailText: String? = nil,
        value: Binding<Double>,
        referenceValue: Double,
        affectedCategories: [BudgetCategory],
        color: Color
    ) {
        self.iconName = iconName
        self.title = title
        self.description = description
        self.detailText = detailText
        self._value = value
        self.referenceValue = referenceValue
        self.affectedCategories = affectedCategories
        self.color = color
    }

    private var showsReference: Bool {
        abs(value - referenceValue) < 0.01
    }

    private var markerValue: Double {
        showsReference ? referenceValue : value
    }

    private var levelText: String {
        let avvik = value - referenceValue
        if abs(avvik) < 0.03 {
            return LocalizedText.string("baseline.match", language: appLanguage)
        } else if avvik > 0.22 {
            return LocalizedText.string("baseline.higherStrong", language: appLanguage)
        } else if avvik > 0 {
            return LocalizedText.string("baseline.higher", language: appLanguage)
        } else if avvik < -0.22 {
            return LocalizedText.string("baseline.lowerStrong", language: appLanguage)
        } else {
            return LocalizedText.string("baseline.lower", language: appLanguage)
        }
    }

    private func localizedBudgetCategory(_ category: BudgetCategory) -> String {
        switch category {
        case .healthAndCare:
            return LocalizedText.string("budget.category.healthAndCare", language: appLanguage)
        case .climateAndEnvironment:
            return LocalizedText.string("budget.category.climateAndEnvironment", language: appLanguage)
        case .educationAndResearch:
            return LocalizedText.string("budget.category.educationAndResearch", language: appLanguage)
        case .transportAndRegionalPolicy:
            return LocalizedText.string("budget.category.transportAndRegionalPolicy", language: appLanguage)
        case .defenseAndPreparedness:
            return LocalizedText.string("budget.category.defenseAndPreparedness", language: appLanguage)
        case .policeAndJustice:
            return LocalizedText.string("budget.category.policeAndJustice", language: appLanguage)
        case .businessAndTaxIncentives:
            return LocalizedText.string("budget.category.businessAndTaxIncentives", language: appLanguage)
        case .welfareAndInclusion:
            return LocalizedText.string("budget.category.welfareAndInclusion", language: appLanguage)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 32)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let detailText, !detailText.isEmpty {
                        Text(detailText)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                
                Spacer()
                
                Text(levelText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
                    .multilineTextAlignment(.trailing)
            }
            
            Slider(value: $value, in: 0...1)
                .tint(color)
                .accessibilityLabel(title)
                .accessibilityValue("\(Int((value * 100).rounded())) percent. \(levelText)")

            GeometryReader { geometry in
                let labelWidth: CGFloat = 128
                let xPosition = min(
                    max(labelWidth / 2, geometry.size.width * markerValue),
                    geometry.size.width - (labelWidth / 2)
                )

                VStack(spacing: 4) {
                    Capsule()
                        .fill(color)
                        .frame(width: 56, height: 3)

                    Text(showsReference ? LocalizedText.string("baseline.budget2026", language: appLanguage) : LocalizedText.string("baseline.yourPriorities", language: appLanguage))
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(showsReference ? .secondary : color)
                        .frame(width: labelWidth)
                        .multilineTextAlignment(.center)
                }
                .position(x: xPosition, y: 14)
            }
            .frame(height: 32)

            if !affectedCategories.isEmpty {
                Text(
                    String(
                        format: LocalizedText.string("baseline.budgetLinks", language: appLanguage),
                        affectedCategories.map(localizedBudgetCategory).joined(separator: ", ")
                    )
                )
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

struct BudgetImpactMatrixView: View {
    let simulator: Simulator
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var metrics: [BudgetImpactMetric] {
        let greenShift = simulator.environmentalSpending
        let industrySensitivity = (simulator.marketLiberalism * 0.35) + ((1.0 - simulator.districtPriority) * 0.18)
        let oilRevenueRisk = min(1.0, max(0.0, (greenShift - 0.35) * 1.25 + (simulator.internationalCooperation * 0.18)))
        let industrialFriction = min(1.0, max(0.0, (greenShift - 0.42) * 1.05 + industrySensitivity))
        let climateInvestment = min(1.0, max(0.0, greenShift * 0.82 + simulator.budgetPostAdjustment(for: .climateAndEnvironment) * 0.18))

        return [
            BudgetImpactMetric(
                id: "climate",
                title: appLanguage == .norwegian ? "Klima" : "Climate",
                value: climateInvestment,
                color: .green,
                systemImage: "leaf.fill"
            ),
            BudgetImpactMetric(
                id: "oil",
                title: appLanguage == .norwegian ? "Oljerisiko" : "Oil risk",
                value: oilRevenueRisk,
                color: .orange,
                systemImage: "fuelpump.fill"
            ),
            BudgetImpactMetric(
                id: "industry",
                title: appLanguage == .norwegian ? "Industrifriksjon" : "Industry friction",
                value: industrialFriction,
                color: .red,
                systemImage: "building.2.fill"
            )
        ]
    }

    private var summary: String {
        let risk = Int(((metrics.first { $0.id == "oil" }?.value ?? 0) * 100).rounded())
        let friction = Int(((metrics.first { $0.id == "industry" }?.value ?? 0) * 100).rounded())
        return appLanguage == .norwegian
            ? "Grønnere prioritering gir \(risk)% oljerisiko og \(friction)% industrifriksjon i modellen."
            : "A greener priority produces \(risk)% oil-revenue risk and \(friction)% industrial friction in the model."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(appLanguage == .norwegian ? "Budsjettmatrise" : "Budget matrix", systemImage: "square.grid.3x3.fill")
                .font(.headline)

            Text(appLanguage == .norwegian
                ? "Flytt klimaskyveren og se hvordan modellen flytter penger, inntektsrisiko og konflikt med industripartier."
                : "Move the climate slider to see how the model shifts spending, revenue risk, and friction with industry-oriented parties.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Chart(metrics) { metric in
                BarMark(
                    x: .value("Level", metric.value),
                    y: .value("Metric", metric.title)
                )
                .foregroundStyle(metric.color)
                .annotation(position: .trailing) {
                    Text("\(Int((metric.value * 100).rounded()))%")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 112)
            .chartXScale(domain: 0...1)
            .chartXAxis {
                AxisMarks(values: [0, 0.5, 1.0]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text("\(Int(number * 100))%")
                        }
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(summary)

            HStack(spacing: 10) {
                ForEach(metrics) { metric in
                    Label(metric.title, systemImage: metric.systemImage)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(metric.color)
                        .lineLimit(2)
                        .minimumScaleFactor(0.70)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(summary)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BudgetImpactMetric: Identifiable {
    let id: String
    let title: String
    let value: Double
    let color: Color
    let systemImage: String
}

struct GovernmentMissionView: View {
    let appLanguage: AppLanguage
    let showCoalitionBuilder: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(LocalizedText.string("onboarding.title", language: appLanguage))
                .font(.title3.weight(.bold))

            Text(LocalizedText.string("onboarding.subtitle", language: appLanguage))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Label(LocalizedText.string("onboarding.step1", language: appLanguage), systemImage: "slider.horizontal.3")
                Label(LocalizedText.string("onboarding.step2", language: appLanguage), systemImage: "person.3.sequence.fill")
                Label(LocalizedText.string("onboarding.step3", language: appLanguage), systemImage: "checkmark.shield")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            Button(action: showCoalitionBuilder) {
                Label(LocalizedText.string("onboarding.jump", language: appLanguage), systemImage: "building.columns.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(
            LinearGradient(
                colors: [.indigo.opacity(0.12), .blue.opacity(0.08), .mint.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// Shows the best current party matches.
struct TopThreeMatchView: View {
    let parties: [PartySupport]
    let showsElectionResult: Bool
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var title: String {
        showsElectionResult
            ? LocalizedText.string("priorities.topThreeElectionResult", language: appLanguage)
            : LocalizedText.string("priorities.topThree", language: appLanguage)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            ForEach(Array(parties.enumerated()), id: \.element.id) { index, support in
                MatchRow(support: support, rank: index + 1)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct MatchRow: View {
    let support: PartySupport
    let rank: Int
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(support.party.color)
                    .frame(width: 46, height: 46)

                Text(support.party.shortName)
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: LocalizedText.string("priorities.place", language: appLanguage), rank))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(support.party.name)
                    .font(.headline)
                Text(String(format: LocalizedText.string("priorities.leader", language: appLanguage), support.party.leader))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(support.percentage, specifier: "%.1f")%")
                .font(.headline)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
    }
}

struct BudgetMenuView: View {
    @Bindable var simulator: Simulator
    let posts: [BudgetPost]
    let consequences: [BudgetConsequence]
    let total: Double
    let basis2026: Double
    let totalBinding: Binding<Double>
    let comparisons: [BudgetComparison]
    let referencePosts: [ActualBudgetPost]
    @State private var visDetaljer = false
    @State private var selectedSection: BudgetMenuSection = .overview
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private func amountLabel(_ value: Double) -> String {
        "\(Int(value)) \(LocalizedText.string("results.billionsShort", language: appLanguage))"
    }

    private func localizedBudgetPostName(_ name: String) -> String {
        switch name {
        case "Health and care":
            return appLanguage == .norwegian ? "Helse og omsorg" : name
        case "Climate and environment":
            return appLanguage == .norwegian ? "Klima og miljø" : name
        case "Education and research":
            return appLanguage == .norwegian ? "Utdanning og forskning" : name
        case "Transport and regional policy":
            return appLanguage == .norwegian ? "Samferdsel og distriktspolitikk" : name
        case "Defense and preparedness":
            return appLanguage == .norwegian ? "Forsvar og beredskap" : name
        case "Police and justice":
            return appLanguage == .norwegian ? "Politi og justis" : name
        case "Business and tax incentives":
            return appLanguage == .norwegian ? "Næringsliv og skatteinsentiver" : name
        case "Welfare and inclusion":
            return appLanguage == .norwegian ? "Velferd og inkludering" : name
        default:
            return name
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.easeInOut) {
                    visDetaljer.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(LocalizedText.string("budget.menu.title", language: appLanguage))
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(LocalizedText.string("budget.menu.subtitle", language: appLanguage))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: visDetaljer ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            if visDetaljer {
                VStack(spacing: 10) {
                    Picker("", selection: $selectedSection) {
                        ForEach(BudgetMenuSection.allCases) { section in
                            Text(section.title(language: appLanguage)).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)

                    Group {
                        switch selectedSection {
                        case .overview:
                            budgetOverviewSection
                        case .consequences:
                            budgetConsequencesSection
                        case .adjustments:
                            budgetAdjustmentsSection
                        case .references:
                            BudgetComparisonView(
                                comparisons: comparisons,
                                referencePosts: referencePosts,
                                showsAsExploration: true
                            )
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func budgetAdjustmentLabel(for category: BudgetCategory) -> String {
        let value = simulator.budgetPostAdjustment(for: category)
        if abs(value - 0.5) < 0.03 {
            return LocalizedText.string("budget.adjustment.neutral", language: appLanguage)
        } else if value > 0.72 {
            return LocalizedText.string("budget.adjustment.strongBoost", language: appLanguage)
        } else if value > 0.55 {
            return LocalizedText.string("budget.adjustment.boost", language: appLanguage)
        } else if value < 0.28 {
            return LocalizedText.string("budget.adjustment.strongCut", language: appLanguage)
        } else {
            return LocalizedText.string("budget.adjustment.cut", language: appLanguage)
        }
    }

    private func localizedBudgetCategory(_ category: BudgetCategory) -> String {
        switch category {
        case .healthAndCare:
            return LocalizedText.string("budget.category.healthAndCare", language: appLanguage)
        case .climateAndEnvironment:
            return LocalizedText.string("budget.category.climateAndEnvironment", language: appLanguage)
        case .educationAndResearch:
            return LocalizedText.string("budget.category.educationAndResearch", language: appLanguage)
        case .transportAndRegionalPolicy:
            return LocalizedText.string("budget.category.transportAndRegionalPolicy", language: appLanguage)
        case .defenseAndPreparedness:
            return LocalizedText.string("budget.category.defenseAndPreparedness", language: appLanguage)
        case .policeAndJustice:
            return LocalizedText.string("budget.category.policeAndJustice", language: appLanguage)
        case .businessAndTaxIncentives:
            return LocalizedText.string("budget.category.businessAndTaxIncentives", language: appLanguage)
        case .welfareAndInclusion:
            return LocalizedText.string("budget.category.welfareAndInclusion", language: appLanguage)
        }
    }

    private func localizedBudgetPriority(_ priority: String) -> String {
        switch priority {
        case "Very highly prioritized":
            return appLanguage == .norwegian ? "Svært høyt prioritert" : priority
        case "Highly prioritized":
            return appLanguage == .norwegian ? "Høyt prioritert" : priority
        case "Moderately prioritized":
            return appLanguage == .norwegian ? "Moderat prioritert" : priority
        case "Lower priority":
            return appLanguage == .norwegian ? "Lavere prioritet" : priority
        default:
            return priority
        }
    }

    private var budgetOverviewSection: some View {
        VStack(spacing: 10) {
            HStack {
                Text(LocalizedText.string("budget.total", language: appLanguage))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(total)) \(LocalizedText.string("results.bnNok", language: appLanguage))")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(LocalizedText.string("budget.adjustTotal", language: appLanguage))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(String(format: LocalizedText.string("budget.baseline2026", language: appLanguage), String(format: "%.1f", basis2026)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Slider(value: totalBinding, in: Simulator.minimumBudgetFrame...Simulator.maximumBudgetFrame, step: 10)
                    .tint(.orange)
                    .accessibilityLabel(LocalizedText.string("budget.adjustTotal", language: appLanguage))
                    .accessibilityValue(amountLabel(total))

                HStack {
                    Text("\(Int(Simulator.minimumBudgetFrame))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(amountLabel(total))
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                    Spacer()
                    Text("\(Int(Simulator.maximumBudgetFrame))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 4)

            VStack(alignment: .leading, spacing: 6) {
                Label(LocalizedText.string("budget.fiscalRuleTitle", language: appLanguage), systemImage: "info.circle")
                    .font(.subheadline.weight(.semibold))
                Text(LocalizedText.string("budget.fiscalRuleBody1", language: appLanguage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(LocalizedText.string("budget.fiscalRuleBody2", language: appLanguage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            ForEach(posts) { post in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(post.color)
                        .frame(width: 10, height: 10)
                        .padding(.top, 5)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(localizedBudgetPostName(post.name))
                            .font(.subheadline.weight(.semibold))
                        Text(localizedBudgetPriority(post.priority))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                        Text(amountLabel(post.amount))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }
            }
        }
    }

    private var budgetConsequencesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(LocalizedText.string("budget.consequences.title", language: appLanguage))
                .font(.subheadline.weight(.semibold))

            Text(LocalizedText.string("budget.consequences.body", language: appLanguage))
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(consequences) { consequence in
                BudgetConsequenceCard(
                    consequence: consequence,
                    title: localizedBudgetCategory(consequence.category),
                    amountLabel: amountLabel(consequence.currentAmount),
                    language: appLanguage
                )
            }
        }
    }

    private var budgetAdjustmentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(LocalizedText.string("budget.fineTune", language: appLanguage))
                .font(.subheadline.weight(.semibold))

            Text(LocalizedText.string("budget.fineTuneBody", language: appLanguage))
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(
                appLanguage == .norwegian
                    ? "Når du øker én post innenfor rammen, presses de andre postene ned for å holde totalen innenfor budsjettrammen."
                    : "When you raise one line inside the frame, the other lines are pushed down to keep the total inside the budget frame."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)

            ForEach(Array(BudgetCategory.allCases.enumerated()), id: \.offset) { _, category in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(localizedBudgetCategory(category))
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text(budgetAdjustmentLabel(for: category))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(category.color)
                    }

                    Slider(
                        value: Binding(
                            get: { simulator.budgetPostAdjustment(for: category) },
                            set: { simulator.updateBudgetPostAdjustment(for: category, to: $0) }
                        ),
                        in: 0...1
                    )
                        .tint(category.color)
                        .accessibilityLabel(localizedBudgetCategory(category))
                        .accessibilityValue("\(Int((simulator.budgetPostAdjustment(for: category) * 100).rounded())) percent. \(budgetAdjustmentLabel(for: category))")
                }
            }
        }
        .padding(10)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private enum BudgetMenuSection: String, CaseIterable, Identifiable {
    case overview
    case consequences
    case adjustments
    case references

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .overview:
            return LocalizedText.string("budget.section.overview", language: language)
        case .consequences:
            return LocalizedText.string("budget.section.consequences", language: language)
        case .adjustments:
            return LocalizedText.string("budget.section.adjustments", language: language)
        case .references:
            return LocalizedText.string("budget.section.references", language: language)
        }
    }
}

private struct BudgetConsequenceCard: View {
    let consequence: BudgetConsequence
    let title: String
    let amountLabel: String
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(amountLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(statusText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.12))
                    .clipShape(Capsule())
            }

            Text(headline)
                .font(.subheadline)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(effectLines, id: \.self) { line in
                    Label(line, systemImage: "sparkle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var statusColor: Color {
        switch consequence.direction {
        case .increase: return .green
        case .decrease: return .orange
        case .stable: return .blue
        }
    }

    private var statusText: String {
        switch consequence.direction {
        case .increase:
            return language == .norwegian ? "Trykk opp" : "Pressure up"
        case .decrease:
            return language == .norwegian ? "Trykk ned" : "Pressure down"
        case .stable:
            return language == .norwegian ? "Nær basis" : "Near baseline"
        }
    }

    private var headline: String {
        switch (consequence.category, consequence.direction) {
        case (.healthAndCare, .decrease):
            return language == .norwegian ? "Lavere helsevekst kan gi lengre ventetid og mer press på kommunene." : "Lower health growth can mean longer waits and more strain on municipalities."
        case (.healthAndCare, .increase):
            return language == .norwegian ? "Sterkere helsesatsing kan dempe køpresset, men binder mer av handlingsrommet." : "A stronger health push can ease waiting pressure, but it locks up more fiscal room."
        case (.climateAndEnvironment, .decrease):
            return language == .norwegian ? "Kutt i klima gjør overgangen tregere og øker presset fra grønne velgere." : "Climate cuts slow the transition and raise pressure from green voters."
        case (.climateAndEnvironment, .increase):
            return language == .norwegian ? "Mer klimapenger kan utløse raskere omstilling, men møter krav om finansiering." : "More climate money can accelerate transition, but it triggers financing demands."
        case (.educationAndResearch, .decrease):
            return language == .norwegian ? "Lavere utdannings- og forskningsløft kan svekke langsiktig kompetansebygging." : "A weaker education and research push can undercut long-term capacity building."
        case (.educationAndResearch, .increase):
            return language == .norwegian ? "Ekstra midler her styrker fremtidig kompetanse, men gir mindre rom andre steder." : "Extra funding here strengthens future skills, but leaves less room elsewhere."
        case (.transportAndRegionalPolicy, .decrease):
            return language == .norwegian ? "Mindre samferdsel og distrikt kan gi regional uro og tregere prosjekter." : "Less transport and regional policy can trigger regional frustration and slower projects."
        case (.transportAndRegionalPolicy, .increase):
            return language == .norwegian ? "Mer samferdsel og distrikt roer periferien, men kan presse klimaprofilen." : "More transport and regional spending calms the periphery, but can strain the climate profile."
        case (.defenseAndPreparedness, .decrease):
            return language == .norwegian ? "Strammere forsvar kan reise spørsmål om beredskap og internasjonal troverdighet." : "A tighter defense line can raise concerns about preparedness and credibility."
        case (.defenseAndPreparedness, .increase):
            return language == .norwegian ? "Et sterkere forsvarssignal kan bygge trygghet, men fortrenger sivile prioriteringer." : "A stronger defense signal can build security, but displaces civilian priorities."
        case (.policeAndJustice, .decrease):
            return language == .norwegian ? "Kutt i politi og justis kan raskt bli tolket som svakere kontroll og trygghet." : "Cuts to police and justice can quickly be read as weaker control and safety."
        case (.policeAndJustice, .increase):
            return language == .norwegian ? "Mer politi og justis styrker trygghetssignalet, men krever tydelig prioritering." : "More police and justice strengthens the safety signal, but demands a clear tradeoff."
        case (.businessAndTaxIncentives, .decrease):
            return language == .norwegian ? "Lavere næringsinsentiver kan gi kritikk om svakere vekst og investeringer." : "Lower business incentives can invite criticism over weaker growth and investment."
        case (.businessAndTaxIncentives, .increase):
            return language == .norwegian ? "Større næringsrom kan løfte investeringer, men øker presset på omfordeling." : "More business headroom can lift investment, but increases pressure on redistribution."
        case (.welfareAndInclusion, .decrease):
            return language == .norwegian ? "Et strammere velferdsgrep kan gi sosial uro og sterkere fordelingsdebatt." : "A tighter welfare line can create social strain and sharpen distributional debate."
        case (.welfareAndInclusion, .increase):
            return language == .norwegian ? "Mer velferd kan lette presset på husholdninger, men løfter også kostnadsnivået." : "More welfare can ease pressure on households, but also lifts the cost level."
        default:
            return language == .norwegian ? "Denne posten ligger nær 2026-basis og gir foreløpig begrensede systemendringer." : "This area is close to the 2026 baseline and currently creates limited systemic change."
        }
    }

    private var effectLines: [String] {
        switch consequence.category {
        case .healthAndCare:
            return localizedLines(
                norwegian: ["Ventetider og kommunal kapasitet reagerer tidlig.", "Sykehus vs. primærhelse blir en politisk dragkamp.", "Partier med omsorgsprofil følger dette tett."],
                english: ["Waiting times and municipal capacity react early.", "Hospitals versus primary care becomes a political fault line.", "Care-focused parties will track this closely."]
            )
        case .climateAndEnvironment:
            return localizedLines(
                norwegian: ["Tempoet i omstillingen blir mer synlig.", "Næringsliv og distrikt kan kreve kompensasjon.", "Unge og grønne velgere reagerer ofte tydelig."],
                english: ["The pace of transition becomes more visible.", "Business and regional actors may demand compensation.", "Young and green voters often react strongly."]
            )
        case .educationAndResearch:
            return localizedLines(
                norwegian: ["Langsiktig vekst og kompetanse påvirkes.", "Universiteter, skoler og fagmiljøer merker prioriteringen.", "Gevinsten er ofte forsinket, men politisk viktig."],
                english: ["Long-term growth and skills are affected.", "Universities, schools, and research environments feel the priority.", "The payoff is delayed, but politically important."]
            )
        case .transportAndRegionalPolicy:
            return localizedLines(
                norwegian: ["Regionale forventninger blir raskt tydelige.", "Store prosjekter og lokal tillit henger tett sammen.", "Klima- og distrikthensyn kolliderer ofte her."],
                english: ["Regional expectations become visible quickly.", "Large projects and local trust are tightly linked.", "Climate and regional priorities often collide here."]
            )
        case .defenseAndPreparedness:
            return localizedLines(
                norwegian: ["NATO- og beredskapssignaler leses raskt.", "Trygghetsfølelse og økonomisk handlingsrom konkurrerer.", "Internasjonale kriser gjør denne posten mer følsom."],
                english: ["NATO and preparedness signals are read quickly.", "Security perception and fiscal room compete here.", "International crises make this area more sensitive."]
            )
        case .policeAndJustice:
            return localizedLines(
                norwegian: ["Trygghet, kontroll og rettsstat blir synlig tema.", "Kommuner og utsatte områder merker presset først.", "Små endringer kan få stor symbolsk betydning."],
                english: ["Safety, control, and the rule of law become visible issues.", "Municipalities and exposed areas feel the pressure first.", "Small changes can carry large symbolic weight."]
            )
        case .businessAndTaxIncentives:
            return localizedLines(
                norwegian: ["Investeringstakt og skattedebatt skjerpes.", "Partiene tolker dette som vekst vs. omfordeling.", "Markedstillit og husholdningsreaksjoner kan gå i ulik retning."],
                english: ["Investment pace and tax debate intensify.", "Parties read this as growth versus redistribution.", "Market confidence and household reactions can diverge."]
            )
        case .welfareAndInclusion:
            return localizedLines(
                norwegian: ["Levekostnadspress og sosial trygghet påvirkes raskt.", "Kommuner og NAV-lignende tjenester kjenner utslag tidlig.", "Debatten om rettferdighet blir ofte skarpere her."],
                english: ["Cost-of-living pressure and social security react quickly.", "Municipal and welfare-facing services feel this early.", "Fairness debates often sharpen here."]
            )
        }
    }

    private func localizedLines(norwegian: [String], english: [String]) -> [String] {
        language == .norwegian ? norwegian : english
    }
}
