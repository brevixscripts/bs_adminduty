# Framework support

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
