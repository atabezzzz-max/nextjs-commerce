-- RIFTBORN – server flow: lobby, PvP matchmaking, story runs, rewards, purchases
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

local profiles = {} -- [player] = { d, canSave, passes, fighter combatant c, busy }
local queue = {} -- PvP: { player, t }
local parties = {} -- story: [chapter] = { players, t }
local slots = {} -- arena slots in use
local nextSession = 0

----------------------------------------------------------------------
-- profile helpers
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
		coins = d.coins, xp = d.xp, level = d.level, need = Config.xpFor(d.level), trophies = d.trophies, wins = d.wins, losses = d.losses,
		chapter = d.chapter, fighter = d.fighter, owned = ownedNow, aura = d.aura, passes = pr.passes,
		dailyReady = os.time() - d.dailyLast >= 20 * 3600, dailyDay = d.dailyDay, saving = pr.canSave,
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls :: any).Trophies.Value = d.trophies;
		(ls :: any).Level.Value = d.level
	end
end

local function toast(player, text, color)
	Ev:FireClient(player, "Toast", text, color)
end

local function reward(player, coins: number, xp: number)
	local pr = profiles[player]
	if not pr then
		return 0, 0, false
	end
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
	local up = false
	while d.xp >= Config.xpFor(d.level) do
		d.xp -= Config.xpFor(d.level)
		d.level += 1
		d.coins += 100
		up = true
	end
	return coins, xp, up
end

----------------------------------------------------------------------
-- sessions
----------------------------------------------------------------------
local function textBillboard(parent, text, color, y)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(18, 4)
	g.StudsOffsetWorldSpace = Vector3.new(0, y, 0)
	g.MaxDistance = 220
	g.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeColor3 = color
	t.TextStrokeTransparency = 0
	t.Parent = g
end

local lobby = { id = "lobby", origin = CFrame.new(0, 200, 0), kind = "lobby", map = "Garden", over = false }
local _, storyPortal, pvpPortal = Arenas.lobby(lobby.origin, textBillboard)

local function newSession(kind: string, map: string)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	slots[slot] = true
	nextSession += 1
	local s = { id = kind .. nextSession, slot = slot, kind = kind, map = map, over = false, origin = CFrame.new(slot * 1400, 200, 0), players = {} }
	s.folder = Arenas.build(map, s.origin)
	return s
end

local function toLobby(player)
	local pr = profiles[player]
	if not pr or not player.Parent then
		return
	end
	if pr.c then
		Combat.remove(pr.c)
		pr.c = nil
	end
	pr.busy = false
	player:SetAttribute("Session", lobby.id)
	Ev:FireClient(player, "Map", lobby.map, "lobby")
	local a = math.random() * math.pi * 2
	local cf = lobby.origin * CFrame.new(math.cos(a) * 7, 0, 24 + math.sin(a) * 7)
	pr.c = Combat.spawn(pr.d.fighter, cf, lobby, "lobby", player, { aura = pr.d.aura })
	sync(player)
end

local function endSession(s)
	s.over = true
	for _, c in table.clone(Combat.list) do
		if c.session == s then
			if c.player then
				local pr = profiles[c.player]
				if pr and pr.c == c then
					pr.c = nil
				end
			end
			Combat.remove(c)
		end
	end
	for _, p in s.players do
		if p.Parent and p:GetAttribute("Session") == s.id then
			toLobby(p)
		end
	end
	s.folder:Destroy()
	slots[s.slot] = nil
end

local function enter(player, s)
	local pr = profiles[player]
	pr.busy = true
	if pr.c then
		Combat.remove(pr.c)
		pr.c = nil
	end
	player:SetAttribute("Session", s.id)
	table.insert(s.players, player)
	Ev:FireClient(player, "Map", s.map, s.kind)
end

local function spawnPlayer(player, s, cf, team)
	local pr = profiles[player]
	if pr.c then
		Combat.remove(pr.c)
	end
	pr.c = Combat.spawn(pr.d.fighter, cf, s, team, player, { aura = pr.d.aura })
	return pr.c
