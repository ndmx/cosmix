import SwiftUI
import AVFoundation
import QuartzCore

// MARK: - Color Extensions

extension Color {
    func blend(with other: Color, amount: Double) -> Color {
        let components1 = self.cgColor?.components ?? [0, 0, 0, 1]
        let components2 = other.cgColor?.components ?? [0, 0, 0, 1]
        let redComponent = components1[0] * (1 - amount) + components2[0] * amount
        let greenComponent = components1[1] * (1 - amount) + components2[1] * amount
        let blueComponent = components1[2] * (1 - amount) + components2[2] * amount
        let alphaComponent = components1[3] * (1 - amount) + components2[3] * amount
        return Color(red: redComponent, green: greenComponent, blue: blueComponent, opacity: alphaComponent)
    }
}

// MARK: - Visualization Views

// Enhanced Particles Visualization
struct ParticlesView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        Canvas { context, canvasSize in
            let centerX = canvasSize.width / 2
            let centerY = canvasSize.height / 2
            
            // Create multiple particle layers for density
            for layer in 0..<3 {
                for (index, level) in audioLevels.enumerated() {
                    let angle = (2 * .pi * Double(index)) / Double(audioLevels.count)
                    let radius = Double(level) * 8 + 30 + Double(layer) * 20
                    let posX = centerX + cos(angle) * radius
                    let posY = centerY + sin(angle) * radius
                    
                    // Enhanced color system with theme
                    let hue = (Double(index) / Double(audioLevels.count) + Double(layer) * 0.1).truncatingRemainder(dividingBy: 1.0)
                    let saturation = 0.8 + Double(level) / 20.0
                    let brightness = min(1.0, max(0.3, Double(level) / 8.0 + 0.2))
                    let color = getThemedColor(baseColor: Color(hue: hue, saturation: saturation, brightness: brightness))
                    
                    // Variable particle sizes
                    let particleSize = max(3.0, Double(level) / 3.0 + Double(layer) * 2)
                    
                    // Draw main particle
                    context.fill(
                        Path(ellipseIn: CGRect(x: posX - particleSize/2, y: posY - particleSize/2, width: particleSize, height: particleSize)),
                        with: .color(color)
                    )
                    
                    // Add bloom glow
                    if level > 5.0 {
                        let glowSize = particleSize * 2.0
                        let glowColor = color.opacity(0.4)
                        context.fill(
                            Path(ellipseIn: CGRect(x: posX - glowSize/2, y: posY - glowSize/2, width: glowSize, height: glowSize)),
                            with: .color(glowColor)
                        )
                    }
                }
            }
            
            // Add connecting lines for network effect
            if audioLevels.contains(where: { $0 > 3.0 }) {
                for firstIndex in 0..<audioLevels.count {
                    for secondIndex in (firstIndex+1)..<min(firstIndex + 8, audioLevels.count) {
                        let level1 = audioLevels[firstIndex]
                        let level2 = audioLevels[secondIndex]
                        
                        if level1 > 2.0 && level2 > 2.0 {
                            let angle1 = (2 * .pi * Double(firstIndex)) / Double(audioLevels.count)
                            let angle2 = (2 * .pi * Double(secondIndex)) / Double(audioLevels.count)
                            let radius1 = Double(level1) * 8 + 30
                            let radius2 = Double(level2) * 8 + 30
                            
                            let pos1X = centerX + cos(angle1) * radius1
                            let pos1Y = centerY + sin(angle1) * radius1
                            let pos2X = centerX + cos(angle2) * radius2
                            let pos2Y = centerY + sin(angle2) * radius2
                            
                            let distance = sqrt(pow(pos2X - pos1X, 2) + pow(pos2Y - pos1Y, 2))
                            if distance < 100 {
                                let opacity = max(0.1, 1.0 - distance / 100.0)
                                context.stroke(
                                    Path { path in
                                        path.move(to: CGPoint(x: pos1X, y: pos1Y))
                                        path.addLine(to: CGPoint(x: pos2X, y: pos2Y))
                                    },
                                    with: .color(colorTheme.secondaryColor.opacity(opacity)),
                                    lineWidth: 1
                                )
                            }
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.15), value: audioLevels)
    }
    
    private func getThemedColor(baseColor: Color) -> Color {
        // Blend with theme for consistency
        switch colorTheme {
        case .cyberpunk: return baseColor.blend(with: .green, amount: 0.5)
        case .ocean: return baseColor.blend(with: .cyan, amount: 0.5)
        case .fire: return baseColor.blend(with: .orange, amount: 0.5)
        case .neon: return baseColor.blend(with: .pink, amount: 0.5)
        default: return baseColor
        }
    }
}

// NEW: Combined Waveform + Spectrum Visualization
struct SpectrumView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        Canvas { context, canvasSize in
            let barWidth = canvasSize.width / CGFloat(audioLevels.count)
            let maxHeight = canvasSize.height - 100
            
