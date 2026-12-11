# BS Admin Duty

![BS Admin Duty](preview.png)

**Author:** Brevix Scripts
**Version:** 2.0.0
**Discord:** [discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)

FiveM admin duty system with an admin panel, rank based permissions, Target Eye and full logging. Works standalone and with ESX / QBCore / Qbox.

## Features

- **SQL Database Storage** – Staff ranks, permission overrides, logs, duty sessions and bans are saved in SQL. Tables (`bs_adminduty_staff`, `bs_adminduty_permissions`, `bs_adminduty_logs`, `bs_adminduty_sessions`, `bs_adminduty_bans`) are created automatically on startup, no manual `.sql` import. Works with oxmysql, mysql-async and ghmattimysql (auto detected) or your own adapter.
- **No Other Dependencies** – ESX, QBCore, Qbox, ox_lib and ox_inventory are all optional.
- **Automatic Framework Detection** – `Config.Framework = 'auto'` picks Qbox, QBCore or ESX (otherwise standalone) and bridges rank, character data, money, jobs, items, inventory and revive on its own.
- **Ranks & Permission Matrix** – Default ranks `mod`, `admin`, `owner`. Every permission is editable per rank in the in-game matrix, saved on the server and checked again on every single action. All permissions only work while on duty.
- **Admin Panel** – Overview, Players, Abilities, Vehicles, World, Duty time, Logs and Permissions tabs with a custom BS branded NUI. No CDN, no external fonts.
- **Target Eye** – Look at a player, vehicle or NPC, hold the quick key and pick an action from the quick menu. Live info card with health, armor, job, vehicle details and owner.
- **NPC Management** – Heal / revive, freeze, teleport to, bring, kill and delete NPCs from Target Eye, with their own permissions.
- **Built-in Nametag** – 3D tag above on-duty admins with rank, name and a configurable logo. The logo can spin and bounce, per rank logos are supported, and the whole tag can be replaced with your own function.
- **Quick TP** – Searchable place picker with categories and optional custom coordinates.
- **Abilities** – Noclip / fly, invisible, godmode, names / IDs, hide nametag, player blips, super jump, fast run and infinite stamina, all with optional keybinds.
- **Spectate** – Spectate any player with automatic routing bucket handling.
- **Duty Time Tracking** – Session based duty time per admin with day, week, month and total statistics and a leaderboard.
- **Logging** – 12 log categories stored on the server with filters, search and date ranges, plus optional Discord webhooks per category.
- **Discord Avatars** – Optional Discord bot lookup for player avatars on the Target Eye card.
- **Hook Based Moderation** – Kick, ban, unban and ban history only appear when you connect them. A bundled ban system is available as an option.
- **Rank Hierarchy** – Punitive actions (kill, kick, ban, freeze...) can only be used on players with a lower rank.
- **Locale System** – All texts live in `editable/locale.lua`. English is bundled, new languages are one copied block.

## Installation

1. Place the `bs_adminduty` folder into your server's resources directory.
2. Make sure a MySQL database and one of the supported SQL resources is installed: `oxmysql`, `mysql-async` or `ghmattimysql`.
3. Add it to `server.cfg`. The database resource must start first:

```cfg
ensure oxmysql
ensure bs_adminduty
```

