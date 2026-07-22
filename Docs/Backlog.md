# Tokmak Backlog

This backlog tracks deferred work that remains valid but should not distort the active plan in [Plan.md](Plan.md).

## Deferred Compatibility Scope

- full SwiftUI API parity
- full WebKit API parity
- broad Foundation emulation
- public APIs that resemble Apple APIs but do not match real Apple symbols

## Deferred SwiftUI Work

- general-purpose keyed diffing
- richer asset pipeline for `Image`
- broader background and shape styling system
- deeper `TextField` and text editing behavior
- full design-system polish for every control

## Deferred WebKit Work

- rich modern HTTP transport behavior
- browser editing UI
- text selection parity
- `news:` browsing support
- broad browser chrome
- persistent WebPage state with current visible-page HTML bytes and source/page-number identity
- exposing parser, address, navigation, or document-model helpers as public API

## Deferred Embedded Work

- persistent rendered page store backed by host-owned flash/storage
- flash-backed document and page indexes
- wake/sleep session restoration
- board-specific runtime integration inside reusable Tokmak targets

## Backlog Rules

- Add deferred work here when it is still useful but not part of the current milestone.
- Promote items into `Plan.md` only when they become active work.
- Remove items when they conflict with `Strategy.md` or no longer fit the hardware direction.
