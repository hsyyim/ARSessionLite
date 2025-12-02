import ARKit
import Foundation

/// AR 세션의 상태 정보를 담는 구조체
@available(iOS 16.0, *)
public struct ARSessionState: Sendable {
    
    // MARK: - Properties
    
    /// 카메라 트래킹 상태
    public let trackingState: ARCamera.TrackingState
    
    /// 오류 정보 (있는 경우)
    public let error: Error?
    
    /// 세션 중단 상태
    public let isInterrupted: Bool
    
    /// 타임스탬프
    public let timestamp: TimeInterval
    
    // MARK: - Initialization
    
    public init(
        trackingState: ARCamera.TrackingState,
        error: Error? = nil,
        isInterrupted: Bool = false
    ) {
        self.trackingState = trackingState
        self.error = error
        self.isInterrupted = isInterrupted
        self.timestamp = CACurrentMediaTime()
    }
}

// MARK: - Convenience Properties

@available(iOS 16.0, *)
extension ARSessionState {
    
    /// 트래킹이 정상적으로 동작 중인지 여부
    public var isTrackingNormal: Bool {
        switch trackingState {
        case .normal:
            return true
        default:
            return false
        }
    }
    
    /// 트래킹 상태의 설명 메시지
    public var trackingStateDescription: String {
        switch trackingState {
        case .normal:
            return "정상 트래킹 중"
        case .notAvailable:
            return "트래킹 불가"
        case .limited(let reason):
            return "제한된 트래킹: \(reason.localizedDescription)"
        }
    }
}

// MARK: - TrackingState Reason Extensions

@available(iOS 16.0, *)
extension ARCamera.TrackingState.Reason {
    
    var localizedDescription: String {
        switch self {
        case .initializing:
            return "초기화 중"
        case .excessiveMotion:
            return "과도한 움직임"
        case .insufficientFeatures:
            return "특징점 부족"
        case .relocalizing:
            return "재위치 설정 중"
        @unknown default:
            return "알 수 없음"
        }
    }
}
