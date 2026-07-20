<!-- Release notes for the next version. -->
<!-- Updated as work is done; consumed by scripts/create-release. -->

- Dev/CI now consume `lexd-lsp` and the tree-sitter grammar as conda packages
  from each producer repo's channel (conda-direct, shipit ADR-0077) instead of
  the `deps.json` + `fetch-deps` download bootstrap, which is retired. The
  end-user install path (`shared/lex-deps.json` + `lua/lex/binary.lua`) is
  unchanged.
