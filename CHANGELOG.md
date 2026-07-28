<!-- generated - do not edit; fragments live in CHANGELOG/ (`shipit changelog render` regenerates this file) -->

# Changelog

## Unreleased

- Dev/CI now consume `lexd-lsp` and the tree-sitter grammar as conda packages
  from each producer repo's channel (conda-direct, shipit ADR-0077) instead of
  the `deps.json` + `fetch-deps` download bootstrap, which is retired. The
  end-user install path (`shared/lex-deps.json` + `lua/lex/binary.lua`) is
  unchanged.
- The test lane now fails when the vendored `queries/lex/*.scm` copies drift
  from the pinned upstream grammar's queries (`test/test_query_drift.lua`).
  nvim resolves queries off the runtimepath, so the vendored copies — not the
  staged `resources/tree-sitter-lex/queries/` — are what the plugin actually
  serves; nothing checked that they still matched upstream.
- Remove the last residue of the retired `arthur-debert/release` tooling, all of
  which still presented itself as the convention:
  - the root `UNRELEASED.md` (its notes now live in `CHANGELOG/unreleased-*.md`,
    the only form the release reads — a cut with notes only in `UNRELEASED.md`
    refused as empty);
  - the `/bin/*` `.gitignore` block, which silently ignored any new file under
    `bin/`, including one a `shipit install` reconcile writes;
  - `bin/pr-loop-guard`, a `PreToolUse` hook that denied `gh pr create` unless a
    sentinel was armed by a `gh-pr-review-loop` skill this repo no longer has;
  - `.claude/IMPORTANT-RELEASE.md`, which pointed agents at `release-core`
    commands that do not exist here, and was the only thing `CLAUDE.md`
    imported — so a session got that playbook and never `AGENTS.md`;
  - `.github/workflows/on-upstream-released.yml`, the cascade receiver calling
    `arthur-debert/release`'s retired `cascade-handler.yml@v3`. nvim's artifact
    pins are consumer-owned and bumped by hand.
- CI and releases now run on shipit: the checks workflow runs the declared
  `lint` and `test` lanes, and the release is notes-only — the tag plus a
  gh-release carrying the rolled notes.
- Bump the `tree-sitter` grammar pin to `0.12.0`, the first release whose conda
  payload carries `tree-sitter-lex.wasm` for the editor consumers. nvim keeps
  compiling the staged C `src/` into a parser and does not load the wasm; it
  arrives as part of the whole-directory `share/tree-sitter` stage.

## 0.12.3 - 2026-06-20

- Download lexd-lsp and compile the tree-sitter parser into resources/ instead of bin/

## 0.12.2 - 2026-06-20

- test(binary): cover ensure_binary path-as-version short-circuit, nil/empty version guard, unsupported-OS and arch-fallback branches

## 0.12.1 - 2026-06-16

- ci: migrate release reusable-workflow callers from @v2 to @v3
Add unit tests for the theme module (native/monochrome apply + dispatch)

## 0.12.0 - 2026-06-03

Smart paste: re-anchor pasted text to the caret's structural context via the lexd-lsp lex/preparePaste request (#82)

## 0.11.1 - 2026-06-01

