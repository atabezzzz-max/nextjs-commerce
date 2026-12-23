-- RIFTBORN – one open PvP lobby: spawn, fight, respawn. Rewards, shop and purchases.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MPS = game:GetService("MarketplaceService")
local Shared = RS.Shared
local Config = require(Shared.Config)
local F = require(Shared.Fighters)
local Data = require(script.Parent.Data)
local Arenas = require(script.Parent.Arenas)
local Combat = require(script.Parent.Combat)
local AI = require(script.Parent.AI)

Players.CharacterAutoLoads = false

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
local Ev = Instance.new("RemoteEvent")
Ev.Name = "Ev"
Ev.Parent = Remotes
local Act = Instance.new("RemoteEvent")
Act.Name = "Act"
Act.Parent = Remotes
Remotes.Parent = RS
Combat.Ev = Ev

local arena: any = { id = "arena", origin = CFrame.new(), radius = Arenas.Size / 2 - 8, over = false }
Arenas.build(arena.origin)

local profiles = {} -- [player] = { d, canSave, passes, c, streak, spawning }
local rng = Random.new()

----------------------------------------------------------------------
-- profiles
----------------------------------------------------------------------
local function owns(pr, id: string): boolean
	local def = F.List[id]
	return def ~= nil and (pr.d.owned[id] or pr.passes.AllFighters or (def.pass and pr.passes[def.pass]) or false)
end

local function sync(player)
	local pr = profiles[player]
	if not pr then
		return
	end
	local d = pr.d
	local ownedNow = {}
	for _, id in F.Order do
		ownedNow[id] = owns(pr, id)
	end
	Ev:FireClient(player, "Data", {
		coins = d.coins, xp = d.xp, level = d.level, need = Config.xpFor(d.level), kills = d.kills, streak = pr.streak,
		fighter = d.fighter, owned = ownedNow, aura = d.aura, passes = pr.passes,
		dailyReady = os.time() - d.dailyLast >= 20 * 3600, dailyDay = d.dailyDay,
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls :: any).KOs.Value = d.kills;
		(ls :: any).Level.Value = d.level
	end
end

local function toast(player, text, color)
	Ev:FireClient(player, "Toast", text, color)
end

local function reward(player, coins: number, xp: number)
	local pr = profiles[player]
	if pr.passes.VIP then
		coins *= 2
	end
	if pr.passes.DoubleXP then
		xp *= 2
	end
	coins, xp = math.floor(coins), math.floor(xp)
	local d = pr.d
	d.coins += coins
	d.xp += xp
	while d.xp >= Config.xpFor(d.level) do
		d.xp -= Config.xpFor(d.level)
		d.level += 1
		d.coins += 100
		toast(player, "LEVEL " .. d.level .. "!  +100 coins", Color3.fromRGB(120, 210, 255))
	end
	return coins, xp
end

----------------------------------------------------------------------
-- spawning
----------------------------------------------------------------------
-- the calmest of a few random spots
local function spawnPoint(): CFrame
	local best, score = CFrame.new(), -1
	for _ = 1, 8 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, 80)
		local p = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local near = 1e9
		for _, c in Combat.list do
			if not c.ko then
				near = math.min(near, (c.root.Position - p).Magnitude)
			end
		end
		if near > score then
			best, score = CFrame.lookAt(p, Vector3.zero), near
		end
	end
	return arena.origin * best
end

local function spawnPlayer(player, at: CFrame?)
	local pr = profiles[player]
	if not pr or not player.Parent then
		return
	end
	if pr.c then
		Combat.remove(pr.c)
	end
	player:SetAttribute("Session", arena.id)
	pr.c = Combat.spawn(pr.d.fighter, at or spawnPoint(), arena, "p" .. player.UserId, player, { aura = pr.d.aura })
	pr.c.shield = Combat.now() + Config.SpawnShield
	pr.c.model:SetAttribute("Shield", pr.c.shield)
	sync(player)
end

