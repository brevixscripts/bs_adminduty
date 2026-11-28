Editable = Editable or {}

local function started(name) return GetResourceState(name) == 'started' end

local function detectFramework()
    local want = tostring(Config.Framework or 'auto'):lower()
    if want ~= 'auto' then return want end
    if started('qbx_core') then return 'qbox' end
    if started('qb-core') then return 'qb' end
    if started('es_extended') then return 'esx' end
    return 'standalone'
end

Editable.Framework = detectFramework()
local FW = Editable.Framework
local IS_QB = FW == 'qb' or FW == 'qbox'
local ESX, QB

local function getESX()
    if not ESX then local ok, o = pcall(function() return exports['es_extended']:getSharedObject() end) ESX = ok and o or nil end
    return ESX
end
local function getQB()
    if not QB then local ok, o = pcall(function() return exports['qb-core']:GetCoreObject() end) QB = ok and o or nil end
    return QB
end

if IsDuplicityVersion() then
    function Editable.Notify(src, msg, kind, duration)
        TriggerClientEvent('bs_adminduty:cl:notify', src, msg, kind or 'info', duration)
    end

    function Editable.GetPlayerName(src)
        return GetPlayerName(src)
    end

    Editable.GetGroup = nil

    Editable.GetCharacter = nil

    Editable.Money = nil
    Editable.SetJob = nil
    Editable.GiveItem = nil

    Editable.OpenInventory = nil

    Editable.Jail = nil
    Editable.Unjail = nil

    Editable.Kick = nil
    Editable.Ban = nil
    Editable.Unban = nil
    Editable.GetBanHistory = nil

    Editable.VehicleOwner = nil

    Editable.SaveVehicle = nil


    Editable.OnDutyChange = nil

    local function esxPlayer(src) local x = getESX() return x and x.GetPlayerFromId(src) or nil end
    local function qbPlayer(src) local q = getQB() return q and q.Functions.GetPlayer(src) or nil end
    local oxInv = started('ox_inventory')

    function Editable.FrameworkGroup(src)
        if FW == 'esx' then
            local x = esxPlayer(src)
            local g = x and x.getGroup and x.getGroup()
            return g and Config.GroupMap[g] or nil
        elseif IS_QB then
            local q = getQB(); if not q then return nil end
            local best, bestLevel
            for perm, rank in pairs(Config.GroupMap) do
                local ok, has = pcall(q.Functions.HasPermission, src, perm)
                local r = Config.Ranks[rank]
                if ok and has and r and (not bestLevel or r.level > bestLevel) then best, bestLevel = rank, r.level end
            end
            return best
        end
        return nil
    end

    if FW == 'esx' or IS_QB then
        if not Editable.GetCharacter then
            Editable.GetCharacter = function(src)
                if FW == 'esx' then
                    local x = esxPlayer(src); if not x then return nil end
                    local j = x.getJob() or {}
                    local function acc(n) local a = x.getAccount(n) return a and a.money or 0 end
                    return { name = x.getName(), group = x.getGroup and x.getGroup() or nil,
                        job = { name = j.name, label = j.label, grade = j.grade, gradeLabel = j.grade_label, onDuty = j.onDuty },
                        accounts = { money = acc('money'), bank = acc('bank'), black = acc('black_money') },
                        identity = { dob = x.get('dateofbirth'), sex = x.get('sex'), height = x.get('height'), phone = x.get('phoneNumber') } }
                end
                local p = qbPlayer(src); if not p then return nil end
                local d = p.PlayerData; local ci, j, m = d.charinfo or {}, d.job or {}, d.money or {}
                local name = ((ci.firstname or '') .. ' ' .. (ci.lastname or '')):gsub('^%s+', '')
                return { name = name,
                    job = { name = j.name, label = j.label, grade = j.grade and j.grade.level, gradeLabel = j.grade and j.grade.name, onDuty = j.onduty },
                    accounts = { money = m.cash or 0, bank = m.bank or 0, black = 0 },
                    identity = { dob = ci.birthdate, sex = ci.gender, phone = ci.phone } }
            end
        end

        if not Editable.Money then
            Editable.Money = function(src, account, mode, amount)
                if FW == 'esx' then
                    local x = esxPlayer(src); if not x then return false end
                    local a = x.getAccount(account); if not a then return false end
                    local before = a.money
                    if mode == 'add' then x.addAccountMoney(account, amount)
                    elseif mode == 'remove' then x.removeAccountMoney(account, amount)
                    else x.setAccountMoney(account, amount) end
                    return true, nil, before, x.getAccount(account).money
                end
                local p = qbPlayer(src); if not p then return false end
                local t = account == 'bank' and 'bank' or (account == 'money' and 'cash' or nil)
                if not t then return false end
                local before = p.PlayerData.money[t] or 0
                if mode == 'add' then p.Functions.AddMoney(t, amount, 'bs_adminduty')
                elseif mode == 'remove' then p.Functions.RemoveMoney(t, amount, 'bs_adminduty')
                else p.Functions.SetMoney(t, amount, 'bs_adminduty') end
                return true, nil, before, p.PlayerData.money[t] or 0
            end
        end

        if not Editable.SetJob then
            Editable.SetJob = function(src, job, grade)
                if FW == 'esx' then local x = esxPlayer(src) if not x then return false end x.setJob(job, grade) return true end
                local p = qbPlayer(src); if not p then return false end
                return p.Functions.SetJob(job, grade) ~= false
            end
        end

        if not Editable.GiveItem then
            Editable.GiveItem = function(src, item, count)
                if oxInv then return exports.ox_inventory:AddItem(src, item, count) and true or false end
                if FW == 'esx' then local x = esxPlayer(src) if not x then return false end x.addInventoryItem(item, count) return true end
                local p = qbPlayer(src); if not p then return false end
                return p.Functions.AddItem(item, count) and true or false
            end
        end
    end

    if oxInv and not Editable.OpenInventory then
        Editable.OpenInventory = function(admin, target)
            local ok = pcall(function() exports.ox_inventory:forceOpenInventory(admin, 'player', target) end)
            if not ok then TriggerClientEvent('bs_adminduty:cl:oxOpen', admin, target) end
            return true
        end
    end
