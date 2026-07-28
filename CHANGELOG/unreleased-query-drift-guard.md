- The test lane now fails when the vendored `queries/lex/*.scm` copies drift
  from the pinned upstream grammar's queries (`test/test_query_drift.lua`).
  nvim resolves queries off the runtimepath, so the vendored copies — not the
  staged `resources/tree-sitter-lex/queries/` — are what the plugin actually
  serves; nothing checked that they still matched upstream.
