import AVKit
import SwiftUI

/// System AirPlay / Bluetooth route picker.
struct AirPlayButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
 let view = AVRoutePickerView()
 view.prioritizesVideoDevices = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: AVRoutePickerView, context: Context) {
 view.tintColor = .secondaryLabel
 view.activeTintColor = UIColor(Color.accentColor)
    }
}
