//
// SwiftUI nao possui um preview nativo para AVCaptureSession. Este adaptador
// envolve AVCaptureVideoPreviewLayer e nao contem regras de camera ou ML.
//

import AVFoundation
import SwiftUI
import UIKit

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updatePreviewRotation()
    }

    /// A rotacao do preview e visual; a orientacao enviada ao Vision e tratada
    /// separadamente no CameraService porque sao duas saidas diferentes.
    private func updatePreviewRotation() {
        guard let connection = previewLayer.connection,
              connection.isVideoRotationAngleSupported(interfaceRotationAngle) else {
            return
        }
        connection.videoRotationAngle = interfaceRotationAngle
    }

    private var interfaceRotationAngle: CGFloat {
        switch window?.windowScene?.interfaceOrientation {
        case .portrait: 90
        case .portraitUpsideDown: 270
        case .landscapeRight: 180
        default: 0
        }
    }
}
