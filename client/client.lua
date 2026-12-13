local seatbeltOn = false
local wasInVehicle = false
local lastSpeed = 0.0
local uiHiddenByPause = false

local defaultHudSettings = Config.DefaultHudSettings
local currentHudSettings = {}

-- Resolve exports once. Resource dependencies in fxmanifest ensure these are started first.
local LegacyFuel = exports['LegacyFuel']
local VehicleMileage = exports['jg-vehiclemileage']

local mileageUnit
local mileageUnitAbbr = 'mi'
local mileageUnitAttempts = 0
local cachedMileage = 0
local lastMileageFetch = 0
local lastHudPayload = {}

local function clamp(value, minimum, maximum, fallback)
    value = tonumber(value)
    if not value or value ~= value then return fallback end
    return math.max(minimum, math.min(maximum, value))
end

local function normalizeSettings(settings)
    settings = type(settings) == 'table' and settings or {}
    return {
        scale = clamp(settings.scale, 0.5, 1.5, defaultHudSettings.scale),
        bottom = clamp(settings.bottom, 0, 95, defaultHudSettings.bottom),
        left = clamp(settings.left, 5, 95, defaultHudSettings.left)
    }
end

local function sendSettings()
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
end

local function loadHudSettings()
    local saved = GetResourceKvpString(Config.KvpKey)
    local decoded

    if saved then
        local ok, result = pcall(json.decode, saved)
        if ok and type(result) == 'table' then decoded = result end
    end

    currentHudSettings = normalizeSettings(decoded or defaultHudSettings)
    sendSettings()
end

local function notify(kind, description)
    lib.notify({
        title = 'DANIELGDM180 HUD',
        description = description,
        type = kind or 'inform'
    })
end

local function saveHudSettings(settings)
    currentHudSettings = normalizeSettings(settings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    notify('success', 'HUD settings saved.')
end

local function resetHudSettings()
    currentHudSettings = normalizeSettings(defaultHudSettings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    notify('inform', 'HUD settings reset.')
    return currentHudSettings
end

local function setSeatbelt(state, silent)
    if seatbeltOn == state then return end
    seatbeltOn = state

    SendNUIMessage({
        type = 'seatbelt',
        status = state,
        playSound = state and 'buckle' or 'unbuckle'
    })

    if not silent then
        notify(state and 'success' or 'warning', state and 'Seatbelt ON' or 'Seatbelt OFF')
    end
end

local function getMileageUnit()
    if mileageUnit or mileageUnitAttempts >= 5 then return end
    mileageUnitAttempts = mileageUnitAttempts + 1

    local ok, unit = pcall(function()
        return VehicleMileage:getUnit()
    end)

    if ok and type(unit) == 'string' then
        mileageUnit = unit
        mileageUnitAbbr = unit == 'kilometers' and 'km' or 'mi'
    end
end

local function getMileage(now)
    if now - lastMileageFetch < Config.MileageRefreshRate then
        return cachedMileage
    end

    lastMileageFetch = now
    getMileageUnit()

    local ok, value = pcall(function()
        return VehicleMileage:getMileage()
    end)

    if ok and tonumber(value) then
        local mileage = tonumber(value)
        -- The jg-vehiclemileage export returns the configured unit.
        if mileageUnit == 'kilometers' and Config.DisplayMileageUnit == 'mi' then
            mileage = mileage * 0.621371
        elseif mileageUnit ~= 'kilometers' and Config.DisplayMileageUnit == 'km' then
            mileage = mileage / 0.621371
        end
        cachedMileage = math.max(0, math.floor(mileage))
    end

    return cachedMileage
end

local function getFuel(vehicle)
    local ok, fuel = pcall(function()
        return LegacyFuel:GetFuel(vehicle)
    end)

    if ok and tonumber(fuel) then
        return clamp(fuel, 0, 100, 0)
    end

    return 0
end

local function forceRagdoll(ped, duration)
    if not DoesEntityExist(ped) then return end
    SetPedCanRagdoll(ped, true)

    local expires = GetGameTimer() + (duration or 3000)
    CreateThread(function()
        while GetGameTimer() < expires and DoesEntityExist(ped) do
            if not IsPedRagdoll(ped) then
                SetPedToRagdoll(ped, 1000, 1000, 0, false, false, false)
            end
            Wait(100)
        end
    end)
end

RegisterCommand('toggleSeatbelt', function()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end
    setSeatbelt(not seatbeltOn)
end, false)

RegisterKeyMapping('toggleSeatbelt', 'Toggle seatbelt', 'keyboard', Config.ToggleSeatbeltKey)

RegisterCommand('hudsettings', function()
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'openSettings', settings = currentHudSettings })
end, false)

