import Foundation

enum Setting: String, CaseIterable, Sendable {
    case mirror = "horizontal_flip"
    case zoom = "zoom_absolute"
    case pan = "pan_absolute"
    case tilt = "tilt_absolute"
    case saturation, brightness, contrast, sharpness

    var title: String {
        switch self {
        case .mirror: "Mirror outgoing video"
        case .zoom: "Zoom"
        case .pan: "Horizontal pan"
        case .tilt: "Vertical tilt"
        case .saturation: "Saturation"
        case .brightness: "Brightness"
        case .contrast: "Contrast"
        case .sharpness: "Sharpness"
        }
    }

    func display(_ value: Int) -> String {
        switch self {
        case .mirror: value == 1 ? "On" : "Off"
        case .zoom: value.formatted(.percent.scale(1))
        case .pan, .tilt:
            "\((Double(value) / 3600).formatted(.number.precision(.fractionLength(0...2))))°"
        default: value.formatted()
        }
    }
}

struct CameraControl: Identifiable, Sendable {
    let setting: Setting
    let range: ClosedRange<Int>
    let step: Int
    var value: Int
    var id: Setting { setting }
}

actor Camera {
    private let executable: URL
    private let target = ["-d", "291a:3369"]

    init(executable: URL) {
        self.executable = executable
    }

    func read() throws -> [CameraControl] {
        let output = try run(["caps"])
        guard let capabilities = try? JSONDecoder().decode(Capabilities.self, from: output) else {
            throw CameraError("Could not read the camera settings.")
        }
        return Setting.allCases.compactMap { setting in
            guard let control = capabilities.controls.first(where: { $0.name == setting.rawValue }),
                  control.writable, control.min < control.max, control.step > 0 else { return nil }
            let range = control.min...control.max
            guard range.contains(control.value) else { return nil }
            return CameraControl(setting: setting, range: range, step: control.step, value: control.value)
        }
    }

    func apply(_ setting: Setting, value: Int) throws -> Int {
        _ = try run(["set", setting.rawValue, String(value)])
        // The helper's set result can echo the request if its own readback fails.
        let output = try run(["get", setting.rawValue])
        guard let actual = Int(String(decoding: output, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw CameraError("The camera did not return a valid value.")
        }
        return actual
    }

    // https://developer.apple.com/documentation/foundation/process
    private func run(_ arguments: [String]) throws -> Data {
        let pipe = Pipe()
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments + target
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            throw CameraError("Could not start the camera settings helper.")
        }
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let details = String(decoding: output, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            if process.terminationStatus == 5 {
                throw CameraError("Anker PowerConf C200 not found. Check the USB connection.")
            }
            if details.contains("cannot open USB device") {
                throw CameraError("Could not access the camera settings. Try again after your call.")
            }
            throw CameraError(details.isEmpty ? "Camera command failed." : details)
        }
        return output
    }
}

private struct Capabilities: Decodable {
    struct Control: Decodable {
        let name: String
        let min, max, step, value: Int
        let writable: Bool
    }

    let controls: [Control]
}

private struct CameraError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
    init(_ message: String) { self.message = message }
}
