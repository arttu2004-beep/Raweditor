import Foundation
import Photos
import PhotosUI
import CoreImage
import CoreGraphics
import UIKit

struct LoadedImage {
    let image: CIImage
    let uiImage: UIImage
}

enum ImageLoaderError: LocalizedError {
    case noAsset
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .noAsset:
            return "Valittua kuvaa ei voitu avata."
        case .decodingFailed:
            return "Kuvaa ei voitu lukea. RAW-tuki riippuu iPhonen Core Image -tuestä."
        }
    }
}

enum ImageLoader {
    static func load(from item: PhotosPickerItem) async throws -> LoadedImage {
        guard let asset = try await item.loadTransferable(type: PHAsset.self) else {
            throw ImageLoaderError.noAsset
        }
        return try await load(asset: asset)
    }

    static func load(asset: PHAsset) async throws -> LoadedImage {
        let resource = PHAssetResource.assetResources(for: asset).first
        let data = try? await requestOriginalData(for: asset)
        if let data, let image = decode(data: data, filename: resource?.originalFilename) {
            return try loaded(image)
        }
        if let data, let uiImage = UIImage(data: data), let image = CIImage(image: uiImage) {
            return LoadedImage(image: image, uiImage: uiImage)
        }
        let preview = try await requestPreview(for: asset)
        guard let image = CIImage(image: preview) else {
            throw ImageLoaderError.decodingFailed
        }
        return LoadedImage(image: image, uiImage: preview)
    }

    private static func loaded(_ image: CIImage) throws -> LoadedImage {
        let context = CIContext(options: [.useSoftwareRenderer: true])
        let uiImage = try ImageProcessor.render(image, context: context, maxDimension: 2048)
        return LoadedImage(image: image, uiImage: uiImage)
    }

    private static func decode(data: Data, filename: String?) -> CIImage? {
        if let image = CIImage(data: data) {
            return image
        }
        let options: [CFString: Any] = [kCGImageSourceTypeFileExtensionHint: filename?.pathExtension ?? ""]
        guard let source = CGImageSourceCreateWithData(data as CFData, options as CFDictionary),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }
        return CIImage(cgImage: cgImage)
    }

    private static func requestOriginalData(for asset: PHAsset) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.version = .original
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
                if let data {
                    continuation.resume(returning: data)
                } else if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(throwing: ImageLoaderError.decodingFailed)
                }
            }
        }
    }

    private static func requestPreview(for asset: PHAsset) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .aspectFit,
                options: options
            ) { image, info in
                let degraded = info?[PHImageResultIsDegradedKey] as? Bool ?? false
                if degraded { return }
                if let image {
                    continuation.resume(returning: image)
                } else if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(throwing: ImageLoaderError.decodingFailed)
                }
            }
        }
    }
}
