# Abilities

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