4. Define who the admins are. At least one method is required (see [Admin Sources](#admin-sources)):

```cfg
add_ace identifier.license:0123456789abcdef0123456789abcdef01234567 bs_adminduty.rank.owner allow
```

5. Start the server. The tables are created automatically. Join and use `/aduty` to go on duty and `/admin` to open the panel.

> The resource ships with a test admin, `Config.Admins['ip:127.0.0.1'] = 'owner'`. It only matches a player connecting from the server machine itself. **Remove it before going live.**

## Admin Sources

The first source that returns a rank wins. Priority, from strongest to weakest:

1. `Editable.GetGroup(src)` in `editable/custom.lua`
2. `Config.Admins` in `shared/config.lua`
3. Ranks assigned from the panel (Players > Change rank), saved on the server
4. ACE permissions
5. Framework group through `Config.GroupMap` (ESX / QBCore / Qbox)

ACE examples:

```cfg
add_ace identifier.license:XXXX bs_adminduty.rank.admin allow

add_principal identifier.license:XXXX group.bs_owner
add_ace group.bs_owner bs_adminduty.rank.owner allow
```

`Config.Admins` example:

```lua
Config.Admins = {
    ['license:0123456789abcdef0123456789abcdef01234567'] = 'owner',
}
```

If a player's rank is removed or changed while on duty, they are put off duty automatically (`Config.AutoDutyOffOnGroupChange`).

## Ranks

| Rank | Level | Label | Default permissions |
|---|---|---|---|
| `mod` | 1 | Moderator | duty, panel, Target Eye, noclip / invisible / blips / names / hide tag, teleports, spectate, heal, armor, bring, freeze, jail, history, NPC heal / freeze / teleport / bring, enter vehicle, logs |
| `admin` | 2 | Admin | everything above plus godmode, super jump, fast run, stamina, kill, kick, ban, give item, money, set job, vehicle tools, NPC kill / delete, world tools |
| `owner` | 3 | Owner | everything. The highest rank cannot be restricted |

Add your own ranks in `Config.Ranks`:

```lua
Config.Ranks = {
    mod   = { level = 1, label = 'Moderator', color = '#34d399' },
    admin = { level = 2, label = 'Admin',     color = '#60a5fa' },
    owner = { level = 3, label = 'Owner',     color = '#fde047', logo = 'html/img/owner.png' },
}
```

`level` sets the hierarchy, `label` and `color` are shown in the UI and on the nametag, and `logo` is an optional per rank nametag logo.

## Framework Support

| Framework | Rank | Character | Money | Job | Items | Revive |
|---|---|---|---|---|---|---|
| ESX | group | yes | cash / bank / black | yes | yes | `esx_ambulancejob` |
| QBCore | permission | yes | cash / bank | yes | yes | `qb-ambulancejob` |
| Qbox | permission | yes | cash / bank | yes | yes | `qb-ambulancejob` |
| Standalone | ACE / config | – | – | – | – | built in |

- With `ox_inventory` running, inventory viewing and item giving work automatically.
- Anything defined in `editable/custom.lua` overrides the automatic behavior.
- A hook left as `nil` is skipped and its button disappears from the panel.

`Config.GroupMap` converts framework groups to bs_adminduty ranks:

```lua
Config.GroupMap = {
    mod = 'mod', moderator = 'mod',
    admin = 'admin',
    superadmin = 'owner', god = 'owner', owner = 'owner',
}
```

## Commands

| Command | Description |
|---|---|
| `/aduty` | Toggle duty |
| `/admin` | Open the admin panel |
| `/noclip` | Toggle noclip |
| `/eye` | Toggle Target Eye (saved per player) |
| `/goto [id]` | Teleport to a player |
| `/bring [id]` | Bring a player to you |
| `/kill [id]` | Kill a player |
| `/freeze [id]` | Freeze a player |
| `/unfreeze [id]` | Unfreeze a player |
| `/armor [id]` | Give armor (yourself without an id) |
| `/tpm` | Teleport to waypoint |
| `/dv` | Delete the nearest or current vehicle |
| `/admintuning` | Open the tuning menu for the current or nearest vehicle |
| `/setbucket [id] [bucket]` | Set a player's routing bucket |
| `/setdim [id] [bucket]` | Alias of `/setbucket` |
| `/unban [ban id]` | Remove a ban (needs an unban hook or the built-in ban system) |

Command names for duty, panel, noclip and eye are configurable in `Config.Commands`.

## Keybindings

Keybinds appear in the FiveM settings under Key Bindings > FiveM as `Admin: ...`. They are not bound by default. Set defaults in `Config.Keys.Binds`, they only apply the first time a player loads the resource:

```lua
Config.Keys = {
    Mapper = 'keyboard',
    Binds = {
        duty = 'F5',
        menu = 'F6',
        noclip = 'F2',
        godmode = '',
    },
}
```

- A string sets the default key.
- `{ key = 'MOUSE_BUTTON', mapper = 'MOUSE_BUTTON' }` uses another mapper.
- `false` does not register the bind at all.

Available bind ids: `duty`, `menu`, `eye`, `noclip`, `invisible`, `godmode`, `names`, `hidetag`, `blips`, `superjump`, `fastrun`, `stamina`. The Target Eye quick key is `Config.TargetEye.QuickKey` (default `G`).

## Target Eye

Look at a player, vehicle or NPC while on duty. A live info card appears. Hold the quick key (`G`), scroll to switch the mode and left click to execute. Release to cancel. Looking at nothing opens your own abilities.

| Target | Actions |
|---|---|
| Player | info sheet, goto, bring, spectate, heal, freeze, kick*, ban*, kill, jail*, quick TP |
| Vehicle | enter, tuning, repair, refuel, wash, flip, delete |
| NPC | heal / revive, freeze, teleport to, bring, kill, delete |
| Self | toggle any ability, quick TP |

\* Only shown when the matching hook (`Editable.Kick`, `Editable.Ban`, `Editable.Jail`) is connected.

Settings in `Config.TargetEye`:

| Option | Default | Description |
|---|---|---|
| `Enabled` | `true` | Master switch |
| `PlayersEnabled` | `false` | Let non-admins see the player info card |
| `MaxDistance` | `24.0` | Player detection range |
| `AimRadius` | `0.5` | How close to the crosshair a player must be |
| `ScanInterval` | `150` | Client scan interval (ms) |
| `ServerInterval` | `1000` | Server refresh interval (ms) |
| `LostGrace` | `350` | Time before the card hides after losing the target (ms) |
| `WallCheck` | `true` | Require line of sight to players |
| `Crosshair` | `true` | Show the Target Eye crosshair |
| `VehicleEnabled` / `VehicleDistance` | `true` / `22.0` | Vehicle targeting |
| `NpcEnabled` / `NpcDistance` | `true` / `22.0` | NPC targeting |
| `QuickKey` | `'G'` | Quick menu key |
| `PlayerFields` / `AdminFields` | – | Which info fields each audience sees |

## Nametag

On-duty admins show their rank and name above their head. It is drawn natively and anchored to the ped position, so it does not shift with the camera.

```lua
Config.Nametag = {
    Enabled = true,
    Distance = 28.0,
    Offset = 1.12,
    LineSpacing = 0.14,
    ScaleDistance = 8.0,
    ShowSelf = true,
    Font = 4,
    Scale = 0.5,
    MinScale = 0.55,
    Outline = true,
    WallCheck = false,

    Lines = function(info)
        return {
            { text = info.label:upper(), color = info.color, scale = 1.0 },
            { text = info.name, color = { 255, 255, 255 }, scale = 0.9 },
        }
    end,

    Logo = {
        Enabled = true,
        File = 'html/img/logo.png',
        Size = 0.24,
        Gap = 0.03,
        Height = 0.0,
        Alpha = 255,
        Spin = { Enabled = false, Speed = 120.0, Mode = 'flip' },
        Bounce = { Enabled = false, Height = 0.06, Speed = 1.5 },
    },

    Render = nil,
}
```

| Option | Description |
|---|---|
| `Offset` | Height of the tag above the ped position (meters) |
| `LineSpacing` | Distance between the lines (meters) |
| `ScaleDistance` | Distance at which the text has its full size, farther away it scales down |
| `ShowSelf` | Show your own tag |
| `Lines(info)` | Returns the text lines. `info` = `{ id, rank, label, color = {r,g,b}, name }` |
| `Render(ped, coords, info, distance)` | Replaces the built-in drawing with your own |
| `Logo.Size` | Logo height in meters |
| `Logo.Height` | Raises only the logo (meters) |
| `Logo.Gap` | Space between the top line and the logo |
| `Logo.Spin` | `Mode = 'flip'` turns around its vertical axis, `'roll'` rotates flat. `Speed` in degrees per second |
| `Logo.Bounce` | `Height` is the amplitude in meters, the logo only moves upward so it never covers the text |

- `Config.TagName = 'player'` shows the FiveM name, `'character'` shows the character name from `Editable.GetCharacter`.
- Put your own PNG files into `html/img/`. A rank with its own `logo` overrides `Logo.File`.
- The "Hide nametag" ability hides your own tag as well.
- `exports.bs_adminduty:GetDutyTag(id)` keeps working even if the nametag is disabled.

## Tuning Menu

Open it with `/admintuning`, from Target Eye (Vehicle > Tuning) or from the Vehicles tab of the panel. It opens a side panel for the vehicle you sit in or the one you target, and every change is applied live on the vehicle. Needs the `vehicle.tuning` permission.

| Tab | Options |
|---|---|
| Performance | Engine, brakes, transmission, suspension, armor, turbo |
| Cosmetic | Every body part the vehicle supports (spoiler, bumpers, skirts, exhaust, hood, roof, horn, interior parts...) and livery |
| Wheels | Wheel type, front / rear wheels, custom tires |
| Paint | Primary, secondary, pearlescent and wheel color, window tint, plate style |
| Extras | Xenon headlights and color, neon lights and color, tire smoke and color |

- **Max all** applies every upgrade, **Reset** goes back to the state when the menu was opened.
- **Apply & save** keeps the result and stores it through `Editable.SaveVehicle` (without it the tuning is applied but not persisted). **Cancel** (or `ESC`) reverts the vehicle.
- The menu closes and reverts if you go off duty, or the vehicle is deleted or too far away.

## Quick TP

`Config.QuickTP` holds the categories and places. The picker has a search field, category filters, a coordinates preview and optional custom X / Y / Z input.

```lua
Config.QuickTP = {
    AllowCoords = true,
    Categories = {
        { id = 'city', label = 'City', icon = 'nav' },
    },
    Places = {
        { id = 'plaza', cat = 'city', label = 'Main Plaza', coords = { x = 217.7286, y = -810.3483, z = 30.6897, h = 65.7130 } },
    },
}
```

Bundled places: Main Plaza, Del Perro Pier, Hospital, Car Dealer, Driving School, Job Center, Airport, Sandy Shores, Paleto Bay and Mount Chiliad. The server validates custom coordinates and logs every teleport.

## Abilities

All abilities are toggles that only work on duty. Each one has its own permission (`self.<name>`).

| Ability | Description | Default rank |
|---|---|---|
| `noclip` | Free flight. `W/A/S/D` move, `Q/E` up and down, `Shift` faster, `Alt` slower, mouse wheel changes the speed | mod |
| `invisible` | Others cannot see you | mod |
| `blips` | Blips for every player | mod |
| `names` | Names and IDs above every player | mod |
| `hidetag` | Hide your own admin nametag | mod |
| `godmode` | Invincibility | admin |
| `superjump` | Super jump | admin |
| `fastrun` | Faster running and swimming | admin |
| `stamina` | Infinite stamina | admin |

`Config.AutoFeatures = { 'godmode' }` turns abilities on automatically when going on duty. Related settings:

```lua
Config.Noclip = { Speed = 1.0, MinSpeed = 0.1, MaxSpeed = 12.0, Step = 0.25, FastMultiplier = 4.0, SlowMultiplier = 0.25, AutoInvisible = true }
Config.Names = { Distance = 120.0, ShowHealth = false, RosterInterval = 3000 }
Config.Blips = { Interval = 1500, Sprite = 1, Scale = 0.75 }
Config.FastRunMultiplier = 1.49
```

## Permissions

Every permission is checked on the server, only on duty, and every denied attempt is logged in the `security` category. Permissions marked with a hook only work when that hook is connected.

| Category | Permissions |
|---|---|
| General | `duty`, `menu`, `eye.admin` |
| Own abilities | `self.noclip`, `self.invisible`, `self.blips`, `self.names`, `self.hidetag`, `self.teleport`, `self.godmode`, `self.superjump`, `self.fastrun`, `self.stamina` |
| Player actions | `player.spectate`, `player.goto`, `player.message`, `player.heal`, `player.armor`, `player.bring`, `player.return`, `player.freeze`, `player.quicktp`, `player.jail`, `player.inventory`, `player.history`, `player.identifiers`, `player.bucket`, `player.kill`, `player.kick`, `player.ban`, `player.giveitem`, `player.setgroup` |
| Vehicles | `vehicle.spawn`, `vehicle.repair`, `vehicle.fuel`, `vehicle.delete`, `vehicle.search`, `vehicle.getin`, `vehicle.tuning` |
| NPCs | `npc.heal`, `npc.freeze`, `npc.goto`, `npc.bring`, `npc.kill`, `npc.delete` |
| World | `world.clearveh`, `world.announce`, `world.reviveall` |
| Economy | `eco.money`, `player.setjob` |
| System | `dutytime.all`, `logs.view`, `perms.manage` |

The defaults (`min = 'mod'`, `'admin'` or `'owner'`) are set in `Config.Permissions`. The matrix can be edited in the panel (Permissions tab, needs `perms.manage`). Changes are saved on the server and override the config defaults.

## Panel Tabs

| Tab | Content |
|---|---|
| Overview | Duty button and timer, players online, admins on duty, duty time today and total, quick toggles, recent events |
| Players | Roster with search, player sheet with identity, job, accounts, identifiers, status, history and every player action |
| Abilities | Toggles for every ability |
| Vehicles | Spawn, repair, refuel, wash, flip, delete, tuning, vehicle search |
| World | Announcement, delete empty vehicles in a radius, revive everyone |
| Duty time | Day / week / month / total statistics, daily chart, session list and leaderboard |
| Logs | Filter by category, search and range |
| Permissions | Rank x permission matrix and staff list |

## Moderation Hooks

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

## Editable Integrations

All of these live in `editable/custom.lua`. Every function has a framework or built-in default, `nil` means the feature is skipped.

| Function | Side | Purpose |
|---|---|---|
| `Editable.Notify` | client / server | Notifications (default: built-in toast) |
| `Editable.Announce` | client | Announcements, private messages |
| `Editable.Revive` | client | Heal / revive (`isDead` argument) |
| `Editable.GetFuel` / `SetFuel` | client | Fuel level for Target Eye and refuel |
| `Editable.OnDutyChange` | client / server | Duty change event (`function(state)` on the client, `function(src, state, rank)` on the server) |
| `Editable.GetGroup` | server | Admin rank from an external source. While set, panel rank changes are disabled |
| `Editable.GetPlayerName` | server | Player name used in logs and tags |
| `Editable.GetCharacter` | server | Character name, job, accounts, identity |
| `Editable.Money` | server | `function(src, account, mode, amount)` with account `money` / `bank` / `black_money` and mode `add` / `remove` / `set` |
| `Editable.SetJob` | server | `function(src, job, grade)` |
| `Editable.GiveItem` | server | `function(src, item, count)` |
| `Editable.OpenInventory` | server | `function(adminSrc, targetSrc)` |
| `Editable.Jail` / `Unjail` | server | `function(adminSrc, targetSrc, minutes, reason)` / `function(adminSrc, targetSrc)` |
| `Editable.Kick` / `Ban` / `Unban` / `GetBanHistory` | server | See [Moderation Hooks](#moderation-hooks) |
| `Editable.VehicleOwner` | server | Owner by plate: `{ owned = true, name = 'Name', id = 12, job = 'police' }` |
| `Editable.SaveVehicle` | server | `function(src, plate, props)` stores the `/admintuning` result |

`Editable.GetCharacter` returns a table with all fields optional:

```lua
{
    name = 'John Doe',
    job = { name = 'police', label = 'Police', grade = 2, gradeLabel = 'Sergeant', onDuty = true },
    accounts = { money = 1000, bank = 5000, black = 0 },
    identity = { dob = '1990-01-01', sex = 'm', height = 180, phone = '555-0101' },
    group = 'user',
}
```

Example, replacing the default notification with your own:

```lua
if not IsDuplicityVersion() then
    function Editable.Notify(msg, kind, duration)
        exports['my_notify']:Show(msg, kind, duration)
    end
end
```

## Database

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

## Other Settings

| Option | Default | Description |
|---|---|---|
| `Config.Locale` | `'en'` | UI language |
| `Config.Debug` | `false` | Extra console output |
| `Config.Hierarchy` | `true` | Punitive actions only on lower ranks |
| `Config.AutoDutyOffOnGroupChange` | `true` | Go off duty when the rank changes |
| `Config.UseAce` / `Config.AcePrefix` | `true` / `'bs_adminduty.rank.'` | ACE rank source |
| `Config.MaxMoney` | `5000000` | Maximum amount per money action |
| `Config.MaxItemCount` | `1000` | Maximum amount per give item action |
| `Config.MaxClearRadius` | `150.0` | Maximum radius for deleting empty vehicles |
| `Config.MaxAnnounceLength` | `200` | Maximum announcement length |
| `Config.ActionCooldown` | `250` | Minimum time between actions per admin (ms) |

## Exports

**Server**

```lua
exports.bs_adminduty:IsOnDuty(src)
exports.bs_adminduty:GetDutyRank(src)
exports.bs_adminduty:HasFeature(src, 'noclip')
exports.bs_adminduty:CanUse(src, 'player.kick')
exports.bs_adminduty:GetRankInfo(rank)
exports.bs_adminduty:GetOnDuty()
exports.bs_adminduty:RefreshRank(src)
exports.bs_adminduty:Log(category, action, actor, target, details)
```

`HasFeature` is meant for anticheat whitelists. `RefreshRank` clears the rank cache after you change a player's group.

**Client**

```lua
exports.bs_adminduty:GetDutyTag(serverId)
exports.bs_adminduty:IsOnDuty()
```

`GetDutyTag` returns `{ rank, label, color, name }` or `nil`.

## Storage

All server data lives in the SQL database (see [Database](#database)): staff ranks, permission overrides, logs, duty sessions and bans. Only small per player client settings use FiveM's KVP storage: the Target Eye on/off choice.

## Language

The bundled language is English (`Config.Locale = 'en'`). To add one, copy the `Locales.en` block in `editable/locale.lua`, translate it, give it a new key (for example `Locales.de`) and set `Config.Locale = 'de'`. Missing keys fall back to English. The `%s` and `%d` placeholders must stay in the same order.

## Security Notes

- The server re-checks duty state, rank and permission on every action. The client is never trusted.
- Targets are validated on the server: players, NPCs and vehicles must exist and be within range of the admin.
- Every action, including denied attempts, is logged.
- Webhooks and the bot token live in `server/config.lua` only.
- All SQL queries use parameters, no player input is ever concatenated into a query.
- Remove the test admin `['ip:127.0.0.1']` from `Config.Admins` before going live.

## Support

Need help? Join our Discord: **[discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)**

Brevix Scripts · BS Admin Duty v2.0.0. See `LICENSE` for the license terms.
