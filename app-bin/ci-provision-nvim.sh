#!/usr/bin/env bash
# Provision a recent neovim EDITOR for the shipit test lane.
#
# wf-checks runs the test lane as `pixi run --locked test-full` on a hosted
# runner where nothing outside pixi exists. The conda-forge `neovim` package is
# the pynvim CLIENT library, NOT the editor, so the editor cannot ride the pixi
# env — it is fetched here instead (the fleet's "self-provision inside the lane"
# pattern). lexd-lsp and the tree-sitter grammar do NOT need this: they arrive
# as conda packages in the pixi env (conda-direct, ADR-0077) — lexd-lsp used in
# place off the env's bin/, the grammar staged by `shipit stage`.
#
# The headless test harness (test/run_tests.sh) drives `nvim --headless -l
# <script>.lua`, and `-l` (execute a Lua script) needs neovim >= 0.9 — the pin
# below is a recent stable well past that floor. Idempotent: a second run with
# the editor already unpacked is a no-op.

set -euo pipefail

NVIM_VERSION="${NVIM_VERSION:-v0.12.4}"
# Anchor the editor under the pixi repo root when available, so the destination
# here and the PATH the `test-full` task prepends ($PIXI_PROJECT_ROOT/.nvim/bin)
# always agree regardless of the cwd the task was invoked from; fall back to
# $PWD for a standalone (non-pixi) run.
DEST="${NVIM_DEST:-${PIXI_PROJECT_ROOT:-$PWD}/.nvim}"

if [ -x "$DEST/bin/nvim" ]; then
	echo "neovim already provisioned: $("$DEST/bin/nvim" --version | head -n 1)"
	exit 0
fi

# Map the host OS and arch to neovim's release asset naming (v0.11+ uses
# nvim-<os>-<arch>.tar.gz). CI runs this lane on linux; OS detection also keeps
# it runnable on a macOS developer laptop (osx-arm64 is a pixi platform).
case "$(uname -s)" in
Linux) os=linux ;;
Darwin) os=macos ;;
*)
	echo "ci-provision-nvim: unsupported OS $(uname -s)" >&2
	exit 1
	;;
esac

case "$(uname -m)" in
x86_64 | amd64) arch=x86_64 ;;
aarch64 | arm64) arch=arm64 ;;
*)
	echo "ci-provision-nvim: unsupported arch $(uname -m)" >&2
	exit 1
	;;
esac

asset="nvim-${os}-${arch}.tar.gz"
url="https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/${asset}"

echo "Fetching neovim ${NVIM_VERSION} (${asset})"
mkdir -p "$DEST"
curl -fsSL "$url" | tar -xz -C "$DEST" --strip-components=1

"$DEST/bin/nvim" --version | head -n 1
echo "Provisioned neovim to $DEST/bin/nvim"
