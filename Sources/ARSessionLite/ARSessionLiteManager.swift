import ARKit
import Foundation
import AVFoundation

/// ARSessionLite 매니저 Actor
/// iOS 16+ 지원, Swift Concurrency 기반으로 ARFrame과 상태 데이터를 스트리밍 제공
@available(iOS 16.0, *)
public actor ARSessionLiteManager {
    
    // MARK: - Public Properties
    
    /// AR 세션 인스턴스
    public let session: ARSession
    
    /// 현재 실행 상태
    public private(set) var isRunning: Bool = false
    
    /// 현재 설정
    public private(set) var configuration: ARWorldTrackingConfiguration?
    
    // MARK: - Private Properties
    
    private var frameStreamContinuation: AsyncStream<ARFrame>.Continuation?
    private var stateStreamContinuation: AsyncStream<ARSessionState>.Continuation?
    private var sessionDelegate: ARSessionDelegate?
    
    // MARK: - Initialization
    
    public init() {
        self.session = ARSession()
        
        // Delegate를 별도 클래스로 분리하여 Actor 내부에서 안전하게 관리
        let delegate = SessionDelegate()
        self.sessionDelegate = delegate
        
        Task { @MainActor in
            session.delegate = delegate
        }
        
        // Delegate에서 발생하는 이벤트를 Actor로 전달
        delegate.onFrameUpdate = { [weak self] frame in
            Task {
                await self?.handleFrameUpdate(frame)
            }
        }
        
        delegate.onStateUpdate = { [weak self] state in
            Task {
                await self?.handleStateUpdate(state)
            }
        }
    }
    
    deinit {
        print("ARSessionLiteManager deinit") // No Task {} in here which causes ARC retaining
    }
    
    // MARK: - Public Methods
    
    /// AR 세션 시작
    /// - Parameter config: 커스텀 설정 (nil인 경우 기본 설정 사용)
    public func start(with config: ARWorldTrackingConfiguration? = nil) async {
        let configuration = config ?? createDefaultConfiguration()
        self.configuration = configuration
        
        await MainActor.run {
            session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
        }
        
        isRunning = true
    }
    
    /// AR 세션 정지
    public func stop() async {
        guard isRunning else { return }
        
        await MainActor.run {
            session.pause()
        }
        
        isRunning = false
    }
    
    /// 리소스 정리
    public func cleanup() async {
        await stop()
        
        // Delegate 정리
        await MainActor.run {
            session.delegate = nil
        }
        
        if let delegate = sessionDelegate as? SessionDelegate {
            delegate.cleanup()
        }
        sessionDelegate = nil
        
        // Stream continuation 정리
        frameStreamContinuation?.finish()
        stateStreamContinuation?.finish()
        frameStreamContinuation = nil
        stateStreamContinuation = nil
        
        print("ARSessionLiteManager cleanup completed")
    }
    
    /// ARFrame 데이터 스트림
    /// - Returns: ARFrame을 제공하는 AsyncStream
    public func frameStream() -> AsyncStream<ARFrame> {
        AsyncStream { [weak self] continuation in
            guard let self = self else {
                continuation.finish()
                return
            }
            
            Task {
                await self.setFrameStreamContinuation(continuation)
            }
            
            continuation.onTermination = { [weak self] _ in
                Task {
                    await self?.clearFrameStreamContinuation()
                }
            }
        }
    }
    
    /// AR 세션 상태 스트림
    /// - Returns: ARSessionState를 제공하는 AsyncStream
    public func stateStream() -> AsyncStream<ARSessionState> {
        AsyncStream { [weak self] continuation in
            guard let self = self else {
                continuation.finish()
                return
            }
            
            Task {
                await self.setStateStreamContinuation(continuation)
            }
            
            continuation.onTermination = { [weak self] _ in
                Task {
                    await self?.clearStateStreamContinuation()
                }
            }
        }
    }
    
    /// 현재 WorldMap 가져오기 (completion handler 사용)
    /// - Parameter completion: WorldMap과 에러를 반환하는 completion handler
    nonisolated public func getCurrentWorldMap(completion: @escaping @MainActor (ARWorldMap?, Error?) -> Void) {
        Task { @MainActor in
            session.getCurrentWorldMap { worldMap, error in
                Task { @MainActor in
                    completion(worldMap, error)
                }
            }
        }
    }
    
    /// 앵커 추가
    /// - Parameter anchor: 추가할 ARAnchor
    nonisolated public func addAnchor(_ anchor: ARAnchor) {
        Task { @MainActor in
            session.add(anchor: anchor)
        }
    }
    
    // MARK: - Private Methods
    
    private func createDefaultConfiguration() -> ARWorldTrackingConfiguration {
        let configuration = ARWorldTrackingConfiguration()
        
//        // 기본 설정
//        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
//            configuration.sceneReconstruction = .mesh
//        }
//        
//        if ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth) {
//            configuration.frameSemantics.insert(.personSegmentationWithDepth)
//        }
        
//        configuration.planeDetection = [.horizontal, .vertical]
//        configuration.environmentTexturing = .automatic
        
        return configuration
    }
    
    private func handleFrameUpdate(_ frame: ARFrame) {
        frameStreamContinuation?.yield(frame)
    }
    
    private func handleStateUpdate(_ state: ARSessionState) {
        stateStreamContinuation?.yield(state)
    }
    
    private func setFrameStreamContinuation(_ continuation: AsyncStream<ARFrame>.Continuation) {
        self.frameStreamContinuation = continuation
    }
    
    private func setStateStreamContinuation(_ continuation: AsyncStream<ARSessionState>.Continuation) {
        self.stateStreamContinuation = continuation
    }
    
    private func clearFrameStreamContinuation() {
        frameStreamContinuation = nil
    }
    
    private func clearStateStreamContinuation() {
        stateStreamContinuation = nil
    }
}

// MARK: - Session Delegate

@available(iOS 16.0, *)
private class SessionDelegate: NSObject, ARSessionDelegate {
    
    var onFrameUpdate: ((ARFrame) -> Void)?
    var onStateUpdate: ((ARSessionState) -> Void)?
    
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        onFrameUpdate?(frame)
    }
    
    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        let state = ARSessionState(trackingState: camera.trackingState)
        onStateUpdate?(state)
    }
    
    func session(_ session: ARSession, didFailWithError error: any Error) {
        print("ARSession failed with error: \(error.localizedDescription)")
        
        let state = ARSessionState(
            trackingState: .notAvailable,
            error: error
        )
        onStateUpdate?(state)
    }
    
    func sessionShouldAttemptRelocalization(_ session: ARSession) -> Bool {
        print("ARSession should attempt relocalization.")
        return true
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        print("ARSession was interrupted")
        
        let state = ARSessionState(
            trackingState: .notAvailable,
            isInterrupted: true
        )
        onStateUpdate?(state)
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        print("ARSession interruption ended")
        
        let state = ARSessionState(
            trackingState: session.currentFrame?.camera.trackingState ?? .notAvailable,
            isInterrupted: false
        )
        onStateUpdate?(state)
    }
    
    func cleanup() {
        // No specific cleanup needed for SessionDelegate itself
    }
}
