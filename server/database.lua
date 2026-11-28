DB = {}

local RESOURCE = GetCurrentResourceName()
local cfg = (Config.Server and Config.Server.Database) or {}
local PROVIDERS = { 'oxmysql', 'mysql-async', 'ghmattimysql' }

local provider
local TABLES = {
    staff = 'bs_adminduty_staff',
    perms = 'bs_adminduty_permissions',
    logs = 'bs_adminduty_logs',
    sessions = 'bs_adminduty_sessions',
    bans = 'bs_adminduty_bans',
}

local function await(fn)
    local p = promise.new()
    fn(function(res) p:resolve(res) end)
    return Citizen.Await(p)
end

local function named(sql, params)
    local i, map = 0, {}
    sql = sql:gsub('%?', function()
        i = i + 1
        map['@p' .. i] = params[i]
        return '@p' .. i
    end)
    return sql, map
end

local adapters = {
    ['oxmysql'] = {
        query = function(sql, params) return await(function(cb) exports.oxmysql:query(sql, params, cb) end) end,
        exec = function(sql, params)
            local r = await(function(cb) exports.oxmysql:query(sql, params, cb) end)
            return type(r) == 'table' and (r.affectedRows or 0) or 0
        end,
        insert = function(sql, params) return await(function(cb) exports.oxmysql:insert(sql, params, cb) end) end,
    },
    ['mysql-async'] = {
        query = function(sql, params) local s, m = named(sql, params) return await(function(cb) exports['mysql-async']:mysql_fetch_all(s, m, cb) end) end,
        exec = function(sql, params) local s, m = named(sql, params) return await(function(cb) exports['mysql-async']:mysql_execute(s, m, cb) end) end,
        insert = function(sql, params) local s, m = named(sql, params) return await(function(cb) exports['mysql-async']:mysql_insert(s, m, cb) end) end,
    },
    ['ghmattimysql'] = {
        query = function(sql, params) return await(function(cb) exports.ghmattimysql:execute(sql, params, cb) end) end,
        exec = function(sql, params)
            local r = await(function(cb) exports.ghmattimysql:execute(sql, params, cb) end)
            return type(r) == 'table' and (r.affectedRows or 0) or 0
        end,
        insert = function(sql, params)
            local r = await(function(cb) exports.ghmattimysql:execute(sql, params, cb) end)
            return type(r) == 'table' and r.insertId or nil
        end,
    },
}

if type(cfg.Adapter) == 'table' then adapters.custom = cfg.Adapter end

local function fatal(msg)
    print(('^1[%s] DATABASE: %s^7'):format(RESOURCE, msg))
    error(msg, 0)
end

local function pickProvider()
    local want = tostring(cfg.Provider or 'auto')
    if want == 'custom' then return adapters.custom and 'custom' or nil end
    if want ~= 'auto' then
        return adapters[want] and want or nil
    end
    for _, name in ipairs(PROVIDERS) do
        local state = GetResourceState(name)
        if state == 'started' or state == 'starting' then return name end
    end
    return nil
end

local function waitProvider()
    local timeout = GetGameTimer() + (cfg.WaitSeconds or 60) * 1000
    while GetGameTimer() < timeout do
        local name = pickProvider()
        if name and (name == 'custom' or GetResourceState(name) == 'started') then return name end
        Wait(250)
    end
    return nil
end

function DB.query(sql, params) return adapters[provider].query(sql, params or {}) or {} end
function DB.exec(sql, params) return adapters[provider].exec(sql, params or {}) or 0 end
function DB.insert(sql, params) return adapters[provider].insert(sql, params or {}) end

