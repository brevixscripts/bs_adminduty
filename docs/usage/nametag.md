# Nametag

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
