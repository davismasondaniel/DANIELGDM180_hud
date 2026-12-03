local RESOURCE = GetCurrentResourceName()

local seatbeltOn = false
local settingsOpen = false
local paused = false
local wasInVehicle = false
local lastSpeed = 0.0
local lastEjectionAt = 0
local lastMileageFetch = 0
local cachedMileage = nil
local mileageUnit = 'mi'
local mileageUnitLoaded = false
local lastSent = {}
local currentHudSettings = {}

local function debugPrint(message)
    if Config.Debug then
        print(('[%s] %s'):format(RESOURCE, tostring(message)))
    end
end

local function clamp(value, minValue, maxValue)
    value = tonumber(value)
    if not value then return nil end
    return math.max(minValue, math.min(maxValue, value))
end

local function notify(message, kind)
    if lib and lib.notify then
        lib.notify({
            title = 'DANIELGDM180 HUD',
            description = message,
            type = kind or 'inform'
        })
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(('~r~180 HUD~s~ %s'):format(message))
    EndTextCommandThefeedPostTicker(false, false)
end

local function sanitiseSettings(settings)
    settings = type(settings) == 'table' and settings or {}
    local limits = Config.SettingsLimits
    local defaults = Config.DefaultHudSettings

    return {
        scale = clamp(settings.scale, limits.scaleMin, limits.scaleMax) or defaults.scale,
        bottom = clamp(settings.bottom, limits.bottomMin, limits.bottomMax) or defaults.bottom,
        left = clamp(settings.left, limits.leftMin, limits.leftMax) or defaults.left
    }
end

local function applySettings(settings)
    currentHudSettings = sanitiseSettings(settings)
    SendNUIMessage({
        type = 'applySettings',
        settings = currentHudSettings
    })
end

local function loadSettings()
    local saved = GetResourceKvpString(Config.KvpKey)
    if saved and saved ~= '' then
        local ok, decoded = pcall(json.decode, saved)
        if ok and type(decoded) == 'table' then
            applySettings(decoded)
            return
        end
        debugPrint('Saved settings were invalid; restoring defaults.')
    end

    applySettings(Config.DefaultHudSettings)
end

local function saveSettings(settings)
    currentHudSettings = sanitiseSettings(settings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
    notify('HUD layout saved.', 'success')
end

local function resetSettings()
    currentHudSettings = sanitiseSettings(Config.DefaultHudSettings)
    SetResourceKvp(Config.KvpKey, json.encode(currentHudSettings))
    SendNUIMessage({ type = 'applySettings', settings = currentHudSettings })
    notify('HUD layout reset.', 'inform')
    return currentHudSettings
end

local function closeSettings()
    if not settingsOpen then
        SetNuiFocus(false, false)
        return
    end

    settingsOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'closeSettings' })
end

local function openSettings()
    if paused then return end
    settingsOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        type = 'openSettings',
        settings = currentHudSettings
    })
end

local function getFuel(vehicle)
    if Config.FuelProvider == 'legacyfuel'
        and GetResourceState(Config.FuelResource) == 'started' then
        local ok, value = pcall(function()
            return exports[Config.FuelResource]:GetFuel(vehicle)
        end)
        if ok and tonumber(value) then
            return clamp(value, 0, 100) or 0
        end
        debugPrint('LegacyFuel export failed; using native fuel level.')
    end

    return clamp(GetVehicleFuelLevel(vehicle), 0, 100) or 0
end

local function getMileage()
    if not Config.MileageEnabled or GetResourceState(Config.MileageResource) ~= 'started' then
        return nil, mileageUnit
    end

    local now = GetGameTimer()
    if now - lastMileageFetch >= 1000 then
        lastMileageFetch = now

        local mileageExport = exports[Config.MileageResource]
        if not mileageUnitLoaded then
            local ok, unit = pcall(function()
                return mileageExport:getUnit()
            end)
            if ok and (unit == 'miles' or unit == 'kilometers') then
                mileageUnit = unit == 'kilometers' and 'km' or 'mi'
                mileageUnitLoaded = true
            end
        end

        local ok, value = pcall(function()
            return mileageExport:getMileage()
        end)

        if ok and tonumber(value) then
            local mileage = tonumber(value)
            if mileageUnit == 'mi' then
                mileage = mileage * 0.621371
            end
            cachedMileage = math.max(0, math.floor(mileage))
        else
            debugPrint('Mileage export unavailable or returned invalid data.')
        end
    end

    return cachedMileage, mileageUnit
end

local function sendHud(data)
    local changed = false
    for key, value in pairs(data) do
        if lastSent[key] ~= value then
            changed = true
            break
        end
    end

    if changed then
        data.type = 'hud'
        SendNUIMessage(data)
        for key, value in pairs(data) do
            if key ~= 'type' then lastSent[key] = value end
        end
    end
end

local function setSeatbelt(state, playSound)
    if not Config.SeatbeltEnabled then state = false end
    if seatbeltOn == state then return end

    seatbeltOn = state
    SendNUIMessage({
        type = 'seatbelt',
        status = seatbeltOn,
        playSound = playSound and (seatbeltOn and 'buckle' or 'unbuckle') or nil
    })

    if seatbeltOn then
        notify('Seatbelt fastened.', 'success')
    else
        notify('Seatbelt unfastened.', 'warning')
    end
