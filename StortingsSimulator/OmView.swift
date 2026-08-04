//
//  OmView.swift
//  Stortingssimulator
//
//  Created by Jakob on 23/04/2026.
//


import SwiftUI

/// About screen explaining the app's educational purpose and personal motivation.
struct AboutView: View {
    let startOpeningStory: () -> Void
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Hero
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "building.columns.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.tint)
                            .padding(.bottom, 4)
                        
                        Text(LocalizedText.string("about.heroTitle", language: appLanguage))
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text(LocalizedText.string("about.heroSubtitle", language: appLanguage))
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedText.string("language.title", language: appLanguage))
                            .font(.headline)
                        Text(LocalizedText.string("language.subtitle", language: appLanguage))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Picker("Language", selection: $appLanguageRawValue) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.displayName).tag(language.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    AboutReplayIntroCard(
                        language: appLanguage,
                        startOpeningStory: startOpeningStory
                    )
                    .padding(.horizontal)

                    InfoSection(
                        icon: "chart.line.uptrend.xyaxis",
                        title: appLanguage == .norwegian ? "Pedagogisk og realistisk modell" : "Educational and realistic model",
                        bodyText: appLanguage == .norwegian
                            ? "Pedagogisk modus viser tydeligere hvordan prioriteringer påvirker partiene. Realistisk modus demper utslagene og legger mer vekt på 2025-resultatet, sperregrensen og mandatfordelingen."
                            : "Educational mode makes the effect of priorities easier to read. Realistic mode dampens swings and gives more weight to the 2025 result, the threshold, and seat allocation."
                    )
                    
                    // Seksjoner
                    InfoSection(
                        icon: "graduationcap.fill",
                        title: LocalizedText.string("about.students.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.students.body", language: appLanguage)
                    )
                    
                    InfoSection(
                        icon: "lightbulb.fill",
                        title: LocalizedText.string("about.why.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.why.body", language: appLanguage)
                    )
                    
                    InfoSection(
                        icon: "checkmark.shield.fill",
                        title: LocalizedText.string("about.model.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.model.body", language: appLanguage)
                    )
                    
                    InfoSection(
                        icon: "function",
                        title: LocalizedText.string("about.method.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.method.body", language: appLanguage)
                    )
                    
                    InfoSection(
                        icon: "chart.line.uptrend.xyaxis",
                        title: LocalizedText.string("about.election.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.election.body", language: appLanguage)
                    )
                    
                    InfoSection(
                        icon: "exclamationmark.triangle.fill",
                        title: LocalizedText.string("about.context.title", language: appLanguage),
                        bodyText: LocalizedText.string("about.context.body", language: appLanguage)
                    )

                    NavigationLink {
                        PartyProgramListView()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "arrow.down.doc.fill")
                                .font(.title2)
                                .foregroundStyle(.tint)
                                .frame(width: 32)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(LocalizedText.string("about.guides.title", language: appLanguage))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(LocalizedText.string("about.guides.body", language: appLanguage))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.regularMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }
                    .buttonStyle(.plain)
                    
                    // Bygget med
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedText.string("about.builtWith", language: appLanguage))
                            .font(.headline)
                        HStack(spacing: 12) {
                            TechnologyBadge(name: "SwiftUI")
                            TechnologyBadge(name: "Swift Charts")
                            TechnologyBadge(name: "Observation")
                            TechnologyBadge(name: "Sainte-Laguë")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)
                    
                    Text(LocalizedText.string("about.challenge", language: appLanguage))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .padding(.vertical)
            }
            .navigationTitle(LocalizedText.string("tab.about", language: appLanguage))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct AboutReplayIntroCard: View {
    let language: AppLanguage
    let startOpeningStory: () -> Void

    var body: some View {
        Button(action: startOpeningStory) {
            HStack(spacing: 14) {
                Image(systemName: "play.rectangle.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 42, height: 42)
                    .background(Color.blue.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(language == .norwegian ? "Start introduksjonen på nytt" : "Replay the introduction")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(language == .norwegian ? "Se den korte gjennomgangen av valget, mandatene og forhandlingene igjen." : "Watch the short walkthrough of the election, seats, and negotiations again.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(language == .norwegian ? "Start introduksjonen på nytt" : "Replay the introduction")
    }
}

struct InfoSection: View {
    let icon: String
    let title: String
    let bodyText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(.tint)
                    .font(.title3)
                Text(title)
                    .font(.headline)
            }
            Text(bodyText)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

struct TechnologyBadge: View {
    let name: String
    
    var body: some View {
        Text(name)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.tint.opacity(0.15))
            .foregroundStyle(.tint)
            .clipShape(Capsule())
    }
}
