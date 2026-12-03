# DANIELGDM180_hud 2.1

A standalone FiveM vehicle HUD retaining the original **red/black design**, circular gauge and layout settings while fixing stability and compatibility issues.

## Features

- Circular speedometer/RPM gauge, gear and reverse indicator.
- MPH or KMH display.
- Native GTA fuel by default; optional LegacyFuel integration.
- Optional jg-vehiclemileage odometer.
- Seatbelt toggle and reliable frame-by-frame vehicle-exit blocking.
- Optional crash ejection with configurable thresholds and cooldown.
- Saved HUD position/scale with validation and a namespaced KVP key.
- Pause-menu-aware HUD and settings.
- Works without QBCore, QBox, ESX or ox_lib.

## Installation

1. Place this folder in your server resources as \`DANIELGDM180_hud\`.
2. Add \`ensure DANIELGDM180_hud\` to server.cfg.
3. Restart the resource/server.

No framework or third-party resource is required for the core HUD.

## Optional integrations

- **LegacyFuel:** set \`Config.FuelProvider = 'legacyfuel'\`. If the resource is stopped or its export errors, native GTA fuel is used.
- **jg-vehiclemileage:** set \`Config.MileageEnabled = true\` and start the configured resource. If it is absent, the odometer displays no value and the HUD continues normally.
- **ox_lib:** if started, notifications use ox_lib; otherwise native GTA feed notifications are used.

## Configuration

See \`config.lua\`:
- \`SpeedUnit\`: \`'mph'\` or \`'kmh'\`.
- \`RefreshRate\`: HUD update interval in milliseconds.
- \`FuelProvider\` / \`FuelResource\`: optional fuel provider.
- \`MileageEnabled\` / \`MileageResource\`: optional mileage provider.
- \`ToggleSeatbeltKey\`: default seatbelt key (B).
- \`HUDSettings\`: optional keybind for the settings command.
- \`KvpKey\`: per-player settings namespace.
- \`EjectionEnabled\`, \`EjectionMinSpeed\`, \`EjectionDeceleration\`, \`EjectionCooldown\`, \`RagdollDuration\`: crash behaviour.
- \`DefaultHudSettings\`: scale and screen position.

## Commands

- \`/toggleSeatbelt\` — toggle seatbelt while in a vehicle.
- \`/hudsettings\` — open the settings menu.

Players can rebind registered commands in FiveM key bindings.

## Notes

This is a standalone/vMenu-friendly resource. No framework, database, ox_lib, LegacyFuel or mileage resource is mandatory. Mileage conversion follows the vMenu-compatible jg-vehiclemileage export contract used by the previous version; verify the selected mileage fork's export behaviour on your server.

Developed by **DANIELGDM180**.
