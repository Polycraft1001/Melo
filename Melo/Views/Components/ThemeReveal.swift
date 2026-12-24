import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Change of theme: a picture of the old one is kept on top, with a hole growing from the finger.
@MainActor
enum ThemeReveal {
    /// Older touches did not cause the change (automatic theme, link).
    private static let touchLifetime: TimeInterval = 1
    private static let duration: CFTimeInterval = 0.55

    private static weak var window: UIWindow?
    private static weak var overlay: UIView?
    private static var lastTouch: (point: CGPoint, date: Date)?

    /// Called once the window exists.
    static func install() {
        guard window == nil else { return }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let main = windows.first(where: \.isKeyWindow) ?? windows.first else { return }
        let recorder = TouchRecorder(target: nil, action: nil)
        recorder.cancelsTouchesInView = false
        recorder.delaysTouchesEnded = false
        main.addGestureRecognizer(recorder)
        window = main
    }

    fileprivate static func touched(at point: CGPoint) {
        lastTouch = (point, .now)
    }

    /// To call just before the colors change. Does nothing without a recent touch.
    static func play() {
        guard !UIAccessibility.isReduceMotionEnabled, let window,
              let touch = lastTouch, Date.now.timeIntervalSince(touch.date) < touchLifetime,
              let picture = window.snapshotView(afterScreenUpdates: false) else { return }
        overlay?.removeFromSuperview()
        overlay = picture
        picture.frame = window.bounds
        picture.isUserInteractionEnabled = false

        let bounds = window.bounds
        let radius = hypot(max(touch.point.x, bounds.width - touch.point.x),
                           max(touch.point.y, bounds.height - touch.point.y))
        let mask = CAShapeLayer()
        mask.frame = bounds
        mask.fillRule = .evenOdd
        mask.path = hole(in: bounds, at: touch.point, radius: radius)
        picture.layer.mask = mask
        window.addSubview(picture)

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak picture] in picture?.removeFromSuperview() }
        let growth = CABasicAnimation(keyPath: "path")
        growth.fromValue = hole(in: bounds, at: touch.point, radius: 1)
        growth.toValue = mask.path
        growth.duration = duration
        growth.timingFunction = CAMediaTimingFunction(name: .easeIn)
        mask.add(growth, forKey: "growth")
        CATransaction.commit()
    }

    private static func hole(in bounds: CGRect, at point: CGPoint, radius: CGFloat) -> CGPath {
        let path = UIBezierPath(rect: bounds)
        path.append(UIBezierPath(arcCenter: point, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true))
        return path.cgPath
    }
}

/// Notes where the finger lands, then gives up: it never takes a touch from the app.
private final class TouchRecorder: UIGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if let touch = touches.first { ThemeReveal.touched(at: touch.location(in: view)) }
        state = .failed
    }
}
