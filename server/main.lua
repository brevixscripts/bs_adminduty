local RES = GetCurrentResourceName()
Duty = {}

local function call(fn, ...)
    if type(fn) ~= 'function' then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    print(('^1[%s] error in Editable function: %s^7'):format(RES, tostring(a)))
    return nil
end

local function notify(src, msg, kind)
    if Editable.Notify then call(Editable.Notify, src, msg, kind) end
end

local function str(v, max)
    if type(v) ~= 'string' then return '' end
    v = v:gsub('%c', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    return v:sub(1, max or 200)
end

local function num(v, min, max)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
    if min and v < min then return nil end
    if max and v > max then return nil end
    return v
end

local function trim(s, n)
    s = tostring(s or '')
    if #s > n then s = s:sub(1, n - 1) .. '…' end
    return s
end

local function licenseOf(src)
    return GetPlayerIdentifierByType(src, 'license') or GetPlayerIdentifierByType(src, 'license2')
end

local function fmtDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    return ('%02d:%02d:%02d'):format(math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

local function rangeStart(range)
    local d = os.date('*t')
    d.hour, d.min, d.sec = 0, 0, 0
    local midnight = os.time(d)
    if range == 'day' then return midnight end
    if range == 'week' then return midnight - ((os.date('*t').wday + 5) % 7) * 86400 end
    if range == 'month' then
        local m = os.date('*t')
        m.day, m.hour, m.min, m.sec = 1, 0, 0, 0
        return os.time(m)
    end
    return 0
end

local Callbacks = {}
local function onCallback(name, fn) Callbacks[name] = fn end

RegisterNetEvent('bs_adminduty:cb:req', function(id, name, ...)
    local src = source
    local fn = Callbacks[name]
    if type(id) ~= 'number' or not fn then return TriggerClientEvent('bs_adminduty:cb:res', src, id, nil) end
    local res = table.pack(pcall(fn, src, ...))
    if not res[1] then
        print(('^1[%s] callback error (%s): %s^7'):format(RES, tostring(name), tostring(res[2])))
        return TriggerClientEvent('bs_adminduty:cb:res', src, id, nil)
    end
    TriggerClientEvent('bs_adminduty:cb:res', src, id, table.unpack(res, 2, res.n))
end)

local Store = {}
local cache, dirty = {}, {}

function Store.get(name, default)
    if cache[name] == nil then
        local raw = GetResourceKvpString('bs_adminduty:' .. name)
        local ok, val = pcall(json.decode, raw or '')
        cache[name] = (ok and type(val) == 'table') and val or (default or {})
    end
    return cache[name]
end

function Store.save(name) dirty[name] = true end

function Store.flush()
    for name in pairs(dirty) do
        dirty[name] = nil
        SetResourceKvp('bs_adminduty:' .. name, json.encode(cache[name] or {}))
    end
end

CreateThread(function()
    while true do Wait(10000) Store.flush() end
end)

Perms = {}

local Defs = {}
for _, p in ipairs(Config.Permissions) do Defs[p.id] = p end

local TopLevel = 0
for _, r in pairs(Config.Ranks) do if r.level > TopLevel then TopLevel = r.level end end

local Overrides = {}
local Matrix = {}

function Perms.Rebuild()
    Matrix = {}
    for rank, r in pairs(Config.Ranks) do
        Matrix[rank] = {}
        for _, p in ipairs(Config.Permissions) do
            local allowed
            if r.level >= TopLevel then
                allowed = true
            else
                local minRank = p.min and Config.Ranks[p.min]
                allowed = minRank ~= nil and r.level >= minRank.level
                if not allowed and p.groups then
                    for _, g in ipairs(p.groups) do if g == rank then allowed = true break end end
                end
                local o = Overrides[rank .. '|' .. p.id]
                if o ~= nil then allowed = o end
            end
            Matrix[rank][p.id] = allowed
        end
    end
end

function Perms.Load()
    local fresh = {}
    for key, v in pairs(Store.get('perms')) do
        local rank, perm = key:match('^(.-)|(.+)$')
        if rank and Config.Ranks[rank] and Defs[perm] then fresh[key] = v == true end
    end
    Overrides = fresh
    Perms.Rebuild()
end
Perms.Load()

local rankCache = {}

local function resolveRank(src)
    local g = call(Editable.GetGroup, src)
    if type(g) == 'string' and Config.Ranks[g] then return g, 'hook' end

    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        local r = Config.Admins[id]
        if r and Config.Ranks[r] then return r, 'config' end
    end

    local lic = licenseOf(src)
    local st = lic and Store.get('staff')[lic]
    if st and Config.Ranks[st.rank] then return st.rank, 'store' end

    if Config.UseAce then
        local best
        for key, r in pairs(Config.Ranks) do
            if IsPlayerAceAllowed(tostring(src), Config.AcePrefix .. key) and (not best or r.level > Config.Ranks[best].level) then best = key end
        end
        if best then return best, 'ace' end
    end

    local fg = call(Editable.FrameworkGroup, src)
    if type(fg) == 'string' and Config.Ranks[fg] then return fg, 'framework' end
    return nil
end

function Perms.RankOf(src)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return nil end
    local c = rankCache[src]
    local now = GetGameTimer()
    if c and now - c.at < 2000 then return c.rank, c.source end
    local rank, source = resolveRank(src)
    rankCache[src] = { rank = rank, source = source, at = now }
    return rank, source
end

function Perms.Invalidate(src) rankCache[src] = nil end

function Perms.Level(src)
    local rank = Perms.RankOf(src)
    return rank and Config.Ranks[rank].level or 0
end

function Perms.Outranks(src, target) return Perms.Level(src) > Perms.Level(target) end
function Perms.Has(rank, perm) return Matrix[rank] ~= nil and Matrix[rank][perm] == true end

function Perms.Check(src, perm)
    local d = Duty[src]
    if not d then return false, L('sv.not_on_duty') end
    local rank = Perms.RankOf(src)
    if not rank then return false, L('sv.no_rank') end
    if rank ~= d.rank then return false, L('sv.rank_changed') end
    if not Perms.Has(rank, perm) then return false, L('sv.no_perm', L('perm.' .. perm)) end
    return true
end

function Perms.MapFor(rank)
    local out = {}
    if Matrix[rank] then for id, v in pairs(Matrix[rank]) do if v then out[id] = true end end end
    return out
end

function Perms.Snapshot()
    local ranks = {}
    for key, r in pairs(Config.Ranks) do
        ranks[#ranks + 1] = { id = key, label = r.label, color = r.color, level = r.level, top = r.level >= TopLevel }
    end
    table.sort(ranks, function(a, b) return a.level > b.level end)

    local perms = {}
    for _, p in ipairs(Config.Permissions) do
        perms[#perms + 1] = { id = p.id, cat = p.cat, label = L('perm.' .. p.id), desc = L('perm.' .. p.id .. '.desc'), min = p.min, groups = p.groups or {} }
    end

    local cats = {}
    for _, c in ipairs(Config.PermCategories) do cats[#cats + 1] = { id = c, label = L('permcat.' .. c) } end

    local matrix, overridden = {}, {}
    for rank, perm in pairs(Matrix) do
        matrix[rank] = {}
        for id, v in pairs(perm) do matrix[rank][id] = v end
    end
    for k, v in pairs(Overrides) do overridden[k] = v end
    return { ranks = ranks, perms = perms, cats = cats, matrix = matrix, overridden = overridden }
end

function Perms.SaveBatch(changes)
    if type(changes) ~= 'table' then return false end
    local stored, n = Store.get('perms'), 0
    for _, c in ipairs(changes) do
        local r, def = type(c) == 'table' and Config.Ranks[c.rank], type(c) == 'table' and Defs[c.perm]
        if r and def and r.level < TopLevel then
            stored[c.rank .. '|' .. c.perm] = c.allowed ~= nil and (c.allowed == true) or nil
            n = n + 1
        end
    end
    Store.save('perms')
    Perms.Load()
    return true, n
end

Logs = {}

local LogCfg = Config.Logs
local logData = Store.get('logs')
local logQueue = {}

if (LogCfg.RetentionDays or 0) > 0 then
    local limit, kept = os.time() - LogCfg.RetentionDays * 86400, {}
    for _, e in ipairs(logData) do if (e.t or 0) >= limit then kept[#kept + 1] = e end end
    cache['logs'] = kept
    logData = kept
    Store.save('logs')
end

local function who(src)
    src = tonumber(src)
    if not src or src <= 0 then return { id = 0, name = L('sv.console'), identifier = 'console', rank = 'console' } end
    return {
        id = src,
        name = call(Editable.GetPlayerName, src) or GetPlayerName(src) or ('ID ' .. src),
        identifier = licenseOf(src) or 'unknown',
        rank = (Duty[src] and Duty[src].rank) or Perms.RankOf(src) or 'user',
    }
end
Logs.Who = who

local function webhookFor(category)
    local sc = Config.Server or {}
    local url = sc.Webhooks and sc.Webhooks[category] or ''
    if url == '' then url = sc.Webhook or '' end
    return url
end

function Logs.Add(category, action, actor, target, details)
    local cat = Config.LogCategories[category] and category or 'system'
    local a = actor ~= nil and who(actor) or nil
    local t = target ~= nil and who(target) or nil
    details = trim(details, 900)

    local entry = {
        t = os.time(), category = cat, action = action,
        admin = a and trim(a.name, 80) or nil, adminId = a and a.id or nil, adminRank = a and a.rank or nil, adminIdent = a and a.identifier or nil,
        target = t and trim(t.name, 80) or nil, targetId = t and t.id or nil, targetIdent = t and t.identifier or nil,
        details = details,
    }

    if LogCfg.Store then
        logData[#logData + 1] = entry
        while #logData > (LogCfg.MaxEntries or 2500) do table.remove(logData, 1) end
        Store.save('logs')
    end

    if LogCfg.Console then
        print(('^5[%s]^7 [%s] %s | %s%s | %s'):format(RES, cat, action,
            a and ('%s (#%s/%s)'):format(a.name, a.id, a.rank) or '-',
            t and (' -> %s (#%s)'):format(t.name, t.id) or '', details))
    end

    if LogCfg.Discord then
        local url = webhookFor(cat)
        if url ~= '' then
            local fields = {}
            if a then fields[#fields + 1] = { name = L('wh.admin'), inline = true, value = ('**%s**\nID: `%s` · %s: `%s`\n`%s`'):format(trim(a.name, 60), a.id, L('wh.rank'), a.rank, trim(a.identifier, 60)) } end
            if t then fields[#fields + 1] = { name = L('wh.target'), inline = true, value = ('**%s**\nID: `%s`\n`%s`'):format(trim(t.name, 60), t.id, trim(t.identifier, 60)) } end
            if details ~= '' then fields[#fields + 1] = { name = L('wh.details'), value = trim(details, 1000), inline = false } end
            logQueue[#logQueue + 1] = { url = url, body = {
                username = LogCfg.Username or 'BS Admin Duty',
                embeds = {{
                    title = ('%s · %s'):format(L('logcat.' .. cat), action),
                    color = Config.LogCategories[cat].color, fields = fields,
                    footer = { text = 'Brevix Scripts · Admin Duty' }, timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
                }},
            } }
        end
    end
    return entry
end

CreateThread(function()
    while true do
        Wait(600)
        local item = table.remove(logQueue, 1)
        if item then
            PerformHttpRequest(item.url, function(status, _, headers)
                if status == 429 then
                    item.tries = (item.tries or 0) + 1
                    if item.tries < 4 then
                        local retry = tonumber(headers and (headers['retry-after'] or headers['Retry-After'])) or 2
                        SetTimeout(math.ceil(retry * 1000), function() table.insert(logQueue, 1, item) end)
                    end
                end
            end, 'POST', json.encode(item.body), { ['Content-Type'] = 'application/json' })
        end
    end
end)

function Logs.Counts(range)
    local from, out = rangeStart(range), {}
    for _, e in ipairs(logData) do
        if e.t >= from then out[e.category] = (out[e.category] or 0) + 1 end
    end
    return out
end

function Logs.Query(filter)
    filter = filter or {}
    local from = rangeStart(filter.range)
    local cat = (filter.category and Config.LogCategories[filter.category]) and filter.category or nil
    local q = filter.search and tostring(filter.search):sub(1, 60):lower() or ''
    local limit = math.min(tonumber(filter.limit) or 40, 100)
    local offset = math.max(tonumber(filter.offset) or 0, 0)

    local out, skipped = {}, 0
    for i = #logData, 1, -1 do
        local e = logData[i]
        if e.t < from then break end
        if (not cat or e.category == cat) then
            local match = q == '' or ((e.admin or '') .. ' ' .. (e.target or '') .. ' ' .. e.action .. ' ' .. (e.details or '') .. ' ' .. (e.adminIdent or '')):lower():find(q, 1, true)
            if match then
                if skipped < offset then skipped = skipped + 1
                else
                    out[#out + 1] = e
                    if #out >= limit then break end
                end
            end
        end
    end
    return out
end

function Logs.Recent(n)
    local out = {}
    for i = #logData, math.max(1, #logData - (n or 20) + 1), -1 do out[#out + 1] = logData[i] end
    return out
end

function Logs.ForTarget(identifier, limit)
    local out = {}
    for i = #logData, 1, -1 do
        local e = logData[i]
        if e.targetIdent == identifier and not e.action:find(':denied$') and e.action ~= 'playerinfo' and e.action ~= 'playerhistory' then
            out[#out + 1] = e
            if #out >= (limit or 40) then break end
        end
    end
    return out
end

exports('Log', function(category, action, actor, target, details)
    Logs.Add(category, tostring(action), actor, target, details)
end)

Discord = {}
local dcCache, dcPending = {}, {}

local function dcToken() return Config.Server and Config.Server.DiscordToken or '' end

local function dcFetch(did)
    if dcPending[did] then return end
    dcPending[did] = true
    PerformHttpRequest('https://discord.com/api/v10/users/' .. did, function(status, body)
        dcPending[did] = nil
        local ok, data = pcall(json.decode, body or '')
        if status == 200 and ok and type(data) == 'table' then
            local url = false
            if data.avatar then
                local ext = tostring(data.avatar):sub(1, 2) == 'a_' and 'gif' or 'png'
                url = ('https://cdn.discordapp.com/avatars/%s/%s.%s?size=128'):format(did, data.avatar, ext)
            end
            dcCache[did] = { url = url, name = data.global_name or data.username, at = os.time() }
        else
            dcCache[did] = { url = false, at = os.time(), err = true }
        end
    end, 'GET', '', { ['Authorization'] = 'Bot ' .. dcToken() })
end

function Discord.Get(src, wait)
    if not Config.Discord.Enabled or dcToken() == '' then return nil end
    local id = GetPlayerIdentifierByType(src, 'discord')
    local did = id and id:gsub('^discord:', '') or nil
    if not did then return nil end
    local c = dcCache[did]
    local ttl = c and (c.err and 600 or Config.Discord.CacheSeconds) or 0
    if not c or os.time() - c.at > ttl then
        dcFetch(did)
        if wait and not c then
            local t = GetGameTimer()
            while dcPending[did] and GetGameTimer() - t < 2500 do Wait(50) end
            c = dcCache[did]
        end
    end
    if c and c.url then return c.url, c.name end
    return nil, c and c.name or nil
end

local function character(src) return call(Editable.GetCharacter, src) end

local function charName(src)
    local c = character(src)
    if c and type(c.name) == 'string' and c.name ~= '' then return c.name end
    return nil
end

local function tagName(src)
    local name
    if Config.TagName == 'character' then name = charName(src) end
    name = name or call(Editable.GetPlayerName, src) or GetPlayerName(src) or ('ID ' .. src)
    return (tostring(name):gsub('[~%c]', '')):sub(1, 28)
end

local function pname(id) return GetPlayerName(id) or ('ID ' .. id) end

local ActionState = { frozen = {}, returns = {} }

local Sessions = Store.get('sessions')
for _, rec in pairs(Sessions) do
    for _, s in ipairs(rec.list or {}) do s.live = nil end
end

local function sessSecs(s) return s.live and (os.time() - s.s) or (s.secs or 0) end

local function buildList()
    local list = {}
    for src, d in pairs(Duty) do
        local r = Config.Ranks[d.rank]
        if r then list[tostring(src)] = { rank = d.rank, label = r.label, color = r.color, name = tagName(src) } end
    end
    return list
end

local function broadcastList(target)
    TriggerClientEvent('bs_adminduty:cl:dutyList', target or -1, buildList())
end

RegisterNetEvent('bs_adminduty:sv:sync', function() broadcastList(source) end)

local function syncTagState(src)
    if not GetPlayerName(src) then return end
    local d = Duty[src]
    local hide = d and (d.features.hidetag or d.features.invisible or (Config.Noclip.AutoInvisible and d.features.noclip)) or nil
    Player(src).state:set('bs_hidetag', hide and true or nil, true)
end

local function caps()
    return {
        character = Editable.GetCharacter ~= nil, money = Editable.Money ~= nil, setjob = Editable.SetJob ~= nil,
        giveitem = Editable.GiveItem ~= nil, inventory = Editable.OpenInventory ~= nil, jail = Editable.Jail ~= nil,
        kick = Editable.Kick ~= nil, ban = Config.Ban.BuiltIn or Editable.Ban ~= nil, unban = Config.Ban.BuiltIn or Editable.Unban ~= nil,
        banhistory = Config.Ban.BuiltIn or Editable.GetBanHistory ~= nil, setgroup = Editable.GetGroup == nil, vehowner = Editable.VehicleOwner ~= nil,
        tuning = true,
    }
end

local function buildState(src)
    local rank = Perms.RankOf(src)
    local d = Duty[src]
    if not rank then return { staff = false } end
    local r = Config.Ranks[rank]
    return {
        staff = true, duty = d ~= nil,
        rank = rank, rankLabel = r.label, color = r.color, level = r.level,
        name = tagName(src),
        elapsed = d and (os.time() - d.since) or 0,
        perms = d and Perms.MapFor(rank) or {},
        canDuty = Perms.Has(rank, 'duty'), canMenu = Perms.Has(rank, 'menu'),
        features = d and d.features or {},
        caps = caps(),
    }
end

local function pushState(src) TriggerClientEvent('bs_adminduty:cl:state', src, buildState(src)) end

function SetDuty(src, state, reason)
    local d = Duty[src]

    if state then
        if d then return false, L('sv.already_on_duty') end
        local rank = Perms.RankOf(src)
        if not rank then
            Logs.Add('security', 'duty:denied', src, nil, L('log.duty_no_rank'))
            return false, L('sv.no_rank')
        end
        if not Perms.Has(rank, 'duty') then
            Logs.Add('security', 'duty:denied', src, nil, L('log.duty_no_perm', rank))
            return false, L('sv.rank_cant_duty')
        end

        local sess = { s = os.time(), e = 0, secs = 0, rank = rank, live = true }
        Duty[src] = { rank = rank, since = os.time(), features = {}, sess = sess }

        local lic = licenseOf(src) or ('src:' .. src)
        local rec = Sessions[lic]
        if not rec then rec = { name = '', list = {} } Sessions[lic] = rec end
        rec.name = tagName(src)
        rec.list[#rec.list + 1] = sess
        while #rec.list > (Config.Sessions.MaxPerAdmin or 400) do table.remove(rec.list, 1) end
        Store.save('sessions')

        Logs.Add('duty', 'duty:on', src, nil, L('log.duty_on', Config.Ranks[rank].label))

        for _, name in ipairs(Config.AutoFeatures or {}) do
            if Config.Features[name] and Perms.Has(rank, 'self.' .. name) then
                Duty[src].features[name] = true
                Logs.Add('feature', name .. ':on', src, nil, L('log.feat_auto', L('feat.' .. name)))
            end
        end
        syncTagState(src)

        for other in pairs(Duty) do
            if other ~= src then notify(other, L('sv.staff_on', tagName(src), Config.Ranks[rank].label), 'info') end
        end
    else
        if not d then return false, L('sv.not_on_duty_self') end
        local seconds = os.time() - d.since
        local active = {}
        for name in pairs(d.features) do active[#active + 1] = name end

        if d.specBucket then SetPlayerRoutingBucket(src, d.specBucket) end

        Duty[src] = nil
        if GetPlayerName(src) then Player(src).state:set('bs_hidetag', nil, true) end
        if d.sess then
            d.sess.live = nil
            d.sess.e, d.sess.secs = os.time(), seconds
            Store.save('sessions')
        end
        Logs.Add('duty', 'duty:off', src, nil, L('log.duty_off', reason and (' (' .. reason .. ')') or '', fmtDuration(seconds),
            #active > 0 and (' | ' .. L('log.active_features', table.concat(active, ', '))) or ''))
        for other in pairs(Duty) do notify(other, L('sv.staff_off', GetPlayerName(src) or src), 'info') end
    end

    broadcastList()
    if GetPlayerName(src) then pushState(src) end
    call(Editable.OnDutyChange, src, state, Duty[src] and Duty[src].rank or nil)
    return true
end

CreateThread(function()
    while true do
        Wait(60000)
        local now, any = os.time(), false
        for _, d in pairs(Duty) do
            if d.sess then d.sess.secs, d.sess.e, any = now - d.sess.s, now, true end
        end
        if any then Store.save('sessions') end
    end
end)

onCallback('bs_adminduty:toggleDuty', function(src)
    local ok, msg = SetDuty(src, Duty[src] == nil)
    return { ok = ok, msg = msg, duty = Duty[src] ~= nil }
end)

RegisterCommand(Config.Commands.duty, function(src)
    if src == 0 then return print(('[%s] %s'):format(RES, L('sv.players_only'))) end
    local ok, msg = SetDuty(src, Duty[src] == nil)
    if not ok then notify(src, msg, 'error') end
end, false)

onCallback('bs_adminduty:getState', function(src) return buildState(src) end)

onCallback('bs_adminduty:feature', function(src, name, state)
    local def = type(name) == 'string' and Config.Features[name]
    if not def then return { ok = false, msg = L('sv.unknown_feature') } end

    local ok, why = Perms.Check(src, 'self.' .. name)
    if not ok then
        Logs.Add('security', 'feature:denied', src, nil, ('%s - %s'):format(name, why))
        return { ok = false, msg = why }
    end

    state = state == true
    local d = Duty[src]
    d.features[name] = state or nil
    syncTagState(src)
    Logs.Add('feature', name .. (state and ':on' or ':off'), src, nil, L(state and 'log.feat_on' or 'log.feat_off', L('feat.' .. name)))
    return { ok = true, state = state, features = d.features }
end)

RegisterNetEvent('bs_adminduty:sv:featureOff', function(name)
    local src = source
    local d = Duty[src]
    if d and type(name) == 'string' and d.features[name] then
        d.features[name] = nil
        syncTagState(src)
        Logs.Add('feature', name .. ':off', src, nil, L('log.feat_client_off'))
    end
end)

local rosterCache, rosterAt = nil, 0

local function buildRoster()
    local now = GetGameTimer()
    if rosterCache and now - rosterAt < 900 then return rosterCache end

    local list = {}
    for _, p in ipairs(GetPlayers()) do
        local id = tonumber(p)
        local ped = GetPlayerPed(id)
        local c = ped ~= 0 and GetEntityCoords(ped) or vec3(0, 0, 0)
        local ch = character(id) or {}
        local job = ch.job or {}
        local rank = Perms.RankOf(id)
        list[#list + 1] = {
            id = id,
            name = call(Editable.GetPlayerName, id) or GetPlayerName(id) or '?',
            char = ch.name,
            job = job.label or job.name or '-',
            grade = job.gradeLabel or '',
            group = ch.group or (rank and Config.Ranks[rank].label) or L('group.user'),
            rank = Duty[id] and Duty[id].rank or nil,
            ping = GetPlayerPing(id),
            hp = ped ~= 0 and math.max(0, GetEntityHealth(ped) - 100) or 0,
            armor = ped ~= 0 and GetPedArmour(ped) or 0,
            x = math.floor(c.x * 10) / 10, y = math.floor(c.y * 10) / 10, z = math.floor(c.z * 10) / 10,
            jobDuty = job.onDuty, jobName = job.name,
            frozen = ActionState.frozen[id] == true,
        }
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    rosterCache, rosterAt = list, now
    return list
end

onCallback('bs_adminduty:roster', function(src)
    if not Perms.Check(src, 'menu') then return {} end
    return buildRoster()
end)

onCallback('bs_adminduty:rosterLite', function(src)
    if not (Perms.Check(src, 'self.names') or Perms.Check(src, 'self.blips')) then return {} end
    local out = {}
    for _, p in ipairs(buildRoster()) do
        out[tostring(p.id)] = { n = p.name, c = p.char, j = p.job, jn = p.jobName, jd = p.jobDuty, g = p.group, x = p.x, y = p.y, z = p.z, r = p.rank }
    end
    return out
end)

onCallback('bs_adminduty:overview', function(src)
    if not Perms.Check(src, 'menu') then return nil end
    local d = Duty[src]
    local lic = licenseOf(src) or ('src:' .. src)

    local staff = {}
    for id, dd in pairs(Duty) do
        local r = Config.Ranks[dd.rank]
        staff[#staff + 1] = { id = id, name = tagName(id), rank = dd.rank, avatar = Discord.Get(id), label = r.label, color = r.color, since = dd.since, level = r.level }
    end
    table.sort(staff, function(a, b) return a.level > b.level end)

    local total, today, midnight = 0, 0, rangeStart('day')
    local rec = Sessions[lic]
    for _, s in ipairs(rec and rec.list or {}) do
        if not s.live then
            total = total + (s.secs or 0)
            if s.s >= midnight then today = today + (s.secs or 0) end
        end
    end
    local current = os.time() - d.since

    local recent = {}
    if Perms.Has(d.rank, 'logs.view') then recent = Logs.Recent(8) end

    return {
        online = #GetPlayers(), maxClients = GetConvarInt('sv_maxclients', 48),
        staff = staff,
        session = { current = current, today = today + current, total = total + current },
        recent = recent,
    }
end)

onCallback('bs_adminduty:logs', function(src, filter)
    local ok = Perms.Check(src, 'logs.view')
    if not ok then
        Logs.Add('security', 'logs:denied', src, nil, L('log.logs_denied'))
        return nil
    end
    filter = type(filter) == 'table' and filter or {}
    local counts = Logs.Counts(filter.range)
    local cats = {}
    for id, c in pairs(Config.LogCategories) do
        cats[#cats + 1] = { id = id, label = L('logcat.' .. id), color = ('#%06x'):format(c.color), order = c.order or 99, count = counts[id] or 0 }
    end
    table.sort(cats, function(a, b) return a.order < b.order end)
    return { rows = Logs.Query(filter), cats = cats }
end)

onCallback('bs_adminduty:dutyStats', function(src, opts)
    if not Perms.Check(src, 'menu') then return nil end
    opts = type(opts) == 'table' and opts or {}
    local ranges = { day = true, week = true, month = true, all = true }
    local range = ranges[opts.range] and opts.range or 'week'
    local canAll = Perms.Check(src, 'dutytime.all') == true
    local from = rangeStart(range)

    local own = licenseOf(src) or ('src:' .. src)
    local target = own
    if canAll and type(opts.identifier) == 'string' and Sessions[opts.identifier] then target = opts.identifier end

    local function rankLabel(k) return Config.Ranks[k] and Config.Ranks[k].label or k end

    local rows = {}
    for lic, rec in pairs(Sessions) do
        if canAll or lic == own then
            local secs, n, live, lastRank = 0, 0, false, nil
            for _, s in ipairs(rec.list) do
                if s.s >= from then secs, n, lastRank = secs + sessSecs(s), n + 1, s.rank end
                if s.live then live = true end
            end
            if n > 0 then
                rows[#rows + 1] = { identifier = lic, name = rec.name, rank = lastRank, rankLabel = rankLabel(lastRank), secs = secs, sessions = n, live = live }
            end
        end
    end
    table.sort(rows, function(a, b) return a.secs > b.secs end)
    while #rows > 100 do table.remove(rows) end

    local rec = Sessions[target] or { name = '-', list = {} }
    local t = { day = 0, week = 0, month = 0, total = 0, sessions = #rec.list }
    local starts = { day = rangeStart('day'), week = rangeStart('week'), month = rangeStart('month') }
    local daily, sessions = {}, {}
    local dayMap, dayCount, dayFrom = {}, {}, os.time() - 29 * 86400
    for _, s in ipairs(rec.list) do
        local secs = sessSecs(s)
        t.total = t.total + secs
        for k, v in pairs(starts) do if s.s >= v then t[k] = t[k] + secs end end
        if s.s >= dayFrom then
            local key = os.date('%Y-%m-%d', s.s)
            dayMap[key] = (dayMap[key] or 0) + secs
            dayCount[key] = (dayCount[key] or 0) + 1
        end
    end
    for k, v in pairs(dayMap) do daily[#daily + 1] = { d = k, secs = v, n = dayCount[k] } end
    table.sort(daily, function(a, b) return a.d < b.d end)

    for i = #rec.list, math.max(1, #rec.list - 39), -1 do
        local s = rec.list[i]
        sessions[#sessions + 1] = { s = s.s, e = s.live and nil or s.e, seconds = sessSecs(s), rankLabel = rankLabel(s.rank), live = s.live or nil }
    end

    return { range = range, canAll = canAll, rows = rows, own = own, target = target, targetName = rec.name or '-',
        totals = t, daily = daily, sessions = sessions, today = os.date('%Y-%m-%d') }
end)

local function canManage(src, what)
    local ok, why = Perms.Check(src, 'perms.manage')
    if not ok then
        Logs.Add('security', 'perms:denied', src, nil, ('%s - %s'):format(what, why))
        return false, why
    end
    return true
end

local function broadcastPerms()
    for s in pairs(Duty) do pushState(s) end
end

onCallback('bs_adminduty:permsGet', function(src)
    if not canManage(src, 'permsGet') then return nil end
    Perms.Load()
    return Perms.Snapshot()
end)

onCallback('bs_adminduty:permsSave', function(src, changes)
    local ok, why = canManage(src, 'permsSave')
    if not ok then return { ok = false, msg = why } end
    if type(changes) ~= 'table' or #changes > 2000 then return { ok = false, msg = L('sv.bad_data') } end
    local list = {}
    for _, c in ipairs(changes) do
        if type(c) == 'table' and type(c.rank) == 'string' and type(c.perm) == 'string' then
            list[#list + 1] = { rank = c.rank, perm = c.perm, allowed = (c.allowed ~= nil) and (c.allowed == true) or nil }
        end
    end
    local done, n = Perms.SaveBatch(list)
    if not done then return { ok = false, msg = L('sv.bad_data') } end
    Logs.Add('perms', 'perm:save', src, nil, L('log.perm_save', n))
    broadcastPerms()
    return { ok = true, count = n, snapshot = Perms.Snapshot() }
end)

onCallback('bs_adminduty:staff', function(src)
    if not canManage(src, 'staff') then return nil end
    local myLevel = Perms.Level(src)
    local map = {}

    local function add(ident, rank, source, name)
        if not Config.Ranks[rank] then return end
        local e = map[ident] or { identifier = ident }
        e.rank, e.source = rank, source
        e.name = name or e.name
        map[ident] = e
    end
    for lic, st in pairs(Store.get('staff')) do add(lic, st.rank, 'store', st.name) end
    for ident, rank in pairs(Config.Admins) do add(ident, rank, 'config') end
    for _, p in ipairs(GetPlayers()) do
        local id = tonumber(p)
        local rank, source = Perms.RankOf(id)
        if rank then
            local ident = licenseOf(id) or ('src:' .. id)
            add(ident, rank, source, tagName(id))
            local e = map[ident]
            e.online, e.id, e.duty, e.account, e.avatar = true, id, Duty[id] ~= nil, GetPlayerName(id), Discord.Get(id)
        end
    end

    local out = {}
    for _, e in pairs(map) do
        local r = Config.Ranks[e.rank]
        out[#out + 1] = {
            identifier = e.identifier, name = e.name or trim(e.identifier, 28), account = e.account, avatar = e.avatar,
            rank = e.rank, label = r.label, color = r.color, level = r.level, source = e.source,
            online = e.online == true, id = e.id, duty = e.duty == true,
            removable = e.source == 'store' and r.level < myLevel and e.id ~= src,
        }
    end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        return (a.name or '') < (b.name or '')
    end)
    return out
end)

onCallback('bs_adminduty:staffRemove', function(src, identifier)
    local ok, why = canManage(src, 'staffRemove')
    if not ok then return { ok = false, msg = why } end
    if type(identifier) ~= 'string' or identifier == '' then return { ok = false, msg = L('sv.bad_data') } end

    local staff = Store.get('staff')
    local st = staff[identifier]
    if not st then return { ok = false, msg = L('sv.staff_not_removable') } end
    if identifier == licenseOf(src) then return { ok = false, msg = L('sv.staff_self') } end
    local r = Config.Ranks[st.rank]
    if r and r.level >= Perms.Level(src) then return { ok = false, msg = L('sv.staff_lower_only') } end

    staff[identifier] = nil
    Store.save('staff')
    for _, p in ipairs(GetPlayers()) do
        local id = tonumber(p)
        if licenseOf(id) == identifier then
            Perms.Invalidate(id)
            if Duty[id] then SetDuty(id, false, L('log.rank_removed')) end
            pushState(id)
        end
    end
    Logs.Add('perms', 'perm:staffRemove', src, nil, L('log.staff_removed', st.name or identifier, identifier, st.rank))
    return { ok = true, msg = L('sv.staff_removed', st.name or identifier) }
end)

local joinedAt = {}
AddEventHandler('playerJoining', function() joinedAt[source] = os.time() end)
CreateThread(function()
    Wait(1000)
    for _, p in ipairs(GetPlayers()) do joinedAt[tonumber(p)] = joinedAt[tonumber(p)] or os.time() end
end)

local infoLogged = {}

onCallback('bs_adminduty:playerInfo', function(src, targetId)
    if not Perms.Check(src, 'menu') then return nil end
    local t = tonumber(targetId)
    if not t or not GetPlayerName(t) then return nil end

    local seeIds = Perms.Check(src, 'player.identifiers') == true
    local key = src .. ':' .. t
    if not infoLogged[key] or os.time() - infoLogged[key] > 60 then
        infoLogged[key] = os.time()
        Logs.Add('monitor', 'playerinfo', src, t, L(seeIds and 'log.info_with_ids' or 'log.info_no_ids'))
    end

    local ped = GetPlayerPed(t)
    local c = ped ~= 0 and GetEntityCoords(ped) or vec3(0, 0, 0)
    local veh = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
    local ch = character(t)
    local tRank = Perms.RankOf(t)

    local info = {
        id = t, name = call(Editable.GetPlayerName, t) or GetPlayerName(t), char = ch and ch.name, ping = GetPlayerPing(t),
        identity = ch and ch.identity or nil, job = ch and ch.job or nil, accounts = ch and ch.accounts or nil,
        group = ch and ch.group or (tRank and Config.Ranks[tRank].label) or L('group.user'),
        adminRank = Duty[t] and Config.Ranks[Duty[t].rank] and Config.Ranks[Duty[t].rank].label or nil,
        staffRank = tRank and Config.Ranks[tRank].label or nil,
        frozen = ActionState.frozen[t] == true,
        status = {
            hp = ped ~= 0 and math.max(0, GetEntityHealth(ped) - 100) or 0,
            armor = ped ~= 0 and GetPedArmour(ped) or 0,
            x = math.floor(c.x * 10) / 10, y = math.floor(c.y * 10) / 10, z = math.floor(c.z * 10) / 10,
            heading = ped ~= 0 and math.floor(GetEntityHeading(ped)) or 0,
            bucket = GetPlayerRoutingBucket(t),
            plate = veh ~= 0 and ((GetVehicleNumberPlateText(veh) or ''):gsub('%s+$', '')) or nil,
            online = joinedAt[t] and (os.time() - joinedAt[t]) or nil,
        },
        canIds = seeIds,
    }

    if seeIds then
        local ids = {}
        for _, id in ipairs(GetPlayerIdentifiers(t)) do
            local kind, value = id:match('^(%w+):(.+)$')
            if kind and kind ~= 'ip' then ids[#ids + 1] = { kind = kind, value = value } end
        end
        table.sort(ids, function(a, b) return a.kind < b.kind end)
        info.identifiers = ids
        info.ip = ((GetPlayerEndpoint(t) or ''):gsub(':%d+$', ''))
    end

    info.avatar, info.discordName = Discord.Get(t, true)
    return info
end)

local Bans = Store.get('bans')

local function banIdentifiers(src)
    local ids = {}
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if not id:find('^ip:') then ids[#ids + 1] = id end
    end
    return ids
end

local function parseDuration(v)
    if v == 'perm' then return 0 end
    local n, unit = tostring(v):match('^(%d+)([hd])$')
    if not n then return nil end
    return tonumber(n) * (unit == 'h' and 3600 or 86400)
end

local function activeBan(identifiers)
    local now = os.time()
    for i = #Bans, 1, -1 do
        local b = Bans[i]
        if b.active and (b.exp == 0 or b.exp > now) then
            for _, id in ipairs(b.ids) do
                for _, mine in ipairs(identifiers) do
                    if id == mine then return b end
                end
            end
        end
    end
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
    if not Config.Ban.BuiltIn then return end
    local src = source
    deferrals.defer()
    Wait(0)
    local b = activeBan(banIdentifiers(src))
    if b then
        deferrals.done(L('ban.connect', b.id, b.reason, b.exp == 0 and L('ban.perm') or os.date('%Y-%m-%d %H:%M', b.exp)))
    else
        deferrals.done()
    end
end)

onCallback('bs_adminduty:playerHistory', function(src, targetId)
    if not Perms.Check(src, 'menu') then return nil end
    if not Perms.Check(src, 'player.history') then return { denied = true } end
    local t = tonumber(targetId)
    if not t or not GetPlayerName(t) then return nil end

    Logs.Add('monitor', 'playerhistory', src, t, L('log.history_opened'))
    local lic = licenseOf(t) or ('src:' .. t)
    local mine, out = banIdentifiers(t), { counts = {} }

    if Editable.GetBanHistory then
        local rows = call(Editable.GetBanHistory, src, t, mine)
        if type(rows) == 'table' then
            out.bans = {}
            for i, r in ipairs(rows) do
                if i > 25 then break end
                local exp = tonumber(r.exp)
                out.bans[#out.bans + 1] = {
                    ban_id = r.ban_id or r.id, reason = r.reason, banned_by = r.banned_by or r.by, at = tonumber(r.at) or os.time(),
                    exp = (exp and exp ~= 0) and exp or nil, active = (r.active == false or r.active == 0) and 0 or 1,
                }
            end
        end
    elseif Config.Ban.BuiltIn then
        out.bans = {}
        for i = #Bans, 1, -1 do
            local b = Bans[i]
            local match = false
            for _, id in ipairs(b.ids) do
                for _, m in ipairs(mine) do if id == m then match = true end end
            end
            if match and #out.bans < 25 then
                out.bans[#out.bans + 1] = { ban_id = b.id, reason = b.reason, banned_by = b.by, at = b.at, exp = b.exp ~= 0 and b.exp or nil, active = b.active and 1 or 0 }
            end
        end
    end

    out.actions = {}
    for _, e in ipairs(Logs.ForTarget(lic, 40)) do
        out.actions[#out.actions + 1] = { t = e.t, category = e.category, action = e.action, admin = e.admin, details = e.details }
    end

    local watch = { kick = true, ban = true, kill = true, freeze = true }
    for _, e in ipairs(logData) do
        if e.targetIdent == lic and watch[e.action] then out.counts[e.action] = (out.counts[e.action] or 0) + 1 end
    end
    return out
end)

local Actions = {}
local lastAction = {}

local function coordsOf(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return nil end
    local c = GetEntityCoords(ped)
    return { x = c.x, y = c.y, z = c.z }
end

local function needReason(data)
    local reason = str(data.reason, 200)
    if #reason < 3 then return nil, L('sv.need_reason') end
    return reason
end

Actions.heal = { perm = 'player.heal', target = true, cat = 'player', run = function(src, t)
    TriggerClientEvent('bs_adminduty:cl:heal', t)
    notify(t, L('sv.healed_by_admin'), 'success')
    return true, L('sv.healed', pname(t)), nil, L('log.heal')
end }

Actions.armor = { perm = 'player.armor', target = true, cat = 'player', run = function(src, t)
    TriggerClientEvent('bs_adminduty:cl:armor', t)
    if t ~= src then notify(t, L('sv.armor_by_admin'), 'success') end
    return true, L('sv.armored', pname(t)), nil, L('log.armor')
end }

Actions.kill = { perm = 'player.kill', target = true, cat = 'moderation', punitive = true, run = function(src, t)
    TriggerClientEvent('bs_adminduty:cl:kill', t)
    return true, L('sv.killed', pname(t)), nil, L('log.kill')
end }

Actions.freeze = { perm = 'player.freeze', target = true, cat = 'moderation', punitive = true, run = function(src, t, data)
    local state = data.state
    if type(state) ~= 'boolean' then state = not ActionState.frozen[t] end
    ActionState.frozen[t] = state or nil
    TriggerClientEvent('bs_adminduty:cl:freeze', t, state)
    return true, L(state and 'sv.frozen' or 'sv.unfrozen', pname(t)), nil, L(state and 'log.freeze' or 'log.unfreeze')
end }

Actions.message = { perm = 'player.message', target = true, cat = 'player', run = function(src, t, data)
    local text = str(data.text, 200)
    if #text < 1 then return false, L('sv.need_message') end
    TriggerClientEvent('bs_adminduty:cl:announce', t, { kind = 'dm', name = tagName(src), text = text, duration = 10000 })
    return true, L('sv.message_sent'), nil, L('log.message', text)
end }

Actions.kick = { perm = 'player.kick', target = true, cat = 'moderation', punitive = true, run = function(src, t, data)
    local reason, err = needReason(data)
    if not reason then return false, err end
    if not Editable.Kick then return false, L('sv.not_wired') end
    local name = pname(t)
    local ok, msg = call(Editable.Kick, src, t, reason)
    if ok ~= true then return false, msg or L('sv.failed') end
    return true, L('sv.kicked', name), nil, L('log.reason', reason)
end }

Actions.ban = { perm = 'player.ban', target = true, cat = 'moderation', punitive = true, run = function(src, t, data)
    local reason, err = needReason(data)
    if not reason then return false, err end
    local duration
    for _, d in ipairs(Config.Ban.Durations) do
        if d.value == data.duration then duration = d.value break end
    end
    if not duration then return false, L('sv.bad_duration') end

    local name = pname(t)
    if Editable.Ban then
        local ok, msg = call(Editable.Ban, src, t, duration, reason)
        if ok ~= true then return false, msg or L('sv.ban_failed') end
    elseif Config.Ban.BuiltIn then
        local secs = parseDuration(duration)
        local nextId = 1
        for _, b in ipairs(Bans) do if b.id >= nextId then nextId = b.id + 1 end end
        Bans[#Bans + 1] = {
            id = nextId, ids = banIdentifiers(t), name = name, reason = reason, by = tagName(src),
            at = os.time(), exp = secs == 0 and 0 or os.time() + secs, active = true,
        }
        Store.save('bans')
        DropPlayer(t, L('ban.drop', nextId, reason, secs == 0 and L('ban.perm') or os.date('%Y-%m-%d %H:%M', os.time() + secs)))
    else
        return false, L('sv.ban_unavailable')
    end
    return true, L('sv.banned', name), nil, L('log.ban', duration, reason)
end }

Actions.unban = { perm = 'player.ban', cat = 'moderation', run = function(src, _, data)
    local id = num(data.banId, 1)
    if not id then return false, L('sv.bad_data') end
    id = math.floor(id)
    if Editable.Unban then
        local ok, msg = call(Editable.Unban, src, id)
        if ok ~= true then return false, msg or L('sv.ban_not_found') end
        return true, L('sv.unbanned', id), nil, L('log.unban', id, '?')
    end
    if not Config.Ban.BuiltIn then return false, L('sv.ban_unavailable') end
    for _, b in ipairs(Bans) do
        if b.id == math.floor(id) then
            if not b.active then return false, L('sv.ban_not_active') end
            b.active = false
            Store.save('bans')
            return true, L('sv.unbanned', b.id), nil, L('log.unban', b.id, b.name or '?')
        end
    end
    return false, L('sv.ban_not_found')
end }

Actions.jail = { perm = 'player.jail', target = true, cat = 'moderation', punitive = true, run = function(src, t, data)
    if not Editable.Jail then return false, L('sv.not_wired') end
    local minutes, reason = num(data.minutes, 1, 100000), str(data.reason, 200)
    if not minutes then return false, L('sv.bad_minutes') end
    if #reason < 3 then return false, L('sv.need_reason') end
    minutes = math.floor(minutes)
    local ok, msg = call(Editable.Jail, src, t, minutes, reason)
    if ok == false or ok == nil then return false, msg or L('sv.jail_failed') end
    return true, L('sv.jailed', pname(t), minutes), nil, L('log.jail', minutes, reason)
end }

Actions.unjail = { perm = 'player.jail', target = true, cat = 'moderation', run = function(src, t)
    if not Editable.Unjail then return false, L('sv.not_wired') end
    local ok, msg = call(Editable.Unjail, src, t)
    if ok == false or ok == nil then return false, msg or L('sv.unjail_failed') end
    return true, L('sv.unjailed', pname(t)), nil, L('log.unjail')
end }

local function parseCoords(v)
    if type(v) ~= 'string' then return nil end
    local x, y, z = v:match('^c:(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$')
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not (x and y and z) then return nil end
    if math.abs(x) > 12000 or math.abs(y) > 12000 or z < -300 or z > 3000 then return nil end
    return { x = x + 0.0, y = y + 0.0, z = z + 0.0, h = 0.0 }
end

Actions.qtp = { perm = 'player.quicktp', target = true, cat = 'teleport', run = function(src, t, data)
    local id = str(data.place, 80)
    local label, c
    if id:sub(1, 2) == 'c:' then
        if not Config.QuickTP.AllowCoords then return false, L('sv.unknown_place') end
        c = parseCoords(id)
        if c then label = ('%.1f, %.1f, %.1f'):format(c.x, c.y, c.z) end
    else
        for _, p in ipairs(Config.QuickTP.Places) do
            if p.id == id then c, label = p.coords, p.label break end
        end
    end
    if not c then return false, L('sv.unknown_place') end
    ActionState.returns[t] = coordsOf(t)
    TriggerClientEvent('bs_adminduty:cl:teleport', t, c)
    return true, ('%s → %s'):format(pname(t), label), nil, L('log.place', label)
end }

onCallback('bs_adminduty:qtpPlaces', function(src)
    if not Perms.Check(src, 'player.quicktp') then return nil end
    local places = {}
    for _, p in ipairs(Config.QuickTP.Places) do
        local c = p.coords
        places[#places + 1] = { id = p.id, label = p.label, cat = p.cat, x = c.x, y = c.y, z = c.z }
    end
    return { places = places, cats = Config.QuickTP.Categories or {}, coords = Config.QuickTP.AllowCoords == true }
end)

Actions['goto'] = { perm = 'player.goto', target = true, cat = 'teleport', run = function(src, t)
    if t == src then return false, L('sv.goto_self') end
    local c = coordsOf(t)
    if not c then return false, L('sv.player_unavailable') end
    ActionState.returns[src] = coordsOf(src)
    SetPlayerRoutingBucket(src, GetPlayerRoutingBucket(t))
    return true, L('sv.teleport_to', pname(t)), c, L('log.goto')
end }

Actions.bring = { perm = 'player.bring', target = true, cat = 'teleport', run = function(src, t)
    if t == src then return false, L('sv.bring_self') end
    local c = coordsOf(src)
    if not c then return false, L('sv.pos_unavailable') end
    ActionState.returns[t] = coordsOf(t)
    SetPlayerRoutingBucket(t, GetPlayerRoutingBucket(src))
    TriggerClientEvent('bs_adminduty:cl:teleport', t, c)
    return true, L('sv.brought', pname(t)), nil, L('log.bring')
end }

Actions.setbucket = { perm = 'player.bucket', target = true, cat = 'teleport', punitive = true, run = function(src, t, data)
    local bucket = num(data.bucket, 0, 65535)
    if not bucket then return false, L('sv.bad_bucket') end
    bucket = math.floor(bucket)
    local before = GetPlayerRoutingBucket(t)
    SetPlayerRoutingBucket(t, bucket)
    return true, L('sv.bucket_set', pname(t), bucket), nil, ('Bucket: %d -> %d'):format(before, bucket)
end }

Actions['return'] = { perm = 'player.return', target = true, cat = 'teleport', run = function(src, t)
    local c = ActionState.returns[t]
    if not c then return false, L('sv.no_return') end
    ActionState.returns[t] = nil
    TriggerClientEvent('bs_adminduty:cl:teleport', t, c)
    return true, L('sv.returned', pname(t)), nil, L('log.return')
end }

Actions.spectate = { perm = 'player.spectate', target = true, cat = 'monitor', run = function(src, t)
    if t == src then return false, L('sv.spec_self') end
    local c = coordsOf(t)
    if not c then return false, L('sv.player_unavailable') end
    local d = Duty[src]
    if not d.specBucket then d.specBucket = GetPlayerRoutingBucket(src) end
    SetPlayerRoutingBucket(src, GetPlayerRoutingBucket(t))
    c.target = t
    return true, L('sv.spec_start', pname(t)), c, L('log.spec_start')
end }

Actions.spectateStop = { cat = 'monitor', run = function(src)
    local d = Duty[src]
    if d and d.specBucket then
        SetPlayerRoutingBucket(src, d.specBucket)
        d.specBucket = nil
    end
    return true, L('sv.spec_stop'), nil, L('log.spec_stop')
end }

Actions.inventory = { perm = 'player.inventory', target = true, cat = 'monitor', run = function(src, t)
    if not Editable.OpenInventory then return false, L('sv.not_wired') end
    if t == src then return false, L('sv.own_inventory') end
    local ok, msg = call(Editable.OpenInventory, src, t)
    if ok == false or ok == nil then return false, msg or L('sv.inventory_failed') end
    return true, L('sv.inventory_opened'), { close = true }, L('log.inventory')
end }

Actions.giveitem = { perm = 'player.giveitem', target = true, cat = 'economy', run = function(src, t, data)
    if not Editable.GiveItem then return false, L('sv.not_wired') end
    local item = str(data.item, 60):lower()
    local count = num(data.count, 1, Config.MaxItemCount)
    if item == '' or not count then return false, L('sv.bad_item', Config.MaxItemCount) end
    count = math.floor(count)
    local ok, msg = call(Editable.GiveItem, t, item, count)
    if ok ~= true then return false, msg or L('sv.item_failed') end
    return true, L('sv.item_given', count, item), nil, ('%s x%d'):format(item, count)
end }

Actions.givemoney = { perm = 'eco.money', target = true, cat = 'economy', run = function(src, t, data)
    if not Editable.Money then return false, L('sv.not_wired') end
    local accounts = { money = true, bank = true, black_money = true }
    local account, mode = str(data.account, 20), str(data.mode, 10)
    local amount = num(data.amount, 0, Config.MaxMoney)
    if not accounts[account] or not (mode == 'add' or mode == 'remove' or mode == 'set') or not amount then
        return false, L('sv.bad_money', Config.MaxMoney)
    end
    amount = math.floor(amount)
    local ok, msg, before, after = call(Editable.Money, t, account, mode, amount)
    if ok ~= true then return false, msg or L('sv.money_failed') end
    return true, ('%s: %s %s -> %s'):format(pname(t), account, before or '?', after or '?'), nil,
        L('log.money', account, mode, amount, before or '?', after or '?')
end }

Actions.setjob = { perm = 'player.setjob', target = true, cat = 'economy', run = function(src, t, data)
    if not Editable.SetJob then return false, L('sv.not_wired') end
    local job, grade = str(data.job, 40), math.floor(num(data.grade, 0, 99) or 0)
    if job == '' then return false, L('sv.bad_job') end
    local ok, msg = call(Editable.SetJob, t, job, grade)
    if ok ~= true then return false, msg or L('sv.bad_job') end
    return true, L('sv.job_set', pname(t), job, grade), nil, ('%s/%s'):format(job, grade)
end }

Actions.setgroup = { perm = 'player.setgroup', target = true, cat = 'perms', run = function(src, t, data)
    if Editable.GetGroup then return false, L('sv.group_external') end
    local group = str(data.group, 32)
    local newLevel = group == 'user' and 0 or (Config.Ranks[group] and Config.Ranks[group].level)
    if not newLevel then return false, L('sv.unknown_group') end
    local myLevel = Perms.Level(src)
    if t == src then return false, L('sv.group_self') end
    if newLevel >= myLevel then return false, L('sv.group_lower_only') end
    if Perms.Level(t) >= myLevel then return false, L('sv.group_target_higher') end

    local before, source = Perms.RankOf(t)
    if source == 'config' or source == 'ace' or source == 'framework' then return false, L('sv.group_config', source) end
    if (before or 'user') == group then return false, L('sv.group_same') end

    local lic = licenseOf(t)
    if not lic then return false, L('sv.player_unavailable') end
    local staff = Store.get('staff')
    if group == 'user' then staff[lic] = nil
    else staff[lic] = { rank = group, name = pname(t), by = licenseOf(src), at = os.time() } end
    Store.save('staff')
    Perms.Invalidate(t)
    if Duty[t] then SetDuty(t, false, L('log.rank_changed', tostring(before), group)) end
    pushState(t)
    return true, L('sv.group_set', pname(t), group), nil, ('%s -> %s'):format(tostring(before), group)
end }

Actions.tpwaypoint = { perm = 'self.teleport', cat = 'teleport', run = function()
    return true, L('sv.tp_waypoint'), {}, L('log.tp_waypoint')
end }

Actions.tpcoords = { perm = 'self.teleport', cat = 'teleport', run = function(src, _, data)
    local x, y, z = num(data.x, -10000, 10000), num(data.y, -10000, 10000), num(data.z, -500, 3000)
    if not (x and y and z) then return false, L('sv.bad_coords') end
    return true, L('sv.teleporting'), { x = x, y = y, z = z }, ('%.1f, %.1f, %.1f'):format(x, y, z)
end }

Actions.healself = { perm = 'player.heal', cat = 'player', run = function(src)
    TriggerClientEvent('bs_adminduty:cl:heal', src)
    return true, L('sv.healed_self'), nil, L('log.heal_self')
end }

Actions.vehspawn = { perm = 'vehicle.spawn', cat = 'vehicle', run = function(src, _, data)
    local model = str(data.model, 40):lower()
    if not model:match('^[%w_]+$') then return false, L('sv.bad_model') end
    return true, L('sv.vehicle_model', model), { model = model }, 'Modell: ' .. model
end }

local function resolveVeh(src, data)
    local netId = num(data.netId, 1, 65535)
    if not netId then return nil end
    local ent = NetworkGetEntityFromNetworkId(math.floor(netId))
    if not ent or ent == 0 or not DoesEntityExist(ent) or GetEntityType(ent) ~= 2 then return false end
    local ped = GetPlayerPed(src)
    if ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(ent)) > 60.0 then return false end
    return ent
end

local function vehInfo(ent)
    local plate = ((GetVehicleNumberPlateText(ent) or '?'):gsub('%s+$', ''))
    return ('%s: %s | Model: %s'):format(L('log.plate'), plate, GetEntityModel(ent))
end

local function vehAction(msgKey, logKey)
    return function(src, _, data)
        local ent = resolveVeh(src, data)
        if ent == false then return false, L('sv.vehicle_unreachable') end
        return true, L(msgKey), { netId = data.netId }, L(logKey) .. (ent and (' | ' .. vehInfo(ent)) or '')
    end
end

Actions.vehrepair = { perm = 'vehicle.repair', cat = 'vehicle', run = vehAction('sv.veh_repaired', 'log.veh_repair') }
Actions.vehclean  = { perm = 'vehicle.repair', cat = 'vehicle', run = vehAction('sv.veh_cleaned', 'log.veh_clean') }
Actions.vehflip   = { perm = 'vehicle.repair', cat = 'vehicle', run = vehAction('sv.veh_flipped', 'log.veh_flip') }
Actions.vehgetin  = { perm = 'vehicle.getin',  cat = 'vehicle', run = vehAction('sv.veh_getin', 'log.veh_getin') }
Actions.vehfuel   = { perm = 'vehicle.fuel',   cat = 'vehicle', run = vehAction('sv.veh_fueled', 'log.veh_fuel') }

local function nearestVeh(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return nil end
    local cur = GetVehiclePedIsIn(ped, false)
    if cur ~= 0 and DoesEntityExist(cur) then return cur end
    local pos, best, bestD = GetEntityCoords(ped), nil, 10.0
    for _, veh in ipairs(GetAllVehicles()) do
        local d = DoesEntityExist(veh) and #(GetEntityCoords(veh) - pos) or 999.0
        if d < bestD then best, bestD = veh, d end
    end
    return best
end

Actions.vehdelete = { perm = 'vehicle.delete', cat = 'vehicle', run = function(src, _, data)
    local ent = resolveVeh(src, data)
    if ent == false then return false, L('sv.vehicle_unreachable') end
    ent = ent or nearestVeh(src)
    if not ent then return false, L('sv.no_vehicle_near') end
    local info = vehInfo(ent)
    if DoesEntityExist(ent) then DeleteEntity(ent) end
    return true, L('sv.veh_deleted'), nil, L('log.veh_delete') .. ' | ' .. info
end }

local function resolveNpc(src, data)
    local netId = num(data.netId, 1, 65535)
    if not netId then return false end
    local ent = NetworkGetEntityFromNetworkId(math.floor(netId))
    if not ent or ent == 0 or not DoesEntityExist(ent) or GetEntityType(ent) ~= 1 then return false end
    for _, pid in ipairs(GetPlayers()) do
        if GetPlayerPed(pid) == ent then return false end
    end
    local ped = GetPlayerPed(src)
    if ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(ent)) > 60.0 then return false end
    return ent
end

local function npcInfo(ent) return ('Model: %s'):format(GetEntityModel(ent)) end

local function npcAction(msgKey, logKey, extra)
    return function(src, _, data)
        local ent = resolveNpc(src, data)
        if not ent then return false, L('sv.npc_unreachable') end
        local run = { netId = data.netId }
        if extra then extra(run, data, ent, src) end
        return true, L(run.msgKey or msgKey), run, L(run.logKey or logKey) .. ' | ' .. npcInfo(ent)
    end
end

Actions.npcheal   = { perm = 'npc.heal',   cat = 'world', run = npcAction('sv.npc_healed', 'log.npc_healed') }
Actions.npckill   = { perm = 'npc.kill',   cat = 'world', run = npcAction('sv.npc_killed', 'log.npc_killed') }
Actions.npcdelete = { perm = 'npc.delete', cat = 'world', run = npcAction('sv.npc_deleted', 'log.npc_deleted') }
Actions.npcbring  = { perm = 'npc.bring',  cat = 'teleport', run = npcAction('sv.npc_brought', 'log.npc_brought') }
Actions.npcgoto   = { perm = 'npc.goto',   cat = 'teleport', run = npcAction('sv.npc_goto', 'log.npc_goto') }
Actions.npcfreeze = { perm = 'npc.freeze', cat = 'world', run = npcAction('sv.npc_frozen', 'log.npc_frozen', function(run, data)
    run.state = data.state == true
    if not run.state then run.msgKey, run.logKey = 'sv.npc_unfrozen', 'log.npc_unfrozen' end
end) }

local ownerCache = {}
local function plateKey(p) return (tostring(p or ''):gsub('%s+', ''):upper()) end

local function ownerOf(plate)
    if not Editable.VehicleOwner then return nil end
    local key = plateKey(plate)
    if key == '' or #key > 12 then return nil end
    local c = ownerCache[key]
    local now = GetGameTimer()
    if c and now - c.at < 15000 then return c.value end
    local value = call(Editable.VehicleOwner, key)
    ownerCache[key] = { value = value or false, at = now }
    return value or false
end

onCallback('bs_adminduty:vehOwner', function(src, plate)
    if not Perms.Check(src, 'eye.admin') then return nil end
    local o = ownerOf(plate)
    if o == nil then return nil end
    if not o then return { owned = false } end
    return { owned = o.owned ~= false, name = o.name or L('sv.unknown'), id = o.id, job = o.job }
end)

onCallback('bs_adminduty:vehList', function(src)
    if not Perms.Check(src, 'vehicle.search') then return {} end
    local myPed = GetPlayerPed(src)
    local me = myPed ~= 0 and GetEntityCoords(myPed) or nil

    local pedOwner = {}
    for _, id in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(id)
        if ped ~= 0 then pedOwner[ped] = tonumber(id) end
    end

    local out = {}
    for _, veh in ipairs(GetAllVehicles()) do
        if DoesEntityExist(veh) then
            local c = GetEntityCoords(veh)
            local plate = ((GetVehicleNumberPlateText(veh) or ''):gsub('%s+$', ''):gsub('^%s+', ''))
            local driver, occ = nil, 0
            for seat = -1, 6 do
                local ped = GetPedInVehicleSeat(veh, seat)
                if ped ~= 0 then
                    occ = occ + 1
                    if seat == -1 then driver = pedOwner[ped] end
                end
            end
            local v = {
                net = NetworkGetNetworkIdFromEntity(veh), plate = plate, hash = GetEntityModel(veh),
                x = c.x, y = c.y, z = c.z, bucket = GetEntityRoutingBucket(veh),
                dist = me and math.floor(#(me - c) * 10) / 10 or nil,
                occ = occ, driver = driver, driverName = driver and (charName(driver) or GetPlayerName(driver)) or nil,
                speed = math.floor(GetEntitySpeed(veh) * 3.6),
            }
            if #out < 300 then
                local o = ownerOf(plate)
                if o then v.owner, v.ownerId = o.name or L('sv.unknown'), o.id end
            end
            out[#out + 1] = v
            if #out >= 2000 then break end
        end
    end
    return out
end)

Actions.vehgoto = { perm = 'vehicle.search', cat = 'teleport', run = function(src, _, data)
    local netId = num(data.netId, 1, 65535)
    local ent = netId and NetworkGetEntityFromNetworkId(math.floor(netId)) or 0
    if not ent or ent == 0 or not DoesEntityExist(ent) or GetEntityType(ent) ~= 2 then return false, L('sv.vehicle_gone') end
    local bucket = GetEntityRoutingBucket(ent)
    if GetPlayerRoutingBucket(src) ~= bucket then SetPlayerRoutingBucket(src, bucket) end
    local c = GetEntityCoords(ent)
    return true, L('sv.tp_vehicle'), { x = c.x, y = c.y, z = c.z + 1.0, close = true }, L('log.tp_vehicle') .. ' | ' .. vehInfo(ent)
end }

Actions.vehtuning = { perm = 'vehicle.tuning', cat = 'vehicle', run = function(src, _, data)
    local ent = resolveVeh(src, data)
    if ent == false then return false, L('sv.vehicle_unreachable') end
    ent = ent or nearestVeh(src)
    if not ent then return false, L('sv.no_vehicle_near') end
    return true, L('sv.tuning_applying'), { netId = NetworkGetNetworkIdFromEntity(ent) }, L('log.veh_tuning') .. ' | ' .. vehInfo(ent)
end }

RegisterNetEvent('bs_adminduty:sv:tuningSave', function(netId, props)
    local src = source
    if not Duty[src] or not Perms.Check(src, 'vehicle.tuning') or type(props) ~= 'table' then return end
    local ent = NetworkGetEntityFromNetworkId(math.floor(tonumber(netId) or 0))
    if not ent or ent == 0 or not DoesEntityExist(ent) or GetEntityType(ent) ~= 2 then return end
    local ped = GetPlayerPed(src)
    if ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(ent)) > 60.0 then return end
    local plate = ((GetVehicleNumberPlateText(ent) or ''):gsub('%s+', ''):upper())
    if not Editable.SaveVehicle or plate == '' then
        return notify(src, L('sv.tuning_not_saved'), 'info')
    end
    props.model = GetEntityModel(ent)
    local saved = call(Editable.SaveVehicle, src, plate, props)
    if saved then
        Logs.Add('vehicle', 'vehtuning:saved', src, nil, L('log.tuning_saved', plate))
        notify(src, L('sv.tuning_saved'), 'success')
    else
        notify(src, L('sv.tuning_save_failed'), 'error')
    end
end)

Actions.announce = { perm = 'world.announce', cat = 'world', run = function(src, _, data)
    local text = str(data.text, Config.MaxAnnounceLength)
    if #text < 3 then return false, L('sv.need_announce') end
    TriggerClientEvent('bs_adminduty:cl:announce', -1, { kind = 'announce', name = tagName(src), text = text, duration = 10000 })
    return true, L('sv.announced'), nil, L('log.text', text)
end }

Actions.reviveall = { perm = 'world.reviveall', cat = 'world', run = function()
    local n = 0
    for _, p in ipairs(GetPlayers()) do
        TriggerClientEvent('bs_adminduty:cl:heal', tonumber(p))
        n = n + 1
    end
    return true, L('sv.revived_all', n), nil, L('log.players', n)
end }

Actions.clearveh = { perm = 'world.clearveh', cat = 'world', run = function(src, _, data)
    local radius = num(data.radius, 5, Config.MaxClearRadius) or 50.0
    local pos = coordsOf(src)
    if not pos then return false, L('sv.pos_unavailable') end
    local center, n = vec3(pos.x, pos.y, pos.z), 0
    for _, veh in ipairs(GetAllVehicles()) do
        if DoesEntityExist(veh) and #(GetEntityCoords(veh) - center) <= radius then
            local occupied = false
            for seat = -1, 6 do
                if GetPedInVehicleSeat(veh, seat) ~= 0 then occupied = true break end
            end
            if not occupied then DeleteEntity(veh) n = n + 1 end
        end
    end
    return true, L('sv.cleared', n), nil, L('log.cleared', radius, n)
end }

local function Execute(src, action, targetId, data)
    if type(action) ~= 'string' then return { ok = false, msg = L('sv.bad_request') } end
    local def = Actions[action]
    if not def then
        Logs.Add('security', 'action:unknown', src, nil, action:sub(1, 60))
        return { ok = false, msg = L('sv.unknown_action') }
    end
    data = type(data) == 'table' and data or {}

    local now = GetGameTimer()
    if action ~= 'spectateStop' then
        if lastAction[src] and now - lastAction[src] < Config.ActionCooldown then return { ok = false, msg = L('sv.slow_down') } end
        lastAction[src] = now
    end

    if not Duty[src] then
        Logs.Add('security', action .. ':denied', src, nil, L('log.off_duty_attempt'))
        return { ok = false, msg = L('sv.not_on_duty') }
    end
    if def.perm then
        local ok, why = Perms.Check(src, def.perm)
        if not ok then
            Logs.Add('security', action .. ':denied', src, nil, L('log.perm_missing', def.perm, why))
            return { ok = false, msg = why }
        end
    end

    local target
    if def.target then
        target = num(targetId, 1, 65535)
        if not target or not GetPlayerName(target) then return { ok = false, msg = L('sv.player_not_found') } end
        target = math.floor(target)
        if def.punitive and Config.Hierarchy and target ~= src and not Perms.Outranks(src, target) then
            Logs.Add('security', action .. ':hierarchy', src, target, L('log.hierarchy'))
            return { ok = false, msg = L('sv.hierarchy') }
        end
    end

    local ok, msg, extra, detail = def.run(src, target, data)
    if ok then Logs.Add(def.cat or 'player', action, src, target, detail or '')
    else Logs.Add('system', action .. ':failed', src, target, msg or '') end
    return { ok = ok == true, msg = msg, run = extra, action = action }
end

onCallback('bs_adminduty:action', Execute)

local function runCommand(src, action, targetId, data)
    local res = Execute(src, action, targetId, data)
    notify(src, res.msg or L(res.ok and 'sv.done' or 'sv.failed'), res.ok and 'success' or 'error')
    if res.ok and res.run ~= nil then TriggerClientEvent('bs_adminduty:cl:runAction', src, res.action, res.run) end
end

local function cmd(name, usage, handler)
    RegisterCommand(name, function(src, args)
        if src == 0 then return print(('[%s] /%s %s'):format(RES, name, L('sv.players_only_short'))) end
        if not handler(src, args) then notify(src, L('sv.usage', name, usage), 'error') end
    end, false)
end

local function idCmd(name, action, data)
    cmd(name, '[id]', function(src, args)
        if not tonumber(args[1]) then return false end
        runCommand(src, action, args[1], data)
        return true
    end)
end

idCmd('goto', 'goto')
idCmd('bring', 'bring')
idCmd('kill', 'kill')
idCmd('freeze', 'freeze', { state = true })
idCmd('unfreeze', 'freeze', { state = false })

cmd('armor', '[id]', function(src, args)
    local id = args[1] and tonumber(args[1]) or src
    if not id then return false end
    runCommand(src, 'armor', id, {})
    return true
end)
cmd('tpm', '', function(src) runCommand(src, 'tpwaypoint', nil, {}) return true end)
cmd('dv', '', function(src) runCommand(src, 'vehdelete', nil, {}) return true end)
cmd('admintuning', '', function(src) runCommand(src, 'vehtuning', nil, {}) return true end)
cmd('unban', '[ban id]', function(src, args)
    if not tonumber(args[1]) then return false end
    runCommand(src, 'unban', nil, { banId = args[1] })
    return true
end)

local function bucketCmd(src, args)
    local target, bucket = src, args[1]
    if args[2] then target, bucket = args[1], args[2] end
    if not tonumber(bucket) or not tonumber(target) then return false end
    runCommand(src, 'setbucket', target, { bucket = bucket })
    return true
end
cmd('setbucket', '[id] [bucket]', bucketCmd)
cmd('setdim', '[id] [bucket]', bucketCmd)

onCallback('bs_adminduty:specTrack', function(src, targetId)
    local d = Duty[src]
    if not d or not d.specBucket then return nil end
    targetId = tonumber(targetId)
    if not targetId or not GetPlayerName(targetId) then return nil end
    local c = coordsOf(targetId)
    if not c then return nil end
    local bucket = GetPlayerRoutingBucket(targetId)
    if GetPlayerRoutingBucket(src) ~= bucket then SetPlayerRoutingBucket(src, bucket) end
    return c
end)

local Eye = Config.TargetEye
local watching, lastWatch, lastPush = {}, {}, {}

local function eyeBuild(viewer, target)
    local vped, tped = GetPlayerPed(viewer), GetPlayerPed(target)
    if vped == 0 or tped == 0 then return nil end
    if #(GetEntityCoords(vped) - GetEntityCoords(tped)) > Eye.MaxDistance + 8.0 then return nil end

    local isAdmin = Perms.Check(viewer, 'eye.admin') == true
    if not isAdmin and not Eye.PlayersEnabled then return nil end

    local dutyT = Duty[target]
    if dutyT and dutyT.features.invisible and not isAdmin then return nil end

    local fields = isAdmin and Eye.AdminFields or Eye.PlayerFields
    local want = {}
    for _, f in ipairs(fields) do want[f] = true end

    local ch = character(target) or {}
    local out = { id = target, admin = isAdmin, fields = fields }
    if isAdmin then out.avatar = Discord.Get(target) end

    if want.rank and dutyT then
        local r = Config.Ranks[dutyT.rank]
        out.rank = { label = r.label, color = r.color }
    end
    if want.name then out.name = ch.name or call(Editable.GetPlayerName, target) or GetPlayerName(target) or '-' end
    if want.steam then out.steam = GetPlayerName(target) or '-' end
    if want.job and ch.job then
        local j = ch.job
        out.job = ('%s%s%s'):format(j.label or j.name or '-', j.gradeLabel and j.gradeLabel ~= '' and (' · ' .. j.gradeLabel) or '',
            j.onDuty ~= nil and (j.onDuty and ' · ON duty' or ' · OFF duty') or '')
    end
    if ch.accounts then
        if want.money then out.money = ch.accounts.money end
        if want.bank then out.bank = ch.accounts.bank end
        if want.black then out.black = ch.accounts.black end
    end
    if want.group then
        local rank = Perms.RankOf(target)
        out.group = ch.group or (rank and Config.Ranks[rank].label) or L('group.user')
    end
    if want.ping then out.ping = GetPlayerPing(target) end
    if want.license then
        local id = (licenseOf(target) or ''):gsub('^%w+:', '')
        out.license = id:sub(1, 12) .. (#id > 12 and '…' or '')
    end
    if want.status then
        local tags = {}
        if ActionState.frozen[target] then tags[#tags + 1] = L('eye.frozen') end
        if dutyT then
            tags[#tags + 1] = L('eye.on_duty')
            for name in pairs(dutyT.features) do tags[#tags + 1] = L('feat.' .. name) end
        end
        out.status = tags
    end
    return out
end

local function eyePush(viewer, target, force)
    local data = eyeBuild(viewer, target)
    local ping = data and data.ping
    if data then data.ping = nil end
    local key = json.encode(data)
    if data then data.ping = ping end
    local now = GetGameTimer()
    local lp = lastPush[viewer]
    if not force and lp and lp.key == key and lp.target == target and now - lp.at < 15000 then return end
    lastPush[viewer] = { key = key, target = target, at = now }
    TriggerLatentClientEvent('bs_adminduty:cl:eye', viewer, 20000, data)
end

RegisterNetEvent('bs_adminduty:sv:eyeWatch', function(target)
    local src = source
    if not Eye.Enabled then return end
    local now = GetGameTimer()
    if lastWatch[src] and now - lastWatch[src] < 400 then return end
    lastWatch[src] = now

    target = tonumber(target)
    if not target or target == src or not GetPlayerName(target) then
        watching[src], lastPush[src] = nil, nil
        return
    end
    watching[src] = target
    eyePush(src, target, true)
end)

CreateThread(function()
    while true do
        Wait(math.max(Eye.ServerInterval or 1000, 1000))
        for viewer, target in pairs(watching) do
            if GetPlayerName(viewer) and GetPlayerName(target) then
                eyePush(viewer, target)
            else
                watching[viewer], lastPush[viewer] = nil, nil
                if GetPlayerName(viewer) then TriggerClientEvent('bs_adminduty:cl:eye', viewer, nil) end
            end
        end
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    if Duty[src] then SetDuty(src, false, L('log.disconnected', tostring(reason))) end
    ActionState.frozen[src], ActionState.returns[src] = nil, nil
    lastAction[src], rankCache[src], joinedAt[src] = nil, nil, nil
    watching[src], lastWatch[src], lastPush[src] = nil, nil, nil
end)

CreateThread(function()
    while true do
        Wait(4000)
        for src, d in pairs(Duty) do
            local rank = Perms.RankOf(src)
            if rank ~= d.rank and (Config.AutoDutyOffOnGroupChange or not rank) then
                SetDuty(src, false, L('log.rank_changed', tostring(d.rank), tostring(rank)))
                notify(src, L('sv.rank_changed_off'), 'info')
            end
        end
    end
end)

AddEventHandler('esx:setGroup', function(src) Perms.Invalidate(tonumber(src)) end)
AddEventHandler('QBCore:Server:OnPermissionUpdate', function(src) Perms.Invalidate(tonumber(src)) end)

AddEventHandler('onResourceStart', function(res)
    if res ~= RES then return end
    Wait(500)
    broadcastList()
    Logs.Add('system', 'resource:start', 0, nil, L('log.resource_start', RES))
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    local now = os.time()
    for src, d in pairs(Duty) do
        if d.specBucket then SetPlayerRoutingBucket(src, d.specBucket) end
        if d.sess then d.sess.live, d.sess.e, d.sess.secs = nil, now, now - d.sess.s end
        if GetPlayerName(src) then Player(src).state:set('bs_hidetag', nil, true) end
    end
    Store.save('sessions')
    Logs.Add('system', 'resource:stop', 0, nil, L('log.resource_stop', RES))
    Store.flush()
end)

exports('IsOnDuty', function(src) return Duty[tonumber(src)] ~= nil end)
exports('GetDutyRank', function(src) local d = Duty[tonumber(src)] return d and d.rank or nil end)
exports('HasFeature', function(src, name)
    local d = Duty[tonumber(src)]
    return d ~= nil and d.features[name] == true
end)
exports('CanUse', function(src, perm) return (Perms.Check(tonumber(src), perm)) == true end)
exports('GetRankInfo', function(group)
    local r = Config.Ranks[tostring(group or '')]
    if not r then return nil end
    return { label = r.label, color = r.color, level = r.level }
end)
exports('GetOnDuty', function() return buildList() end)
exports('RefreshRank', function(src) Perms.Invalidate(tonumber(src)) end)

if Config.Debug then print(('^2[%s] server loaded (standalone)^7'):format(RES)) end
