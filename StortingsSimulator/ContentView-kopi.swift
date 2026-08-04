import SwiftUI

struct ContentView: View {
    @State private var simulator = Simulator()
    @State private var selectedTab: AppTab = .explore
    @State private var showOpeningStory = false
    @State private var selectedCoalitionShortNames: Set<String> = []
    @State private var confidenceVoteTriggered = false
    @AppStorage("hasSeenOpeningStory") private var hasSeenOpeningStory = false
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }
    
    var body: some View {
        VStack(spacing: 0) {
            selectedTabView
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            AppTabBar(selectedTab: $selectedTab, language: appLanguage)
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)
        }
        .background(Color(.systemBackground))
        .overlay {
            if showOpeningStory {
                OpeningStoryView(
                    simulator: simulator,
                    appLanguageRawValue: $appLanguageRawValue,
                    dismiss: {
                        hasSeenOpeningStory = true
                        withAnimation(.easeInOut(duration: 0.35)) {
                            showOpeningStory = false
                            selectedTab = .explore
                        }
                    }
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .task {
            if !hasSeenOpeningStory {
                showOpeningStory = true
            }
        }
    }

    @ViewBuilder
    private var selectedTabView: some View {
        switch selectedTab {
        case .explore:
            PrioritiesView(
                simulator: simulator,
                selectedTab: $selectedTab
            )
        case .results:
            ResultsView(
                simulator: simulator,
                selectedCoalitionShortNames: $selectedCoalitionShortNames,
                confidenceVoteTriggered: $confidenceVoteTriggered
            )
        case .negotiations:
            NegotiationsView(
                simulator: simulator,
                selectedCoalitionShortNames: $selectedCoalitionShortNames,
                confidenceVoteTriggered: $confidenceVoteTriggered
            )
        case .about:
            AboutView(
                startOpeningStory: {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        showOpeningStory = true
                    }
                }
            )
        }
    }
}

enum AppTab: CaseIterable, Identifiable {
    case explore
    case results
    case negotiations
    case about

    var id: Self { self }

    var localizationKey: String {
        switch self {
        case .explore: return "tab.explore"
        case .results: return "tab.results"
        case .negotiations: return "tab.negotiations"
        case .about: return "tab.about"
        }
    }

    var systemImage: String {
        switch self {
        case .explore: return "slider.horizontal.3"
        case .results: return "chart.bar.fill"
        case .negotiations: return "person.3.sequence.fill"
        case .about: return "info.circle"
        }
    }
}

private struct AppTabBar: View {
    @Binding var selectedTab: AppTab
    let language: AppLanguage

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 20, weight: .semibold))

                        Text(LocalizedText.string(tab.localizationKey, language: language))
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .foregroundStyle(selectedTab == tab ? Color.accentColor : Color.secondary)
                    .background {
                        if selectedTab == tab {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.accentColor.opacity(0.14))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedText.string(tab.localizationKey, language: language))
                .accessibilityAddTraits(selectedTab == tab ? [.isSelected] : [])
            }
        }
        .padding(6)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
    }
}

#Preview {
    ContentView()
}

private struct OpeningStoryView: View {
    let simulator: Simulator
    @Binding var appLanguageRawValue: String
    let dismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = 0
    @State private var visibleSeats = 0
    @State private var hasStartedAutoSequence = false

    private let totalStages = 7

    private var language: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var stageTitle: String {
        LocalizedText.string("opening.title.\(stage)", language: language)
    }

    private var stageBody: String {
        LocalizedText.string("opening.body.\(stage)", language: language)
    }

    private var stageDetail: String {
        LocalizedText.string("opening.detail.\(stage)", language: language)
    }

    private var stageCounterLabel: String {
        let format = LocalizedText.string("opening.stepCounter", language: language)
        return String(format: format, stage + 1, totalStages)
    }

    private var seatSequence: [Party] {
        simulator.seatDistribution.seatDetails.flatMap { detail in
            Array(repeating: detail.party, count: detail.totalSeats)
        }
    }

    private var visibleSeatSequence: [Party] {
        Array(seatSequence.prefix(visibleSeats))
    }

