QBCore = exports['qb-core']:GetCoreObject()

local isNearPump = false
local isFueling = false
local currentFuel = 0.0
local currentCash = 1000
local currentV
local fuelSynced = false
local lastFinalCost = 0
local lastAmount = 0
local NUI = false

local currentHelpId = nil
local currentHelpKey = nil
local customStationsList = {}
local customBlips = {}

local function ShowHelp(key, text)
	if not currentHelpId or currentHelpKey ~= key then
		if currentHelpId then
			exports["zyra_notify"]:RemoveHelp(currentHelpId)
			currentHelpId = nil
		end
		currentHelpId = exports["zyra_notify"]:CreateHelp(key, text)
		currentHelpKey = key
	end
end

local function HideHelp()
	if currentHelpId then
		exports["zyra_notify"]:RemoveHelp(currentHelpId)
		currentHelpId = nil
		currentHelpKey = nil
	end
end

local function ClearAllGhostHelp()
	if currentHelpId then
		exports["zyra_notify"]:RemoveHelp(currentHelpId)
		currentHelpId = nil
		currentHelpKey = nil
	end
	for i = 1, 100 do
		exports["zyra_notify"]:RemoveHelp(i)
	end
end

local function ClearCustomBlips()
	for _, blip in ipairs(customBlips) do
		if DoesBlipExist(blip) then
			RemoveBlip(blip)
		end
	end
	customBlips = {}
end

local function RefreshCustomStations(stations)
	ClearCustomBlips()
	customStationsList = stations or {}

	for _, st in ipairs(customStationsList) do
		if st.coords then
			local coords = vector3(st.coords.x, st.coords.y, st.coords.z)
			local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
			SetBlipSprite(blip, st.blipSprite or 361)
			SetBlipScale(blip, st.blipScale or 0.7)
			SetBlipColour(blip, st.blipColor or 1)
			SetBlipDisplay(blip, 4)
			SetBlipAsShortRange(blip, true)

			BeginTextCommandSetBlipName("STRING")
			AddTextComponentString(st.name or "Gasolinera")
			EndTextCommandSetBlipName(blip)

			table.insert(customBlips, blip)
		end
	end
end

RegisterNetEvent("zyra_fuel:client:syncStations", function(stations)
	RefreshCustomStations(stations)
end)

RegisterNetEvent("zyra_fuel:client:openAdminMenu", function()
	HideHelp()
	QBCore.Functions.TriggerCallback('zyra_fuel:server:getAllStations', function(stations)
		RefreshCustomStations(stations)
		SetNuiFocus(true, true)
		SendNUIMessage({
			action = 'onAdminPanel',
			stations = stations
		})
	end)
end)

-- Admin NUI Callbacks
RegisterNUICallback("adminAddStationAtPos", function(data, cb)
	QBCore.Functions.TriggerCallback('zyra_fuel:server:addStationAtPos', function(newStation)
		cb(newStation)
	end)
end)

RegisterNUICallback("adminGetMyCoords", function(data, cb)
	local ped = PlayerPedId()
	local coords = GetEntityCoords(ped)
	cb({ x = coords.x, y = coords.y, z = coords.z })
end)

RegisterNUICallback("adminSaveStation", function(data, cb)
	TriggerServerEvent("zyra_fuel:server:saveStation", data)
	cb('ok')
end)

RegisterNUICallback("adminDeleteStation", function(data, cb)
	if data and data.id then
		TriggerServerEvent("zyra_fuel:server:deleteStation", data.id)
	end
	cb('ok')
end)

RegisterNUICallback("adminTpStation", function(data, cb)
	if data and data.coords then
		local ped = PlayerPedId()
		SetEntityCoords(ped, data.coords.x + 0.0, data.coords.y + 0.0, data.coords.z + 0.0, false, false, false, false)
		exports['zyra_notify']:ShowNotification("Teletransportado a la gasolinera", "inform", 3000)
	end
	cb('ok')
end)

-- Player Refuel NUI Callbacks
RegisterNUICallback("close", function(data, cb)
	NUI = false
	SetNuiFocus(false, false)
	if cb then cb('ok') end
end)

RegisterNUICallback("getPrice", function(data, cb)
	local fuelToAdd = 2
	if not data.amount or tonumber(data.amount) == 0 then
		lastAmount = 0
		lastFinalCost = 0
		cb(0)
		return
	end
	local cost = fuelToAdd / 1.5 * Config.CostMultiplier
	local finalCost = tonumber(data.amount) * cost
	lastFinalCost = math.floor(finalCost) + 1
	lastAmount = tonumber(data.amount)
	cb(math.floor(finalCost) + 1)
end)

