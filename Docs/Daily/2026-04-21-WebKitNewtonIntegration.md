# Wire Tokmak WebKit Into Newton First Tab

## Summary

Replace the first Newton tab’s mini “A Small Book” sample with Tokmak’s imported WebKit `WebView`, loading the same bundled default document used by `../../Web/Sources/WebApp/WebApp.swift`: `WebDefaults.homeDocumentURL`. This will intentionally force `Sources/WebKit` to compile against Tokmak’s local `SwiftUI` shim so we can begin fixing the missing SwiftUI/WebKit compatibility surface.

## Key Changes

- Add Tokmak package products/targets:
  - `CHyperText`: C target with `publicHeadersPath: "include"`.
  - `WebKit`: Swift target depending on `SwiftUI` and `CHyperText`, with `.process("Resources")`.
  - `.library(name: "WebKit", targets: ["WebKit"])`.
- Update Newton parent package:
  - Add `.product(name: "WebKit", package: "Tokmak")` to `NewtonApp`.
  - Keep `.product(name: "SwiftUI", package: "Tokmak")`.
- Replace `FileView` body:
  - `import WebKit`.
  - Render `WebView(url: WebDefaults.homeDocumentURL)` when available.
  - Render `ContentUnavailableView("Missing Default Document", systemImage: "doc.text", description: Text(...))` when the bundled document is missing.
- Make WebKit compile against incomplete Tokmak SwiftUI using narrow compatibility edits:
  - Remove `@Observable` / `@Bindable` usage for now; use plain reference types because Tokmak SwiftUI does not implement Observation semantics yet.
  - Make `WebView.init(url:)` eagerly load the initial URL into its `WebPage`, avoiding dependence on `onAppear` for the first render.
  - Remove or defer WebKit-only uses of missing SwiftUI features that are not needed for the first sample: `.onChange`, `withAnimation`, `.environment(\.openURL, ...)`, and `#Preview`.
  - Add only minimal SwiftUI shim APIs when directly required by WebKit and already Apple-shaped, such as no-op `fixedSize`, `layoutPriority`, or `italic` on generic `View`.

## Debugging Policy

- First priority is compileability and initial bundled `default.html` rendering.
- Prefer simplifying WebKit’s current SwiftUI usage over adding broad Tokmak SwiftUI APIs prematurely.
- Add a SwiftUI shim only when it is an actual Apple API symbol and useful beyond WebKit.
- Do not expose WebKit internals publicly to make the sample work.

## Test Plan

- Run `swift build` in `Tokmak`; expected first failures are missing SwiftUI shim symbols or WebKit package wiring errors.
- Fix compile errors in small batches until `Tokmak` builds with `WebKit`.
- Run `swift build` in parent `Newton`; verify `NewtonApp` compiles with `import SwiftUI` and `import WebKit` from Tokmak.
- If normal parent `.build` has stale module-name artifacts, remove `.build` and rebuild once.
- Acceptance criteria: `swift build` succeeds for both packages, and the first tab source renders `WebView(url: WebDefaults.homeDocumentURL)` with a fallback missing-document state.

## Assumptions

- The sample URL should be `WebDefaults.homeDocumentURL`, matching the old Web harness.
- The first integration may not support reactive page updates, link navigation refresh, search scrolling, or animated fragment scrolling yet.
- `NewtonSwiftUI` native comparison target remains out of scope/removed, because Tokmak now intentionally supplies modules named `SwiftUI` and `WebKit`.

