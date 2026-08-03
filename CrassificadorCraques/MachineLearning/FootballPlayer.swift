//
// Este arquivo reune os pequenos tipos do dominio. Eles traduzem a linguagem do
// modelo (labels e probabilidades) para a linguagem apresentada pela interface.
//

import Foundation

enum FootballPlayer: String, CaseIterable, Equatable, Sendable {
    case messi
    case cr7
    case haaland
    case yamal

    var displayName: String {
        switch self {
        case .messi: "Lionel Messi"
        case .cr7: "Cristiano Ronaldo"
        case .haaland: "Erling Haaland"
        case .yamal: "Lamine Yamal"
        }
    }
}
