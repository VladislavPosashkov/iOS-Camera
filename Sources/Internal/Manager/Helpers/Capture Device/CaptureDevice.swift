//
//  CaptureDevice.swift of MijickCamera
//
//  Created by Tomasz Kurylik. Sending ❤️ from Kraków!
//    - Mail: tomasz.kurylik@mijick.com
//    - GitHub: https://github.com/FulcrumOne
//    - Medium: https://medium.com/@mijick
//
//  Copyright ©2024 Mijick. All rights reserved.


import AVKit

protocol CaptureDevice: NSObject {
    // MARK: Getters
    var uniqueID: String { get }
    var exposureDuration: CMTime { get }
    var exposureTargetBias: Float { get }
    var iso: Float { get }
    var minAvailableVideoZoomFactor: CGFloat { get }
    var maxAvailableVideoZoomFactor: CGFloat { get }
    var virtualDeviceSwitchOverVideoZoomFactors: [NSNumber] { get }
    var minExposureDuration: CMTime { get }
    var maxExposureDuration: CMTime { get }
    var minISO: Float { get }
    var maxISO: Float { get }
    var minExposureTargetBias: Float { get }
    var maxExposureTargetBias: Float { get }
    var minFrameRate: Float64? { get }
    var maxFrameRate: Float64? { get }
    var hasFlash: Bool { get }
    var hasTorch: Bool { get }
    var isExposurePointOfInterestSupported: Bool { get }
    var isFocusPointOfInterestSupported: Bool { get }

    // MARK: Getters & Setters
    var videoZoomFactor: CGFloat { get set }
    var focusMode: AVCaptureDevice.FocusMode { get set }
    var focusPointOfInterest: CGPoint { get set }
    var exposurePointOfInterest: CGPoint { get set }
    var lightMode: CameraLightMode { get set }
    var activeVideoMinFrameDuration: CMTime { get set }
    var activeVideoMaxFrameDuration: CMTime { get set }
    var exposureMode: AVCaptureDevice.ExposureMode { get set }
    var hdrMode: CameraHDRMode { get set }

    // MARK: Methods
    func lockForConfiguration() throws
    func unlockForConfiguration()
    func isExposureModeSupported(_ exposureMode: AVCaptureDevice.ExposureMode) -> Bool
    func setExposureModeCustom(duration: CMTime, iso: Float, completionHandler: (@Sendable (CMTime) -> Void)?)
    func setExposureTargetBias(_ bias: Float, completionHandler handler: (@Sendable (CMTime) -> ())?)
}


// MARK: - METHODS



// MARK: Set Zoom Factor
extension CaptureDevice {
    func setZoomFactor(_ factor: CGFloat) {
        // PATCHED (Utiligize): cap digital zoom at 5x past the highest *optical* lens (matches the
        // native Camera app, e.g. 25x total on a device with a 5x tele lens), not 5x past the wide
        // lens — the latter left zero digital zoom room once the tele lens engaged.
        let factor = max(min(factor, min(maxAvailableVideoZoomFactor, 5 * highestOpticalZoomFactor)), minAvailableVideoZoomFactor)
        videoZoomFactor = factor
    }
}

// MARK: Display Zoom Helpers
// PATCHED (Utiligize): on virtual devices videoZoomFactor 1.0 is the ultra-wide lens; the wide (1x)
// lens engages at the first switch-over factor. On plain devices the multiplier is 1.0.
extension CaptureDevice {
    var wideLensZoomFactor: CGFloat {
        guard let firstSwitchOver = virtualDeviceSwitchOverVideoZoomFactors.first else { return 1 }
        return CGFloat(truncating: firstSwitchOver)
    }

    /// Raw zoom factor at which the most telephoto physical lens engages (the wide lens itself on
    /// devices with no tele lens).
    var highestOpticalZoomFactor: CGFloat {
        guard let lastSwitchOver = virtualDeviceSwitchOverVideoZoomFactors.last else { return 1 }
        return CGFloat(truncating: lastSwitchOver)
    }
}

// MARK: Set Focus Point Of Interest
extension CaptureDevice {
    func setFocusPointOfInterest(_ point: CGPoint) {
        guard isFocusPointOfInterestSupported else { return }

        focusPointOfInterest = point
        focusMode = .autoFocus
    }
}

// MARK: Set Exposure Point Of Interest
extension CaptureDevice {
    func setExposurePointOfInterest(_ point: CGPoint) {
        guard isExposurePointOfInterestSupported else { return }

        exposurePointOfInterest = point
        exposureMode = .autoExpose
    }
}

// MARK: Set Light Mode
extension CaptureDevice {
    func setLightMode(_ mode: CameraLightMode) {
        guard hasTorch else { return }
        lightMode = mode
    }
}

// MARK: Set Frame Rate
extension CaptureDevice {
    func setFrameRate(_ frameRate: Int32) {
        guard let minFrameRate, let maxFrameRate else { return }

        let frameRate = max(min(frameRate, Int32(maxFrameRate)), Int32(minFrameRate))

        activeVideoMinFrameDuration = CMTime(value: 1, timescale: frameRate)
        activeVideoMaxFrameDuration = CMTime(value: 1, timescale: frameRate)
    }
}

// MARK: Set Exposure Mode
extension CaptureDevice {
    func setExposureMode(_ mode: AVCaptureDevice.ExposureMode, duration: CMTime, iso: Float) {
        guard isExposureModeSupported(mode) else { return }

        exposureMode = mode

        guard mode == .custom else { return }

        let duration = max(min(duration, maxExposureDuration), minExposureDuration)
        let iso = max(min(iso, maxISO), minISO)

        setExposureModeCustom(duration: duration, iso: iso, completionHandler: nil)
    }
}

// MARK: Set Exposure Target Bias
extension CaptureDevice {
    func setExposureTargetBias(_ bias: Float) {
        guard isExposureModeSupported(.custom) else { return }

        let bias = max(min(bias, maxExposureTargetBias), minExposureTargetBias)
        setExposureTargetBias(bias, completionHandler: nil)
    }
}
