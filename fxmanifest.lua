fx_version 'bodacious'
game 'gta5'

author 'Zyra Store'
description 'Legacy Fuel'
version '1.3'

ui_page "ui/index.html"

files {
	"ui/*",
	"ui/**/*",
}



client_scripts {
	'config.lua',
	'functions/functions_client.lua',
	'source/fuel_client.lua'
}

server_scripts {
	'config.lua',
	'source/fuel_server.lua'
}

exports {
	'GetFuel',
	'SetFuel'
}
