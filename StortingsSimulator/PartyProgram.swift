import Foundation
import SwiftUI

struct PolicyPoint: Codable, Hashable {
    let title: String
    let detail: String
    let sourceLabel: String
    let sourceURL: String
}

struct PartySourceDocument: Codable, Hashable {
    let shortName: String
    let title: String
    let sourceURL: String
    let localPath: String
    let fetchedAt: String
    let excerpt: String
}

struct PartyProgram: Codable, Identifiable, Hashable {
    let shortName: String
    let name: String
    let sourceTitle: String
    let summary: String
    let keyPriorities: [String]
    let policyPoints: [PolicyPoint]

    var id: String { shortName }

    private enum CodingKeys: String, CodingKey {
        case shortName
        case name
        case sourceTitle
        case summary
        case keyPriorities
        case policyPoints
    }

    init(
        shortName: String,
        name: String,
        sourceTitle: String,
        summary: String,
        keyPriorities: [String],
        policyPoints: [PolicyPoint]
    ) {
        self.shortName = shortName
        self.name = name
        self.sourceTitle = sourceTitle
        self.summary = summary
        self.keyPriorities = keyPriorities
        self.policyPoints = policyPoints
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        shortName = try container.decode(String.self, forKey: .shortName)
        name = try container.decode(String.self, forKey: .name)
        sourceTitle = try container.decode(String.self, forKey: .sourceTitle)
        summary = try container.decode(String.self, forKey: .summary)
        keyPriorities = try container.decode([String].self, forKey: .keyPriorities)
        policyPoints = try container.decodeIfPresent([PolicyPoint].self, forKey: .policyPoints) ?? []
    }
}

enum PartyProgramStore {
    static func loadPrograms(language: AppLanguage) -> [PartyProgram] {
        switch language {
        case .english:
            return englishFallbackPrograms.sorted { $0.name < $1.name }
        case .norwegian:
            return loadNorwegianPrograms()
        }
    }

    static func program(forShortName shortName: String, language: AppLanguage) -> PartyProgram? {
        loadPrograms(language: language).first { $0.shortName == shortName }
    }

