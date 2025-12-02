import ARKit
import Foundation
import simd

/// ARFrame에서 추출한 유용한 데이터를 담는 구조체
@available(iOS 16.0, *)
public struct ARFrameData: Sendable {
    
    // MARK: - Properties
    
    /// 캡처된 카메라 이미지
    public let capturedImage: CVPixelBuffer
    
    /// 카메라 변환 행렬 (4x4)
    public let cameraTransform: simd_float4x4
    
    /// 카메라 내부 파라미터
    public let cameraIntrinsics: simd_float3x3
    
    /// 이미지 해상도
    public let imageResolution: CGSize
    
    /// 타임스탬프
    public let timestamp: TimeInterval
    
    /// 트래킹 상태
    public let trackingState: ARCamera.TrackingState
    
    /// 깊이 데이터
    public let depthData: CVPixelBuffer?
    
    /// 신뢰도 맵
    public let confidenceMap: CVPixelBuffer?
    
    // MARK: - Initialization
    
    public init(from frame: ARFrame) {
        self.capturedImage = frame.capturedImage
        self.cameraTransform = frame.camera.transform
        self.cameraIntrinsics = frame.camera.intrinsics
        self.imageResolution = frame.camera.imageResolution
        self.timestamp = frame.timestamp
        self.trackingState = frame.camera.trackingState
        
        // 깊이 데이터 추출 (LiDAR 지원 기기)
        if let depthData = frame.sceneDepth?.depthMap {
            self.depthData = depthData
            self.confidenceMap = frame.sceneDepth?.confidenceMap
        } else {
            self.depthData = nil
            self.confidenceMap = nil
        }
    }
}

// MARK: - Convenience Properties

@available(iOS 16.0, *)
extension ARFrameData {
    
    /// 카메라 위치 (월드 좌표계)
    public var cameraPosition: simd_float3 {
        return simd_float3(
            cameraTransform.columns.3.x,
            cameraTransform.columns.3.y,
            cameraTransform.columns.3.z
        )
    }
    
    /// 카메라 회전 (쿼터니언)
    public var cameraRotation: simd_quatf {
        return simd_quatf(cameraTransform)
    }
    
    /// 카메라 방향 벡터 (전방)
    public var cameraDirection: simd_float3 {
        return -simd_float3(
            cameraTransform.columns.2.x,
            cameraTransform.columns.2.y,
            cameraTransform.columns.2.z
        )
    }
    
    /// 카메라 월드 위치 (worldPosition과 동일)
    public var worldPosition: simd_float3 {
        return cameraPosition
    }
    
    /// 카메라 Euler Angles (yaw, pitch, roll)
    /// 
    /// CaptureFeature의 simd_quatf.eulerAngles와 동일한 계산 방식 사용
    /// 
    /// - Returns: (yaw, pitch, roll) 라디안
    public var eulerAngles: (yaw: Float, pitch: Float, roll: Float) {
        let q = simd_quatf(cameraTransform)
        
        // Yaw (Z-axis rotation) - 오른손 좌표계
        let yaw = atan2f(
            (2 * q.imag.y * q.real) - (2 * q.imag.x * q.imag.z),
            1 - (2 * pow(q.imag.y, 2)) - (2 * pow(q.imag.z, 2))
        )
        
        // Pitch (Y-axis rotation)
        let sinPitch = 2 * (q.real * q.imag.y + q.imag.z * q.imag.x)
        let pitch = abs(sinPitch) >= 1
            ? copysign(Float.pi / 2, sinPitch)  // Gimbal lock
            : asin(sinPitch)
        
        // Roll (X-axis rotation)
        let roll = atan2f(
            2 * (q.real * q.imag.x + q.imag.y * q.imag.z),
            1 - 2 * (pow(q.imag.x, 2) + pow(q.imag.y, 2))
        )
        
        return (yaw, pitch, roll)
    }
    
    /// 카메라 Yaw (수평 회전각)
    public var cameraYaw: Float {
        return eulerAngles.yaw
    }
    
    /// 카메라 Pitch (상하 회전각)
    public var cameraPitch: Float {
        return eulerAngles.pitch
    }
    
    /// 카메라 Roll (좌우 기울기)
    public var cameraRoll: Float {
        return eulerAngles.roll
    }
    
    /// 깊이 데이터 사용 가능 여부
    public var hasDepthData: Bool {
        return depthData != nil
    }
    
    /// 이미지 종횡비
    public var aspectRatio: Float {
        return Float(imageResolution.width / imageResolution.height)
    }
}

// MARK: - Coordinate Conversion

@available(iOS 16.0, *)
extension ARFrameData {
    
    /// 월드 좌표를 스크린 좌표로 변환
    /// - Parameter worldPosition: 월드 좌표
    /// - Returns: 스크린 좌표 (정규화된 좌표계, 0~1)
    public func worldToScreen(_ worldPosition: simd_float3) -> simd_float2? {
        // 월드 -> 카메라 좌표계
        let cameraPosition = simd_mul(simd_inverse(cameraTransform), simd_float4(worldPosition, 1.0))
        
        // 카메라 뒤쪽에 있는 경우 무시
        guard cameraPosition.z < 0 else { return nil }
        
        // 카메라 -> 이미지 좌표계
        let imagePoint = simd_mul(cameraIntrinsics, simd_float3(cameraPosition.x, cameraPosition.y, cameraPosition.z))
        
        // 정규화
        let normalizedPoint = simd_float2(
            imagePoint.x / imagePoint.z / Float(imageResolution.width),
            imagePoint.y / imagePoint.z / Float(imageResolution.height)
        )
        
        return normalizedPoint
    }
    
    /// 스크린 좌표에서 레이 캐스팅
    /// - Parameter screenPoint: 스크린 좌표 (정규화된 좌표계, 0~1)
    /// - Returns: 레이의 시작점과 방향
    public func screenToWorldRay(_ screenPoint: simd_float2) -> (origin: simd_float3, direction: simd_float3) {
        // 정규화된 좌표를 이미지 좌표로 변환
        let imagePoint = simd_float2(
            screenPoint.x * Float(imageResolution.width),
            screenPoint.y * Float(imageResolution.height)
        )
        
        // 카메라 좌표계에서의 방향
        let cameraDirection = simd_mul(simd_inverse(cameraIntrinsics), simd_float3(imagePoint.x, imagePoint.y, 1.0))
        
        // 월드 좌표계로 변환
        let worldDirection = simd_normalize(simd_mul(cameraTransform, simd_float4(cameraDirection, 0.0)).xyz)
        
        return (origin: cameraPosition, direction: worldDirection)
    }
}

// MARK: - SIMD Extensions

private extension simd_float4 {
    var xyz: simd_float3 {
        return simd_float3(x, y, z)
    }
} 
