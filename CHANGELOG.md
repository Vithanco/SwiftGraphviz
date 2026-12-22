# Changelog

What changes for people who build on SwiftGraphviz. Versions up to 0.9.2 are
described on [GitHub](https://github.com/Vithanco/SwiftGraphviz/releases).

## Unreleased

- WebAssembly builds need no `GRAPHVIZ_WASM=1` any more, and work with the regular Swift SDK for WebAssembly as well as the embedded one.

## 0.10.0

- New `withLayout(of:engine:)`: lay out DOT without the C functions. It frees the graph afterwards, returns Graphviz's warnings instead of printing them, and throws its reason when it fails.
- Go through a graph in Swift: `nodes`, `edges`, `subgraphs`, an edge's `tail` and `head`, every `name`, and attributes with `get`. `hasArrowHead` and `hasArrowTail` say which arrows were drawn.
- `GVLayoutEngine` gains `circo`, `osage`, `patchwork` and `sfdp`, and can be made from Graphviz's name for an engine. `GraphvizError` gains `invalidDOT` and `layoutFailed`, and `GVEdgeParameters` gains `id`, `color` and `penwidth`. A `switch` over any of them needs the new cases.
- `EdgeLayout` throws `noPath` for an edge without a path, for example with `splines=none`, instead of ending the program. `arrowHead` and `arrowTail` are `nil` then.
