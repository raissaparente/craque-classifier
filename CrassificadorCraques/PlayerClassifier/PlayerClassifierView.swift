//
// Este arquivo mantem a tela, seu estado e seu view model juntos de proposito.
// Assim, os estudantes acompanham em um unico lugar o caminho entre o toque no
// botao, a chamada dos servicos e a atualizacao da interface. Camera e Vision
// continuam separados porque sao responsabilidades tecnicas diferentes.
//

import AVFoundation
import Combine
import SwiftUI

// MARK: - Estados apresentados pela tela

/// Um enum evita combinacoes impossiveis, como carregamento e resultado ao mesmo tempo.
enum ClassificationState: Equatable {
    case idle
    case analyzing
    case result(ClassificationResult)
    case unknown(bestMatch: FootballPlayer?, confidence: Double?)
    case failure(String)

    /// Esta funcao torna explicito que a incerteza pertence ao app, nao ao modelo.
    static func decision(for result: ClassificationResult, threshold: Double) -> Self {
        if result.confidence >= threshold {
            .result(result)
        } else {
            .unknown(bestMatch: result.player, confidence: result.confidence)
        }
    }
}

// MARK: - View model

/// Coordena camera e classificador; nao desenha nenhum elemento visual.
@MainActor
final class PlayerClassifierViewModel: ObservableObject {
    @Published private(set) var state: ClassificationState
    @Published private(set) var cameraStatus: CameraService.Status

    let cameraService: CameraService

    private let classificationService: FootballPlayerClassificationService
    private var subscriptions = Set<AnyCancellable>()

    init() {
        let cameraService = CameraService()
        self.cameraService = cameraService
        self.classificationService = FootballPlayerClassificationService()
        self.state = .idle
        self.cameraStatus = cameraService.status

        // O servico publica apenas o estado da camera. O view model converte essa
        // mudanca em uma atualizacao observavel pela tela.
        cameraService.$status
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.cameraStatus = $0 }
            .store(in: &subscriptions)
    }

    var isAnalyzing: Bool { state == .analyzing }

    var canUseCamera: Bool {
        cameraStatus == .ready && !isAnalyzing
    }

    func prepareCamera() async {
        await cameraService.prepare()
    }

    func sceneBecameActive() {
        cameraService.start()
    }

    func sceneBecameInactive() {
        cameraService.stop()
    }

    /// O guard e a desabilitacao do botao impedem duas inferencias simultaneas.
    func recognizeCameraFrame() async {
        guard !isAnalyzing else { return }
        do {
            let image = try cameraService.currentImage()
            await classify(image)
        } catch {
            show(error)
        }
    }

    private func classify(_ image: CapturedImage) async {
        state = .analyzing

        do {
            let result = try await classificationService.classify(image)

            // O modelo sempre escolhe uma classe conhecida. O threshold nao e
            // uma quinta classe: e uma decisao do aplicativo sobre quando hesitar.
            state = .decision(
                for: result,
                threshold: classificationService.confidenceThreshold
            )
        } catch {
            show(error)
        }
    }

    func tryAgain() {
        state = .idle
        cameraService.start()
    }

    private func show(_ error: Error) {
        state = .failure(error.localizedDescription)
    }
}

// MARK: - Tela principal

@MainActor
struct PlayerClassifierView: View {
    @StateObject private var viewModel: PlayerClassifierViewModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        _viewModel = StateObject(wrappedValue: PlayerClassifierViewModel())
    }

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
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: viewModel.sceneBecameActive()
            case .inactive, .background: viewModel.sceneBecameInactive()
            @unknown default: break
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Label("Who's the Player?", systemImage: "soccerball")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Point the camera at a photo. The model recognizes four football players.")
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
            case .preparing, .notPrepared:
                cameraPlaceholder(icon: "camera", message: "Preparing camera…")
            case .unavailable(let message):
                cameraPlaceholder(icon: "camera.fill", message: message)
            }

            // A moldura e apenas uma recomendacao visual; nao faz deteccao ou recorte de rosto.
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.75), style: StrokeStyle(lineWidth: 2, dash: [10, 7]))
                .padding(34)
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.18)))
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
                Text("Analyzing image…")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(24)

        case .result(let result):
            ResultCard(
                title: result.player.displayName,
                message: "The model predicts this is the most likely player.",
                confidence: result.confidence,
                accent: .mint,
                onTryAgain: viewModel.tryAgain
            )
        case .unknown(let player, let confidence):
            ResultCard(
                title: "Not sure",
                message: player.map { "The closest match was \($0.displayName)." } ?? "No reliable match was found.",
                confidence: confidence,
                accent: .yellow,
                onTryAgain: viewModel.tryAgain
            )
        case .failure(let message):
            ResultCard(
                title: "Please try again",
                message: message,
                confidence: nil,
                accent: .orange,
                onTryAgain: viewModel.tryAgain
            )
        }
    }

    private var inputButtons: some View {
        Button {
            Task { await viewModel.recognizeCameraFrame() }
        } label: {
            Label("Recognize Player", systemImage: "viewfinder")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.borderedProminent)
        .tint(.white)
        .foregroundStyle(Color(red: 0.02, green: 0.24, blue: 0.14))
        .disabled(!viewModel.canUseCamera)
    }
}

// MARK: - Componentes visuais locais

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
            Button("Try Again", action: onTryAgain)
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
