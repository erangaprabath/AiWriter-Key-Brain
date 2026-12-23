//
//  KeyCharacterScene.swift
//  AiWriter — Features/KeyCharacter
//
//  The logo's key in 3D, with a face: violet body, ink cap with the K on top.
//  Everything is built in code, so there is no model file to load.
//

import SceneKit
import UIKit

@MainActor
final class KeyCharacterScene {

    let scene = SCNScene()
    let camera = SCNNode()

    private let root = SCNNode()
    private let body = SCNNode()
    private let cap = SCNNode()
    private var eyes: [SCNNode] = []
    private var pupils: [SCNNode] = []
    private var joyfulEyes: [SCNNode] = []
    private var smile = SCNNode()
    private var grin = SCNNode()
    private var frown = SCNNode()

    private let white = material(0xFFFFFF, roughness: 0.25)
    private let pupil = material(0x120A24, roughness: 0.12, coat: 1)

    init() {
        scene.background.contents = UIColor.clear
        scene.rootNode.addChildNode(root)
        root.addChildNode(body)
        buildKey()
        buildFace()
        buildLight()
        apply(KeyCharacterPose())
    }

    func apply(_ pose: KeyCharacterPose) {
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        let width = Float(1 / pose.squash.squareRoot())
        root.position.y = Float(pose.height)
        root.eulerAngles = SCNVector3(Float(pose.nod), Float(pose.turn), Float(pose.lean))
        body.scale = SCNVector3(width, Float(pose.squash), width)
        cap.position.y = Float(-pose.press)
        // Pupils slide over the round eye, so they sink a little toward its edge.
        let depth = 0.088 - 0.9 * (pose.gazeX * pose.gazeX + pose.gazeY * pose.gazeY)
        for index in eyes.indices {
            eyes[index].isHidden = pose.isJoyful
            joyfulEyes[index].isHidden = !pose.isJoyful
            eyes[index].scale = SCNVector3(Float(pose.eyeSize), Float(pose.eyeSize * max(pose.eyesOpen, 0.06)), 1)
            pupils[index].position = SCNVector3(Float(pose.gazeX), Float(pose.gazeY), Float(depth))
        }
        smile.isHidden = pose.mouth != .smile
        frown.isHidden = pose.mouth != .frown
        grin.isHidden = pose.mouth != .grin && pose.mouth != .small
        grin.scale = pose.mouth == .small ? SCNVector3(0.42, 0.42, 0.35) : SCNVector3(0.95, 0.72, 0.35)
        SCNTransaction.commit()
    }

    // MARK: - Key

    private func buildKey() {
        let violet = Self.material(0x6A42FF, roughness: 0.42, coat: 0.4)
        let ink = Self.material(0x0F0726, roughness: 0.42, coat: 0.35)
        let lilac = Self.material(0xA78FFF)

        body.addChildNode(Self.node(Self.slab(Self.profile(from: 0, to: 1.24, halfWidth: 1.16, topHalfWidth: 1.03,
                                                           bottomRadius: 0.22, topRadius: 0.05)), violet))
        cap.addChildNode(Self.node(Self.slab(Self.profile(from: 1.2, to: 1.62, halfWidth: 1.05, topHalfWidth: 0.95,
                                                          bottomRadius: 0.05, topRadius: 0.2), dish: 0.07), ink))
        body.addChildNode(cap)

        // The logo's K: a cursor and an arrow.
        let letter = SCNNode()
        letter.position = SCNVector3(0, 1.575, 0.02)
        letter.addChildNode(Self.stroke(from: [-0.36, -0.42], to: [-0.36, 0.42], white))
        letter.addChildNode(Self.stroke(from: [0.36, -0.4], to: [-0.02, 0], lilac))
        letter.addChildNode(Self.stroke(from: [-0.02, 0], to: [0.36, 0.4], lilac))
        cap.addChildNode(letter)
    }

    // MARK: - Face

