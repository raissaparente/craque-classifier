//
//  FootballPlayer.swift
//  CrassificadorCraques
//
//  Created by Raissa Parente on 23/07/26.
//
// Define os 4 jogadores que o modelo reconhece e seus nomes para exibir na tela.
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
