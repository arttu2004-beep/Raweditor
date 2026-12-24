import Foundation
import CoreImage
import UIKit

struct AdjustmentSettings: Equatable {
    var exposure: Float = 0
    var blackLevel: Float = 0
    var temperature: Float = 6500
    var tint: Float = 0
    var contrast: Float = 1
    var saturation: Float = 1
    var sharpness: Float = 0
    var rotation: Float = 0
}

enum ImageProcessorError: LocalizedError {
    case renderingFailed

    var errorDescription: String? {
        "Kuvaa ei voitu renderöidä."
    }
}

enum ImageProcessor {
    static func process(_ input: CIImage, settings: AdjustmentSettings) -> CIImage {
        var image = input
        if settings.temperature != 6500 || settings.tint != 0 {
            image = applyTemperatureAndTint(to: image, settings: settings)
        }
        if settings.contrast != 1 || settings.saturation != 1 {
            image = applyColorControls(to: image, settings: settings)
        }
        if settings.exposure != 0 || settings.blackLevel != 0 {
            image = applyDarktableExposure(to: image, settings: settings)
        }
        if settings.sharpness > 0 {
            image = applySharpening(to: image, settings: settings)
        }
        if settings.rotation != 0 {
            image = rotate(image, degrees: settings.rotation)
        }
        return image
    }

    static func render(_ image: CIImage, context: CIContext, maxDimension: CGFloat) throws -> UIImage {
        let extent = image.extent
        guard extent.width.isFinite, extent.height.isFinite, extent.width > 0, extent.height > 0 else {
            throw ImageProcessorError.renderingFailed
        }
        let scale = min(1, maxDimension / max(extent.width, extent.height))
        let scaled = scale == 1 ? image : image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else {
            throw ImageProcessorError.renderingFailed
        }
        return UIImage(cgImage: cgImage)
    }

    private static func applyTemperatureAndTint(to image: CIImage, settings: AdjustmentSettings) -> CIImage {
        guard let filter = CIFilter(name: "CITemperatureAndTint") else { return image }
        filter.setValue(image, forKey: "inputImage")
        filter.setValue(NSNumber(value: settings.temperature), forKey: "inputTemperature")
        filter.setValue(NSNumber(value: settings.tint), forKey: "inputTint")
        return filter.outputImage ?? image
    }

    private static func applyColorControls(to image: CIImage, settings: AdjustmentSettings) -> CIImage {
        guard let filter = CIFilter(name: "CIColorControls") else { return image }
        filter.setValue(image, forKey: "inputImage")
        filter.setValue(NSNumber(value: settings.contrast), forKey: "inputContrast")
        filter.setValue(NSNumber(value: settings.saturation), forKey: "inputSaturation")
        return filter.outputImage ?? image
    }

    private static func applyDarktableExposure(to image: CIImage, settings: AdjustmentSettings) -> CIImage {
        let adjustment = DarktableAlgorithms.blackAndScale(
            exposureEV: settings.exposure,
            blackParameter: settings.blackLevel
        )
        let scale = CGFloat(adjustment.scale)
        let translation = CGFloat(-adjustment.black * adjustment.scale)
        guard let filter = CIFilter(name: "CIColorMatrix") else { return image }
        filter.setValue(image, forKey: "inputImage")
        filter.setValue(CIVector(x: scale, y: 0, z: 0, w: translation), forKey: "inputRVector")
        filter.setValue(CIVector(x: 0, y: scale, z: 0, w: translation), forKey: "inputGVector")
        filter.setValue(CIVector(x: 0, y: 0, z: scale, w: translation), forKey: "inputBVector")
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
        return filter.outputImage ?? image
    }

    private static func applySharpening(to image: CIImage, settings: AdjustmentSettings) -> CIImage {
        guard let filter = CIFilter(name: "CISharpenLuminance") else { return image }
        filter.setValue(image, forKey: "inputImage")
        filter.setValue(NSNumber(value: settings.sharpness), forKey: "inputSharpness")
        return filter.outputImage ?? image
    }

    private static func rotate(_ image: CIImage, degrees: Float) -> CIImage {
        let angle = CGFloat(degrees * .pi / 180)
        let rotated = image.transformed(by: CGAffineTransform(rotationAngle: angle))
        let extent = rotated.extent
        return rotated.transformed(by: CGAffineTransform(translationX: -extent.origin.x, y: -extent.origin.y))
    }
}
