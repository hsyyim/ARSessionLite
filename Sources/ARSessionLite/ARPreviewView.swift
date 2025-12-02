import SwiftUI
import ARKit

/// ARSessionLiteManager와 연동되는 ARSCNView 기반 카메라 프리뷰 뷰
@available(iOS 16.0, *)
public struct ARPreviewView: UIViewRepresentable {
    
    // MARK: - Properties
    
    public let arSessionManager: ARSessionLiteManager
    
    // MARK: - Initialization
    
    public init(arSessionManager: ARSessionLiteManager) {
        self.arSessionManager = arSessionManager
    }
    
    // MARK: - Legacy Initialization (ARSessionLite 지원)
    
    public init(arSessionLite: ARSessionLite) {
        self.arSessionManager = arSessionLite.sessionManager
    }
    
    // MARK: - UIViewRepresentable
    
    public func makeUIView(context: Context) -> ARSCNView {
        let arView = ARSCNView()
        
        // 기본 ARSCNView 설정
        arView.automaticallyUpdatesLighting = true
        arView.debugOptions = []
        
        // ARSessionLiteManager에서 ARSession 가져와서 설정
        Task {
            let session = await arSessionManager.session
            await MainActor.run {
                arView.session = session
            }
        }
        
        return arView
    }
    
    public func updateUIView(_ uiView: ARSCNView, context: Context) {}
}