            for (index, level) in audioLevels.enumerated() {
                let posX = CGFloat(index) * barWidth
                let height = CGFloat(level) * maxHeight / 10
                let posY = canvasSize.height - height - 50
                
                let color = getSpectrumColor(for: index, level: level)
                
                // Main bar (Spectrum style)
                context.fill(
                    Path(CGRect(x: posX, y: posY, width: barWidth - 1, height: height)),
                    with: .color(color)
                )
                
                // Add reflection effect below (Waveform style)
                let reflectionHeight = height * 0.3
                let reflectionY = posY + height + 5
                context.fill(
                    Path(CGRect(x: posX, y: reflectionY, width: barWidth - 1, height: reflectionHeight)),
                    with: .color(color.opacity(0.4))
                )
                
                // Add glow for high levels
                if level > 6.0 {
                    let glowWidth = barWidth + 2
                    let glowHeight = height + 4
                    let glowX = posX - 1
                    let glowY = posY - 2
                    context.fill(
                        Path(CGRect(x: glowX, y: glowY, width: glowWidth, height: glowHeight)),
                        with: .color(color.opacity(0.3))
                    )
                }
                
                // Frequency label at bottom
                let frequency = getFrequencyLabel(for: index)
                let labelColor = Color.white.opacity(0.8)
                
                context.draw(
                    Text(frequency)
                        .font(.system(size: 8))
                        .foregroundColor(labelColor),
                    at: CGPoint(x: posX + barWidth/2, y: canvasSize.height - 30)
                )
                
                // Peak indicator
                if level > 5.0 {
                    let peakHeight = 5.0
                    context.fill(
                        Path(CGRect(x: posX, y: posY - peakHeight, width: barWidth - 1, height: peakHeight)),
                        with: .color(color.opacity(0.7))
                    )
                }
            }
        }
        .animation(.easeInOut(duration: 0.1), value: audioLevels)
    }
    
    private func getSpectrumColor(for index: Int, level: Float) -> Color {
        // Use theme-based colors
        switch colorTheme {
        case .rainbow:
            let hue = Double(index) / Double(audioLevels.count)
            return Color(hue: hue, saturation: 1.0, brightness: min(1.0, Double(level) / 8.0 + 0.3))
        case .cyberpunk:
            return Color.green.opacity(Double(level) / 10.0)
        case .ocean:
            return Color.cyan.opacity(Double(level) / 8.0)
        case .fire:
            return Color.orange.opacity(Double(level) / 8.0)
        case .neon:
            return Color.pink.opacity(Double(level) / 8.0)
        }
    }
    
    private func getFrequencyLabel(for index: Int) -> String {
        let frequencies = ["20Hz", "60Hz", "150Hz", "400Hz", "1kHz", "2.5kHz", "6kHz", "15kHz"]
        let bandIndex = (index * 8) / audioLevels.count
        return bandIndex < frequencies.count ? frequencies[bandIndex] : "\(index)Hz"
    }
}

// Dual Mode View - Combines particles and spectrum
struct DualModeView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        ZStack {
            ParticlesView(audioLevels: audioLevels, size: size, colorTheme: colorTheme)
                .opacity(0.6)
            
            SpectrumView(audioLevels: audioLevels, size: size, colorTheme: colorTheme)
                .opacity(0.8)
        }
    }
}

// Auto Cycling View - Automatically switches between modes
struct AutoCyclingView: View {
    @ObservedObject var audioVisualizer: AudioVisualizer
    let size: CGSize
    
    @State private var currentModeIndex = 0
    @State private var cycleTimer: Timer?
    
    private let modes: [VisualizationMode] = [.particles, .spectrum, .dual]
    
