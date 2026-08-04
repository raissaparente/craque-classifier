//
//  FootballPlayerClassificationService.swift
//  CrassificadorCraques
//
//  Created by Raissa Parente on 23/07/26.
//
// Carrega o modelo Core ML, analisa a foto com Vision e decide qual jogador foi reconhecido.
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
    
    
    init(confidenceThreshold: Double = 0.0) { //estabeleça um threshold de confiança
        self.confidenceThreshold = confidenceThreshold
    }
    
    func classify(_ image: CapturedImage) async throws -> ClassificationResult {
        // Junte tudo no fluxo completo. Essa função será usada no lado de UI pra passar uma imagem e receber um resultado de classificação.
        
        return ClassificationResult(player: .cr7, confidence: 0.0) //Resultado mock, substitua pelo resultado real
    }
    
    // MARK: 1 — Carregar o modelo
    // Ache o arquivo do modelo dentro do app e carregue com MLModel.
    
    // MARK: 2 — Adaptar Core ML para Vision
    // Envolva o MLModel em um wrapper para o Vision conseguir usar.
    
    // MARK: 3 — Criar a requisição
    // Crie um Request do Vision com o modelo adaptado.
    
    // MARK: 4 — Executar a requisição com a imagem
    // Use um handler que recebe a imagem e execute a requisição.
    
    // MARK: 5 — Interpretar as observações
    // Pegue os resultados, escolha o de maior confiança e monte o resultado usando o meu tipo ClassificationResult lá em cima.
    
}
