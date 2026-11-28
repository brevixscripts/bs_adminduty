local RES = GetCurrentResourceName()

State = { staff = false, duty = false, rank = nil, perms = {}, features = {}, menuOpen = false, caps = {} }
DutyList = {}
Client = { Do = {} }

Callback = {}
local cbId, cbPending = 0, {}

RegisterNetEvent('bs_adminduty:cb:res', function(id, ...)
    local p = cbPending[id]
    if p then
        cbPending[id] = nil
        p:resolve(table.pack(...))
    end
end)

function Callback.Await(name, ...)
    cbId = cbId + 1
    local id = cbId
    local p = promise.new()
    cbPending[id] = p
    TriggerServerEvent('bs_adminduty:cb:req', id, name, ...)
    SetTimeout(10000, function()
        if cbPending[id] then cbPending[id] = nil p:resolve(table.pack()) end
    end)
    local res = Citizen.Await(p)
    return table.unpack(res, 1, res.n)
end

local function hexToRgb(h)
    local r, g, b = tostring(h or ''):match('^#?(%x%x)(%x%x)(%x%x)$')
    if not r then return { 255, 255, 255 } end
    return { tonumber(r, 16), tonumber(g, 16), tonumber(b, 16) }
end

function Client.Toast(msg, kind)
    local ok, err = pcall(Editable.Notify, tostring(msg), kind or 'info', 4500)
    if not ok and Config.Debug then print('Editable.Notify error: ' .. tostring(err)) end
end

local function featureDefs()
    local t = {}
    for name, def in pairs(Config.Features) do
        t[name] = { icon = def.icon, label = L('feat.' .. name), desc = L('feat.' .. name .. '.desc') }
    end
    return t
end

function Client.SyncFeatures()
    if State.info then State.info.features = State.features end
    SendNUIMessage({ action = 'features', features = State.features })
end

local askId, askPending = 0, {}

function Client.Ask(spec)
    askId = askId + 1
    local id = askId
    local p = promise.new()
    askPending[id] = p
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'ask', id = id, spec = spec })
    local res = Citizen.Await(p)
    if not State.menuOpen then SetNuiFocus(false, false) end
    if res == false then return nil end
    return res
end

RegisterNUICallback('askResult', function(data, cb)
    cb('ok')
    local p = type(data) == 'table' and askPending[data.id]
    if p then
        askPending[data.id] = nil
        p:resolve(data.values or false)
    end
end)

local function closeMenu()
    if not State.menuOpen then return end
    State.menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end
Client.CloseMenu = closeMenu

local function applyState(st)
    st = st or { staff = false }
    local wasDuty = State.duty

    State.staff = st.staff == true
    State.duty = st.duty == true
    State.rank = st.rank
    State.perms = st.perms or {}
    State.caps = st.caps or State.caps
    State.info = st
    State.stateAt = GetGameTimer()

    if not State.duty then
        if wasDuty or next(State.features) then Features.DisableAll() end
        State.features = {}
        if State.menuOpen and not State.staff then closeMenu() end
    else
        for name in pairs(Config.Features) do
            local on = st.features and st.features[name] == true
            if on ~= (State.features[name] == true) then Features.Set(name, on) end
        end
    end

    SendNUIMessage({ action = 'state', state = st, features = featureDefs() })
    if wasDuty ~= State.duty then
        Client.Toast(L(State.duty and 'cl.duty_on' or 'cl.duty_off'), State.duty and 'success' or 'info')
        if Editable.OnDutyChange then pcall(Editable.OnDutyChange, State.duty) end
    end
end

local function openMenu(focusPlayer)
    if State.menuOpen then return closeMenu() end
    local st = State.info
    local cached = st and st.staff and st.canMenu
    if cached then
        local copy = {}
        for k, v in pairs(st) do copy[k] = v end
        local feats = {}
        for k, v in pairs(State.features) do feats[k] = v end
        copy.features = feats
        copy.elapsed = (st.elapsed or 0) + math.floor((GetGameTimer() - (State.stateAt or GetGameTimer())) / 1000)
        st = copy
        CreateThread(function()
            local fresh = Callback.Await('bs_adminduty:getState')
            if fresh and State.menuOpen then applyState(fresh) end
        end)
    else
        st = Callback.Await('bs_adminduty:getState')
        if not st or not st.staff or not st.canMenu then return end
        applyState(st)
    end
    State.menuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', state = st, focusPlayer = focusPlayer, config = {
        features = featureDefs(), banDurations = Config.Ban.Durations, ranks = Config.Ranks,
        maxMoney = Config.MaxMoney, maxClear = Config.MaxClearRadius,
        eyeOn = GetResourceKvpString('bs_adminduty_eye_off') ~= '1', eyeEnabled = Config.TargetEye.Enabled,
    } })
end

RegisterCommand(Config.Commands.menu, function() openMenu() end, false)
function Client.OpenPlayer(id) openMenu(id) end

function Client.ToggleFeature(name)
    if not State.duty then return Client.Toast(L('sv.not_on_duty'), 'error') end
    local res = Callback.Await('bs_adminduty:feature', name, not State.features[name])
    if res and res.ok then Features.Set(name, res.state)
    elseif res then Client.Toast(res.msg or L('cl.error'), 'error') end
    return res
end

RegisterCommand(Config.Commands.noclip, function() Client.ToggleFeature('noclip') end, false)

RegisterCommand('bs_adminduty_toggleduty', function()
    local res = Callback.Await('bs_adminduty:toggleDuty')
    if res and not res.ok and res.msg then Client.Toast(res.msg, 'error') end
end, false)

local KeyCfg = Config.Keys or {}

local function bindKey(command, text, id)
    local bind = KeyCfg.Binds and KeyCfg.Binds[id]
    if id == 'quick' and bind == nil then bind = Config.TargetEye.QuickKey end
    if bind == false then return end
    local key, mapper = bind, KeyCfg.Mapper or 'keyboard'
    if type(bind) == 'table' then key, mapper = bind.key, bind.mapper or mapper end
    RegisterKeyMapping(command, text, mapper, key or '')
end

bindKey('bs_adminduty_toggleduty', L('key.duty'), 'duty')
bindKey(Config.Commands.menu, L('key.menu'), 'menu')
bindKey(Config.Commands.eye, L('key.eye'), 'eye')
bindKey(Config.Commands.noclip, L('key.feature', L('feat.noclip')), 'noclip')
for name in pairs(Config.Features) do
    if name ~= 'noclip' then
        local command = 'bs_adminduty_feat_' .. name
        RegisterCommand(command, function() Client.ToggleFeature(name) end, false)
        bindKey(command, L('key.feature', L('feat.' .. name)), name)
    end
end

RegisterNUICallback('toast', function(data, cb) cb('ok') if type(data) == 'table' then Client.Toast(data.text, data.kind) end end)
RegisterNUICallback('close', function(_, cb) closeMenu() cb('ok') end)

RegisterNUICallback('setEye', function(data, cb)
    cb('ok')
    if data and data.on then DeleteResourceKvp('bs_adminduty_eye_off') else SetResourceKvp('bs_adminduty_eye_off', '1') end
    TriggerEvent('bs_adminduty:eyeSetting')
end)

RegisterNUICallback('toggleDuty', function(_, cb) cb(Callback.Await('bs_adminduty:toggleDuty') or { ok = false }) end)

RegisterNUICallback('feature', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    local res = Callback.Await('bs_adminduty:feature', data.name, data.state == true)
    if res and res.ok then Features.Set(data.name, res.state) end
    cb(res or { ok = false, msg = L('cl.error') })
end)

RegisterNUICallback('vehList', function(_, cb)
    local list = Callback.Await('bs_adminduty:vehList') or {}
    for _, v in ipairs(list) do
        local name = GetDisplayNameFromVehicleModel(v.hash)
        v.model = (name and name ~= 'CARNOTFOUND') and name:lower() or tostring(v.hash)
        local label = name and GetLabelText(name) or nil
        v.label = (label and label ~= 'NULL') and label or v.model
    end
    cb(list)
end)

