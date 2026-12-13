fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'DANIELGDM180'
description 'Optimised vehicle HUD with speedometer, RPM, fuel, engine health, odometer and seatbelt system'
version '2.1.0'

ui_page 'html/ui.html'

files {
    'html/ui.html',
    'html/sounds/buckle.ogg',
    'html/sounds/unbuckle.ogg',
    'html/fuel-icon.png',
    'html/engine-icon.png'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/client.lua'
}

dependencies {
    'ox_lib',
    'LegacyFuel',
    'jg-vehiclemileage'
}
