//
//  LiDARView.swift
//  LightMeter
//
//  Created by 서창열 on 2/12/26.
//
import SwiftUI
import ARKit
import RealityKit
import UIKit

struct LiDARView: UIViewRepresentable {
    @Binding var distance: Float
    @Binding var tapPoint: CGPoint?
    var useMeters: Bool
    
    class Coordinator: NSObject, ARSessionDelegate {
        var parent: LiDARView
        weak var arView: ARView?
        var smoothedDistance: Float = 0
        private var isDistanceUnavailable = false
        private var distanceAnchor: AnchorEntity?
        private var distanceLabel: Entity?
        private var measuredDistance: Float?
        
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
    
    func updateUIView(_ uiView: ARView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.updateDistanceLabel()
    }
}

extension LiDARView.Coordinator {
    func handleTap(at point: CGPoint) {
        guard let arView = arView, let frame = arView.session.currentFrame else { return }
        if let result = arView.raycast(from: point, allowing: .estimatedPlane, alignment: .any).first {
            let cam = frame.camera.transform.columns.3
            let hit = result.worldTransform.columns.3
            let cameraPosition = SIMD3<Float>(cam.x, cam.y, cam.z)
            let d = simd_length(SIMD3<Float>(hit.x - cam.x, hit.y - cam.y, hit.z - cam.z))
            setDistanceAnchor(at: result.worldTransform, cameraPosition: cameraPosition, distance: d)
            DispatchQueue.main.async {
                self.parent.distance = d
                withAnimation(.easeOut(duration: 0.18)) {
                    self.parent.tapPoint = point
                }
            }
        }
    }

    func setDistanceAnchor(at transform: simd_float4x4, cameraPosition: SIMD3<Float>, distance: Float) {
        guard let arView else { return }

        if let distanceAnchor {
            arView.scene.removeAnchor(distanceAnchor)
        }

        let anchor = AnchorEntity(world: transform)
        addMeasuringTape(to: anchor, transform: transform, cameraPosition: cameraPosition)

        let label = Entity()
        label.components.set(BillboardComponent())
        label.position.y = 0.12
        anchor.addChild(label)

        distanceAnchor = anchor
        distanceLabel = label
        measuredDistance = distance
        arView.scene.addAnchor(anchor)
        updateDistanceLabel()
    }

    private func addMeasuringTape(to anchor: AnchorEntity, transform: simd_float4x4, cameraPosition: SIMD3<Float>) {
        let cameraInAnchor = simd_inverse(transform) * SIMD4<Float>(cameraPosition, 1)
        let cameraOffset = SIMD3<Float>(cameraInAnchor.x, cameraInAnchor.y, cameraInAnchor.z)
        let tapeLength = simd_length(cameraOffset)
        guard tapeLength > 0 else { return }

        let tape = Entity()
        tape.position = cameraOffset * 0.5
        tape.orientation = simd_quatf(
            from: SIMD3<Float>(0, 1, 0),
            to: simd_normalize(-cameraOffset)
        )

        let tapeWidth: Float = 0.03
        let tapeBody = ModelEntity(
            mesh: .generateBox(size: SIMD3<Float>(tapeWidth, tapeLength, 0.003)),
            materials: [UnlitMaterial(color: UIColor.systemYellow)]
        )
        tapeBody.position.z = 0.002
        tape.addChild(tapeBody)

        let interval: Float = tapeLength <= 2 ? 0.1 : tapeLength <= 10 ? 0.25 : max(0.5, tapeLength / 100)
        let tickCount = Int((tapeLength / interval).rounded(.down))
        for index in 0...tickCount {
            let isMajorTick = index.isMultiple(of: 5)
            let tick = ModelEntity(
                mesh: .generateBox(
                    size: SIMD3<Float>(isMajorTick ? tapeWidth * 0.85 : tapeWidth * 0.45, 0.0015, 0.001)
                ),
                materials: [UnlitMaterial(color: UIColor.black)]
            )
            tick.position = SIMD3<Float>(
                0,
                -tapeLength * 0.5 + Float(index) * interval,
                0.004
            )
            tape.addChild(tick)
        }

        anchor.addChild(tape)
    }

    func updateDistanceLabel() {
        guard let label = distanceLabel, let measuredDistance else { return }
        label.children.removeAll()

        let text = parent.useMeters
            ? String(format: "%.2f m", measuredDistance)
            : String(format: "%.2f ft", measuredDistance * 3.28084)
        let textMesh = MeshResource.generateText(
            text,
            extrusionDepth: 0.001,
            font: .systemFont(ofSize: 0.07, weight: .semibold),
            alignment: .center
        )

        let textEntity = ModelEntity(
            mesh: textMesh,
            materials: [UnlitMaterial(color: .white)]
        )
        label.addChild(textEntity)

        let textBounds = textEntity.visualBounds(relativeTo: label)
        textEntity.position = -textBounds.center

        let background = ModelEntity(
            mesh: .generatePlane(
                width: textBounds.extents.x + 0.08,
                height: textBounds.extents.y + 0.04
            ),
            materials: [UnlitMaterial(color: UIColor.black.withAlphaComponent(0.7))]
        )
        background.position.z = -0.003
        label.addChild(background)
    }
}