for _, name in ipairs({ 'roster', 'overview', 'permsGet', 'staff' }) do
    RegisterNUICallback(name, function(_, cb) cb(Callback.Await('bs_adminduty:' .. name) or {}) end)
end
RegisterNUICallback('logs', function(data, cb) cb(Callback.Await('bs_adminduty:logs', data) or {}) end)
RegisterNUICallback('dutyStats', function(data, cb) cb(Callback.Await('bs_adminduty:dutyStats', data) or {}) end)
RegisterNUICallback('playerHistory', function(data, cb) cb(Callback.Await('bs_adminduty:playerHistory', data.id) or {}) end)
RegisterNUICallback('playerInfo', function(data, cb) cb(Callback.Await('bs_adminduty:playerInfo', data.id) or {}) end)
RegisterNUICallback('permsSave', function(data, cb) cb(Callback.Await('bs_adminduty:permsSave', data.changes) or { ok = false }) end)
RegisterNUICallback('staffRemove', function(data, cb) cb(Callback.Await('bs_adminduty:staffRemove', data.identifier) or { ok = false }) end)

function Client.Action(action, target, data)
    local res = Callback.Await('bs_adminduty:action', action, target, data)
    if res and res.ok and res.run ~= nil then
        local fn = Client.Do[res.action]
        if fn then
            if res.run.close then closeMenu() end
            CreateThread(function() fn(res.run) end)
        end
    end
    return res or { ok = false, msg = L('cl.error') }
end

RegisterNUICallback('action', function(data, cb)
    if type(data) ~= 'table' then return cb({ ok = false }) end
    cb(Client.Action(data.action, data.target, data.data))
end)

RegisterNetEvent('bs_adminduty:cl:state', applyState)


RegisterNetEvent('bs_adminduty:cl:dutyList', function(list)
    DutyList = {}
    for id, v in pairs(type(list) == 'table' and list or {}) do
        v.hex, v.color = v.color, hexToRgb(v.color)
        DutyList[id] = v
    end
end)

RegisterNetEvent('bs_adminduty:cl:announce', function(data)
    if type(data) ~= 'table' then return end
    pcall(Editable.Announce, data.kind, tostring(data.name), tostring(data.text), data.duration or 10000)
end)

RegisterNetEvent('bs_adminduty:cl:armor', function() SetPedArmour(PlayerPedId(), 100) end)

RegisterNetEvent('bs_adminduty:cl:heal', function()
    local ok, err = pcall(Editable.Revive, IsEntityDead(PlayerPedId()))
    if not ok and Config.Debug then print('Editable.Revive error: ' .. tostring(err)) end
end)

RegisterNetEvent('bs_adminduty:cl:kill', function() SetEntityHealth(PlayerPedId(), 0) end)

RegisterNetEvent('bs_adminduty:cl:freeze', function(state)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, state)
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then FreezeEntityPosition(veh, state) end
    Client.Toast(L(state and 'cl.frozen' or 'cl.unfrozen'), 'info')
end)

RegisterNetEvent('bs_adminduty:cl:runAction', function(action, run)
    local fn = type(action) == 'string' and Client.Do[action]
    if fn then CreateThread(function() fn(run) end) end
end)

RegisterNetEvent('bs_adminduty:cl:teleport', function(c)
    if type(c) == 'table' then Client.Teleport(c) end
end)

local function controlledEntity()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then return veh end
    return ped
end

function Client.Teleport(c, findGround)
    local ent = controlledEntity()
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end

    local x, y, z = c.x + 0.0, c.y + 0.0, c.z + 0.0
    if findGround then
        local found = false
        for h = 1000.0, 0.0, -25.0 do
            RequestCollisionAtCoord(x, y, h)
            SetEntityCoordsNoOffset(ent, x, y, h, false, false, false)
            Wait(10)
            local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
            if ok then z = gz + 1.0 found = true break end
        end
        if not found then z = 50.0 end
    end

    RequestCollisionAtCoord(x, y, z)
    SetEntityCoordsNoOffset(ent, x, y, z, false, false, false)
    if c.h then SetEntityHeading(ent, c.h + 0.0) end
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ent) and GetGameTimer() - t < 3000 do Wait(0) end
    DoScreenFadeIn(250)
end

Client.Do['goto'] = function(c) Client.Teleport(c) end
Client.Do.tpcoords = function(c) Client.Teleport(c) end
Client.Do.vehgoto = function(c) Client.Teleport(c) end

Client.Do.tpwaypoint = function()
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return Client.Toast(L('cl.no_waypoint'), 'error') end
    local c = GetBlipInfoIdCoord(blip)
    Client.Teleport({ x = c.x, y = c.y, z = 0.0 }, true)
end

Client.Do.spectate = function(c)
    Client.CloseMenu()
    Spectate.Start(c)
end

Client.Do.inventory = function() end

local function currentVehicle(radius)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then return veh end
    local c = GetEntityCoords(ped)
    veh = GetClosestVehicle(c.x, c.y, c.z, radius or 6.0, 0, 71)
    return veh ~= 0 and veh or nil
end

local function requestModel(model, timeout)
    if HasModelLoaded(model) then return true end
    RequestModel(model)
    local t = GetGameTimer()
    while not HasModelLoaded(model) and GetGameTimer() - t < (timeout or 5000) do Wait(0) end
    return HasModelLoaded(model)
end

Client.Do.vehspawn = function(data)
    local model = joaat(data.model)
    if not IsModelInCdimage(model) or not IsModelAVehicle(model) then
        return Client.Toast(L('cl.unknown_model', data.model), 'error')
    end
    if not requestModel(model, 5000) then return Client.Toast(L('cl.unknown_model', data.model), 'error') end
    local ped = PlayerPedId()
    local c, h = GetEntityCoords(ped), GetEntityHeading(ped)
    local old = GetVehiclePedIsIn(ped, false)
    if old ~= 0 and GetPedInVehicleSeat(old, -1) == ped then
        SetEntityAsMissionEntity(old, true, true)
        DeleteVehicle(old)
    end
    local veh = CreateVehicle(model, c.x, c.y, c.z, h, true, false)
    SetPedIntoVehicle(ped, veh, -1)
    SetVehicleOnGroundProperly(veh)
    SetModelAsNoLongerNeeded(model)
end

local function targetVehicle(data)
    local veh
    if data and data.netId and NetworkDoesNetworkIdExist(data.netId) then
        veh = NetToVeh(data.netId)
        if veh ~= 0 and DoesEntityExist(veh) and not NetworkHasControlOfEntity(veh) then
            NetworkRequestControlOfEntity(veh)
            local t = GetGameTimer()
            while not NetworkHasControlOfEntity(veh) and GetGameTimer() - t < 1200 do
                NetworkRequestControlOfEntity(veh)
                Wait(0)
            end
        end
        if veh == 0 or not DoesEntityExist(veh) then veh = nil end
    else
        veh = currentVehicle()
    end
    if not veh then Client.Toast(L('cl.no_vehicle'), 'error') end
    return veh
end

local function npcEntity(data)
    if not data or not data.netId or not NetworkDoesNetworkIdExist(data.netId) then Client.Toast(L('cl.no_npc'), 'error') return nil end
    local ent = NetworkGetEntityFromNetworkId(data.netId)
    if ent == 0 or not DoesEntityExist(ent) then Client.Toast(L('cl.no_npc'), 'error') return nil end
    local t = GetGameTimer()
    while not NetworkHasControlOfEntity(ent) and GetGameTimer() - t < 1200 do
        NetworkRequestControlOfEntity(ent)
        Wait(0)
    end
    return ent
end

Client.Do.npcdelete = function(data)
    local ent = npcEntity(data)
    if not ent then return end
    SetEntityAsMissionEntity(ent, true, true)
    DeleteEntity(ent)
end

Client.Do.npckill = function(data)
    local ent = npcEntity(data)
    if ent then SetEntityHealth(ent, 0) end
end

