- Bump the `tree-sitter` grammar pin to `0.12.0`, the first release whose conda
  payload carries `tree-sitter-lex.wasm` for the editor consumers. nvim keeps
  compiling the staged C `src/` into a parser and does not load the wasm; it
  arrives as part of the whole-directory `share/tree-sitter` stage.
