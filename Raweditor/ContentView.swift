import SwiftUI
import PhotosUI

struct ContentView: View {
    @StateObject private var viewModel = EditorViewModel()
    @State private var selection: PhotosUI.PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.sourceImage == nil {
                    VStack(spacing: 16) {
                        Image(systemName: "camera.filters")
                            .font(.system(size: 54))
                            .foregroundStyle(.secondary)
                        Text("Avaa raakakuva aloittaaksesi")
                            .font(.title2)
                            .multilineTextAlignment(.center)
                        PhotosPicker(selection: $selection, matching: .images) {
                            Label("Valitse kuva", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.horizontal)
                    }
                    .padding()
                } else {
                    EditorView(viewModel: viewModel)
                }
            }
            .navigationTitle("Raweditor")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $selection, matching: .images) {
                        Image(systemName: "photo.on.rectangle")
                            .accessibilityLabel("Avaa kuva")
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if let message = viewModel.statusMessage {
                    Text(message)
                        .padding()
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding()
                }
            }
            .alert("Virhe", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .onChange(of: selection) { _, newValue in
            guard let newValue else { return }
            Task { await viewModel.load(selection: newValue) }
        }
    }
}
