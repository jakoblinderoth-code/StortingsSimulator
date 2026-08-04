import SwiftUI
import Charts

struct RealisticView: View {
    let simulator: Simulator
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private func supportLabel(_ value: Double) -> String {
        String(format: "%.1f%%", value)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedText.string("realistic.title", language: appLanguage))
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(LocalizedText.string("realistic.subtitle", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(LocalizedText.string("realistic.support", language: appLanguage))
                            .font(.title3)
                            .fontWeight(.bold)

                        Chart {
                            ForEach(simulator.realisticSupport) { support in
                                BarMark(
                                    x: .value("Oppslutning", support.percentage),
                                    y: .value("Party", support.party.shortName)
                                )
                                .foregroundStyle(support.party.color)
                                .annotation(position: .trailing) {
                                    Text(supportLabel(support.percentage))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            RuleMark(x: .value("Threshold", 4.0))
                                .foregroundStyle(.orange)
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
                        }
                        .frame(height: 320)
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
                    }
                    .padding()
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    RealisticExplanationView()
                        .padding(.horizontal)

                    ModelComparisonView(
                        educational: simulator.voterSupport,
                        realistic: simulator.realisticSupport
                    )
                    .padding(.horizontal)

                    SeatsView(
                        distribution: simulator.realisticSeatDistribution,
                        highlightedShortNames: [],
                        appLanguage: appLanguage,
                        showConfidenceOutcome: false,
                        confidenceVotePassed: false
                    )
                        .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle(LocalizedText.string("realistic.nav", language: appLanguage))
        }
    }
}

struct RealisticExplanationView: View {
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedText.string("realistic.changes", language: appLanguage))
                .font(.title3)
                .fontWeight(.bold)

            Text(LocalizedText.string("realistic.changes.body", language: appLanguage))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Label(LocalizedText.string("realistic.point1", language: appLanguage), systemImage: "chart.bar.doc.horizontal")
                Label(LocalizedText.string("realistic.point2", language: appLanguage), systemImage: "dial.medium")
                Label(LocalizedText.string("realistic.point3", language: appLanguage), systemImage: "list.bullet.clipboard")
                Label(LocalizedText.string("realistic.point4", language: appLanguage), systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ModelComparisonView: View {
    let educational: [PartySupport]
    let realistic: [PartySupport]
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedText.string("comparison.title", language: appLanguage))
                .font(.title3)
                .fontWeight(.bold)

            Text(LocalizedText.string("comparison.body", language: appLanguage))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 12) {
                ModelColumn(
                    title: LocalizedText.string("comparison.educational", language: appLanguage),
                    symbol: "slider.horizontal.3",
                    support: educational
                )

                ModelColumn(
                    title: LocalizedText.string("comparison.realistic", language: appLanguage),
                    symbol: "chart.line.uptrend.xyaxis",
                    support: realistic
                )
            }
        }
        .padding()
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ModelColumn: View {
    let title: String
    let symbol: String
    let support: [PartySupport]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.headline)

            ForEach(support.prefix(5)) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(item.party.color)
                                .frame(width: 8, height: 8)
                            Text(item.party.shortName)
                                .font(.subheadline.weight(.semibold))
                        }

                        Spacer()

                        Text("\(item.percentage, specifier: "%.1f")%")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(.quaternary)

                            Capsule()
                                .fill(item.party.color)
                                .frame(width: max(8, geometry.size.width * (item.percentage / 30.0)))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
