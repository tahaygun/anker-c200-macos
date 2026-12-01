import AVFoundation
import SwiftUI

struct CameraPreview: View {
    @State private var visible = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(visible ? "Hide Preview" : "Show Preview") {
                visible.toggle()
            }

            // Reserve the viewport before creating the AppKit video view.
            GeometryReader { viewport in
                if visible {
                    LiveVideo()
                        .frame(width: viewport.size.width, height: viewport.size.height)
                }
            }
            .frame(height: 243)
        }
    }
}

private struct LiveVideo: View {
    @State private var capture = PreviewCapture()
    @State private var status: String? = "Starting camera…"

    var body: some View {
        VideoSurface(layer: capture.previewLayer)
            .background(.black)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .accessibilityLabel("Anker C200 live camera preview")
            .overlay {
                if let status {
                    Text(status)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .task { await startPreview() }
            .onDisappear(perform: stopPreview)
    }

    private func startPreview() async {
        do {
            try await capture.start()
            if !Task.isCancelled { status = nil }
        } catch {
            if !Task.isCancelled { status = error.localizedDescription }
        }
    }

    private func stopPreview() {
        Task { [capture] in await capture.close() }
    }
}

private struct VideoSurface: NSViewRepresentable {
    let layer: PreviewLayerReference

    func makeNSView(context: Context) -> NSView {
        PreviewHostView(previewLayer: layer.value)
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

private final class PreviewHostView: NSView {
    private let previewLayer: AVCaptureVideoPreviewLayer

    init(previewLayer: AVCaptureVideoPreviewLayer) {
        self.previewLayer = previewLayer
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }

    // Let AppKit size the backing layer with the view.
    override func makeBackingLayer() -> CALayer { previewLayer }
}
