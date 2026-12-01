import SwiftUI

@main
struct CameraSettingsApp: App {
    // https://developer.apple.com/documentation/swiftui/window
    var body: some Scene {
        Window("Anker C200 Controls", id: "camera-settings") {
            CameraSettingsView()
        }
        .windowResizability(.contentSize)
    }
}

private struct CameraSettingsView: View {
    private let camera = Camera(
        executable: Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/uvcctl")
    )
    @State private var controls: [CameraControl] = []
    @State private var drafts: [Setting: Double] = [:]
    @State private var busy = false
    @State private var status = "Read the current camera settings to get started."

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Anker PowerConf C200").font(.title2.weight(.semibold))
                Spacer()
                Button("Read Settings") { Task { await readSettings() } }
                    .disabled(busy)
            }

            CameraPreview()

            if !controls.isEmpty {
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(controls) { control in
                            ControlRow(
                                control: control,
                                value: Binding(
                                    get: { drafts[control.setting] ?? Double(control.value) },
                                    set: { drafts[control.setting] = $0 }
                                ),
                                apply: { value in Task { await apply(control, value: value) } }
                            )
                        }
                    }
                }
                .frame(height: min(CGFloat(controls.count) * 55, 328))
                .disabled(busy)
                Divider()
            }

            Text(status)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 472)
    }

    private func readSettings() async {
        guard !busy else { return }
        busy = true
        status = "Reading camera settings…"
        defer { busy = false }
        do {
            controls = try await camera.read()
            drafts = [:]
            status = controls.isEmpty
                ? "The camera did not report any adjustable settings."
                : "Change a setting and click Apply."
        } catch {
            controls = []
            status = error.localizedDescription
        }
    }

    private func apply(_ control: CameraControl, value: Int) async {
        guard !busy, control.range.contains(value), value != control.value else { return }
        busy = true
        status = "Applying \(control.setting.title.lowercased())…"
        defer { busy = false }
        do {
            let actual = try await camera.apply(control.setting, value: value)
            guard control.range.contains(actual),
                  let index = controls.firstIndex(where: { $0.id == control.id }) else {
                controls = []
                status = "The camera returned an unexpected value. Read the settings again."
                return
            }
            controls[index].value = actual
            drafts.removeValue(forKey: control.setting)
            let label = "\(control.setting.title) · \(control.setting.display(actual))"
            status = actual == value ? "Applied \(label)." : "The camera kept a different value. \(label)."
        } catch {
            controls = []
            status = "Could not verify the setting. \(error.localizedDescription)"
        }
    }
}

private struct ControlRow: View {
    let control: CameraControl
    @Binding var value: Double
    let apply: (Int) -> Void

    var body: some View {
        let range = Double(control.range.lowerBound)...Double(control.range.upperBound)
        let step = Double(control.step)
        let displayValue = control.setting.display(Int(value))
        if control.setting == .mirror {
            HStack {
                Toggle(control.setting.title, isOn: Binding(
                    get: { value == 1 },
                    set: { value = $0 ? 1 : 0 }
                ))
                Spacer()
                applyButton
            }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                Text(control.setting.title).font(.body.weight(.medium))
                HStack(spacing: 12) {
                    // https://developer.apple.com/documentation/swiftui/slider
                    Slider(value: $value, in: range, step: step)
                        .accessibilityLabel(control.setting.title)
                        .accessibilityValue(displayValue)
                    Stepper(value: $value, in: range, step: step) {
                        Text(displayValue)
                            .monospacedDigit()
                            .frame(minWidth: 48, alignment: .trailing)
                    }
                    .fixedSize()
                    .accessibilityLabel(control.setting.title)
                    .accessibilityValue(displayValue)
                    applyButton
                }
            }
        }
    }

    private var applyButton: some View {
        Button("Apply") { apply(Int(value)) }
            .accessibilityLabel("Apply \(control.setting.title.lowercased())")
            .disabled(Int(value) == control.value)
    }
}
