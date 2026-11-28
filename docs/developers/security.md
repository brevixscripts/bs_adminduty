# Security notes

- The server re-checks duty state, rank and permission on every action. The client is never trusted.
- Targets are validated on the server: players, NPCs and vehicles must exist and be within range of the admin.
- Every action, including denied attempts, is logged.
- Webhooks and the bot token live in `server/config.lua` only.
- All SQL queries use parameters, no player input is ever concatenated into a query.
- Remove the test admin `['ip:127.0.0.1']` from `Config.Admins` before going live.
