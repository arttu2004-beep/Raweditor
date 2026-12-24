import SwiftUI
import Foundation

struct EditorView: View {
    @ObservedObject var viewModel: EditorViewModel
    @State private var showingOriginal = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                Group {
                    if showingOriginal, let image = viewModel.originalUIImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    } else if let image = viewModel.processedUIImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    } else {
                        ProgressView()
                    }
                }
                .padding()
                if viewModel.isProcessing {
                    ProgressView()
                        .padding()
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding()
                }
                Button(showingOriginal ? "Muokattu" : "Vertaa") {
                    showingOriginal.toggle()
                }
                .buttonStyle(.bordered)
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            AdjustmentPanel(viewModel: viewModel)
        }
    }
}

private struct AdjustmentPanel: View {
    @ObservedObject var viewModel: EditorViewModel

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button("Nollaa") {
                    viewModel.reset()
                }
                Spacer()
                Button("Tallenna") {
                    Task { await viewModel.saveToPhotos() }
                }
                .buttonStyle(.borderedProminent)
            }
            ScrollView {
                VStack(spacing: 12) {
                    SliderRow(title: "Valotus (EV)", value: binding(\.exposure), range: -4...4, step: 0.1)
                    SliderRow(title: "Musta piste", value: binding(\.blackLevel), range: -0.05...0.05, step: 0.001)
                    SliderRow(title: "Lämpötila (K)", value: binding(\.temperature), range: 3000...10000, step: 50)
                    SliderRow(title: "Sävy", value: binding(\.tint), range: -150...150, step: 1)
                    SliderRow(title: "Kontrasti", value: binding(\.contrast), range: 0.5...2, step: 0.05)
                    SliderRow(title: "Värit", value: binding(\.saturation), range: 0...2, step: 0.05)
                    SliderRow(title: "Terävöitys", value: binding(\.sharpness), range: 0...2, step: 0.05)
                    SliderRow(title: "Kierto", value: binding(\.rotation), range: 0...360, step: 1)
                }
                .padding()
            }
            .frame(maxHeight: 280)
        }
        .background(.ultraThinMaterial)
    }

    private func binding(_ keyPath: WritableKeyPath<AdjustmentSettings, Float>) -> Binding<Float> {
        Binding(
            get: { viewModel.settings[keyPath: keyPath] },
            set: {
                viewModel.settings[keyPath: keyPath] = $0
                viewModel.settingsDidChange()
            }
        )
    }
}

private struct SliderRow: View {
    let title: String
    let value: Binding<Float>
    let range: ClosedRange<Float>
    let step: Float

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: step)
        }
    }
}
