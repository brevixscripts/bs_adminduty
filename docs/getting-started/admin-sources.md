# Admin sources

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