end

local function setFrozen(s, on)
	for _, c in Combat.list do
		if c.session == s then
			c.frozen = on
			c.model:SetAttribute("Frozen", on)
			Combat.refreshSpeed(c)
		end
	end
end

local function here(p, s)
	return p and p.Parent and profiles[p] and p:GetAttribute("Session") == s.id
end

Combat.onKO = function(vic, att)
	if vic.session.onKO then
		vic.session.onKO(vic, att)
	end
end

-- lobby training dummy -------------------------------------------------
local function spawnDummy()
	local d = Combat.spawn("Husk", lobby.origin * CFrame.new(30, 0, 14) * CFrame.Angles(0, math.rad(90), 0), lobby, "dummy", nil, { hpMult = 6 })
	d.speed = 0
	d.model:SetAttribute("Display", "Training Dummy")
	Combat.refreshSpeed(d)
	return d
end
local dummy = spawnDummy()
lobby.onKO = function(vic)
	if vic == dummy then
		task.delay(2.5, function()
			Combat.remove(dummy)
			dummy = spawnDummy()
		end)
	end
end

----------------------------------------------------------------------
-- PvP
----------------------------------------------------------------------
local BOT_NAMES = { "Riftwalker", "Ashborn", "Nightcrow", "Stormcall", "Ironveil", "Moonfang" }