Client.Do.npcheal = function(data)
    local ent = npcEntity(data)
    if not ent then return end
    if IsEntityDead(ent) then
        local c = GetEntityCoords(ent)
        ResurrectPed(ent)
        SetEntityCoordsNoOffset(ent, c.x, c.y, c.z, false, false, false)
        ClearPedTasksImmediately(ent)
    end
    SetEntityHealth(ent, GetEntityMaxHealth(ent))
    ClearPedBloodDamage(ent)
end

Client.Do.npcfreeze = function(data)
    local ent = npcEntity(data)
    if ent then FreezeEntityPosition(ent, data.state == true) end
end

Client.Do.npcbring = function(data)
    local ent = npcEntity(data)
    if not ent then return end
    local p = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 2.0, 0.0)
    SetEntityCoordsNoOffset(ent, p.x, p.y, p.z, false, false, false)
end

Client.Do.npcgoto = function(data)
    if not data or not data.netId or not NetworkDoesNetworkIdExist(data.netId) then return Client.Toast(L('cl.no_npc'), 'error') end
    local ent = NetworkGetEntityFromNetworkId(data.netId)
    if ent == 0 or not DoesEntityExist(ent) then return Client.Toast(L('cl.no_npc'), 'error') end
    local c = GetEntityCoords(ent)
    Client.Teleport({ x = c.x, y = c.y, z = c.z + 0.5 })
end

Client.Do.vehrepair = function(data)
    local veh = targetVehicle(data)
    if not veh then return end
    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehiclePetrolTankHealth(veh, 1000.0)
end

Client.Do.vehclean = function(data)
    local veh = targetVehicle(data)
    if veh then WashDecalsFromVehicle(veh, 1.0) SetVehicleDirtLevel(veh, 0.0) end
end

Client.Do.vehflip = function(data)
    local veh = targetVehicle(data)
    if veh then SetVehicleOnGroundProperly(veh) end
end

Client.Do.vehfuel = function(data)
    local veh = targetVehicle(data)
    if veh then pcall(Editable.SetFuel, veh, 100.0) end
end

Client.Do.vehdelete = function()
    local veh = currentVehicle()
    if not veh then return Client.Toast(L('cl.no_vehicle'), 'error') end
    SetEntityAsMissionEntity(veh, true, true)
    DeleteVehicle(veh)
    if DoesEntityExist(veh) then DeleteEntity(veh) end
end

Client.Do.vehgetin = function(data)
    local veh = targetVehicle(data)
    if not veh then return end
    local ped = PlayerPedId()
    if GetVehiclePedIsIn(ped, false) == veh then return Client.Toast(L('cl.already_in_vehicle'), 'info') end
    local seats = GetVehicleModelNumberOfSeats(GetEntityModel(veh))
    local seat
    for s = -1, seats - 2 do
        if IsVehicleSeatFree(veh, s) then seat = s break end
    end
    if not seat then return Client.Toast(L('cl.no_free_seat'), 'error') end
    ClearPedTasksImmediately(ped)
    TaskWarpPedIntoVehicle(ped, veh, seat)
end

local function vehicleProps(veh)
    local c1, c2 = GetVehicleColours(veh)
    local pearl, wheelColor = GetVehicleExtraColours(veh)
    local props = {
        plate = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+$', ''),
        plateIndex = GetVehicleNumberPlateTextIndex(veh),
        colour1 = c1, colour2 = c2, pearlescentColor = pearl, wheelColor = wheelColor,
        wheels = GetVehicleWheelType(veh), windowTint = GetVehicleWindowTint(veh),
        livery = GetVehicleLivery(veh), mods = {}, toggles = {},
    }
    for mod = 0, 49 do props.mods[tostring(mod)] = GetVehicleMod(veh, mod) end
    for _, id in ipairs({ 17, 18, 19, 20, 21, 22 }) do props.toggles[tostring(id)] = IsToggleModOn(veh, id) end
    props.customTires = GetVehicleModVariation(veh, 23)
    return props
end

Client.Do.vehtuning = function(data)
    local veh = targetVehicle(data)
    if not veh then return end
    SetVehicleModKit(veh, 0)
    for mod = 0, 49 do
        if mod ~= 23 and mod ~= 24 then
            local n = GetNumVehicleMods(veh, mod)
            if n and n > 0 then SetVehicleMod(veh, mod, n - 1, false) end
        end
    end
    for _, id in ipairs({ 17, 18, 19, 20, 21, 22 }) do ToggleVehicleMod(veh, id, true) end
    SetVehicleWindowTint(veh, 1)
    if NetworkGetEntityIsNetworked(veh) then
        TriggerServerEvent('bs_adminduty:sv:tuningSave', NetworkGetNetworkIdFromEntity(veh), vehicleProps(veh))
    end
end

Features = {}
Roster = {}
Noclip = { active = false, speed = Config.Noclip.Speed }
Spectate = { active = false, target = nil }
local blips = {}

local function wantInvisible()
    return State.features.invisible == true or (Config.Noclip.AutoInvisible and State.features.noclip == true)
end
function Features.WantInvisible() return wantInvisible() end

local lastVeh = 0
local function applyVisibility()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    local inv = wantInvisible()

    if not Spectate.active then SetEntityVisible(ped, not inv, false) end
    NetworkSetEntityInvisibleToNetwork(ped, inv)

    if lastVeh ~= 0 and lastVeh ~= veh and DoesEntityExist(lastVeh) then
        SetEntityVisible(lastVeh, true, false)
        NetworkSetEntityInvisibleToNetwork(lastVeh, false)
    end
    if veh ~= 0 then
        SetEntityVisible(veh, not inv, false)
        NetworkSetEntityInvisibleToNetwork(veh, inv)
    end
    lastVeh = veh
end

