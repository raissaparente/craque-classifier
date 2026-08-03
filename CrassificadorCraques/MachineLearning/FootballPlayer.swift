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