    var body: some View {
        GeometryReader { proxy in
            let isCompactHeight = proxy.size.height < 760
            let topContentPadding = max(proxy.safeAreaInsets.top + (isCompactHeight ? 8 : 24), isCompactHeight ? 36 : 72)
            let slideHeight: CGFloat = isCompactHeight ? 350 : 360
            let seatPreviewHeight: CGFloat = isCompactHeight ? 112 : 180
            let controlSpacing: CGFloat = isCompactHeight ? 16 : 30
            let controlCardPadding: CGFloat = isCompactHeight ? 14 : 20

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.10, blue: 0.23),
                        Color(red: 0.05, green: 0.18, blue: 0.35),
                        Color(red: 0.07, green: 0.26, blue: 0.31)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: isCompactHeight ? 14 : 24) {
                        HStack(alignment: .top, spacing: 16) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(LocalizedText.string("language.title", language: language))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.75))

                                Picker("", selection: $appLanguageRawValue) {
                                    ForEach(AppLanguage.allCases) { language in
                                        Text(language.displayName).tag(language.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 180)
                            }

                            Spacer()

                            Button(LocalizedText.string("opening.skip", language: language), action: dismiss)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.8))
                        }

                        TabView(selection: $stage) {
                            ForEach(0..<totalStages, id: \.self) { index in
                                OpeningStorySlide(
                                    language: language,
                                    stage: index,
                                    totalStages: totalStages,
                                    isCompactHeight: isCompactHeight
                                )
                                .tag(index)
                                .padding(.horizontal, 20)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: slideHeight)

                        VStack(spacing: controlSpacing) {
                            SeatArcPreview(parties: visibleSeatSequence)
                                .frame(height: seatPreviewHeight)
                                .padding(.horizontal, 12)
                                .padding(.bottom, isCompactHeight ? 6 : 14)

                            HStack(spacing: 10) {
                                ForEach(0..<totalStages, id: \.self) { index in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.35)) {
                                            stage = index
                                            visibleSeats = min(seatSequence.count, Int(Double(seatSequence.count) * stageSeatProgress(for: index)))
                                        }
                                    } label: {
                                        Capsule()
                                            .fill(index <= stage ? .white : .white.opacity(0.22))
                                            .frame(width: index == stage ? 42 : 18, height: 6)
                                            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: stage)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            HStack(spacing: 12) {
                                Button(LocalizedText.string("opening.previous", language: language)) {
                                    withAnimation(.easeInOut(duration: 0.35)) {
                                        stage = max(0, stage - 1)
                                        visibleSeats = min(seatSequence.count, Int(Double(seatSequence.count) * stageSeatProgress(for: stage)))
                                    }
                                }
                                .buttonStyle(.bordered)
                                .disabled(stage == 0)

                                Spacer()

                                Button(stage == totalStages - 1 ? LocalizedText.string("opening.cta", language: language) : LocalizedText.string("opening.next", language: language)) {
                                    if stage == totalStages - 1 {
                                        dismiss()
                                    } else {
                                        withAnimation(.easeInOut(duration: 0.35)) {
                                            stage += 1
                                            visibleSeats = min(seatSequence.count, Int(Double(seatSequence.count) * stageSeatProgress(for: stage)))
                                        }
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding(controlCardPadding)
                        .background(.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(.white.opacity(0.12), lineWidth: 1)
                        }
                        .padding(.horizontal)

                        if !isCompactHeight {
                            Button(action: dismiss) {
                                Label(LocalizedText.string("opening.cta", language: language), systemImage: "building.columns.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            .foregroundStyle(Color(red: 0.04, green: 0.12, blue: 0.24))
                            .padding(.horizontal)
                        }
                    }
                    .frame(minHeight: proxy.size.height - 24)
                    .padding(.top, topContentPadding)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
        }
        .task {
            if !hasStartedAutoSequence {
                hasStartedAutoSequence = true
                await playSequence()
            }
        }
    }

    private func playSequence() async {
        visibleSeats = 0
        stage = 0

        if reduceMotion {
            visibleSeats = seatSequence.count
            stage = totalStages - 1
            return
        }

        for nextStage in 0..<totalStages {
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.6)) {
                    stage = nextStage
                }
                withAnimation(.easeOut(duration: 1.2)) {
                    visibleSeats = min(seatSequence.count, Int(Double(seatSequence.count) * stageSeatProgress(for: nextStage)))
                }
            }

            try? await Task.sleep(for: .seconds(30))
        }
    }

    private func stageSeatProgress(for stage: Int) -> Double {
        switch stage {
        case 0: return 0.22
        case 1: return 0.38
        case 2: return 0.55
        case 3: return 0.70
        case 4: return 0.83
        case 5: return 0.93
        default: return 1.0
        }
    }
}

private struct OpeningStorySlide: View {
    let language: AppLanguage
    let stage: Int
    let totalStages: Int
    let isCompactHeight: Bool

    private var stageTitle: String {
        LocalizedText.string("opening.title.\(stage)", language: language)
    }

    private var stageBody: String {
        LocalizedText.string("opening.body.\(stage)", language: language)
    }

    private var stageDetail: String {
        LocalizedText.string("opening.detail.\(stage)", language: language)
    }

    private var stageCounterLabel: String {
        let format = LocalizedText.string("opening.stepCounter", language: language)
        return String(format: format, stage + 1, totalStages)
    }

    var body: some View {
        VStack(spacing: isCompactHeight ? 8 : 16) {
            Text(LocalizedText.string("opening.kicker", language: language))
                .font((isCompactHeight ? Font.caption2 : Font.caption).weight(.semibold))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(stageCounterLabel)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, isCompactHeight ? 5 : 6)
                .background(.white.opacity(0.12))
                .clipShape(Capsule())
                .foregroundStyle(.white.opacity(0.88))

            Text(stageTitle)
                .font(.system(isCompactHeight ? .title2 : .largeTitle, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .lineLimit(isCompactHeight ? 3 : 3)
                .minimumScaleFactor(0.58)
                .layoutPriority(3)

            Text(stageBody)
                .font(isCompactHeight ? .callout : .title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.82))
                .lineLimit(isCompactHeight ? 3 : 3)
                .minimumScaleFactor(0.62)
                .layoutPriority(2)

            Text(stageDetail)
                .font(isCompactHeight ? .caption2 : .subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.70))
                .lineLimit(isCompactHeight ? 6 : 4)
                .minimumScaleFactor(0.58)
                .layoutPriority(1)
        }
        .frame(maxHeight: .infinity, alignment: .center)
    }
}

private struct SeatArcPreview: View {
    let parties: [Party]

    private let seatColumns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 13)

    var body: some View {
        LazyVGrid(columns: seatColumns, spacing: 6) {
            ForEach(Array(parties.enumerated()), id: \.offset) { _, party in
                Circle()
                    .fill(party.color)
                    .frame(height: 14)
                    .shadow(color: party.color.opacity(0.35), radius: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(parties.count) parliamentary seats")
    }
}
