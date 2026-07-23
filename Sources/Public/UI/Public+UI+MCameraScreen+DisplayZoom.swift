//
//  Public+UI+MCameraScreen+DisplayZoom.swift of MijickCamera
//
//  PATCHED (Utiligize): display-zoom helpers for custom camera screens.
//
//  Back cameras are created from virtual devices (triple / dual-wide) whenever the hardware
//  has them, so the raw videoZoomFactor spans all physical lenses: 1.0 is the ultra-wide lens
//  and the wide (1x) lens engages at the first switch-over factor. These helpers translate
//  between raw factors and the "display" factors users expect (0.5x / 1x / 2x ...).
//
//  See https://github.com/Mijick/Camera/issues/117.


import SwiftUI

public extension MCameraScreen {
    /**
     Current zoom factor in display terms, where 1.0 is the wide (default) lens.
     */
    var displayZoomFactor: CGFloat {
        zoomFactor / wideLensZoomFactor
    }

    /**
     Range of available zoom in display terms (e.g. 0.5...5.0 on a device with an ultra-wide lens).
     */
    var displayZoomFactorRange: ClosedRange<CGFloat> {
        guard let device = cameraManager.getCameraInput()?.device else { return 1...1 }
        let wideFactor = device.wideLensZoomFactor
        let upperCap = min(device.maxAvailableVideoZoomFactor, 5 * device.highestOpticalZoomFactor)
        return (device.minAvailableVideoZoomFactor / wideFactor)...(upperCap / wideFactor)
    }

    /**
     Display factors at which a physical lens engages (e.g. [0.5, 1.0, 3.0] on a triple-camera device,
     [0.5, 1.0] on a dual-wide device, [1.0] on a single-lens device). Use these for lens preset buttons.
     */
    var lensDisplayFactors: [CGFloat] {
        guard let device = cameraManager.getCameraInput()?.device else { return [1] }
        let switchOverFactors = device.virtualDeviceSwitchOverVideoZoomFactors.map { CGFloat(truncating: $0) }
        guard let wideFactor = switchOverFactors.first else { return [1] }

        let ultraWide = device.minAvailableVideoZoomFactor / wideFactor
        let lensesFromWide = switchOverFactors.map { $0 / wideFactor }
        return [ultraWide] + lensesFromWide
    }

    /**
     Set the camera zoom in display terms, where 1.0 is the wide (default) lens.
     */
    func setDisplayZoomFactor(_ displayFactor: CGFloat) throws {
        try setZoomFactor(displayFactor * wideLensZoomFactor)
    }
}

private extension MCameraScreen {
    var wideLensZoomFactor: CGFloat {
        cameraManager.getCameraInput()?.device.wideLensZoomFactor ?? 1
    }
}