else
    function Editable.Notify(msg, kind, duration)
        SendNUIMessage({ action = 'toast', text = tostring(msg), kind = kind or 'info', duration = duration })
    end

    function Editable.Announce(kind, from, text, duration)
        SendNUIMessage({ action = 'announce', data = { kind = kind, name = from, text = text, duration = duration } })
        PlaySoundFrontend(-1, 'Event_Message_Purple', 'GTAO_FM_Events_Soundset', true)
    end

    RegisterNetEvent('bs_adminduty:cl:oxOpen', function(target)
        pcall(function() exports.ox_inventory:openInventory('player', target) end)
    end)

    function Editable.Revive(isDead)
        local ped = PlayerPedId()
        if isDead then
            local c = GetEntityCoords(ped)
            NetworkResurrectLocalPlayer(c.x, c.y, c.z, GetEntityHeading(ped), true, false)
            ped = PlayerPedId()
        end
        SetEntityHealth(ped, GetEntityMaxHealth(ped))
        ClearPedBloodDamage(ped)
    end

    function Editable.GetFuel(veh)
        local st = Entity(veh).state.fuel
        if st then return st + 0.0 end
        return GetVehicleFuelLevel(veh)
    end

    function Editable.SetFuel(veh, value)
        SetVehicleFuelLevel(veh, value + 0.0)
        pcall(function() Entity(veh).state:set('fuel', value + 0.0, true) end)
    end

    Editable.OnDutyChange = nil

    if FW == 'esx' and started('esx_ambulancejob') then
        Editable.Revive = function() TriggerEvent('esx_ambulancejob:revive') end
    elseif IS_QB and started('qb-ambulancejob') then
        Editable.Revive = function() TriggerEvent('hospital:client:Revive') end
    end
end

RegisterNetEvent('bs_adminduty:cl:notify', function(msg, kind, duration)
    if Editable.Notify and not IsDuplicityVersion() then Editable.Notify(msg, kind, duration) end
end)
