Config = {}

-- Display
Config.SpeedUnit = 'mph' -- 'mph' or 'kmh'
Config.RefreshRate = 100 -- HUD updates while driving (ms)
Config.IdleRefreshRate = 500 -- polling while not in a vehicle (ms)

-- Integrations are optional. The HUD falls back to GTA's native fuel level.
Config.FuelProvider = 'native' -- 'native' or 'legacyfuel'
Config.FuelResource = 'LegacyFuel'

-- Optional jg-vehiclemileage integration. If unavailable, odometer shows --.
Config.MileageEnabled = true
Config.MileageResource = 'jg-vehiclemileage'

-- Seatbelt and crash ejection
Config.SeatbeltEnabled = true
Config.ToggleSeatbeltKey = 'B'
Config.EjectionEnabled = true
Config.EjectionMinSpeed = 15.0 -- metres per second (~34 mph)
Config.EjectionDeceleration = 12.0 -- metres per second lost between samples
Config.EjectionCooldown = 5000 -- milliseconds
Config.RagdollDuration = 3500 -- milliseconds

-- HUD settings command and persistence
Config.SettingsCommand = 'hudsettings'
Config.SettingsKey = '' -- empty = unbound; players can bind it in FiveM keybind settings
Config.KvpKey = 'danielgdm180_hud:settings:v3'
Config.DefaultHudSettings = {
    scale = 0.90,
    bottom = 4,
    left = 91
}

-- Safe bounds for the in-game settings sliders
Config.SettingsLimits = {
    scaleMin = 0.60,
    scaleMax = 1.40,
    bottomMin = 1,
    bottomMax = 35,
    leftMin = 55,
    leftMax = 97
}

Config.Debug = false
