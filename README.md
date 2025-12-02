# ARSessionLite

A lightweight, reusable AR session management Swift Package built on Swift Concurrency.

## Features

- iOS 16+ support
- Swift Concurrency (async/await)
- Actor-based thread-safe design
- Dependency injection pattern
- Zero Combine dependency
- SwiftUI camera preview

## Requirements

- iOS 16.0+
- ARKit framework
- Camera permission (`NSCameraUsageDescription`)

## Installation

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/your-repo/ARSessionLite", from: "1.0.0")
]
```

Or in Xcode: File > Add Package Dependencies

## Usage

### Basic Usage

```swift
import ARSessionLite

let arSession = ARSessionLite()

// Start AR session
await arSession.start()

// Stop AR session
await arSession.stop()
```

### Frame Data Streaming

```swift
for await frameData in arSession.frameDataStream {
    let image = frameData.capturedImage
    let transform = frameData.cameraTransform
    let position = frameData.cameraPosition
}
```

### State Monitoring

```swift
for await state in arSession.stateStream {
    if state.isTrackingNormal {
        // Tracking is working
    }
}
```

### SwiftUI Camera Preview

```swift
struct ContentView: View {
    let arSession = ARSessionLite()
    
    var body: some View {
        ARPreviewView(arSessionLite: arSession)
            .ignoresSafeArea()
            .task {
                await arSession.start()
            }
    }
}
```

### Custom Configuration

```swift
let config = ARWorldTrackingConfiguration()
config.planeDetection = [.horizontal, .vertical]
config.environmentTexturing = .automatic

await arSession.start(with: config)
```

### Dependency Injection

```swift
// Custom manager injection
let manager = ARSessionLiteManager()
let arSession = ARSessionLite(manager: manager)

// Protocol-based usage
let provider: ARSessionLiteProviding = ARSessionLite()
```

## API Reference

### ARSessionLite

Main class for AR session management.

| Method | Description |
|--------|-------------|
| `start()` | Start with default configuration |
| `start(with:)` | Start with custom configuration |
| `stop()` | Pause AR session |
| `cleanup()` | Stop and release resources |

| Property | Description |
|----------|-------------|
| `isRunning` | Current running state |
| `session` | ARSession instance |
| `frameDataStream` | ARFrameData async stream |
| `stateStream` | ARSessionState async stream |

### ARFrameData

Frame data extracted from ARFrame.

| Property | Description |
|----------|-------------|
| `capturedImage` | Camera image (CVPixelBuffer) |
| `cameraTransform` | Camera transform matrix (4x4) |
| `cameraPosition` | Camera world position |
| `cameraIntrinsics` | Camera intrinsic parameters |
| `depthData` | Depth map (LiDAR devices) |
| `timestamp` | Frame timestamp |

### ARSessionState

Session state information.

| Property | Description |
|----------|-------------|
| `trackingState` | Camera tracking state |
| `isTrackingNormal` | Whether tracking is working normally |
| `isInterrupted` | Session interruption state |
| `error` | Error information if any |

## Supported Features

| Feature | Supported |
|---------|-----------|
| World Tracking | Yes |
| Plane Detection | Yes |
| Scene Reconstruction | Yes (LiDAR) |
| Person Segmentation | Yes (A12+) |
| Depth Data | Yes (LiDAR) |

Check feature support with `ARSessionLite.isSupported(_:)`.

## License

MIT License
