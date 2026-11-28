-- Tuning menu: opens a side panel (NUI) for the target vehicle, every change is applied live.
-- "Apply" keeps and saves the result (Editable.SaveVehicle), "Cancel" reverts to the state when the menu was opened.

local Tune = { veh = 0, snap = nil, open = false }

local PERF = { 11, 12, 13, 15, 16 }
local SKIP = { [11] = true, [12] = true, [13] = true, [15] = true, [16] = true, [17] = true, [18] = true, [19] = true, [20] = true, [21] = true, [22] = true, [23] = true, [24] = true }

local function requestControl(veh)
    local t = GetGameTimer()
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() - t < 1500 do
        NetworkRequestControlOfEntity(veh)
        Wait(0)
    end
end

local function modEntry(veh, slot, withNames)
    local n = GetNumVehicleMods(veh, slot) or 0
    if n <= 0 then return nil end
    local e = { slot = slot, count = n, cur = GetVehicleMod(veh, slot) }
    if withNames then
        e.names = {}
        for i = 0, n - 1 do
            local lbl = GetModTextLabel(veh, slot, i)
            local txt = (lbl and lbl ~= '') and GetLabelText(lbl) or ''
            if txt == 'NULL' then txt = '' end
            e.names[i + 1] = txt
        end
    end
    return e
end

