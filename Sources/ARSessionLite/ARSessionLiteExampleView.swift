import SwiftUI
import ARKit

/// ARSessionLite 사용 예제 뷰
@available(iOS 16.0, *)
public struct ARSessionLiteExampleView: View {
    
    // MARK: - Properties
    
    private let arSessionManager = ARSessionLiteManager()
    @State private var isRunning = false
    @State private var frameCount = 0
    @State private var trackingState: String = "준비 중"
    @State private var cameraPosition: String = "위치 없음"
    @State private var capturedImage: UIImage?
    @State private var showImageSavedAlert = false
    @State private var lastCaptureTime: String = "없음"
    @State private var currentFrameData: ARFrameData?
    
    // MARK: - Body
    
    public var body: some View {
        ZStack {
            // AR 카메라 프리뷰
            ARPreviewView(arSessionManager: arSessionManager)
                .ignoresSafeArea()
            
            // 컨트롤 UI
            VStack {
                Spacer()
                
                // 상태 정보
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("트래킹 상태:")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(trackingState)
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                    
                    HStack {
                        Text("프레임 수:")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text("\(frameCount)")
                            .font(.caption)
                            .foregroundColor(.yellow)
                    }
                    
                    HStack {
                        Text("카메라 위치:")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(cameraPosition)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    HStack {
                        Text("세션 상태:")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(isRunning ? "실행 중" : "정지됨")
                            .font(.caption)
                            .foregroundColor(isRunning ? .green : .red)
                    }
                    
                    HStack {
                        Text("마지막 캡처:")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(lastCaptureTime)
                            .font(.caption)
                            .foregroundColor(.cyan)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.7))
                .cornerRadius(10)
                
                Spacer().frame(height: 20)
                
                // 컨트롤 버튼
                VStack(spacing: 15) {
                    HStack(spacing: 20) {
                        Button(action: toggleAR) {
                            Text(isRunning ? "정지" : "시작")
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(isRunning ? Color.red : Color.green)
                                .cornerRadius(10)
                        }
                        
                        Button(action: resetTracking) {
                            Text("리셋")
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.orange)
                                .cornerRadius(10)
                        }
                    }
                    
                    HStack(spacing: 20) {
                        Button(action: captureImage) {
                            Text("📸 캡처")
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(10)
                        }
                        .disabled(!isRunning)
                    }
                }
                
                Spacer().frame(height: 50)
            }
        }
        .onAppear {
            startDataStreaming()
        }
        .onDisappear {
            Task {
                await arSessionManager.cleanup()
            }
        }
        .alert("이미지 저장 완료", isPresented: $showImageSavedAlert) {
            Button("확인") { }
        } message: {
            Text("캡처된 이미지가 사진 앱에 저장되었습니다.")
        }
    }
    
    // MARK: - Public Initializer
    
    public init() {}
    
    // MARK: - Private Methods
    
    private func toggleAR() {
        Task {
            if isRunning {
                await arSessionManager.stop()
                isRunning = await arSessionManager.isRunning
            } else {
                await arSessionManager.start()
                isRunning = await arSessionManager.isRunning
            }
        }
    }
    
    private func resetTracking() {
        Task {
            if isRunning {
                // 트래킹 리셋을 위해 새로운 설정으로 재시작
                let config = ARSessionLite.createDefaultConfiguration()
                await arSessionManager.start(with: config)
                frameCount = 0
            }
        }
    }
    
    private func captureImage() {
        guard let frameData = currentFrameData else { return }
        
        // CVPixelBuffer를 UIImage로 변환
        let pixelBuffer = frameData.capturedImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            return
        }
        
        capturedImage = UIImage(cgImage: cgImage)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        lastCaptureTime = formatter.string(from: Date())
    }
    
    private func startDataStreaming() {
        // ARFrame 데이터 스트리밍
        Task {
            for await frameData in arSessionManager.frameStream() {
                
                await MainActor.run {
                    frameCount += 1
//                    currentFrameData = frameData // 현재 프레임 데이터 저장
                    
//                    let position = frameData.cameraPosition
//                    cameraPosition = String(format: "(%.2f, %.2f, %.2f)", 
//                                          position.x, position.y, position.z)
                }
            }
        }
        
        // AR 상태 스트리밍
        Task {
            for await state in arSessionManager.stateStream() {
                await MainActor.run {
                    trackingState = state.trackingStateDescription
                }
            }
        }
        
//        // 실행 상태 모니터링
//        Task {
//            while !Task.isCancelled {
//                let currentRunningState = await arSessionLite.isRunning
//                await MainActor.run {
//                    isRunning = currentRunningState
//                }
//                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5초마다 확인
//            }
//        }
    }
}
