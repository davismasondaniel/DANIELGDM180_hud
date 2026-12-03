Config = {}

Config.ToggleSeatbeltKey = 'B'
Config.RefreshRate = 100
Config.HUDSettings = '' -- Empty = unbound; /hudsettings remains available
Config.KvpKey = 'danielgdm180_hud:settings:v2'

Config.SpeedUnit = 'mph' -- 'mph' or 'kmh'

-- Optional integrations. Native GTA fuel is used unless LegacyFuel is selected.
Config.FuelProvider = 'native' -- 'native' or 'legacyfuel'
Config.FuelResource = 'LegacyFuel'
Config.MileageEnabled = true
Config.MileageResource = 'jg-vehiclemileage'

Config.SeatbeltEnabled = true
Config.EjectionEnabled = true
Config.EjectionMinSpeed = 20.0 -- m/s
Config.EjectionDeceleration = 10.0 -- m/s lost between samples
Config.EjectionCooldown = 5000
Config.RagdollDuration = 5000

Config.DefaultHudSettings = {
    scale = 0.80,
    bottom = 2,
    left = 91
}
