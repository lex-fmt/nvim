@AGENTS.md

# Releasing

nvim's release surface is NOTES-ONLY (`.shipit.toml` `[artifacts.nvim]`): the tag plus a gh-release carrying the rolled notes — no build, no bundle, no platform matrix. Cut one by dispatching `.github/workflows/shipit-release.yml` (`stage: full`, `version:` a semver or a bump word); `prepare` writes the tag and rolls `CHANGELOG/`, `publish` creates the gh-release. The tag is the version authority — `lua/lex/init.lua`'s `M.version` is a projection `prepare` rewrites.

Every user-visible change needs a `CHANGELOG/unreleased-<slug>.md` fragment: the cut REFUSES an empty release. `CHANGELOG.md` is generated from those fragments (`pixi run changelog render`) — never hand-edit it.

nvim is a LEAF — nothing depends on it, so no release cascade fires from here, and nothing bumps its pins for it either. It CONSUMES `lexd-lsp` and the tree-sitter grammar as conda packages (`.shipit.toml` `[artifact-deps]`); those versions are consumer-owned, bumped by hand in `pixi.toml`'s `[feature.shipit-artifacts.dependencies]` and then re-locked.
