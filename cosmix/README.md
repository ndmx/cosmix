# Cosmix - Real-Time Audio Visualizer

A macOS SwiftUI application that creates real-time audio visualizations from microphone input using AVAudioEngine and Accelerate framework.

## Features

- **Real-time Audio Processing**: Captures audio from microphone with 512-frame buffer for low latency
- **Multiple Visualization Modes**:
  - **Particles**: Dynamic particle system that responds to frequency amplitudes
  - **Waveform**: Traditional bar chart visualization
  - **Circular**: Radial visualization with frequency-based positioning
- **FFT Processing**: Uses Accelerate framework's vDSP for efficient FFT computation
- **Modern UI**: Clean, immersive interface with hidden title bar and modern macOS styling

## Technical Implementation

- **Audio Engine**: AVAudioEngine with input node tap for real-time processing
- **FFT Processing**: Hann windowing, complex-to-split conversion, FFT computation, and magnitude calculation
- **Performance**: Optimized for Apple Silicon with native Accelerate framework usage
- **Frame Rate**: 30 FPS updates for smooth visualizations
- **Buffer Size**: 512 frames for optimal latency vs. performance balance

## Requirements

- macOS 14.0+ (Sonoma)
- Xcode 17.0+
- Microphone access permission

## Installation & Usage

1. **Build**: Open in Xcode and build for macOS
2. **Permissions**: Grant microphone access when prompted
3. **Start**: Click "Start Audio" to begin visualization
4. **Switch Modes**: Use the segmented control to switch between visualization modes
5. **Stop**: Click "Stop Audio" to end recording

## Recent Improvements

### FFT Optimizations
- Added proper FFT normalization for accurate amplitude scaling
- Reduced amplification from 30x to 20x post-normalization
- Improved error handling with user-facing error messages

### Security & Distribution
- Enabled app sandboxing for better security
- Removed redundant microphone entitlement (audio-input is sufficient)
- Cleaned up Info.plist by removing unnecessary keys

### User Experience
- Added basic macOS commands menu (About, Quit with Cmd+Q)
- Improved error display in UI
- Enhanced preview configuration for macOS testing

## Performance Notes

- **M2 Pro Performance**: Optimized for Apple Silicon with native Accelerate usage
- **CPU Usage**: Low due to 30 FPS cap and efficient FFT processing
- **Memory**: Minimal memory footprint with optimized buffer management

## Troubleshooting

- **No Audio Response**: Check microphone permissions in System Settings > Privacy & Security > Microphone
- **Engine Start Failures**: Check console for error messages displayed in the UI
- **Visual Lag**: Ensure microphone is active and producing audio input

## Development

Built with modern SwiftUI patterns and follows Apple's latest development guidelines. The app is production-ready with proper error handling, permission management, and security considerations.

## License

This project is for educational and personal use.
