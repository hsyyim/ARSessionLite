import ARKit
import Foundation

/// ARSessionLite 모듈 - 재사용 가능한 경량 AR 세션 관리
/// 
/// 핵심 기능:
/// - ARSession 관리 (start/stop)
/// - ARFrame 데이터 스트리밍 (async/await)
/// - AR 상태 모니터링 (async/await)
/// - 카메라 프리뷰 지원 (SwiftUI)
/// 
/// 요구사항:
/// - iOS 16.0+
/// - Swift Concurrency 기반
/// - Combine 의존성 없음
/// - 의존성 주입 방식 (싱글톤 제거)
@available(iOS 16.0, *)
public final class ARSessionLite {
    
    // MARK: - Properties
    
    /// AR 세션 매니저 (내부 구현, 외부에서 직접 접근 불필요)
    private let manager: ARSessionLiteManager
    
    /// 내부 ARSessionLiteManager 접근 (ARPreviewView 호환성용)
    public var sessionManager: ARSessionLiteManager {
        return manager
    }
    
    // MARK: - Initialization
    
    /// 의존성 주입을 위한 생성자
    /// - Parameter manager: ARSessionLiteManager 인스턴스 (nil인 경우 새로 생성)
    public init(manager: ARSessionLiteManager? = nil) {
        self.manager = manager ?? ARSessionLiteManager()
    }
    
    deinit {
        print("ARSessionLite deinit")
    }
    
    // MARK: - Public Methods
    
    /// AR 세션 시작 (기본 설정)
    public func start() async {
        await manager.start()
    }
    
    /// AR 세션 시작 (커스텀 설정)
    /// - Parameter configuration: ARWorldTrackingConfiguration
    public func start(with configuration: ARWorldTrackingConfiguration) async {
        await manager.start(with: configuration)
    }
    
    /// AR 세션 정지
    public func stop() async {
        await manager.stop()
    }
    
    /// AR 세션 정리 (정지 + 리소스 해제)
    public func cleanup() async {
        await manager.cleanup()
    }
    
    /// 현재 실행 상태 확인
    public var isRunning: Bool {
        get async {
            await manager.isRunning
        }
    }
    
    /// AR 세션 인스턴스 접근 (프리뷰 뷰에서 필요)
    public var session: ARSession {
        get async {
            await manager.session
        }
    }
    
    // MARK: - Data Streams
    
    /// ARFrame 데이터 스트림
    public var frameDataStream: AsyncStream<ARFrameData> {
        let manager = self.manager
        
        return AsyncStream { continuation in
            Task {
                let frameStream = await manager.frameStream()
                for await frame in frameStream {
                    let frameData = ARFrameData(from: frame)
                    continuation.yield(frameData)
                }
                continuation.finish()
            }
        }
    }
    
    /// AR 상태 스트림
    public var stateStream: AsyncStream<ARSessionState> {
        let manager = self.manager
        
        return AsyncStream { continuation in
            Task {
                let stateStream = await manager.stateStream()
                for await state in stateStream {
                    continuation.yield(state)
                }
                continuation.finish()
            }
        }
    }
}

// MARK: - Static Convenience Methods

@available(iOS 16.0, *)
extension ARSessionLite {
    
    /// 기본 AR 설정 생성
    /// - Returns: 기본 ARWorldTrackingConfiguration
    public static func createDefaultConfiguration() -> ARWorldTrackingConfiguration {
        let configuration = ARWorldTrackingConfiguration()
        
        // 기본 기능 활성화
        configuration.planeDetection = [.horizontal, .vertical]
        configuration.environmentTexturing = .automatic
        
        // LiDAR 지원 기기에서 Scene Reconstruction 활성화
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }
        
        // 인물 분할 지원 기기에서 활성화
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth) {
            configuration.frameSemantics.insert(.personSegmentationWithDepth)
        }
        
        return configuration
    }
    
    /// AR 기능 지원 여부 확인
    /// - Returns: AR 지원 여부
    public static func isSupported() -> Bool {
        return ARWorldTrackingConfiguration.isSupported
    }
    
    /// 특정 기능 지원 여부 확인
    /// - Parameter feature: 확인할 AR 기능
    /// - Returns: 기능 지원 여부
    public static func isSupported(_ feature: ARFeature) -> Bool {
        switch feature {
        case .worldTracking:
            return ARWorldTrackingConfiguration.isSupported
        case .planeDetection:
            return ARWorldTrackingConfiguration.isSupported
        case .sceneReconstruction:
            return ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
        case .personSegmentation:
            return ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth)
        case .lidarDepth:
            return ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
        }
    }
}

// MARK: - Dependency Injection Protocol

@available(iOS 16.0, *)
public protocol ARSessionLiteProviding {
    func start() async
    func start(with configuration: ARWorldTrackingConfiguration) async
    func stop() async
    var isRunning: Bool { get async }
    var session: ARSession { get async }
    var frameDataStream: AsyncStream<ARFrameData> { get }
    var stateStream: AsyncStream<ARSessionState> { get }
}

@available(iOS 16.0, *)
extension ARSessionLite: ARSessionLiteProviding {}

// MARK: - AR Feature Enumeration

@available(iOS 16.0, *)
public enum ARFeature {
    case worldTracking
    case planeDetection
    case sceneReconstruction
    case personSegmentation
    case lidarDepth
}
