//
// Este e o principal arquivo didatico do workshop. Ele deixa visivel toda a
// sequencia Core ML -> Vision -> resultado de dominio. Evite esconder estas
// etapas em abstracoes genericas: elas sao o conteudo central da aula.
//

import CoreML
import Foundation
import Vision

enum ClassificationError: Error {
    case message(String)
}

struct ClassificationResult: Equatable {
    let player: FootballPlayer
    let confidence: Double
}

class FootballPlayerClassificationService {
    let confidenceThreshold: Double

    init(confidenceThreshold: Double = 0.85) {
        self.confidenceThreshold = confidenceThreshold
    }

    /// Ponto de entrada
    func classify(_ image: CapturedImage) async throws -> ClassificationResult {
        let mlModel = try loadModel()
        let visionModel = try adaptModelToVision(mlModel)
        let request = makeClassificationRequest(using: visionModel)
        let observations = try performRequest(request, on: image)
        return try interpret(observations)
    }

    // MARK: 1 — Carregar o modelo
    private func loadModel() throws -> MLModel {
        guard let modelURL = Bundle.main.url(
            forResource: "CraqueClassifierModel",
            withExtension: "mlmodelc"
        ) else {
            throw ClassificationError.message("The model file could not be found in the bundle.")
        }
        do {
            return try MLModel(contentsOf: modelURL)
        } catch {
            throw ClassificationError.message("The model could not be loaded: \(error.localizedDescription)")
        }
    }

    // MARK: 2 — Adaptar Core ML para Vision
    private func adaptModelToVision(_ mlModel: MLModel) throws -> VNCoreMLModel {
        do {
            return try VNCoreMLModel(for: mlModel)
        } catch {
            throw ClassificationError.message("The model could not be adapted for Vision: \(error.localizedDescription)")
        }
    }

    // MARK: 3 — Criar a requisição
    private func makeClassificationRequest(using visionModel: VNCoreMLModel) -> VNCoreMLRequest {
        let request = VNCoreMLRequest(model: visionModel)
        request.imageCropAndScaleOption = .centerCrop
        return request
    }

    // MARK: 4 — Executar a requisição com a imagem
    private func performRequest(
        _ request: VNCoreMLRequest,
        on image: CapturedImage
    ) throws -> [VNClassificationObservation] {
        let handler = VNImageRequestHandler(
            cgImage: image.cgImage,
            orientation: image.orientation,
            options: [:]
        )
        do {
            try handler.perform([request])
        } catch {
            throw ClassificationError.message("The image could not be analyzed: \(error.localizedDescription)")
        }
        
        

        guard let rawResults = request.results else {
            throw ClassificationError.message("The model did not return any results.")
        }
        guard let observations = rawResults as? [VNClassificationObservation] else {
            throw ClassificationError.message("The model returned an unexpected result type. Confirm that it is an image classifier.")
        }
                        
        return observations
        
    }

    // MARK: Etapa 5 — Interpretar as observações
    private func interpret(_ observations: [VNClassificationObservation]) throws -> ClassificationResult {
        let predictions = observations.map {
            (identifier: $0.identifier, confidence: $0.confidence)
        }
        
        
        return try Self.interpret(predictions)
    }

    
    //renomear
    /// Método estático reutilizável, também usado nos testes.
    static func interpret(
        _ predictions: [(identifier: String, confidence: Float)]
    ) throws -> ClassificationResult {
        
        
        guard let best = predictions.max(by: { $0.confidence < $1.confidence }) else {
            throw ClassificationError.message("The model did not return a prediction. Please try another image.")
        }
        guard let player = FootballPlayer(rawValue: best.identifier) else {
            throw ClassificationError.message("The model returned an unsupported label “\(best.identifier)”. Check the model class names.")
        }
        
        return ClassificationResult(player: player, confidence: Double(best.confidence))
                
    }
}
