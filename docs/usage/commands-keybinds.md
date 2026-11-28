# Commands and keybindings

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
| `/admintuning` | Apply every upgrade to the current vehicle |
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