    private func buildFace() {
        let face = SCNNode()
        face.position = SCNVector3(0, 0.66, 1.095)
        face.eulerAngles.x = -0.105
        body.addChildNode(face)
        let pink = Self.material(0xFF8FD0, roughness: 0.7, coat: 0)
        let shine = SCNMaterial()
        shine.lightingModel = .constant
        shine.diffuse.contents = UIColor.white

        for side in [Float(-1), 1] {
            let eye = SCNNode()
            eye.position = SCNVector3(side * 0.35, 0.1, 0)
            eye.addChildNode(Self.ball(0.265, white, scale: SCNVector3(0.92, 1.08, 0.42)))
            let look = SCNNode()
            look.addChildNode(Self.ball(0.155, pupil, scale: SCNVector3(0.95, 1.1, 0.4)))
            let dot = Self.ball(0.047, shine, scale: SCNVector3(1, 1, 0.4))
            dot.position = SCNVector3(0.05, 0.07, 0.055)
            look.addChildNode(dot)
            eye.addChildNode(look)
            face.addChildNode(eye)
            eyes.append(eye)
            pupils.append(look)

            let happy = Self.arc(radius: 0.2, thickness: 0.052, from: 0.12, to: 0.88, white)
            happy.position = SCNVector3(side * 0.35, 0.02, 0.05)
            face.addChildNode(happy)
            joyfulEyes.append(happy)

            let cheek = Self.ball(0.13, pink, scale: SCNVector3(1, 0.62, 0.45))
            cheek.position = SCNVector3(side * 0.7, -0.14, -0.06)
            face.addChildNode(cheek)
        }

        smile = Self.arc(radius: 0.125, thickness: 0.034, from: 1.15, to: 1.85, pupil)
        smile.position = SCNVector3(0, -0.11, 0.03)
        grin = Self.ball(0.15, pupil, scale: SCNVector3(0.95, 0.72, 0.35))
        grin.position = SCNVector3(0, -0.23, -0.01)
        frown = Self.arc(radius: 0.115, thickness: 0.034, from: 0.18, to: 0.82, pupil)
        frown.position = SCNVector3(0, -0.33, 0.03)
        [smile, grin, frown].forEach(face.addChildNode)
    }

    // MARK: - Light and camera

    private func buildLight() {
        scene.lightingEnvironment.contents = Self.studio
        scene.lightingEnvironment.intensity = 0.62
        addLight(980, 0xFFFFFF, SCNVector3(-2.5, 6, 4), castsShadow: true)
        addLight(520, 0xFFB5E6, SCNVector3(5, 2, -1))
        addLight(380, 0xA9C8FF, SCNVector3(-5, 1.5, 0.5))

        let lens = SCNCamera()
        lens.fieldOfView = 21
        camera.camera = lens
        camera.position = SCNVector3(0, 5.1, 9.2)
        camera.look(at: SCNVector3(0, 1.08, 0))
        scene.rootNode.addChildNode(camera)
    }

    private func addLight(_ intensity: CGFloat, _ color: Int, _ position: SCNVector3, castsShadow: Bool = false) {
        let light = SCNLight()
        light.type = .directional
        light.intensity = intensity
        light.color = Self.color(color)
        if castsShadow {
            light.castsShadow = true
            light.shadowMapSize = CGSize(width: 1024, height: 1024)
            light.shadowRadius = 6
            light.shadowSampleCount = 16
            light.shadowColor = UIColor(white: 0, alpha: 0.35)
            light.orthographicScale = 4
        }
        let node = SCNNode()
        node.light = light
        node.position = position
        node.look(at: SCNVector3(0, 0.7, 0))
        scene.rootNode.addChildNode(node)
    }

    /// What the glossy parts reflect: a pale room, blue on the left, pink on the right.
    private static let studio: UIImage = {
        let size = CGSize(width: 512, height: 256)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let room = [0xFFFFFF, 0xD9DEFF, 0x8E86B8].map { color($0).cgColor } as CFArray
            if let gradient = CGGradient(colorsSpace: space, colors: room, locations: [0, 0.5, 1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            let lamps: [(CGPoint, CGFloat, Int)] = [(CGPoint(x: 150, y: 86), 80, 0xBFD6FF),
                                                    (CGPoint(x: 330, y: 81), 80, 0xFFC9EC),
                                                    (CGPoint(x: 240, y: 36), 70, 0xFFFFFF)]
            for (center, radius, hex) in lamps {
                let colors = [color(hex).cgColor, color(hex).withAlphaComponent(0).cgColor] as CFArray
                guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else { continue }
                cg.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                      endCenter: center, endRadius: radius, options: [])
            }
        }
    }()
}

// MARK: - Shapes

private extension KeyCharacterScene {

    static func color(_ hex: Int) -> UIColor {
        UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    static func material(_ hex: Int, roughness: CGFloat = 0.38, coat: CGFloat = 0.5) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color(hex)
        material.roughness.contents = roughness
        material.metalness.contents = 0.0
        material.clearCoat.contents = coat
        material.clearCoatRoughness.contents = 0.18
        return material
    }

    static func node(_ geometry: SCNGeometry, _ material: SCNMaterial) -> SCNNode {
        geometry.materials = [material]
        return SCNNode(geometry: geometry)
    }

    static func ball(_ radius: CGFloat, _ material: SCNMaterial, scale: SCNVector3) -> SCNNode {
        let sphere = SCNSphere(radius: radius)
        sphere.segmentCount = 48
        let ball = node(sphere, material)
        ball.scale = scale
        return ball
    }

