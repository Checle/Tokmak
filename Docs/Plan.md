# Tokmak Plan

This plan tracks active work for the SwiftUI-compatible view set, the WebKit-compatible browser subset, and the shared monochrome e-paper direction.

The durable compatibility and architecture rules live in [Strategy.md](Strategy.md). Current implementation state lives in [Status.md](Status.md). Deferred work lives in [Backlog.md](Backlog.md).

## Design Direction

Tokmak should not drift toward generic modern mobile styling. The better reference point is monochrome PDA software, especially Newton-era control design:

- black, white, and a small number of halftone or gray steps
- clear borders and recessed/raised control shapes
- no overlay scrollbars
- scroll controls that remain visible and operable without gestures
- typography and spacing that survive pixelation and slow refresh

Newton OS is a useful reference because its UI treated low-resolution monochrome input as a first-class target rather than as a degraded version of a richer display. GUIdebook's Newton screenshots are a good starting point for reviewing that control language:

- https://guidebookgallery.org/guis/newton/screenshots

## Implementation Principles

- prefer simple renderer hooks over deep abstraction when they preserve deterministic embedded rendering
- prioritize deterministic layout and visible affordances over animation or ornament
- default to monochrome-safe visuals even in the SDL simulator
- avoid APIs that require complex keyed diffing until the fiber model supports them properly
- expose Apple-compatible public symbols only as strict, useful subsets
- keep public API names import-compatible with SwiftUI and WebKit where the project claims compatibility
- keep board, SDK, storage, and runtime integration owned by the final firmware target

## Workstream: SwiftUI Subset

### Control and Layout Normalization

- tighten `Text` font sizes, wrapping, alignment, and contrast
- confirm `Image` source expectations: symbol, file path, or preprocessed bitmap
- normalize `Button`, `TextField`, `Divider`, and scroll visuals in one place
- remove remaining renderer-default styling leaks
- verify spacing defaults on narrow portrait displays

### Scrolling and Navigation

- strengthen explicit e-paper-friendly scroll controls
- keep gesture scrolling available in the simulator, but not as the only affordance
- verify programmatic scrolling and manual scrolling do not fight each other
- continue improving `NavigationStack` and `List` only where they fit the static model

### Identity and Environment

- build on current `.id(...)` and `ForEach(id:)` support
- extend identity handling beyond simple insert/remove/reorder cases
- preserve `@State` across lazy container remounts where SwiftUI semantics require it
- avoid claiming full keyed diffing until moves and removals are matched reliably across the whole tree
- reduce the manual `visitProperties` burden
- improve environment propagation coverage

## Workstream: WebKit Subset

The imported `Sources/WebKit` and `Sources/CHyperText` code should become Tokmak's WebKit-compatible e-paper browser subset, not a separate local API family and not a preserved copy of the prototype architecture.

The active refactor focus is concept reduction: align with the W3C Line Mode Browser and `libwww`, keep only Apple's `WebView` / `WebPage` at the public boundary, push browser behavior into `.c` where libwww already owns it, and delete transitional local concepts once they stop carrying necessary behavior. The detailed refactor plan lives in [WebRefactor.md](WebRefactor.md).

### Public API Direction

- keep `WebView` and `WebPage` as the host-facing names
- align only with actual Apple SwiftUI/WebKit public symbols
- expose `WebView.init(url:)` and `WebView.init(_ page: WebPage)` where supported
- put programmatic page control and observable browser state on `WebPage`, not on ad hoc `WebView` methods
- keep prototype browser internals out of the public host boundary
- omit Apple APIs that do not map cleanly to the embedded browser or `libwww` model

### Browser Semantics

- use `Docs/WebLineage.md` as the local continuation record for the imported Web project
- use `Docs/WebRefactor.md` as the active Line Mode Browser / `libwww` concept-reduction plan
- prefer W3C Line Mode Browser / `libwww` implementation and factoring for browser machinery
- reduce transitional Web extraction models aggressively when `WebView` / `WebPage` plus libwww give a cleaner path
- stop growing prototype concepts such as `HyperManager`, `PageContent`, and `PageBlock`
- keep the parser and serializer oriented around the supported HTML/SGML subset
- treat `libwww` SGML code, especially `SGML.c`, as the preferred long-term source for upgrading CHyperText/WebKit parser logic
- prefer bundled, local, and simple `http:` documents as the initial reliable surface
- defer full modern HTTP behavior until transport work is explicitly prioritized

### E-Paper Web Direction

- treat web rendering as document reading first
- move toward explicit page controls and paginated document presentation
- treat the current visible page/sheet as the restartable WebView render unit on MCU targets
- keep canonical source bytes streamable from storage; do not require whole documents in RAM
- make `WebView` / `WebPage` state survive tab switches and other view remounts
- design the basic HTML path around page-sized standalone HTML for the known render size, not continuous scrolling
- treat moving to another page number as normal browser navigation that uses a cached source when available and reloads through the protocol otherwise
- design wake/sleep-friendly state restoration so an embedded device can restore the current rendered page before reparsing or relayouting source content

## Workstream: CHyperText and Platform Boundary

- keep `CHyperText` as a narrow C headers/module-map boundary
- isolate C-backed address, stream, and parser entry points in narrow C-entry files
- evolve CHyperText's parser-facing logic toward reusable `libwww` SGML concepts where that improves correctness without widening the public WebKit API
- let the final firmware or consumer package provide concrete POSIX/newlib/runtime symbols when needed
- keep file choosing outside browser internals; the host supplies paths, slots, or identifiers
- keep local document save-back semantics inside the browser/access layer
- do not use Foundation convenience APIs as a substitute for preserving portable WWW or `libwww` concepts

## Near-Term Milestone

1. Tighten text/image behavior and alignment.
2. Formalize monochrome control styling.
3. Add explicit e-paper-friendly scroll affordances.
4. Strengthen keyed reconciliation beyond the current `.id(...)` baseline.
5. Fix state preservation for lazy containers and WebView/WebPage remounting.
6. Audit prototype concepts against the `WebView` / `WebPage` plus libwww target shape.
7. Move browser load/access/parser behavior toward libwww `.c`.
8. Express loaded Web content as clean SwiftUI views without preserving old controller names.
9. Identify the first supported `WebView` / `WebPage` e-paper scenario, preferably bundled or local HTML rendered through a restartable current-page path.
10. Add simulator examples that specifically test e-paper legibility, paging affordances, and simple WebKit document display.

## Documentation Workflow

- Keep `Status.md` factual and current.
- Keep this file focused on active work and near-term sequencing.
- Move deferred requests to `Backlog.md` instead of expanding the active plan.
- Record durable architectural changes in `Strategy.md`.