RegisterKeyMapping('hudsettings', 'Open HUD settings', 'keyboard', Config.HUDSettings)

RegisterNUICallback('saveHudSettings', function(data, cb)
    saveHudSettings(data)
    cb({ success = true, settings = currentHudSettings })
end)

RegisterNUICallback('resetHudSettings', function(_, cb)
    cb(resetHudSettings())
end)

RegisterNUICallback('closeUI', function(_, cb)
    SetNuiFocus(false, false)
    cb({ success = true })
end)

RegisterNUICallback('uiReady', function(_, cb)
    loadHudSettings()
    cb({ success = true })
end)

local function pushHud(data)
    local changed = lastHudPayload.display ~= true
    for key, value in pairs(data) do
        if lastHudPayload[key] ~= value then
            changed = true
            break
        end
    end
    if not changed then return end

    data.type = 'hud'
    data.display = true
    SendNUIMessage(data)

    for key, value in pairs(data) do
        if key ~= 'type' then lastHudPayload[key] = value end
    end
end

local function hideHud()
    if lastHudPayload.display ~= false then
        SendNUIMessage({ type = 'hud', display = false })
        lastHudPayload.display = false
    end
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local inVehicle = IsPedInAnyVehicle(ped, false)
        local paused = IsPauseMenuActive()

        if paused then
            if not uiHiddenByPause then
                uiHiddenByPause = true
                SendNUIMessage({ type = 'pause', active = true })
            end
            hideHud()
            Wait(Config.IdleCheckRate)
        else
            if uiHiddenByPause then
                uiHiddenByPause = false
                SendNUIMessage({ type = 'pause', active = false })
            end

            if not inVehicle then
                if wasInVehicle then
                    hideHud()
                    setSeatbelt(false, true)
                    lastSpeed = 0.0
                    lastHudPayload = { display = false }
                    wasInVehicle = false
                end
                Wait(Config.IdleCheckRate)
            else
                local vehicle = GetVehiclePedIsIn(ped, false)
                wasInVehicle = true

                local speedMs = GetEntitySpeed(vehicle)
                local speed = math.floor(speedMs * 2.236936)
                local gear = GetVehicleCurrentGear(vehicle)
                local reverse = false

                if gear == 0 then
                    reverse = GetEntitySpeedVector(vehicle, true).y < -0.5
                end

                local engine = clamp(GetVehicleEngineHealth(vehicle) / 10, 0, 100, 0)
                local rpm = math.floor(clamp(GetVehicleCurrentRpm(vehicle), 0, 1, 0) * 10000)
                local now = GetGameTimer()

                pushHud({
                    speed = speed,
                    fuel = getFuel(vehicle),
                    engine = engine,
                    seatbelt = seatbeltOn,
                    gear = gear,
                    reverse = reverse,
                    rpm = rpm,
                    mileage = getMileage(now),
                    mileageUnit = Config.DisplayMileageUnit
                })

                -- INPUT_VEH_EXIT must be disabled every frame while buckled.
                if seatbeltOn then
                    DisableControlAction(0, 75, true)
                end

                if not seatbeltOn and speedMs < lastSpeed - Config.EjectionDeceleration
                    and lastSpeed > Config.MinimumEjectionSpeed then
                    local coords = GetEntityCoords(ped)
                    local forward = GetEntityForwardVector(vehicle)
                    local ejectSpeed = lastSpeed

                    CreateThread(function()
                        if not DoesEntityExist(ped) then return end
                        TaskLeaveVehicle(ped, vehicle, 16)
                        Wait(200)
                        if not DoesEntityExist(ped) then return end
                        SetEntityCoords(ped, coords.x + forward.x, coords.y + forward.y, coords.z - 0.5, false, false, false, false)
                        SetEntityVelocity(ped, forward.x * ejectSpeed, forward.y * ejectSpeed, 0.0)
                        forceRagdoll(ped, 5000)
                        notify('warning', 'You were ejected from the vehicle!')
                    end)

                    lastSpeed = 0.0
                else
                    lastSpeed = speedMs
                end

                -- Frame loop only while buckled; otherwise use the configured HUD rate.
                Wait(seatbeltOn and 0 or Config.RefreshRate)
            end
        end
    end
end)
