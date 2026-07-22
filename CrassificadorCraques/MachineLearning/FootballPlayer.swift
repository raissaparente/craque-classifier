//
// Este arquivo reune os pequenos tipos do dominio. Eles traduzem a linguagem do
// modelo (labels e probabilidades) para a linguagem apresentada pela interface.
// Nenhum codigo de Vision, camera ou SwiftUI deve ser colocado aqui.
//

import Foundation

/// Representa exatamente as quatro classes aprendidas pelo modelo Create ML.
enum FootballPlayer: String, CaseIterable, Equatable, Sendable {
    case messi
    case cr7
    case haaland
    case yamal

    /// O modelo devolve labels curtas; a interface precisa de nomes legiveis.
    var displayName: String {
        switch self {
        case .messi: "Lionel Messi"
        case .cr7: "Cristiano Ronaldo"
        case .haaland: "Erling Haaland"
        case .yamal: "Lamine Yamal"
        }
    }
}

/// Resultado simples devolvido pela camada de aprendizado de maquina.
struct ClassificationResult: Equatable, Sendable {
    let player: FootballPlayer
    let confidence: Double
}

/// Erros tecnicos conhecidos, convertidos depois em mensagens amigaveis pela tela.
enum ClassificationError: LocalizedError, Equatable {
    case invalidModel(String)
    case emptyResults
    case unexpectedResultType
    case unsupportedIdentifier(String)
    case visionFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidModel(let details):
            "The model could not be loaded: \(details)"
        case .emptyResults:
            "The model did not return a prediction. Please try another image."
        case .unexpectedResultType:
            "The model returned an unexpected result type. Confirm that it is an image classifier."
        case .unsupportedIdentifier(let identifier):
            "The model returned the unsupported label “\(identifier)”. Check the model class names."
        case .visionFailed(let details):
            "The image could not be analyzed: \(details)"
        }
    }
}
