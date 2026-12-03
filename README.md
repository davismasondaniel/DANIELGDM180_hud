# DANIELGDM180_hud 3.0

A modern, lightweight **standalone FiveM vehicle HUD**. Designed for vMenu and freeroam servers. No QBCore, QBox, ESX or ox_lib dependency is required.

## Features

- Modern red-accent automotive dashboard with circular RPM gauge.
- Configurable MPH or KMH speed display.
- Gear display with reverse detection.
- Fuel and engine-health bars.
- Optional jg-vehiclemileage odometer integration.
- Native GTA fuel fallback; LegacyFuel is optional.
- Seatbelt toggle with frame-by-frame vehicle-exit blocking.
- Optional crash ejection with configurable speed, deceleration and cooldown thresholds.
- HUD scale and screen-position settings saved using client KVP.
- Pause-menu-aware display.
- Defensive settings validation and optional integration error handling.
- No framework dependency and no mandatory third-party resource.

## Installation

1. Put the folder in your server resources directory as `DANIELGDM180_hud`.
2. Add this to `server.cfg`:

```cfg
ensure DANIELGDM180_hud
```

3. Restart the resource/server.

The HUD works without any other resource. Optional integrations are described below.

## Optional integrations

### LegacyFuel

Set `Config.FuelProvider = 'legacyfuel'` and configure `Config.FuelResource` if you want to use the LegacyFuel export. If LegacyFuel is stopped or the export fails, the HUD falls back to GTA's native fuel level.

### jg-vehiclemileage

Set `Config.MileageEnabled = true` and make sure the resource named by `Config.MileageResource` is started before or while the HUD is running. If it is not available, the odometer displays `--` and the rest of the HUD continues working.

The mileage adapter expects the resource's `getUnit()` and `getMileage()` exports, matching the vMenu-compatible jg-vehiclemileage integration used by the previous HUD version.

## Configuration

Edit `config.lua`.

| Option | Default | Description |
|---|---|---|
| `SpeedUnit` | `'mph'` | `'mph'` or `'kmh'` |
| `RefreshRate` | `100` | HUD update interval while driving (ms) |
| `IdleRefreshRate` | `500` | Poll interval outside vehicles (ms) |
| `FuelProvider` | `'native'` | `'native'` or `'legacyfuel'` |
| `FuelResource` | `'LegacyFuel'` | Optional LegacyFuel resource name |
| `MileageEnabled` | `true` | Enable optional mileage integration |
| `MileageResource` | `'jg-vehiclemileage'` | Mileage resource name |
| `SeatbeltEnabled` | `true` | Enable seatbelt system |
| `ToggleSeatbeltKey` | `'B'` | Default seatbelt key |
| `EjectionEnabled` | `true` | Enable crash ejection when unbelted |
| `EjectionMinSpeed` | `15.0` | Minimum pre-impact speed (m/s) |
| `EjectionDeceleration` | `12.0` | Speed loss required between samples (m/s) |
| `EjectionCooldown` | `5000` | Ejection cooldown (ms) |
| `RagdollDuration` | `3500` | Ragdoll duration (ms) |
| `SettingsCommand` | `'hudsettings'` | Settings command |
| `SettingsKey` | `''` | Optional key mapping; empty means unbound |
| `KvpKey` | `'danielgdm180_hud:settings:v3'` | Player-local settings key |
| `Debug` | `false` | Print optional integration diagnostics |

## Commands and keybinds

| Command | Default | Description |
|---|---|---|
| `/toggleSeatbelt` | B | Toggle seatbelt while in a vehicle |
| `/hudsettings` | Unbound | Open HUD layout settings |

Players can change keybinds in FiveM's Settings → Key Bindings.

## Compatibility notes

- Framework-independent: intended for standalone/vMenu servers.
- No ESX, QBCore, QBox, ox_lib or database requirement.
- Fuel uses GTA's native fuel level by default.
- Mileage is optional; the HUD remains functional if the mileage resource is missing.
- HUD settings are stored locally with FiveM resource KVP and are not server/database synced.

## Resource structure

```
DANIELGDM180_hud/
├── fxmanifest.lua
├── config.lua
├── client/
│   └── client.lua
└── html/
    ├── ui.html
    └── sounds/
        ├── buckle.ogg
        └── unbuckle.ogg
```

## Credits

Developed by **DANIELGDM180**.