- Migrate changelog handling to the fragment-directory model
  (arthur-debert/release#201). Future entries go in
  CHANGELOG/unreleased-<slug>.md fragments via `bin/changelog add`.


## v0.10.4 (2026-05-21)

- Cascade release: upstream tree-sitter-lex released v0.11.0.

## v0.10.1 (2026-05-17)

### Changed

- Bumps `lexd-lsp` pin v0.12.0 → v0.13.0
  ([lex v0.13.0 release](https://github.com/lex-fmt/lex/releases/tag/v0.13.0)).
  This brings in the bare-as-blessed label namespace model
  ([lex#584](https://github.com/lex-fmt/lex/issues/584)) and the
  wire-v2 reverse-hook surface
  ([lex#583](https://github.com/lex-fmt/lex/issues/583)). User-facing
  changes flow through standard LSP responses:
    - **Label-policy diagnostics.** `:: doc.foo ::` (reserved-forbidden)
      and `:: lex.unknown ::` (unregistered canonical) now surface via
      `vim.diagnostic` with codes `forbidden-label-prefix` /
      `unknown-lex-canonical`.
    - **Quickfix code action.** Code actions
      (`vim.lsp.buf.code_action()`) on a `doc.*` site offer "Rewrite
      `doc.table` to `table`" / `doc.image` → `image` etc. for the
      four curated mappings, plus a generic "strip `doc.` prefix"
      fallback.
    - **Hover form-classification.** Hovering a label site shows
      "Shortcut for `lex.metadata.author`" / "Prefix-stripped form of
      `lex.metadata.author`" / "Community label" depending on the
      source spelling.
    - **Permissive parse for diagnostics.** A `:: doc.foo ::` in a
      file no longer blanks out the rest of the LSP surface — the
      offending label gets a diagnostic in place and other features
      keep working.
- Bumps `comms` submodule to `2238b40`. **Required** for the lex v0.13.0
  bump: comms#43 flipped benchmark fixtures off `doc.note` →
  `test.note`, and nvim's LSP tests load those fixtures via
  `test/test_lsp_*.lua`. Without the bump, strict `NormalizeLabels` in
  v0.13.0 rejects the fixtures at parse time.

## v0.10.0 (2026-05-13)

### Added

- **`:LexExtractToInclude`**
  ([lex#498](https://github.com/lex-fmt/lex/issues/498)). New
  range-capable user command that splits the visual selection out
  into a new include file referenced via
  `:: lex.include src="…" ::`. Invoke from visual mode
  (`:'<,'>LexExtractToInclude`); a `vim.ui.input` prompt asks for the
  target include path (relative to the includes root), and the LSP
  server in
  [lex v0.12.0](https://github.com/lex-fmt/lex/releases/tag/v0.12.0)
  validates + builds the WorkspaceEdit. Server `invalid_params`
  errors (URL scheme, root escape, existing target, missing parent
  dir, parse failures) surface via `vim.notify(level=ERROR)` carrying
  the typed `ExtractError` message verbatim.

### Changed

- Bumps `lexd-lsp` pin v0.11.0 → v0.12.0.
- `vim.lsp.util.apply_workspace_edit` silently no-ops the
  `TextDocumentEdit` targeted at a freshly-`CreateFile`'d URI (same
  gotcha vscode's `applyEdit` has). The extract wrapper walks the
  WorkspaceEdit by hand: writes each `CreateFile` target's content
  via `vim.fn.writefile`, then hands the remaining host edits to the
  standard `apply_workspace_edit` path.

### Fixed

- `LexExtractToInclude` now uses `opts.range > 0` as the gate so a
  normal-mode invocation can't accidentally operate on stale
  `'<`/`'>` marks left from a prior visual selection.
- Linewise visual (`V`) selections set `'>` column to
  `v:maxcol = 2147483647`; the old `+1` step overflowed and the
  server rejected the range. Now clamps the end column to the
  actual byte length of the end line.

## v0.9.0 (2026-05-10)

### Added

- Extension trust prompt. When `lexd-lsp` boots a workspace with a
  `[labels]` namespace whose subprocess handler hasn't been pinned in
  `<workspace>/.lex/trust.json`, the server fires a `lex/trustRequest`
  custom request and the plugin renders a synchronous
  `vim.fn.confirm` modal with **Trust** / **Deny** buttons (Deny is
  the default; Esc / cancel maps to Deny — fail-closed). The modal
  shows the namespace name, schema source (lex.toml `[labels]`
  entry, local schema directory, or cached fetch URI), command
  string, and declared capability set. The user's reply is fed
  back to the trust gate and pinned for subsequent sessions. Pairs
  with `lexd-lsp` v0.11+ which adds the trust-request forwarding
  (lex-fmt/lex#549). Part of the γ phase of the extension system
  (lex-fmt/lex#516).
- New integration test (`test/test_lsp_trust_prompt.lua`) covering:
  - the `trust_prompt.handle()` contract — Trust → trusted, Deny →
    denied with reason, cancelled (Esc / `confirm=0`) → also denied
    (fail-closed) — with `vim.fn.confirm` patched so the test
    captures the user-facing prompt body
  - `lex.setup()` wiring — with `lspconfig` / `lspconfig.configs`
    stubbed via `package.loaded`, asserts that the plugin
    registers `trust_prompt.handle` as the
    `lsp_config.handlers["lex/trustRequest"]` value, and that a
    user-supplied override is preserved (not clobbered).

### Changed

- Bumped `lexd-lsp` pin from v0.10.6 to v0.11.0. Picks up the
  extension dispatch + trust-prompt forwarding + boot-serialization
  wiring this plugin's trust-prompt handler depends on. See lex-fmt/lex
  CHANGELOG `[0.11.0]` for the full surface.

## v0.8.4 (2026-05-07)

### Changed

- Bumped `lexd-lsp` pin from v0.10.5 to v0.10.6. Picks up the LSP
  position UTF-16 column fix: inline tokens and goto-definition /
  find-references targets now land on the correct character even when
  the line contains non-ASCII characters like `→`. Previously the LSP
  was sending UTF-8 byte offsets where UTF-16 code-unit offsets were
  expected, so any line with such a character had downstream tokens
  shifted right by `len_utf8 - len_utf16` per occurrence.
- Bumped `comms` submodule pin to v0.16.1 and regenerated
  `lua/lex/theme_data.lua`. In the **monochrome theme** (the default,
  `setup({ theme = "mono" })`), reference inlines now render with
  **bold** instead of underline. Underline reads as "follow this link"
  and conflicted with the LSP `documentLink` decoration; bold matches
  the way references read in printed text. The **native theme** path
  (`setup({ theme = "native" })`) is unchanged — it links references
  to `@markup.link` so references inherit whatever style the user's
  colorscheme assigns to that group, which is the design intent of the
  native mode.

## v0.8.3 (2026-05-07)

### Changed

- Bumped `lexd-lsp` pin from v0.10.2 to v0.10.5. Two LSP-side fixes for the
  document-link surface (`textDocument/documentLink`): link ranges are now
  scoped to the `[bracketed]` reference instead of the containing
  paragraph or title line, and references in section headings (e.g.
  `1. See [./handlers.lex] for details`) now also produce links — the LSP
  was previously dropping them silently.

## v0.8.2 (2026-05-05)

### Changed

- Bumped `lexd-lsp` pin from v0.10.1 to v0.10.2. Picks up the include-resolver security hardening: `FsLoader` now defends against arbitrary-file-read via symlink path traversal (canonicalizes both the requested path and the resolution root, then verifies the canonical target sits under the canonical root); rejects non-regular files (FIFOs, sockets, devices) before reading; enforces a configurable per-file size cap (default 10 MiB) and total-includes cap (default 1000); rejects platform-absolute include `src` (`C:\foo`, `\\server\share`) up front. Three new diagnostic codes are surfaced: `include-total-exceeded`, `include-file-too-large`, `include-absolute-path`. (lex-fmt/lex#502, #503, #504)

## v0.8.1 (2026-05-04)

### Changed

- Diagnostics published by `lexd-lsp` now render visibly in the buffer by default — `virtual_text`, `signs`, `underline`, and `severity_sort` are turned on inside `on_attach`. Previously the diagnostics arrived (visible to `:lua print(vim.inspect(vim.diagnostic.get(0)))`) but rendered nothing on screen unless the user had configured `vim.diagnostic.config(...)` themselves. The config is namespace-scoped to `lexd-lsp` so it does not affect other language servers attached to the same nvim. Highlight groups, sign characters, and message formatting are deliberately left to the user's colorscheme — Lex-themed diagnostics (monochrome intensity tiers, custom sign chars) are a separate opt-in design. (#30)
- Bumped `lexd-lsp` pin from v0.10.0 to v0.10.1. Picks up the fix that points the `include-not-found` diagnostic at the offending `:: lex.include src=… ::` annotation instead of the document head — the squiggle now lands where the user expects it, particularly important in docs with multiple includes. (lex-fmt/lex#500)

## v0.8.0 (2026-05-04)

### Changed

- Bumped `lexd-lsp` pin from v0.8.8 to v0.10.0. Adds the `lex.include` annotation surface in the editor: real-time include diagnostics (broken paths, cycles, depth-exceeded, root-escape, container-policy violations, etc.) on every edit, goto-definition that jumps from `:: lex.include src="chapter.lex" ::` into the target file, and a hover preview that shows the resolved path plus the first non-blank lines of the target. No editor-side configuration required — the LSP handles include resolution from the host's `[includes]` config (with sensible defaults).
- Bumped `comms` submodule to v0.16.0 (canonical `lex.include` element doc + fixture set + formal reservation of the `lex.*` annotation namespace).

### Fixed

- CI: handle the new arthur-debert/release@v1 tarball layout (lex v0.10.0+ packages binaries under `<name>-<target>/` instead of at the top level). Locate the binary by name post-extract so this works for both layouts. (#29)

## v0.7.10 (2026-05-02)

### Changed

- Lex Monochrome theme colors are now resolved at generate time, matching the strategy used by the vscode and zed editor packages. `app-bin/gen-theme.py` emits `lua/lex/theme_data.lua` with per-mode `PALETTE` and `RULES` tables carrying absolute hex values pre-resolved from the canonical intensity/background tiers in `comms/shared/theming/lex-theme.json`. The `apply_monochrome` runtime path picks the table by `vim.o.background` and applies entries directly — no `colors[rule.intensity]` indirection. No visual change; same hex values, resolved once at generate time instead of at every apply. (#26, #27)
- Bumped `comms` submodule to v0.15.0 (canonical Lex monochrome theme + EDITORS.lex parity reference + `:: notes ::` annotation samples).
- Bumped `tree-sitter` pin from v0.9.1 to v0.10.1 in `shared/lex-deps.json`. Picks up the embedded-grammars manifest, the new quarterly grammar-bump workflow, and the comms catch-up. Vendored `queries/lex/*.scm` already match the v0.10.1 tarball — no query sync needed.
- Repo onboarded to the canonical lex-fmt CI standardization: `.github/CODEOWNERS` and `.github/workflows/copilot-review.yml` for auto-trigger Copilot review on PRs. (#25)

## v0.7.9 (2026-04-26)

- Strengthened the tree-sitter injection test to assert all five fixture
  languages (python, javascript, json, rust, bash), validate that
  `@injection.content` ranges are non-empty and inside the buffer, and
  reject any injection produced for plain (un-annotated) verbatim blocks.
- Fixed a stale `M.version` constant that had drifted from the released
  tag, and taught `scripts/create-release` to bump it automatically.

## v0.7.8 (2026-04-25)

### Changed

- Bumped pinned LSP version to v0.8.8. Picks up the "Add missing footnote definition" quickfix (lex-fmt/lex#463): when a footnote reference like `[1]` has no matching definition, the LSP now offers a code action that inserts the definition into an existing or new `:: notes ::` block. Available via `vim.lsp.buf.code_action()` — no plugin code change required.

### Fixed

- `queries/lex/highlights.scm`: synced to match tree-sitter v0.9.1 grammar. The vendored query still referenced the old `footnote_reference` node, which v0.9.0 of tree-sitter-lex renamed to `annotation_reference` (alongside the new `[::label]` syntax). `vim.treesitter.start` errored with `Invalid node type "footnote_reference"` whenever tree-sitter highlighting was enabled. Bug was latent on `main` since v0.7.7, surfaced (not introduced) by the v0.8.8 bump.

## v0.7.7 (2026-04-24)

### Changed

- Bumped pinned LSP version to v0.8.7 (picks up the comms v0.14.0 spec content).
- Bumped pinned tree-sitter grammar to v0.9.1 (picks up the new `[::label]` annotation reference syntax and directly-nested inline formatting markers).

## v0.7.6 (2026-04-22)

### Changed

- Bumped pinned LSP version to v0.8.5. Picks up two `lex-analysis` diagnostic fixes from lexd-lsp:
  - `missing-footnote` no longer false-positives on numbered references in a table cell when the resolving list is the table's own positional footnote list (lex-fmt/lex#460).
  - `table-inconsistent-columns` correctly accounts for `^^` rowspan carry-over when computing effective row width (lex-fmt/lex#458).
