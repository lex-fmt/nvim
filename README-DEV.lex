Lex Neovim Plugin - Development Guide

This document covers the architecture and adaptation decisions for the Neovim plugin.
For user documentation, see README.lex.

1. Architecture

    The Neovim plugin follows the same architecture as VS Code: a thin client layer that delegates all logic to the lexd-lsp server via LSP and workspace/executeCommand.

    Core principle: No Lua-side language logic. All features are driven by LSP.

2. VS Code to Neovim Adaptations

    Some VS Code features require adaptation for Neovim's terminal-based UI.

    2.1. File Pickers

        VS Code uses native OS file dialogs via `vscode.window.showOpenDialog()`.

        Neovim approach:
        - Primary: Telescope integration when available (de facto standard)
        - Fallback: `vim.ui.input()` for path entry (works everywhere)

        Detection is automatic:
            local has_telescope, telescope = pcall(require, 'telescope.builtin')
            if has_telescope then
                -- Use telescope.find_files with custom attach_mappings
            else
                -- Fall back to vim.ui.input with path completion
            end
        :: lua ::
    2.2. Export Commands (Markdown, HTML, PDF)

        VS Code shows a save dialog for export destination.

        Neovim approach:
        - Default output path: same directory and base name as source, with new extension
        - Example: `notes.lex` exports to `notes.md`, `notes.html`, or `notes.pdf`
        - User can override via command argument: `:LexExportPdf ~/exports/doc.pdf`

    2.3. Completion UI

        VS Code uses `vscode.languages.registerCompletionItemProvider()`.

        Neovim approach:
        - LSP-native: All completions come from lexd-lsp via textDocument/completion
        - Works automatically with any completion plugin (nvim-cmp, coq, etc.)
        - Falls back to built-in `<C-x><C-o>` omnifunc if no plugin installed

        Path completion (@-trigger) is handled server-side in lexd-lsp, so it works
        identically across all editors.

    2.4. Notifications

        VS Code uses `vscode.window.showInformationMessage()` etc.

        Neovim approach:
        - Uses `vim.notify()` which integrates with nvim-notify if installed
        - Falls back to built-in message display otherwise

    2.5. Live HTML Preview

        VS Code uses WebviewPanel for inline preview.

        Neovim: Not available in terminal.
        - Feature is intentionally omitted
        - Users can use `:LexExportHtml` + external browser if needed

