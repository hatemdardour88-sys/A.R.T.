import PhotosUI
import SwiftUI

struct CoverDesignerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext

    let playlist: PlaylistEntity

    @State private var design: PlaylistCoverDesign
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var importedUIImage: UIImage?

    private let colorSwatches: [String] = [
        "#F6EFE2", "#FFFDF7", "#E5D7BE", "#C48A47",
        "#9E5D38", "#4E3629", "#1C1612", "#5A7247"
    ]

    init(playlist: PlaylistEntity) {
        self.playlist = playlist
        if let json = playlist.coverDesignJSON,
           let decoded = try? JSONDecoder().decode(PlaylistCoverDesign.self, from: json) {
            _design = State(initialValue: decoded)
        } else {
            var initial = PlaylistCoverDesign()
            initial.titleText = playlist.name
            initial.cassetteTemplate = playlist.cassetteTemplate
            _design = State(initialValue: initial)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        // Live Square Cover Preview (also rendered to PNG on save)
                        CoverArtworkCanvas(design: design, importedImage: importedUIImage)
                            .frame(width: 260, height: 260)
                            .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 2))
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        design.imageOffsetX = value.translation.width
                                        design.imageOffsetY = value.translation.height
                                    }
                            )

                        RetroWindowPanel(title: "Title & Typography") {
                            VStack(spacing: 10) {
                                TextField("Playlist Cover Title", text: $design.titleText)
                                    .textFieldStyle(.roundedBorder)
                                TextField("Subtitle / Side Label", text: $design.subtitleText)
                                    .textFieldStyle(.roundedBorder)

                                Picker("Typography", selection: $design.typography) {
                                    ForEach(CoverTypographyStyle.allCases) { style in
                                        Text(style.rawValue).tag(style)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }

                        RetroWindowPanel(title: "Template & Cassette") {
                            VStack(spacing: 10) {
                                Picker("Template", selection: $design.template) {
                                    ForEach(CoverDesignTemplate.allCases) { tpl in
                                        Text(tpl.rawValue).tag(tpl)
                                    }
                                }
                                .pickerStyle(.menu)

                                Picker("Cassette Shell", selection: $design.cassetteTemplate) {
                                    ForEach(CassetteTemplate.allCases) { cas in
                                        Text(cas.rawValue).tag(cas)
                                    }
                                }
                                .pickerStyle(.menu)

                                Picker("Vintage Stamp", selection: $design.stamp) {
                                    ForEach(CoverStampGraphic.allCases) { stamp in
                                        Text(stamp.rawValue).tag(stamp)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                        }

                        RetroWindowPanel(title: "Palette Swatches") {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Background")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                swatchRow(selectedHex: $design.backgroundHex)

                                Text("Accent")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                swatchRow(selectedHex: $design.accentHex)

                                Text("Typography")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                swatchRow(selectedHex: $design.textHex)
                            }
                        }

                        RetroWindowPanel(title: "Custom Image Import & Crop") {
                            VStack(spacing: 10) {
                                HStack {
                                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                        Label("Pick Image", systemImage: "photo.on.rectangle")
                                    }
                                    .buttonStyle(RetroButtonStyle())

                                    if importedUIImage != nil || design.importedImageRelativePath != nil {
                                        Button("Remove Image") {
                                            importedUIImage = nil
                                            design.importedImageRelativePath = nil
                                            design.imageScale = 1.0
                                            design.imageOffsetX = 0
                                            design.imageOffsetY = 0
                                        }
                                        .buttonStyle(RetroButtonStyle())
                                    }
                                }

                                if importedUIImage != nil {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Zoom / Crop (\(String(format: "%.1fx", design.imageScale)))")
                                            .font(ARTFonts.mono(11))
                                        Slider(value: $design.imageScale, in: 0.6...3.0)
                                            .tint(palette.caramelAccent)

                                        Text("Horizontal Position")
                                            .font(ARTFonts.mono(11))
                                        Slider(value: $design.imageOffsetX, in: -120...120)
                                            .tint(palette.caramelAccent)

                                        Text("Vertical Position")
                                            .font(ARTFonts.mono(11))
                                        Slider(value: $design.imageOffsetY, in: -120...120)
                                            .tint(palette.caramelAccent)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Cover Designer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Cover") {
                        saveRenderedCover()
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task {
                    guard let newItem,
                          let data = try? await newItem.loadTransferable(type: Data.self),
                          let uiImage = UIImage(data: data) else { return }
                    importedUIImage = uiImage
                    if let savedPath = try? FileStorageManager.shared.saveArtworkData(data, fileNamePrefix: "coverimg") {
                        design.importedImageRelativePath = savedPath
                    }
                }
            }
            .onAppear {
                if importedUIImage == nil,
                   let rel = design.importedImageRelativePath,
                   let url = FileStorageManager.shared.resolveDocumentsURL(relativePath: rel),
                   let data = try? Data(contentsOf: url) {
                    importedUIImage = UIImage(data: data)
                }
            }
        }
    }

    private func swatchRow(selectedHex: Binding<String>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(colorSwatches, id: \.self) { hex in
                    Button {
                        selectedHex.wrappedValue = hex
                    } label: {
                        Rectangle()
                            .fill(Color(hex: hex))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Rectangle()
                                    .stroke(
                                        selectedHex.wrappedValue == hex ? palette.caramelAccent : palette.espressoBorder,
                                        lineWidth: selectedHex.wrappedValue == hex ? 3 : 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @MainActor
    private func saveRenderedCover() {
        let canvas = CoverArtworkCanvas(design: design, importedImage: importedUIImage)
            .frame(width: 1024, height: 1024)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 1.0
        let pngData = renderer.uiImage?.pngData()
        LibraryRepository(modelContext: modelContext).saveCoverDesign(
            for: playlist,
            design: design,
            pngData: pngData
        )
    }
}

struct CoverArtworkCanvas: View {
    let design: PlaylistCoverDesign
    let importedImage: UIImage?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let bg = Color(hex: design.backgroundHex)
            let accent = Color(hex: design.accentHex)
            let fg = Color(hex: design.textHex)

            ZStack {
                bg

                if let importedImage {
                    Image(uiImage: importedImage)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(design.imageScale)
                        .offset(x: design.imageOffsetX * (w / 260.0), y: design.imageOffsetY * (w / 260.0))
                        .frame(width: w, height: w)
                        .clipped()
                        .opacity(0.88)
                }

                templateOverlay(width: w, accent: accent, fg: fg)

                VStack(alignment: .leading, spacing: w * 0.025) {
                    HStack {
                        stampGraphic(size: w * 0.14, color: accent)
                        Spacer()
                        Text(design.subtitleText.uppercased())
                            .font(titleFont(size: w * 0.042))
                            .foregroundStyle(fg.opacity(0.85))
                            .lineLimit(1)
                    }

                    Spacer()

                    if design.template == .cassetteLabel {
                        CassetteView(
                            title: design.titleText,
                            subtitle: design.subtitleText,
                            template: design.cassetteTemplate,
                            isPlaying: false,
                            compact: true
                        )
                        .frame(width: w * 0.82)
                        .frame(maxWidth: .infinity)
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: w * 0.015) {
                        Rectangle()
                            .fill(accent)
                            .frame(height: max(2, w * 0.016))
                        Text(design.titleText)
                            .font(titleFont(size: w * 0.095))
                            .foregroundStyle(fg)
                            .lineLimit(2)
                    }
                    .padding(w * 0.04)
                    .background(bg.opacity(0.86))
                }
                .padding(w * 0.07)
            }
        }
    }

    @ViewBuilder
    private func templateOverlay(width w: CGFloat, accent: Color, fg: Color) -> some View {
        switch design.template {
        case .cassetteLabel:
            Rectangle()
                .stroke(fg.opacity(0.35), lineWidth: max(1, w * 0.01))
                .padding(w * 0.03)
        case .retroWindow:
            VStack(spacing: 0) {
                Rectangle()
                    .fill(accent)
                    .frame(height: w * 0.09)
                Spacer()
            }
            .overlay(Rectangle().stroke(fg, lineWidth: max(1.5, w * 0.012)))
        case .sunburstStripes:
            VStack(spacing: w * 0.035) {
                Spacer()
                ForEach(0..<4, id: \.self) { idx in
                    Rectangle()
                        .fill(accent.opacity(0.35 + Double(idx) * 0.12))
                        .frame(height: w * 0.045)
                }
            }
        case .studioReel:
            Circle()
                .stroke(accent.opacity(0.45), lineWidth: max(2, w * 0.02))
                .frame(width: w * 0.62, height: w * 0.62)
        case .brutalistType:
            Rectangle()
                .stroke(fg, lineWidth: max(2, w * 0.022))
                .padding(w * 0.04)
        case .matrixGrid:
            Canvas { context, size in
                let step = max(14, size.width / 10)
                var x: CGFloat = 0
                while x <= size.width {
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: 0))
                    p.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(p, with: .color(fg.opacity(0.12)), lineWidth: 1)
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    var p = Path()
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(p, with: .color(fg.opacity(0.12)), lineWidth: 1)
                    y += step
                }
            }
        }
    }

    @ViewBuilder
    private func stampGraphic(size: CGFloat, color: Color) -> some View {
        switch design.stamp {
        case .none:
            EmptyView()
        case .waveform:
            Image(systemName: "waveform")
                .font(.system(size: size * 0.65, weight: .bold))
                .foregroundStyle(color)
        case .cassette:
            Image(systemName: "cassette")
                .font(.system(size: size * 0.65, weight: .bold))
                .foregroundStyle(color)
        case .star:
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.65, weight: .bold))
                .foregroundStyle(color)
        case .hiFi:
            Text("HI-FI 90")
                .font(ARTFonts.mono(size * 0.28, weight: .bold))
                .foregroundStyle(color)
                .padding(4)
                .overlay(Rectangle().stroke(color, lineWidth: 1.2))
        case .vinyl:
            Image(systemName: "opticaldisc")
                .font(.system(size: size * 0.65, weight: .bold))
                .foregroundStyle(color)
        }
    }

    private func titleFont(size: CGFloat) -> Font {
        switch design.typography {
        case .monospace:
            return .system(size: size, weight: .bold, design: .monospaced)
        case .editorialSerif:
            return .system(size: size, weight: .bold, design: .serif)
        case .boldRounded:
            return .system(size: size, weight: .heavy, design: .rounded)
        }
    }
}
