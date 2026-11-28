# Quick TP

`Config.QuickTP` holds the categories and places. The picker has a search field, category filters, a coordinates preview and optional custom X / Y / Z input.

```lua
Config.QuickTP = {
    AllowCoords = true,
    Categories = {
        { id = 'city', label = 'City', icon = 'nav' },
    },
    Places = {
        { id = 'plaza', cat = 'city', label = 'Main Plaza', coords = { x = 217.7286, y = -810.3483, z = 30.6897, h = 65.7130 } },
    },
}
```

Bundled places: Main Plaza, Del Perro Pier, Hospital, Car Dealer, Driving School, Job Center, Airport, Sandy Shores, Paleto Bay and Mount Chiliad. The server validates custom coordinates and logs every teleport.
