# Tokmak Strategy

Tokmak follows Tokamak's core/renderer architecture for small WebAssembly applications:

- `SwiftUI` is the renderer-neutral view, state, and reconciliation core.
- `TokmakStaticHTML` renders deterministic HTML.
- `TokmakDOM` provides the narrow browser event and commit boundary.
- Other renderers, including Newton's LVGL renderer, live in consuming projects.

The browser implementation is self-contained. It does not depend on JavaScriptKit, OpenCombine, or
WASI. The target is Embedded Swift on `wasm32-unknown-none-wasm`, with standard browser APIs confined
to a small JavaScript loader.

The older WebKit/libwww and e-paper browser direction below is historical context, not the active
Tokmak product boundary.

Tokmak provides Apple-shaped UI and browser APIs for Embedded Swift targets. It started as a SwiftUI-compatible framework with an LVGL renderer, but renderer ownership has moved to embedding projects such as Newton. Tokmak is now the home for the SwiftUI/WebKit compatibility surface, CHyperText, and related compatibility shims.

The motivation is to collect these shims and polyfills under their original API names as intentional subsets of Apple APIs such as `SwiftUI` and `WebKit`. A codebase that imports and uses only the supported subset should be able to build against either Tokmak's embedded shims or Apple's original frameworks without source switches.

This is not a goal of broad framework cloning. Tokmak should expose small, honest subsets that are useful on the target hardware, map cleanly onto the implementation, and preserve the source-level shape expected by Apple-framework clients.

## Compatibility Model

Use original public names where they are the compatibility boundary:

- SwiftUI-compatible UI types live under the Tokmak SwiftUI subset, such as `View`, `Text`, `VStack`, `Button`, `ScrollView`, `NavigationStack`, and modifiers.
- WebKit-compatible browser types keep Apple-facing names such as `WebView` and `WebPage`.
- C compatibility for the browser substrate belongs under `CHyperText` as a narrow C headers/module-map boundary.

The compatibility promise is import-level and symbol-level for the supported subset:

- public symbols should match Apple spellings where the project claims Apple API compatibility
- missing Apple symbols are acceptable
- local convenience APIs should stay internal unless they are deliberately outside the Apple-compatible surface
- a public member should not be added only because it is easy to expose from the current architecture

When an Apple API and the embedded implementation differ, prefer omission over an invented lookalike.

## Public API Rules

Every new public compatibility symbol should pass both tests:

1. It is an actual member, type, initializer, or modifier from the Apple API family being mirrored.
2. It has a direct, honest role in Tokmak's embedded renderer or in the `libwww`-derived browser architecture.

For WebKit, the intended public shape is a strict small subset of Apple's SwiftUI-facing WebKit surface:

- `WebView.init(url:)`
- `WebView.init(_ page: WebPage)`
- `WebPage` as the page/controller object
- `WebPage` loading and observable page state only where they match Apple's public shape and the underlying browser model

`WebView` should stay thin. Programmatic loading, reload, navigation, and page state belong on `WebPage` when exposed at all. Prototype internals must not leak into the host-facing API just because they exist.

For SwiftUI, the same rule applies:

- implement view and modifier names that can render deterministically on the target
- keep dynamic behavior constrained by Tokmak's static traversal and fiber model
- avoid promising SwiftUI features that require reflection, a full dynamic diffing engine, or platform facilities Tokmak does not own

## Source Alignment

The WebKit shim was imported from the `../../Web` prototype. That import was useful to start quickly, but the prototype's local concepts are not architecture commitments.

