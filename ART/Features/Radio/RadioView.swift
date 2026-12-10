import SwiftData
import SwiftUI

struct RadioView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @ObservedObject var audioEngine: ARTAudioEngine

    @Query(sort: \RadioStationEntity.name) private var stations: [RadioStationEntity]

    @State private var selectedGenre: RadioGenre? = nil
    @State private var selectedMood: RadioMood? = nil
    @State private var showAddStationSheet = false

    @State private var customName = ""
    @State private var customTagline = ""
    @State private var customURL = ""
    @State private var customGenre: RadioGenre = .electronic
    @State private var customMood: RadioMood = .nightDrive

    private var favoriteStations: [RadioStationEntity] {
        stations.filter(\.isFavorite)
    }

    private var recentStations: [RadioStationEntity] {
        stations
            .filter { $0.lastPlayedAt != nil }
            .sorted { ($0.lastPlayedAt ?? .distantPast) > ($1.lastPlayedAt ?? .distantPast) }
    }

    private var filteredStations: [RadioStationEntity] {
        stations.filter { station in
            let genreOK = selectedGenre == nil || station.genre == selectedGenre
            let moodOK = selectedMood == nil || station.mood == selectedMood
            return genreOK && moodOK
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Moods
                        VStack(alignment: .leading, spacing: 8) {
                            RetroSectionHeader(title: "Mood Stations")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button {
                                        selectedMood = nil
                                    } label: {
                                        RetroBadge(text: "All Moods", highlighted: selectedMood == nil)
                                    }
                                    .buttonStyle(.plain)

                                    ForEach(RadioMood.allCases) { mood in
                                        Button {
                                            selectedMood = selectedMood == mood ? nil : mood
                                        } label: {
                                            RetroBadge(text: mood.rawValue, highlighted: selectedMood == mood)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Genres
                        VStack(alignment: .leading, spacing: 8) {
                            RetroSectionHeader(title: "Genres")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button {
                                        selectedGenre = nil
                                    } label: {
                                        RetroBadge(text: "All Genres", highlighted: selectedGenre == nil)
                                    }
                                    .buttonStyle(.plain)

                                    ForEach(RadioGenre.allCases) { genre in
                                        Button {
                                            selectedGenre = selectedGenre == genre ? nil : genre
                                        } label: {
                                            RetroBadge(text: genre.rawValue, highlighted: selectedGenre == genre)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        if !recentStations.isEmpty {
                            stationSection(title: "Recently Played Stations", list: Array(recentStations.prefix(4)))
                        }

                        if !favoriteStations.isEmpty {
                            stationSection(title: "Favorite Stations", list: favoriteStations)
                        }

                        stationSection(title: "All Stations (\(filteredStations.count))", list: filteredStations)
                    }
                    .padding()
                }
            }
            .navigationTitle("Radio Mode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showAddStationSheet = true
                    } label: {
                        Label("Add URL", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAddStationSheet) {
                NavigationStack {
                    Form {
                        Section("Station Details") {
                            TextField("Station Name", text: $customName)
                            TextField("Tagline", text: $customTagline)
                            TextField("https://stream.example.com/radio.mp3", text: $customURL)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.URL)
                            Picker("Genre", selection: $customGenre) {
                                ForEach(RadioGenre.allCases) { genre in
                                    Text(genre.rawValue).tag(genre)
                                }
                            }
                            Picker("Mood", selection: $customMood) {
                                ForEach(RadioMood.allCases) { mood in
                                    Text(mood.rawValue).tag(mood)
                                }
                            }
                        }
                    }
                    .navigationTitle("Add Radio Stream")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showAddStationSheet = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                let service = RadioCatalogService(modelContext: modelContext)
                                _ = service.addCustomStation(
                                    name: customName,
                                    tagline: customTagline,
                                    streamURLString: customURL,
                                    genre: customGenre,
                                    mood: customMood
                                )
                                customName = ""
                                customTagline = ""
                                customURL = ""
                                showAddStationSheet = false
                            }
                            .disabled(URL(string: customURL.trimmingCharacters(in: .whitespacesAndNewlines)) == nil)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func stationSection(title: String, list: [RadioStationEntity]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            RetroSectionHeader(title: title)
            ForEach(list) { station in
                let isPlayingThis = audioEngine.currentItem?.id == station.id && audioEngine.isPlaying
                RetroWindowPanel(title: station.genre.rawValue, badge: station.mood?.rawValue) {
                    HStack(spacing: 12) {
                        Button {
                            audioEngine.playRadioStation(station)
                        } label: {
                            Image(systemName: isPlayingThis ? "stop.fill" : "play.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color(hex: "#FFFDF7"))
                                .frame(width: 40, height: 40)
                                .background(Color(hex: station.accentHex))
                                .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(station.name)
                                    .font(ARTFonts.body(15, weight: .bold))
                                    .foregroundStyle(palette.primaryText)
                                if station.isCustom {
                                    RetroBadge(text: "CUSTOM")
                                }
                            }
                            Text(station.tagline)
                                .font(ARTFonts.body(12))
                                .foregroundStyle(palette.secondaryText)
                                .lineLimit(1)
                        }

                        Spacer()

                        Button {
                            RadioCatalogService(modelContext: modelContext).toggleFavorite(station)
                        } label: {
                            Image(systemName: station.isFavorite ? "heart.fill" : "heart")
                                .foregroundStyle(station.isFavorite ? palette.caramelAccent : palette.secondaryText)
                        }
                        .buttonStyle(.plain)

                        if station.isCustom {
                            Button(role: .destructive) {
                                RadioCatalogService(modelContext: modelContext).deleteStation(station)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(palette.errorTerracotta)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}