CreateThread(function()
    while true do
        if wantInvisible() and not Spectate.active then
            local ped = PlayerPedId()
            SetEntityLocallyVisible(ped)
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then SetEntityLocallyVisible(veh) end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

local function clearBlips()
    for id, blip in pairs(blips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
        blips[id] = nil
    end
end

local function updateBlips()
    local me = GetPlayerServerId(PlayerId())
    for id, p in pairs(Roster) do
        if tonumber(id) ~= me then
            local c = vec3(p.x + 0.0, p.y + 0.0, p.z + 0.0)
            local pid = GetPlayerFromServerId(tonumber(id))
            if pid ~= -1 then
                local ped = GetPlayerPed(pid)
                if ped ~= 0 and DoesEntityExist(ped) then c = GetEntityCoords(ped) end
            end

            local blip = blips[id]
            if not blip or not DoesBlipExist(blip) then
                blip = AddBlipForCoord(c.x, c.y, c.z)
                SetBlipSprite(blip, Config.Blips.Sprite)
                SetBlipScale(blip, Config.Blips.Scale)
                SetBlipAsShortRange(blip, false)
                blips[id] = blip
            else
                SetBlipCoords(blip, c.x, c.y, c.z)
            end

            SetBlipColour(blip, p.r and 3 or 0)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(('[%s] %s'):format(id, p.n or '?'))
            EndTextCommandSetBlipName(blip)
        end
    end
    for id, blip in pairs(blips) do
        if not Roster[id] then
            if DoesBlipExist(blip) then RemoveBlip(blip) end
            blips[id] = nil
        end
    end
end

function Features.Set(name, state)
    state = state == true
    State.features[name] = state or nil

    if name == 'noclip' then
        if state then Noclip.Start() else Noclip.Stop() end
        applyVisibility()
    elseif name == 'invisible' then
        applyVisibility()
    elseif name == 'godmode' then
        if not state then
            SetPlayerInvincible(PlayerId(), false)
            SetEntityProofs(PlayerPedId(), false, false, false, false, false, false, false, false)
            if not Noclip.active then SetEntityInvincible(PlayerPedId(), false) end
        end
    elseif name == 'fastrun' then
        if not state then
            SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
            SetSwimMultiplierForPlayer(PlayerId(), 1.0)
        end
    elseif name == 'blips' then
        if not state then clearBlips() end
    elseif name == 'superjump' and state then
        CreateThread(function()
            while State.features.superjump do
                SetSuperJumpThisFrame(PlayerId())
                Wait(0)
            end
        end)
    end
    Client.SyncFeatures()
end

function Features.DisableAll()
    for name in pairs(Config.Features) do
        if State.features[name] then Features.Set(name, false) end
    end
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    FreezeEntityPosition(ped, false)
    SetEntityCollision(ped, true, true)
    if veh ~= 0 then FreezeEntityPosition(veh, false) SetEntityCollision(veh, true, true) end
    SetEntityVisible(ped, true, false)
    NetworkSetEntityInvisibleToNetwork(ped, false)
    SetPlayerInvincible(PlayerId(), false)
    SetEntityInvincible(ped, false)
    SendNUIMessage({ action = 'noclip', on = false })
    clearBlips()
end

CreateThread(function()
    while true do
        local f = State.features
        if next(f) then
            local ped = PlayerPedId()
            if f.godmode then
                SetPlayerInvincible(PlayerId(), true)
                SetEntityProofs(ped, true, true, true, true, true, true, true, true)
            end
            if f.stamina then RestorePlayerStamina(PlayerId(), 1.0) end
            if f.fastrun then
                SetRunSprintMultiplierForPlayer(PlayerId(), Config.FastRunMultiplier)
                SetSwimMultiplierForPlayer(PlayerId(), Config.FastRunMultiplier)
            end
            if wantInvisible() then applyVisibility() end
            Wait(250)
        else
            Wait(1000)
        end
    end
end)

CreateThread(function()
    while true do
        local f = State.features
        if f.names or f.blips then
            local r = Callback.Await('bs_adminduty:rosterLite')
            if type(r) == 'table' then Roster = r end
            if State.features.blips then updateBlips() end
            Wait(State.features.blips and Config.Blips.Interval or Config.Names.RosterInterval)
        else
            Wait(1000)
        end
    end
end)

local tags = {}
local function removeTag(pid)
    local t = tags[pid]
    if t then RemoveMpGamerTag(t.id) tags[pid] = nil end
end
local function clearTags() for pid in pairs(tags) do removeTag(pid) end end

local function tagText(i, sid)
    local r = Roster[tostring(sid)]
    local text = ('[%d] %s'):format(sid, (r and r.n) or GetPlayerName(i))
    if r and r.j and r.j ~= '-' then text = text .. ' | ' .. r.j .. (r.jd == false and ' (offduty)' or '') end
    return text
end

CreateThread(function()
    while true do
        if State.features.names then
            local me, active = PlayerId(), {}
            for _, i in ipairs(GetActivePlayers()) do
                active[i] = true
                if i ~= me and not Player(GetPlayerServerId(i)).state.bs_hidetag then
                    local ped = GetPlayerPed(i)
                    local text = tagText(i, GetPlayerServerId(i))
                    local t = tags[i]
                    if not t or t.ped ~= ped or t.sig ~= text or not IsMpGamerTagActive(t.id) then
                        removeTag(i)
                        local id = CreateFakeMpGamerTag(ped, text, false, false, '', 0)
                        SetMpGamerTagName(id, text)
                        SetMpGamerTagAlpha(id, 0, 255)
                        tags[i] = { id = id, ped = ped, sig = text }
                        t = tags[i]
                    end
                    SetMpGamerTagVisibility(t.id, 0, true)
                    SetMpGamerTagVisibility(t.id, 2, Config.Names.ShowHealth)
                    SetMpGamerTagVisibility(t.id, 4, NetworkIsPlayerTalking(i))
                elseif tags[i] then
                    removeTag(i)
                end
            end
            for i in pairs(tags) do
                if not active[i] or i == me then removeTag(i) end
            end
            Wait(500)
        else
            if next(tags) then clearTags() end
            Wait(800)
        end
    end
end)

local NC = Config.Noclip
local NC_BLOCKED = { 14, 15, 16, 17, 172, 173, 174, 175, 19, 21, 22, 24, 25, 32, 33, 34, 35, 36, 37, 38, 44, 45, 140, 141, 142 }

local function clampSpeed(v) return math.max(NC.MinSpeed, math.min(NC.MaxSpeed, v)) end

local function ncControlled(ped)
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then return veh end
    return ped
end

local function ncHud(on) SendNUIMessage({ action = 'noclip', on = on, speed = Noclip.speed }) end

function Noclip.Start()
    if Noclip.active then return end
    Noclip.active = true
    ncHud(true)

    CreateThread(function()
        local ent
        while Noclip.active do
            local ped = PlayerPedId()
            ent = ncControlled(ped)

            FreezeEntityPosition(ent, true)
            SetEntityCollision(ent, false, false)
            SetEntityInvincible(ent, true)
            SetEntityVelocity(ent, 0.0, 0.0, 0.0)
            for i = 1, #NC_BLOCKED do DisableControlAction(0, NC_BLOCKED[i], true) end

            local dt = GetFrameTime()
            local rot = GetGameplayCamRot(2)
            local zr, xr = math.rad(rot.z), math.rad(rot.x)
            local fwd = vec3(-math.sin(zr) * math.cos(xr), math.cos(zr) * math.cos(xr), math.sin(xr))
            local right = vec3(math.cos(zr), math.sin(zr), 0.0)

            local move = vec3(0.0, 0.0, 0.0)
            if IsDisabledControlPressed(0, 32) then move = move + fwd end
            if IsDisabledControlPressed(0, 33) then move = move - fwd end
            if IsDisabledControlPressed(0, 35) then move = move + right end
            if IsDisabledControlPressed(0, 34) then move = move - right end
            if IsDisabledControlPressed(0, 44) then move = move + vec3(0.0, 0.0, 1.0) end
            if IsDisabledControlPressed(0, 38) then move = move - vec3(0.0, 0.0, 1.0) end

            local changed = false
            if not (EyeQuickHeld and EyeQuickHeld()) then
                if IsDisabledControlJustPressed(0, 15) or IsDisabledControlJustPressed(0, 172) or IsDisabledControlJustPressed(0, 175) then
                    Noclip.speed = clampSpeed(Noclip.speed + NC.Step) changed = true
                end
                if IsDisabledControlJustPressed(0, 14) or IsDisabledControlJustPressed(0, 173) or IsDisabledControlJustPressed(0, 174) then
                    Noclip.speed = clampSpeed(Noclip.speed - NC.Step) changed = true
                end
            end
            if changed then ncHud(true) end

            local mult = 1.0
            if IsDisabledControlPressed(0, 21) then mult = NC.FastMultiplier
            elseif IsDisabledControlPressed(0, 19) then mult = NC.SlowMultiplier end

            SetEntityHeading(ent, rot.z)

            local len = #move
            if len > 0.001 then
                local np = GetEntityCoords(ent) + (move / len) * (Noclip.speed * mult * 10.0 * dt)
                SetEntityCoordsNoOffset(ent, np.x, np.y, np.z, true, true, true)
            end
            Wait(0)
        end

        ent = ncControlled(PlayerPedId())
        FreezeEntityPosition(ent, false)
        SetEntityCollision(ent, true, true)
        SetEntityInvincible(ent, State.features.godmode == true)

        if ent == PlayerPedId() then
            local c = GetEntityCoords(ent)
            local ok, gz = GetGroundZFor_3dCoord(c.x, c.y, c.z, false)
            if ok and c.z - gz < 60.0 and c.z > gz then
                SetEntityCoordsNoOffset(ent, c.x, c.y, gz + 0.1, false, false, false)
            end
        end
        ncHud(false)
    end)
end

function Noclip.Stop() Noclip.active = false end

local specOrigin
local SPEC_FAR = 120.0

function Spectate.Stop()
    if not Spectate.active then return end
    Spectate.active = false

    local me = PlayerPedId()
    NetworkSetInSpectatorMode(false, me)
    SendNUIMessage({ action = 'spectate', on = false })

    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end

    if specOrigin then
        RequestCollisionAtCoord(specOrigin.x, specOrigin.y, specOrigin.z)
        SetEntityCoordsNoOffset(me, specOrigin.x, specOrigin.y, specOrigin.z, false, false, false)
    end
    FreezeEntityPosition(me, false)
    SetEntityCollision(me, true, true)
    SetEntityVisible(me, not Features.WantInvisible(), false)
    NetworkSetEntityInvisibleToNetwork(me, Features.WantInvisible())
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(me) and GetGameTimer() - t < 3000 do Wait(0) end
    DoScreenFadeIn(250)

    Callback.Await('bs_adminduty:action', 'spectateStop')
    Spectate.target = nil
end

local function specMoveNear(c)
    SetEntityCoordsNoOffset(PlayerPedId(), c.x + 0.0, c.y + 0.0, c.z + 12.0, false, false, false)
end

local function specWaitForPed(targetId, timeout)
    local t = GetGameTimer()
    while GetGameTimer() - t < timeout do
        local pid = GetPlayerFromServerId(targetId)
        if pid ~= -1 then
            local ped = GetPlayerPed(pid)
            if ped ~= 0 and DoesEntityExist(ped) then return ped end
        end
        Wait(100)
    end
    return nil
end

function Spectate.Start(c)
    if Spectate.active then Spectate.Stop() end
    local targetId = c.target
    local me = PlayerPedId()

    Spectate.active = true
    Spectate.target = targetId
    specOrigin = GetEntityCoords(me)

    DoScreenFadeOut(300)
    while not IsScreenFadedOut() do Wait(0) end

    FreezeEntityPosition(me, true)
    SetEntityVisible(me, false, false)
    NetworkSetEntityInvisibleToNetwork(me, true)
    SetEntityCollision(me, false, false)
    specMoveNear(c)

    local tped = specWaitForPed(targetId, 8000)
    if not tped then
        Spectate.Stop()
        return Client.Toast(L('cl.spec_failed'), 'error')
    end

    NetworkSetInSpectatorMode(true, tped)
    DoScreenFadeIn(300)
    SendNUIMessage({ action = 'spectate', on = true, id = targetId, name = GetPlayerName(GetPlayerFromServerId(targetId)) })

    local lastCheck, reattaching = 0, false
    while Spectate.active do
        local now = GetGameTimer()
        if not reattaching and now - lastCheck >= 500 then
            lastCheck = now
            local pid = GetPlayerFromServerId(targetId)
            local ped = pid ~= -1 and GetPlayerPed(pid) or 0

            local tc = Callback.Await('bs_adminduty:specTrack', targetId)
            if not tc then
                Client.Toast(L('cl.spec_left'), 'info')
                break
            end

            local lost = ped == 0 or not DoesEntityExist(ped)
            local far = #(GetEntityCoords(PlayerPedId()) - vec3(tc.x, tc.y, tc.z)) > SPEC_FAR

            if lost or far or ped ~= tped then
                reattaching = true
                CreateThread(function()
                    NetworkSetInSpectatorMode(false, PlayerPedId())
                    specMoveNear(tc)
                    local np = specWaitForPed(targetId, 6000)
                    if np and Spectate.active then
                        tped = np
                        NetworkSetInSpectatorMode(true, np)
                    end
                    reattaching = false
                end)
            elseif #(GetEntityCoords(PlayerPedId()) - vec3(tc.x, tc.y, tc.z + 12.0)) > 25.0 then
                specMoveNear(tc)
            end
        end

        if IsControlJustPressed(0, 177) or not State.duty then break end
        Wait(0)
    end
    Spectate.Stop()
end

local NT = Config.Nametag
local ntLos = {}
local ntState = {}
local ntLines = setmetatable({}, { __mode = 'k' })

local function drawText3D(x, y, z, text, size, rgb)
    SetDrawOrigin(x, y, z, 0)
    SetTextScale(0.0, size)
    SetTextFont(NT.Font or 4)
    SetTextProportional(true)
    SetTextColour(rgb[1] or 255, rgb[2] or 255, rgb[3] or 255, rgb[4] or 255)
    SetTextCentre(true)
    if NT.Outline then SetTextOutline() else SetTextDropshadow(2, 0, 0, 0, 255) end
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local LOGO = NT.Logo or {}
local logoDict = 'bs_adminduty_tags'
local logoTextures, logoTxd, logoCount = {}, nil, 0

local function logoFor(info)
    if not LOGO.Enabled then return nil end
    local rank = Config.Ranks[info.rank]
    local file = rank and rank.logo or LOGO.File
    if not file or file == '' then return nil end
    local tex = logoTextures[file]
    if tex ~= nil then return tex or nil end
    if not LoadResourceFile(RES, file) then
        logoTextures[file] = false
        return nil
    end
    logoTxd = logoTxd or CreateRuntimeTxd(logoDict)
    logoCount = logoCount + 1
    tex = ('logo_%d'):format(logoCount)
    local ok = pcall(CreateRuntimeTextureFromImage, logoTxd, tex, file)
    logoTextures[file] = ok and tex or false
    return ok and tex or nil
end

local function drawLogo(pos, tex, dist, topZ)
    local spin, bounce = LOGO.Spin or {}, LOGO.Bounce or {}
    local t = GetGameTimer() / 1000.0
    local z = topZ + (LOGO.Gap or 0.06) + (LOGO.Size or 0.4) * 0.5 + (LOGO.Height or 0.0)
    if bounce.Enabled then z = z + (bounce.Height or 0.08) * math.abs(math.sin(t * (bounce.Speed or 1.5) * math.pi)) end

    local fov = GetGameplayCamFov()
    local h = math.max(0.012, (LOGO.Size or 0.4) / (2.0 * dist * math.tan(math.rad(fov) * 0.5)))
    local w = h / GetAspectRatio(false)
    local rot = 0.0
    if spin.Enabled then
        local angle = t * (spin.Speed or 120.0)
        if spin.Mode == 'roll' then rot = angle % 360.0
        else w = w * math.max(0.06, math.abs(math.cos(math.rad(angle)))) end
    end

    SetDrawOrigin(pos.x, pos.y, z, 0)
    DrawSprite(logoDict, tex, 0.0, 0.0, w, h, rot, 255, 255, 255, LOGO.Alpha or 255)
    ClearDrawOrigin()
end

local function drawDefaultTag(pos, info, dist)
    local lines = ntLines[info]
    if not lines then
        lines = NT.Lines and NT.Lines(info) or {}
        ntLines[info] = lines
    end
    local n = #lines
    local k = math.max(NT.MinScale or 0.55, math.min(1.0, (NT.ScaleDistance or 8.0) / dist))
    local base = pos.z + (NT.Offset or 1.15)
    local step = NT.LineSpacing or 0.22
    for i, line in ipairs(lines) do
        local size = (NT.Scale or 0.5) * (line.scale or 1.0) * k
        drawText3D(pos.x, pos.y, base + (n - i) * step, tostring(line.text or ''), size, line.color or { 255, 255, 255 })
    end
    local tex = logoFor(info)
    if tex then drawLogo(pos, tex, dist, base + math.max(n - 1, 0) * step) end
end

CreateThread(function()
    if not NT.Enabled then return end
    while true do
        if next(DutyList) then
            local myPlayer, myPed = PlayerId(), PlayerPedId()
            local cam = GetGameplayCamCoord()
            local now = GetGameTimer()
            for sidStr, info in pairs(DutyList) do
                local sid = tonumber(sidStr)
                local st = ntState[sid]
                if not st or now - st.at > 500 then
                    local p = GetPlayerFromServerId(sid)
                    st = { pid = p, hidden = p ~= -1 and Player(sid).state.bs_hidetag == true, at = now }
                    ntState[sid] = st
                end
                local pid = st.pid
                if pid ~= -1 and (NT.ShowSelf or pid ~= myPlayer) and not st.hidden then
                    local ped = GetPlayerPed(pid)
                    if ped ~= 0 and DoesEntityExist(ped) then
                        local head = GetEntityCoords(ped)
                        local dist = #(cam - head)
                        if dist <= (NT.Distance or 28.0) then
                            local visible = true
                            if NT.WallCheck and ped ~= myPed then
                                local c = ntLos[sid]
                                if not c or now - c.at > 300 then
                                    c = { ok = HasEntityClearLosToEntity(myPed, ped, 17), at = now }
                                    ntLos[sid] = c
                                end
                                visible = c.ok
                            end
                            if visible then
                                info.id = sid
                                if NT.Render then NT.Render(ped, head, info, dist) else drawDefaultTag(head, info, dist) end
                            end
                        end
                    end
                end
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

exports('GetDutyTag', function(serverId) return DutyList[tostring(serverId)] end)
exports('IsOnDuty', function() return State.duty end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    clearTags()
    Features.DisableAll()
    if State.menuOpen or next(askPending) then SetNuiFocus(false, false) end
end)

local Eye = Config.TargetEye

local curId, curPed, curPid, curVeh, curNpc
local eyeData
local lastSeen, shown = 0, false
local lastPayload, lastX
local eyeDisabled = GetResourceKvpString('bs_adminduty_eye_off') == '1'

local held, executing = false, false
function EyeQuickHeld() return held end
local modes, modeIndex, modeKind = {}, 1, nil

AddEventHandler('bs_adminduty:eyeSetting', function()
    eyeDisabled = GetResourceKvpString('bs_adminduty_eye_off') == '1'
end)

local function hide()
    if shown then SendNUIMessage({ action = 'eyeHide' }) end
    shown, lastPayload = false, nil
end

local function setCrosshair(on, lock)
    local key = ('%s:%s:%s'):format(tostring(on), tostring(lock), tostring(held))
    if key == lastX then return end
    lastX = key
    SendNUIMessage({ action = 'xhair', on = on, lock = lock, held = held, kind = curVeh and 'vehicle' or 'player' })
end

local function sendQuick(on)
    if not on then return SendNUIMessage({ action = 'quick', on = false }) end
    local list = {}
    for i, m in ipairs(modes) do
        list[i] = { label = m.label, icon = m.icon, danger = m.danger, on = m.feature and (State.features[m.feature] == true) or nil }
    end
    local title = modeKind == 'vehicle' and L('eye.title_vehicle') or modeKind == 'npc' and L('eye.title_npc') or modeKind == 'self' and L('eye.title_self') or L('eye.title_player', tostring(curId))
    SendNUIMessage({ action = 'quick', on = true, modes = list, index = modeIndex, title = title, self = modeKind == 'self' })
end

local function release()
    if curId then TriggerServerEvent('bs_adminduty:sv:eyeWatch', nil) end
    curId, curPed, curPid, curVeh, curNpc, eyeData = nil, nil, nil, nil, nil, nil
    if held then held = false sendQuick(false) end
    hide()
end

RegisterNetEvent('bs_adminduty:cl:eye', function(d)
    if not curId then return end
    if d and d.id == curId then eyeData = d else eyeData = nil hide() end
end)

local maxD2 = Eye.MaxDistance * Eye.MaxDistance

local function camRay()
    local camPos = GetGameplayCamCoord()
    local rot = GetGameplayCamRot(2)
    local zr, xr = math.rad(rot.z), math.rad(rot.x)
    return camPos, vec3(-math.sin(zr) * math.cos(xr), math.cos(zr) * math.cos(xr), math.sin(xr))
end

local function scan()
    local myPed, myPlayer = PlayerPedId(), PlayerId()
    local myPos = GetEntityCoords(myPed)
    local camPos, fwd = camRay()
    local bestPid, bestPed, bestScore

    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= myPlayer then
            local ped = GetPlayerPed(pid)
            if ped ~= 0 then
                local pos = GetEntityCoords(ped)
                local dx, dy, dz = pos.x - myPos.x, pos.y - myPos.y, pos.z - myPos.z
                if dx * dx + dy * dy + dz * dz <= maxD2 and (IsEntityVisible(ped) or State.duty) then
                    local tx, ty, tz = pos.x - camPos.x, pos.y - camPos.y, pos.z + 0.3 - camPos.z
                    local along = tx * fwd.x + ty * fwd.y + tz * fwd.z
                    if along > 0.5 then
                        local perp2 = (tx * tx + ty * ty + tz * tz) - along * along
                        if perp2 < 0 then perp2 = 0 end
                        if perp2 <= Eye.AimRadius * Eye.AimRadius and (not bestScore or perp2 < bestScore) then
                            bestPid, bestPed, bestScore = pid, ped, perp2
                        end
                    end
                end
            end
        end
    end

    if bestPed and Eye.WallCheck and not HasEntityClearLosToEntity(myPed, bestPed, 17) then return nil end
    return bestPid, bestPed
end

local function wantVehicle()
    if not (Eye.VehicleEnabled and State.duty) then return false end
    local p = State.perms
    return p['vehicle.repair'] or p['vehicle.delete'] or p['vehicle.fuel'] or p['vehicle.tuning'] or p['vehicle.getin']
end

local NPC_PERMS = { 'npc.heal', 'npc.freeze', 'npc.goto', 'npc.bring', 'npc.kill', 'npc.delete' }

local function wantNpc()
    if not (Eye.NpcEnabled and State.duty) then return false end
    for i = 1, #NPC_PERMS do if State.perms[NPC_PERMS[i]] then return true end end
    return false
end

local function scanEntity(wantVeh, wantNpcFlag)
    local flags = (wantVeh and 2 or 0) + (wantNpcFlag and 8 or 0)
    if flags == 0 then return nil, nil end
    local myPed = PlayerPedId()
    local vehDist, npcDist = Eye.VehicleDistance, Eye.NpcDistance or 22.0
    local reach = math.max(wantVeh and vehDist or 0.0, wantNpcFlag and npcDist or 0.0) + 4.0
    local camPos, fwd = camRay()
    local dest = camPos + fwd * reach
    local ray = StartExpensiveSynchronousShapeTestLosProbe(camPos.x, camPos.y, camPos.z, dest.x, dest.y, dest.z, flags, myPed, 4)
    local _, hit, _, _, ent = GetShapeTestResult(ray)
    if hit ~= 1 or ent == 0 then return nil, nil end
    local d = #(GetEntityCoords(myPed) - GetEntityCoords(ent))
    if wantVeh and IsEntityAVehicle(ent) then
        if ent ~= GetVehiclePedIsIn(myPed, false) and d <= vehDist then return ent, nil end
    elseif wantNpcFlag and IsEntityAPed(ent) and ent ~= myPed and not IsPedAPlayer(ent) and d <= npcDist then
        return nil, ent
    end
    return nil, nil
end

local function pushPlayer()
    if not eyeData or not curPed or not DoesEntityExist(curPed) then return end
    local want = {}
    for _, f in ipairs(eyeData.fields) do want[f] = true end

    local p = { hint = eyeData.admin and Eye.QuickKey or nil, id = eyeData.id, admin = eyeData.admin, rank = eyeData.rank, name = eyeData.name, steam = eyeData.steam,
        job = eyeData.job, money = eyeData.money, bank = eyeData.bank, black = eyeData.black,
        group = eyeData.group, ping = eyeData.ping, license = eyeData.license, status = eyeData.status, avatar = eyeData.avatar }

    local myPos, pos = GetEntityCoords(PlayerPedId()), GetEntityCoords(curPed)
    if want.health then
        local max = math.max(1, GetEntityMaxHealth(curPed) - 100)
        local hp = math.max(0, GetEntityHealth(curPed) - 100)
        p.hp = math.min(100, math.floor(hp / max * 100 + 0.5))
        p.dead = IsEntityDead(curPed)
    end
    if want.armor then p.armor = GetPedArmour(curPed) end
    if want.distance then p.dist = math.floor(#(myPos - pos) * 10) / 10 end
    if want.voice then p.talking = NetworkIsPlayerTalking(curPid) end
    if want.vehicle then
        local veh = GetVehiclePedIsIn(curPed, false)
        if veh ~= 0 then
            local label = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
            p.vehicle = label ~= 'NULL' and label or L('eye.vehicle')
        end
    end

    local encoded = json.encode(p)
    if encoded ~= lastPayload then
        lastPayload, shown = encoded, true
        SendNUIMessage({ action = 'eye', data = p })
    end
end

local function pct(v, max) return math.max(0, math.min(100, math.floor(v / max * 100 + 0.5))) end
local ownerCache, ownerBusy = {}, {}

local function ownerOfPlate(plate)
    if plate == '' or not State.caps.vehowner then return nil end
    local c = ownerCache[plate]
    if c and GetGameTimer() - c.at < 15000 then return c.value end
    if not ownerBusy[plate] then
        ownerBusy[plate] = true
        CreateThread(function()
            local res = Callback.Await('bs_adminduty:vehOwner', plate)
            ownerCache[plate] = { value = res or false, at = GetGameTimer() }
            ownerBusy[plate] = nil
        end)
    end
    return c and c.value or nil
end

local function pushVehicle()
    local veh = curVeh
    if not veh or not DoesEntityExist(veh) then return end
    local label = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
    local seats = GetVehicleModelNumberOfSeats(GetEntityModel(veh))
    local occ = 0
    for s = -1, seats - 2 do if GetPedInVehicleSeat(veh, s) ~= 0 then occ = occ + 1 end end

    local okFuel, fuel = pcall(Editable.GetFuel, veh)
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+$', '')
    local p = {
        kind = 'vehicle', hint = Eye.QuickKey,
        model = label ~= 'NULL' and label or L('eye.vehicle'), plate = plate,
        engine = pct(GetVehicleEngineHealth(veh), 1000.0), body = pct(GetVehicleBodyHealth(veh), 1000.0),
        fuel = math.max(0, math.min(100, math.floor((okFuel and fuel or 0) + 0.5))),
        speed = math.floor(GetEntitySpeed(veh) * 3.6), occ = occ, seats = seats,
        owner = ownerOfPlate((GetVehicleNumberPlateText(veh) or ''):gsub('%s+', ''):upper()),
        dist = math.floor(#(GetEntityCoords(PlayerPedId()) - GetEntityCoords(veh)) * 10) / 10,
    }
    local encoded = json.encode(p)
    if encoded ~= lastPayload then
        lastPayload, shown = encoded, true
        SendNUIMessage({ action = 'eye', data = p })
    end
end

local function pushNpc()
    local ped = curNpc
    if not ped or not DoesEntityExist(ped) then return end
    local max = math.max(1, GetEntityMaxHealth(ped) - 100)
    local hp = math.max(0, GetEntityHealth(ped) - 100)
    local status = {}
    if IsEntityDead(ped) then status[#status + 1] = L('ui.npc_dead') end
    if IsEntityPositionFrozen(ped) then status[#status + 1] = L('ui.npc_frozen') end
    if IsPedInAnyVehicle(ped, false) then status[#status + 1] = L('ui.npc_in_vehicle') end
    local p = {
        kind = 'npc', hint = Eye.QuickKey,
        model = ('0x%X'):format(GetEntityModel(ped) % 4294967296),
        hp = math.min(100, math.floor(hp / max * 100 + 0.5)), armor = GetPedArmour(ped),
        male = IsPedMale(ped), status = status,
        dist = math.floor(#(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) * 10) / 10,
    }
    local encoded = json.encode(p)
    if encoded ~= lastPayload then
        lastPayload, shown = encoded, true
        SendNUIMessage({ action = 'eye', data = p })
    end
end

local PLAYER_MODES = {
    { id = 'info',     icon = 'info',   perm = 'menu' },
    { id = 'goto',     icon = 'nav',    perm = 'player.goto' },
    { id = 'bring',    icon = 'magnet', perm = 'player.bring' },
    { id = 'spectate', icon = 'eye',    perm = 'player.spectate' },
    { id = 'heal',     icon = 'heart',  perm = 'player.heal' },
    { id = 'freeze',   icon = 'snow',   perm = 'player.freeze' },
    { id = 'kick',     icon = 'door',   perm = 'player.kick', danger = true, cap = 'kick' },
    { id = 'ban',      icon = 'ban',    perm = 'player.ban',  danger = true, cap = 'ban' },
    { id = 'kill',     icon = 'skull',  perm = 'player.kill', danger = true },
    { id = 'punish',   icon = 'lock',   perm = 'player.jail', danger = true, cap = 'jail' },
    { id = 'qtp',      icon = 'nav',    perm = 'player.quicktp' },
}

local NPC_MODES = {
    { id = 'npcheal',   icon = 'heart',  perm = 'npc.heal' },
    { id = 'npcfreeze', icon = 'snow',   perm = 'npc.freeze' },
    { id = 'npcgoto',   icon = 'nav',    perm = 'npc.goto' },
    { id = 'npcbring',  icon = 'magnet', perm = 'npc.bring' },
    { id = 'npckill',   icon = 'skull',  perm = 'npc.kill',   danger = true },
    { id = 'npcdelete', icon = 'trash',  perm = 'npc.delete', danger = true },
}

local VEHICLE_MODES = {
    { id = 'vehgetin',  icon = 'door',    perm = 'vehicle.getin' },
    { id = 'vehtuning', icon = 'wrench',  perm = 'vehicle.tuning' },
    { id = 'vehrepair', icon = 'wrench',  perm = 'vehicle.repair' },
    { id = 'vehfuel',   icon = 'fuel',    perm = 'vehicle.fuel' },
    { id = 'vehclean',  icon = 'sparkle', perm = 'vehicle.repair' },
    { id = 'vehflip',   icon = 'flip',    perm = 'vehicle.repair' },
    { id = 'vehdelete', icon = 'trash',   perm = 'vehicle.delete', danger = true },
}

local function buildModes()
    local src = curId and PLAYER_MODES or curNpc and NPC_MODES or VEHICLE_MODES
    local out = {}
    for _, m in ipairs(src) do
        if State.perms[m.perm] and (not m.cap or State.caps[m.cap]) then
            out[#out + 1] = { id = m.id, icon = m.icon, danger = m.danger, label = L('eye.mode.' .. m.id) }
        end
    end
    return out
end

local FEATURE_ORDER = { 'noclip', 'invisible', 'godmode', 'names', 'hidetag', 'blips', 'superjump', 'fastrun', 'stamina' }

local function buildSelfModes()
    local out = {}
    for _, name in ipairs(FEATURE_ORDER) do
        local f = Config.Features[name]
        if f and State.perms['self.' .. name] then
            out[#out + 1] = { id = 'feat', feature = name, label = L('feat.' .. name), icon = f.icon }
        end
    end
    if State.perms['player.quicktp'] then out[#out + 1] = { id = 'qtp', label = L('eye.mode.qtp_self'), icon = 'nav' } end
    return out
end

local function reasonField(max) return { k = 'reason', label = L('ui.reason'), type = 'textarea', max = max or 200, ph = L('ui.min3') } end

local function punish(targetId)
    local v = Client.Ask({ title = L('eye.jail_title', tostring(targetId)), submit = L('ui.go'), danger = true, fields = {
        { k = 'kind', label = L('ui.action'), type = 'select', options = { { v = 'jail', l = L('eye.jail_do') }, { v = 'unjail', l = L('eye.jail_undo') } } },
        { k = 'minutes', label = L('ui.minutes'), type = 'number', min = 1, value = 15 },
        reasonField(),
    } })
    if not v then return end
    local payload = {}
    if v.kind == 'jail' then
        if #tostring(v.reason or '') < 3 then return Client.Toast(L('sv.need_reason'), 'error') end
        payload.minutes, payload.reason = tonumber(v.minutes) or 15, v.reason
    end
    local res = Client.Action(v.kind, targetId, payload)
    Client.Toast(res.msg or L('cl.error'), res.ok and 'success' or 'error')
end

local function quickTP(targetId)
    local data = Callback.Await('bs_adminduty:qtpPlaces')
    if not data or not data.places or #data.places == 0 then return Client.Toast(L('eye.no_places'), 'error') end
    local me = targetId == GetPlayerServerId(PlayerId())
    local v = Client.Ask({ title = me and L('eye.qtp_self') or L('eye.qtp_player', tostring(targetId)), submit = L('ui.teleport'),
        fields = { { k = 'place', label = L('ui.place'), type = 'places', places = data.places, cats = data.cats, coords = data.coords } } })
    if not v or not v.place or v.place == '' then return end
    local res = Client.Action('qtp', targetId, { place = v.place })
    Client.Toast(res.msg or L('cl.error'), res.ok and 'success' or 'error')
end

local function execute(mode)
    held = false
    sendQuick(false)
    if mode.id == 'info' and curId then return Client.OpenPlayer(curId) end
    if mode.id == 'qtp' and curId then
        executing = true quickTP(curId) executing = false
        return
    end
    if mode.id == 'punish' and curId then
        executing = true punish(curId) executing = false
        return
    end
    executing = true

    local targetId, payload = curId, {}
    if modeKind == 'npc' then
        local ped = curNpc
        if not ped or not DoesEntityExist(ped) or not NetworkGetEntityIsNetworked(ped) then
            Client.Toast(L('sv.npc_unreachable'), 'error')
            executing = false
            return
        end
        payload.netId = NetworkGetNetworkIdFromEntity(ped)
        if mode.id == 'npcfreeze' then payload.state = not IsEntityPositionFrozen(ped) end
    elseif modeKind == 'vehicle' then
        local veh = curVeh
        if not veh or not DoesEntityExist(veh) then executing = false return end
        if NetworkGetEntityIsNetworked(veh) then payload.netId = NetworkGetNetworkIdFromEntity(veh) end
    end

    local cancelled = false
    if mode.id == 'kill' then
        cancelled = not Client.Ask({ title = mode.label, text = L('eye.confirm_kill', tostring(targetId)), submit = L('ui.yes'), danger = true, fields = {} })
    elseif mode.id == 'kick' then
        local v = Client.Ask({ title = ('%s - #%s'):format(mode.label, tostring(targetId)), submit = mode.label, danger = true, fields = { reasonField() } })
        if v then payload.reason = v.reason else cancelled = true end
    elseif mode.id == 'ban' then
        local opts = {}
        for _, d in ipairs(Config.Ban.Durations) do opts[#opts + 1] = { v = d.value, l = d.label } end
        local v = Client.Ask({ title = ('Ban - #%s'):format(tostring(targetId)), submit = 'Ban', danger = true, fields = {
            { k = 'duration', label = L('ui.duration'), type = 'select', options = opts }, reasonField(180) } })
        if v then payload.duration, payload.reason = v.duration, v.reason else cancelled = true end
    end

    if not cancelled then
        local res = Client.Action(mode.id, targetId, payload)
        Client.Toast(res.msg or L('cl.error'), res.ok and 'success' or 'error')
    end
    executing = false
end

local EYE_BLOCK = { 14, 15, 16, 17, 191, 172, 173, 174, 175, 24, 25, 37, 99, 100, 140, 141, 142, 257, 263, 264 }

RegisterCommand('+bs_adminduty_quick', function()
    if eyeDisabled or not Eye.Enabled then return end
    if held or executing or not State.duty or not State.perms['eye.admin'] or State.menuOpen or Spectate.active then return end
    local selfMode = not (curId or curVeh or curNpc)
    if selfMode then
        modes = buildSelfModes()
        if #modes == 0 then return Client.Toast(L('eye.no_features'), 'error') end
    else
        modes = buildModes()
        if #modes == 0 then return Client.Toast(L('eye.no_target_perm'), 'error') end
    end
    modeKind, modeIndex, held = selfMode and 'self' or (curId and 'player' or (curNpc and 'npc' or 'vehicle')), 1, true
    sendQuick(true)
    local busy = false

    CreateThread(function()
        while held do
            for i = 1, #EYE_BLOCK do DisableControlAction(0, EYE_BLOCK[i], true) end

            if IsDisabledControlJustPressed(0, 14) or IsDisabledControlJustPressed(0, 173) or IsDisabledControlJustPressed(0, 175) then
                modeIndex = modeIndex % #modes + 1
                sendQuick(true)
            elseif IsDisabledControlJustPressed(0, 15) or IsDisabledControlJustPressed(0, 172) or IsDisabledControlJustPressed(0, 174) then
                modeIndex = (modeIndex - 2) % #modes + 1
                sendQuick(true)
            elseif IsDisabledControlJustPressed(0, 24) or IsDisabledControlJustPressed(0, 191) then
                local mode = modes[modeIndex]
                if modeKind == 'self' and mode and mode.id == 'qtp' then
                    held = false
                    sendQuick(false)
                    CreateThread(function() executing = true quickTP(GetPlayerServerId(PlayerId())) executing = false end)
                    break
                elseif modeKind == 'self' then
                    if mode and not busy then
                        busy = true
                        CreateThread(function()
                            Client.ToggleFeature(mode.feature)
                            busy = false
                            if held then sendQuick(true) end
                        end)
                    end
                else
                    if mode then execute(mode) end
                    break
                end
            end

            if modeKind ~= 'self' and ((modeKind == 'vehicle' and not (curVeh and DoesEntityExist(curVeh))) or (modeKind == 'player' and not curId) or (modeKind == 'npc' and not (curNpc and DoesEntityExist(curNpc)))) then
                held = false
                sendQuick(false)
                break
            end
            Wait(0)
        end
    end)
end, false)

RegisterCommand('-bs_adminduty_quick', function()
    if held then held = false sendQuick(false) end
end, false)

if Eye.QuickKey and Eye.QuickKey ~= '' then
    bindKey('+bs_adminduty_quick', L('key.quick'), 'quick')
end

CreateThread(function()
    if not Eye.Enabled then return end
    while true do
        local blocked = eyeDisabled or State.menuOpen or Spectate.active or IsPauseMenuActive() or IsEntityDead(PlayerPedId())
            or executing or (not Eye.PlayersEnabled and not (State.duty and State.perms['eye.admin']))

        if blocked then
            if (curId or curVeh or curNpc) and not executing then release() end
            if not executing then setCrosshair(false, false) end
            Wait(executing and 100 or 500)
        else
            local now = GetGameTimer()
            if not held then
                local pid, ped = scan()
                local veh, npc
                if not pid then veh, npc = scanEntity(wantVehicle(), wantNpc()) end

                if pid then
                    lastSeen = now
                    local sid = GetPlayerServerId(pid)
                    if curVeh or curNpc then curVeh, curNpc = nil, nil hide() end
                    if sid ~= curId then
                        if curId then hide() end
                        curId, eyeData = sid, nil
                        TriggerServerEvent('bs_adminduty:sv:eyeWatch', sid)
                    end
                    curPed, curPid = ped, pid
                elseif veh then
                    lastSeen = now
                    if curId then release() end
                    if curNpc then curNpc = nil hide() end
                    if veh ~= curVeh then hide() end
                    curVeh = veh
                elseif npc then
                    lastSeen = now
                    if curId then release() end
                    if curVeh then curVeh = nil hide() end
                    if npc ~= curNpc then hide() end
                    curNpc = npc
                elseif (curId or curVeh or curNpc) and now - lastSeen > Eye.LostGrace then
                    release()
                end
            end

            if curId then pushPlayer() elseif curVeh then pushVehicle() elseif curNpc then pushNpc() end
            if Eye.Crosshair then setCrosshair(true, (curId or curVeh or curNpc) ~= nil) end
            Wait(Eye.ScanInterval)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == RES then
        SendNUIMessage({ action = 'xhair', on = false })
        hide()
    end
end)

RegisterCommand(Config.Commands.eye, function()
    eyeDisabled = not eyeDisabled
    if eyeDisabled then SetResourceKvp('bs_adminduty_eye_off', '1') else DeleteResourceKvp('bs_adminduty_eye_off') end
    Client.Toast(L(eyeDisabled and 'cl.eye_off' or 'cl.eye_on'), 'info')
end, false)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(250) end
    Wait(1500)
    SendNUIMessage({ action = 'locale', strings = Locale.All() })
    TriggerServerEvent('bs_adminduty:sv:sync')
    local st = Callback.Await('bs_adminduty:getState')
    if st then applyState(st) end
end)
