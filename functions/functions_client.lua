local lasttimeupdated = GetGameTimer()

function GetFuel(vehicle)
	return DecorGetFloat(vehicle, Config.FuelDecor)
end

function SetFuel(vehicle, fuel)
	if type(fuel) == 'number' and fuel >= 0 and fuel <= 100 then
		SetVehicleFuelLevel(vehicle, fuel + 0.0)
		DecorSetFloat(vehicle, Config.FuelDecor, GetVehicleFuelLevel(vehicle))
	end
	if GetGameTimer() - lasttimeupdated > 300000 and GetPedInVehicleSeat(vehicle, -1) == PlayerPedId() then
		lasttimeupdated = GetGameTimer()
		TriggerServerEvent('zyra_garages:server:UpdateMods', json.encode(QBCore.Functions.GetVehicleProperties(vehicle)), GetVehicleNumberPlateText(vehicle))
	end
end

function LoadAnimDict(dict)
	if not HasAnimDictLoaded(dict) then
		RequestAnimDict(dict)

		while not HasAnimDictLoaded(dict) do
			Citizen.Wait(1)
		end
	end
end

function Round(num, numDecimalPlaces)
	local mult = 10^(numDecimalPlaces or 0)

	return math.floor(num * mult + 0.5) / mult
end

function CreateBlip(coords)
	local blip = AddBlipForCoord(coords.x, coords.y, coords.z)

	SetBlipSprite(blip, 361)
	SetBlipScale(blip, 0.6)
	SetBlipColour(blip, 1)
	SetBlipDisplay(blip, 4)
	SetBlipAsShortRange(blip, true)

	BeginTextCommandSetBlipName("STRING")
	AddTextComponentString("Gasolinera")
	EndTextCommandSetBlipName(blip)

	return blip
end

function FindNearestFuelPump()
	local coords = GetEntityCoords(PlayerPedId())
	local pumpObject = 0
	local pumpDistance = 1000

	local objects = GetGamePool('CObject')
	for i = 1, #objects do
		local object = objects[i]
		local model = GetEntityModel(object)
		if Config.PumpModels[model] then
			local dstcheck = #(coords - GetEntityCoords(object))
			if dstcheck < pumpDistance then
				pumpDistance = dstcheck
				pumpObject = object
			end
		end
	end

	return pumpObject, pumpDistance
end

RegisterNetEvent("SetFuel", SetFuel)