import Foundation
import SwiftData

@MainActor
final class RadioCatalogService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func seedDefaultStationsIfNeeded() {
        let existing = fetchAllStations()
        guard existing.isEmpty else { return }

        let defaults: [RadioStationEntity] = [
            RadioStationEntity(
                name: "A.R.T. Sunset FM",
                tagline: "Warm Balearic & poolside synths",
                streamURLString: "https://ice1.somafm.com/groovesalad-128-mp3",
                genre: .chill,
                mood: .summer,
                accentHex: "#C48A47"
            ),
            RadioStationEntity(
                name: "Night Drive 94",
                tagline: "Analog synthwave & coastal highways",
                streamURLString: "https://ice1.somafm.com/defcon-128-mp3",
                genre: .retro,
                mood: .nightDrive,
                accentHex: "#9E5D38"
            ),
            RadioStationEntity(
                name: "Espresso & Vinyl",
                tagline: "Warm acoustic jazz & morning brews",
                streamURLString: "https://ice1.somafm.com/sonicuniverse-128-mp3",
                genre: .jazz,
                mood: .morningCoffee,
                accentHex: "#6D4C38"
            ),
            RadioStationEntity(
                name: "Chrome Tape Ambient",
                tagline: "Weightless tape loops & focus drones",
                streamURLString: "https://ice1.somafm.com/dronezone-128-mp3",
                genre: .ambient,
                mood: .focus,
                accentHex: "#7A6A58"
            ),
            RadioStationEntity(
                name: "Hotel Lobby House",
                tagline: "Deep 90s house & warm Rhodes chords",
                streamURLString: "https://ice1.somafm.com/beatblender-128-mp3",
                genre: .house,
                mood: .lateNight,
                accentHex: "#B5722B"
            ),
            RadioStationEntity(
                name: "Cassette Indie Club",
                tagline: "Lo-fi guitars & college radio",
                streamURLString: "https://ice1.somafm.com/indiepop-128-mp3",
                genre: .indie,
                mood: .relax,
                accentHex: "#5A7247"
            ),
            RadioStationEntity(
                name: "Modular Electronic",
                tagline: "IDM, downtempo & electro sketches",
                streamURLString: "https://ice1.somafm.com/cliqhop-128-mp3",
                genre: .electronic,
                mood: .focus,
                accentHex: "#8B5E3C"
            ),
            RadioStationEntity(
                name: "Tape Hiss Lo-Fi",
                tagline: "Dusty Rhodes & late-night beats",
                streamURLString: "https://ice1.somafm.com/lush-128-mp3",
                genre: .lofi,
                mood: .lateNight,
                accentHex: "#A47148"
            )
        ]

        for station in defaults {
            modelContext.insert(station)
        }
        try? modelContext.save()
    }

    func fetchAllStations() -> [RadioStationEntity] {
        let descriptor = FetchDescriptor<RadioStationEntity>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    @discardableResult
    func addCustomStation(
        name: String,
        tagline: String,
        streamURLString: String,
        genre: RadioGenre,
        mood: RadioMood?
    ) -> RadioStationEntity? {
        let trimmedURL = streamURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            return nil
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let station = RadioStationEntity(
            name: trimmedName.isEmpty ? "Custom Radio" : trimmedName,
            tagline: tagline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "User Radio Stream" : tagline,
            streamURLString: url.absoluteString,
            genre: genre,
            mood: mood,
            accentHex: "#C48A47",
            isFavorite: true,
            isCustom: true
        )
        modelContext.insert(station)
        try? modelContext.save()
        return station
    }

    func toggleFavorite(_ station: RadioStationEntity) {
        station.isFavorite.toggle()
        try? modelContext.save()
    }

    func deleteStation(_ station: RadioStationEntity) {
        modelContext.delete(station)
        try? modelContext.save()
    }
}
