-- Fake `sqlite3`, stubbed onto PATH by ../sql_tool_spec.lua's
-- `t.stub_command("sqlite3", "fixtures/fake_sqlite3.lua")`.
--
-- The real adapter's `query_args`/`objects_args` (sql_tool.lua) always call
-- `sqlite3 <path> -json -- <sql>`, so the forwarded SQL text (the final
-- argv entry) is all this needs to branch on to stand in for the three
-- distinct queries the spec's flow issues: the catalog listing sql-tool
-- runs automatically on every `:SqlOpen`, a deliberately failing query, and
-- an ordinary one.
local sql = arg[#arg] or ""

if sql:find("sqlite_master", 1, true) then
  -- The catalog query `refresh_objects` runs after every :SqlOpen. One
  -- fixture table, so the object panel's Tables section has exactly one row.
  io.write('[{"name": "t", "type": "table"}]')
  os.exit(0)
elseif sql:find("nosuchtable", 1, true) then
  io.stderr:write("Error: in prepare, no such table: nosuchtable\n")
  os.exit(1)
else
  io.write('[{"a": 1, "b": "x"}, {"a": 2, "b": "y"}]')
  os.exit(0)
end
