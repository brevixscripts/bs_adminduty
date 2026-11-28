# Exports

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
