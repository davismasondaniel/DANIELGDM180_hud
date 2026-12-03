local seatbeltOn = false
local uiHiddenByPause = false
local settingsOpen = false
local wasInVehicle = false
local lastSpeed = 0.0
local lastEjectionAt = 0
local lastSent = {}
local currentHudSettings = {}

local mileageUnit
local mileageUnitAbbr = 'mi'
local mileageUnitTriesLeft = 5
local lastMileageFetch = 0
local cachedMileage = nil
local MILEAGE_REFRESH_MS = 1000

local function clamp(value, minValue, maxValue, fallback)
    value = tonumber(value)
    if not value then return fallback end
    return math.max(minValue, math.min(maxValue, value))
end

local function notify(kind, title, description)
    if GetResourceState('ox_lib') == 'started' and lib and lib.notify then
        lib.notify({ title = title or 'DANIELGDM180 HUD', description = description, type = kind or 'inform' })
        return
    end
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(('~r~%s~s~ %s'):format(title or '180 HUD', description or ''))
    EndTextCommandThefeedPostTicker(false, false)
end

local function sanitiseSettings(settings)
    settings = type(settings) == 'table' and settings or {}
    local defaults = Config.DefaultHudSettings
    return {
        scale = clamp(settings.scale, 0.50, 1.50, defaults.scale),
        bottom = clamp(settings.bottom, 0, 95, defaults.bottom),
        left = clamp(settings.left, 5, 95, defaults.left)
    }
end

local function applySettings(settings)
    currentHudSettings = sanitiseSettings(settings)
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
end

local function loadHudSettings()
    local saved = GetResourceKvpString(Config.KvpKey)
    if saved and saved ~= '' then
        local ok, decoded = pcall(json.decode, saved)
        if ok and type(decoded) == 'table' then
            applySettings(decoded)
            return
        end
        print(('[%s] Invalid saved HUD settings; using defaults.'):format(GetCurrentResourceName()))
    end
    applySettings(Config.DefaultHudSettings)
end

local function saveHudSettings(settings)
    currentHudSettings = sanitiseSettings(settings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
    notify('success', 'HUD', 'HUD settings saved!')
    return currentHudSettings
end

local function resetHudSettings()
    currentHudSettings = sanitiseSettings(Config.DefaultHudSettings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
    notify('inform', 'HUD', 'HUD settings reset to default!')
    return currentHudSettings
end

local function getFuel(vehicle)
    if Config.FuelProvider == 'legacyfuel' and GetResourceState(Config.FuelResource) == 'started' then
        local ok, value = pcall(function()
            return exports[Config.FuelResource]:GetFuel(vehicle)
        end)
        if ok and tonumber(value) then return clamp(value, 0, 100, 0) end
    end
    return clamp(GetVehicleFuelLevel(vehicle), 0, 100, 0)
end

local function getMileage(now)
    if not Config.MileageEnabled or GetResourceState(Config.MileageResource) ~= 'started' then
        return nil
    end
    if now - lastMileageFetch < MILEAGE_REFRESH_MS then return cachedMileage end
    lastMileageFetch = now

    local mileageExport = exports[Config.MileageResource]
    if not mileageUnit and mileageUnitTriesLeft > 0 then
        local ok, unit = pcall(function() return mileageExport:getUnit() end)
        if ok and (unit == 'miles' or unit == 'kilometers') then
            mileageUnit = unit
            mileageUnitAbbr = unit == 'kilometers' and 'km' or 'mi'
        else
            mileageUnitTriesLeft = mileageUnitTriesLeft - 1
        end
    end

    local ok, value = pcall(function() return mileageExport:getMileage() end)
    if ok and tonumber(value) then
        local mileage = tonumber(value)
        -- Preserve the vMenu-compatible mileage adapter's kilometre base value.
        if mileageUnit ~= 'kilometers' then mileage = mileage * 0.621371 end
        cachedMileage = math.max(0, math.floor(mileage))
    end
    return cachedMileage
end

local function closeSettings()
    settingsOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'closeSettings' })
end

local function forceRagdoll(ped, durationMs)
    if not DoesEntityExist(ped) then return end
    SetPedCanRagdoll(ped, true)
    local endTime = GetGameTimer() + (durationMs or 5000)
    CreateThread(function()
        while GetGameTimer() < endTime and DoesEntityExist(ped) do
            if not IsPedRagdoll(ped) then
                SetPedToRagdoll(ped, 1000, 1000, 0, false, false, false)
            end
            Wait(50)
        end
    end)
end

local function ejectPlayer(ped, vehicle, speed)
    local now = GetGameTimer()
    if now - lastEjectionAt < Config.EjectionCooldown then return end
    lastEjectionAt = now
    local coords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(vehicle)
    TaskLeaveVehicle(ped, vehicle, 16)
    CreateThread(function()
        Wait(200)
        if not DoesEntityExist(ped) then return end
        SetEntityCoords(ped, coords.x + forward.x, coords.y + forward.y, coords.z - 0.5, false, false, false, false)
        SetEntityVelocity(ped, forward.x * speed, forward.y * speed, 0.0)
        forceRagdoll(ped, Config.RagdollDuration)
    end)
    notify('warning', 'HUD', 'You were ejected from the vehicle!')
