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
