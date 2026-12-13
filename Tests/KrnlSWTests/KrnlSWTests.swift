import XCTest
@testable import KrnlSW

final class KrnlSWTests: XCTestCase {
    func testServiceLifecycleTransitions() {
        let lifecycle = ServiceLifecycle()
        XCTAssertEqual(lifecycle.state, .uninitialized)
        if case .ok = lifecycle.start() {
            XCTFail("Expected start() before initialize() to fail")
        }

        guard case .ok = lifecycle.initialize(),
              case .ok = lifecycle.markReady(),
              case .ok = lifecycle.start() else {
            return XCTFail("Expected valid lifecycle boot sequence")
        }
        XCTAssertEqual(lifecycle.state, .running)

        guard case .ok = lifecycle.restart() else {
            return XCTFail("Expected restart() to succeed")
        }
        XCTAssertEqual(lifecycle.state, .running)

        guard case .ok = lifecycle.stop() else {
            return XCTFail("Expected stop() to succeed")
        }
        XCTAssertEqual(lifecycle.state, .stopped)
    }

    func testTelemetryControllerFiltering() {
        let telemetry = TelemetryController(initialLevel: .standard)
        XCTAssertTrue(telemetry.record(event: "boot", requiredLevel: .standard))
        XCTAssertFalse(telemetry.record(event: "trace", requiredLevel: .detailed))
        XCTAssertEqual(telemetry.records().count, 1)

        telemetry.setLevel(.off)
        XCTAssertFalse(telemetry.record(event: "boot", requiredLevel: .standard))
    }

    func testServiceRegistry() {
        let registry = ServiceRegistry()
        let op = ServiceOperation(name: "sync", description: "Sync state")
        guard case .ok = registry.register(op) else {
            return XCTFail("Expected registration to succeed")
        }
        XCTAssertEqual(registry.get(name: "sync"), op)
        XCTAssertTrue(registry.unregister(name: "sync"))
    }
}
