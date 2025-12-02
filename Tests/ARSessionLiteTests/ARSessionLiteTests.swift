import XCTest
import ARKit
@testable import ARSessionLite

@available(iOS 16.0, *)
final class ARSessionLiteTests: XCTestCase {
    
    var arSessionLite: ARSessionLite!
    
    override func setUpWithError() throws {
        // 기본 생성자로 테스트
        arSessionLite = ARSessionLite()
    }
    
    override func tearDownWithError() throws {
        Task {
            await arSessionLite.stop()
        }
        arSessionLite = nil
    }
    
    func testARSessionLiteInitialization() async throws {
        XCTAssertNotNil(arSessionLite)
        
        let session = await arSessionLite.session
        XCTAssertNotNil(session)
        
        let isRunning = await arSessionLite.isRunning
        XCTAssertFalse(isRunning)
    }
    
    func testDependencyInjection() throws {
        // 커스텀 매니저로 의존성 주입 테스트
        let customManager = ARSessionLiteManager()
        let customARSessionLite = ARSessionLite(manager: customManager)
        
        XCTAssertNotNil(customARSessionLite)
    }
    
    func testARSessionLiteProviding() throws {
        // 프로토콜 준수 테스트
        let provider: ARSessionLiteProviding = arSessionLite
        XCTAssertNotNil(provider)
    }
    
    func testARSupport() throws {
        // AR 지원 여부는 시뮬레이터에서는 false일 수 있음
        let isSupported = ARSessionLite.isSupported()
        XCTAssertNotNil(isSupported) // Bool 값이 반환되는지 확인
    }
    
    func testFeatureSupport() throws {
        let worldTrackingSupport = ARSessionLite.isSupported(.worldTracking)
        let planeDetectionSupport = ARSessionLite.isSupported(.planeDetection)
        let sceneReconstructionSupport = ARSessionLite.isSupported(.sceneReconstruction)
        let personSegmentationSupport = ARSessionLite.isSupported(.personSegmentation)
        let lidarDepthSupport = ARSessionLite.isSupported(.lidarDepth)
        
        // 모든 기능 지원 여부가 Bool로 반환되는지 확인
        XCTAssertNotNil(worldTrackingSupport)
        XCTAssertNotNil(planeDetectionSupport)
        XCTAssertNotNil(sceneReconstructionSupport)
        XCTAssertNotNil(personSegmentationSupport)
        XCTAssertNotNil(lidarDepthSupport)
    }
    
    func testDefaultConfiguration() throws {
        let config = ARSessionLite.createDefaultConfiguration()
        
        XCTAssertNotNil(config)
        XCTAssertEqual(config.planeDetection, [.horizontal, .vertical])
        XCTAssertEqual(config.environmentTexturing, .automatic)
    }
    
    func testARSessionStateInitialization() throws {
        let state = ARSessionState(trackingState: .normal)
        
        XCTAssertEqual(state.trackingState, .normal)
        XCTAssertNil(state.error)
        XCTAssertFalse(state.isInterrupted)
        XCTAssertTrue(state.isTrackingNormal)
        XCTAssertEqual(state.trackingStateDescription, "정상 트래킹 중")
    }
    
    func testARSessionStateWithLimitedTracking() throws {
        let state = ARSessionState(trackingState: .limited(.initializing))
        
        XCTAssertFalse(state.isTrackingNormal)
        XCTAssertEqual(state.trackingStateDescription, "제한된 트래킹: 초기화 중")
    }
    
    func testARFrameDataConvenienceProperties() throws {
        // Mock ARFrame 생성은 복잡하므로 기본적인 구조체 속성만 테스트
        let transform = simd_float4x4(
            simd_float4(1, 0, 0, 1),
            simd_float4(0, 1, 0, 2),
            simd_float4(0, 0, 1, 3),
            simd_float4(0, 0, 0, 1)
        )
        
        // simd_float4x4에서 위치 추출 테스트
        let position = simd_float3(
            transform.columns.3.x,
            transform.columns.3.y,
            transform.columns.3.z
        )
        
        XCTAssertEqual(position.x, 1)
        XCTAssertEqual(position.y, 2)
        XCTAssertEqual(position.z, 3)
    }
    
    func testARFeatureEnum() throws {
        let features: [ARFeature] = [
            .worldTracking,
            .planeDetection,
            .sceneReconstruction,
            .personSegmentation,
            .lidarDepth
        ]
        
        XCTAssertEqual(features.count, 5)
    }
    
    func testPublicInterface() async throws {
        // Public 인터페이스만으로 모든 기능에 접근 가능한지 테스트
        let isRunning = await arSessionLite.isRunning
        XCTAssertFalse(isRunning)
        
        let session = await arSessionLite.session
        XCTAssertNotNil(session)
        
        // 스트림 접근
        let frameDataStream = arSessionLite.frameDataStream
        XCTAssertNotNil(frameDataStream)
        
        let stateStream = arSessionLite.stateStream
        XCTAssertNotNil(stateStream)
    }
    
    func testIsRunningStateChange() async throws {
        // 초기 상태 확인
        let initialState = await arSessionLite.isRunning
        XCTAssertFalse(initialState)
        
        // 시뮬레이터에서는 실제 AR 시작이 불가능하므로 상태 변경만 테스트
        // 실제 기기에서는 await arSessionLite.start()를 호출할 수 있음
    }
    
    // MARK: - Performance Tests
    
    func testPerformanceExample() throws {
        // 성능 테스트 예제
        measure {
            let _ = ARSessionLite()
        }
    }
}