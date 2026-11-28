# Database

A SQL database is required. The resource detects `oxmysql`, `mysql-async` or `ghmattimysql` automatically (in this order) and waits for it to be ready. If none is running the resource stops with a clear error.

Settings in `server/config.lua`:

```lua
Config.Server = {
    Database = {
        Provider = 'auto',
        WaitSeconds = 60,
        Adapter = nil,
    },
}
```

| Option | Description |
|---|---|
| `Provider` | `'auto'`, `'oxmysql'`, `'mysql-async'`, `'ghmattimysql'` or `'custom'` |
| `WaitSeconds` | How long to wait for the database on startup |
| `Adapter` | Only for `Provider = 'custom'`: a table with `query(sql, params)`, `exec(sql, params)` and `insert(sql, params)` functions. Queries use `?` placeholders. `query` returns rows, `exec` returns the affected rows, `insert` returns the insert id |

Tables created automatically:

| Table | Content |
|---|---|
| `bs_adminduty_staff` | Ranks assigned from the panel |
| `bs_adminduty_permissions` | Permission matrix overrides |
| `bs_adminduty_logs` | Action logs |
| `bs_adminduty_sessions` | Duty sessions |
| `bs_adminduty_bans` | Built-in bans (only used with `Config.Ban.BuiltIn = true`) |

Log cleanup runs every 10 minutes and respects `Config.Logs.MaxEntries` and `Config.Logs.RetentionDays`.

## Which database resource should I use?

Any of them. `oxmysql` is the recommended one. Start it before `bs_adminduty` in `server.cfg`. If you run several, the first one found in this order is used: `oxmysql`, `mysql-async`, `ghmattimysql`. Force one with `Provider`.

## Using your own database layer

Set `Provider = 'custom'` and pass an adapter:

```lua
Config.Server = {
    Database = {
        Provider = 'custom',
        Adapter = {
            query = function(sql, params) return MySQL.query.await(sql, params) end,
            exec = function(sql, params) return MySQL.update.await(sql, params) end,
            insert = function(sql, params) return MySQL.insert.await(sql, params) end,
        },
    },
}
```

`query` must return the rows, `exec` the number of affected rows and `insert` the new insert id. Placeholders are `?`.
