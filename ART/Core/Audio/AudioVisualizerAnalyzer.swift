import AVFoundation
import Foundation

enum VisualizerStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case retroBars = "Retro Bars"
    case oscilloscope = "Oscilloscope"
    case spectrum = "Spectrum"
    case cassetteScope = "Cassette Scope"

    var id: String { rawValue }
}

/// Real-time audio analyzer computing 24 frequency-band magnitudes (via Goertzel DFT bank)
/// and 64 oscilloscope waveform samples directly from `AVAudioPCMBuffer` frames.
@MainActor
final class AudioVisualizerAnalyzer: ObservableObject {
    @Published private(set) var spectrumBands: [Float] = Array(repeating: 0, count: 24)
    @Published private(set) var waveformSamples: [Float] = Array(repeating: 0, count: 64)
    @Published private(set) var rmsLevel: Float = 0

    var isEnabled: Bool = true {
        didSet {
            if !isEnabled {
                reset()
            }
        }
    }

    private let bandFrequencies: [Double] = [
        45, 65, 90, 125, 175, 240, 320, 420,
        550, 720, 950, 1250, 1650, 2150, 2800, 3600,
        4600, 5800, 7200, 8800, 10600, 12600, 14800, 17200
    ]

    func reset() {
        spectrumBands = Array(repeating: 0, count: 24)
        waveformSamples = Array(repeating: 0, count: 64)
        rmsLevel = 0
    }

    /// Processes a live audio buffer on a background queue and publishes smoothed visualization data on the main actor.
    nonisolated func processBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        let sampleRate = buffer.format.sampleRate > 0 ? buffer.format.sampleRate : 44_100
        let channelCount = Int(buffer.format.channelCount)
        let sampleCount = min(frameLength, 512)
        let strideStep = max(1, frameLength / sampleCount)

        var mono = [Float](repeating: 0, count: sampleCount)
        var sumSquares: Float = 0

        for i in 0..<sampleCount {
            let srcIndex = min(frameLength - 1, i * strideStep)
            var mixed: Float = 0
            for ch in 0..<channelCount {
                mixed += channelData[ch][srcIndex]
            }
            mixed /= Float(max(1, channelCount))
            // Apply Hann window to reduce spectral leakage
            let window = Float(0.5 * (1.0 - cos(2.0 * Double.pi * Double(i) / Double(max(1, sampleCount - 1)))))
            mono[i] = mixed * window
            sumSquares += mixed * mixed
        }

        let rms = sqrt(sumSquares / Float(sampleCount))

        // Downsample 64 points for oscilloscope trace
        var wave = [Float](repeating: 0, count: 64)
        let waveStep = max(1, frameLength / 64)
        for i in 0..<64 {
            let idx = min(frameLength - 1, i * waveStep)
            wave[i] = max(-1, min(1, channelData[0][idx]))
        }

        // Goertzel DFT energy for 24 logarithmically spaced bands
        var bands = [Float](repeating: 0, count: 24)
        let effectiveRate = sampleRate / Double(strideStep)
        let nFloat = Float(sampleCount)

        for (bIdx, freq) in [
            45.0, 65.0, 90.0, 125.0, 175.0, 240.0, 320.0, 420.0,
            550.0, 720.0, 950.0, 1250.0, 1650.0, 2150.0, 2800.0, 3600.0,
            4600.0, 5800.0, 7200.0, 8800.0, 10600.0, 12600.0, 14800.0, 17200.0
        ].enumerated() {
            if freq >= effectiveRate * 0.48 {
                bands[bIdx] = 0
                continue
            }
            let omega = (2.0 * Double.pi * freq) / effectiveRate
            let coeff = Float(2.0 * cos(omega))
            var q0: Float = 0
            var q1: Float = 0
            var q2: Float = 0
            for sample in mono {
                q0 = coeff * q1 - q2 + sample
                q2 = q1
                q1 = q0
            }
            let power = max(0, q1 * q1 + q2 * q2 - q1 * q2 * coeff)
            let magnitude = sqrt(power) / (nFloat * 0.25)
            // Log compression for balanced visual dynamics
            let normalized = min(1.0, max(0.0, log10(1.0 + magnitude * 18.0) / 1.25))
            bands[bIdx] = normalized
        }

        Task { @MainActor [weak self] in
            guard let self, self.isEnabled else { return }
            for i in 0..<24 {
                let target = bands[i]
                let prev = self.spectrumBands[i]
                // Fast attack, smooth analog decay
                self.spectrumBands[i] = target > prev ? (prev * 0.25 + target * 0.75) : (prev * 0.72 + target * 0.28)
            }
            self.waveformSamples = wave
            self.rmsLevel = min(1.0, rms * 2.2)
        }
    }
}
