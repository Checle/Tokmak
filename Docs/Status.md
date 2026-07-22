# Tokmak Status

Tokmak now has a renderer-neutral SwiftUI-compatible core, a dependency-free static HTML renderer,
and a minimal DOM bridge. Newton's LVGL implementation remains an external renderer.

## Architecture

- Reflection-free traversal via `walk`
- Persistent fiber tree used for state storage and renderer targets
- Renderer-neutral native hooks for embedding projects
- Position-based reconciliation with subtree pruning
- Static, link-time hardware integration direction for embedded display targets

## SwiftUI Surface

Currently implemented or partially implemented:

- `App`, `Scene`, `WindowGroup`
- scene conditionals and tuple scenes
- `@State` linked to fibers
- redraw requests from state changes
- subtree cleanup for stale branches
- `Text`
- `Image`
- `Button`
- `TextField`
- `HStack`
- `VStack`
- `ZStack`
- `ScrollView`
- `ScrollViewReader`
- `Spacer`
- `Divider`
- `ForEach`
- `Group`
- `ContentUnavailableView`
- renderable `Color`
- `Padding`
- `Frame`
- `foregroundColor` environment support for `Text`
- `multilineTextAlignment` environment support for `Text`

## WebKit and CHyperText Intake

- `Sources/WebKit` contains Swift WebView/WebPage prototype code imported from the Web work.
- `Sources/CHyperText` contains the C substrate, headers, and module map.
- The intended host-facing WebKit shape is a small Apple-aligned `WebView` / `WebPage` subset.
- Current Swift browser internals are transitional prototype structures and may be deleted or collapsed.
- The active refactor direction is W3C Line Mode Browser / `libwww` implementation in `.c`, with Swift only for clean SwiftUI/WebKit view and state patterns.
- WebKit internals should remain private unless they match Apple's public API.

## Known Limitations

### Compatibility Scope

- Import compatibility applies only to the supported subset, not to full SwiftUI or WebKit parity.
- Missing Apple symbols are acceptable.
- Invented public lookalikes should be avoided.
- Local helper APIs should stay internal unless intentionally outside the Apple-compatible surface.
- Foundation, POSIX, and board-runtime assumptions still need careful boundary management for Embedded Swift.

### Reconciliation

- Unkeyed children are still position-based.
- `.id(...)` and `ForEach(id:)` preserve identified fibers across inserts, removals, and simple reorders.
- Reconciliation is still not a full general-purpose keyed diff.
- `@State` links implicitly while `body` is evaluated; views require no Tokmak-specific annotation.

### Styling and Design

- The framework is still function-first rather than style-system-first.
- Controls are partially normalized for monochrome simulation, but not fully systematized.
- The current simulator styling is coherent enough for testing, but not a finished e-paper design language.

### View Surface

- `TextField` is minimal and single-line only.
- `ScrollView` includes explicit vertical step controls, but renderer-specific scrolling behavior is owned outside Tokmak.
- `ScrollViewReader` currently supports narrow `scrollTo` behavior through `.id(...)`.
- `Image` supports symbol-backed images, but not a broader asset pipeline.
- `Color` renders as a visible fill view, but it is still primitive rather than a full background system.
- Source caching, page indexing, visible-sheet serialization, and flash-backed persistence are not implemented yet.

## Hardware Direction

- The primary target display remains the Good Display GDEY037T03 (UC8253).
- Tokmak should keep hardware integration static and link-time driven rather than closure-based.
- The final firmware target owns MCU SDK linkage and exported C symbols.
