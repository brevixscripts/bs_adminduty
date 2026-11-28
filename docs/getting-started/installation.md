# Installation

1. Place the `bs_adminduty` folder into your server's resources directory.
2. Make sure a MySQL database and one of the supported SQL resources is installed: `oxmysql`, `mysql-async` or `ghmattimysql`.
3. Add it to `server.cfg`. The database resource must start first:

```cfg
ensure oxmysql
ensure bs_adminduty
```

4. Define who the admins are. At least one method is required (see [Admin Sources](admin-sources.md)):

```cfg
add_ace identifier.license:0123456789abcdef0123456789abcdef01234567 bs_adminduty.rank.owner allow
```

5. Start the server. The tables are created automatically. Join and use `/aduty` to go on duty and `/admin` to open the panel.

> The resource ships with a test admin, `Config.Admins['ip:127.0.0.1'] = 'owner'`. It only matches a player connecting from the server machine itself. **Remove it before going live.**

## Updating

1. Stop the server or the resource.
2. Replace the files, but keep your `shared/config.lua`, `server/config.lua` and `editable/custom.lua`.
3. Start it again. Missing database tables are created automatically, existing data is kept.
