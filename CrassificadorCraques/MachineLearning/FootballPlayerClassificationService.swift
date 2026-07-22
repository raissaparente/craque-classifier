//
// Este e o principal arquivo didatico do workshop. Ele deixa visivel toda a
// sequencia Core ML -> Vision -> resultado de dominio. Evite esconder estas
// etapas em abstracoes genericas: elas sao o conteudo central da aula.
//

import CoreML
import Foundation
import Vision

/// Carrega o modelo e classifica uma imagem somente quando solicitado pela tela.
final class FootballPlayerClassificationService: @unchecked Sendable {
    let confidenceThreshold: Double

    init(confidenceThreshold: Double = 0.65) {
        self.confidenceThreshold = confidenceThreshold
    }

    /// Executa o trabalho pesado fora da Main Actor para nao travar a interface.
    func classify(_ image: CapturedImage) async throws -> ClassificationResult {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    continuation.resume(returning: try self.performClassification(image))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func performClassification(_ image: CapturedImage) throws -> ClassificationResult {
        // MARK: Etapa 1 - carregar o modelo

        // O Xcode transforma .mlmodel em .mlmodelc durante a compilacao.
        // O force unwrap e intencional nesta versao didatica: o modelo e um
        // recurso obrigatorio e uma configuracao incompleta deve falhar cedo.
        let modelURL = Bundle.main.url(
            forResource: "CraqueClassifierModel",
            withExtension: "mlmodelc"
        )!

        let mlModel: MLModel
        do {
            mlModel = try MLModel(contentsOf: modelURL)
        } catch {
            throw ClassificationError.invalidModel(error.localizedDescription)
        }

        // MARK: Etapa 2 - adaptar Core ML para Vision

        // VNCoreMLModel permite que Vision cuide da preparacao da imagem e
        // devolva observacoes de classificacao padronizadas.
        let visionModel: VNCoreMLModel
        do {
            visionModel = try VNCoreMLModel(for: mlModel)
        } catch {
            throw ClassificationError.invalidModel(error.localizedDescription)
        }

        // MARK: Etapa 3 - criar a requisicao

        let request = VNCoreMLRequest(model: visionModel)

        // centerCrop preserva a proporcao e recorta as bordas. E uma escolha
        // apropriada quando um unico jogador ocupa a area central recomendada.
        request.imageCropAndScaleOption = .centerCrop

        // MARK: Etapa 4 - executar Vision com a orientacao correta

        let handler = VNImageRequestHandler(
            cgImage: image.cgImage,
            orientation: image.orientation,
            options: [:]
        )

        do {
            try handler.perform([request])
        } catch {
            throw ClassificationError.visionFailed(error.localizedDescription)
        }

        // MARK: Etapa 5 - ler a melhor previsao

        // Um classificador de imagens usado pelo Vision deve produzir
        // VNClassificationObservation. Outro tipo indica um modelo incompatível.
        guard let rawResults = request.results else {
            throw ClassificationError.emptyResults
        }
        guard let observations = rawResults as? [VNClassificationObservation] else {
            throw ClassificationError.unexpectedResultType
        }

        return try Self.interpret(
            observations.map { ($0.identifier, $0.confidence) }
        )
    }

    /// Separar apenas a interpretacao deixa os casos de erro testaveis sem um modelo real.
    static func interpret(_ predictions: [(identifier: String, confidence: Float)]) throws -> ClassificationResult {
        guard let best = predictions.max(by: { $0.confidence < $1.confidence }) else {
            throw ClassificationError.emptyResults
        }

        // A conversao explicita impede que uma label inesperada seja tratada como
        // um dos quatro jogadores silenciosamente.
        guard let player = FootballPlayer(rawValue: best.identifier) else {
            throw ClassificationError.unsupportedIdentifier(best.identifier)
        }

        return ClassificationResult(player: player, confidence: Double(best.confidence))
    }
}
