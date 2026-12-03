fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'DANIELGDM180'
description 'Modern standalone vehicle HUD with speedometer, RPM, fuel, engine health, mileage and seatbelt system'
version '3.0.0'

ui_page 'html/ui.html'

files {
    'html/ui.html',
    'html/sounds/buckle.ogg',
    'html/sounds/unbuckle.ogg'
}

client_scripts {
    'config.lua',
    'client/client.lua'
}

-- Enable NUI callback strict mode on FiveM Legacy as well as Enhanced.
nui_callback_strict_mode 'true'