    var body: some View {
        ZStack {
            switch modes[currentModeIndex] {
            case .particles:
                ParticlesView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
            case .spectrum:
                SpectrumView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
            case .dual:
                DualModeView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
            default:
                ParticlesView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
            }
            
            // Mode indicator
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text("Mode: \(modes[currentModeIndex].rawValue.capitalized)")
                        .foregroundColor(.white)
                        .font(.caption)
                        .padding(8)
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                        .padding()
                }
            }
        }
        .onAppear {
            startCycling()
        }
        .onDisappear {
            stopCycling()
        }
        .onChange(of: audioVisualizer.audioLevels) { oldValue, newValue in
            adjustCyclingSpeed()
        }
    }
    
    private func startCycling() {
        cycleTimer = Timer.scheduledTimer(withTimeInterval: 8.0, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 1.0)) {
                currentModeIndex = (currentModeIndex + 1) % modes.count
            }
        }
    }
    
    private func stopCycling() {
        cycleTimer?.invalidate()
        cycleTimer = nil
    }
    
    private func adjustCyclingSpeed() {
        let averageLevel = audioVisualizer.audioLevels.reduce(0, +) / Float(audioVisualizer.audioLevels.count)
        
        // Cycle faster with higher audio levels
        let baseInterval = 8.0
        let intensityFactor = min(0.3, Double(averageLevel) / 20.0)
        let newInterval = baseInterval * (1.0 - intensityFactor)
        
        // Use DispatchQueue.main.async to avoid state modification during view update
        DispatchQueue.main.async {
            self.restartTimer(with: newInterval)
        }
    }
    
    private func restartTimer(with interval: Double) {
        stopCycling()
        cycleTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.8)) {
                    self.currentModeIndex = (self.currentModeIndex + 1) % self.modes.count
                }
            }
        }
    }
}

// 3D Matrix Visualization - Cyberpunk style
struct Matrix3DView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        Canvas { context, canvasSize in
            let centerX = canvasSize.width / 2
            let centerY = canvasSize.height / 2
            let maxDepth = 20.0
            