end

local function ejectPlayer(ped, vehicle, speed)
    local now = GetGameTimer()
    if now - lastEjectionAt < Config.EjectionCooldown then return end
    lastEjectionAt = now

    local forward = GetEntityForwardVector(vehicle)
    local coords = GetEntityCoords(ped)

    setSeatbelt(false, true)
    TaskLeaveVehicle(ped, vehicle, 4160)

    CreateThread(function()
        Wait(150)
        if DoesEntityExist(ped) then
            SetEntityCoords(
                ped,
                coords.x + forward.x * 1.5,
                coords.y + forward.y * 1.5,
                coords.z - 0.25,
                false, false, false, false
            )
            SetEntityVelocity(ped, forward.x * speed, forward.y * speed, 1.0)
            SetPedCanRagdoll(ped, true)
            SetPedToRagdoll(ped, Config.RagdollDuration, Config.RagdollDuration, 0, false, false, false)
        end
    end)

    notify('You were thrown from the vehicle!', 'error')
end

RegisterCommand('toggleSeatbelt', function()
    if not Config.SeatbeltEnabled then return end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        setSeatbelt(not seatbeltOn, true)
    end
end, false)

RegisterKeyMapping('toggleSeatbelt', 'DANIELGDM180 HUD: Toggle seatbelt', 'keyboard', Config.ToggleSeatbeltKey)

RegisterCommand(Config.SettingsCommand, function()
    if settingsOpen then
        closeSettings()
    else
        openSettings()
    end
end, false)

if Config.SettingsKey and Config.SettingsKey ~= '' then
    RegisterKeyMapping(Config.SettingsCommand, 'DANIELGDM180 HUD: Open settings', 'keyboard', Config.SettingsKey)
end

RegisterNUICallback('saveHudSettings', function(data, cb)
    saveSettings(data)
    cb({ ok = true, settings = currentHudSettings })
end)

RegisterNUICallback('resetHudSettings', function(_, cb)
    local settings = resetSettings()
    cb({ ok = true, settings = settings })
end)

RegisterNUICallback('closeUI', function(_, cb)
    closeSettings()
    cb({ ok = true })
end)

RegisterNUICallback('uiReady', function(_, cb)
    loadSettings()
    cb({ ok = true })
end)

CreateThread(function()
    while true do
        local waitTime = Config.IdleRefreshRate
        local ped = PlayerPedId()
        local inVehicle = IsPedInAnyVehicle(ped, false)
        local pauseActive = IsPauseMenuActive()

        if pauseActive ~= paused then
            paused = pauseActive
            SendNUIMessage({ type = 'pause', active = paused })
            if paused and settingsOpen then closeSettings() end
        end

        if inVehicle and not paused then
            waitTime = Config.RefreshRate
            local vehicle = GetVehiclePedIsIn(ped, false)
            local speedMs = GetEntitySpeed(vehicle)
            local speed = speedMs * (Config.SpeedUnit == 'kmh' and 3.6 or 2.236936)
            local gear = GetVehicleCurrentGear(vehicle)
            local localVelocity = GetEntitySpeedVector(vehicle, true)
            local reverse = gear == 0 and localVelocity.y < -0.5
            local engine = clamp(GetVehicleEngineHealth(vehicle) / 10, 0, 100) or 0
            local rpm = clamp(GetVehicleCurrentRpm(vehicle) * 100, 0, 100) or 0
            local mileage, mileageUnitValue = getMileage()

            sendHud({
                display = true,
                speed = math.floor(speed + 0.5),
                speedUnit = Config.SpeedUnit == 'kmh' and 'KMH' or 'MPH',
                fuel = math.floor(getFuel(vehicle) + 0.5),
                engine = math.floor(engine + 0.5),
                gear = gear,
                reverse = reverse,
                rpm = math.floor(rpm + 0.5),
                mileage = mileage,
                mileageUnit = mileageUnitValue
            })

            if Config.EjectionEnabled and not seatbeltOn
                and lastSpeed >= Config.EjectionMinSpeed
                and (lastSpeed - speedMs) >= Config.EjectionDeceleration then
                ejectPlayer(ped, vehicle, lastSpeed)
            end

            lastSpeed = speedMs
            wasInVehicle = true
        else
            if wasInVehicle then
                sendHud({ display = false })
                if seatbeltOn then setSeatbelt(false, true) end
                wasInVehicle = false
            end
            lastSpeed = 0.0
        end

        Wait(waitTime)
    end
end)

-- Control 75 must be disabled every frame while buckled. Keeping this separate
-- from the slower HUD update loop prevents the exit control leaking through.
CreateThread(function()
    while true do
        if seatbeltOn and IsPedInAnyVehicle(PlayerPedId(), false) then
            DisableControlAction(0, 75, true)
            Wait(0)
        else
            Wait(250)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= RESOURCE then return end
    SetNuiFocus(false, false)
end)

CreateThread(function()
    Wait(500)
    loadSettings()
    SendNUIMessage({ type = 'pause', active = IsPauseMenuActive() })
end)
