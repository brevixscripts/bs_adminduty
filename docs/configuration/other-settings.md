# Other settings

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

## Language

The bundled language is English (`Config.Locale = 'en'`). To add one, copy the `Locales.en` block in `editable/locale.lua`, translate it, give it a new key (for example `Locales.de`) and set `Config.Locale = 'de'`. Missing keys fall back to English. The `%s` and `%d` placeholders must stay in the same order.