-- bots ------------------------------------------------------------------
local BOT_NAMES = { "Ashborn", "Nightcrow", "Stormcall", "Ironveil", "Moonfang", "Hollow", "Vanta", "Grimm" }
local bots = {}
local botId = 0
local function addBot()
	botId += 1
	local id = F.Order[rng:NextInteger(1, #F.Order)]
	local c = Combat.spawn(id, spawnPoint(), arena, "bot" .. botId, nil, { power = 0.6, hpMult = 0.85 })
	c.isBot = true
	c.model:SetAttribute("Display", BOT_NAMES[botId % #BOT_NAMES + 1] .. " [BOT]")
	c.shield = Combat.now() + 1.5
	bots[c] = true
	AI.start(c, rng:NextNumber(0.25, 0.5))
end

local dummies = {}
local function addDummy(i: number)
	local c = Combat.spawn("Dummy", arena.origin * CFrame.new(-12 + i * 12, 0, -60), arena, "dummy", nil)
	c.isBot, c.slot = true, i
	Combat.refreshSpeed(c)
	dummies[c] = true
end
addDummy(0)
addDummy(2)

----------------------------------------------------------------------
-- knockouts
----------------------------------------------------------------------
Combat.onKO = function(vic, att)
	local killer = att and att.player
	local pr = killer and profiles[killer]
	if killer and pr and not dummies[vic] then
		pr.streak += 1
		pr.d.kills += 1
		local f = if vic.isBot then Config.Rewards.botFactor else 1
		local coins, xp = reward(killer, (Config.Rewards.koCoins + math.min(pr.streak - 1, 10) * Config.Rewards.streakBonus) * f, Config.Rewards.koXp * f)
		Ev:FireClient(killer, "Reward", coins, xp, pr.streak)
		sync(killer)
	end
	if not dummies[vic] then
		for _, p in Players:GetPlayers() do
			Ev:FireClient(p, "Feed", att.model:GetAttribute("Display"), att.id, vic.model:GetAttribute("Display"), vic.id)
		end
	end
	if vic.player then
		local p = vic.player
		local vp = profiles[p]
		if vp then
			vp.streak = 0
			Ev:FireClient(p, "Down", att.model:GetAttribute("Display"), Config.RespawnTime)
			task.delay(Config.RespawnTime, function()
				if profiles[p] == vp and vp.c == vic then
					spawnPlayer(p)
				end
			end)
		end
	else
		task.delay(3, function()
			bots[vic] = nil
			Combat.remove(vic)
			if dummies[vic] then
				dummies[vic] = nil
				addDummy(vic.slot)
			end
		end)
	end
end

----------------------------------------------------------------------
-- requests
----------------------------------------------------------------------
local function equip(player, id)
	local pr = profiles[player]
	if type(id) ~= "string" or not F.List[id] then
		return
	end
	if not owns(pr, id) then
		return toast(player, "You don't own this fighter yet")
	end
	local c = pr.c
	if pr.d.fighter ~= id then
		if c and not c.ko and Combat.now() - c.lastHit < Config.SwitchLock then
			return toast(player, "You can't switch in the middle of a fight")
		end
		pr.d.fighter = id
		if c and not c.ko then
			local p = c.root.Position
			spawnPlayer(player, CFrame.lookAlong(Vector3.new(p.X, 0, p.Z), Combat.facing(c)))
		end
	end
	return sync(player)
end

local actions = {}
function actions.Attack(c, dir)
	Combat.attack(c, dir)
end
function actions.Skill(c, dir, n)
	if type(n) == "number" then
		Combat.skill(c, n, dir)
	end
end
function actions.Ult(c, dir)
	Combat.ultimate(c, dir)
end
function actions.Dash(c, dir)
	Combat.dash(c, dir)
end

local menu = {}
menu.Equip = equip
function menu.Buy(player, id)
	local pr = profiles[player]
	local def = type(id) == "string" and F.List[id]
	if not def or owns(pr, id) then
		return
	end
	if pr.d.coins < def.price then
		return toast(player, "Not enough coins")
	end
	pr.d.coins -= def.price
	pr.d.owned[id] = true
	Ev:FireClient(player, "Unlocked", id)
	equip(player, id)
	return sync(player)
end
function menu.Aura(player, key)
	local pr = profiles[player]
	for _, a in Config.Auras do
		if a.key == key then
			if key == "None" or pr.passes.AuraPack or (key == Config.VipAura and pr.passes.VIP) then
				pr.d.aura = key
				if pr.c then
					pr.c.model:SetAttribute("Aura", if key == "None" then nil else key)
				end
				sync(player)
			else
				toast(player, "Get the Aura Pack in the shop")
			end
		end
	end
end
function menu.Daily(player)
	local d = profiles[player].d
	local since = os.time() - d.dailyLast
	if since < 20 * 3600 then
		return
	end
	d.dailyDay = if since > 48 * 3600 then 1 else d.dailyDay % #Config.Daily + 1
	d.dailyLast = os.time()
	d.coins += Config.Daily[d.dailyDay]
	toast(player, "Day " .. d.dailyDay .. " reward: +" .. Config.Daily[d.dailyDay] .. " coins", Color3.fromRGB(255, 210, 90))
	sync(player)
end

local rate = {}
Act.OnServerEvent:Connect(function(player, kind, a, b)
	local pr = profiles[player]
	if not pr or type(kind) ~= "string" then
		return
	end
	-- 40 requests per second is far above honest play
	local t = os.clock()
	local r = rate[player]
	if not r or t - r.t > 1 then
		r = { t = t, n = 0 }
		rate[player] = r
	end
	r.n += 1
	if r.n > 40 then
		return
	end
	local c = pr.c
	if menu[kind] then
		menu[kind](player, a)
	elseif c and not c.gone then
		if kind == "Emote" then
			Combat.send(arena, "Emote", c.model)
		elseif kind == "Block" then
			Combat.block(c, a == true)
		elseif actions[kind] and typeof(a) == "Vector3" and a == a and a.Magnitude < 10 then
			actions[kind](c, a, b)
		end
	end
end)

----------------------------------------------------------------------
-- purchases
----------------------------------------------------------------------
MPS.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	local pr = profiles[player]
	if not bought or not pr then
		return
	end
	for _, p in Config.Passes do
		if p.id == passId and passId ~= 0 then
			pr.passes[p.key] = true
			toast(player, p.name .. " unlocked. Thank you!", Color3.fromRGB(255, 210, 90))
			if F.List[p.key] then
				Ev:FireClient(player, "Unlocked", p.key)
			end
			sync(player)
		end
	end
end)

MPS.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local pr = player and profiles[player]
	if not player or not pr or not pr.canSave then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(pr.d.receipts, info.PurchaseId) then
		local prod
		for _, p in Config.Products do
			if p.id == info.ProductId then
				prod = p
			end
		end
		if not prod then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		pr.d.coins += prod.coins
		table.insert(pr.d.receipts, info.PurchaseId)
		while #pr.d.receipts > 60 do
			table.remove(pr.d.receipts, 1)
		end
		toast(player, "+" .. prod.coins .. " coins. Thank you!", Color3.fromRGB(255, 210, 90))
		sync(player)
	end
	-- only confirm once the purchase is safely stored
	return if Data.save(player.UserId, pr.d) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

----------------------------------------------------------------------
-- join / leave
----------------------------------------------------------------------
local function added(player)
	if profiles[player] then
		return
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "KOs", "Level" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	local d, ok = Data.load(player.UserId)
	if not player.Parent or profiles[player] then
		return
	end
	local pr = { d = d, canSave = ok, passes = {}, c = nil, streak = 0 }
	profiles[player] = pr
	for _, p in Config.Passes do
		if p.id ~= 0 then
			local good, has = pcall(function()
				return MPS:UserOwnsGamePassAsync(player.UserId, p.id)
			end)
			pr.passes[p.key] = good and has or nil
		end
	end
	if not owns(pr, d.fighter) then
		d.fighter = "Kairo"
	end
	spawnPlayer(player)
	if not ok then
		toast(player, "Progress can't be saved right now")
	end
end

Players.PlayerAdded:Connect(added)
Players.PlayerRemoving:Connect(function(player)
	local pr = profiles[player]
	rate[player] = nil
	if not pr then
		return
	end
	profiles[player] = nil
	if pr.c then
		Combat.remove(pr.c)
	end
	if pr.canSave then
		Data.save(player.UserId, pr.d)
	end
end)
for _, p in Players:GetPlayers() do
	task.spawn(added, p)
end

game:BindToClose(function()
	local n = 0
	for p, pr in profiles do
		if pr.canSave then
			n += 1
			task.spawn(function()
				Data.save(p.UserId, pr.d)
				n -= 1
			end)
		end
	end
	local t = os.clock()
	while n > 0 and os.clock() - t < 20 do
		task.wait(0.1)
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for p, pr in profiles do
			if pr.canSave then
				task.spawn(Data.save, p.UserId, pr.d)
			end
		end
	end
end)

-- keep the arena populated, heal the idle, rescue anyone who leaves the plate
task.spawn(function()
	while true do
		task.wait(1)
		local humans, nb = #Players:GetPlayers(), 0
		for _ in bots do
			nb += 1
		end
		local want = if humans > 0 then math.max(0, Config.MinFighters - humans) else 0
		if nb < want then
			addBot()
		elseif nb > want then
			for c in bots do
				if not c.ko and Combat.now() - c.lastHit > 6 then
					bots[c] = nil
					Combat.remove(c)
					break
				end
			end
		end
		local t = Combat.now()
		for _, c in Combat.list do
			if not c.ko and c.hp < c.maxHp and t - c.lastHit > 7 then
				Combat.setHP(c, c.hp + c.maxHp * 0.05)
			end
			local p = c.root.Position
			if p.Y < -20 then
				local cf = CFrame.new(0, 4 * c.scale, 0)
				c.model:PivotTo(cf)
				if c.player then
					Ev:FireClient(c.player, "Teleport", cf)
				end
			end
		end
	end
end)
