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
            throw ClassificationError.message("O arquivo do modelo não foi encontrado no bundle.")
        }
        do {
            return try MLModel(contentsOf: modelURL)
        } catch {
            throw ClassificationError.message("O modelo não pôde ser carregado: \(error.localizedDescription)")
        }
    }

    // MARK: 2 — Adaptar Core ML para Vision
    private func adaptModelToVision(_ mlModel: MLModel) throws -> VNCoreMLModel {
        do {
            return try VNCoreMLModel(for: mlModel)
        } catch {
            throw ClassificationError.message("O modelo não pôde ser adaptado para o Vision: \(error.localizedDescription)")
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
            throw ClassificationError.message("A imagem não pôde ser analisada: \(error.localizedDescription)")
        }
        
        guard let rawResults = request.results else {
            throw ClassificationError.message("O modelo não retornou nenhum resultado.")
        }
        guard let observations = rawResults as? [VNClassificationObservation] else {
            throw ClassificationError.message("O modelo retornou um tipo de resultado inesperado. Confirme que ele é um classificador de imagens.")
        }
                        
        return observations
        
    }

    // MARK: Etapa 5 — Interpretar as observações
    private func interpret(_ observations: [VNClassificationObservation]) throws -> ClassificationResult {
        let predictions = observations.map {
            (identifier: $0.identifier, confidence: $0.confidence)
        }
        
        return try Self.interpretPredictions(predictions)
    }


    //Escolher o melhor resultado
    static func interpretPredictions(
        _ predictions: [(identifier: String, confidence: Float)]
    ) throws -> ClassificationResult {
        
        guard let best = predictions.max(by: { $0.confidence < $1.confidence }) else {
            throw ClassificationError.message("O modelo não retornou uma previsão. Tente outra imagem.")
        }
        guard let player = FootballPlayer(rawValue: best.identifier) else {
            throw ClassificationError.message("O modelo retornou um rótulo não suportado “\(best.identifier)”. Verifique os nomes das classes do modelo.")
        }
        
        return ClassificationResult(player: player, confidence: Double(best.confidence))
                
    }
}