local function readState(veh)
    SetVehicleModKit(veh, 0)
    local model = GetEntityModel(veh)
    local name = GetDisplayNameFromVehicleModel(model)
    local label = name and GetLabelText(name) or nil
    if not label or label == 'NULL' then label = name or '?' end

    local st = { name = label, plate = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+$', ''), perf = {}, cosmetic = {}, wheels = { mods = {} }, paint = {}, extras = {} }

    for _, slot in ipairs(PERF) do
        local e = modEntry(veh, slot, false)
        if e then st.perf[#st.perf + 1] = e end
    end
    for slot = 0, 48 do
        if not SKIP[slot] then
            local e = modEntry(veh, slot, true)
            if e then st.cosmetic[#st.cosmetic + 1] = e end
        end
    end
    local liveryCount = GetVehicleLiveryCount(veh)
    if liveryCount and liveryCount > 0 then
        st.livery = { count = liveryCount, cur = GetVehicleLivery(veh) }
    end

    st.wheels.type = GetVehicleWheelType(veh)
    st.wheels.custom = GetVehicleModVariation(veh, 23) == true
    local bike = IsThisModelABike(model)
    for _, slot in ipairs(bike and { 23, 24 } or { 23 }) do
        local e = modEntry(veh, slot, true)
        if e then st.wheels.mods[#st.wheels.mods + 1] = e end
    end

    local c1, c2 = GetVehicleColours(veh)
    local pearl, wheel = GetVehicleExtraColours(veh)
    st.paint = { c1 = c1, c2 = c2, pearl = pearl, wheel = wheel, tint = GetVehicleWindowTint(veh), plate = GetVehicleNumberPlateTextIndex(veh) }

    local nr, ng, nb = GetVehicleNeonLightsColour(veh)
    local sr, sg, sb = GetVehicleTyreSmokeColor(veh)
    st.extras = {
        turbo = IsToggleModOn(veh, 18) == true,
        xenon = IsToggleModOn(veh, 22) == true,
        smoke = IsToggleModOn(veh, 20) == true,
        xenonColor = GetVehicleHeadlightsColour(veh),
        neon = {
            IsVehicleNeonLightEnabled(veh, 0) == true, IsVehicleNeonLightEnabled(veh, 1) == true,
            IsVehicleNeonLightEnabled(veh, 2) == true, IsVehicleNeonLightEnabled(veh, 3) == true,
        },
        neonColor = { nr, ng, nb },
        smokeColor = { sr, sg, sb },
    }
    return st
end

local function applyState(veh, st)
    SetVehicleModKit(veh, 0)
    SetVehicleWheelType(veh, st.wheels.type)
    for _, group in ipairs({ st.perf, st.cosmetic, st.wheels.mods }) do
        for _, e in ipairs(group) do
            local custom = (e.slot == 23 or e.slot == 24) and st.wheels.custom or false
            SetVehicleMod(veh, e.slot, e.cur, custom)
        end
    end
    if st.livery then SetVehicleLivery(veh, st.livery.cur) end
    ToggleVehicleMod(veh, 18, st.extras.turbo)
    ToggleVehicleMod(veh, 22, st.extras.xenon)
    ToggleVehicleMod(veh, 20, st.extras.smoke)
    SetVehicleHeadlightsColour(veh, st.extras.xenonColor)
    for i = 1, 4 do SetVehicleNeonLightEnabled(veh, i - 1, st.extras.neon[i] == true) end
    SetVehicleNeonLightsColour(veh, st.extras.neonColor[1], st.extras.neonColor[2], st.extras.neonColor[3])
    SetVehicleTyreSmokeColor(veh, st.extras.smokeColor[1], st.extras.smokeColor[2], st.extras.smokeColor[3])
    SetVehicleColours(veh, st.paint.c1, st.paint.c2)
    SetVehicleExtraColours(veh, st.paint.pearl, st.paint.wheel)
    SetVehicleWindowTint(veh, st.paint.tint)
    SetVehicleNumberPlateTextIndex(veh, st.paint.plate)
end

local function maxAll(veh)
    SetVehicleModKit(veh, 0)
    for mod = 0, 49 do
        if mod ~= 23 and mod ~= 24 then
            local n = GetNumVehicleMods(veh, mod)
            if n and n > 0 then SetVehicleMod(veh, mod, n - 1, false) end
        end
    end
    for _, id in ipairs({ 17, 18, 19, 20, 21, 22 }) do ToggleVehicleMod(veh, id, true) end
    SetVehicleWindowTint(veh, 1)
end

local function valid()
    if not Tune.open then return false end
    local veh = Tune.veh
    if veh == 0 or not DoesEntityExist(veh) then return false end
    local c = GetEntityCoords(PlayerPedId())
    return #(c - GetEntityCoords(veh)) < 60.0
end

local function finish()
    Tune.open = false
    Tune.veh, Tune.snap = 0, nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'tuneClose' })
end

local function revert()
    if Tune.snap and Tune.veh ~= 0 and DoesEntityExist(Tune.veh) then
        requestControl(Tune.veh)
        applyState(Tune.veh, Tune.snap)
    end
end

function Client.OpenTuning(veh)
    if Tune.open or not veh or veh == 0 or not DoesEntityExist(veh) then return end
    requestControl(veh)
    if Client.CloseMenu then Client.CloseMenu() end
    Tune.veh = veh
    Tune.snap = readState(veh)
    Tune.open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'tuneOpen', state = Tune.snap })
end

local function int(v, lo, hi)
    v = tonumber(v)
    if not v then return nil end
    v = math.floor(v)
    if v < lo or v > hi then return nil end
    return v
end

local function rgb(v)
    if type(v) ~= 'table' then return nil end
    local r, g, b = int(v[1], 0, 255), int(v[2], 0, 255), int(v[3], 0, 255)
    if not (r and g and b) then return nil end
    return r, g, b
end

