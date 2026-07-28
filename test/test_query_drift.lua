-- Test: the vendored tree-sitter queries match the pinned upstream ones.
--
-- WHY THIS EXISTS (INJ001-WS05)
--
-- The plugin keeps its own copy of the Lex queries at `queries/lex/*.scm`, and
-- THAT copy is what `vim.treesitter.query.get("lex", ...)` reads at runtime:
-- the plugin root sits on the runtimepath, and nvim resolves
-- `queries/<lang>/<name>.scm` off the runtimepath, never off
-- `resources/tree-sitter-lex/`. The staged upstream tree is a build input (the
-- C sources get compiled into the parser); it is not on the runtimepath.
--
-- WHY THE VENDORED COPY STAYS (the judgment call the issue leaves open)
--
-- `resources/tree-sitter-lex` is gitignored and produced by `shipit stage` out
-- of the resolved pixi env, so it exists on a dev machine and in CI only. Users
-- install this plugin as a plain git checkout (lazy.nvim et al. clone a tag) and
-- have neither pixi nor the staged tree; `lua/lex/treesitter.lua` downloads the
-- grammar tarball at runtime into a tempdir, compiles the parser, and deletes
-- the tempdir — the queries never land anywhere durable. So the committed
-- `queries/lex/` IS the shipped artifact, and dropping it in favour of the
-- staged copy would ship a plugin with no queries at all. Vendoring stays;
-- this test is the guard that makes it honest.
--
-- WHAT DRIFTS AND HOW IT BREAKS
--
-- Nothing used to compare the two copies. Change `queries/injections.scm`
-- upstream in tree-sitter-lex, bump the `tree-sitter` pin here, and the plugin
-- keeps serving the stale copy forever — injection highlighting silently rots
-- with no failure anywhere. This test fails that case.
--
-- It checks three things, all fail-closed:
--   1. the file SETS match (an upstream query added or removed is drift too);
--   2. each vendored file is byte-identical to its pinned upstream twin;
--   3. the runtimepath actually resolves to the vendored file — so the two
--      copies being equal means the served query is correct, rather than being
--      a coincidence about two files nvim never reads.
--
-- Requires the staged upstream tree. `pixi run --locked test-full` runs
-- `./bin/shipit stage` first and exports LEX_TREESITTER_PATH; a bare
-- `bash run_tests.sh` on an unstaged checkout FAILS on purpose rather than
-- skipping — a drift check that quietly opts out is the bug it was written for.

local script_path = debug.getinfo(1).source:sub(2)
local test_dir = vim.fn.fnamemodify(script_path, ":p:h")
local plugin_dir = vim.fn.fnamemodify(test_dir, ":h")
vim.opt.rtp:prepend(plugin_dir)

local function fail(msg)
  print("TEST_FAILED: " .. msg)
  vim.cmd("cquit 1")
end

--- Canonical absolute path, so runtimepath hits and constructed paths compare.
--- @param path string
--- @return string
local function canonical(path)
  return vim.fn.resolve(vim.fn.fnamemodify(path, ":p"))
end

--- Read a file as raw bytes.
--- @param path string
--- @return string|nil contents, string|nil err
local function read_bytes(path)
  local handle, err = io.open(path, "rb")
  if not handle then
    return nil, tostring(err)
  end
  local contents = handle:read("*a")
  handle:close()
  return contents
end

--- Sorted list of `*.scm` basenames in a directory.
--- @param dir string
--- @return string[]
local function scm_names(dir)
  local names = {}
  for _, path in ipairs(vim.fn.glob(dir .. "/*.scm", false, true)) do
    table.insert(names, vim.fn.fnamemodify(path, ":t"))
  end
  table.sort(names)
  return names
end

-- Locate the pinned upstream queries. LEX_TREESITTER_PATH is what the test lane
-- exports; the other two are the same tree reached directly, for a laptop run
-- that staged (resources/) or merely resolved the env (.pixi/) without staging.
local candidates = {}
local staged = vim.env.LEX_TREESITTER_PATH
if staged and staged ~= "" then
  table.insert(candidates, staged .. "/queries")
