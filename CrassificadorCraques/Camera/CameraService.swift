//
// Este arquivo concentra todo o acesso ao AVFoundation. Ele pede permissao,
// configura a sessao e guarda o frame mais recente. Nao conhece jogadores,
// Core ML ou estados visuais da tela.
//

import AVFoundation
import CoreImage
import Foundation
import ImageIO
import UIKit

/// Imagem e orientacao viajam juntas para que Vision interprete os pixels corretamente.
struct CapturedImage: @unchecked Sendable {
    let cgImage: CGImage
    let orientation: CGImagePropertyOrientation
}

/// Falhas de camera que a camada de interface pode apresentar de forma amigavel.
enum CameraError: LocalizedError, Equatable {
    case permissionDenied
    case permissionRestricted
    case cameraUnavailable
    case configurationFailed
    case noFrameAvailable

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            "O acesso à câmera está desativado. Ative-o em Ajustes para reconhecer um jogador."
        case .permissionRestricted:
            "O acesso à câmera está restrito neste dispositivo."
        case .cameraUnavailable:
            "Nenhuma câmera está disponível neste dispositivo."
        case .configurationFailed:
            "A câmera não pôde ser preparada. Tente novamente."
        case .noFrameAvailable:
            "A câmera ainda está preparando uma imagem. Aguarde um momento e tente novamente."
        }
    }
}

/// Servico pequeno de camera baseado no frame mais recente do video preview.
final class CameraService: NSObject, ObservableObject, @unchecked Sendable {
    enum Status: Equatable {
        case notPrepared
        case preparing
        case ready
        case unavailable(String)
    }

    let session = AVCaptureSession()
    @Published private(set) var status: Status = .notPrepared

    private let sessionQueue = DispatchQueue(label: "camera.session.queue")
    private let videoQueue = DispatchQueue(label: "camera.video.queue")
    private let frameLock = NSLock()
    private let ciContext = CIContext()
    private let videoOutput = AVCaptureVideoDataOutput()
    private var latestImage: CapturedImage?
    private var isConfigured = false

    /// Interpreta o estado atual de permissao antes de tocar no hardware.
    func prepare() async {
        await MainActor.run { status = .preparing }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            await configureIfNeeded()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                await configureIfNeeded()
            } else {
                publish(.unavailable(CameraError.permissionDenied.localizedDescription))
            }
        case .denied:
            publish(.unavailable(CameraError.permissionDenied.localizedDescription))
        case .restricted:
            publish(.unavailable(CameraError.permissionRestricted.localizedDescription))
        @unknown default:
            publish(.unavailable(CameraError.cameraUnavailable.localizedDescription))
        }
    }

    /// Configurar e iniciar AVCaptureSession pode bloquear; por isso ocorre na fila dedicada.
    private func configureIfNeeded() async {
        await withCheckedContinuation { continuation in
            sessionQueue.async { [weak self] in
                guard let self else {
                    continuation.resume()
                    return
                }

                if !self.isConfigured {
                    guard self.configureSession() else {
                        self.publish(.unavailable(CameraError.configurationFailed.localizedDescription))
                        continuation.resume()
                        return
                    }
                    self.isConfigured = true
                }

                if !self.session.isRunning {
                    self.session.startRunning()
                }
                self.publish(.ready)
                continuation.resume()
            }
        }
    }

    private func configureSession() -> Bool {
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input),
              session.canAddOutput(videoOutput) else {
            publish(.unavailable(CameraError.cameraUnavailable.localizedDescription))
            return false
        }

        session.beginConfiguration()
        session.sessionPreset = .photo
        session.addInput(input)

        // O descarte de frames atrasados mantem apenas uma imagem atual para o botao.
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
        session.addOutput(videoOutput)
        session.commitConfiguration()
        return true
    }

    func start() {
        guard isConfigured else { return }
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    /// Retorna uma copia segura da ultima imagem produzida pelo delegate.
    func currentImage() throws -> CapturedImage {
        frameLock.lock()
        defer { frameLock.unlock() }
        guard let latestImage else { throw CameraError.noFrameAvailable }
        return latestImage
    }

    private func publish(_ newStatus: Status) {
        DispatchQueue.main.async { [weak self] in self?.status = newStatus }
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let cgImage = ciContext.createCGImage(CIImage(cvPixelBuffer: pixelBuffer), from: CIImage(cvPixelBuffer: pixelBuffer).extent) else {
            return
        }

        // O buffer da camera traseira chega na orientacao fisica do sensor.
        // Vision recebe a orientacao atual e corrige a leitura sem recriar pixels.
        let image = CapturedImage(
            cgImage: cgImage,
            orientation: UIDevice.current.orientation.visionOrientationForBackCamera
        )
        frameLock.lock()
        latestImage = image
        frameLock.unlock()
    }
}

private extension UIDeviceOrientation {
    /// Mapeamento para a camera traseira; faceUp/unknown preservam o padrao retrato.
    var visionOrientationForBackCamera: CGImagePropertyOrientation {
        switch self {
        case .portrait: .right
        case .portraitUpsideDown: .left
        case .landscapeLeft: .up
        case .landscapeRight: .down
        default: .right
        }
    }
}
