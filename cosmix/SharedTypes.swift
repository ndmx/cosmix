import SwiftUI

// MARK: - Essential Types (Shared across files)

// Visualization Modes
enum VisualizationMode: String, CaseIterable {
    case particles = "particles"
    case spectrum = "spectrum"           // Combined Waveform + Spectrum
    case dual = "dual"
    case auto = "auto"
    case matrix3d = "matrix3d"          // Keep 3D Matrix
    case threeDRings = "threeDRings"    // Combined 3D Matrix + Frequency Rings
    case pulsingEnergetic = "pulsingEnergetic"
}

// Color Themes
enum ColorTheme: String, CaseIterable {
    case rainbow = "rainbow"
    case cyberpunk = "cyberpunk"
    case ocean = "ocean"
    case fire = "fire"
    case neon = "neon"
    
    var primaryColor: Color {
        switch self {
        case .rainbow: return .blue
        case .cyberpunk: return .green
        case .ocean: return .cyan
        case .fire: return .orange
        case .neon: return .pink
        }
    }
    
    var secondaryColor: Color {
        switch self {
        case .rainbow: return .purple
        case .cyberpunk: return .yellow
        case .ocean: return .blue
        case .fire: return .red
        case .neon: return .purple
        }
    }
}
