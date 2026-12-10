import SwiftData
import SwiftUI

struct ListeningStatsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ListeningEventEntity.timestamp, order: .reverse) private var events: [ListeningEventEntity]
    @Query private var tracks: [TrackEntity]

    @State private var selectedPeriod: StatsPeriod = .weekly
    @State private var confirmClear = false

    enum StatsPeriod: String, CaseIterable, Identifiable {
        case weekly = "Weekly (7D)"
        case monthly = "Monthly (4W)"
        var id: String { rawValue }
    }

    private var totalSeconds: Double {
        events.reduce(0) { $0 + $1.durationListened }
    }

    private var totalTracksPlayed: Int {
        max(events.count, tracks.reduce(0) { $0 + $1.playCount })
    }

    private var topSongs: [(label: String, count: Int)] {
        aggregateCounts(events.map(\.trackTitle))
    }

    private var topArtists: [(label: String, count: Int)] {
        aggregateCounts(events.map(\.artist))
    }

    private var topAlbums: [(label: String, count: Int)] {
        aggregateCounts(events.map(\.album))
    }

    private var topGenres: [(label: String, count: Int)] {
        aggregateCounts(events.map(\.genre))
    }

    private var topPlaylists: [(label: String, count: Int)] {
        aggregateCounts(events.compactMap(\.playlistTitle))
    }

    private var chartBars: [(label: String, minutes: Double)] {
        let calendar = Calendar.current
        let now = Date()
        switch selectedPeriod {
        case .weekly:
            return (0..<7).reversed().map { daysAgo in
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
                let start = calendar.startOfDay(for: date)
                let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
                let mins = events
                    .filter { $0.timestamp >= start && $0.timestamp < end }
                    .reduce(0) { $0 + $1.durationListened / 60.0 }
                let label = date.formatted(.dateTime.weekday(.abbreviated))
                return (label, mins)
            }
        case .monthly:
            return (0..<4).reversed().map { weeksAgo in
                let weekEnd = calendar.date(byAdding: .day, value: -(weeksAgo * 7), to: now) ?? now
                let weekStart = calendar.date(byAdding: .day, value: -7, to: weekEnd) ?? weekEnd
                let mins = events
                    .filter { $0.timestamp >= weekStart && $0.timestamp < weekEnd }
                    .reduce(0) { $0 + $1.durationListened / 60.0 }
                let label = "W\(4 - weeksAgo)"
                return (label, mins)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        RetroWindowPanel(title: "Private Local Summary", badge: "ON-DEVICE") {
                            HStack(spacing: 16) {
                                statMetric(title: "LISTENING TIME", value: formatHoursMinutes(totalSeconds))
                                Divider()
                                statMetric(title: "PLAYS RECORDED", value: "\(totalTracksPlayed)")
                            }
                        }

                        RetroWindowPanel(title: "Activity Chart", badge: selectedPeriod.rawValue) {
                            VStack(spacing: 12) {
                                Picker("Period", selection: $selectedPeriod) {
                                    ForEach(StatsPeriod.allCases) { p in
                                        Text(p.rawValue).tag(p)
                                    }
                                }
                                .pickerStyle(.segmented)

                                RetroBarChartView(bars: chartBars)
                            }
                        }

                        rankedPanel(title: "Most-Played Songs", items: topSongs)
                        rankedPanel(title: "Most-Played Artists", items: topArtists)
                        rankedPanel(title: "Most-Played Albums", items: topAlbums)
                        rankedPanel(title: "Favorite Genres", items: topGenres)
                        rankedPanel(title: "Most-Played Playlists", items: topPlaylists)

                        Button(role: .destructive) {
                            confirmClear = true
                        } label: {
                            Label("Clear Listening Statistics", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RetroButtonStyle())
                    }
                    .padding()
                }
            }
            .navigationTitle("Listening Statistics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Clear all local listening statistics?",
                isPresented: $confirmClear,
                titleVisibility: .visible
            ) {
                Button("Clear Statistics", role: .destructive) {
                    clearStatistics()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func statMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(ARTFonts.mono(10, weight: .bold))
                .foregroundStyle(palette.secondaryText)
            Text(value)
                .font(ARTFonts.display(22))
                .foregroundStyle(palette.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func rankedPanel(title: String, items: [(label: String, count: Int)]) -> some View {
        RetroWindowPanel(title: title, badge: "\(items.count)") {
            if items.isEmpty {
                Text("Listen to local tracks to populate this chart.")
                    .font(ARTFonts.mono(11))
                    .foregroundStyle(palette.secondaryText)
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(items.prefix(5).enumerated()), id: \.offset) { idx, entry in
                        HStack {
                            Text("#\(idx + 1)")
                                .font(ARTFonts.mono(11, weight: .bold))
                                .foregroundStyle(palette.caramelAccent)
                                .frame(width: 28, alignment: .leading)
                            Text(entry.label)
                                .font(ARTFonts.body(14, weight: .semibold))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(1)
                            Spacer()
                            Text("\(entry.count)x")
                                .font(ARTFonts.mono(11, weight: .bold))
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                }
            }
        }
    }

    private func aggregateCounts(_ values: [String]) -> [(label: String, count: Int)] {
        var counts: [String: Int] = [:]
        for value in values where !value.isEmpty {
            counts[value, default: 0] += 1
        }
        return counts
            .map { (label: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    private func formatHoursMinutes(_ seconds: Double) -> String {
        let mins = Int(seconds / 60)
        let hrs = mins / 60
        let remMins = mins % 60
        return hrs > 0 ? "\(hrs)h \(remMins)m" : "\(remMins)m"
    }

    private func clearStatistics() {
        for event in events {
            modelContext.delete(event)
        }
        for track in tracks {
            track.playCount = 0
            track.lastPlayedAt = nil
        }
        try? modelContext.save()
    }
}

struct RetroBarChartView: View {
    @Environment(\.artPalette) private var palette
    let bars: [(label: String, minutes: Double)]

    var body: some View {
        let maxMinutes = max(1.0, bars.map(\.minutes).max() ?? 1.0)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                VStack(spacing: 6) {
                    Text(bar.minutes > 0 ? "\(Int(round(bar.minutes)))m" : "0")
                        .font(ARTFonts.mono(9))
                        .foregroundStyle(palette.secondaryText)

                    ZStack(alignment: .bottom) {
                        Rectangle()
                            .fill(palette.panelSurface)
                            .frame(height: 110)
                        Rectangle()
                            .fill(palette.caramelAccent)
                            .frame(height: max(4, CGFloat(bar.minutes / maxMinutes) * 110))
                    }
                    .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1))

                    Text(bar.label)
                        .font(ARTFonts.mono(10, weight: .bold))
                        .foregroundStyle(palette.primaryText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 6)
    }
}
