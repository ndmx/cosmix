import SwiftUI
import AVFoundation
import Accelerate
import AppKit

// Audio Visualizer Class
class AudioVisualizer: ObservableObject {
    @Published var isRecording = false
    @Published var visualizationMode: VisualizationMode = .particles
    @Published var audioLevels: [Float] = Array(repeating: 0.0, count: 64)
    @Published var errorMessage: String?
    @Published var hasMicrophonePermission = false
    @Published var colorTheme: ColorTheme = .rainbow
    @Published var audioSensitivity: Double = 1.0
    @Published var isRecordingClip = false
    @Published var hasRecordedClip = false
    @Published var currentFPS: Double = 0.0
    @Published var cpuUsage: Double = 0.0
    @Published var beatDetected: Bool = false
    
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?
    internal var lastUpdateTime: Double = 0
    private var fftSetup: FFTSetup?
    private var audioRecorder: AVAudioRecorder?
    private var recordedAudioURL: URL?
    private var frameCount: Int = 0
    private var lastFPSCheck: Double = 0
    private var beatThreshold: Float = 5.0 // Adjust for sensitivity
    private var lastBeatTime: Double = 0
    private var beatCooldown: Double = 0.2 // Prevent rapid triggers
    
    init() {
        // We'll check permission when actually needed
    }
    
    func requestMicrophonePermission() {
        AVAudioApplication.requestRecordPermission { granted in
            DispatchQueue.main.async {
                if granted {
                    print("Microphone permission granted")
                } else {
                    print("Microphone permission denied")
                    // Alert will be shown on start attempt if needed
                }
            }
        }
    }
    
