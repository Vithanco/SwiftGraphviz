# Changelog

What changes for people who build on SwiftGraphviz. Versions up to 0.9.2 are
described on [GitHub](https://github.com/Vithanco/SwiftGraphviz/releases).

## Unreleased

## 0.9.3

- New `withLayout(of:engine:)`: lay out DOT without the C functions. It frees the graph afterwards, returns Graphviz's warnings instead of printing them, and throws its reason when it fails.
- `GVLayoutEngine` gains `circo`, `osage`, `patchwork` and `sfdp`, and can be made from Graphviz's name for an engine. `GraphvizError` gains `invalidDOT` and `layoutFailed`. A `switch` over either needs the new cases.