end

RegisterCommand('toggleSeatbelt', function()
    local ped = PlayerPedId()
    if not Config.SeatbeltEnabled or not IsPedInAnyVehicle(ped, false) then return end
    seatbeltOn = not seatbeltOn
    SendNUIMessage({ type = 'seatbelt', status = seatbeltOn, playSound = seatbeltOn and 'buckle' or 'unbuckle' })
    notify(seatbeltOn and 'success' or 'warning', 'HUD', seatbeltOn and 'Seatbelt ON' or 'Seatbelt OFF')
end, false)

RegisterKeyMapping('toggleSeatbelt', 'DANIELGDM180 HUD: Toggle seatbelt', 'keyboard', Config.ToggleSeatbeltKey)

RegisterCommand('hudsettings', function()
    if IsPauseMenuActive() then return end
    settingsOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'openSettings', settings = currentHudSettings })
end, false)

if Config.HUDSettings and Config.HUDSettings ~= '' then
    RegisterKeyMapping('hudsettings', 'DANIELGDM180 HUD: Open settings', 'keyboard', Config.HUDSettings)
end

RegisterNUICallback('saveHudSettings', function(data, cb)
    cb({ ok = true, settings = saveHudSettings(data) })
end)
RegisterNUICallback('resetHudSettings', function(_, cb)
    cb({ ok = true, settings = resetHudSettings() })
end)
RegisterNUICallback('closeUI', function(_, cb)
    closeSettings()
    cb({ ok = true })
end)
RegisterNUICallback('uiReady', function(_, cb)
    loadHudSettings()
    cb({ ok = true, settings = currentHudSettings })
end)

CreateThread(function()
    Wait(500)
    loadHudSettings()
end)

CreateThread(function()
    while true do
        Wait(Config.RefreshRate)
        local paused = IsPauseMenuActive()
        if paused then
            if not uiHiddenByPause then
                uiHiddenByPause = true
                SendNUIMessage({ type = 'pause', active = true })
                SendNUIMessage({ type = 'hud', display = false })
                if settingsOpen then closeSettings() end
                lastSent.display = false
            end
            goto continue
        elseif uiHiddenByPause then
            uiHiddenByPause = false
            SendNUIMessage({ type = 'pause', active = false })
        end

        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then
            local vehicle = GetVehiclePedIsIn(ped, false)
            wasInVehicle = true
            local currentSpeed = GetEntitySpeed(vehicle)
            local speed = math.floor(currentSpeed * (Config.SpeedUnit == 'kmh' and 3.6 or 2.236936) + 0.5)
            local fuel = getFuel(vehicle)
            local gear = GetVehicleCurrentGear(vehicle)
            local rpm = math.floor(clamp(GetVehicleCurrentRpm(vehicle) * 100, 0, 100, 0) * 100)
            local enginePercent = clamp(GetVehicleEngineHealth(vehicle) / 10, 0, 100, 0)
            local mileage = getMileage(GetGameTimer())
            local reverse = gear == 0 and GetEntitySpeedVector(vehicle, true).y < -0.5 or false

            local changed = lastSent.display ~= true or speed ~= lastSent.speed or fuel ~= lastSent.fuel
                or enginePercent ~= lastSent.engine or seatbeltOn ~= lastSent.seatbelt
                or gear ~= lastSent.gear or reverse ~= lastSent.reverse or rpm ~= lastSent.rpm
                or mileage ~= lastSent.mileage or mileageUnitAbbr ~= lastSent.mileageUnit
            if changed then
                SendNUIMessage({
                    type = 'hud', display = true, speed = speed,
                    speedUnit = Config.SpeedUnit == 'kmh' and 'KMH' or 'MPH',
                    fuel = fuel, engine = enginePercent, seatbelt = seatbeltOn,
                    gear = gear, reverse = reverse, rpm = rpm,
                    mileage = mileage, mileageUnit = mileageUnitAbbr
                })
                lastSent = {
                    display = true, speed = speed, fuel = fuel, engine = enginePercent,
                    seatbelt = seatbeltOn, gear = gear, reverse = reverse,
                    rpm = rpm, mileage = mileage, mileageUnit = mileageUnitAbbr
                }
            end

            if Config.EjectionEnabled and not seatbeltOn
                and lastSpeed > Config.EjectionMinSpeed
                and (lastSpeed - currentSpeed) > Config.EjectionDeceleration then
                ejectPlayer(ped, vehicle, lastSpeed)
            end
            lastSpeed = currentSpeed
        else
            if wasInVehicle then
                if lastSent.display ~= false then SendNUIMessage({ type = 'hud', display = false }) end
                if seatbeltOn then
                    seatbeltOn = false
                    SendNUIMessage({ type = 'seatbelt', status = false, playSound = 'unbuckle' })
                end
            end
            wasInVehicle = false
            lastSpeed = 0.0
            lastSent.display = false
        end
        ::continue::
    end
end)

-- Disable vehicle exit every frame while buckled; HUD data updates at 10 Hz.
CreateThread(function()
    while true do
        if seatbeltOn and IsPedInAnyVehicle(PlayerPedId(), false) then
            DisableControlAction(0, 75, true)
            Wait(0)
        else
            Wait(200)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then SetNuiFocus(false, false) end
end)
