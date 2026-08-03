# Who's the Player? — guia do instrutor

Aplicativo didático em SwiftUI que demonstra o caminho completo de um frame da câmera até uma classificação com Create ML, Core ML e Vision. A inferência somente acontece depois de uma ação explícita do usuário.

> Este projeto classifica a imagem inteira entre quatro categorias conhecidas. Ele não detecta rostos, não localiza pessoas e não confirma identidades.

## Requisitos e decisões

- Xcode 16.2 ou mais recente.
- iOS 17.0 ou mais recente.
- Dispositivo físico para testar a câmera.
- Nenhuma biblioteca externa, backend ou conexão de rede.
- App travado em retrato para simplificar o preview da câmera e a orientação enviada ao Vision.
- Captura de foto sob demanda: o botão captura e classifica, sem pipeline de vídeo contínuo.
- Threshold demonstrativo de 65%, configurado em `FootballPlayerClassificationService`.
- `.centerCrop` para preservar a proporção e priorizar o assunto central. Ajuste essa opção se o treinamento do modelo usar outro pré-processamento.

## Estrutura para a aula

- `PlayerClassifierView.swift`: tela, estados e view model no mesmo arquivo.
- `CameraService.swift`: autorização, sessão e captura de foto.
- `CameraPreview.swift`: ponte pequena entre AVFoundation e SwiftUI.
- `FootballPlayer.swift`: labels, nomes, resultado e erros.
- `FootballPlayerClassificationService.swift`: pipeline Core ML/Vision que deve ser o centro da explicação.

Os comentários em PT-BR destacam conceitos e responsabilidades. Eles evitam explicar sintaxe Swift que os participantes já conhecem.

## Checklist inicial

- [ ] Abrir `CrassificadorCraques.xcodeproj`.
- [ ] Selecionar uma equipe de assinatura válida, se necessário.
- [ ] Adicionar o modelo antes de executar uma classificação.
- [ ] Usar um dispositivo físico para testar o fluxo completo.

## Adicionando o modelo Core ML

1. Arraste `FootballPlayerClassifier.mlmodel` para a pasta `Models` do grupo `CrassificadorCraques` no Xcode.
2. Marque **Copy items if needed**.
3. Marque o target **CrassificadorCraques** em **Target Membership**.
4. Selecione o modelo no navegador do Xcode e abra o inspector.
5. Confirme uma entrada do tipo imagem e as saídas de label/probabilidades.
6. Confirme estas classes, respeitando letras minúsculas: `messi`, `cr7`, `haaland`, `yamal`.
7. Compile. O Xcode produzirá `FootballPlayerClassifier.mlmodelc` dentro do app.

O código não usa a classe Swift gerada pelo Xcode. Ele procura o `.mlmodelc` pelo nome no bundle. A busca usa um force unwrap intencional: se o modelo obrigatório não estiver no target, o app encerra ao tentar classificar.

## Fluxo recomendado para a demonstração

1. Mostre o dataset organizado por classes no Create ML.
2. Treine e exporte o modelo.
3. Mostre o model inspector e suas entradas/saídas.
4. Abra `performClassification` e percorra as etapas numeradas.
5. Execute no iPhone e permita a câmera.
6. Aponte para uma foto impressa ou exibida em outro aparelho.
7. Toque em **Reconhecer Jogador** e interprete label e confiança.
8. Repita com outra foto diante da câmera.
9. Mostre uma imagem fora das classes e explique o threshold.

## Testes

No Xcode, execute **Product > Test**. Os testes não dependem de câmera ou modelo e cobrem:

- as quatro labels e seus nomes;
- rejeição de label desconhecida;
- escolha da maior probabilidade;
- observações vazias;
- limite de confiança abaixo, no e acima de 65%;

Checklist manual em aparelho físico:

- [ ] Aceitar, negar e restringir a permissão da câmera.
- [ ] Aguardar o preview antes de reconhecer.
- [ ] Girar o aparelho e confirmar que o app permanece em retrato com o preview correto.
- [ ] Enviar o app ao background e retornar.
- [ ] Tocar rapidamente várias vezes e confirmar uma única análise.
- [ ] Testar cada um dos quatro jogadores.
- [ ] Testar imagem borrada, assunto pequeno, várias pessoas e classe externa.
- [ ] Testar **Tentar Novamente**.
- [ ] Testar VoiceOver e tamanhos grandes de texto.

## Simulador

O simulador normalmente não oferece uma câmera utilizável. Use-o apenas para conferir a tela de câmera indisponível; o fluxo completo requer um dispositivo físico.

## Solução de problemas

### O app encerra ao tocar em “Reconhecer Jogador”

Esse comportamento é intencional quando o modelo obrigatório está ausente. Confira nome do arquivo, opção de cópia e Target Membership. Em **Build Phases > Copy Bundle Resources**, confirme que o modelo pertence ao app.

### Label não suportada

Abra o model inspector e compare as classes com os valores de `FootballPlayer`. Espaços, maiúsculas e grafias diferentes fazem parte da label e não são corrigidos silenciosamente.

### O modelo sempre escolhe alguém

Isso é comportamento esperado de um classificador fechado. O estado “Not sure” é criado pelo aplicativo quando a maior probabilidade fica abaixo de 65%; ele não é uma classe aprendida.

### Preview preto ou sem frame

Teste em dispositivo físico, confirme permissão, aguarde alguns segundos e verifique se outro app está usando a câmera. Confirme também a assinatura e as descrições de privacidade do target.

### Resultado girado ou inconsistente

Valide em um aparelho físico. O serviço converte a orientação atual do aparelho para a orientação esperada pelo Vision.

### Resultado ruim com foto válida

Compare iluminação, roupa, idade, ângulo e fundo com o dataset. Verifique também tamanho de entrada e método de crop usados no treinamento. Confiança alta não prova que a classificação está correta.

## Pontos de captura para os slides

- Tela de câmera com guia e jogadores suportados.
- Estado **Analyzing image…**.
- Card de resultado confiante.
- Card **Low confidence**.
- Model inspector com entrada e classes.
- Blocos “Etapa 1” a “Etapa 5” de `FootballPlayerClassificationService`.
- Decisão de threshold no view model.
- Diagrama verbal: imagem → `CapturedImage` → Vision/Core ML → `ClassificationResult` → estado SwiftUI.

## Falhas mais prováveis

- Modelo sem target membership.
- Nome do recurso diferente de `FootballPlayerClassifier`.
- Labels diferentes das quatro labels esperadas.
- Dataset pequeno ou desequilibrado.
- Pré-processamento do treinamento incompatível com `.centerCrop`.
- Permissão de câmera negada.
- Tentativa de testar câmera apenas no simulador.
- Primeiro frame ainda indisponível.
- Imagem fora das quatro classes produzindo uma classificação aparentemente confiante.

## Histórico de commits sugerido

1. `chore: configure project and teaching structure`
2. `feat: add player domain and Core ML service`
3. `feat: add camera capture and orientation handling`
4. `feat: build camera classifier UI`
5. `test: cover mappings errors and confidence decisions`
6. `docs: add instructor workshop guide`

## Melhorias opcionais, fora desta versão

- Criar a versão parcialmente preenchida para estudantes.
- Localizar a interface.
- Medir duração da inferência e comparar modelos.
- Registrar resultados localmente.
- Avaliar diferentes opções de crop com o mesmo dataset.
- Criar um conjunto fixo de imagens de validação licenciado.
- Adicionar detecção ou recorte somente como exercício separado, deixando claro que é outro problema de visão computacional.