end
table.insert(candidates, plugin_dir .. "/resources/tree-sitter-lex/queries")
table.insert(candidates, plugin_dir .. "/.pixi/envs/default/share/tree-sitter/queries")

local upstream_dir
for _, candidate in ipairs(candidates) do
  if vim.fn.isdirectory(candidate) == 1 then
    upstream_dir = candidate
    break
  end
end

if not upstream_dir then
  fail(
    "no pinned upstream queries found; run `./bin/shipit stage` (or `pixi run --locked test-full`) first. Looked in: "
      .. table.concat(candidates, ", ")
  )
end

print("TEST_PASSED: Pinned upstream queries found at " .. upstream_dir)

local vendored_dir = plugin_dir .. "/queries/lex"
if vim.fn.isdirectory(vendored_dir) == 0 then
  fail("vendored query directory missing: " .. vendored_dir)
end

-- 1. The file sets must match exactly, both directions.
local upstream_names = scm_names(upstream_dir)
local vendored_names = scm_names(vendored_dir)

if #upstream_names == 0 then
  fail("pinned upstream queries directory has no *.scm files: " .. upstream_dir)
end

local upstream_set = {}
for _, name in ipairs(upstream_names) do
  upstream_set[name] = true
end
local vendored_set = {}
for _, name in ipairs(vendored_names) do
  vendored_set[name] = true
end

local missing = {} -- upstream has it, we do not vendor it
local extra = {} -- we vendor it, upstream dropped it
for _, name in ipairs(upstream_names) do
  if not vendored_set[name] then
    table.insert(missing, name)
  end
end
for _, name in ipairs(vendored_names) do
  if not upstream_set[name] then
    table.insert(extra, name)
  end
end

if #missing > 0 or #extra > 0 then
  local parts = {}
  if #missing > 0 then
    table.insert(parts, "not vendored: " .. table.concat(missing, ", "))
  end
  if #extra > 0 then
    table.insert(parts, "no longer upstream: " .. table.concat(extra, ", "))
  end
  fail("vendored queries/lex/ drifted from the pinned upstream file set (" .. table.concat(parts, "; ") .. ")")
end

print("TEST_PASSED: Query file sets match (" .. table.concat(vendored_names, ", ") .. ")")

-- 2 + 3. Each vendored file is the one the runtimepath serves, and is
-- byte-identical to its pinned upstream twin.
for _, name in ipairs(vendored_names) do
  local vendored_path = vendored_dir .. "/" .. name
  local upstream_path = upstream_dir .. "/" .. name

  local found = vim.api.nvim_get_runtime_file("queries/lex/" .. name, true)
  if #found == 0 then
    fail("runtimepath serves no queries/lex/" .. name .. " — nvim would find no query at all")
  end
  if canonical(found[1]) ~= canonical(vendored_path) then
    fail(
      "runtimepath serves "
        .. canonical(found[1])
        .. " for queries/lex/"
        .. name
        .. ", not the vendored "
        .. canonical(vendored_path)
        .. " — comparing the vendored copy would prove nothing"
    )
  end

  local vendored_bytes, vendored_err = read_bytes(vendored_path)
  if not vendored_bytes then
    fail("could not read vendored " .. vendored_path .. ": " .. tostring(vendored_err))
  end
  local upstream_bytes, upstream_err = read_bytes(upstream_path)
  if not upstream_bytes then
    fail("could not read pinned upstream " .. upstream_path .. ": " .. tostring(upstream_err))
  end

  if vendored_bytes ~= upstream_bytes then
    fail(
      "queries/lex/"
        .. name
        .. " has drifted from the pinned upstream copy. Re-sync it:\n"
        .. "    cp "
        .. upstream_path
        .. " "
        .. vendored_path
        .. "\n"
        .. "  Diff:\n"
        .. vim.fn.system({ "diff", "-u", upstream_path, vendored_path })
    )
  end

  print("TEST_PASSED: queries/lex/" .. name .. " is runtimepath-served and matches the pinned upstream copy")
end

print("TEST_PASSED: All vendored tree-sitter queries match the pinned upstream copies")
vim.cmd("qall!")
