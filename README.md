# zyra_fuel

Recurso de combustible para servidores FiveM con framework QBCore. Según `fxmanifest.lua`, la descripción es **"Legacy Fuel"**, versión **1.3** y autor **"Zyra Store"**. El origen del código (fork o upstream) y su licencia no están verificados.

## Características

- Nivel de combustible por vehículo guardado en un decorator (`_FUEL_LEVEL`) y consumo según RPM y clase del vehículo (`Config.FuelUsage`, `Config.Classes`).
- Repostaje en surtidores de los modelos listados en `Config.PumpModels`, con coste calculado por litro y multiplicador (`Config.CostMultiplier`).
- Compra de bidones (`Config.JerryCanCost`) y recarga de bidón.
- HUD de combustible opcional (`Config.EnableHUD`) y blips de gasolineras (`Config.ShowAllGasStations`, `Config.ShowNearestGasStationOnly`).
- Panel de administración en NUI con mapa Leaflet para crear, editar, eliminar y teletransportarse a gasolineras. Las gasolineras creadas se guardan en `gas_stations.json`.

## Dependencias

Según el código:

- **qb-core**: `exports['qb-core']:GetCoreObject()`, callbacks, comandos y `HasPermission(src, "admin")`.
- **zyra_notify**: `CreateHelp`, `RemoveHelp` y `ShowNotification` (exports) en `source/fuel_client.lua`.
- **zyra_garages** (evento de red `zyra_garages:server:UpdateMods`): se dispara al repostar y al guardar cambios de vehículo. El evento no está definido en el recurso `zyra_garage` incluido en esta carpeta; ver Estado.
- Recursos de interfaz cargados desde Internet: jQuery (code.jquery.com), kit de Font Awesome y Google Fonts. Leaflet se sirve localmente desde `ui/`.

No usa `ox_lib` ni `oxmysql`. No se han encontrado archivos SQL.

## Requisitos

- Servidor FiveM con `fx_version 'bodacious'` y `game 'gta5'`.
- QBCore (`qb-core`) instalado y arrancado antes que este recurso.
- `zyra_notify` instalado si se mantienen las notificaciones de este recurso.

## Instalación

1. Copia la carpeta `zyra_fuel` en tu directorio de recursos.
2. Asegúrate de que `qb-core` y `zyra_notify` se inician antes que `zyra_fuel`.
3. Añade a `server.cfg`:

```
ensure zyra_fuel
```

La instalación no se ha probado en un servidor FiveM.

## Configuración

- `config.lua`: precios (`JerryCanCost`, `RefillCost`, `CostMultiplier`), teclas desactivadas durante el repostaje (`DisableKeys`), modelos de surtidor (`PumpModels`), lista negra de vehículos (`Blacklist`), multiplicadores por clase (`Classes`), consumo (`FuelUsage`), textos (`Strings`) y lista fija de gasolineras (`GasStations`).
- `gas_stations.json`: estaciones creadas desde el panel de administración. El servidor lo lee con `LoadResourceFile` y lo escribe con `SaveResourceFile`. Se puede editar a mano con el servidor parado.

## Uso

Comandos (restringidos a usuarios con permiso `admin` en QBCore):

- `/creargasolinera`
- `/gasolineras`
- `/adminfuel`

Los tres abren el panel de administración de gasolineras.

Exports en `functions/functions_client.lua`:

- `GetFuel(vehicle)`
- `SetFuel(vehicle, fuel)`

## Estructura

```
zyra_fuel/
├── config.lua                 Configuración compartida (cliente y servidor)
├── fxmanifest.lua
├── gas_stations.json          Estaciones creadas desde el panel
├── functions/functions_client.lua   GetFuel / SetFuel
├── source/fuel_client.lua     Lógica de repostaje, HUD, blips y panel (cliente)
├── source/fuel_server.lua     Callbacks, compra de bidones y guardado de estaciones
└── ui/                        Panel NUI (index.html, app.js, style.css) y Leaflet
```

## Estado

- **Pendiente de revisar**: la estación `maritn` de `gas_stations.json` (id `station_1788783738_363`) tiene ese nombre tal como aparece en el archivo. No se ha modificado.
- El evento `zyra_garages:server:UpdateMods` que usa este recurso no está definido en `zyra_garage` (búsqueda en el código de esa carpeta). Si no existe en tu servidor, la actualización de modificaciones no se realizará.
- `config.lua` contiene la coordenada `vector3(176.631, -1562.025, 29.263)` dos veces en `Config.GasStations`.
- No verificado: origen del código (upstream), licencia y compatibilidad con versiones actuales de QBCore.
- No verificado: ejecución en FiveM. La instalación y el funcionamiento no se han probado.

## Licencia

El propietario (Zyra Store) todavía no ha definido la licencia de este recurso.
