# Web Refactor

The refactor goal is to reduce Tokmak's browser concept maze. The final shape should be a small Apple-compatible `WebView` / `WebPage` surface over a mostly C browser substrate derived from W3C Line Mode Browser and `libwww`.

Basically, what we want is a port of the W3C Command Line Browser to SwiftUI inspired by how Berners-Lee did the styling initially.

The imported WorldWideWeb Swift port is a prototype starting point, not the model to preserve. The WorldWideWeb idea worth carrying forward deliberately is its simple HTML element styling mechanism, plus Berners-Lee WorldWideWeb spirit: early HTML, simple documents, local reading, low complexity.

## Non-Negotiables

- Public API is `WebView` and `WebPage` only, as a strict useful subset of Apple's SwiftUI WebKit surface.
- Browser machinery should live in `.c` wherever `libwww` already owns the semantics.
- Swift code should be written only where a clean SwiftUI/WebKit view/state implementation requires it.
- Do not add target switches or board-specific behavior to WebKit or app code.
- If a feature cannot be expressed cleanly in SwiftUI view patterns, omit it for now.

## What To Shake Off

The following current names are not architecture commitments:

- `HyperManager`
- `HyperDocument`
- `WindowState`
- `NavigationSnapshot`
- `PageContent`
- `PageBlock`
- current Swift parser, search, and serialization helper shapes

They can remain temporarily while the prototype runs, but they should not receive new conceptual weight. Prefer deleting, collapsing, or replacing them when libwww plus `WebView` / `WebPage` give a cleaner path.

## Reference Order

1. W3C Line Mode Browser and `libwww`
2. Apple's public SwiftUI WebKit API names
3. Berners-Lee WorldWideWeb spirit: early HTML, simple documents, local reading, low complexity
4. Tim Berners-Lee WorldWideWeb as historical spirit and a source of early-Web behavior
5. Arena as a secondary display/history reference only

Upstream `WWW` / `www` maps to local `Web` / `web`.

## C Substrate

Move the maximum possible browser mass into C:

- request/load lifetime
- URL and access dispatch
- file and HTTP protocol modules
- SGML/HTML parsing
- anchors, links, and history where practical
- stream and conversion machinery

Prefer literal or lightly adapted libwww files over Swift translations. Swift should call into the substrate through a narrow `CHyperText` boundary and receive only the data needed for SwiftUI presentation and `WebPage` state.

## SwiftUI Layer

Swift should implement the UI-facing layer in normal SwiftUI fashion:

- `WebView` is a `View`.
- `WebPage` owns observable browser state.
- rendering is expressed as small SwiftUI view values.
- e-paper page controls and visible-sheet rendering are modeled as view/state behavior, not as imported browser-controller objects.

No Swift-side browser framework should be invented around old prototype names.

## E-Paper Persistence

The browser is a reader for slow-refresh, low-power displays.

Persist:

- current source identity
- current visible sheet or page bytes
- current page position
- enough `WebPage` state to render immediately after wake

Do not require reparsing a long document from the beginning after wake. Source reloading or full layout can happen later when the user navigates.

## Refactor Order

1. Keep the current WebView working.
2. Stop adding behavior to prototype concepts.
3. Move load/access/parser behavior toward libwww `.c`.
4. Collapse Swift browser state into `WebPage` where it is public-state relevant.
5. Express rendering as clean SwiftUI views.
6. Add current-sheet serialization for e-paper wake.
7. Delete prototype concepts once they no longer carry behavior.

## Consultation Gates

Ask before adding:

- a new central browser model type
- public API beyond Apple's `WebView` / `WebPage` subset
- a Swift replacement for behavior available in libwww `.c`
- a persistence format that becomes more than internal restart state