    /// A round-ended line lying flat on the cap (x, z).
    static func stroke(from a: SIMD2<Float>, to b: SIMD2<Float>, _ material: SCNMaterial) -> SCNNode {
        let radius: Float = 0.1
        let delta = b - a
        let length = (delta.x * delta.x + delta.y * delta.y).squareRoot()
        let capsule = node(SCNCapsule(capRadius: CGFloat(radius), height: CGFloat(length + 2 * radius)), material)
        capsule.eulerAngles.x = .pi / 2
        let stroke = SCNNode()
        stroke.addChildNode(capsule)
        stroke.position = SCNVector3((a.x + b.x) / 2, 0, (a.y + b.y) / 2)
        stroke.eulerAngles.y = atan2(delta.x, delta.y)
        stroke.scale = SCNVector3(1, 0.5, 1)
        return stroke
    }

    /// Part of a circle, drawn with small balls. Angles are in half turns.
    static func arc(radius: Float, thickness: CGFloat, from: Float, to: Float, _ material: SCNMaterial) -> SCNNode {
        let arc = SCNNode()
        let count = 40
        let sphere = SCNSphere(radius: thickness)
        sphere.segmentCount = 16
        sphere.materials = [material]
        for index in 0...count {
            let angle = (from + (to - from) * Float(index) / Float(count)) * .pi
            let dot = SCNNode(geometry: sphere)
            dot.position = SCNVector3(radius * cos(angle), radius * sin(angle), 0)
            arc.addChildNode(dot)
        }
        // One shape instead of 41.
        return arc.flattenedClone()
    }

    /// Side view of a keycap: (height, half width) from the bottom up, with rounded edges.
    static func profile(from bottom: Float, to top: Float, halfWidth: Float, topHalfWidth: Float,
                        bottomRadius: Float, topRadius: Float) -> [SIMD2<Float>] {
        func width(_ y: Float) -> Float { halfWidth + (topHalfWidth - halfWidth) * (y - bottom) / (top - bottom) }
        var points: [SIMD2<Float>] = []
        for step in 0...10 {
            let angle = Float(step) / 10 * .pi / 2
            let y = bottom + bottomRadius * (1 - cos(angle))
            points.append([y, width(y) - bottomRadius * (1 - sin(angle))])
        }
        for step in 0...14 {
            let y = bottom + bottomRadius + (top - topRadius - bottom - bottomRadius) * Float(step) / 14
            points.append([y, width(y)])
        }
        for step in 0...12 {
            let angle = Float(step) / 12 * .pi / 2
            let y = top - topRadius * (1 - sin(angle))
            points.append([y, width(y) - topRadius * (1 - cos(angle))])
        }
        return points
    }

    /// A rounded square slab made of rings, closed on top (with a slight dish).
    static func slab(_ profile: [SIMD2<Float>], dish: Float = 0) -> SCNGeometry {
        let segments = 112
        let roundness: Float = 2 / 4.6
        var rings = profile
        if let last = profile.last {
            for step in 1...8 {
                let scale = 1 - Float(step) / 8
                rings.append([last.x - dish * (1 - scale * scale), max(last.y * scale, 0.001)])
            }
        }
        var points: [SIMD3<Float>] = []
        for ring in rings {
            for index in 0..<segments {
                let angle = Float(index) / Float(segments) * 2 * .pi
                let c = cos(angle), s = sin(angle)
                let x = ring.y * (c < 0 ? -1 : 1) * pow(abs(c), roundness)
                let z = ring.y * (s < 0 ? -1 : 1) * pow(abs(s), roundness)
                points.append([x, ring.x, z])
            }
        }
        var indices: [Int32] = []
        for ring in 0..<(rings.count - 1) {
            for index in 0..<segments {
                let a = Int32(ring * segments + index), b = Int32(ring * segments + (index + 1) % segments)
                let c = a + Int32(segments), d = b + Int32(segments)
                indices += [a, c, b, b, c, d]
            }
        }
        var normals = [SIMD3<Float>](repeating: .zero, count: points.count)
        for start in stride(from: 0, to: indices.count, by: 3) {
            let (a, b, c) = (Int(indices[start]), Int(indices[start + 1]), Int(indices[start + 2]))
            let normal = cross(points[b] - points[a], points[c] - points[a])
            normals[a] += normal
            normals[b] += normal
            normals[c] += normal
        }
        return SCNGeometry(
            sources: [SCNGeometrySource(vertices: points.map { SCNVector3($0) }),
                      SCNGeometrySource(normals: normals.map { SCNVector3(length($0) > 0 ? normalize($0) : [0, 1, 0]) })],
            elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    }
}
