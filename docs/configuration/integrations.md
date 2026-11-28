# Editable integrations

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
| `Editable.Kick` / `Ban` / `Unban` / `GetBanHistory` | server | See [Moderation Hooks](moderation-hooks.md) |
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
