import SwiftUI
import UIKit

/// Call confetti.burst(at: point) with a point in screen (global) coordinates.
@MainActor
final class Confetti: ObservableObject {
    fileprivate weak var view: ConfettiView?

    func burst(at point: CGPoint) {
        view?.burst(at: point)
    }
}

struct ConfettiLayer: UIViewRepresentable {
    let confetti: Confetti

    func makeUIView(context: Context) -> ConfettiView {
        let view = ConfettiView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        confetti.view = view
        return view
    }

    func updateUIView(_ uiView: ConfettiView, context: Context) {
        confetti.view = uiView
    }
}

final class ConfettiView: UIView {
    private static let colors: [UIColor] = [
        .systemRed, .systemOrange, .systemYellow, .systemGreen,
        .systemTeal, .systemBlue, .systemPurple, .systemPink,
    ]

    private static let strip: CGImage? = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 7)).image { ctx in
        UIColor.white.setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: 12, height: 7))
    }.cgImage

    private static let dot: CGImage? = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { ctx in
        UIColor.white.setFill()
        ctx.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
    }.cgImage

    func burst(at point: CGPoint) {
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = point
        emitter.emitterShape = .point
        emitter.emitterSize = .zero

        var cells: [CAEmitterCell] = []
        for color in Self.colors {
            for image in [Self.strip, Self.dot] {
                let cell = CAEmitterCell()
                cell.contents = image
                cell.color = color.cgColor
                cell.birthRate = 60
                cell.lifetime = 2.4
                cell.velocity = 430
                cell.velocityRange = 190
                cell.emissionLongitude = -.pi / 2
                cell.emissionRange = .pi * 0.45
                cell.yAcceleration = 900
                cell.spin = 3
                cell.spinRange = 10
                cell.scale = 0.9
                cell.scaleRange = 0.4
                cell.alphaSpeed = -0.4
                cells.append(cell)
            }
        }
        emitter.emitterCells = cells
        emitter.beginTime = CACurrentMediaTime()
        layer.addSublayer(emitter)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { emitter.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { emitter.removeFromSuperlayer() }
    }
}
