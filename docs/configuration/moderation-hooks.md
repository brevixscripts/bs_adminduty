# Moderation hooks

Kick, ban, unban and ban history are not hard wired. Each one only shows up when you connect it in `editable/custom.lua`:

| Hook | Signature | If `nil` |
|---|---|---|
| `Editable.Kick` | `function(adminSrc, targetSrc, reason)` return `true` | No kick option |
| `Editable.Ban` | `function(adminSrc, targetSrc, duration, reason)` return `true` | No ban option |
| `Editable.Unban` | `function(adminSrc, banId)` return `true` | No unban button and no `/unban` |
| `Editable.GetBanHistory` | `function(adminSrc, targetSrc, identifiers)` return rows | No ban history section |

`duration` is one of `1h`, `1d`, `7d`, `30d` or `perm` (see `Config.Ban.Durations`). Ban history rows look like this:

```lua
{ ban_id = 12, reason = 'cheating', banned_by = 'Admin', at = 1764300000, exp = 1764904800, active = 1 }
```

`at` and `exp` are unix times. `exp` is empty for permanent bans, `active = 0` marks a lifted ban.

Set `Config.Ban.BuiltIn = true` to enable the bundled KVP based ban system for all four (ban, unban, history and connection deferral).
