# Discord and logs

## Discord (optional)

Logging webhooks and avatar lookup are configured in **`server/config.lua`**. That file is server only and is never sent to players. Do not put secrets in `shared/config.lua`, it is downloaded by every client.

```lua
Config.Server = {
    DiscordToken = 'BOT_TOKEN',
    Webhook = 'https://discord.com/api/webhooks/...',
    Webhooks = {
        security = 'https://discord.com/api/webhooks/...',
        moderation = '',
    },
}
```

- `Webhooks.<category>` sends that log category to its own channel. An empty entry falls back to `Webhook`.
- `DiscordToken` is used to fetch Discord avatars for the Target Eye card. `Config.Discord.CacheSeconds` controls how long a result is cached.
- Webhook categories: `duty`, `feature`, `teleport`, `monitor`, `player`, `moderation`, `economy`, `vehicle`, `world`, `perms`, `security`, `system`.

## Logs

| Option | Default | Description |
|---|---|---|
| `Config.Logs.Console` | `false` | Print every log to the server console |
| `Config.Logs.Store` | `true` | Keep logs in server storage |
| `Config.Logs.Discord` | `true` | Send logs to the webhooks |
| `Config.Logs.Username` | `'BS Admin Duty'` | Webhook display name |
| `Config.Logs.MaxEntries` | `2500` | Maximum stored entries, oldest are removed |
| `Config.Logs.RetentionDays` | `0` | Delete entries older than this (0 = keep) |

Each entry stores time, category, action, admin (name, ID, rank, identifier), target and details. Categories and their colors are defined in `Config.LogCategories`.

## Duty Time

Every duty session (from going on duty to going off duty) is stored with start, length and rank. `Config.Sessions.MaxPerAdmin` (default `400`) keeps the latest sessions per admin and removes older ones. Admins see their own statistics, and `dutytime.all` also shows the leaderboard of everyone.
