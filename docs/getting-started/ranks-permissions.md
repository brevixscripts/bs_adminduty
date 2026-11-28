# Ranks and permissions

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
