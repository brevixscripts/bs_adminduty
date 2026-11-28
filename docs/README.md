# BS Admin Duty

**Author:** Brevix Scripts · **Version:** 2.0.0 · **Discord:** [discord.gg/vKarEkmfXD](https://discord.gg/vKarEkmfXD)

Premium purple & black FiveM admin duty system with a permission matrix, admin panel, Target Eye, built-in nametag and full logging. Works standalone and automatically detects ESX / QBCore / Qbox. All persistent data is stored in your SQL database.

## Features

- **SQL Database Storage** – Staff ranks, permission overrides, logs, duty sessions and bans are saved in SQL. Tables (`bs_adminduty_staff`, `bs_adminduty_permissions`, `bs_adminduty_logs`, `bs_adminduty_sessions`, `bs_adminduty_bans`) are created automatically on startup, no manual `.sql` import. Works with oxmysql, mysql-async and ghmattimysql (auto detected) or your own adapter.
- **No Other Dependencies** – ESX, QBCore, Qbox, ox_lib and ox_inventory are all optional.
- **Automatic Framework Detection** – `Config.Framework = 'auto'` picks Qbox, QBCore or ESX (otherwise standalone) and bridges rank, character data, money, jobs, items, inventory and revive on its own.
- **Ranks & Permission Matrix** – Default ranks `mod`, `admin`, `owner`. Every permission is editable per rank in the in-game matrix, saved on the server and checked again on every single action. All permissions only work while on duty.
- **Admin Panel** – Overview, Players, Abilities, Vehicles, World, Duty time, Logs and Permissions tabs with a custom BS branded NUI. No CDN, no external fonts.
- **Target Eye** – Look at a player, vehicle or NPC, hold the quick key and pick an action from the quick menu. Live info card with health, armor, job, vehicle details and owner.
- **NPC Management** – Heal / revive, freeze, teleport to, bring, kill and delete NPCs from Target Eye, with their own permissions.
- **Built-in Nametag** – 3D tag above on-duty admins with rank, name and a configurable logo. The logo can spin and bounce, per rank logos are supported, and the whole tag can be replaced with your own function.
- **Quick TP** – Searchable place picker with categories and optional custom coordinates.
- **Abilities** – Noclip / fly, invisible, godmode, names / IDs, hide nametag, player blips, super jump, fast run and infinite stamina, all with optional keybinds.
- **Spectate** – Spectate any player with automatic routing bucket handling.
- **Duty Time Tracking** – Session based duty time per admin with day, week, month and total statistics and a leaderboard.
- **Logging** – 12 log categories stored on the server with filters, search and date ranges, plus optional Discord webhooks per category.
- **Discord Avatars** – Optional Discord bot lookup for player avatars on the Target Eye card.
- **Hook Based Moderation** – Kick, ban, unban and ban history only appear when you connect them. A bundled ban system is available as an option.
- **Rank Hierarchy** – Punitive actions (kill, kick, ban, freeze...) can only be used on players with a lower rank.
- **Locale System** – All texts live in `editable/locale.lua`. English is bundled, new languages are one copied block.

## Quick start

1. Install `oxmysql` (or `mysql-async` / `ghmattimysql`) and a MySQL database.
2. Put `bs_adminduty` into your resources and add `ensure oxmysql` and `ensure bs_adminduty` to `server.cfg`.
3. Make yourself an admin, see [Admin sources](getting-started/admin-sources.md).
4. Join and use `/aduty`, then `/admin`.

Continue with [Installation](getting-started/installation.md).
