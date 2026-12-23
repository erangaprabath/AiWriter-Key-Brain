import SceneKit
import UIKit
import Metal
// film <outdir>: renders each mood as a strip of square frames.
@MainActor func film(_ mood: KeyMood, _ name: String, frames: Int, hop: Double, out: String) {
    let px = 144
    let character = KeyCharacterScene()
    character.camera.camera!.fieldOfView = 18.5
    character.camera.look(at: SCNVector3(0, 1.0, 0))
    let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
    r.scene = character.scene; r.pointOfView = character.camera
    let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = false
    let cols = 8, rows = (frames + cols - 1) / cols
    let sheet = UIGraphicsImageRenderer(size: CGSize(width: px*cols, height: px*rows), format: f).image { _ in
        for i in 0..<frames {
            var p = KeyCharacterPose(mood, at: Double(i) / Double(frames))
            p.height *= hop
            character.apply(p); SCNTransaction.flush()
            let img = r.snapshot(atTime: 0, with: CGSize(width: px*2, height: px*2), antialiasingMode: .multisampling4X)
            img.draw(in: CGRect(x: i % cols * px, y: i / cols * px, width: px, height: px))
        }
    }
    try! sheet.pngData()!.write(to: URL(fileURLWithPath: out + "/kivo." + name + ".png")); print(name, frames)
}
MainActor.assumeIsolated {
    let out = CommandLine.arguments[1]
    film(.work, "work", frames: 24, hop: 1, out: out)
    film(.done, "done", frames: 32, hop: 0.7, out: out)
    film(.oops, "oops", frames: 28, hop: 1, out: out)
}
