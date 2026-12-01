-- vimcode extension test harness spec (`vimcode --test-extension sql-tool
-- tests/sql_tool_spec.lua`, see vimcode `EXTENSIONS.md`'s "Testing
-- Extensions Headlessly"). Unlike ./standalone_mock_test.lua, this drives
-- the REAL `sql_tool.lua` loaded by a REAL vimcode engine, through its REAL
-- v3 `ui.widget`/`vimcode.ui.open` bindings and its manifest's `[ui]`
-- sandbox allow-list -- a schema mismatch, a sandbox denial, or a wrong
-- event payload shape would fail this spec, not just a hand-rolled mock of
-- those surfaces. The only thing stubbed is the external `sqlite3` binary
-- itself (`t.stub_command`), via ./fixtures/fake_sqlite3.lua.
--
-- Covers the acceptance flow: open a database, run a query, see its rows in
-- the SQL Results tab; then a failing query, with the error surfaced
-- instead of stale or silently-missing results.

-- A real, readable file is all `sqlite_adapter.open`'s `io.open` read-probe
-- needs -- its content is never read for real, since `sqlite3` itself is
-- stubbed below.
local fixture_path = os.tmpname() .. ".db"
local f = assert(io.open(fixture_path, "w"))
f:write("")
f:close()

t.stub_command("sqlite3", "fixtures/fake_sqlite3.lua")

t.command(":SqlOpen " .. fixture_path)
assert(
  t.wait_for(function() return t.contains("connected to " .. fixture_path) end),
  "expected :SqlOpen to report a successful connection"
)

-- The query buffer is seeded with a `-- <path>` comment on line 1 and an
-- empty line 2 (see sql_tool.lua's `open_db`). Append a real query on a new
-- line below it, the way a user would type into the scratch buffer VimCode
-- just opened, then run the whole buffer with `:SqlRun` (no range).
t.keys("GoSELECT * FROM t ORDER BY a;<Esc>")
t.command(":SqlRun")

assert(
  t.wait_for(function() return t.contains("ok (2 row(s))") end),
  "expected a successful run to report its row count"
)
-- `:SqlRun` opens the results pane as its own tab and focuses it (see
-- refresh_results_view's first-open branch), so its rows are what the
-- screen shows right now.
assert(t.contains("x"), "expected row 1's column b value painted in the results tab")
assert(t.contains("y"), "expected row 2's column b value painted in the results tab")

-- Switch back to the query buffer's own tab to type and run the next query
-- -- the results pane update below lands in the SQL Results tab regardless
-- of which tab is focused (there is no "focus the existing tab" API; see
-- sql_tool.lua's refresh_results_view doc), so it is not already on screen.
t.click_text("sql-tool query.sql")
t.keys("GoSELECT * FROM nosuchtable;<Esc>")
t.command(":SqlRun")

assert(
  t.wait_for(function() return t.contains("query error") end),
  "expected a failing run to report an error in the status line"
)

-- A failing query must surface sqlite3's own error text in the same
-- results tab, updated in place (not a second tab), not silently keep
-- showing the previous rows.
t.click_text("SQL Results")
assert(t.contains("no such table"), "expected the failing query's sqlite3 error text to be painted")
assert(not t.contains("ok (2 row(s))"), "expected the stale success status to be gone after the error")

os.remove(fixture_path)