RegisterNUICallback("acceptBuy", function(data, cb)
	NUI = false
	SetNuiFocus(false, false)
	
	local paymentMethod = (data and data.paymentMethod) or "cash"

	if data and data.amount then
		lastAmount = tonumber(data.amount) or 0
		local fuelToAdd = 2
		local cost = fuelToAdd / 1.5 * Config.CostMultiplier
		lastFinalCost = math.floor(lastAmount * cost) + 1
	end

	if lastFinalCost > 0 and lastAmount > 0 and currentV and DoesEntityExist(currentV) then
		QBCore.Functions.TriggerCallback('zyra_fuel:server:hasMoney', function(result)
			if result == true then
				cb('ok')
				isFueling = true
				local ped = PlayerPedId()
				TaskTurnPedToFaceEntity(ped, currentV, 1000)
				Citizen.Wait(1000)
				grabNozzleFromPump()
				LoadAnimDict("timetable@gardener@filling_can")
				TaskPlayAnim(ped, "timetable@gardener@filling_can", "gar_ig_5_filling_can", 2.0, 8.0, -1, 50, 0, 0, 0, 0)
				
				SendNUIMessage({
					action = 'startRefuelProgress',
					duration = 8000,
					label = 'REPOSTANDO GASOLINA'
				})

				local timer = 8000
				while timer > 0 and isFueling do
					Citizen.Wait(10)
					timer = timer - 10
					DisableControlAction(0, 30, true) -- MoveLeftRight
					DisableControlAction(0, 31, true) -- MoveUpDown
					DisableControlAction(0, 24, true) -- Attack
					DisableControlAction(0, 257, true) -- Attack 2
					DisableControlAction(0, 25, true) -- Aim
					DisableControlAction(0, 44, true) -- Cover
					DisableControlAction(0, 140, true) -- Melee Attack
				end

				SendNUIMessage({action = 'stopRefuelProgress'})

				if isFueling then
					currentFuel = GetVehicleFuelLevel(currentV)
					if (currentFuel + lastAmount) > 100 then
						SetFuel(currentV, 100.0)
					else
						SetFuel(currentV, currentFuel + lastAmount)
					end
					TriggerServerEvent('zyra_garages:server:UpdateMods', json.encode(QBCore.Functions.GetVehicleProperties(currentV)), GetVehicleNumberPlateText(currentV))
					dropNozzle()
					ClearPedTasks(ped)
					RemoveAnimDict("timetable@gardener@filling_can")
					SendNUIMessage({action = 'fuelCompleted'})
					isFueling = false
				end
			else
				cb('error')
				exports['zyra_notify']:ShowNotification("No tienes suficiente dinero", "error", 5000)
				isFueling = false
				SendNUIMessage({action = 'offPanel'})
			end
		end, lastFinalCost, paymentMethod)
	else
		cb('error')
	end
end)

RegisterNUICallback("buyJerryCan", function(data, cb)
	NUI = false
	SetNuiFocus(false, false)
	SendNUIMessage({action = 'offPanel'})

	local paymentMethod = (data and data.paymentMethod) or "cash"
	local cost = Config.JerryCanCost or 100
	QBCore.Functions.TriggerCallback('zyra_fuel:server:hasMoney', function(hasMoney)
		if hasMoney then
			cb('ok')
			local ped = PlayerPedId()
			GiveWeaponToPed(ped, 883325847, 4500, false, true)
			TriggerServerEvent("zyra_fuel:server:buyJerryCan")
			exports['zyra_notify']:ShowNotification("Has comprado un bidón de gasolina", "success", 5000)
		else
			cb('error')
			exports['zyra_notify']:ShowNotification("No tienes suficiente dinero", "error", 5000)
		end
	end, cost, paymentMethod)
end)

function LoadAnimDict(dict)
	if not HasAnimDictLoaded(dict) then
		RequestAnimDict(dict)
		while not HasAnimDictLoaded(dict) do
			Wait(1)
		end
	end
end

local nozzle
local rope

function grabNozzleFromPump()
	local ped = PlayerPedId()
	local pumpObject, pumpDistance = FindNearestFuelPump()
	local pump = GetEntityCoords(pumpObject)
    LoadAnimDict("anim@am_hold_up@male")
    TaskPlayAnim(ped, "anim@am_hold_up@male", "shoplift_high", 2.0, 8.0, -1, 50, 0, 0, 0, 0)
    Wait(300)
    nozzle = CreateObject(`prop_cs_fuel_nozle`, 0, 0, 0, true, true, true)
    AttachEntityToEntity(nozzle, ped, GetPedBoneIndex(ped, 0x49D9), 0.11, 0.02, 0.02, -80.0, -90.0, 15.0, true, true, false, true, 1, true)
    RopeLoadTextures()
    while not RopeAreTexturesLoaded() do
        Wait(0)
    end
    RopeLoadTextures()
    while not pump do
        Wait(0)
    end
    rope = AddRope(pump.x, pump.y, pump.z, 0.0, 0.0, 0.0, 3.0, 1, 1000.0, 0.0, 1.0, false, false, false, 1.0, true)
    while not rope do
        Wait(0)
    end
    ActivatePhysics(rope)
    Wait(50)
    local nozzlePos = GetEntityCoords(nozzle)
    nozzlePos = GetOffsetFromEntityInWorldCoords(nozzle, 0.0, -0.033, -0.195)
    AttachEntitiesToRope(rope, pumpObject, nozzle, pump.x, pump.y, pump.z + 1.45, nozzlePos.x, nozzlePos.y, nozzlePos.z, 5.0, false, false, nil, nil)
