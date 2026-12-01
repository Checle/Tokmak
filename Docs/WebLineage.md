# Web Lineage

This note records where Tokmak's Web work comes from, without making the imported prototype an architectural cage.

## Direction

The imported `Web` work was a useful kickoff: it gave Tokmak a small browser prototype, early HTML behavior, and a path to render Web content through SwiftUI-like views. It is not the final concept model.

The durable architecture is:

- public `WebView` and `WebPage`, shaped like Apple's SwiftUI WebKit surface
- maximum practical browser implementation in literal or lightly adapted W3C `libwww` `.c`
- clean SwiftUI-style view/state implementation in Swift only where `WebView` / `WebPage` require it
- e-paper page rendering and flash-friendly state preservation as first-class design constraints
- simple HTML element styling in the WorldWideWeb spirit
- early Web / HTML <= 1.0 simplicity in the spirit of Berners-Lee's work
- editing pages by default when their source supports `PUT`, saving back to
  that same source; sources without write support remain read-only

Do not keep imported prototype concepts just because they exist. `HyperManager`, `HyperDocument`, `PageContent`, `PageBlock`, navigation snapshots, and similar local extraction types are migration details. They may be deleted, collapsed, or replaced whenever the `WebView` / `WebPage` API and the libwww-backed implementation become cleaner without them.

## References

Use references in this order:

1. W3C Line Mode Browser and `libwww`
2. Apple's public SwiftUI WebKit surface for `WebView` / `WebPage`
3. Tim Berners-Lee WorldWideWeb as historical spirit and a source of early-Web behavior
4. WorldWideWeb specifically for its simple HTML element styling mechanism
5. Arena only as a secondary implementation reference

When upstream says `WWW` or `www`, Tokmak says `Web` or `web` at local boundaries.

## C And Swift Boundary

C owns browser semantics where libwww already has them:

- URL/request/access handling
- protocol modules
- SGML/HTML parsing
- anchors and history where practical
- stream and format conversion

WorldWideWeb's simple element-to-style mechanism is the preferred styling reference for early HTML rendering. Do not keep wider WorldWideWeb prototype architecture unless it remains simpler than libwww plus `WebView` / `WebPage`.

Like Berners-Lee's first browser, the reader is an editor wherever the source
can be written. There is no separate edit-mode prerequisite: a writable source
is editable by default, and saving sends the changed page back with `PUT`.
When the source cannot accept writes, the page remains read-only.

Swift owns only the SwiftUI/WebKit-facing shape:

- `WebView` as a normal SwiftUI-style `View`
- `WebPage` as the observable browser object
- state needed by the view model
- minimal render values needed to express loaded Web content as SwiftUI views

Swift should not reimplement libwww architecture for style. If a feature cannot be expressed cleanly through `WebView`, `WebPage`, and normal SwiftUI view patterns, leave it out until the model is clear.

## E-Paper State

The e-paper browser is page-oriented, not scroll-oriented.

The restart path should be:

1. Restore `WebPage` state.
2. Render the current visible page/sheet from compact stored state.
3. Defer network access, full source parsing, or whole-document layout until navigation requires it.

The current visible sheet may be stored as standalone HTML bytes for the known render profile, plus source identity and page position. Moving to another page is normal browser navigation through the source/cache/protocol path.

## `web:` Text Sources

The app's `web:` URI has two text sources: an empty suffix reads text MIME
records from the primary card, and a domain suffix reads that domain's DNS TXT
records. Pass the ordered text records to the Web tab and draw a simple
separator between them; a single record renders directly with no extra
structure. Skip non-text card records. For DNS, join the character strings
inside each TXT record directly, then keep separate TXT records as separate
items so the renderer can show the same separator.

This is a content rule, not a source implementation. Newton's Pico W host has
IPv4 sockets and address resolution through its WASI Preview 1 socket
extension, but no DNS TXT-query or primary-card/NFC API. The host needs those
record sources before the URI can fetch live records.

## Working Rules

- Keep the public browser API small: `WebView` and `WebPage`.
- Prefer deleting prototype concepts over preserving them with new wrappers.
- Prefer literal or lightly adapted libwww `.c` over Swift rewrites of browser machinery.
- Use Swift only for clean SwiftUI/WebKit view and state implementation.
- Do not introduce new central browser nouns without checking libwww, Line Mode Browser, Apple WebKit, and the user.
- Keep platform, board, POSIX, and storage policy outside Tokmak's reusable browser model.