            // Create 3D grid effect
            for depth in 0..<Int(maxDepth) {
                let depthFactor = Double(depth) / maxDepth
                let opacity = 1.0 - depthFactor
                let scale = 1.0 + depthFactor * 0.5
                
                for gridRow in 0..<8 {
                    for gridCol in 0..<8 {
                        let gridX = centerX + (Double(gridRow - 4) * 60 * scale)
                        let gridY = centerY + (Double(gridCol - 4) * 60 * scale)
                        
                        // Get audio level for this grid position
                        let audioIndex = (gridRow * 8 + gridCol) % audioLevels.count
                        let level = audioLevels[audioIndex]
                        
                        if level > 1.0 {
                            let color = getMatrixColor(for: audioIndex, level: level, depth: depth)
                            let size = max(2.0, Double(level) / 3.0) * scale
                            
                            // Draw grid point
                            context.fill(
                                Path(ellipseIn: CGRect(x: gridX - size/2, y: gridY - size/2, width: size, height: size)),
                                with: .color(color.opacity(opacity))
                            )
                            
                            // Draw connecting lines for high levels
                            if level > 3.0 && depth % 3 == 0 {
                                for neighbor in 0..<4 {
                                    let neighborX = gridX + cos(Double(neighbor) * .pi / 2) * 60 * scale
                                    let neighborY = gridY + sin(Double(neighbor) * .pi / 2) * 60 * scale
                                    
                                    if neighborX >= 0 && neighborX < canvasSize.width && neighborY >= 0 && neighborY < canvasSize.height {
                                        context.stroke(
                                            Path { path in
                                                path.move(to: CGPoint(x: gridX, y: gridY))
                                                path.addLine(to: CGPoint(x: neighborX, y: neighborY))
                                            },
                                            with: .color(color.opacity(opacity * 0.5)),
                                            lineWidth: 1
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: audioLevels)
    }
    
    private func getMatrixColor(for index: Int, level: Float, depth: Int) -> Color {
        // Use theme-based colors
        switch colorTheme {
        case .cyberpunk:
            return Color.green.opacity(Double(level) / 10.0)
        case .neon:
            return Color.pink.opacity(Double(level) / 10.0)
        case .rainbow:
            let hue = (Double(index) / Double(audioLevels.count) + Double(depth) * 0.1).truncatingRemainder(dividingBy: 1.0)
            return Color(hue: hue, saturation: 1.0, brightness: 1.0)
        case .ocean:
            return Color.cyan.opacity(Double(level) / 10.0)
        case .fire:
            return Color.orange.opacity(Double(level) / 10.0)
        }
    }
}

// NEW: Combined 3D Matrix + Frequency Rings
struct ThreeDRingsView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        ZStack {
            // Base: 3D Matrix
            Matrix3DView(audioLevels: audioLevels, size: size, colorTheme: colorTheme)
                .opacity(0.7)
            
            // Overlay: Frequency Rings
            FrequencyRingsView(audioLevels: audioLevels, size: size, colorTheme: colorTheme)
                .opacity(0.8)
        }
    }
}

// Frequency Rings Visualization - Multiple expanding rings
struct FrequencyRingsView: View {
    let audioLevels: [Float]
    let size: CGSize
    let colorTheme: ColorTheme
    
    var body: some View {
        Canvas { context, canvasSize in
            let centerX = canvasSize.width / 2
            let centerY = canvasSize.height / 2
            let maxRadius = min(canvasSize.width, canvasSize.height) / 2 - 50
            
            // Safety check for valid maxRadius
            guard maxRadius > 0 else { return }
            
            // Create multiple frequency bands
            let frequencyBands = [
                (range: 0..<16, radius: 0.2, speed: 1.0),      // Bass
                (range: 16..<32, radius: 0.4, speed: 1.5),     // Low Mid
                (range: 32..<48, radius: 0.6, speed: 2.0),     // Mid
                (range: 48..<64, radius: 0.8, speed: 2.5)      // High
            ]
            
            for (bandIndex, band) in frequencyBands.enumerated() {
                // Safety check for valid range
                guard band.range.lowerBound < audioLevels.count && band.range.upperBound <= audioLevels.count else { continue }
                
                let bandLevels = Array(audioLevels[band.range])
                let averageLevel = bandLevels.reduce(0, +) / Float(bandLevels.count)
                
                // Safety check for valid audio level
                guard averageLevel.isFinite && averageLevel > 0.5 else { continue }
                
                // Create expanding ring effect
                for ring in 0..<5 {
                    let ringRadius = maxRadius * band.radius * (1.0 + Double(ring) * 0.1)
                    let ringOpacity = 1.0 - Double(ring) * 0.2
                    let ringThickness = max(2.0, min(Double(averageLevel) / 3.0, 10.0)) // Cap thickness
                    
                    let color = getRingColor(for: bandIndex, level: averageLevel, ring: ring)
                    
                    // Draw ring
                    context.stroke(
                        Path { path in
                            path.addEllipse(in: CGRect(
                                x: centerX - ringRadius,
                                y: centerY - ringRadius,
                                width: ringRadius * 2,
                                height: ringRadius * 2
                            ))
                        },
                        with: .color(color.opacity(ringOpacity)),
                        lineWidth: ringThickness
                    )
                    
                    // Add pulse effect for high levels
                    if averageLevel > 3.0 {
                        let pulseRadius = ringRadius * 1.1
                        context.stroke(
                            Path { path in
                                path.addEllipse(in: CGRect(
                                    x: centerX - pulseRadius,
                                    y: centerY - pulseRadius,
                                    width: pulseRadius * 2,
                                    height: pulseRadius * 2
                                ))
                            },
                            with: .color(color.opacity(ringOpacity * 0.3)),
                            lineWidth: 1
                        )
                    }
                }
            }
            
            // Center frequency indicator
            let overallLevel = audioLevels.reduce(0, +) / Float(audioLevels.count)
            if overallLevel.isFinite && overallLevel > 1.0 {
                let centerSize = max(10.0, min(Double(overallLevel) * 2, 50.0)) // Cap size
                let centerColor = getRingColor(for: 0, level: overallLevel, ring: 0)
                
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: centerX - centerSize/2,
                        y: centerY - centerSize/2,
                        width: centerSize,
                        height: centerSize
                    )),
                    with: .color(centerColor)
                )
            }
        }
        .animation(.easeInOut(duration: 0.3), value: audioLevels)
    }
    
    private func getRingColor(for bandIndex: Int, level: Float, ring: Int) -> Color {
        // Use theme-based colors
        switch colorTheme {
        case .rainbow:
            let hue = (Double(bandIndex) / 4.0 + Double(ring) * 0.1).truncatingRemainder(dividingBy: 1.0)
            return Color(hue: hue, saturation: 1.0, brightness: 1.0)
        case .cyberpunk:
            return Color.green.opacity(Double(level) / 10.0)
        case .ocean:
            return Color.cyan.opacity(Double(level) / 8.0)
        case .fire:
            return Color.orange.opacity(Double(level) / 8.0)
        case .neon:
            return Color.pink.opacity(Double(level) / 8.0)
        }
    }
}

// Pulsing Energetic Mode (Combined) - Simplified to prevent crashes
struct PulsingEnergeticView: View {
    @ObservedObject var audioVisualizer: AudioVisualizer
    let size: CGSize
    
    var body: some View {
        ZStack {
            // Base: Particles with trails (simplified)
            ParticlesView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
                .scaleEffect(audioVisualizer.beatDetected ? 1.05 : 1.0)
                .opacity(audioVisualizer.beatDetected ? 0.9 : 1.0)
            
            // Overlay: Pulsing rings on beats (simplified)
            FrequencyRingsView(audioLevels: audioVisualizer.audioLevels, size: size, colorTheme: audioVisualizer.colorTheme)
                .opacity(audioVisualizer.beatDetected ? 1.0 : 0.6)
                .scaleEffect(audioVisualizer.beatDetected ? 1.1 : 1.0)
        }
        .animation(.easeInOut(duration: 0.3), value: audioVisualizer.beatDetected)
    }
}
