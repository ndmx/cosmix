import SwiftUI
import AppKit

// Audio Visualizer View (simplified version)
struct AudioVisualizerView: View {
    @ObservedObject var audioVisualizer: AudioVisualizer
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Actual visualizations based on selected mode
                switch audioVisualizer.visualizationMode {
                case .particles:
                    ParticlesView(audioLevels: audioVisualizer.audioLevels, size: geometry.size, colorTheme: audioVisualizer.colorTheme)
                        .transition(.opacity.combined(with: .scale))
                case .spectrum:
                    SpectrumView(audioLevels: audioVisualizer.audioLevels, size: geometry.size, colorTheme: audioVisualizer.colorTheme)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                case .dual:
                    DualModeView(audioLevels: audioVisualizer.audioLevels, size: geometry.size, colorTheme: audioVisualizer.colorTheme)
                        .transition(.asymmetric(insertion: .scale, removal: .opacity))
                case .auto:
                    AutoCyclingView(audioVisualizer: audioVisualizer, size: geometry.size)
                        .transition(.opacity.combined(with: .scale))
                case .matrix3d:
                    Matrix3DView(audioLevels: audioVisualizer.audioLevels, size: geometry.size, colorTheme: audioVisualizer.colorTheme)
                        .transition(.opacity.combined(with: .scale))
                case .threeDRings:
                    ThreeDRingsView(audioLevels: audioVisualizer.audioLevels, size: geometry.size, colorTheme: audioVisualizer.colorTheme)
                        .transition(.opacity.combined(with: .scale))
                case .pulsingEnergetic:
                    PulsingEnergeticView(audioVisualizer: audioVisualizer, size: geometry.size)
                        .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity.combined(with: .move(edge: .leading))))
                }
            }
            .animation(.easeInOut(duration: 0.8), value: audioVisualizer.visualizationMode)
        }
    }
}

struct ContentView: View {
    @StateObject private var audioVisualizer = AudioVisualizer()
    @State private var showPermissionAlert = false
    @State private var showControls = true
    
