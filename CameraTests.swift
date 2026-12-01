import Foundation

@main
struct CameraTests {
    static func main() async throws {
        let camera = Camera(executable: URL(fileURLWithPath: CommandLine.arguments[1]))
        let controls = try await camera.read()
        precondition(controls.map(\.setting) == [.mirror, .zoom, .pan, .tilt, .saturation])
        precondition(controls.first?.value == 0)
        precondition(controls.first(where: { $0.setting == .zoom })?.value == 100)
        precondition(controls.last?.value == 56)

        let mirrored = try await camera.apply(.mirror, value: 1)
        precondition(mirrored == 1)

        let panned = try await camera.apply(.pan, value: -3600)
        precondition(panned == -3600)

        let applied = try await camera.apply(.saturation, value: 58)
        precondition(applied == 58)

        let unchanged = try await camera.apply(.zoom, value: 150)
        precondition(unchanged == 100, "Use the actual value returned by get")

        do {
            _ = try await camera.apply(.brightness, value: 60)
            fatalError("A failed readback must not report success")
        } catch {
            precondition(!error.localizedDescription.isEmpty)
        }

        let disconnected = Camera(executable: URL(fileURLWithPath: "/usr/bin/false"))
        do {
            _ = try await disconnected.read()
            fatalError("A failed command must not return settings")
        } catch {
            precondition(!error.localizedDescription.isEmpty)
        }
        print("Camera tests passed")
    }
}
