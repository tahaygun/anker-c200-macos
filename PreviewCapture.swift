import AVFoundation

// Older SDKs omit Sendable for the preview layer. AppKit owns its layout,
// while the capture actor only uses it to form the session connection.
struct PreviewLayerReference: @unchecked Sendable {
    let value: AVCaptureVideoPreviewLayer
}

// Keep synchronous capture operations off the UI actor.
// https://developer.apple.com/documentation/avfoundation/setting-up-a-capture-session
actor PreviewCapture {
    nonisolated let previewLayer: PreviewLayerReference
    private let session: AVCaptureSession
    private var closed = false

    init() {
        let session = AVCaptureSession()
        let layer = AVCaptureVideoPreviewLayer(sessionWithNoConnection: session)
        layer.videoGravity = .resizeAspect
        self.session = session
        previewLayer = PreviewLayerReference(value: layer)
    }

    static func findDevice() -> AVCaptureDevice? {
        AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .video, position: .unspecified)
            .devices.first { $0.modelID == "UVC Camera VendorID_10522 ProductID_13161" }
    }

    func start() async throws {
        guard let device = Self.findDevice() else { throw PreviewError.notConnected }
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw PreviewError.permissionDenied }
        try Task.checkCancellation()
        guard !closed else { return }

        try connect(device)
        session.startRunning()
        guard session.isRunning else { throw PreviewError.unavailable }
    }

    func close() {
        closed = true
        if session.isRunning { session.stopRunning() }
    }

    private func connect(_ device: AVCaptureDevice) throws {
        guard let input = try? AVCaptureDeviceInput(device: device),
              let port = input.ports.first(where: { $0.mediaType == .video }),
              session.canAddInput(input) else { throw PreviewError.unavailable }

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.addInputWithNoConnections(input)
        let connection = AVCaptureConnection(inputPort: port, videoPreviewLayer: previewLayer.value)
        guard session.canAddConnection(connection) else { throw PreviewError.unavailable }
        session.addConnection(connection)
    }
}

private enum PreviewError: LocalizedError {
    case notConnected, permissionDenied, unavailable

    var errorDescription: String? {
        switch self {
        case .notConnected: "Anker PowerConf C200 not found."
        case .permissionDenied: "Allow camera access in System Settings → Privacy & Security → Camera."
        case .unavailable: "Could not start the camera preview."
        }
    }
}