local SCHEMA = {
    [[CREATE TABLE IF NOT EXISTS `bs_adminduty_staff` (
        `identifier` VARCHAR(100) NOT NULL,
        `rank` VARCHAR(32) NOT NULL,
        `name` VARCHAR(100) NULL,
        `assigned_by` VARCHAR(100) NULL,
        `assigned_at` INT NOT NULL DEFAULT 0,
        PRIMARY KEY (`identifier`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
    [[CREATE TABLE IF NOT EXISTS `bs_adminduty_permissions` (
        `rank` VARCHAR(32) NOT NULL,
        `permission` VARCHAR(64) NOT NULL,
        `allowed` TINYINT(1) NOT NULL DEFAULT 0,
        PRIMARY KEY (`rank`, `permission`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
    [[CREATE TABLE IF NOT EXISTS `bs_adminduty_logs` (
        `id` INT NOT NULL AUTO_INCREMENT,
        `time` INT NOT NULL,
        `category` VARCHAR(24) NOT NULL,
        `action` VARCHAR(80) NOT NULL,
        `admin` VARCHAR(100) NULL,
        `admin_id` INT NULL,
        `admin_rank` VARCHAR(32) NULL,
        `admin_identifier` VARCHAR(100) NULL,
        `target` VARCHAR(100) NULL,
        `target_id` INT NULL,
        `target_identifier` VARCHAR(100) NULL,
        `details` TEXT NULL,
        PRIMARY KEY (`id`),
        KEY `idx_time` (`time`),
        KEY `idx_target` (`target_identifier`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
    [[CREATE TABLE IF NOT EXISTS `bs_adminduty_sessions` (
        `id` INT NOT NULL AUTO_INCREMENT,
        `identifier` VARCHAR(100) NOT NULL,
        `name` VARCHAR(100) NULL,
        `rank` VARCHAR(32) NOT NULL,
        `started_at` INT NOT NULL,
        `ended_at` INT NOT NULL DEFAULT 0,
        `seconds` INT NOT NULL DEFAULT 0,
        PRIMARY KEY (`id`),
        KEY `idx_identifier` (`identifier`),
        KEY `idx_started` (`started_at`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
    [[CREATE TABLE IF NOT EXISTS `bs_adminduty_bans` (
        `id` INT NOT NULL AUTO_INCREMENT,
        `identifiers` TEXT NOT NULL,
        `name` VARCHAR(100) NULL,
        `reason` VARCHAR(255) NULL,
        `banned_by` VARCHAR(100) NULL,
        `banned_at` INT NOT NULL,
        `expires_at` INT NOT NULL DEFAULT 0,
        `active` TINYINT(1) NOT NULL DEFAULT 1,
        PRIMARY KEY (`id`),
        KEY `idx_active` (`active`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
}

provider = waitProvider()
if not provider then
    fatal('No database found. Start oxmysql, mysql-async or ghmattimysql before bs_adminduty (or set Config.Server.Database.Provider / Adapter in server/config.lua).')
end

local ready = false
local deadline = GetGameTimer() + (cfg.WaitSeconds or 60) * 1000
while not ready and GetGameTimer() < deadline do
    local ok = pcall(function() DB.query('SELECT 1') end)
    if ok then ready = true else Wait(500) end
end
if not ready then fatal(('Could not connect to the database through %s.'):format(provider)) end

for _, sql in ipairs(SCHEMA) do DB.exec(sql) end
print(('^2[%s] database ready (%s)^7'):format(RESOURCE, provider))

function DB.Provider() return provider end

function DB.LoadPerms()
    local out = {}
    for _, r in ipairs(DB.query('SELECT `rank`, `permission`, `allowed` FROM `bs_adminduty_permissions`')) do
        out[r.rank .. '|' .. r.permission] = r.allowed == 1 or r.allowed == true
    end
    return out
end

function DB.SetPerm(rank, perm, allowed)
    if allowed == nil then
        DB.exec('DELETE FROM `bs_adminduty_permissions` WHERE `rank` = ? AND `permission` = ?', { rank, perm })
    else
        DB.exec('REPLACE INTO `bs_adminduty_permissions` (`rank`, `permission`, `allowed`) VALUES (?, ?, ?)', { rank, perm, allowed and 1 or 0 })
    end
end

function DB.LoadStaff()
    local out = {}
    for _, r in ipairs(DB.query('SELECT * FROM `bs_adminduty_staff`')) do
        out[r.identifier] = { rank = r.rank, name = r.name, by = r.assigned_by, at = r.assigned_at }
    end
    return out
end

function DB.SetStaff(identifier, rec)
    if not rec then
        DB.exec('DELETE FROM `bs_adminduty_staff` WHERE `identifier` = ?', { identifier })
    else
        DB.exec('REPLACE INTO `bs_adminduty_staff` (`identifier`, `rank`, `name`, `assigned_by`, `assigned_at`) VALUES (?, ?, ?, ?, ?)',
            { identifier, rec.rank, rec.name, rec.by, rec.at or os.time() })
    end
end

function DB.LoadLogs(limit)
    local rows = DB.query('SELECT * FROM `bs_adminduty_logs` ORDER BY `id` DESC LIMIT ?', { limit })
    local out = {}
    for i = #rows, 1, -1 do
        local r = rows[i]
        out[#out + 1] = {
            t = r.time, category = r.category, action = r.action,
            admin = r.admin, adminId = r.admin_id, adminRank = r.admin_rank, adminIdent = r.admin_identifier,
            target = r.target, targetId = r.target_id, targetIdent = r.target_identifier,
            details = r.details or '',
        }
    end
    return out
end

function DB.InsertLog(e)
    CreateThread(function()
        DB.exec([[INSERT INTO `bs_adminduty_logs`
            (`time`, `category`, `action`, `admin`, `admin_id`, `admin_rank`, `admin_identifier`, `target`, `target_id`, `target_identifier`, `details`)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
            { e.t, e.category, e.action, e.admin, e.adminId, e.adminRank, e.adminIdent, e.target, e.targetId, e.targetIdent, e.details })
    end)
end

function DB.TrimLogs(maxEntries, retentionDays)
    if (retentionDays or 0) > 0 then
        DB.exec('DELETE FROM `bs_adminduty_logs` WHERE `time` < ?', { os.time() - retentionDays * 86400 })
    end
    local rows = DB.query('SELECT `id` FROM `bs_adminduty_logs` ORDER BY `id` DESC LIMIT 1 OFFSET ?', { maxEntries })
    if rows[1] then DB.exec('DELETE FROM `bs_adminduty_logs` WHERE `id` <= ?', { rows[1].id }) end
end

function DB.LoadSessions(maxPer)
    local out = {}
    for _, r in ipairs(DB.query('SELECT * FROM `bs_adminduty_sessions` ORDER BY `id` ASC')) do
        local rec = out[r.identifier]
        if not rec then rec = { name = r.name or '', list = {} } out[r.identifier] = rec end
        rec.name = r.name or rec.name
        rec.list[#rec.list + 1] = { id = r.id, s = r.started_at, e = r.ended_at, secs = r.seconds, rank = r.rank }
    end
    for _, rec in pairs(out) do
        while #rec.list > maxPer do table.remove(rec.list, 1) end
    end
    return out
end

function DB.InsertSession(identifier, name, rank, startedAt, maxPer)
    local id = DB.insert('INSERT INTO `bs_adminduty_sessions` (`identifier`, `name`, `rank`, `started_at`, `ended_at`, `seconds`) VALUES (?, ?, ?, ?, 0, 0)',
        { identifier, name, rank, startedAt })
    DB.exec([[DELETE FROM `bs_adminduty_sessions` WHERE `identifier` = ? AND `id` NOT IN
        (SELECT `id` FROM (SELECT `id` FROM `bs_adminduty_sessions` WHERE `identifier` = ? ORDER BY `id` DESC LIMIT ?) AS keep)]],
        { identifier, identifier, maxPer })
    return id
end

function DB.UpdateSession(id, endedAt, seconds)
    if not id then return end
    DB.exec('UPDATE `bs_adminduty_sessions` SET `ended_at` = ?, `seconds` = ? WHERE `id` = ?', { endedAt, seconds, id })
end

function DB.LoadBans()
    local out = {}
    for _, r in ipairs(DB.query('SELECT * FROM `bs_adminduty_bans` ORDER BY `id` ASC')) do
        local ok, ids = pcall(json.decode, r.identifiers or '[]')
        out[#out + 1] = {
            id = r.id, ids = (ok and type(ids) == 'table') and ids or {}, name = r.name, reason = r.reason,
            by = r.banned_by, at = r.banned_at, exp = r.expires_at, active = r.active == 1 or r.active == true,
        }
    end
    return out
end

function DB.InsertBan(b)
    return DB.insert('INSERT INTO `bs_adminduty_bans` (`identifiers`, `name`, `reason`, `banned_by`, `banned_at`, `expires_at`, `active`) VALUES (?, ?, ?, ?, ?, ?, 1)',
        { json.encode(b.ids), b.name, b.reason, b.by, b.at, b.exp })
end

function DB.SetBanActive(id, active)
    DB.exec('UPDATE `bs_adminduty_bans` SET `active` = ? WHERE `id` = ?', { active and 1 or 0, id })
end
