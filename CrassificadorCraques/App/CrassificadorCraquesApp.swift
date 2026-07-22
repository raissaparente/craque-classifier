//
// Este arquivo e o ponto de entrada do aplicativo. Sua unica responsabilidade e
// criar a primeira tela; camera, interface e aprendizado de maquina ficam em
// arquivos proprios para que o fluxo do workshop continue facil de localizar.
//

import SwiftUI

@main
struct CrassificadorCraquesApp: App {
    var body: some Scene {
        WindowGroup {
            PlayerClassifierView()
        }
    }
}