    var body: some View {
        ZStack {
            // Background
            Color.black
                .ignoresSafeArea()
            
            // Visualizer (takes up the full screen)
            AudioVisualizerView(audioVisualizer: audioVisualizer)
                .ignoresSafeArea()
            
            // UI Controls Overlay (bottom 20% with toggle)
            VStack {
                Spacer()
                
                // Controls Toggle Button (top of bottom section)
                HStack {
                    Spacer()
                    Button(action: { showControls.toggle() }) {
                        Image(systemName: showControls ? "eye.slash.fill" : "eye.fill")
                            .foregroundColor(.white)
                            .font(.title2)
                            .padding(12)
                            .background(
                                Circle()
                                    .fill(Color.black.opacity(0.6))
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                    }
                    .accessibilityLabel(showControls ? "Hide Controls" : "Show Controls")
                    .padding(.trailing, 20)
                    .padding(.bottom, 10)
                }
                
                // Main Controls Section (bottom 20%)
                if showControls {
                    VStack(spacing: 20) {
                        // Title
                        Text("COSMIX")
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                        
                        // Status Indicators
                        HStack(spacing: 20) {
                            // Recording Status
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(audioVisualizer.isRecording ? Color.green : Color.red)
                                    .frame(width: 10, height: 10)
                                Text(audioVisualizer.isRecording ? "Recording" : "Not Recording")
                                    .foregroundColor(.white)
                                    .font(.caption)
                            }
                            
                            // Microphone Access
                            if audioVisualizer.hasMicrophonePermission {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(Color.blue)
                                        .frame(width: 8, height: 8)
                                    Text("Mic Access")
                                        .foregroundColor(.blue)
                                        .font(.caption2)
                                }
                            }
                        }
                        
                        // Main Controls Row
                        HStack(spacing: 30) {
                            // Start/Stop Button
                            Button(action: {
                                if audioVisualizer.isRecording {
                                    audioVisualizer.stopRecording()
                                } else {
                                    audioVisualizer.startRecording { showPermissionAlert = true }
                                }
                            }) {
                                Text(audioVisualizer.isRecording ? "Stop Audio" : "Start Audio")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(audioVisualizer.isRecording ? Color.red : Color.blue)
                                    )
                            }
                            .accessibilityLabel(audioVisualizer.isRecording ? "Stop Audio Button" : "Start Audio Button")
                            
                            // Visualization Mode Picker
                            Picker("Mode", selection: $audioVisualizer.visualizationMode) {
                                Text("Particles").tag(VisualizationMode.particles)
                                Text("Spectrum").tag(VisualizationMode.spectrum)
                                Text("Dual").tag(VisualizationMode.dual)
                                Text("Auto").tag(VisualizationMode.auto)
                                Text("3D Matrix").tag(VisualizationMode.matrix3d)
                                Text("3D Rings").tag(VisualizationMode.threeDRings)
                                Text("Pulsing").tag(VisualizationMode.pulsingEnergetic)
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .frame(width: 400)
                            .accessibilityLabel("Visualization Mode Picker")
                            
                            // Color Theme Picker
                            Picker("Theme", selection: $audioVisualizer.colorTheme) {
                                Text("Rainbow").tag(ColorTheme.rainbow)
                                Text("Cyber").tag(ColorTheme.cyberpunk)
                                Text("Ocean").tag(ColorTheme.ocean)
                                Text("Fire").tag(ColorTheme.fire)
                                Text("Neon").tag(ColorTheme.neon)
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .frame(width: 300)
                            .accessibilityLabel("Color Theme Picker")
                        }
                        
                        // Secondary Controls Row
                        HStack(spacing: 30) {
                            // Audio Sensitivity
                            VStack(spacing: 5) {
                                Text("Sensitivity")
                                    .foregroundColor(.white)
                                    .font(.caption)
                                Slider(value: $audioVisualizer.audioSensitivity, in: 0.1...3.0, step: 0.1)
                                    .frame(width: 120)
                            }
                            
                            // Recording Controls
                            HStack(spacing: 15) {
                                Button(action: {
                                    if audioVisualizer.isRecordingClip {
                                        audioVisualizer.stopRecordingClip()
                                    } else {
                                        audioVisualizer.startRecordingClip()
                                    }
                                }) {
                                    HStack {
                                        Image(systemName: audioVisualizer.isRecordingClip ? "stop.circle.fill" : "record.circle")
                                        Text(audioVisualizer.isRecordingClip ? "Stop" : "Record")
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(audioVisualizer.isRecordingClip ? Color.red : Color.orange)
                                    )
                                }
                                
                                if audioVisualizer.hasRecordedClip {
                                    Button("Save") {
                                        audioVisualizer.saveRecordedClip()
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.green)
                                    )
                                }
                            }
                            
                            // Performance Metrics
                            VStack(spacing: 5) {
                                Text("FPS: \(audioVisualizer.currentFPS, specifier: "%.1f")")
                                    .foregroundColor(.white)
                                    .font(.caption)
                                Text("CPU: \(audioVisualizer.cpuUsage, specifier: "%.1f")%")
                                    .foregroundColor(.white)
                                    .font(.caption)
                            }
                            
                            // Test Microphone Button
                            Button("Test Mic") {
                                audioVisualizer.testMicrophoneAccess()
                            }
                            .foregroundColor(.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.blue, lineWidth: 1)
                            )
                        }
                        
                        // Error Messages
                        if let errorMessage = audioVisualizer.errorMessage {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red.opacity(0.1))
                                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
                            )
                        }
                        
                        // Permission Guidance
                        if !audioVisualizer.hasMicrophonePermission && !audioVisualizer.isRecording {
                            Text("Click 'Start Audio' to begin microphone access and visualization")
                                .foregroundColor(.gray)
                                .font(.caption)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.vertical, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.black.opacity(0.8))
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .onAppear {
            // Don't request permission automatically - wait for user action
        }
        .alert("Microphone Access Denied", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                    NSWorkspace.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please enable microphone access in System Settings > Privacy & Security > Microphone to use audio visualization.")
        }
        .accessibilityAddTraits(.isModal)
    }
}

#Preview {
    ContentView()
}