RegisterNUICallback('tuneSet', function(data, cb)
    if type(data) ~= 'table' or not valid() then return cb({ ok = false }) end
    local veh, k, v = Tune.veh, data.k, data.v
    requestControl(veh)
    SetVehicleModKit(veh, 0)
    local refresh = false

    if k == 'mod' then
        local slot = int(data.slot, 0, 48)
        if not slot or (slot >= 17 and slot <= 22) then return cb({ ok = false }) end
        local n = GetNumVehicleMods(veh, slot) or 0
        local val = int(v, -1, n - 1)
        if not val then return cb({ ok = false }) end
        local custom = (slot == 23 or slot == 24) and (GetVehicleModVariation(veh, 23) == true) or false
        SetVehicleMod(veh, slot, val, custom)
    elseif k == 'livery' then
        local n = GetVehicleLiveryCount(veh) or 0
        local val = int(v, 0, n - 1)
        if not val then return cb({ ok = false }) end
        SetVehicleLivery(veh, val)
    elseif k == 'wheelType' then
        local val = int(v, 0, 12)
        if not val then return cb({ ok = false }) end
        SetVehicleWheelType(veh, val)
        refresh = true
    elseif k == 'customTires' then
        local on = v == true
        for _, slot in ipairs({ 23, 24 }) do
            if (GetNumVehicleMods(veh, slot) or 0) > 0 then SetVehicleMod(veh, slot, GetVehicleMod(veh, slot), on) end
        end
    elseif k == 'toggle' then
        local id = int(data.id, 18, 22)
        if id ~= 18 and id ~= 20 and id ~= 22 then return cb({ ok = false }) end
        ToggleVehicleMod(veh, id, v == true)
    elseif k == 'color1' or k == 'color2' then
        local val = int(v, 0, 160)
        if not val then return cb({ ok = false }) end
        local c1, c2 = GetVehicleColours(veh)
        if k == 'color1' then c1 = val else c2 = val end
        SetVehicleColours(veh, c1, c2)
    elseif k == 'pearl' or k == 'wheelColor' then
        local val = int(v, 0, 160)
        if not val then return cb({ ok = false }) end
        local pearl, wheel = GetVehicleExtraColours(veh)
        if k == 'pearl' then pearl = val else wheel = val end
        SetVehicleExtraColours(veh, pearl, wheel)
    elseif k == 'tint' then
        local val = int(v, 0, 6)
        if not val then return cb({ ok = false }) end
        SetVehicleWindowTint(veh, val)
    elseif k == 'plate' then
        local val = int(v, 0, 5)
        if not val then return cb({ ok = false }) end
        SetVehicleNumberPlateTextIndex(veh, val)
    elseif k == 'neon' then
        local idx = int(data.idx, 0, 3)
        if not idx then return cb({ ok = false }) end
        SetVehicleNeonLightEnabled(veh, idx, v == true)
    elseif k == 'neonColor' then
        local r, g, b = rgb(v)
        if not r then return cb({ ok = false }) end
        SetVehicleNeonLightsColour(veh, r, g, b)
    elseif k == 'smokeColor' then
        local r, g, b = rgb(v)
        if not r then return cb({ ok = false }) end
        SetVehicleTyreSmokeColor(veh, r, g, b)
    elseif k == 'xenonColor' then
        local val = int(v, -1, 12)
        if not val then return cb({ ok = false }) end
        SetVehicleHeadlightsColour(veh, val)
    elseif k == 'max' then
        maxAll(veh)
        refresh = true
    elseif k == 'reset' then
        applyState(veh, Tune.snap)
        refresh = true
    else
        return cb({ ok = false })
    end

    cb({ ok = true, state = refresh and readState(veh) or nil })
end)

RegisterNUICallback('tuneSave', function(_, cb)
    cb('ok')
    if not valid() then return finish() end
    local veh = Tune.veh
    if NetworkGetEntityIsNetworked(veh) and Client.VehicleProps then
        TriggerServerEvent('bs_adminduty:sv:tuningSave', NetworkGetNetworkIdFromEntity(veh), Client.VehicleProps(veh))
    end
    finish()
end)

RegisterNUICallback('tuneCancel', function(_, cb)
    cb('ok')
    if not Tune.open then return end
    revert()
    finish()
end)

CreateThread(function()
    while true do
        if Tune.open then
            if not valid() or not State.duty then
                revert()
                finish()
            end
            Wait(500)
        else
            Wait(1000)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if Tune.open then SetNuiFocus(false, false) end
end)
