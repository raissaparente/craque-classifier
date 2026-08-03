//
// Este arquivo mantem a tela, seu estado e seu view model juntos de proposito.
// Assim, os estudantes acompanham em um unico lugar o caminho entre o toque no
// botao, a chamada dos servicos e a atualizacao da interface. Camera e Vision
// continuam separados porque sao responsabilidades tecnicas diferentes.
//

import AVFoundation
import SwiftUI

// MARK: - Estados apresentados pela tela
enum ClassificationState: Equatable {
    case idle
    case analyzing
    case result(ClassificationResult)
    case unknown(bestMatch: FootballPlayer?, confidence: Double?)
    case failure(String)

    static func decision(for result: ClassificationResult, threshold: Double) -> Self {
        if result.confidence >= threshold {
            .result(result)
        } else {
            .unknown(bestMatch: result.player, confidence: result.confidence)
        }
    }
}

// MARK: - View model
@MainActor
@Observable
class PlayerClassifierViewModel {
    private(set) var state: ClassificationState = .idle
    private(set) var cameraStatus: CameraService.Status = .preparing

    let cameraService = CameraService()
    private let classificationService = FootballPlayerClassificationService()

    var isAnalyzing: Bool { state == .analyzing }

    var canUseCamera: Bool {
        cameraStatus == .ready && !isAnalyzing
    }

    func prepareCamera() async {
        await cameraService.prepare()
        cameraStatus = cameraService.status
    }

    /// O guard e a desabilitacao do botao impedem duas inferencias simultaneas.
    func captureAndClassify() async {
        guard !isAnalyzing else { return }
        state = .analyzing
        do {
            let image = try await cameraService.capturePhoto()
            let result = try await classificationService.classify(image)
            state = .decision(
                for: result,
                threshold: classificationService.confidenceThreshold
            )
        } catch {
            state = .failure(error.localizedDescription)
        }
    }

    func tryAgain() {
        state = .idle
    }
}

// MARK: - Tela principal
struct PlayerClassifierView: View {
    @State private var viewModel = PlayerClassifierViewModel()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.025, green: 0.12, blue: 0.09), Color(red: 0.03, green: 0.24, blue: 0.15)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    cameraCard
                    actionArea
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(.white)
        .task { await viewModel.prepareCamera() }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Label("Quem é o Jogador?", systemImage: "soccerball")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Aponte a câmera para uma foto. O modelo reconhece quatro jogadores de futebol.")
                .font(.body)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)
        }
    }

    private var cameraCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(.black.opacity(0.45))

            switch viewModel.cameraStatus {
            case .ready:
                CameraPreview(session: viewModel.cameraService.session)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            case .preparing:
                cameraPlaceholder(icon: "camera", message: "Preparando a câmera…")
            case .failed(let message):
                cameraPlaceholder(icon: "camera.fill", message: message)
            }

            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.75),
                        style: StrokeStyle(lineWidth: 2,
                                           dash: [10, 7])
                )
                .padding(34)
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24)
        .stroke(.white.opacity(0.18)))
    }

    private func cameraPlaceholder(icon: String, message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 36))
            Text(message)
                .font(.callout)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 48)
        }
        .foregroundStyle(.white.opacity(0.85))
    }

    @ViewBuilder
    private var actionArea: some View {
        switch viewModel.state {
        case .idle:
            inputButtons
        case .analyzing:
            VStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                    .controlSize(.large)
                Text("Analisando imagem…")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(24)

        case .result(let result):
            ResultCard(
                title: result.player.displayName,
                message: "O modelo prevê que este é o jogador mais provável.",
                confidence: result.confidence,
                accent: .mint,
                onTryAgain: viewModel.tryAgain
            )
        case .unknown(let player, let confidence):
            ResultCard(
                title: "Não tenho certeza",
                message: player.map { "A correspondência mais próxima foi \($0.displayName)." } ?? "Nenhuma correspondência confiável foi encontrada.",
                confidence: confidence,
                accent: .yellow,
                onTryAgain: viewModel.tryAgain
            )
        case .failure(let message):
            ResultCard(
                title: "Tente novamente",
                message: message,
                confidence: nil,
                accent: .orange,
                onTryAgain: viewModel.tryAgain
            )
        }
    }

    private var inputButtons: some View {
        Button {
            Task { await viewModel.captureAndClassify() }
        } label: {
            Label("Reconhecer Jogador", systemImage: "viewfinder")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.borderedProminent)
        .tint(.white)
        .foregroundStyle(Color(red: 0.02, green: 0.24, blue: 0.14))
        .disabled(!viewModel.canUseCamera)
    }
}

// MARK: - Componentes
private struct ResultCard: View {
    let title: String
    let message: String
    let confidence: Double?
    let accent: Color
    let onTryAgain: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.78))
            if let confidence {
                Text(confidence, format: .percent.precision(.fractionLength(1)))
                    .font(.title3.monospacedDigit().bold())
            }
            Button("Tentar Novamente", action: onTryAgain)
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .foregroundStyle(.black)
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(.white.opacity(0.11), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
        .stroke(accent.opacity(0.45)))
    }
}
