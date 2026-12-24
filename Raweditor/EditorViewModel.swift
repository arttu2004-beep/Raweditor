import Foundation
import SwiftUI
import Photos
import PhotosUI
import CoreImage
import UIKit

@MainActor
final class EditorViewModel: ObservableObject {
    @Published var sourceImage: CIImage?
    @Published var processedImage: CIImage?
    @Published var originalUIImage: UIImage?
    @Published var processedUIImage: UIImage?
    @Published var settings = AdjustmentSettings()
    @Published var isProcessing = false
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private var generation = 0

    func load(selection: PhotosUI.PhotosPickerItem) async {
        do {
            let loaded = try await ImageLoader.load(from: selection)
            settings = AdjustmentSettings()
            sourceImage = loaded.image
            processedImage = loaded.image
            originalUIImage = loaded.uiImage
            processedUIImage = loaded.uiImage
            statusMessage = nil
            scheduleProcessing()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reset() {
        settings = AdjustmentSettings()
        scheduleProcessing()
    }

    func settingsDidChange() {
        scheduleProcessing()
    }

    func saveToPhotos() async {
        guard let processedImage else {
            errorMessage = "Valitse ensin kuva."
            return
        }
        do {
            let status = await requestAddOnlyAuthorization()
            guard status == .authorized || status == .limited else {
                errorMessage = "Kuvakirjaston käyttöoikeus tarvitaan tallentamiseen."
                return
            }
            let context = CIContext(options: [.useSoftwareRenderer: false])
            let image = try ImageProcessor.render(processedImage, context: context, maxDimension: 6000)
            try await PHPhotoLibrary.shared().performChanges {
                _ = PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            statusMessage = "Kuva tallennettu Kuvien-sovellukseen."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func requestAddOnlyAuthorization() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func scheduleProcessing() {
        generation += 1
        let currentGeneration = generation
        guard let sourceImage else {
            processedImage = nil
            processedUIImage = nil
            isProcessing = false
            return
        }
        let currentSettings = settings
        isProcessing = true
        Task.detached(priority: .userInitiated) { [weak self] in
            let context = CIContext(options: [.useSoftwareRenderer: false])
            let output = ImageProcessor.process(sourceImage, settings: currentSettings)
            let displayImage = try? ImageProcessor.render(output, context: context, maxDimension: 2048)
            await MainActor.run {
                guard let self, self.generation == currentGeneration else { return }
                self.processedImage = output
                self.processedUIImage = displayImage ?? UIImage(ciImage: output)
                self.isProcessing = false
            }
        }
    }
}
