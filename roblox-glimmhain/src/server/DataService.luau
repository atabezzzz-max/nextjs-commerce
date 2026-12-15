-- Speichern/Laden der Spielerdaten mit DataStoreService (mit Wiederholungen + Autosave)
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local STORE_NAME = "Glimmhain_v1"
local store
local storeOk = pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local function defaultData()
	return {
		coins = Config.StartCoins,
		rebirths = 0,
		slots = {}, -- [index] = { id, mut, growEnd, grown }
		daily = { streak = 0, last = 0 },
		lastSeen = 0,
		luckUntil = 0,
		receipts = {}, -- zuletzt verarbeitete Kauf-IDs (gegen Doppelvergabe)
		totalEarned = 0,
		stolen = 0,
	}
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = if type(v) == "table" then table.clone(v) else v
		end
	end
	return data
end

local function retry(fn)
	for attempt = 1, 5 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[DataService] Versuch %d fehlgeschlagen: %s"):format(attempt, tostring(result)))
		task.wait(attempt)
	end
	return false, nil
end

-- Slots werden als Array mit String-Keys gespeichert (DataStores mögen keine Lücken in Arrays)
local function serialize(data)
	local copy = table.clone(data)
	local slots = {}
	for i, s in data.slots do
		slots[tostring(i)] = s
	end
	copy.slots = slots
	return copy
end

local function deserialize(raw)
	local slots = {}
	for k, s in raw.slots or {} do
		slots[tonumber(k)] = s
	end
	raw.slots = slots
	return raw
end

function DataService.Load(userId: number)
	if not storeOk or not store then
		return defaultData(), false
	end
	local ok, raw = retry(function()
		return store:GetAsync("u_" .. userId)
	end)
	if not ok then
		-- Laden fehlgeschlagen: Spielen erlauben, aber NICHT speichern (sonst Datenverlust)
		return defaultData(), false
	end
	if raw == nil then
		return defaultData(), true
	end
	return reconcile(deserialize(raw), defaultData()), true
end

function DataService.Save(userId: number, data)
	if not storeOk or not store then
		return false
	end
	data.lastSeen = os.time()
	local payload = serialize(data)
	local ok = retry(function()
		store:UpdateAsync("u_" .. userId, function()
			return payload
		end)
	end)
	return ok
end

function DataService.IsStudioWithoutApi()
	return RunService:IsStudio() and not storeOk
end

return DataService
