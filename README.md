# DANIELGDM180_hud 2.1.0

A lightweight red-and-black FiveM vehicle HUD featuring a speedometer, RPM gauge, gear indicator, fuel and engine condition bars, odometer, configurable positioning, and a seatbelt/ejection system.

## Highlights

- Adaptive client loop: checks vehicle state infrequently while on foot and updates the HUD only while driving.
- No redundant NUI messages: unchanged HUD values are not resent.
- Frame-accurate seatbelt exit blocking, without forcing the entire HUD to run at frame rate when unbuckled.
- Defensive handling for saved settings and external fuel/mileage exports.
- Validated HUD settings with safe defaults and a resource-specific KVP key.
- Odometer refresh is independently throttled.
- Ejection work runs separately so its short vehicle-exit delay does not stall HUD updates.
- Uses FiveM's `RegisterNUICallback` API.

## Dependencies

Start these resources before the HUD:

- [ox_lib](https://github.com/overextended/ox_lib)
- [LegacyFuel](https://github.com/davismasondaniel/LegacyFuel)
- [jg-vehiclemileage](https://github.com/jgscripts/jg-vehiclemileage) or your compatible vMenu fork

## Installation

1. Place this folder in your server resources as `DANIELGDM180_hud`.
2. Ensure the dependencies are installed and started first.
3. Add to `server.cfg`:

```cfg
ensure ox_lib
ensure LegacyFuel
ensure jg-vehiclemileage
ensure DANIELGDM180_hud
```

4. Restart the resource/server.

## Configuration

| Setting | Default | Purpose |
|---|---:|---|
| `ToggleSeatbeltKey` | `B` | Seatbelt toggle key |
| `HUDSettings` | unbound | HUD settings menu key |
| `RefreshRate` | `100 ms` | HUD update interval while driving |
| `IdleCheckRate` | `1000 ms` | Vehicle detection interval while on foot |
| `MileageRefreshRate` | `1000 ms` | Odometer export interval |
| `DisplayMileageUnit` | `mi` | Odometer unit: `mi` or `km` |
| `KvpKey` | resource-specific | Per-player HUD settings storage |
| `DefaultHudSettings` | scale 0.80, bottom 2, left 91 | First-run/reset position |
| `EjectionDeceleration` | `10.0 m/s` | Required sudden speed drop |
| `MinimumEjectionSpeed` | `20.0 m/s` | Minimum speed before ejection can occur |

## Commands

| Command | Default | Description |
|---|---|---|
| `toggleSeatbelt` | B | Toggle seatbelt while in a vehicle |
| `hudsettings` | Unbound | Open HUD position/scale settings |

Both commands use FiveM key mappings and can be rebound in the game settings.

## Notes

- Speed is displayed in MPH.
- The odometer reads the mileage value and unit from the configured jg-vehiclemileage export, then converts to the HUD's configured display unit.
- The HUD requires the named dependency resources to be started. If you use a fork with different export names, adapt the mileage/fuel adapter functions in `client/client.lua`.
- The resource does not add framework dependencies such as ESX, QBCore, or Qbox.

## File structure

```
DANIELGDM180_hud/
├── fxmanifest.lua
├── config.lua
├── client/
│   └── client.lua
└── html/
    ├── ui.html
    ├── fuel-icon.png
    ├── engine-icon.png
    └── sounds/
        ├── buckle.ogg
        └── unbuckle.ogg
```

Developed by **DANIELGDM180**.