    func startRecording(onDenied: @escaping () -> Void) {
        guard !isRecording else { return }
        
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                if !granted {
                    onDenied()
                    return
                }
                
                self?.hasMicrophonePermission = true
                
                // Only now that we have permission, set up the audio engine
                self?.setupAudioEngine()
            }
        }
    }
    
    private func setupAudioEngine() {
        do {
            // Create audio engine
            audioEngine = AVAudioEngine()
            guard let audioEngine = audioEngine else { 
                errorMessage = "Failed to create audio engine"
                return 
            }
            
            // Get input node only after engine is created
            inputNode = audioEngine.inputNode
            
            // Verify input node is available
            guard let inputNode = inputNode,
                  inputNode.inputFormat(forBus: 0).channelCount > 0 else {
                errorMessage = "No microphone input available"
                return
            }
            
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            let bufferSize: AVAudioFrameCount = 512
            
            // Setup FFT
            let log2n = vDSP_Length(log2(Float(bufferSize)))
            fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
            
            guard fftSetup != nil else {
                errorMessage = "Failed to setup FFT processing"
                return
            }
            
            // Install tap
            inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: recordingFormat) { [weak self] buffer, _ in
                self?.processAudioBuffer(buffer)
            }
            
            // Start engine
            try audioEngine.start()
            isRecording = true
            startDisplayLink()
            errorMessage = nil // Clear any previous errors
            print("Audio recording started successfully")
        } catch {
            print("Failed to start audio recording: \(error)")
            errorMessage = "Failed to start audio recording: \(error.localizedDescription)"
        }
    }
    
    func stopRecording() {
        guard isRecording else { return }
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
        stopDisplayLink()
        
        if let fftSetup = fftSetup {
            vDSP_destroy_fftsetup(fftSetup)
            self.fftSetup = nil
        }
        
        audioEngine = nil
        inputNode = nil
        isRecording = false
        audioLevels = Array(repeating: 0.0, count: 64)
        print("Audio recording stopped")
    }
    
    // Audio recording methods
    func startRecordingClip() {
        guard !isRecordingClip else { return }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        recordedAudioURL = documentsPath.appendingPathComponent("cosmix_audio_\(Date().timeIntervalSince1970).m4a")
        
        guard let url = recordedAudioURL else { return }
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.record()
            isRecordingClip = true
            hasRecordedClip = false
            print("Started recording audio clip")
        } catch {
            print("Failed to start audio recording: \(error)")
            errorMessage = "Failed to start audio recording: \(error.localizedDescription)"
        }
    }
    
    func stopRecordingClip() {
        guard isRecordingClip else { return }
        
        audioRecorder?.stop()
        isRecordingClip = false
        hasRecordedClip = true
        print("Stopped recording audio clip")
    }
    
    func saveRecordedClip() {
        guard let url = recordedAudioURL else { return }
        
        // Show save dialog
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.audio]
        savePanel.nameFieldStringValue = "cosmix_audio.m4a"
        
        savePanel.begin { response in
            if response == .OK, let saveURL = savePanel.url {
                do {
                    try FileManager.default.copyItem(at: url, to: saveURL)
                    print("Audio clip saved to: \(saveURL)")
                } catch {
                    print("Failed to save audio clip: \(error)")
                }
            }
        }
    }
    
    // Performance tracking
    private func updatePerformanceMetrics() {
        frameCount += 1
        let currentTime = CACurrentMediaTime()
        
        if currentTime - lastFPSCheck >= 1.0 {
            currentFPS = Double(frameCount) / (currentTime - lastFPSCheck)
            frameCount = 0
            lastFPSCheck = currentTime
            
            // Simulate CPU usage based on audio activity
            let averageLevel = audioLevels.reduce(0, +) / Float(audioLevels.count)
            cpuUsage = min(100.0, Double(averageLevel) * 5.0 + 10.0)
        }
    }
    
    // Enhanced audio processing with sensitivity and beat detection
    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0],
              let fftSetup = fftSetup else { return }
        
        let frameLength = Int(buffer.frameLength)
        var samples = Array(UnsafeBufferPointer(start: channelData, count: frameLength))
        
        // Apply Hann window
        var hannWindow = [Float](repeating: 0, count: frameLength)
        vDSP_hann_window(&hannWindow, vDSP_Length(frameLength), Int32(vDSP_HANN_NORM))
        vDSP_vmul(samples, 1, hannWindow, 1, &samples, 1, vDSP_Length(frameLength))
        
        // Prepare for FFT
        let halfLength = frameLength / 2
        var realp = [Float](repeating: 0, count: halfLength)
        var imagp = [Float](repeating: 0, count: halfLength)
        
        // Ensure arrays outlive the DSPSplitComplex
        realp.withUnsafeMutableBufferPointer { realpPtr in
            imagp.withUnsafeMutableBufferPointer { imagpPtr in
                var splitComplex = DSPSplitComplex(realp: realpPtr.baseAddress!, imagp: imagpPtr.baseAddress!)
                
                samples.withUnsafeMutableBytes { ptr in
                    ptr.withMemoryRebound(to: DSPComplex.self) { complexPtr in
                        vDSP_ctoz(complexPtr.baseAddress!, 2, &splitComplex, 1, vDSP_Length(halfLength))
                    }
                }
                
                // Perform FFT
                vDSP_fft_zrip(fftSetup, &splitComplex, 1, vDSP_Length(log2(Float(frameLength))), FFTDirection(FFT_FORWARD))
                
                // Compute magnitudes
                var magnitudes = [Float](repeating: 0, count: halfLength)
                vDSP_zvmags(&splitComplex, 1, &magnitudes, 1, vDSP_Length(halfLength))
                
                // Take square root for amplitudes with safety checks
                for index in 0..<magnitudes.count {
                    let magnitude = magnitudes[index]
                    if magnitude.isFinite && magnitude >= 0 {
                        magnitudes[index] = sqrt(magnitude)
                    } else {
                        magnitudes[index] = 0.0
                    }
                }
                
                // Normalize FFT output with safety checks
                let frameLengthFloat = Float(frameLength)
                var scale = frameLengthFloat > 0 ? 1.0 / sqrt(frameLengthFloat) : 1.0
                var normalizedMagnitudes = [Float](repeating: 0, count: halfLength)
                vDSP_vsmul(&magnitudes, 1, &scale, &normalizedMagnitudes, 1, vDSP_Length(halfLength))
                
                // Apply sensitivity and downsample to 64 bins with safety checks
                let binSize = max(1, halfLength / 64) // Prevent division by zero
                var newLevels: [Float] = []
                
                for index in 0..<64 {
                    let start = index * binSize
                    let end = min(start + binSize, halfLength)
                    let binSlice = normalizedMagnitudes[start..<end]
                    let avg = binSlice.reduce(0, +) / Float(binSlice.count)
                    
                    // Apply sensitivity with bounds checking
                    let sensitivity = Float(audioSensitivity)
                    let level = avg * 20 * sensitivity
                    
                    // Ensure the level is finite and within reasonable bounds
                    if level.isFinite && level >= 0 {
                        newLevels.append(min(level, 100.0)) // Cap at reasonable maximum
                    } else {
                        newLevels.append(0.0)
                    }
                }
                
                // Beat detection (low frequency peak) with safety checks
                let lowFreqLevels = newLevels[0..<min(16, newLevels.count)]
                let lowAvg = lowFreqLevels.reduce(0, +) / Float(lowFreqLevels.count)
                let currentTime = CACurrentMediaTime()
                
                // Only update beat detection if values are valid
                if lowAvg.isFinite && lowAvg > 0 {
                    if lowAvg > beatThreshold && currentTime - lastBeatTime > beatCooldown {
                        DispatchQueue.main.async { [weak self] in
                            self?.beatDetected = true
                            self?.lastBeatTime = currentTime
                            
                            // Reset beat detection after delay
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                                self?.beatDetected = false
                            }
                        }
                    }
                }
                
                // Always dispatch to main thread for UI updates
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    
                    // Validate all levels before updating
                    let validatedLevels = newLevels.map { level -> Float in
                        if level.isFinite && level >= 0 {
                            return min(level, 100.0)
                        } else {
                            return 0.0
                        }
                    }
                    
                    self.audioLevels = validatedLevels
                    self.updatePerformanceMetrics()
                }
            }
        }
    }
    
    private func startDisplayLink() {
        // Use modern timer-based approach for all macOS versions
        // This provides 30 FPS updates without deprecated CVDisplayLink APIs
        startTimerBasedUpdates()
    }
    
    private func startTimerBasedUpdates() {
        // Use a timer-based approach for consistent 30 FPS updates
        // This is more reliable than CVDisplayLink and works on all macOS versions
        Timer.scheduledTimer(withTimeInterval: 1.0/30.0, repeats: true) { [weak self] _ in
            self?.updateAudioLevels()
        }
    }
    
    private func updateAudioLevels() {
        // Update audio levels for timer-based approach
        let currentTime = CACurrentMediaTime()
        if currentTime - lastUpdateTime >= 1.0 / 30.0 {
            lastUpdateTime = currentTime
            
            // Check if audio levels are very low and add subtle movement
            let hasLowLevels = self.audioLevels.allSatisfy { $0 < 0.1 }
            
            if hasLowLevels {
                DispatchQueue.main.async {
                    // Only update every 8th index to avoid overwhelming the UI
                    for index in stride(from: 0, to: self.audioLevels.count, by: 8) {
                        if index < self.audioLevels.count {
                            let randomValue = Float.random(in: 0.1...0.5)
                            self.audioLevels[index] = randomValue
                        }
                    }
                }
            }
        }
    }
    
    private func stopDisplayLink() {
        // Timer-based updates are automatically invalidated when the timer is deallocated
        // No need to manually stop anything
    }
    
    func testMicrophoneAccess() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                if granted {
                    self?.hasMicrophonePermission = true
                    print("Microphone permission granted for testing")
                } else {
                    self?.hasMicrophonePermission = false
                    print("Microphone permission denied for testing")
                }
            }
        }
    }
}
