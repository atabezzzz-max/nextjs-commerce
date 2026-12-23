-- RIFTBORN – player profiles (DataStore, retries, no overwrite after a failed load)
local DataStoreService = game:GetService("DataStoreService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Data = {}

local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore("Riftborn_v1")
end)

local function fresh()
	return { coins = Config.StartCoins, xp = 0, level = 1, trophies = 0, wins = 0, losses = 0, chapter = 0, fighter = "Kairo", owned = { Kairo = true, Yuna = true }, aura = "None", dailyDay = 0, dailyLast = 0, receipts = {} }
end

local function retry(f)
	for i = 1, 3 do
		local ok, r = pcall(f)
		if ok then
			return true, r
		end
		if i < 3 then
			task.wait(i)
		end
	end
	return false, nil
end

function Data.load(userId: number)
	local ok, raw = false, nil
	if store then
		ok, raw = retry(function()
			return store:GetAsync("p_" .. userId)
		end)
	end
	local d = fresh()
	if type(raw) == "table" then
		for k, v in raw do
			(d :: any)[k] = v
		end
	end
	return d, ok
end

function Data.save(userId: number, d): boolean
	if not store then
		return false
	end
	local ok = retry(function()
		store:UpdateAsync("p_" .. userId, function()
			return d
		end)
	end)
	return ok
end

return Data
