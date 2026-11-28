# Troubleshooting

## The resource stops with "DATABASE: No database found"

No supported SQL resource was running when `bs_adminduty` started. Install `oxmysql`, `mysql-async` or `ghmattimysql` and make sure it is ensured **before** `bs_adminduty` in `server.cfg`. If you use another database layer, set `Config.Server.Database.Provider = 'custom'` and provide an `Adapter` (see [Database](../configuration/database.md)).

## "Could not connect to the database"

The SQL resource is running but cannot reach the database. Check your connection string, then restart the SQL resource. `Config.Server.Database.WaitSeconds` controls how long the script waits (default 60).

## I cannot go on duty

You need a rank first. A player without a rank gets "no rank". Add yourself using one of the [admin sources](../getting-started/admin-sources.md). For a local test, `Config.Admins['ip:127.0.0.1'] = 'owner'` matches a player connecting from the server machine.

## A button or option is missing

Options that depend on a hook only appear when the hook is connected in `editable/custom.lua`: kick, ban, unban, ban history, jail, inventory, give item, money, set job and vehicle owner. See [Moderation hooks](../configuration/moderation-hooks.md) and [Editable integrations](../configuration/integrations.md). The player panel also hides actions your rank has no permission for.

## The grey screen after joining

The NUI must not set `color-scheme: dark` on the page root. This resource does not, and the background is transparent. If you see a grey overlay, make sure no other resource is overlaying a page.

## The nametag logo does not show

- The PNG must exist inside the resource, for example `html/img/logo.png`, and be listed in the manifest (`html/img/*.png` already is).
- Check `Config.Nametag.Logo.Enabled` and the file name. A rank can override it with `logo = 'html/img/yourfile.png'`.

## Inventory does not open

With `ox_inventory` the script tries the server export first and then falls back to the client export. If your inventory has a different API, set `Editable.OpenInventory` in `editable/custom.lua`.

## Where is my data?

In the database tables `bs_adminduty_*`. See [Database](../configuration/database.md).

## Still stuck?

Ask on our Discord: [discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)
