fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'bs_adminduty'
author 'Brevix Scripts'
description 'BS Admin Duty - standalone admin duty system with permission manager, Target Eye, nametag and logging'
version '2.0.0'

shared_scripts {
    'shared/config.lua',
    'editable/locale.lua',
    'editable/custom.lua',
}

client_scripts {
    'client/main.lua',
    'client/tuning.lua',
}

server_scripts {
    'server/config.lua',
    'server/database.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/img/*.png',
}
