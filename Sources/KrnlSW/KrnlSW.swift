import Foundation
import GutSW

public typealias KrnlError = GutError
public typealias KrnlResult<T: Sendable> = GutResult<T>

public enum class ServiceState: String, Equatable, Sendable, CaseIterable {
    case uninitialized
    case initializing
    case ready
    case starting
    case running
    case stopping
    case stopped
    case failed
}

public struct StateTransition: Equatable, Sendable {
    public let from: ServiceState
    public let to: ServiceState
    public let reason: String?

    public init(from: ServiceState, to: ServiceState, reason: String? = nil) {
        self.from = from
        self.to = to
        self.reason = reason
    }
}

public final class ServiceLifecycle {
    public private(set) var state: ServiceState = .uninitialized
    public private(set) var history: [StateTransition] = []
    private let telemetry: TelemetryController?

    public init(telemetry: TelemetryController? = nil) {
        self.telemetry = telemetry
    }

    public func initialize() -> GutResult<ServiceState> {
        transition(allowedFrom: [.uninitialized, .stopped, .failed], target: .initializing, reason: "initialize")
    }

    public func markReady() -> GutResult<ServiceState> {
        transition(allowedFrom: [.initializing], target: .ready, reason: "ready")
    }

    public func start() -> GutResult<ServiceState> {
        transition(allowedFrom: [.ready, .stopped], target: .starting, reason: "start").flatMap { _ in
            transition(allowedFrom: [.starting], target: .running, reason: "running")
        }
    }

    public func stop() -> GutResult<ServiceState> {
        transition(allowedFrom: [.running, .starting, .ready], target: .stopping, reason: "stop").flatMap { _ in
            transition(allowedFrom: [.stopping], target: .stopped, reason: "stopped")
        }
    }

    public func restart() -> GutResult<ServiceState> {
        if state == .running {
            let stopped = stop()
            if case .err = stopped { return stopped }
        }
        guard state == .stopped || state == .failed || state == .ready else {
            return .err(GutError(code: "INVALID_TRANSITION", message: "Cannot restart from state \(state.rawValue)"))
        }
        if state != .ready {
            let initRes = initialize()
            if case .err = initRes { return initRes }
            let readyRes = markReady()
            if case .err = readyRes { return readyRes }
        }
        return start()
    }

    public func fail(reason: String) -> GutResult<ServiceState> {
        let prev = state
        state = .failed
        history.append(StateTransition(from: prev, to: .failed, reason: reason))
        telemetry?.record(
            event: "lifecycle.failed",
            requiredLevel: .standard,
            attributes: ["from": prev.rawValue, "to": ServiceState.failed.rawValue, "reason": reason]
        )
        return .ok(state)
    }

    private func transition(allowedFrom: Set<ServiceState>, target: ServiceState, reason: String) -> GutResult<ServiceState> {
        guard allowedFrom.contains(state) else {
            return .err(GutError(code: "INVALID_TRANSITION", message: "Cannot transition from \(state.rawValue) to \(target.rawValue)"))
        }
        let prev = state
        state = target
        history.append(StateTransition(from: prev, to: target, reason: reason))
        telemetry?.record(
            event: "lifecycle.transition",
            requiredLevel: .detailed,
            attributes: ["from": prev.rawValue, "to": target.rawValue, "reason": reason]
        )
        return .ok(state)
    }
}

public enum TelemetryLevel: Int, Comparable, Sendable {
    case off = 0
    case standard = 1
    case detailed = 2
    case profile = 3

    public static func < (lhs: TelemetryLevel, rhs: TelemetryLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct TelemetryRecord: Equatable, Sendable {
    public let event: String
    public let level: TelemetryLevel
    public let attributes: [String: String]

    public init(event: String, level: TelemetryLevel, attributes: [String: String] = [:]) {
        self.event = event
        self.level = level
        self.attributes = attributes
    }
}

public final class TelemetryController {
    public private(set) var level: TelemetryLevel
    private var storedRecords: [TelemetryRecord] = []

    public init(initialLevel: TelemetryLevel = .standard) {
        self.level = initialLevel
    }

    public func setLevel(_ newLevel: TelemetryLevel) {
        level = newLevel
    }

    public func isEnabled(required: TelemetryLevel) -> Bool {
        level != .off && level >= required
    }

    @discardableResult
    public func record(event: String, requiredLevel: TelemetryLevel = .standard, attributes: [String: String] = [:]) -> Bool {
        guard isEnabled(required: requiredLevel) else { return false }
        storedRecords.append(TelemetryRecord(event: event, level: requiredLevel, attributes: attributes))
        return true
    }

    public func records() -> [TelemetryRecord] { storedRecords }

    public func clear() { storedRecords.removeAll() }
}

public struct ServiceOperation: Equatable, Sendable {
    public let name: String
    public let description: String
    public let requiredLevel: TelemetryLevel

    public init(name: String, description: String, requiredLevel: TelemetryLevel = .standard) {
        self.name = name
        self.description = description
        self.requiredLevel = requiredLevel
    }
}

public final class ServiceRegistry {
    private var operations: [String: ServiceOperation] = [:]

    public init() {}

    public func register(_ operation: ServiceOperation) -> GutResult<ServiceOperation> {
        guard !GutStrings.isBlankOrEmpty(operation.name) else {
            return .err(GutError(code: "INVALID_OPERATION", message: "Operation name must not be blank"))
        }
        operations[operation.name] = operation
        return .ok(operation)
    }

    @discardableResult
    public func unregister(name: String) -> Bool {
        operations.removeValue(forKey: name) != nil
    }

    public func get(name: String) -> ServiceOperation? {
        operations[name]
    }

    public func list() -> [ServiceOperation] {
        Array(operations.values)
    }
}