local function pvp(p1, p2)
	local s = newSession("pvp", F.PvPMaps[math.random(1, #F.PvPMaps)])
	local botId = F.Order[math.random(1, #F.Order)]
	local botName = BOT_NAMES[math.random(1, #BOT_NAMES)] .. " [BOT]"
	local botSkill = math.clamp(0.3 + profiles[p1].d.trophies / 700, 0.3, 1)
	local id1 = profiles[p1].d.fighter
	local id2 = if p2 then profiles[p2].d.fighter else botId
	enter(p1, s)
	if p2 then
		enter(p2, s)
	end
	Combat.send(s, "Versus", id1, p1.DisplayName, id2, if p2 then p2.DisplayName else botName, s.map)
	task.wait(3.4)

	local score = { 0, 0 }
	local round = 0
	local left = nil
	local function gone()
		if not here(p1, s) then
			left = 1
		elseif p2 and not here(p2, s) then
			left = 2
		end
		return left ~= nil
	end
	while score[1] < Config.RoundsToWin and score[2] < Config.RoundsToWin and not gone() do
		round += 1
		local a = spawnPlayer(p1, s, s.origin * CFrame.new(0, 0, 17), "A")
		local b
		local cfB = s.origin * CFrame.new(0, 0, -17) * CFrame.Angles(0, math.pi, 0)
		if p2 then
			b = spawnPlayer(p2, s, cfB, "B")
		else
			b = Combat.spawn(botId, cfB, s, "B", nil, { power = 0.55 + botSkill * 0.45 })
			b.model:SetAttribute("Display", botName)
		end
		setFrozen(s, true)
		Combat.send(s, "Round", round, score[1], score[2], a.model, b.model, Config.RoundTime)
		task.wait(2.8)
		if gone() then
			break
		end
		setFrozen(s, false)
		Combat.send(s, "Fight")
		if not p2 then
			AI.start(b, botSkill)
		end
		local t0 = os.clock()
		while not a.ko and not b.ko and os.clock() - t0 < Config.RoundTime and not gone() do
			task.wait(0.1)
		end
		if left then
			break
		end
		local w
		if a.ko ~= b.ko then
			w = if b.ko then 1 else 2
		else
			w = if a.hp / a.maxHp >= b.hp / b.maxHp then 1 else 2
		end
		score[w] += 1
		local win = if w == 1 then a else b
		task.wait(0.9)
		setFrozen(s, true)
		win.model:SetAttribute("Victory", true)
		Combat.send(s, "RoundEnd", win.model, score[1], score[2])
		task.wait(2.6)
		if not p2 then
			Combat.remove(b)
		end
	end
	local winner = if left then 3 - left else (if score[1] > score[2] then 1 else 2)
	local R = Config.Rewards
	for i, p in { p1, p2 } do
		local pr = p and profiles[p]
		if pr and here(p, s) then
			local won = i == winner
			local f = if p2 then 1 else R.botFactor
			local coins, xp, up = reward(p, (if won then R.winCoins else R.lossCoins) * f, (if won then R.winXp else R.lossXp) * f)
			local tr = 0
			if won then
				pr.d.wins += 1
				tr = math.floor(R.winTrophies * f)
			else
				pr.d.losses += 1
				tr = -math.min(pr.d.trophies, math.floor(R.lossTrophies * f))
			end
			pr.d.trophies += tr
			Ev:FireClient(p, "Result", { win = won, title = if won then "VICTORY" else "DEFEAT", sub = if left then "Opponent left" else score[1] .. " - " .. score[2], coins = coins, xp = xp, trophies = tr, levelUp = up })
			sync(p)
		end
	end
	task.wait(5)
	endSession(s)
end

----------------------------------------------------------------------
-- Story (1-4 players together)
----------------------------------------------------------------------
local function story(chapter: number, party)
	local ch = F.Story[chapter]
	local s: any = newSession("story", ch.map)
	for _, p in party do
		enter(p, s)
	end
	local function alive()
		local n, inRun = 0, 0
		for _, p in s.players do
			if here(p, s) then
				inRun += 1
				local c = profiles[p].c
				if c and not c.ko then
					n += 1
				end
			end
		end
		return n, inRun
	end
	for i, p in party do
		if here(p, s) then
			spawnPlayer(p, s, s.origin * CFrame.new((i - (#party + 1) / 2) * 6, 0, 30), "heroes")
		end
	end
	setFrozen(s, true)
	Combat.send(s, "Chapter", ch.title, ch.name, ch.intro)
	task.wait(1.6 + #ch.intro * 2.4)
	setFrozen(s, false)

	local hpMult = 1 + (#party - 1) * 0.7
	local failed = false
	local function fight(list)
		while true do
			local left = 0
			for _, c in list do
				if not c.ko and not c.gone then
					left += 1
				end
			end
			if left == 0 then
				return true
			end
			if alive() == 0 then
				return false
			end
			task.wait(0.2)
		end
	end
	s.onKO = function(vic)
		if not vic.player and not vic.boss then
			task.delay(1.4, function()
				if not vic.gone then
					Combat.send(s, "Dissolve", vic.model)
					task.wait(0.5)
					if not vic.gone then
						Combat.remove(vic)
					end
				end
			end)
		end
	end
	for w, wave in ch.waves do
		Combat.send(s, "Wave", w, #ch.waves)
		task.wait(1.4)
		local list = {}
		for i, id in wave do
			local a = (i / #wave) * math.pi * 1.2 - math.pi * 0.6
			local cf = s.origin * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -30) * CFrame.Angles(0, math.pi, 0)
			local c = Combat.spawn(id, cf, s, "rift", nil, { hpMult = hpMult * (1 + (chapter - 1) * 0.22), power = 1 + (chapter - 1) * 0.12 })
			Combat.send(s, "SpawnFx", c.model)
			table.insert(list, c)
			task.wait(0.25)
			AI.start(c)
		end
		if not fight(list) then
			failed = true
			break
		end
		-- breather: heal a third
		for _, p in s.players do
			local c = here(p, s) and profiles[p].c
			if c and not c.ko then
				Combat.setHP(c, c.hp + c.maxHp * 0.35)
			end
		end
		task.wait(1.2)
	end

	if not failed then
		local b = Combat.spawn(ch.boss, s.origin * CFrame.new(0, 0, -26) * CFrame.Angles(0, math.pi, 0), s, "rift", nil, { hpMult = hpMult })
		-- line the heroes up so the entrance reads well
		local n = 0
		for _, p in s.players do
			local c = here(p, s) and profiles[p].c
			if c and not c.ko then
				local cf = s.origin * CFrame.new((n - 1) * 6 + 3, 3.2 * c.scale, 22)
				c.model:PivotTo(cf)
				Ev:FireClient(p, "Teleport", cf)
				n += 1
			end
		end
		setFrozen(s, true)
		Combat.send(s, "BossIntro", b.model, ch.boss, ch.bossLine)
		task.wait(5.4)
		setFrozen(s, false)
		Combat.send(s, "BossFight", b.model)
		AI.start(b)
		failed = not fight({ b })
		task.wait(if failed then 1.2 else 3.4)
	end

	if not failed then
		for _, p in s.players do
			local pr = profiles[p]
			if pr and here(p, s) then
				local first = pr.d.chapter < chapter
				local coins, xp, up = reward(p, ch.coins * (if first then 2 else 1), ch.xp)
				pr.d.chapter = math.max(pr.d.chapter, chapter)
				if pr.c and not pr.c.ko then
					pr.c.model:SetAttribute("Victory", true)
				end
				Ev:FireClient(p, "Result", { win = true, title = "CHAPTER CLEARED", sub = ch.name .. (if first then "  •  FIRST CLEAR BONUS" else ""), coins = coins, xp = xp, levelUp = up })
				sync(p)
			end
		end
	else
		for _, p in s.players do
			if here(p, s) then
				local coins, xp, up = reward(p, 30, 20)
				Ev:FireClient(p, "Result", { win = false, title = "DEFEATED", sub = "The rift grows stronger...", coins = coins, xp = xp, levelUp = up })
				sync(p)
			end
		end
	end
	setFrozen(s, true)
	task.wait(5)
	endSession(s)
end

----------------------------------------------------------------------
-- matchmaking
----------------------------------------------------------------------
local function leaveQueues(player)
	for i = #queue, 1, -1 do
		if queue[i].p == player then
			table.remove(queue, i)
		end
	end
	for id, party in parties do
		local i = table.find(party.players, player)
		if i then
			table.remove(party.players, i)
			if #party.players == 0 then
				parties[id] = nil
			end
		end
	end
	if player.Parent then
		Ev:FireClient(player, "Queue", nil)
	end
end

local function run(f, ...)
	task.spawn(function(...)
		local ok, err = xpcall(f, debug.traceback, ...)
		if not ok then
			-- never leave players stuck in a broken match
			warn("[Riftborn] match error: " .. tostring(err))
			for _, p in Players:GetPlayers() do
				local id = p:GetAttribute("Session")
				if id and id ~= "lobby" then
					for _, q in { ... } do
						if q == p or (type(q) == "table" and table.find(q, p)) then
							toLobby(p)
						end
					end
				end
			end
		end
	end, ...)
end

local function joinPvP(player)
	local pr = profiles[player]
	if not pr or pr.busy then
		return
	end
	for _, q in queue do
		if q.p == player then
			return
		end
	end
	leaveQueues(player)
	table.insert(queue, { p = player, t = os.clock() })
	Ev:FireClient(player, "Queue", "pvp", Config.QueueBotDelay)
end

local function joinStory(player, chapter: number)
	local pr = profiles[player]
	if not pr or pr.busy or not F.Story[chapter] then
		return
	end
	if chapter > pr.d.chapter + 1 then
		return toast(player, "Clear the previous chapter first")
	end
	leaveQueues(player)
	local party = parties[chapter]
	if not party or #party.players >= 4 then
		party = { players = {}, t = os.clock() }
		parties[chapter] = party
	end
	table.insert(party.players, player)
	Ev:FireClient(player, "Queue", "story", math.max(1, Config.PartyDelay - (os.clock() - party.t)))
end

task.spawn(function()
	while true do
		task.wait(0.5)
		while #queue >= 2 do
			local a, b = table.remove(queue, 1), table.remove(queue, 1)
			if a and b then
				Ev:FireClient(a.p, "Queue", nil)
				Ev:FireClient(b.p, "Queue", nil)
				run(pvp, a.p, b.p)
			end
		end
		local q = queue[1]
		if q and os.clock() - q.t > Config.QueueBotDelay then
			table.remove(queue, 1)
			Ev:FireClient(q.p, "Queue", nil)
			run(pvp, q.p, nil)
		end
		for id, party in table.clone(parties) do
			if os.clock() - party.t > Config.PartyDelay then
				parties[id] = nil
				for _, p in party.players do
					Ev:FireClient(p, "Queue", nil)
				end
				run(story, id, party.players)
			end
		end
	end
end)

----------------------------------------------------------------------
-- requests from clients
----------------------------------------------------------------------
local function equip(player, id)
	local pr = profiles[player]
	if type(id) ~= "string" or not F.List[id] or pr.busy then
		return
	end
	if not owns(pr, id) then
		return toast(player, "You don't own this fighter yet")
	end
	if pr.d.fighter ~= id then
		pr.d.fighter = id
		local cf = if pr.c then pr.c.root.CFrame - Vector3.new(0, 3 * pr.c.scale, 0) else nil
		toLobby(player)
		if cf and pr.c then
			pr.c.model:PivotTo(cf * CFrame.new(0, 3 * pr.c.scale + 0.2, 0))
		end
	end
	sync(player)
end

local actions = {}
function actions.Attack(player, c, dir)
	Combat.attack(c, dir)
end
function actions.Skill(player, c, dir, n)
	if type(n) == "number" then
		Combat.skill(c, n, dir)
	end
end
function actions.Ult(player, c, dir)
	Combat.ultimate(c, dir)
end
function actions.Dash(player, c, dir)
	Combat.dash(c, dir)
end

local menu = {}
function menu.Equip(player, id)
	equip(player, id)
end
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
	sync(player)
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
function menu.PvP(player)
	joinPvP(player)
end
function menu.Story(player, n)
	if type(n) == "number" then
		joinStory(player, n)
	end
end
function menu.Leave(player)
	leaveQueues(player)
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
	if menu[kind] then
		menu[kind](player, a)
	elseif pr.c and not pr.c.gone then
		if kind == "Emote" then
			Combat.send(pr.c.session, "Emote", pr.c.model)
		elseif kind == "Block" then
			Combat.block(pr.c, a == true)
		elseif actions[kind] and typeof(a) == "Vector3" and a == a and a.Magnitude < 10 then
			actions[kind](player, pr.c, a, b)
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
	for _, n in { "Trophies", "Level" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	local d, ok = Data.load(player.UserId)
	if not player.Parent or profiles[player] then
		return
	end
	local pr = { d = d, canSave = ok, passes = {}, c = nil, busy = false }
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
	toLobby(player)
	if not ok then
		toast(player, "Progress can't be saved right now")
	end
end

Players.PlayerAdded:Connect(added)
Players.PlayerRemoving:Connect(function(player)
	local pr = profiles[player]
	leaveQueues(player)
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

-- autosave + safety net for anyone who leaves the map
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
local portalAt = {}
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, c in Combat.list do
			local o = c.session.origin.Position
			if c.root.Position.Y < o.Y - 25 then
				local cf = CFrame.new(o + Vector3.new(0, 4 * c.scale, 12))
				c.model:PivotTo(cf)
				if c.player then
					Ev:FireClient(c.player, "Teleport", cf)
				end
			end
			if c.player and c.session == lobby then
				local near = nil
				if (c.root.Position - pvpPortal.Position).Magnitude < 10 then
					near = "pvp"
				elseif (c.root.Position - storyPortal.Position).Magnitude < 10 then
					near = "story"
				end
				if near ~= portalAt[c.player] then
					portalAt[c.player] = near
					if near == "pvp" then
						joinPvP(c.player)
					elseif near == "story" then
						Ev:FireClient(c.player, "OpenStory")
					end
				end
			end
		end
	end
end)
