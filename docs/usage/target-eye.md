# Target Eye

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