- The W3C Line Mode Browser and W3C `libwww` are the active refactor references, especially request, access, history, SGML/parser, stream, and format-conversion behavior.
- Tim Berners-Lee's WorldWideWeb remains historical inspiration for early-Web simplicity, local reading, and HTML <= 1.0 spirit.
- WorldWideWeb remains a reference specifically for its simple HTML element styling mechanism.
- Arena can be used as a secondary reference for document display and paint-stream behavior, but not as the primary source of browser concepts.
- Upstream `WWW` / `www` names map to local `Web` / `web` spelling at Tokmak boundaries.
- Do not invent a local concept when libwww or Apple's WebKit surface already names the role clearly.
- Do not invent important Web/browser model concepts without user consultation.
- Transitional extraction concepts should be reduced where libwww or `WebView` / `WebPage` can carry the role cleanly.
- If an older prototype slice is insufficient, prefer a clean `libwww`-derived replacement over accumulating local workaround logic.
- Prefer carrying the maximum practical Web implementation mass as literal or lightly adapted `libwww` `.c` code behind `CHyperText`.
- Implement Swift only where clean SwiftUI/WebKit view and state patterns require it.
- Long term, CHyperText's SGML/HTML parsing logic should be allowed to absorb or be replaced by relevant `libwww` SGML code, especially the concepts represented by `SGML.c`, when that produces a cleaner embedded-compatible parser boundary.

The imported Web-specific continuation rules are recorded in [WebLineage.md](WebLineage.md). Treat that document as the local source-alignment memory when the external Web checkout is not available.

Keep original conceptual roles recognizable where practical:

- public `WebView` and `WebPage`
- libwww-backed request, access, parser, stream, and history behavior
- SwiftUI-style rendering of loaded Web content
- e-paper visible-sheet state and flash-friendly restoration

The imported prototype names may disappear.

## Embedded Boundaries

Tokmak should remain board-agnostic. The final firmware target owns MCU SDK linkage, concrete runtime symbols, and board-specific drivers.

For WebKit and CHyperText:

- `CHyperText` should provide C headers, a module map, and the narrow C contract needed by the Swift browser layer.
- Tokmak may carry C source where it is part of the reusable compatibility layer.
- A final consumer may instead satisfy POSIX/newlib-style functions through its own `systemLibrary` target and link step.
- The Swift WebKit layer should depend on signatures and concepts, not on a particular board, SDK, sysroot, or storage device.

For file access:

- browser semantics for `file:` addresses belong in the WebKit/access layer
- host UI for choosing files, slots, or document identifiers does not
- desktop file panels, SwiftUI file importers, fixed embedded document lists, and flash-backed slots are host policies
- the browser should load or create a document after the host supplies the address/path/identifier
- automatic save-back to a local origin is in scope; public "save as" UI is not part of the first embedded surface

For Foundation and platform APIs:

- do not use Foundation conveniences as a semantic escape hatch when the behavior is really a WWW, `libwww`, or Tokmak concept
- avoid exporting portability burden to a future host-side Foundation shim
- keep platform-specific behavior behind narrow integration points

## E-Paper Direction

Both the SwiftUI and WebKit subsets target e-paper first, not a phone-like high-refresh UI.

The shared UI direction is:

- crisp 1-bit-friendly shapes
- black, white, and a small set of gray or halftone steps
- visible borders, grouped controls, and strong affordances
- large touch or button targets
- explicit scroll and paging controls rather than hidden overlay scrollbars
- deterministic layout with minimal animation assumptions

Web content should be treated as a document-reading surface on this hardware. Long term, the WebKit shim should move toward a real paged-reader model that never requires a whole document in RAM:

- store canonical source bytes in flash/storage as streamable chunks
- parse SGML/HTML incrementally into page-sized render units for a target profile
- persist the current visible page/sheet as standalone HTML bytes, plus enough `WebPage` state to identify the source URL and page number
- restore the current page quickly after wake by rendering the stored visible page before network access or whole-document parsing

In that long-term model, a page should mean the current rendered page/sheet for a specific pagination profile. Any broad transitional document model should remain internal and should not become permanent public API.

## State Preservation

State preservation is a core Tokmak requirement, especially for WebKit on MCUs. `@State`, view identity, `WebView`, and `WebPage` should preserve logical UI state across view remounts first, and later provide a narrow path for host-owned persistent storage such as flash.

For e-paper WebKit, scrolling is the wrong primary model. `WebView` should page in an e-book style. The original fetched document remains canonical storage for future navigation, but restart state should be the current visible sheet as standalone HTML bytes owned through `WebPage` state. Wake from power-down should render that visible sheet first. Moving to another page number is then ordinary browser navigation: use cached source bytes if present, otherwise load through the URL protocol as if the user selected next/back.
