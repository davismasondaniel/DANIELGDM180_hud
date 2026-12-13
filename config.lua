Config = {}

-- Seatbelt and HUD key mappings
Config.ToggleSeatbeltKey = 'B'
Config.HUDSettings = ''

-- HUD updates while driving. Seatbelt control blocking remains frame-accurate.
Config.RefreshRate = 100
-- Idle vehicle detection is deliberately infrequent to avoid a permanent busy loop.
Config.IdleCheckRate = 1000
Config.MileageRefreshRate = 1000

-- jg-vehiclemileage source unit is read from its getUnit() export.
-- Choose the unit displayed by this HUD: 'mi' or 'km'.
Config.DisplayMileageUnit = 'mi'

-- Use a unique resource-specific KVP key. Existing placeholder keys are unsafe.
Config.KvpKey = 'DANIELGDM180_hud:settings:v2'

Config.DefaultHudSettings = {
    scale = 0.80,
    bottom = 2,
    left = 91
}

-- Ejection tuning (metres/second).
Config.EjectionDeceleration = 10.0
Config.MinimumEjectionSpeed = 20.0
