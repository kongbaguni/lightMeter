//
//  LiDARView.swift
//  LightMeter
//
//  Created by 서창열 on 2/12/26.
//
import SwiftUI
import ARKit
import RealityKit

struct LiDARView: UIViewRepresentable {
    @Binding var distance: Float
    @Binding var tapPoint: CGPoint?
    
    class Coordinator: NSObject, ARSessionDelegate {
        var parent: LiDARView
        weak var arView: ARView?
        var smoothedDistance: Float = 0
        private var isDistanceUnavailable = false
        
        init(parent: LiDARView) {
            self.parent = parent
        }

        private func publishUnavailableDistance() {
            guard !isDistanceUnavailable else { return }
            
            isDistanceUnavailable = true
            smoothedDistance = 0
            
            DispatchQueue.main.async {
                self.parent.distance = .infinity
            }
        }
        
        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            // Do not update distance here to avoid mismatch with the pointer.
            // We only update distance when the user taps a point (handleTap).
        }
        
        @objc func handleTapGesture(_ sender: UITapGestureRecognizer) {
            guard let arView = arView else { return }
            let point = sender.location(in: arView)
            handleTap(at: point)
        }
        
        @objc func handlePanGesture(_ sender: UIPanGestureRecognizer) {
            guard let arView = arView else { return }
            let point = sender.location(in: arView)
            handleTap(at: point)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        context.coordinator.arView = arView
        arView.session.delegate = context.coordinator

        var options: ARWorldTrackingConfiguration.SceneReconstruction = []
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            options.insert(.mesh)
        }

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = options
        }
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics.insert(.sceneDepth)
        }
        config.environmentTexturing = .automatic

        if arView.environment.sceneUnderstanding.options.contains(.occlusion) == false {
            arView.environment.sceneUnderstanding.options.insert(.occlusion)
        }

        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .anyPlane
        coaching.activatesAutomatically = true
        coaching.translatesAutoresizingMaskIntoConstraints = false
        arView.addSubview(coaching)
        NSLayoutConstraint.activate([
            coaching.leadingAnchor.constraint(equalTo: arView.leadingAnchor),
            coaching.trailingAnchor.constraint(equalTo: arView.trailingAnchor),
            coaching.topAnchor.constraint(equalTo: arView.topAnchor),
            coaching.bottomAnchor.constraint(equalTo: arView.bottomAnchor)
        ])
        
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTapGesture(_:)))
        arView.addGestureRecognizer(tap)
        tap.cancelsTouchesInView = false
        
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePanGesture(_:)))
        pan.maximumNumberOfTouches = 1
        arView.addGestureRecognizer(pan)

        arView.session.run(config)
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {}
}

extension LiDARView.Coordinator {
    func handleTap(at point: CGPoint) {
        guard let arView = arView, let frame = arView.session.currentFrame else { return }
        if let result = arView.raycast(from: point, allowing: .estimatedPlane, alignment: .any).first {
            let cam = frame.camera.transform.columns.3
            let hit = result.worldTransform.columns.3
            let d = simd_length(SIMD3<Float>(hit.x - cam.x, hit.y - cam.y, hit.z - cam.z))
            DispatchQueue.main.async {
                self.parent.distance = d
                withAnimation(.easeOut(duration: 0.18)) {
                    self.parent.tapPoint = point
                }
            }
        }
    }
}