    private static var candidateBundles: [Bundle] {
        [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks
    }

    private static func loadPrograms(from bundle: Bundle) -> [PartyProgram]? {
        guard let url = bundle.url(forResource: "PartyPrograms", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let programs = try? JSONDecoder().decode([PartyProgram].self, from: data) else {
            return nil
        }

        return programs
    }

    private static func loadNorwegianPrograms() -> [PartyProgram] {
        let fallbackByShortName = Dictionary(uniqueKeysWithValues: norwegianFallbackPrograms.map { ($0.shortName, $0) })

        for bundle in candidateBundles {
            guard let localizedPrograms = loadPrograms(from: bundle) else {
                continue
            }

            let mergedPrograms = localizedPrograms.map { program in
                guard let fallback = fallbackByShortName[program.shortName] else {
                    return program
                }

                return PartyProgram(
                    shortName: program.shortName,
                    name: program.name,
                    sourceTitle: program.sourceTitle,
                    summary: program.summary,
                    keyPriorities: program.keyPriorities,
                    policyPoints: fallback.policyPoints
                )
            }

            if mergedPrograms.allSatisfy({ !$0.policyPoints.isEmpty }) {
                return mergedPrograms.sorted { $0.name < $1.name }
            }
        }

        return norwegianFallbackPrograms.sorted { $0.name < $1.name }
    }

    private static let englishFallbackPrograms = PartyProgramFallbackData.englishPrograms
    private static let norwegianFallbackPrograms = PartyProgramFallbackData.norwegianPrograms
}

enum PartySourceStore {
    static func documents(forShortName shortName: String) -> [PartySourceDocument] {
        loadDocuments()
            .filter { $0.shortName == shortName }
            .sorted { $0.title < $1.title }
    }

    private static func loadDocuments() -> [PartySourceDocument] {
        for bundle in candidateBundles {
            if let documents = loadDocuments(from: bundle) {
                return documents
            }
        }

        return []
    }

    private static var candidateBundles: [Bundle] {
        [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks
    }

    private static func loadDocuments(from bundle: Bundle) -> [PartySourceDocument]? {
        guard let url = bundle.url(forResource: "PartySourceSnapshot", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let documents = try? JSONDecoder().decode([PartySourceDocument].self, from: data) else {
            return nil
        }

        return documents
    }
}

struct PartyProgramListView: View {
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue
    @State private var searchText = ""

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var programs: [PartyProgram] {
        let allPrograms = PartyProgramStore.loadPrograms(language: appLanguage)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.isEmpty else {
            return allPrograms
        }

        return allPrograms.filter { program in
            program.name.localizedStandardContains(query) ||
                program.shortName.localizedStandardContains(query) ||
                program.summary.localizedStandardContains(query) ||
                program.keyPriorities.contains { $0.localizedStandardContains(query) }
        }
    }

    var body: some View {
        Group {
            if programs.isEmpty {
                ContentUnavailableView(
                    LocalizedText.string("guides.none", language: appLanguage),
                    systemImage: "doc.text.magnifyingglass",
                    description: Text(LocalizedText.string("guides.none.body", language: appLanguage))
                )
            } else {
                List(programs) { program in
                    NavigationLink {
                        PartyProgramDetailView(program: program)
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(color(for: program))
                                .frame(width: 12, height: 12)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(program.name)
                                    .font(.headline)
                                Text(program.sourceTitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Text(program.shortName)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(color(for: program))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle(LocalizedText.string("guides.nav", language: appLanguage))
        .searchable(text: $searchText, prompt: appLanguage == .norwegian ? "Søk etter parti" : "Search parties")
    }

    private func color(for program: PartyProgram) -> Color {
        Party.allParties.first(where: { $0.shortName == program.shortName })?.color ?? .accentColor
    }
}

struct PartyProgramDetailView: View {
    let program: PartyProgram
    @AppStorage("appLanguage") private var appLanguageRawValue = AppLanguage.english.rawValue

    private var appLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .english
    }

    private var displayedProgram: PartyProgram {
        PartyProgramStore.program(forShortName: program.shortName, language: appLanguage) ?? program
    }

    private var sourceDocuments: [PartySourceDocument] {
        PartySourceStore.documents(forShortName: displayedProgram.shortName)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(displayedProgram.name)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text(displayedProgram.sourceTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if let party = party {
                        Text(String(format: LocalizedText.string("guides.leader", language: appLanguage), party.leader))
                            .font(.subheadline)
                            .foregroundStyle(color)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(LocalizedText.string("guides.overview", language: appLanguage))
                        .font(.headline)
                    Text(displayedProgram.summary)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(LocalizedText.string("guides.topPriorities", language: appLanguage))
                        .font(.headline)

                    ForEach(displayedProgram.keyPriorities, id: \.self) { priority in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(color)
                            Text(priority)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text(LocalizedText.string("guides.tenAreas", language: appLanguage))
                        .font(.headline)

                    ForEach(Array(displayedProgram.policyPoints.enumerated()), id: \.offset) { index, point in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(index + 1).")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(color)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(point.title)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text(point.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            HStack(spacing: 8) {
                                Image(systemName: "doc.text")
                                    .foregroundStyle(color)

                                Text(point.sourceLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .padding(.leading, 24)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if !sourceDocuments.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(LocalizedText.string("guides.localSources", language: appLanguage))
                            .font(.headline)

                        Text(LocalizedText.string("guides.localSources.body", language: appLanguage))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        ForEach(sourceDocuments, id: \.self) { document in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(document.title)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)

                                Text(document.excerpt)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                Text(String(format: LocalizedText.string("guides.localFile", language: appLanguage), document.localPath))
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(color.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(program.shortName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var color: Color {
        Party.allParties.first(where: { $0.shortName == displayedProgram.shortName })?.color ?? .accentColor
    }

    private var party: Party? {
        Party.allParties.first(where: { $0.shortName == displayedProgram.shortName })
    }
}
