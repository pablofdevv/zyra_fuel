QBCore = exports['qb-core']:GetCoreObject()

-- Load custom gas stations from JSON
local function GetSavedGasStations()
    local file = LoadResourceFile(GetCurrentResourceName(), "gas_stations.json")
    if file and file ~= "" then
        local status, result = pcall(json.decode, file)
        if status and result then
            return result
        end
    end
    return {}
end

local function SaveCustomGasStations(stations)
    SaveResourceFile(GetCurrentResourceName(), "gas_stations.json", json.encode(stations, {indent = true}), -1)
end

QBCore.Functions.CreateCallback("zyra_fuel:server:hasMoney", function(source, cb, price, payType)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb(false) end

    payType = payType or 'cash'

    if payType == 'cash' then
        if Player.Functions.GetMoney('cash') >= price then
            Player.Functions.RemoveMoney('cash', price, "fuel-purchase")
            cb(true)
        else
            cb(false)
        end
    elseif payType == 'bank' then
        if Player.Functions.GetMoney('bank') >= price then
            Player.Functions.RemoveMoney('bank', price, "fuel-purchase")
            cb(true)
        else
            cb(false)
        end
    else
        if Player.Functions.GetMoney('cash') >= price then
            Player.Functions.RemoveMoney('cash', price, "fuel-purchase")
            cb(true)
        elseif Player.Functions.GetMoney('bank') >= price then
            Player.Functions.RemoveMoney('bank', price, "fuel-purchase")
            cb(true)
        else
            cb(false)
        end
    end
end)

-- Return ONLY custom admin-created gas stations for the admin management panel
QBCore.Functions.CreateCallback("zyra_fuel:server:getAllStations", function(source, cb)
    local custom = GetSavedGasStations()
    for _, st in ipairs(custom) do
        st.id = st.id or ("station_" .. math.random(1000, 9999))
        st.name = st.name or "Gasolinera Personalizada"
        st.coords = st.coords or { x = 0, y = 0, z = 0 }
        st.priceMultiplier = st.priceMultiplier or 1.0
        st.blipSprite = st.blipSprite or 361
        st.blipColor = st.blipColor or 1
        st.blipScale = st.blipScale or 0.7
    end
    cb(custom)
end)

RegisterNetEvent("zyra_fuel:server:buyJerryCan", function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local itemCheck = Player.Functions.AddItem("weapon_petrolcan", 1)
    if itemCheck then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items["weapon_petrolcan"], "add")
    end
end)

RegisterNetEvent("zyra_fuel:server:saveStation", function(stationData)
    local src = source
    if not QBCore.Functions.HasPermission(src, "admin") then return end
    if not stationData or not stationData.id then return end

    local custom = GetSavedGasStations()
    local found = false

    for i = 1, #custom do
        if tostring(custom[i].id) == tostring(stationData.id) then
            custom[i] = stationData
            found = true
            break
        end
    end

    if not found then
        table.insert(custom, stationData)
    end

    SaveCustomGasStations(custom)
    TriggerClientEvent("zyra_fuel:client:syncStations", -1, custom)
    TriggerClientEvent("zyra_notify:client:ShowNotification", src, "Gasolinera guardada correctamente", "success", 4000)
end)

RegisterNetEvent("zyra_fuel:server:deleteStation", function(stationId)
    local src = source
    if not QBCore.Functions.HasPermission(src, "admin") then return end
    if not stationId then return end

    local custom = GetSavedGasStations()
    local newCustom = {}

    for i = 1, #custom do
        if tostring(custom[i].id) ~= tostring(stationId) then
            table.insert(newCustom, custom[i])
        end
    end

    SaveCustomGasStations(newCustom)
    TriggerClientEvent("zyra_fuel:client:syncStations", -1, newCustom)
    TriggerClientEvent("zyra_notify:client:ShowNotification", src, "Gasolinera eliminada", "warning", 4000)
end)

QBCore.Functions.CreateCallback("zyra_fuel:server:addStationAtPos", function(source, cb)
    local src = source
    if not QBCore.Functions.HasPermission(src, "admin") then return cb(nil) end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local custom = GetSavedGasStations()

    local newId = "station_" .. os.time() .. "_" .. math.random(100, 999)
    local newStation = {
        id = newId,
        name = "Nueva Gasolinera #" .. (#custom + 1),
        coords = {
            x = math.floor(coords.x * 1000) / 1000,
            y = math.floor(coords.y * 1000) / 1000,
            z = math.floor(coords.z * 1000) / 1000
        },
        priceMultiplier = 1.0,
        blipSprite = 361,
        blipColor = 1,
        blipScale = 0.7
    }

    table.insert(custom, newStation)
    SaveCustomGasStations(custom)
    TriggerClientEvent("zyra_fuel:client:syncStations", -1, custom)
    TriggerClientEvent("zyra_notify:client:ShowNotification", src, "¡Nueva gasolinera creada en tu posición!", "success", 5000)
    cb(newStation)
end)

-- Admin Commands
local function OpenAdminMenu(src)
    if QBCore.Functions.HasPermission(src, "admin") then
        TriggerClientEvent("zyra_fuel:client:openAdminMenu", src)
    else
        TriggerClientEvent("zyra_notify:client:ShowNotification", src, "No tienes permisos de administrador", "error", 5000)
    end
end

QBCore.Commands.Add("creargasolinera", "Abrir panel de administración de gasolineras (Admin)", {}, false, function(source, args)
    OpenAdminMenu(source)
end, "admin")

QBCore.Commands.Add("gasolineras", "Abrir panel de administración de gasolineras (Admin)", {}, false, function(source, args)
    OpenAdminMenu(source)
end, "admin")

QBCore.Commands.Add("adminfuel", "Abrir panel de administración de gasolineras (Admin)", {}, false, function(source, args)
    OpenAdminMenu(source)
end, "admin")
