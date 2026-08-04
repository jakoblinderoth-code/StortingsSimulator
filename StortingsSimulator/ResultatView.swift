//
//  ResultatView.swift
//  Stortingssimulator
//
//  Created by Jakob on 23/04/2026.
//


import SwiftUI
import Charts

private enum ResultsModelMode: String, CaseIterable, Identifiable {
    case educational
    case realistic

    var id: String { rawValue }
}

/// Shows the user's simulated result through interactive charts.
/// Uses SwiftUI Charts to visualize voter support and the budget.
struct ResultsView: View {
    let simulator: Simulator
    @Binding var selectedCoalitionShortNames: Set<String>
    @Binding var confidenceVoteTriggered: Bool
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue
    @State private var resultsModelMode: ResultsModelMode = .educational

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var displayedSupport: [PartySupport] {
        resultsModelMode == .educational ? simulator.voterSupport : simulator.realisticSupport
    }

    private var coalitionAnalysis: CoalitionAnalysis? {
        simulator.coalitionAnalysis(for: selectedCoalitionShortNames)
    }

    private func amountLabel(_ value: Double) -> String {
        "\(Int(value)) \(LocalizedText.string("results.billionsShort", language: appLanguage))"
    }

    private func localizedBudgetName(_ name: String) -> String {
        localizeBudgetName(name, language: appLanguage)
    }