end

function dropNozzle()
    DetachEntity(nozzle, true, true)
	DeleteRope(rope)
	DeleteEntity(nozzle)
end

function ManageFuelUsage(vehicle)
	if not DecorExistOn(vehicle, Config.FuelDecor) then
		SetFuel(vehicle, math.random(200, 800) / 10)
	elseif not fuelSynced then
		SetFuel(vehicle, GetFuel(vehicle))
		fuelSynced = true
	end

	if IsVehicleEngineOn(vehicle) then
		SetFuel(vehicle, GetVehicleFuelLevel(vehicle) - Config.FuelUsage[Round(GetVehicleCurrentRpm(vehicle), 1)] * (Config.Classes[GetVehicleClass(vehicle)] or 1.0) / 10)
	end
end

Citizen.CreateThread(function()
	DecorRegister(Config.FuelDecor, 1)
	while true do
		Citizen.Wait(2000)
		local ped = PlayerPedId()
		if IsPedInAnyVehicle(ped) and GetEntityModel(GetVehiclePedIsIn(PlayerPedId())) ~= -1963629913 then
			local vehicle = GetVehiclePedIsIn(ped)
			if GetPedInVehicleSeat(vehicle, -1) == ped then
				ManageFuelUsage(vehicle)
			end
		else
			if fuelSynced then
				fuelSynced = false
			end
		end
	end
end)

CreateThread(function()
	ClearAllGhostHelp()
	QBCore.Functions.TriggerCallback('zyra_fuel:server:getAllStations', function(stations)
		RefreshCustomStations(stations)
	end)

	while true do
		local sleep = 500
		local pumpObject, pumpDistance = FindNearestFuelPump()

		if pumpObject ~= 0 and pumpDistance < 3.5 then
			sleep = 250
			isNearPump = pumpObject
			local playerData = QBCore.Functions.GetPlayerData()
			if playerData and playerData.money then
				currentCash = playerData.money['bank'] or playerData.money['cash'] or 0
			else
				currentCash = 1000
			end
		else
			isNearPump = nil
		end
		Citizen.Wait(sleep)
	end
end)

local hasNotifiedVehicle = false

Citizen.CreateThread(function()
	while true do
		local sleep = 500
		local ped = PlayerPedId()
		
		if NUI or isFueling then
			HideHelp()
			sleep = 500
		elseif isNearPump and DoesEntityExist(isNearPump) then
			-- If player is inside a vehicle near a pump, show notification toast (image 2 style)
			if IsPedInAnyVehicle(ped) then
				HideHelp()
				if not hasNotifiedVehicle then
					exports['zyra_notify']:ShowNotification("Bájate del coche para repostar", "inform", 3000)
					hasNotifiedVehicle = true
				end
				sleep = 500
			else
				hasNotifiedVehicle = false
				ShowHelp("E", "GASOLINERA")
				sleep = 0

				if IsControlJustReleased(0, 38) then -- Key E
					HideHelp()

					-- Find vehicle nearby
					local vehicle = GetVehiclePedIsIn(ped, true)
					if not DoesEntityExist(vehicle) or vehicle == 0 then
						vehicle = GetPlayersLastVehicle()
					end

					local hasVehicle = false
					if DoesEntityExist(vehicle) and #(GetEntityCoords(ped) - GetEntityCoords(vehicle)) < 4.0 and GetEntityModel(vehicle) ~= -1963629913 then
						if not DoesEntityExist(GetPedInVehicleSeat(vehicle, -1)) then
							hasVehicle = true
							currentV = vehicle
						end
					end

					NUI = true
					SetNuiFocus(true, true)
					SendNUIMessage({
						action = 'onPanel',
						hasVehicle = hasVehicle,
						fuel = hasVehicle and GetFuel(currentV) or 0
					})
				end
			end
		else
			hasNotifiedVehicle = false
			HideHelp()
			sleep = 500
		end

		Citizen.Wait(sleep)
	end
end)

AddEventHandler('onResourceStop', function(resourceName)
	if GetCurrentResourceName() == resourceName then
		ClearAllGhostHelp()
	end
end)

if Config.ShowNearestGasStationOnly then
	Citizen.CreateThread(function()
		local currentGasBlip = 0
		while true do
			local coords = GetEntityCoords(PlayerPedId())
			local closest = 1000
			local closestCoords

			for _, gasStationCoords in pairs(Config.GasStations) do
				local dstcheck = #(coords - gasStationCoords)
				if dstcheck < closest then
					closest = dstcheck
					closestCoords = gasStationCoords
				end
			end

			if DoesBlipExist(currentGasBlip) then
				RemoveBlip(currentGasBlip)
			end

			currentGasBlip = CreateBlip(closestCoords)
			Citizen.Wait(10000)
		end
	end)
elseif Config.ShowAllGasStations then
	Citizen.CreateThread(function()
		for _, gasStationCoords in pairs(Config.GasStations) do
			CreateBlip(gasStationCoords)
		end
	end)
end