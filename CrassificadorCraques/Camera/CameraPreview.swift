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

/// Trocar a classe do layer e o suficiente para o preview acompanhar o tamanho
/// da view automaticamente. O app e travado em retrato, entao nao ha rotacao
/// extra para tratar aqui.
final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}
