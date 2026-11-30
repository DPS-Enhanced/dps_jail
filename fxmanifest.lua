fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'dps_jail'
author 'DPS Enhanced. Built on qbx_prison by the Qbox Project.'
description 'Jail for Qbox. The server keeps the sentence: a prisoner cannot shorten it, walk out, or fake an escape. Police hands a prisoner over with one call.'
repository 'https://github.com/DPS-Enhanced/dps_jail'
version '0.1.0'
license 'GPL-3.0-or-later'

-- Scripts written for the Qbox prison keep working: this resource answers to its name and keeps
-- its two calls, JailPlayer and ReleasePlayer.
provide 'qbx_prison'

ox_lib 'locale'

shared_script '@ox_lib/init.lua'

server_scripts {
    'config/server.lua',
    'server/main.lua',
}

client_script 'client/main.lua'

files {
    'locales/*.json',
}

dependencies {
    'ox_lib',
    'qbx_core',
    'ox_inventory',
    'oxmysql',
}
