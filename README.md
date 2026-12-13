# KrnlSW

Backend / Service Semantic Kernel (`Krnl`) for Swift / iOS in the **ULTRST Armada** ecosystem.

## Responsibilities
- Explicit service lifecycle state machine (`uninitialized -> initializing -> ready -> starting -> running -> stopping -> stopped`)
- Deterministic invalid-transition errors
- Typed service operations & `ServiceRegistry`
- Built-in `TelemetryController` (`off`, `standard`, `detailed`, `profile`)

## Layering
`GutSW` -> `KrnlSW` -> `FrnlSW` -> `KloksSW` -> `FloksSW` -> `SkipoSW`.

## Build & Test
```bash
swift test
```