3. Commands

    All commands use the `:Lex` prefix for discoverability.

    Navigation:
        :LexNextAnnotation      Jump to next annotation (]a mapping)
        :LexPrevAnnotation      Jump to previous annotation ([a mapping)

    Editing:
        :LexInsertAsset         Insert asset reference at cursor
        :LexInsertVerbatim      Insert verbatim block from file
        :LexResolveAnnotation   Resolve annotation at cursor
        :LexToggleAnnotations   Toggle all annotations resolved/unresolved

    Export/Convert:
        :LexExportMarkdown [path]   Export to Markdown
        :LexExportHtml [path]       Export to HTML
        :LexExportPdf [path]        Export to PDF
        :LexConvertToLex            Convert current buffer (Markdown) to Lex

    Debug:
        :LexDebugToken          Show semantic token under cursor

4. Default Keymaps

    The plugin sets up these buffer-local mappings for .lex files:

        ]a      Go to next annotation
        [a      Go to previous annotation

    Additional mappings can be configured via lsp_config.on_attach.

5. Testing

    The test suite supports both minimal (no plugins) and full (Telescope + nvim-cmp) configurations.

    5.1. Running Tests

        cd editors/nvim
        ./test/run_suite.sh              # Run all tests
        ./test/run_suite.sh --minimal    # Run with bare Neovim (no plugins)
        ./test/run_suite.sh --full       # Run with Telescope + nvim-cmp

    5.2. Test Configurations

        Minimal config (test/minimal_init.lua):
        - Only nvim-lspconfig required
        - Tests vim.ui.input fallbacks
        - Tests built-in completion

        Full config (test/full_init.lua):
        - Includes Telescope and nvim-cmp
        - Tests Telescope file picker integration
        - Tests nvim-cmp completion display

    5.3. Test Structure

        test/
        ├── minimal_init.lua          # Minimal Neovim config
        ├── full_init.lua             # Full plugin config
        ├── fixtures/                 # Test documents
        │   ├── example.lex
        │   └── formatting.lex
        ├── test_*.lua                # Individual test files
        └── run_suite.sh              # Test runner

6. Plugin Structure

    lua/lex/
    ├── init.lua          # Main entry point, setup()
    ├── binary.lua        # Binary download/management
    ├── theme.lua         # Monochrome/native theme application
    ├── commands.lua      # User commands (export, import, etc.)
    ├── navigation.lua    # Annotation navigation
    └── debug.lua         # Debug utilities

7. LSP Execute Commands

    These commands are invoked via vim.lsp.buf.execute_command() or client:exec_cmd():

    Navigation:
        lex.next_annotation(uri, position) -> Location | null
        lex.previous_annotation(uri, position) -> Location | null

    Editing:
        lex.insert_asset(uri, position, assetPath) -> SnippetPayload
        lex.insert_verbatim(uri, position, filePath) -> SnippetPayload
        lex.resolve_annotation(uri, position) -> WorkspaceEdit | null
        lex.toggle_annotations(uri, position) -> WorkspaceEdit | null

    Conversion (via lex CLI, not LSP):
        lex convert --to markdown <file>
        lex convert --to html <file>
        lex convert --to pdf --output <out> <file>

8. Vendored Tree-sitter Queries

    The plugin ships its own copy of the Lex tree-sitter queries at
    `queries/lex/highlights.scm`, `injections.scm`, `folds.scm` and
    `textobjects.scm`. That copy — not the staged
    `resources/tree-sitter-lex/queries/` — is what
    `vim.treesitter.query.get("lex", ...)` actually reads at runtime: Neovim
    resolves `queries/<lang>/<name>.scm` off the runtimepath, the plugin root is
    on the runtimepath, and `resources/` never is.

    8.1. Why the copy stays

        `resources/tree-sitter-lex` is gitignored and produced by `shipit stage`
        out of the resolved pixi env, so it exists on a dev machine and in CI
        only. Users install this plugin as a plain git checkout — lazy.nvim and
        friends clone a tag — and have neither pixi nor the staged tree.
        `lua/lex/treesitter.lua` downloads the grammar tarball at runtime into a
        tempdir, compiles the parser, and deletes the tempdir, so the upstream
        queries never land anywhere durable.

        The committed `queries/lex/` is therefore the shipped artifact. Serving
        the queries from the staged location instead would remove the drift
        class below, but it would ship a plugin with no queries at all.

    8.2. The drift guard

        Vendoring costs one failure mode: change a query upstream in
        tree-sitter-lex, bump the `tree-sitter` pin in `pixi.toml`, and the
        plugin keeps serving the stale copy indefinitely, with no failure
        anywhere. Injection highlighting rots silently.

        `test/test_query_drift.lua` closes that hole. It runs in the normal test
        lane and asserts three things, all fail-closed:

        - the vendored and pinned-upstream file sets match, so an added or
          removed upstream query is drift too
        - each vendored file is byte-identical to its pinned upstream twin
        - the runtimepath resolves to the vendored file, so equality between the
          two copies says something about the query Neovim actually serves

        The test needs the staged tree, which `pixi run --locked test-full`
        produces via `./bin/shipit stage` before running the suite. On an
        unstaged checkout it FAILS rather than skipping — a drift check that
        quietly opts out is the bug it was written for.

        Re-syncing after an upstream query change is a copy, and the failure
        message hands you the command. Content drift names the single file that
        drifted, prints the diff, and prints a per-file `cp` with absolute
        paths — source is whichever pinned upstream tree the test resolved
        (`LEX_TREESITTER_PATH` if the lane exported it, else
        `resources/tree-sitter-lex/queries`, else the pixi env copy):

            cp /…/resources/tree-sitter-lex/queries/injections.scm /…/queries/lex/injections.scm

        :: sh ::

        File-set drift has no single copy to suggest, so it names the queries
        instead: vendor the ones reported `not vendored`, delete the ones
        reported `no longer upstream`.