    private func supportPercentageText(_ support: PartySupport) -> String {
        support.percentage.formatted(.number.precision(.fractionLength(1))) + "%"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    ResultsModelModeCard(selection: $resultsModelMode, language: appLanguage)
                        .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(LocalizedText.string("results.support", language: appLanguage))
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(LocalizedText.string("results.support.subtitle", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        Chart {
                            ForEach(displayedSupport) { support in
                                BarMark(
                                    x: .value("Support", support.percentage),
                                    y: .value("Party", support.party.shortName)
                                )
                                .foregroundStyle(support.party.color)
                                .annotation(position: .trailing) {
                                    Text(supportPercentageText(support))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            RuleMark(x: .value("Threshold", 4.0))
                                .foregroundStyle(.orange)
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                        }
                        .frame(height: 360)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(LocalizedText.string("results.support", language: appLanguage))
                        .accessibilityValue(displayedSupport.prefix(3).map { "\($0.party.name) \(supportPercentageText($0))" }.joined(separator: ", "))
                        .chartXAxis {
                            AxisMarks(position: .bottom) { value in
                                AxisGridLine()
                                AxisValueLabel {
                                    if let number = value.as(Double.self) {
                                        Text("\(Int(number))%")
                                    }
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(.orange)
                                .frame(width: 24, height: 2)
                                .overlay {
                                    Rectangle()
                                        .stroke(style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                                        .foregroundStyle(.orange)
                                }

                            Text(LocalizedText.string("results.thresholdNote", language: appLanguage))
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Spacer()
                        }
                    }
                    .padding()
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    PartySupportListView(support: displayedSupport)
                        .padding(.horizontal)

                    SupportExplanationCard(
                        simulator: simulator,
                        support: Array(displayedSupport.prefix(4)),
                        language: appLanguage
                    )
                    .padding(.horizontal)

                    // Budsjett-graf
                    VStack(alignment: .leading, spacing: 12) {
                        Text(LocalizedText.string("results.budget.title", language: appLanguage))
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(LocalizedText.string("results.budget.subtitle", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(LocalizedText.string("results.budget.caption", language: appLanguage))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Chart(simulator.budgetDistribution) { post in
                            SectorMark(
                                angle: .value("Beløp", post.amount),
                                innerRadius: .ratio(0.6),
                                angularInset: 2
                            )
                            .foregroundStyle(post.color)
                        }
                        .frame(height: 240)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(LocalizedText.string("results.budget.title", language: appLanguage))
                        .accessibilityValue("\(LocalizedText.string("results.total", language: appLanguage)) \(simulator.totalBudget.formatted(.number.precision(.fractionLength(1)))) \(LocalizedText.string("results.bnNok", language: appLanguage))")
                        .chartBackground { chartProxy in
                            GeometryReader { geometry in
                                let frame = geometry[chartProxy.plotFrame!]

                                VStack(spacing: 2) {
                                    Text(LocalizedText.string("results.total", language: appLanguage))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("\(simulator.totalBudget, specifier: "%.1f")")
                                        .font(.headline.weight(.bold))
                                        .monospacedDigit()
                                    Text(LocalizedText.string("results.bnNok", language: appLanguage))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .position(x: frame.midX, y: frame.midY)
                            }
                        }

                        DisclosureGroup {
                            Text(appLanguage == .norwegian
                                 ? "På lang sikt bør bruken av oljepenger følge fondets forventede realavkastning, anslått til 3 prosent."
                                 : "Over time, the use of sovereign wealth fund money should follow the fund's expected real return, estimated at 3 percent.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 4)
                        } label: {
                            Label(appLanguage == .norwegian ? "Handlingsregelen" : "Fiscal rule", systemImage: "banknote")
                                .font(.caption.weight(.semibold))
                        }
                        
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ],
                            alignment: .leading,
                            spacing: 12
                        ) {
                            ForEach(Array(simulator.budgetDistribution.enumerated()), id: \.offset) { _, post in
                                HStack(alignment: .top, spacing: 8) {
                                    Circle()
                                        .fill(post.color)
                                        .frame(width: 10, height: 10)
                                        .padding(.top, 3)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(localizedBudgetName(post.name))
                                            .font(.caption)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Text(amountLabel(post.amount))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer(minLength: 0)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .padding()
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    ResultsAdvancedBudgetCard(
                        comparisons: simulator.budgetComparison2026,
                        referencePosts: simulator.statsbudsjett2026Reference,
                        posts: simulator.budgetDistribution,
                        language: appLanguage
                    )
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle(LocalizedText.string("results.nav", language: appLanguage))
        }
    }
}

private struct ResultsModelModeCard: View {
    @Binding var selection: ResultsModelMode
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("", selection: $selection) {
                Text(language == .norwegian ? "Pedagogisk" : "Educational").tag(ResultsModelMode.educational)
                Text(language == .norwegian ? "Realistisk" : "Realistic").tag(ResultsModelMode.realistic)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel(language == .norwegian ? "Resultatmodell" : "Result model")

            DisclosureGroup {
                Text(language == .norwegian
                     ? "Pedagogisk viser en tydeligere sammenheng mellom prioriteringene dine og velgerstøtte. Realistisk demper utslagene og legger mer vekt på 2025-resultatet, sperregrensen og mandatfordelingen."
                     : "Educational makes the link between your priorities and voter support clearer. Realistic dampens swings and gives more weight to the 2025 result, the threshold, and seat allocation.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            } label: {
                Label(language == .norwegian ? "Hva endres?" : "What changes here?", systemImage: "info.circle")
                    .font(.caption.weight(.semibold))
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ResultsAdvancedBudgetCard: View {
    let comparisons: [BudgetComparison]
    let referencePosts: [ActualBudgetPost]
    let posts: [BudgetPost]
    let language: AppLanguage

    var body: some View {
        DisclosureGroup {
            VStack(spacing: 16) {
                BudgetComparisonView(comparisons: comparisons, referencePosts: referencePosts)
                BudgetDetailOverviewView(posts: posts, comparisons: comparisons, language: language)
            }
            .padding(.top, 12)
        } label: {
            Label(language == .norwegian ? "Sammenlign med 2026" : "Compare with 2026", systemImage: "rectangle.2.swap")
                .font(.headline)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct SupportExplanationCard: View {
    let simulator: Simulator
    let support: [PartySupport]
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(language == .norwegian ? "Hvorfor endrer partiene seg?" : "Why did party support change?", systemImage: "text.magnifyingglass")
                .font(.headline)

            Text(language == .norwegian ? "Forklaringen viser hvilken prioritet som betyr mest for partiets utslag i denne simuleringen." : "Each note shows the priority that matters most for the party in this simulation.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                ForEach(support) { item in
                    DisclosureGroup {
                        Text(simulator.detailedSupportExplanation(for: item.party, language: language))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 6)
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Circle()
                                .fill(item.party.color)
                                .frame(width: 10, height: 10)
                                .padding(.top, 5)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(item.party.shortName)
                                        .font(.subheadline.weight(.bold))
                                    Spacer()
                                    Text(item.percentage.formatted(.number.precision(.fractionLength(1))) + "%")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }

                                Text(simulator.supportExplanation(for: item.party, language: language))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(10)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

private struct BudgetDetailOverviewView: View {
    let posts: [BudgetPost]
    let comparisons: [BudgetComparison]
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(language == .norwegian ? "Budsjettdetaljer" : "Budget details", systemImage: "list.bullet.rectangle")
                .font(.headline)

            Text(language == .norwegian ? "Åpne en post for å se hva kategorien dekker og hvordan den kobles til referansebudsjettet." : "Open a line item to see what the category covers and how it connects to the reference budget.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                ForEach(posts) { post in
                    DisclosureGroup {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(description(for: post.category))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            if let comparison = comparisons.first(where: { $0.name == post.name }) {
                                Text(comparison.comparisonNote)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if !comparison.references.isEmpty {
                                    Text((language == .norwegian ? "Referanse: " : "Reference: ") + comparison.references.joined(separator: ", "))
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                        .padding(.top, 8)
                    } label: {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(post.color)
                                .frame(width: 10, height: 10)

                            Text(localizeBudgetName(post.name, language: language))
                                .font(.subheadline.weight(.semibold))

                            Spacer()

                            Text("\(Int(post.amount)) " + LocalizedText.string("results.billionsShort", language: language))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func description(for category: BudgetCategory) -> String {
        switch category {
        case .healthAndCare:
            return language == .norwegian ? "Sykehus, helsetjenester, omsorg og prioriteringer som påvirker offentlig behandlingskapasitet." : "Hospitals, health services, care, and priorities that affect public treatment capacity."
        case .climateAndEnvironment:
            return language == .norwegian ? "Klima, miljø, naturforvaltning og tiltak som påvirker utslipp og grønn omstilling." : "Climate, environment, nature management, emissions policy, and green transition measures."
        case .educationAndResearch:
            return language == .norwegian ? "Skole, høyere utdanning, forskning og kompetansepolitikk." : "Schools, higher education, research, and skills policy."
        case .transportAndRegionalPolicy:
            return language == .norwegian ? "Vei, bane, kollektiv, kommuner, fylker og distriktspolitiske prioriteringer." : "Roads, rail, public transport, municipalities, counties, and regional priorities."
        case .defenseAndPreparedness:
            return language == .norwegian ? "Forsvar, sikkerhet, beredskap og internasjonal sikkerhetspolitikk." : "Defense, security, preparedness, and international security policy."
        case .policeAndJustice:
            return language == .norwegian ? "Politi, påtalemyndighet, kriminalitetsbekjempelse og rettssikkerhet." : "Police, prosecution, crime prevention, and rule-of-law capacity."
        case .businessAndTaxIncentives:
            return language == .norwegian ? "Skatteinsentiver, næringspolitikk, arbeidsplasser og virkemidler for privat sektor." : "Tax incentives, business policy, jobs, and tools aimed at the private sector."
        case .welfareAndInclusion:
            return language == .norwegian ? "Folketrygd, inkludering, omfordeling og økonomisk trygghet for husholdninger." : "National insurance, inclusion, redistribution, and household economic security."
        }
    }
}

struct NegotiationsView: View {
    let simulator: Simulator
    @Binding var selectedCoalitionShortNames: Set<String>
    @Binding var confidenceVoteTriggered: Bool
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue
    @State private var currentStep: NegotiationStep = .buildCoalition
    @State private var compromiseDecisions: [String: CompromiseDecision] = [:]
    @State private var votePhase: ConfidenceVotePhase = .idle
    @State private var selectedAgendaTopics: Set<NegotiationAgendaItem> = Set(NegotiationAgendaItem.allCases)
    @State private var negotiatedBudgetFrame: Double = Simulator.statsbudsjett2026Total
    @State private var budgetFrameLocked = false
    @State private var topicBudgetChanges: [CoalitionNegotiationTopic: Double] = [:]
    @State private var selectedCoalitionGoal: CoalitionGoal = .majority

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var coalitionAnalysis: CoalitionAnalysis? {
        simulator.coalitionAnalysis(for: selectedCoalitionShortNames)
    }

    private var effectiveMetrics: NegotiationMetrics? {
        guard let analysis = coalitionAnalysis else {
            return nil
        }

        let issues = analysis.negotiationIssues.filter { selectedAgendaTopics.contains(.topic($0.topic)) }
        let acceptedScore = issues.reduce(0.0) { partial, issue in
            partial + ((compromiseDecisions[issue.decisionKey] == .accepted) ? issue.intensity : 0)
        }
        let rejectedScore = issues.reduce(0.0) { partial, issue in
            partial + ((compromiseDecisions[issue.decisionKey] == .rejected) ? issue.intensity : 0)
        }
        let unresolvedCount = issues.filter { compromiseDecisions[$0.decisionKey] == nil || compromiseDecisions[$0.decisionKey] == .pending }.count
        let budgetOpenCount = (selectedAgendaTopics.contains(.budgetFrame) && !budgetFrameLocked) || topicBudgetOverrun > 0.1 ? 1 : 0
        let parliamentaryPenalty = issues.reduce(0.0) { partial, issue in
            let reaction = simulator.parliamentaryTopicReaction(
                for: issue.topic,
                budgetChange: topicBudgetChanges[issue.topic] ?? 0,
                coalitionShortNames: selectedCoalitionShortNames
            )
            return partial + max(0, -reaction.netSupport) * 0.045 + reaction.coalitionPenalty * 0.08
        }
        let framePenalty = max(0, topicBudgetOverrun / 900)
        let unresolvedPenalty = Double(unresolvedCount + budgetOpenCount) * 0.025

        let compatibility = min(1, max(0, analysis.compatibilityScore + (acceptedScore * 0.06) - (rejectedScore * 0.035)))
        let agreement = min(1, max(0, analysis.agreementScore + (acceptedScore * 0.10) - (rejectedScore * 0.07) - (budgetFramePenalty * 0.75) - parliamentaryPenalty - framePenalty))
        let survival = min(1, max(0, analysis.survivalScore + (acceptedScore * 0.12) - (rejectedScore * 0.085) - unresolvedPenalty - (budgetFramePenalty * 0.65) - parliamentaryPenalty - framePenalty))
        let resolvedConflictCredit = Int(acceptedScore.rounded(.down))
        let rejectedConflictLoad = Int((rejectedScore / 1.2).rounded(.up))
        let remainingConflicts = max(0, analysis.severeConflictCount + rejectedConflictLoad - resolvedConflictCredit)
        let hasManageableConflict = remainingConflicts == 0 || (remainingConflicts == 1 && survival >= 0.64 && agreement >= 0.58)
        let passes = analysis.hasMajority &&
            survival >= 0.58 &&
            compatibility >= 0.50 &&
            agreement >= 0.50 &&
            hasManageableConflict &&
            unresolvedCount + budgetOpenCount == 0

        return NegotiationMetrics(
            compatibility: compatibility,
            agreement: agreement,
            survival: survival,
            unresolvedCount: unresolvedCount + budgetOpenCount,
            remainingConflicts: remainingConflicts,
            confidenceVotePasses: passes
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    NegotiationStepHeader(
                        currentStep: $currentStep,
                        language: appLanguage,
                        canAdvance: canAdvanceToCurrentBoundary
                    )
                    .padding(.horizontal)

                    currentStepView
                        .padding(.horizontal)

                    CoalitionGoalCard(
                        selectedGoal: $selectedCoalitionGoal,
                        analysis: coalitionAnalysis,
                        language: appLanguage
                    )
                    .padding(.horizontal)

                    NegotiationIntroductionCard(
                        language: appLanguage,
                        selectedPartyNames: coalitionAnalysis?.selectedParties.map(\.shortName) ?? [],
                        budgetFrame: negotiatedBudgetFrame
                    )
                    .padding(.horizontal)

                    FormationMomentView(
                        simulator: simulator,
                        appLanguage: appLanguage,
                        selectedShortNames: selectedCoalitionShortNames,
                        analysis: coalitionAnalysis
                    )
                    .padding(.horizontal)

                    NegotiationStepFooter(
                        currentStep: $currentStep,
                        language: appLanguage,
                        canGoForward: canAdvanceFromCurrentStep
                    )
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle(LocalizedText.string("tab.negotiations", language: appLanguage))
        }
        .onChange(of: selectedCoalitionShortNames) { _, _ in
            confidenceVoteTriggered = false
            votePhase = .idle
            currentStep = .buildCoalition
            budgetFrameLocked = false
            topicBudgetChanges = [:]
            synchronizeNegotiationBudgetPlan()
        }
        .onAppear {
            negotiatedBudgetFrame = simulator.totalBudget
            synchronizeNegotiationBudgetPlan()
        }
        .onChange(of: negotiatedBudgetFrame) { _, _ in
            synchronizeNegotiationBudgetPlan()
        }
        .onChange(of: topicBudgetChanges) { _, _ in
            synchronizeNegotiationBudgetPlan()
        }
        .onChange(of: selectedAgendaTopics) { _, _ in
            synchronizeNegotiationBudgetPlan()
        }
    }

    @ViewBuilder
    private var currentStepView: some View {
        switch currentStep {
        case .buildCoalition:
            VStack(spacing: 16) {
                CoalitionBuilderView(
                    details: simulator.seatDistribution.seatDetails.filter { $0.totalSeats > 0 },
                    appLanguage: appLanguage,
                    selectedShortNames: $selectedCoalitionShortNames,
                    confidenceVoteTriggered: $confidenceVoteTriggered,
                    analysis: coalitionAnalysis,
                    showSummary: false
                )

                SeatsView(
                    distribution: simulator.seatDistribution,
                    highlightedShortNames: selectedCoalitionShortNames,
                    appLanguage: appLanguage,
                    showConfidenceOutcome: votePhase.isFinal,
                    confidenceVotePassed: effectiveMetrics?.confidenceVotePasses ?? false,
                    seatTapAction: { party in
                        toggleParty(party.shortName)
                    }
                )

                if let analysis = coalitionAnalysis, let metrics = effectiveMetrics {
                    NegotiationReadinessCard(analysis: analysis, metrics: metrics, language: appLanguage)
                }
            }
        case .resolveConflicts:
            VStack(spacing: 16) {
                    NegotiationAgendaCard(
                        language: appLanguage,
                        selectedTopics: $selectedAgendaTopics,
                        budgetFrame: $negotiatedBudgetFrame,
                        budgetFrameLocked: $budgetFrameLocked,
                        topicBudgetBalance: budgetFrameBalance,
                        onApplyBudget: {
                            simulator.updateTotalBudget(to: negotiatedBudgetFrame)
                        }
                    )

                if let analysis = coalitionAnalysis, !analysis.negotiationIssues.isEmpty, let metrics = effectiveMetrics {
                    NegotiationMetricsCard(metrics: metrics, language: appLanguage)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(languageText(no: "Kompromissvalg per konflikt", en: "Compromise decision for each conflict"))
                            .font(.title3.weight(.bold))

                        ForEach(analysis.negotiationIssues.filter { selectedAgendaTopics.contains(.topic($0.topic)) }) { issue in
                            CompromiseIssueCard(
                                issue: issue,
                                coalitionParties: analysis.selectedParties,
                                language: appLanguage,
                                decision: compromiseDecisions[issue.decisionKey] ?? .pending,
                                budgetChange: budgetChangeBinding(for: issue.topic),
                                reaction: simulator.parliamentaryTopicReaction(
                                    for: issue.topic,
                                    budgetChange: topicBudgetChanges[issue.topic] ?? 0,
                                    coalitionShortNames: selectedCoalitionShortNames
                                ),
                                accept: {
                                    compromiseDecisions[issue.decisionKey] = .accepted
                                },
                                reject: {
                                    compromiseDecisions[issue.decisionKey] = .rejected
                                }
                            )
                        }
                    }
                    .padding()
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    NegotiationEmptyStateCard(
                        title: languageText(no: "Ingen store konflikter å løse", en: "No major conflicts to resolve"),
                        bodyText: languageText(no: "Denne koalisjonen har foreløpig få åpne konfliktlinjer. Du kan gå videre til plattformen.", en: "This coalition currently has few open conflict lines. You can move on to the platform.")
                    )
                }
            }
        case .draftPlatform:
            VStack(spacing: 16) {
                if let analysis = coalitionAnalysis, let metrics = effectiveMetrics {
                    NegotiationMetricsCard(metrics: metrics, language: appLanguage)
                    GovernmentPlatformView(
                        parties: analysis.selectedParties,
                        issues: analysis.negotiationIssues.filter { selectedAgendaTopics.contains(.topic($0.topic)) },
                        decisions: compromiseDecisions,
                        simulator: simulator,
                        language: appLanguage,
                        budgetFrame: negotiatedBudgetFrame,
                        budgetFrameLocked: budgetFrameLocked
                    )
                } else {
                    NegotiationEmptyStateCard(
                        title: languageText(no: "Velg en koalisjon først", en: "Choose a coalition first"),
                        bodyText: languageText(no: "Regjeringsplattformen kan ikke bygges før du har et faktisk regjeringsgrunnlag.", en: "The government platform cannot be drafted until you have an actual governing base.")
                    )
                }
            }
        case .confidenceVote:
            VStack(spacing: 16) {
                SeatsView(
                    distribution: simulator.seatDistribution,
                    highlightedShortNames: selectedCoalitionShortNames,
                    appLanguage: appLanguage,
                    showConfidenceOutcome: votePhase.isFinal,
                    confidenceVotePassed: effectiveMetrics?.confidenceVotePasses ?? false
                )

                if let metrics = effectiveMetrics {
                    NegotiationMetricsCard(metrics: metrics, language: appLanguage)
                }

                ConfidenceVoteDramaCard(
                    phase: votePhase,
                    metrics: effectiveMetrics,
                    language: appLanguage,
                    callVote: runConfidenceVote
                )
            }
        }
    }

    private var canAdvanceToCurrentBoundary: Bool {
        switch currentStep {
        case .buildCoalition:
            return true
        case .resolveConflicts:
            return coalitionAnalysis != nil
        case .draftPlatform, .confidenceVote:
            return effectiveMetrics?.unresolvedCount == 0
        }
    }

    private var canAdvanceFromCurrentStep: Bool {
        switch currentStep {
        case .buildCoalition:
            return coalitionAnalysis != nil
        case .resolveConflicts:
            return effectiveMetrics?.unresolvedCount == 0 ||
                (
                    coalitionAnalysis?.negotiationIssues.filter { selectedAgendaTopics.contains(.topic($0.topic)) }.isEmpty == true &&
                    (!selectedAgendaTopics.contains(.budgetFrame) || budgetFrameLocked) &&
                    topicBudgetOverrun <= 0.1
                )
        case .draftPlatform:
            return coalitionAnalysis != nil
        case .confidenceVote:
            return false
        }
    }

    private func toggleParty(_ shortName: String) {
        if selectedCoalitionShortNames.contains(shortName) {
            selectedCoalitionShortNames.remove(shortName)
        } else {
            selectedCoalitionShortNames.insert(shortName)
        }
        confidenceVoteTriggered = false
        votePhase = .idle
    }

    private func runConfidenceVote() {
        guard votePhase == .idle || votePhase.isFinal else { return }
        confidenceVoteTriggered = false
        votePhase = .calling

        Task {
            try? await Task.sleep(for: .seconds(0.9))
            await MainActor.run {
                votePhase = .counting
            }
            try? await Task.sleep(for: .seconds(1.2))
            await MainActor.run {
                confidenceVoteTriggered = true
                votePhase = (effectiveMetrics?.confidenceVotePasses ?? false) ? .survived : .collapsed
            }
        }
    }

    private func languageText(no: String, en: String) -> String {
        appLanguage == .norwegian ? no : en
    }

    private func synchronizeNegotiationBudgetPlan() {
        let activeTopicChanges = selectedAgendaTopics.reduce(into: [CoalitionNegotiationTopic: Double]()) { result, item in
            guard case .topic(let topic) = item else { return }
            result[topic] = topicBudgetChanges[topic] ?? 0
        }
        simulator.applyNegotiationBudgetPlan(
            frame: negotiatedBudgetFrame,
            topicChanges: activeTopicChanges
        )
    }

    private func budgetChangeBinding(for topic: CoalitionNegotiationTopic) -> Binding<Double> {
        Binding(
            get: { topicBudgetChanges[topic] ?? 0 },
            set: { topicBudgetChanges[topic] = $0 }
        )
    }

    private var selectedTopicBudgetTotal: Double {
        selectedAgendaTopics.reduce(0.0) { partial, item in
            guard case .topic(let topic) = item else {
                return partial
            }
            return partial + (topicBudgetChanges[topic] ?? 0)
        }
    }

    private var budgetFrameBalance: Double {
        negotiatedBudgetFrame - Simulator.statsbudsjett2026Total - selectedTopicBudgetTotal
    }

    private var topicBudgetOverrun: Double {
        max(0, -budgetFrameBalance)
    }

    private var budgetFramePenalty: Double {
        let delta = abs(negotiatedBudgetFrame - Simulator.statsbudsjett2026Total)
        return min(0.18, delta / 1400)
    }
}

private enum NegotiationStep: Int, CaseIterable, Identifiable {
    case buildCoalition
    case resolveConflicts
    case draftPlatform
    case confidenceVote

    var id: Int { rawValue }
}

private enum CompromiseDecision {
    case pending
    case accepted
    case rejected
}

private enum NegotiationAgendaItem: Hashable, CaseIterable, Identifiable {
    case budgetFrame
    case topic(CoalitionNegotiationTopic)

    var id: String {
        switch self {
        case .budgetFrame:
            return "budget-frame"
        case .topic(let topic):
            return topic.rawValue
        }
    }

    static var allCases: [NegotiationAgendaItem] {
        [
            .budgetFrame,
            .topic(.climateSpending),
            .topic(.centralization),
            .topic(.taxes),
            .topic(.publicServices),
            .topic(.immigration),
            .topic(.policing),
            .topic(.europe)
        ]
    }
}

private enum ConfidenceVotePhase {
    case idle
    case calling
    case counting
    case survived
    case collapsed

    var isFinal: Bool {
        self == .survived || self == .collapsed
    }
}

private struct NegotiationMetrics {
    let compatibility: Double
    let agreement: Double
    let survival: Double
    let unresolvedCount: Int
    let remainingConflicts: Int
    let confidenceVotePasses: Bool
}

private struct NegotiationIntroductionCard: View {
    let language: AppLanguage
    let selectedPartyNames: [String]
    let budgetFrame: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(language == .norwegian ? "Bygg en koalisjon, velg saker, og se om regjeringen overlever." : "Build a coalition, choose issues, and see whether the government survives.", systemImage: "person.3.sequence.fill")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)

            DisclosureGroup {
                Text(introBody)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            } label: {
                Label(language == .norwegian ? "Mer kontekst" : "More context", systemImage: "info.circle")
                    .font(.caption.weight(.semibold))
            }

            ViewThatFits(in: .horizontal) {
                HStack {
                    metricCards
                }

                VStack(spacing: 8) {
                    metricCards
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private var metricCards: some View {
        SummaryMetricView(
            title: language == .norwegian ? "Koalisjon" : "Coalition",
            value: selectedPartyNames.isEmpty ? "—" : selectedPartyNames.joined(separator: " + ")
        )
        SummaryMetricView(
            title: language == .norwegian ? "Budsjettramme" : "Budget frame",
            value: "\(Int(budgetFrame)) \(language == .norwegian ? "mrd." : "bn")"
        )
    }

    private var introBody: String {
        if language == .norwegian {
            return "Du er ikke lenger bare observatør. Valget er over, og nå begynner den lange delen: partiene må velge hvem de kan styre med, hva de faktisk vil forhandle om, hvor stort statsbudsjettet skal være, og hvilke kompromisser som er verdt å tåle. Bruk denne menyen til å bygge koalisjon, sette forhandlingsagenda, låse budsjettramme og se hvordan en regjeringsplattform vokser frem."
        }

        return "You are no longer just observing. The election is over, and the long phase begins: parties must decide who they can govern with, what they are actually willing to negotiate, how large the state budget should be, and which compromises are worth absorbing. Use this mode to build the coalition, set the negotiation agenda, lock the budget frame, and watch a government platform emerge."
    }
}

private struct NegotiationAgendaCard: View {
    let language: AppLanguage
    @Binding var selectedTopics: Set<NegotiationAgendaItem>
    @Binding var budgetFrame: Double
    @Binding var budgetFrameLocked: Bool
    let topicBudgetBalance: Double
    let onApplyBudget: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language == .norwegian ? "Velg hva dere faktisk skal forhandle om" : "Choose what the coalition will actually negotiate")
                .font(.headline)

            Text(language == .norwegian
                 ? "Ikke alle konflikter må åpnes. Velg hvilke saker som skal inn på bordet. Statsbudsjettets totalramme er også en forhandling."
                 : "Not every conflict needs to be opened. Choose which issues go onto the table. The total state budget frame is also a negotiation.")
                .font(.caption)
                .foregroundStyle(.secondary)

            FlowWrap(spacing: 8) {
                ForEach(NegotiationAgendaItem.allCases) { item in
                    Button {
                        toggle(item)
                    } label: {
                        Text(title(for: item))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(selectedTopics.contains(item) ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if selectedTopics.contains(.budgetFrame) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(language == .norwegian ? "Forhandlet budsjettramme" : "Negotiated budget frame")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(Int(budgetFrame)) \(language == .norwegian ? "mrd. kr" : "bn NOK")")
                            .font(.caption.weight(.semibold))
                    }

                    Slider(value: $budgetFrame, in: Simulator.minimumBudgetFrame...Simulator.maximumBudgetFrame, step: 10)
                        .tint(.orange)
                        .accessibilityLabel(language == .norwegian ? "Forhandlet budsjettramme" : "Negotiated budget frame")
                        .accessibilityValue("\(Int(budgetFrame)) \(language == .norwegian ? "milliarder kroner" : "billion Norwegian kroner")")

                    HStack {
                        Button(language == .norwegian ? "Bruk rammen i simulatoren" : "Apply frame to simulator") {
                            onApplyBudget()
                            budgetFrameLocked = true
                        }
                        .buttonStyle(.borderedProminent)

                        Button(language == .norwegian ? "Åpne rammen igjen" : "Unlock frame") {
                            budgetFrameLocked = false
                        }
                        .buttonStyle(.bordered)
                    }

                    Text(balanceLine)
                        .font(.caption)
                        .foregroundStyle(topicBudgetBalance >= 0 ? Color.secondary : Color.red)
                }
                .padding(12)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func toggle(_ item: NegotiationAgendaItem) {
        if selectedTopics.contains(item) {
            selectedTopics.remove(item)
        } else {
            selectedTopics.insert(item)
        }
    }

    private func title(for item: NegotiationAgendaItem) -> String {
        switch item {
        case .budgetFrame:
            return language == .norwegian ? "Budsjettramme" : "Budget frame"
        case .topic(let topic):
            switch topic {
            case .climateSpending: return language == .norwegian ? "Klima" : "Climate"
            case .centralization: return language == .norwegian ? "Distrikt / sentralisering" : "Regional balance"
            case .taxes: return language == .norwegian ? "Skatt" : "Tax"
            case .publicServices: return language == .norwegian ? "Velferdsmodell" : "Welfare model"
            case .immigration: return language == .norwegian ? "Innvandring" : "Immigration"
            case .policing: return language == .norwegian ? "Politi og trygghet" : "Policing"
            case .europe: return language == .norwegian ? "Europa / EU / EØS" : "Europe / EU / EEA"
            }
        }
    }

    private var balanceLine: String {
        let amount = Int(abs(topicBudgetBalance))
        if topicBudgetBalance >= 0 {
            return language == .norwegian
                ? "Ufordelt rom innenfor rammen: \(amount) mrd. kr"
                : "Unallocated room inside the frame: \(amount) bn NOK"
        }

        return language == .norwegian
            ? "Over budsjettrammen med \(amount) mrd. kr. Kutt andre tema eller øk rammen."
            : "Over the budget frame by \(amount) bn NOK. Cut other themes or raise the frame."
    }
}

private struct NegotiationStepHeader: View {
    @Binding var currentStep: NegotiationStep
    let language: AppLanguage
    let canAdvance: Bool

    var body: some View {
        HStack(spacing: 10) {
            ForEach(NegotiationStep.allCases) { step in
                Button {
                    if step.rawValue <= currentStep.rawValue || canAdvance {
                        currentStep = step
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text("\(step.rawValue + 1)")
                            .font(.caption.weight(.bold))
                            .frame(width: 28, height: 28)
                            .background(step == currentStep ? Color.accentColor : Color.secondary.opacity(0.15))
                            .foregroundStyle(step == currentStep ? .white : .primary)
                            .clipShape(Circle())
                        Text(title(for: step))
                            .font(.caption2.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(step == currentStep ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func title(for step: NegotiationStep) -> String {
        switch step {
        case .buildCoalition: return language == .norwegian ? "Bygg" : "Build"
        case .resolveConflicts: return language == .norwegian ? "Forhandle" : "Negotiate"
        case .draftPlatform: return language == .norwegian ? "Plattform" : "Platform"
        case .confidenceVote: return language == .norwegian ? "Votering" : "Vote"
        }
    }
}

private struct NegotiationStepFooter: View {
    @Binding var currentStep: NegotiationStep
    let language: AppLanguage
    let canGoForward: Bool

    var body: some View {
        HStack {
            if currentStep != .buildCoalition {
                Button(language == .norwegian ? "Tilbake" : "Back") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        currentStep = NegotiationStep(rawValue: max(0, currentStep.rawValue - 1)) ?? .buildCoalition
                    }
                }
                .buttonStyle(.bordered)
            }

            Spacer()

            if currentStep != .confidenceVote {
                Button(language == .norwegian ? "Neste steg" : "Next step") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        currentStep = NegotiationStep(rawValue: min(NegotiationStep.confidenceVote.rawValue, currentStep.rawValue + 1)) ?? .confidenceVote
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canGoForward)
            }
        }
    }
}

private struct NegotiationReadinessCard: View {
    let analysis: CoalitionAnalysis
    let metrics: NegotiationMetrics
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language == .norwegian ? "Forhandlingsstatus" : "Negotiation status")
                .font(.headline)
            Text(language == .norwegian
                 ? "Trykk direkte på seteblokker i salen eller på partier under for å bygge regjeringen."
                 : "Tap seats directly in the chamber or use the party chips below to build the government.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack {
                SummaryMetricView(title: language == .norwegian ? "Mandater" : "Seats", value: "\(analysis.totalSeats)")
                SummaryMetricView(title: language == .norwegian ? "Uløste krav" : "Open demands", value: "\(metrics.unresolvedCount)")
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct NegotiationMetricsCard: View {
    let metrics: NegotiationMetrics
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language == .norwegian ? "Oppdatert stabilitet" : "Updated stability")
                .font(.headline)

            CoalitionMeterView(
                title: language == .norwegian ? "Kompatibilitet" : "Compatibility",
                value: metrics.compatibility,
                label: "\(Int((metrics.compatibility * 100).rounded()))%"
            )
            CoalitionMeterView(
                title: language == .norwegian ? "Avtalenivå" : "Agreement level",
                value: metrics.agreement,
                label: "\(Int((metrics.agreement * 100).rounded()))%"
            )
            CoalitionMeterView(
                title: language == .norwegian ? "Overlevelsesevne" : "Survival chance",
                value: metrics.survival,
                label: "\(Int((metrics.survival * 100).rounded()))%"
            )

            HStack {
                SummaryMetricView(title: language == .norwegian ? "Gjenstående konflikter" : "Remaining conflicts", value: "\(metrics.remainingConflicts)")
                SummaryMetricView(title: language == .norwegian ? "Uløste krav" : "Open demands", value: "\(metrics.unresolvedCount)")
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct CompromiseIssueCard: View {
    private enum PartySelectionMode: String, CaseIterable, Identifiable {
        case selected
        case all

        var id: String { rawValue }
    }

    let issue: CoalitionNegotiationIssue
    let coalitionParties: [Party]
    let language: AppLanguage
    let decision: CompromiseDecision
    @Binding var budgetChange: Double
    let reaction: ParliamentaryTopicReaction
    let accept: () -> Void
    let reject: () -> Void
    @State private var selectedPartyShortName: String = ""
    @State private var selectionMode: PartySelectionMode = .selected

    private var selectedParty: Party? {
        coalitionParties.first(where: { $0.shortName == selectedPartyShortName }) ?? coalitionParties.first
    }

    private var strongestSupportParty: Party? {
        coalitionParties.max(by: { stanceStrength(for: $0) < stanceStrength(for: $1) })
    }

    private var strongestResistanceParty: Party? {
        coalitionParties.min(by: { stanceStrength(for: $0) < stanceStrength(for: $1) })
    }

    private var topicAccessibilityTitle: String {
        switch issue.topic {
        case .climateSpending:
            return language == .norwegian ? "klimasatsing" : "climate spending"
        case .centralization:
            return language == .norwegian ? "sentralisering" : "centralization"
        case .taxes:
            return language == .norwegian ? "skatt" : "taxes"
        case .publicServices:
            return language == .norwegian ? "velferdsmodell" : "public services"
        case .immigration:
            return language == .norwegian ? "innvandring" : "immigration"
        case .policing:
            return language == .norwegian ? "politi og trygghet" : "policing and safety"
        case .europe:
            return language == .norwegian ? "Europa-politikk" : "Europe policy"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CoalitionNegotiationIssueView(issue: issue, language: language)

            VStack(alignment: .leading, spacing: 6) {
                Text(language == .norwegian ? "Hva mener partiet?" : "What does the party think?")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Picker("", selection: $selectionMode) {
                        Text(language == .norwegian ? "Valgt parti" : "Selected").tag(PartySelectionMode.selected)
                        Text(language == .norwegian ? "Alle" : "All").tag(PartySelectionMode.all)
                    }
                    .pickerStyle(.segmented)

                    if selectionMode == .selected {
                        Picker("", selection: $selectedPartyShortName) {
                            ForEach(coalitionParties, id: \.shortName) { party in
                                Text(party.shortName).tag(party.shortName)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }

                HStack(spacing: 8) {
                    if let strongestSupportParty {
                        stanceTag(
                            title: language == .norwegian ? "Mest for" : "Most supportive",
                            party: strongestSupportParty,
                            color: .green
                        )
                    }

                    if let strongestResistanceParty {
                        stanceTag(
                            title: language == .norwegian ? "Mest imot" : "Most opposed",
                            party: strongestResistanceParty,
                            color: .orange
                        )
                    }
                }

                if selectionMode == .selected {
                    if let selectedParty {
                        partyStanceCard(for: selectedParty)
                    } else {
                        Text(language == .norwegian ? "Velg et parti for å se den konkrete linjen." : "Choose a party to see its exact line.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(coalitionParties, id: \.shortName) { party in
                            partyStanceCard(for: party)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(language == .norwegian ? "Budsjettgrep for dette temaet" : "Budget move for this theme")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(budgetChangeLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(budgetChange == 0 ? Color.secondary : (budgetChange > 0 ? Color.green : Color.orange))
                }

                SmoothBudgetGripSlider(
                    value: $budgetChange,
                    range: -200...200,
                    color: issueColor,
                    label: language == .norwegian ? "Budsjettgrep for \(topicAccessibilityTitle)" : "Budget move for \(topicAccessibilityTitle)",
                    valueDescription: budgetChangeLabel
                )

                Text(reactionLine)
                    .font(.caption)
                    .foregroundStyle(reaction.netSupport >= 0 ? Color.secondary : Color.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                compromiseButton(
                    title: language == .norwegian ? "Aksepter kompromiss" : "Accept compromise",
                    isActive: decision == .accepted,
                    color: .green,
                    action: accept
                )

                compromiseButton(
                    title: language == .norwegian ? "Avvis kompromiss" : "Reject compromise",
                    isActive: decision == .rejected,
                    color: .red,
                    action: reject
                )
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onAppear {
            if selectedPartyShortName.isEmpty {
                selectedPartyShortName = coalitionParties.first?.shortName ?? ""
            }
        }
    }

    @ViewBuilder
    private func partyStanceCard(for party: Party) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(party.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(party.color)

            Text(stanceText(for: party))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder
    private func stanceTag(title: String, party: Party, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(title): \(party.shortName)")
                .font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }

    @ViewBuilder
    private func compromiseButton(title: String, isActive: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(isActive ? color : color.opacity(0.28))
    }

    private func stanceText(for party: Party) -> String {
        if let detailedProgramStance = detailedProgramStance(for: party) {
            return detailedProgramStance
        }

        switch issue.topic {
        case .europe:
            switch party.shortName {
            case "MDG":
                return language == .norwegian ? "tydelig EU-positive og ønsker tettere europeisk samarbeid" : "clearly pro-EU and wants closer European cooperation"
            case "Sp":
                return language == .norwegian ? "EØS-kritiske og vil se på mulighetene for reforhandlinger" : "critical of the EEA and wants to examine renegotiation options"
            case "H", "V", "Ap":
                return language == .norwegian ? "vil holde en tydelig pro-europeisk linje" : "wants to keep a clearly pro-European line"
            case "FrP":
                return language == .norwegian ? "prioriterer nasjonal kontroll og er skeptiske til mer overføring av makt" : "prioritizes national control and is skeptical of further power transfer"
            default:
                return language == .norwegian ? "har egne nyanser, men må ta stilling til hvor tett Europa-linjen skal være" : "has its own nuance, but must decide how close the Europe line should be"
            }
        case .climateSpending:
            return party.environmentalFocus > 0.75
                ? (language == .norwegian ? "presser på for høyere klimaambisjon" : "pushes for a higher climate ambition")
                : (language == .norwegian ? "vil dempe kostnadene ved grønn omstilling" : "wants to contain the cost of green transition")
        case .centralization:
            return party.districtFocus > 0.7
                ? (language == .norwegian ? "vil flytte makt og tjenester ut i hele landet" : "wants to move power and services across the country")
                : (language == .norwegian ? "aksepterer mer sentral koordinering for styring" : "accepts more central coordination for governing")
        case .taxes:
            return party.taxWillingness > 0.6
                ? (language == .norwegian ? "vil bruke skatt for å finansiere staten tydeligere" : "wants to use taxes more aggressively to fund the state")
                : (language == .norwegian ? "vil holde skattetrykket lavere" : "wants to keep the tax burden lower")
        case .publicServices:
            return party.marketPreference > 0.6
                ? (language == .norwegian ? "ønsker mer valgfrihet og sterkere markedsinnslag" : "wants more choice and a stronger market role")
                : (language == .norwegian ? "vil ha tydeligere offentlig styring av velferden" : "wants clearer public control of welfare services")
        case .immigration:
            return party.immigrationLiberalism > 0.6
                ? (language == .norwegian ? "forsvarer en mer liberal linje for integrering og rettigheter" : "defends a more liberal line on integration and rights")
                : (language == .norwegian ? "vil ha en strammere kontrollinje" : "wants a stricter control line")
        case .policing:
            return party.immigrationLiberalism < 0.35
                ? (language == .norwegian ? "krever sterkere reaksjoner og synligere politi" : "demands stronger responses and more visible policing")
                : (language == .norwegian ? "er mer opptatt av forebygging og balanse" : "is more focused on prevention and balance")
        }
    }

    private var budgetChangeLabel: String {
        if abs(budgetChange) < 0.1 {
            return language == .norwegian ? "Ingen endring" : "No change"
        }

        let prefix = budgetChange > 0 ? "+" : ""
        return "\(prefix)\(Int(budgetChange)) \(language == .norwegian ? "mrd. kr" : "bn NOK")"
    }

    private var reactionLine: String {
        let supportText = language == .norwegian
            ? "Støtte: \(reaction.supportSeats) mandater"
            : "Support: \(reaction.supportSeats) seats"
        let resistanceText = language == .norwegian
            ? "Motstand: \(reaction.resistanceSeats) mandater"
            : "Resistance: \(reaction.resistanceSeats) seats"
        let coalitionText = reaction.coalitionPenalty > 0.02
            ? (language == .norwegian
                ? " Dette trekker også ned stødighet internt i regjeringen."
                : " This also weakens stability inside the coalition.")
            : ""

        return "\(supportText). \(resistanceText).\(coalitionText)"
    }

    private var issueColor: Color {
        switch issue.topic {
        case .climateSpending: return .green
        case .centralization: return .mint
        case .taxes: return .orange
        case .publicServices: return .teal
        case .immigration: return .purple
        case .policing: return .blue
        case .europe: return .indigo
        }
    }

    private func stanceStrength(for party: Party) -> Double {
        switch issue.topic {
        case .climateSpending:
            return party.budgetProfile.climateAndEnvironment
        case .centralization:
            return party.budgetProfile.transportAndRegionalPolicy
        case .taxes:
            return party.budgetProfile.businessAndTaxIncentives - party.taxWillingness
        case .publicServices:
            return (party.budgetProfile.welfareAndInclusion + party.budgetProfile.healthAndCare) / 2 - party.marketPreference
        case .immigration:
            return (party.budgetProfile.welfareAndInclusion * 0.6) + (party.immigrationLiberalism * 0.4)
        case .policing:
            return party.budgetProfile.policeAndJustice
        case .europe:
            return (party.budgetProfile.educationAndResearch + party.budgetProfile.defenseAndPreparedness) / 2 + party.internationalism
        }
    }

    private func detailedProgramStance(for party: Party) -> String? {
        guard let program = PartyProgramStore.program(forShortName: party.shortName, language: language) else {
            return nil
        }

        let priorities = program.keyPriorities.filter { matchesTopic($0, topic: issue.topic) }
        let policyPoints = program.policyPoints.filter {
            matchesTopic($0.title, topic: issue.topic) || matchesTopic($0.detail, topic: issue.topic)
        }

        var fragments: [String] = []

        if issue.topic == .europe, let explicitEuropeLine = explicitEuropeLine(for: party) {
            fragments.append(explicitEuropeLine)
        }

        if let priority = priorities.first {
            fragments.append(trimmed(priority, limit: 120))
        }

        if let point = policyPoints.first {
            fragments.append("\(point.title): \(trimmed(point.detail, limit: 150))")
        }

        if fragments.isEmpty {
            fragments.append(trimmed(program.summary, limit: 160))
        }

        return fragments.prefix(2).joined(separator: " ")
    }

    private func explicitEuropeLine(for party: Party) -> String? {
        switch party.shortName {
        case "MDG":
            return language == .norwegian
                ? "MDG er tydelig EU-positive og ønsker tettere europeisk samarbeid."
                : "MDG is clearly pro-EU and wants closer European cooperation."
        case "Sp":
            return language == .norwegian
                ? "Sp er EØS-kritiske og vil se på mulighetene for reforhandlinger."
                : "Sp is critical of the EEA and wants to examine renegotiation options."
        case "V":
            return language == .norwegian
                ? "Venstre vil knytte grønn omstilling, sikkerhet og økonomi tettere til Europa."
                : "Venstre wants to tie green transition, security, and the economy more closely to Europe."
        case "H":
            return language == .norwegian
                ? "Høyre vil holde en tydelig pro-europeisk linje gjennom NATO og samarbeid med Europa."
                : "Høyre wants to keep a clearly pro-European line through NATO and cooperation with Europe."
        default:
            return nil
        }
    }

    private func matchesTopic(_ text: String, topic: CoalitionNegotiationTopic) -> Bool {
        let lowercased = text.lowercased()
        let keywords: [String]

        switch topic {
        case .climateSpending:
            keywords = ["klima", "miljø", "natur", "grønn", "utslipp", "climate", "environment", "green"]
        case .centralization:
            keywords = ["distrikt", "lokal", "kommune", "sentral", "desentral", "regional", "local", "municip"]
        case .taxes:
            keywords = ["skatt", "avgift", "omfordel", "tax", "redistrib"]
        case .publicServices:
            keywords = ["velferd", "helse", "omsorg", "offentlig", "privat", "valgfrihet", "famil", "eldre", "welfare", "health", "care", "public", "private", "choice"]
        case .immigration:
            keywords = ["innvand", "integr", "asyl", "migration", "immigra"]
        case .policing:
            keywords = ["politi", "kriminal", "trygg", "beredskap", "justis", "crime", "police", "justice", "security"]
        case .europe:
            keywords = ["eu", "eøs", "eea", "europa", "europe", "nato", "internasjon"]
        }

        return keywords.contains { lowercased.contains($0) }
    }

    private func trimmed(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        let endIndex = text.index(text.startIndex, offsetBy: limit)
        return "\(text[..<endIndex])."
    }
}

private struct SmoothBudgetGripSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let color: Color
    let label: String
    let valueDescription: String

    private var normalizedValue: Double {
        guard range.upperBound > range.lowerBound else { return 0 }
        return (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    private var step: Double {
        5
    }

    private func setValue(_ newValue: Double, snapsToStep: Bool = false) {
        let clampedValue = min(max(newValue, range.lowerBound), range.upperBound)
        if snapsToStep {
            value = (clampedValue / step).rounded() * step
        } else {
            value = clampedValue
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width)
            let knobSize: CGFloat = 28
            let travel = max(1, width - knobSize)
            let knobX = normalizedValue * travel

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.18))
                    .frame(height: 12)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.35), color.opacity(0.9)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: knobX + knobSize / 2, height: 12)

                Rectangle()
                    .fill(Color.primary.opacity(0.18))
                    .frame(width: 2, height: 20)
                    .offset(x: (travel / 2) + (knobSize / 2) - 1)

                Circle()
                    .fill(.white)
                    .frame(width: knobSize, height: knobSize)
                    .shadow(color: .black.opacity(0.16), radius: 8, y: 2)
                    .overlay {
                        Circle()
                            .stroke(color.opacity(0.35), lineWidth: 2)
                    }
                    .offset(x: knobX)
            }
            .frame(height: knobSize)
            .animation(.easeOut(duration: 0.12), value: value)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let location = min(max(0, drag.location.x - knobSize / 2), travel)
                        let progress = location / travel
                        let rawValue = range.lowerBound + (progress * (range.upperBound - range.lowerBound))
                        setValue(rawValue)
                    }
                    .onEnded { _ in
                        setValue(value, snapsToStep: true)
                    }
            )
        }
        .frame(height: 30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(valueDescription)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                setValue(value + step, snapsToStep: true)
            case .decrement:
                setValue(value - step, snapsToStep: true)
            @unknown default:
                break
            }
        }
    }
}

private struct GovernmentPlatformView: View {
    let parties: [Party]
    let issues: [CoalitionNegotiationIssue]
    let decisions: [String: CompromiseDecision]
    let simulator: Simulator
    let language: AppLanguage
    let budgetFrame: Double
    let budgetFrameLocked: Bool

    private var acceptedIssues: [CoalitionNegotiationIssue] {
        issues.filter { decisions[$0.decisionKey] == .accepted }
    }

    private var rejectedIssues: [CoalitionNegotiationIssue] {
        issues.filter { decisions[$0.decisionKey] == .rejected }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language == .norwegian ? "Regjeringsplattform" : "Government platform")
                .font(.title3.weight(.bold))

            Text(language == .norwegian
                 ? "Avtaleteksten bygges live ut fra hvilke kompromisser du faktisk tar."
                 : "The agreement text is built live from the compromises you actually choose.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 10) {
                platformParagraph(
                    title: language == .norwegian ? "Regjeringsgrunnlag" : "Governing basis",
                    body: coalitionBasisLine
                )
                platformParagraph(
                    title: language == .norwegian ? "Prioriterte kompromisser" : "Accepted compromises",
                    body: acceptedLine
                )
                platformParagraph(
                    title: language == .norwegian ? "Åpne spenninger" : "Open tensions",
                    body: rejectedLine
                )
                platformParagraph(
                    title: language == .norwegian ? "Budsjettretning" : "Budget direction",
                    body: budgetDirectionLine
                )
                platformParagraph(
                    title: language == .norwegian ? "Forhandlet budsjettramme" : "Negotiated budget frame",
                    body: budgetFrameLine
                )
            }
            .padding()
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var coalitionBasisLine: String {
        let shortNames = parties.map(\.shortName).joined(separator: " + ")
        return language == .norwegian
            ? "Koalisjonen bygger på \(shortNames) og forsøker å samle et styringsdyktig flertall rundt felles ansvar."
            : "The coalition is built on \(shortNames) and tries to assemble a workable governing majority around shared responsibility."
    }

    private var acceptedLine: String {
        guard !acceptedIssues.isEmpty else {
            return language == .norwegian
                ? "Ingen kompromisser er formelt godtatt ennå."
                : "No compromises have been formally accepted yet."
        }

        let labels = acceptedIssues.map { platformTopicLabel(for: $0.topic) }.joined(separator: ", ")
        return language == .norwegian
            ? "Partiene har akseptert kompromisser om \(labels)."
            : "The parties have accepted compromises on \(labels)."
    }

    private var rejectedLine: String {
        guard !rejectedIssues.isEmpty else {
            return language == .norwegian
                ? "Det finnes foreløpig ingen åpne bruddlinjer i avtaleteksten."
                : "There are currently no explicit fracture lines left in the agreement text."
        }

        let labels = rejectedIssues.map { platformTopicLabel(for: $0.topic) }.joined(separator: ", ")
        return language == .norwegian
            ? "Følgende konfliktlinjer er fortsatt åpne: \(labels)."
            : "The following fault lines remain open: \(labels)."
    }

    private var budgetDirectionLine: String {
        if simulator.totalBudget > Simulator.statsbudsjett2026Total + 100 {
            return language == .norwegian
                ? "Plattformen legger opp til et ekspansivt budsjett med større offentlig handlingsrom."
                : "The platform points toward an expansive budget with more public fiscal room."
        } else if simulator.totalBudget < Simulator.statsbudsjett2026Total - 100 {
            return language == .norwegian
                ? "Plattformen legger opp til en strammere stat og tydeligere prioriteringspress."
                : "The platform points toward a tighter state and stronger prioritization pressure."
        } else {
            return language == .norwegian
                ? "Plattformen ligger nær basis og forsøker å kombinere styring med moderasjon."
                : "The platform stays near baseline and tries to combine governance with moderation."
        }
    }

    private var budgetFrameLine: String {
        if budgetFrameLocked {
            return language == .norwegian
                ? "Koalisjonen har låst en totalramme på \(Int(budgetFrame)) milliarder kroner som grunnlag for videre styring."
                : "The coalition has locked a total frame of \(Int(budgetFrame)) billion NOK as the basis for governing."
        }

        return language == .norwegian
            ? "Totalrammen for statsbudsjettet er fortsatt åpen og kan velte resten av avtalen."
            : "The total frame of the state budget is still open and can destabilize the rest of the agreement."
    }

    private func platformTopicLabel(for topic: CoalitionNegotiationTopic) -> String {
        switch topic {
        case .climateSpending: return language == .norwegian ? "klima" : "climate"
        case .centralization: return language == .norwegian ? "distrikt og sentralisering" : "regional balance"
        case .taxes: return language == .norwegian ? "skatt" : "tax"
        case .publicServices: return language == .norwegian ? "velferdsmodell" : "welfare model"
        case .immigration: return language == .norwegian ? "innvandring" : "immigration"
        case .policing: return language == .norwegian ? "trygghet og politi" : "policing"
        case .europe: return language == .norwegian ? "Europa-linjen" : "the Europe line"
        }
    }

    @ViewBuilder
    private func platformParagraph(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(body)
                .font(.subheadline)
        }
    }
}

private struct ConfidenceVoteDramaCard: View {
    let phase: ConfidenceVotePhase
    let metrics: NegotiationMetrics?
    let language: AppLanguage
    let callVote: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language == .norwegian ? "Dramatisk tillitsvotering" : "Dramatic confidence vote")
                .font(.title3.weight(.bold))

            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let metrics {
                HStack {
                    SummaryMetricView(title: language == .norwegian ? "Overlevelse" : "Survival", value: "\(Int((metrics.survival * 100).rounded()))%")
                    SummaryMetricView(title: language == .norwegian ? "Kompromissnivå" : "Agreement", value: "\(Int((metrics.agreement * 100).rounded()))%")
                }
            }

            Button(action: callVote) {
                Label(language == .norwegian ? "Kall inn salen" : "Call the chamber", systemImage: "building.columns")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(metrics?.unresolvedCount ?? 1 > 0 || phase == .calling || phase == .counting)
        }
        .padding()
        .background(backgroundColor.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var backgroundColor: Color {
        switch phase {
        case .idle: return .blue
        case .calling: return .orange
        case .counting: return .yellow
        case .survived: return .green
        case .collapsed: return .red
        }
    }

    private var statusText: String {
        switch phase {
        case .idle:
            return language == .norwegian
                ? "Løs de åpne konfliktene og kall deretter inn salen til votering."
                : "Resolve the open conflicts, then call the chamber to a vote."
        case .calling:
            return language == .norwegian
                ? "Presidenten kaller inn salen. Partiene låser posisjonene sine."
                : "The speaker is calling in the chamber. Parties are locking their positions."
        case .counting:
            return language == .norwegian
                ? "Stemmer telles. Små kompromisser avgjør nå om regjeringen står eller faller."
                : "Votes are being counted. Small compromises now decide whether the government stands or falls."
        case .survived:
            return language == .norwegian
                ? "Regjeringen overlever. Koalisjonen har akkurat nok disiplin til å holde."
                : "The government survives. The coalition has just enough discipline to hold."
        case .collapsed:
            return language == .norwegian
                ? "Regjeringen faller live. For mange konfliktlinjer ble stående åpne."
                : "The government collapses live. Too many fault lines were left open."
        }
    }
}

private struct NegotiationEmptyStateCard: View {
    let title: String
    let bodyText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct PartySupportListView: View {
    let support: [PartySupport]
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedText.string("results.partiesAndLeaders", language: appLanguage))
                .font(.title3)
                .fontWeight(.bold)

            Text(LocalizedText.string("results.partiesAndLeaders.subtitle", language: appLanguage))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(support) { item in
                HStack(spacing: 12) {
                    Circle()
                        .fill(item.party.color)
                        .frame(width: 12, height: 12)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.party.name)
                            .font(.headline)
                        Text(item.party.leader)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(item.percentage, specifier: "%.1f")%")
                            .font(.headline)
                            .monospacedDigit()

                        Text(item.percentage >= 4.0 ? LocalizedText.string("results.aboveThreshold", language: appLanguage) : LocalizedText.string("results.belowThreshold", language: appLanguage))
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundStyle(item.percentage >= 4.0 ? .green : .orange)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct BudgetComparisonView: View {
    let comparisons: [BudgetComparison]
    let referencePosts: [ActualBudgetPost]
    var showsAsExploration: Bool = false
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private func amountLabel(_ value: Double) -> String {
        "\(Int(value)) \(LocalizedText.string("results.billionsShort", language: appLanguage))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsAsExploration {
                Text(LocalizedText.string("results.selectedReferences", language: appLanguage))
                    .font(.headline)

                Text(LocalizedText.string("results.selectedReferences.body", language: appLanguage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(LocalizedText.string("results.compare.title", language: appLanguage))
                    .font(.title3)
                    .fontWeight(.bold)

                Text(LocalizedText.string("results.compare.body", language: appLanguage))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(comparisons.enumerated()), id: \.offset) { _, post in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(post.color)
                            .frame(width: 10, height: 10)
                            .padding(.top, 5)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(localizeBudgetName(post.name, language: appLanguage))
                                .font(.subheadline.weight(.semibold))
                            if !post.references.isEmpty {
                                Text(post.references.map { localizeBudgetName($0, language: appLanguage) }.joined(separator: " + "))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Text(localizeComparisonNote(post.comparisonNote, language: appLanguage))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer()
                    }

                    BudgetComparisonBar(
                        simulatedAmount: post.simulatedAmount,
                        actualAmount: post.actualAmount ?? post.simulatedAmount,
                        color: post.color
                    )

                    HStack(spacing: 10) {
                        BudgetValueCard(
                            title: LocalizedText.string("results.simulated", language: appLanguage),
                            value: amountLabel(post.simulatedAmount),
                            color: post.color
                        )

                        if let actualAmount = post.actualAmount {
                            BudgetValueCard(
                                title: LocalizedText.string("results.real", language: appLanguage),
                                value: amountLabel(actualAmount),
                                color: .orange
                            )

                            BudgetValueCard(
                                title: LocalizedText.string("results.delta", language: appLanguage),
                                value: post.difference > 0 ? "+\(amountLabel(post.difference))" : amountLabel(post.difference),
                                color: post.difference > 0 ? .green : (post.difference < 0 ? .red : .secondary)
                            )
                        } else {
                            BudgetValueCard(
                                title: LocalizedText.string("results.reference", language: appLanguage),
                                value: LocalizedText.string("results.noDirectLine", language: appLanguage),
                                color: .secondary
                            )

                            BudgetValueCard(
                                title: LocalizedText.string("results.delta", language: appLanguage),
                                value: LocalizedText.string("results.notAvailable", language: appLanguage),
                                color: .secondary
                            )
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            if !showsAsExploration {
                Divider()
                    .padding(.vertical, 4)

                Text(LocalizedText.string("results.referenceCategories", language: appLanguage))
                    .font(.headline)

                ForEach(Array(referencePosts.enumerated()), id: \.offset) { _, post in
                    HStack {
                        Text(localizeBudgetName(post.name, language: appLanguage))
                            .font(.caption)
                        Spacer()
                        Text("\(post.amount, specifier: "%.1f") \(LocalizedText.string("results.billionsShort", language: appLanguage))")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(showsAsExploration ? .thinMaterial : .regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private func localizeBudgetName(_ name: String, language: AppLanguage) -> String {
    guard language == .norwegian else { return name }

    switch name {
    case "Health and care": return "Helse og omsorg"
    case "Climate and environment": return "Klima og miljø"
    case "Education and research": return "Utdanning og forskning"
    case "Transport and regional policy": return "Samferdsel og distriktspolitikk"
    case "Defense and preparedness": return "Forsvar og beredskap"
    case "Police and justice": return "Politi og justis"
    case "Business and tax incentives": return "Næringsliv og skatteinsentiver"
    case "Welfare and inclusion": return "Velferd og inkludering"
    case "National Insurance Scheme": return "Folketrygden"
    case "Block grants to municipalities and counties": return "Rammetilskudd til kommuner og fylker"
    case "Regional health authorities": return "Regionale helseforetak"
    case "Defense": return "Forsvar"
    case "Transport": return "Samferdsel"
    case "Higher education, research, and vocational colleges": return "Høyere utdanning, forskning og fagskoler"
    case "Development aid": return "Bistand"
    case "Police and prosecution authority": return "Politi og påtalemyndighet"
    case "Ministry of Climate and Environment": return "Klima- og miljødepartementet"
    default: return name
    }
}

private func localizeComparisonNote(_ note: String, language: AppLanguage) -> String {
    guard language == .norwegian else { return note }

    switch note {
    case "Direct comparison against a selected 2026 health line.": return "Direkte sammenligning mot en valgt helsepost i 2026-budsjettet."
    case "Direct comparison against a selected 2026 climate line.": return "Direkte sammenligning mot en valgt klimapost i 2026-budsjettet."
    case "Direct comparison against a selected 2026 education and research line.": return "Direkte sammenligning mot en valgt utdannings- og forskningspost i 2026-budsjettet."
    case "Approximate comparison using transport plus regional block grants.": return "Omtrentlig sammenligning basert på samferdsel og regionale rammetilskudd."
    case "Direct comparison against the selected 2026 defense line.": return "Direkte sammenligning mot den valgte forsvarsposten i 2026-budsjettet."
    case "Direct comparison against the selected 2026 police and prosecution line.": return "Direkte sammenligning mot den valgte politi- og påtaleposten i 2026-budsjettet."
    case "Illustrative only. This category has no direct one-to-one 2026 state budget line in the simplified model.": return "Illustrativt eksempel. Denne kategorien har ingen direkte én-til-én-post i den forenklede 2026-modellen."
    case "Partial comparison against the National Insurance Scheme, not the full welfare state.": return "Delvis sammenligning mot folketrygden, ikke hele velferdsstaten."
    default: return note
    }
}

struct BudgetComparisonBar: View {
    let simulatedAmount: Double
    let actualAmount: Double
    let color: Color
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var maximum: Double {
        max(simulatedAmount, actualAmount, 1)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(LocalizedText.string("results.simulatedShort", language: appLanguage))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, alignment: .leading)

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(.quaternary)

                        Capsule()
                            .fill(color.opacity(0.85))
                            .frame(width: max(8, geometry.size.width * (simulatedAmount / maximum)))
                    }
                }
                .frame(height: 8)
            }

            HStack(spacing: 8) {
                Text(LocalizedText.string("results.referenceShort", language: appLanguage))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: 28, alignment: .leading)

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(.quaternary)

                        Capsule()
                            .fill(.orange.opacity(0.9))
                            .frame(width: max(8, geometry.size.width * (actualAmount / maximum)))
                    }
                }
                .frame(height: 8)
            }
        }
    }
}

struct BudgetValueCard: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
                .monospacedDigit()
                .lineLimit(2)
                .minimumScaleFactor(0.70)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Visualizes 169 parliamentary seats distributed with the modified Sainte-Lague method.
struct SeatsView: View {
    let distribution: SeatDistribution
    let highlightedShortNames: Set<String>
    let appLanguage: AppLanguage
    let showConfidenceOutcome: Bool
    let confidenceVotePassed: Bool
    var seatTapAction: ((Party) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visibleSeatCount = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedText.string("results.chamberTitle", language: appLanguage))
                .font(.title2)
                .fontWeight(.bold)
            Text(LocalizedText.string("results.chamberSubtitle", language: appLanguage))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            // Oppsummering av beregning
            HStack(spacing: 12) {
                StatBox(
                    numberText: "\(distribution.totalDistrictSeats)",
                    labelText: LocalizedText.string("results.districtSeats", language: appLanguage),
                    color: .blue
                )
                StatBox(
                    numberText: "\(distribution.totalLevellingSeats)",
                    labelText: LocalizedText.string("results.levelingSeats", language: appLanguage),
                    color: .orange
                )
                StatBox(
                    numberText: "\(distribution.totalSeats)",
                    labelText: LocalizedText.string("results.total", language: appLanguage),
                    color: .primary
                )
            }
            .padding(.vertical, 4)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 13), spacing: 4) {
                ForEach(Array(visibleSeatSequence.enumerated()), id: \.offset) { _, party in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(party.color)
                        .frame(height: 16)
                        .overlay {
                            if highlightedShortNames.contains(party.shortName) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .stroke(.white.opacity(0.7), lineWidth: 1)
                            }
                        }
                        .shadow(
                            color: highlightedShortNames.contains(party.shortName) ? party.color.opacity(0.45) : .clear,
                            radius: highlightedShortNames.contains(party.shortName) ? 5 : 0
                        )
                        .opacity(highlightedShortNames.isEmpty || highlightedShortNames.contains(party.shortName) ? 1.0 : 0.28)
                        .scaleEffect(highlightedShortNames.contains(party.shortName) ? 1.02 : 1.0)
                        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: highlightedShortNames)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            seatTapAction?(party)
                        }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(distribution.totalSeats) seats shown in the chamber")

            if showConfidenceOutcome, !highlightedShortNames.isEmpty {
                Label(
                    confidenceVotePassed
                        ? LocalizedText.string("results.votePasses", language: appLanguage)
                        : LocalizedText.string("results.voteFails", language: appLanguage),
                    systemImage: confidenceVotePassed ? "checkmark.seal.fill" : "xmark.seal.fill"
                )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(confidenceVotePassed ? .green : .red)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background((confidenceVotePassed ? Color.green : Color.red).opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            
            // Detaljert sammenligningstabell
            VStack(spacing: 8) {
                HStack {
                    Text(LocalizedText.string("results.party", language: appLanguage))
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 50, alignment: .leading)
                    Spacer()
                    Text("Dist.")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 40, alignment: .trailing)
                    Text("Lev.")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 35, alignment: .trailing)
                    Text(LocalizedText.string("results.simulated", language: appLanguage))
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 40, alignment: .trailing)
                    Text("2025")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 40, alignment: .trailing)
                    Text(LocalizedText.string("results.seatDelta", language: appLanguage))
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 40, alignment: .trailing)
                }
                .foregroundStyle(.secondary)
                .padding(.top, 8)
                
                ForEach(distribution.seatDetails) { detail in
                    if detail.totalSeats > 0 || detail.party.actualSeats > 0 {
                        SeatRow(detail: detail)
                    }
                }
            }
            
            // Forklaring
            if distribution.seatDetails.contains(where: { $0.belowThreshold }) {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.orange)
                        .font(.caption)
                    Text(LocalizedText.string("results.thresholdFootnote", language: appLanguage))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            revealSeats()
        }
        .onChange(of: distribution.totalSeats) { _, _ in
            revealSeats()
        }
    }
    
    /// Flat liste av partier i mandatrekkefølge (for rutenett-visning)
    private var seatSequence: [Party] {
        distribution.seatDetails.flatMap { detail in
            Array(repeating: detail.party, count: detail.totalSeats)
        }
    }

    private var visibleSeatSequence: [Party] {
        Array(seatSequence.prefix(visibleSeatCount))
    }

    private func revealSeats() {
        visibleSeatCount = reduceMotion ? seatSequence.count : 0
        guard !reduceMotion else { return }
        withAnimation(.easeOut(duration: 1.0)) {
            visibleSeatCount = seatSequence.count
        }
    }
}

struct CoalitionBuilderView: View {
    let details: [SeatDetail]
    let appLanguage: AppLanguage
    @Binding var selectedShortNames: Set<String>
    @Binding var confidenceVoteTriggered: Bool
    let analysis: CoalitionAnalysis?
    var showSummary: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(LocalizedText.string("results.coalitionBuilder", language: appLanguage))
                .font(.title3.weight(.bold))

            Text(LocalizedText.string("results.coalitionSubtitle", language: appLanguage))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            CoalitionMajorityProgressView(
                selectedSeats: selectedSeatCount,
                threshold: 85,
                language: appLanguage
            )

            VStack(alignment: .leading, spacing: 8) {
                Text(appLanguage == .norwegian ? "Raske testkoalisjoner" : "Quick test coalitions")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                FlowWrap(spacing: 8) {
                    ForEach(ChallengeCoalitionPreset.allCases) { preset in
                        Button {
                            selectedShortNames = Set(preset.shortNames)
                            confidenceVoteTriggered = false
                        } label: {
                            Label(preset.title(language: appLanguage), systemImage: preset.systemImage)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(.thinMaterial)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(preset.accessibilityLabel(language: appLanguage))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(LocalizedText.string("results.coalitionDrop", language: appLanguage))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                FlowWrap(spacing: 8) {
                    if selectedShortNames.isEmpty {
                        Text(LocalizedText.string("results.coalitionEmpty", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 6)
                    } else {
                        ForEach(selectedDetails) { detail in
                            CoalitionSelectionChip(detail: detail) {
                                selectedShortNames.remove(detail.party.shortName)
                                confidenceVoteTriggered = false
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .dropDestination(for: String.self) { items, _ in
                    for item in items {
                        selectedShortNames.insert(item)
                    }
                    confidenceVoteTriggered = false
                    return true
                }
            }

            Text(LocalizedText.string("results.availableParties", language: appLanguage))
                .font(.headline)

            FlowWrap(spacing: 10) {
                ForEach(details) { detail in
                    CoalitionPartyCard(
                        detail: detail,
                        isSelected: selectedShortNames.contains(detail.party.shortName),
                        onTap: {
                            toggle(detail.party.shortName)
                        }
                    )
                    .draggable(detail.party.shortName)
                }
            }

            if let analysis, showSummary {
                CoalitionSummaryView(
                    analysis: analysis,
                    appLanguage: appLanguage,
                    confidenceVoteTriggered: $confidenceVoteTriggered
                )
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var selectedDetails: [SeatDetail] {
        details.filter { selectedShortNames.contains($0.party.shortName) }
    }

    private var selectedSeatCount: Int {
        selectedDetails.reduce(0) { $0 + $1.totalSeats }
    }

    private func toggle(_ shortName: String) {
        if selectedShortNames.contains(shortName) {
            selectedShortNames.remove(shortName)
        } else {
            selectedShortNames.insert(shortName)
        }
        confidenceVoteTriggered = false
    }
}

enum CoalitionGoal: String, CaseIterable, Identifiable {
    case majority
    case lowConflict
    case climate
    case welfare

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch (self, language) {
        case (.majority, .norwegian): return "Flertall"
        case (.lowConflict, .norwegian): return "Lav konflikt"
        case (.climate, .norwegian): return "Klima"
        case (.welfare, .norwegian): return "Velferd"
        case (.majority, _): return "Majority"
        case (.lowConflict, _): return "Low conflict"
        case (.climate, _): return "Climate"
        case (.welfare, _): return "Welfare"
        }
    }

    var systemImage: String {
        switch self {
        case .majority: return "building.columns.fill"
        case .lowConflict: return "checkmark.shield.fill"
        case .climate: return "leaf.fill"
        case .welfare: return "heart.text.square.fill"
        }
    }
}

private struct CoalitionGoalCard: View {
    @Binding var selectedGoal: CoalitionGoal
    let analysis: CoalitionAnalysis?
    let language: AppLanguage

    private var assessment: String {
        guard let analysis else {
            return language == .norwegian
                ? "Velg partier for å se hvordan koalisjonen passer målet."
                : "Choose parties to see how the coalition fits the goal."
        }

        switch selectedGoal {
        case .majority:
            if analysis.hasMajority {
                return language == .norwegian ? "Koalisjonen har flertall og kan gå videre til forhandling." : "The coalition has a majority and can move into negotiation."
            }
            return language == .norwegian ? "Koalisjonen mangler \(analysis.seatsMissing) mandater for flertall." : "The coalition needs \(analysis.seatsMissing) more seats for a majority."
        case .lowConflict:
            return analysis.severeConflictCount == 0
                ? (language == .norwegian ? "Få harde konfliktlinjer. Dette er et styringsvennlig utgangspunkt." : "Few hard conflict lines. This is a governable starting point.")
                : (language == .norwegian ? "\(analysis.severeConflictCount) harde konfliktlinjer må håndteres før votering." : "\(analysis.severeConflictCount) hard conflict lines must be handled before the vote.")
        case .climate:
            let greenScore = analysis.selectedParties.map(\.environmentalFocus).reduce(0, +) / Double(max(1, analysis.selectedParties.count))
            return greenScore >= 0.58
                ? (language == .norwegian ? "Koalisjonen har nok grønn tyngde til et tydelig klimaavtrykk." : "The coalition has enough green weight for a clear climate profile.")
                : (language == .norwegian ? "Koalisjonen må forhandle inn sterkere klimatiltak for å nå dette målet." : "The coalition needs stronger climate compromises to meet this goal.")
        case .welfare:
            let welfareScore = analysis.selectedParties.map { ($0.healthPriority + $0.taxWillingness + (1.0 - $0.marketPreference)) / 3.0 }.reduce(0, +) / Double(max(1, analysis.selectedParties.count))
            return welfareScore >= 0.58
                ? (language == .norwegian ? "Koalisjonen har et solid offentlig velferdsgrunnlag." : "The coalition has a solid public welfare foundation.")
                : (language == .norwegian ? "Velferdsmålet krever tydeligere finansiering og offentlig styring." : "The welfare goal needs clearer financing and public control.")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(language == .norwegian ? "Koalisjonsmål" : "Coalition goal", systemImage: "target")
                .font(.headline)

            Picker(language == .norwegian ? "Mål" : "Goal", selection: $selectedGoal) {
                ForEach(CoalitionGoal.allCases) { goal in
                    Label(goal.title(language: language), systemImage: goal.systemImage)
                        .tag(goal)
                }
            }
            .pickerStyle(.segmented)

            Text(assessment)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

struct CoalitionMajorityProgressView: View {
    let selectedSeats: Int
    let threshold: Int
    let language: AppLanguage

    private var progress: Double {
        min(1.0, Double(selectedSeats) / Double(threshold))
    }

    private var hasMajority: Bool {
        selectedSeats >= threshold
    }

    private var statusText: String {
        if hasMajority {
            return language == .norwegian ? "Flertall oppnådd" : "Majority reached"
        }

        let missing = threshold - selectedSeats
        return language == .norwegian ? "Mangler \(missing) mandater" : "Needs \(missing) more seats"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(language == .norwegian ? "Flertallsgrense" : "Majority threshold", systemImage: "building.columns.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(selectedSeats) / \(threshold)")
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(hasMajority ? .green : .orange)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                    Capsule()
                        .fill(hasMajority ? Color.green : Color.orange)
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 12)

            Text(statusText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(hasMajority ? .green : .orange)
        }
        .padding(12)
        .background((hasMajority ? Color.green : Color.orange).opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(selectedSeats) of \(threshold) seats selected. \(statusText)")
    }
}

enum ChallengeCoalitionPreset: String, CaseIterable, Identifiable {
    case redGreen
    case rightWing
    case broadCenter

    var id: String { rawValue }

    var shortNames: [String] {
        switch self {
        case .redGreen:
            return ["Ap", "SV", "Sp", "R", "MDG"]
        case .rightWing:
            return ["FrP", "H", "KrF", "V"]
        case .broadCenter:
            return ["Ap", "Sp", "KrF", "V"]
        }
    }

    var systemImage: String {
        switch self {
        case .redGreen:
            return "leaf.circle.fill"
        case .rightWing:
            return "chart.line.uptrend.xyaxis.circle.fill"
        case .broadCenter:
            return "scale.3d"
        }
    }

    func title(language: AppLanguage) -> String {
        switch self {
        case .redGreen:
            return language == .norwegian ? "Rødgrønn" : "Red-green"
        case .rightWing:
            return language == .norwegian ? "Borgerlig" : "Right bloc"
        case .broadCenter:
            return language == .norwegian ? "Sentrum" : "Center bridge"
        }
    }

    func accessibilityLabel(language: AppLanguage) -> String {
        let parties = shortNames.joined(separator: ", ")
        return language == .norwegian
            ? "Velg koalisjonen \(title(language: language)): \(parties)"
            : "Select the \(title(language: language)) coalition: \(parties)"
    }
}

struct CoalitionSummaryView: View {
    let analysis: CoalitionAnalysis
    let appLanguage: AppLanguage
    @Binding var confidenceVoteTriggered: Bool

    private var compatibilityPercent: Int {
        Int((analysis.compatibilityScore * 100).rounded())
    }

    private var agreementPercent: Int {
        Int((analysis.agreementScore * 100).rounded())
    }

    private var survivalVerdict: String {
        if analysis.hasMajority &&
            analysis.survivalScore >= 0.72 &&
            analysis.compatibilityScore >= 0.58 &&
            analysis.severeConflictCount == 0 &&
            analysis.anchorTensionScore < 0.42 {
            return LocalizedText.string("results.survivalYes", language: appLanguage)
        } else if analysis.hasMajority &&
            analysis.survivalScore >= 0.52 &&
            analysis.severeConflictCount <= 1 {
            return LocalizedText.string("results.survivalClose", language: appLanguage)
        } else {
            return LocalizedText.string("results.survivalNo", language: appLanguage)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SummaryMetricView(
                    title: LocalizedText.string("results.coalitionSeats", language: appLanguage),
                    value: "\(analysis.totalSeats)"
                )
                SummaryMetricView(
                    title: LocalizedText.string("results.majorityLine", language: appLanguage),
                    value: "\(analysis.majorityThreshold)"
                )
            }

            if !analysis.hasMajority {
                Text(String(format: LocalizedText.string("results.needsSeats", language: appLanguage), "\(analysis.seatsMissing)"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            }

            CoalitionMeterView(
                title: LocalizedText.string("results.compatibility", language: appLanguage),
                value: analysis.compatibilityScore,
                label: "\(compatibilityPercent)%"
            )

            CoalitionMeterView(
                title: LocalizedText.string("results.agreementMeter", language: appLanguage),
                value: analysis.agreementScore,
                label: "\(agreementPercent)%"
            )

            CoalitionMeterView(
                title: LocalizedText.string("results.anchorTension", language: appLanguage),
                value: max(0, 1.0 - analysis.anchorTensionScore),
                label: "\(Int(((1.0 - analysis.anchorTensionScore) * 100).rounded()))%"
            )

            if analysis.severeConflictCount > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    Text(LocalizedText.string("results.conflictWarning", language: appLanguage))
                        .font(.headline)
                    Text(String(format: LocalizedText.string("results.conflictSummary", language: appLanguage), "\(analysis.severeConflictCount)"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !analysis.negotiationIssues.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(LocalizedText.string("results.negotiations", language: appLanguage))
                        .font(.headline)

                    ForEach(analysis.negotiationIssues) { issue in
                        CoalitionNegotiationIssueView(issue: issue, language: appLanguage)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(LocalizedText.string("results.ministerDistribution", language: appLanguage))
                    .font(.headline)

                Text(String(format: LocalizedText.string("results.primeMinister", language: appLanguage), analysis.ministerPosts.first?.party.leader ?? ""))
                    .font(.subheadline.weight(.semibold))

                ForEach(analysis.ministerSummary, id: \.party.shortName) { summary in
                    HStack {
                        Circle()
                            .fill(summary.party.color)
                            .frame(width: 10, height: 10)
                        Text(summary.party.shortName)
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(summary.count)")
                            .font(.subheadline.monospacedDigit())
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(LocalizedText.string("results.survivalQuestion", language: appLanguage))
                    .font(.headline)
                Text(survivalVerdict)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    confidenceVoteTriggered = true
                }
            } label: {
                Label(LocalizedText.string("results.confidenceVote", language: appLanguage), systemImage: "checklist.checked")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct FormationMomentView: View {
    let simulator: Simulator
    let appLanguage: AppLanguage
    let selectedShortNames: Set<String>
    let analysis: CoalitionAnalysis?

    private var leadingParty: Party? {
        simulator.voterSupport.first?.party
    }

    private var pressureState: String {
        if simulator.totalBudget > Simulator.statsbudsjett2026Total + 120 {
            return appLanguage == .norwegian ? "Budsjettpresset øker" : "Budget pressure is rising"
        } else if simulator.totalBudget < Simulator.statsbudsjett2026Total - 120 {
            return appLanguage == .norwegian ? "Stram styring preger rommet" : "Austerity pressure defines the room"
        } else {
            return appLanguage == .norwegian ? "Handlingsrommet er fortsatt åpent" : "The governing room is still open"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(LocalizedText.string("results.momentTitle", language: appLanguage))
                .font(.title3.weight(.bold))

            Text(momentBody)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    momentPills
                }

                VStack(spacing: 10) {
                    momentPills
                }
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [.indigo.opacity(0.18), .blue.opacity(0.08), .teal.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var momentPills: some View {
        MomentPill(
            title: LocalizedText.string("results.momentElection", language: appLanguage),
            value: leadingParty?.shortName ?? "—",
            color: leadingParty?.color ?? .blue
        )
        MomentPill(
            title: LocalizedText.string("results.momentCoalition", language: appLanguage),
            value: selectedShortNames.isEmpty ? "0" : "\(selectedShortNames.count)",
            color: .orange
        )
        MomentPill(
            title: LocalizedText.string("results.momentPressure", language: appLanguage),
            value: pressureState,
            color: .mint
        )
    }

    private var momentBody: String {
        if analysis != nil {
            return appLanguage == .norwegian
                ? "Valget er over. Nå teller ikke bare mandater, men hvem som kan holde sammen lenge nok til å styre."
                : "The election is over. Now it is not just about seats, but about who can hold together long enough to govern."
        }

        return appLanguage == .norwegian
            ? "Norge har akkurat holdt valg. Se salen fylle seg, bygg en koalisjon og kjenn presset fra budsjettet."
            : "Norway has just held an election. Watch the chamber fill, build a coalition, and feel the pressure of the budget."
    }
}

struct MomentPill: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .lineLimit(3)
                .minimumScaleFactor(0.68)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct CoalitionNegotiationIssueView: View {
    let issue: CoalitionNegotiationIssue
    let language: AppLanguage

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(issue.demander.color)
                .frame(width: 10, height: 10)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 4) {
                Text(negotiationTitle)
                    .font(.subheadline.weight(.semibold))
                Text(negotiationBody)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(Int((issue.intensity * 100).rounded()))%")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var negotiationTitle: String {
        switch issue.topic {
        case .climateSpending:
            return language == .norwegian
                ? "\(issue.demander.shortName) krever sterkere klimasatsing"
                : "\(issue.demander.shortName) demands stronger climate spending"
        case .centralization:
            return language == .norwegian
                ? "\(issue.demander.shortName) avviser mer sentralisering"
                : "\(issue.demander.shortName) rejects more centralization"
        case .taxes:
            return language == .norwegian
                ? "\(issue.demander.shortName) vil flytte skattenivået"
                : "\(issue.demander.shortName) wants to move the tax line"
        case .publicServices:
            return language == .norwegian
                ? "\(issue.demander.shortName) presser på for en annen velferdsmodell"
                : "\(issue.demander.shortName) pushes for a different welfare model"
        case .immigration:
            return language == .norwegian
                ? "\(issue.demander.shortName) truer med brudd i innvandringsspørsmålet"
                : "\(issue.demander.shortName) could break over immigration"
        case .policing:
            return language == .norwegian
                ? "\(issue.demander.shortName) vil ha en tydeligere trygghetslinje"
                : "\(issue.demander.shortName) wants a harder safety line"
        case .europe:
            return language == .norwegian
                ? "\(issue.demander.shortName) utfordrer linjen mot Europa"
                : "\(issue.demander.shortName) challenges the line toward Europe"
        }
    }

    private var negotiationBody: String {
        switch issue.topic {
        case .climateSpending:
            return language == .norwegian
                ? "Forvent krav om grønnere budsjettgrep før koalisjonen kan lande en avtale."
                : "Expect demands for greener budget choices before the coalition can settle."
        case .centralization:
            return language == .norwegian
                ? "Distriktshensyn og maktfordeling blir et tidlig konflikttema."
                : "Regional services and the balance of power become an early fault line."
        case .taxes:
            return language == .norwegian
                ? "Finansiering og fordelingsprofil må reforhandles."
                : "Financing and redistribution will need to be renegotiated."
        case .publicServices:
            return language == .norwegian
                ? "Synet på stat vs. marked kan låse helse, skole og velferd."
                : "Views on state versus market can jam health, school, and welfare policy."
        case .immigration:
            return language == .norwegian
                ? "Partiet signaliserer at kompromissrommet er smalt på kontroll og integrering."
                : "The party signals that room for compromise is narrow on control and integration."
        case .policing:
            return language == .norwegian
                ? "Det kommer press om tydeligere reaksjoner og mer synlig kontroll."
                : "Pressure is building for stricter responses and more visible enforcement."
        case .europe:
            return language == .norwegian
                ? "Internasjonalt samarbeid kan bli spørsmålet som holder koalisjonen våken."
                : "International cooperation may become the issue that keeps the coalition awake."
        }
    }
}

struct CoalitionPartyCard: View {
    let detail: SeatDetail
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Circle()
                    .fill(detail.party.color)
                    .frame(width: 12, height: 12)
                Text(detail.party.shortName)
                    .font(.subheadline.weight(.semibold))
                Text("\(detail.totalSeats)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    detail.party.color.opacity(0.18)
                } else {
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(.thinMaterial)
                }
            }
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(isSelected ? "Remove" : "Add") \(detail.party.name), \(detail.totalSeats) seats")
        .accessibilityHint("Double tap to update the coalition")
    }
}

struct CoalitionSelectionChip: View {
    let detail: SeatDetail
    let remove: () -> Void

    var body: some View {
        Button(action: remove) {
            HStack(spacing: 8) {
                Circle()
                    .fill(detail.party.color)
                    .frame(width: 10, height: 10)
                Text("\(detail.party.shortName) \(detail.totalSeats)")
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(detail.party.color.opacity(0.14))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remove \(detail.party.name), \(detail.totalSeats) seats from the coalition")
        .accessibilityHint("Double tap to remove this party")
    }
}

struct CoalitionMeterView: View {
    let title: String
    let value: Double
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.red.opacity(0.8), .orange.opacity(0.8), .green.opacity(0.85)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * value)
                }
            }
            .frame(height: 10)
        }
    }
}

struct SummaryMetricView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .lineLimit(3)
                .minimumScaleFactor(0.62)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct FlowWrap<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// En rad i mandattabellen
struct SeatRow: View {
    let detail: SeatDetail
    
    var diff: Int {
        detail.totalSeats - detail.party.actualSeats
    }

    var diffColor: Color {
        diff == 0 ? .secondary : (diff > 0 ? .green : .red)
    }
    
    var body: some View {
        HStack {
            HStack(spacing: 6) {
                Circle()
                    .fill(detail.party.color)
                    .frame(width: 10, height: 10)
                Text(detail.party.shortName)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(width: 50, alignment: .leading)
            
            Spacer()
            
                        Text("\(detail.districtSeats)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 40, alignment: .trailing)
            
            Text(detail.belowThreshold ? "–" : "\(detail.levellingSeats)")
                .font(.caption)
                .foregroundStyle(detail.belowThreshold ? .orange : .secondary)
                .monospacedDigit()
                .frame(width: 35, alignment: .trailing)
            
            Text("\(detail.totalSeats)")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .frame(width: 40, alignment: .trailing)
            
            Text("\(detail.party.actualSeats)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 40, alignment: .trailing)
            
            Text(diff > 0 ? "+\(diff)" : "\(diff)")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(diffColor)
                .monospacedDigit()
                .frame(width: 40, alignment: .trailing)
        }
    }
}

/// Liten statistikkboks som viser et tall med etikett
struct StatBox: View {
    let numberText: String
    let labelText: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Text(numberText)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(color)
                .monospacedDigit()
            Text(labelText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
