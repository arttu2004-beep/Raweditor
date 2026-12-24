import Foundation

enum DarktableAlgorithms {
    static func exposureWhite(_ exposureEV: Float) -> Float {
        exp2(-exposureEV)
    }

    static func blackAndScale(exposureEV: Float, blackParameter: Float) -> (black: Float, scale: Float) {
        let white = max(exposureWhite(exposureEV), 0.0001)
        let black = blackParameter >= white ? white - 0.01 : blackParameter
        let scale = 1.0 / max(white - black, 0.0001)
        return (black, scale)
    }
}
