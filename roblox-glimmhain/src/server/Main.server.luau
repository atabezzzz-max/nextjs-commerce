-- Glimmhain – Server
-- Spielprinzip: Glimmlinge im Shop kaufen -> auf eigenen Beeten wachsen lassen -> passives Einkommen.
-- Wetter-Events erzeugen wertvolle Mutationen. Andere Spieler können ausgewachsene Glimmlinge klauen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local CreatureBuilder = require(ReplicatedStorage.Shared.CreatureBuilder)

----------------------------------------------------------------------
-- Remotes
----------------------------------------------------------------------
local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = ReplicatedStorage

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = Remotes
	return r
end

local StateRemote = remote("State") -- Server -> Client: Münzen, Einkommen, Timer
local StockRemote = remote("Stock") -- Server -> Client: Shop-Bestand
local WeatherRemote = remote("Weather") -- Server -> Client: aktuelles Event
local NotifyRemote = remote("Notify") -- Server -> Client: Toast-Nachricht
local OpenShopRemote = remote("OpenShop") -- Server -> Client
local ActionRemote = remote("Action") -- Client -> Server: Buy / Lock / Rebirth / Daily
local FxRemote = remote("Fx") -- Server -> alle Clients: Effekte (Beschwörung, Mutation, …)

----------------------------------------------------------------------
-- Zustand
----------------------------------------------------------------------
local profiles = {} -- [player] = { data, canSave, passes, plot, models, lockUntil, lockCooldownUntil, bought, carrying }
local plots = {} -- Liste der Basen
local stockQty = {} -- [creatureId] = Anzahl pro Spieler in dieser Runde
local nextRestock = 0
local currentWeather = nil -- { def, endsAt }
local nextWeatherAt = 0

local trySteal -- wird weiter unten definiert

local function now()
	return workspace:GetServerTimeNow()
end

local function notify(player, text, color)
	NotifyRemote:FireClient(player, text, color)
end

local function notifyAll(text, color)
	NotifyRemote:FireAllClients(text, color)
end

----------------------------------------------------------------------
-- Map-Aufbau (komplett per Code, kein Place-File nötig)
----------------------------------------------------------------------
local Map = Instance.new("Folder")
Map.Name = "Map"
Map.Parent = workspace

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function label(parent, text, size, offset)
	local gui = Instance.new("BillboardGui")
	gui.Size = size or UDim2.fromOffset(220, 50)
	gui.StudsOffset = offset or Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.RichText = true
	t.Text = text
	t.Parent = gui
	return t
end

-- Boden
part({
	Name = "Ground",
	Size = Vector3.new(600, 2, 600),
	Position = Vector3.new(0, -1, 0),
	Color = Color3.fromRGB(40, 70, 55),
	Material = Enum.Material.Grass,
	Parent = Map,
})

-- Lobby + Shop in der Mitte
local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(14, 1, 14)
spawn.Position = Vector3.new(0, 0.5, -25)
spawn.Color = Color3.fromRGB(120, 90, 200)
spawn.Material = Enum.Material.Neon
spawn.Neutral = true
spawn.Parent = Map

local shopStand = part({
	Name = "Shop",
	Size = Vector3.new(24, 10, 10),
	Position = Vector3.new(0, 5, 0),
	Color = Color3.fromRGB(90, 50, 140),
	Material = Enum.Material.SmoothPlastic,
	Parent = Map,
})
part({
	Size = Vector3.new(28, 1.5, 14),
	Position = Vector3.new(0, 10.75, 0),
	Color = Color3.fromRGB(255, 200, 60),
	Material = Enum.Material.Neon,
	Parent = Map,
})
label(shopStand, "✨ GLIMMLING-SHOP ✨", UDim2.fromOffset(400, 80), Vector3.new(0, 9, 0))
local shopPrompt = Instance.new("ProximityPrompt")
shopPrompt.ActionText = "Shop öffnen"
shopPrompt.ObjectText = "Glimmlinge"
shopPrompt.HoldDuration = 0
shopPrompt.MaxActivationDistance = 14
shopPrompt.Parent = shopStand
shopPrompt.Triggered:Connect(function(player)
	OpenShopRemote:FireClient(player)
end)

-- Globale Bestenliste in der Lobby
local board = part({
	Name = "Leaderboard",
	Size = Vector3.new(22, 16, 1),
	CFrame = CFrame.new(0, 9, -48) * CFrame.Angles(0, math.pi, 0),
	Color = Color3.fromRGB(30, 22, 50),
	Material = Enum.Material.SmoothPlastic,
	Parent = Map,
})
local boardGui = Instance.new("SurfaceGui")
boardGui.Face = Enum.NormalId.Front
boardGui.CanvasSize = Vector2.new(440, 320)
boardGui.Parent = board
local boardText = Instance.new("TextLabel")
boardText.Size = UDim2.fromScale(1, 1)
boardText.BackgroundTransparency = 1
boardText.Font = Enum.Font.FredokaOne
boardText.TextColor3 = Color3.new(1, 1, 1)
boardText.TextScaled = true
boardText.RichText = true
boardText.Text = "🏆 TOP GLIMMHAINE 🏆\nwird geladen…"
boardText.Parent = boardGui

-- 8 Basen im Kreis
local PLOT_COUNT = 8
local PLOT_RADIUS = 150
local PLOT_SIZE = 64
local SLOT_COLS, SLOT_ROWS = 4, 3
local MAX_SLOTS = SLOT_COLS * SLOT_ROWS

for i = 1, PLOT_COUNT do
	local angle = (i - 1) / PLOT_COUNT * math.pi * 2
	local center = Vector3.new(math.cos(angle) * PLOT_RADIUS, 0, math.sin(angle) * PLOT_RADIUS)
	local facing = CFrame.lookAt(center, Vector3.new(0, 0, 0))

	local model = Instance.new("Model")
	model.Name = "Plot" .. i
	model.Parent = Map

	local floor = part({
		Name = "Floor",
		Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE),
		CFrame = facing * CFrame.new(0, 0.5, 0),
		Color = Color3.fromRGB(60, 45, 35),
		Material = Enum.Material.Ground,
		Parent = model,
	})
	model.PrimaryPart = floor

	local sign = part({
		Name = "Sign",
		Size = Vector3.new(16, 6, 1),
		CFrame = facing * CFrame.new(0, 4, -PLOT_SIZE / 2 + 2),
		Color = Color3.fromRGB(35, 25, 50),
		Parent = model,
	})
	local signText = label(sign, "Freie Basis", UDim2.fromOffset(300, 70), Vector3.new(0, 5, 0))

	local spawnPoint = facing * CFrame.new(0, 4, -PLOT_SIZE / 2 + 8)

	-- Schloss-Knopf
	local lockButton = part({
		Name = "LockButton",
		Size = Vector3.new(4, 1, 4),
		CFrame = facing * CFrame.new(10, 1.2, -PLOT_SIZE / 2 + 6),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Neon,
		Parent = model,
	})
	local lockLabel = label(lockButton, "🔓 Schloss", UDim2.fromOffset(160, 40), Vector3.new(0, 3, 0))
	local lockPrompt = Instance.new("ProximityPrompt")
	lockPrompt.ActionText = "Basis sperren"
	lockPrompt.HoldDuration = 0
	lockPrompt.Parent = lockButton

	-- Schutzschild (nur Optik, Durchsetzung passiert per Positions-Check)
	local shield = part({
		Name = "Shield",
		Size = Vector3.new(PLOT_SIZE, 24, PLOT_SIZE),
		CFrame = facing * CFrame.new(0, 12, 0),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})

	local slots = {}
	for r = 1, SLOT_ROWS do
		for c = 1, SLOT_COLS do
			local idx = (r - 1) * SLOT_COLS + c
			local x = (c - (SLOT_COLS + 1) / 2) * 13
			local z = (r - 1) * 14 - 4
			local pad = part({
				Name = "Slot" .. idx,
				Size = Vector3.new(9, 0.6, 9),
				CFrame = facing * CFrame.new(x, 1.3, z),
				Color = Color3.fromRGB(95, 70, 50),
				Material = Enum.Material.Mud,
				Parent = model,
			})
			slots[idx] = pad
		end
	end

	plots[i] = {
		model = model,
		floor = floor,
		owner = nil,
		signText = signText,
		spawnPoint = spawnPoint,
		lockButton = lockButton,
		lockLabel = lockLabel,
		lockPrompt = lockPrompt,
		shield = shield,
		creatures = (function()
			-- Ein Highlight pro Basis = schwarze Anime-Umrisslinie um alle Glimmlinge
			local holder = Instance.new("Model")
			holder.Name = "Creatures"
			holder.Parent = model
			local outline = Instance.new("Highlight")
			outline.FillTransparency = 1
			outline.OutlineColor = Color3.fromRGB(15, 5, 30)
			outline.OutlineTransparency = 0.1
			outline.DepthMode = Enum.HighlightDepthMode.Occluded
			outline.Parent = holder
			return holder
		end)(),
		slots = slots,
	}
end

-- Glimmling-Galerie in der Lobby: alle 12 Arten zum Bestaunen (animiert im Client)
do
	local galleryCenter = Vector3.new(0, 0, 8)
	local gallery = Instance.new("Model")
	gallery.Name = "Galerie"
	gallery.Parent = Map
	local gOutline = Instance.new("Highlight")
	gOutline.FillTransparency = 1
	gOutline.OutlineColor = Color3.fromRGB(15, 5, 30)
	gOutline.DepthMode = Enum.HighlightDepthMode.Occluded
	gOutline.Parent = gallery
	local n = #Config.Creatures
	for i, def in Config.Creatures do
		local a = math.rad(15 + (i - 1) / (n - 1) * 150)
		local pos = galleryCenter + Vector3.new(math.cos(a) * 40, 0, math.sin(a) * 40)
		local facing = CFrame.lookAt(pos, Vector3.new(galleryCenter.X, 0, galleryCenter.Z))
		local rarity = Config.Rarities[def.rarity]
		local pedestal = part({
			Name = "Pedestal",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 8, 8),
			CFrame = facing * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(40, 28, 70),
			Material = Enum.Material.Marble,
			Parent = gallery,
		})
		part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 8.6, 8.6),
			CFrame = facing * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = rarity.color,
			Material = Enum.Material.Neon,
			Parent = gallery,
		})
		local model = CreatureBuilder.Build(def, nil)
		model:PivotTo(facing * CFrame.new(0, 2.6 + rarity.size / 2, 0))
		model:SetAttribute("BasePivot", model:GetPivot())
		CollectionService:AddTag(model, "Glimmling")
		model.Parent = gallery
		local tag = label(pedestal, string.format('<font color="#%s">%s</font>\n%s · %s', rarity.color:ToHex(), def.id, rarity.label, def.style.title), UDim2.fromOffset(200, 50), Vector3.new(0, 3, 0))
		tag.Parent.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
		tag.Parent.StudsOffset = Vector3.new(0, -1, 0)
	end
	local title = part({
		Name = "GalleryTitle",
		Size = Vector3.new(1, 1, 1),
		Position = galleryCenter + Vector3.new(0, 18, 40),
		Transparency = 1,
		CanCollide = false,
		Parent = gallery,
	})
	label(title, "✨ GLIMMLING-GALERIE ✨", UDim2.fromOffset(500, 90), Vector3.new(0, 0, 0))
end

local function isInsidePlot(plot, position: Vector3)
	local localPos = plot.floor.CFrame:PointToObjectSpace(position)
	return math.abs(localPos.X) <= PLOT_SIZE / 2 and math.abs(localPos.Z) <= PLOT_SIZE / 2 and localPos.Y < 40
end

----------------------------------------------------------------------
-- Hilfsfunktionen Wirtschaft
----------------------------------------------------------------------
local function slotCount(profile)
	return Config.BaseSlots + (profile.passes.ExtraSlots and Config.ExtraSlotCount or 0)
end

local function multiplier(profile)
	local m = 1 + profile.data.rebirths * Config.RebirthBonus
	if profile.passes.VIP then
		m *= Config.VipMultiplier
	end
	return m
end

local function slotIncome(slot)
	local def = Config.CreatureById[slot.id]
	if not def or not slot.grown then
		return 0
	end
	local mut = slot.mut and Config.MutationById[slot.mut]
	return def.income * (mut and mut.mult or 1)
end

local function incomePerSecond(profile)
	local total = 0
	for _, slot in profile.data.slots do
		total += slotIncome(slot)
	end
	return total * multiplier(profile)
end

local function luckMultiplier(profile)
	local m = 1
	if profile.passes.LuckyCharm then
		m *= 2
	end
	if profile.data.luckUntil > os.time() then
		m *= 3
	end
	return m
end

local function rollMutation(profile, duringWeather)
	local luck = luckMultiplier(profile)
	-- Seltenste zuerst prüfen, damit die beste Mutation gewinnt
	local sorted = table.clone(Config.Mutations)
	table.sort(sorted, function(a, b)
		return a.mult > b.mult
	end)
	for _, m in sorted do
		local allowed = m.event == nil or (duringWeather and currentWeather and currentWeather.def.id == m.event)
		if allowed and math.random() < math.min(m.chance * luck, 0.95) then
			return m.id
		end
	end
	return nil
end

local function freeSlotIndex(profile)
	for i = 1, slotCount(profile) do
		if profile.data.slots[i] == nil then
			return i
		end
	end
	return nil
end

----------------------------------------------------------------------
-- Glimmling-Modelle (prozedural, keine Assets nötig)
----------------------------------------------------------------------
local function buildCreatureModel(def, mutId)
	return CreatureBuilder.Build(def, mutId)
end

local function fx(kind, pos, color, text, ownerId, rank)
	FxRemote:FireAllClients(kind, pos, color, text, ownerId, rank)
end

local function creatureText(def, slot, mult)
	local rarity = Config.Rarities[def.rarity]
	local mut = slot.mut and Config.MutationById[slot.mut]
	local mutText = mut and string.format('<font color="#%s">[%s]</font> ', mut.color:ToHex(), mut.label) or ""
	local head = string.format('%s<font color="#%s">%s</font>', mutText, rarity.color:ToHex(), def.id)
	if not slot.grown then
		local left = math.max(0, slot.growEnd - os.time())
		return head .. string.format("\n🌱 wächst… %ds", left)
	end
	return head .. string.format("\n💰 %s/s", Config.FormatNumber(slotIncome(slot) * mult))
end

-- Erzeugt/aktualisiert das sichtbare Modell für einen Slot
local function renderSlot(player, index)
	local profile = profiles[player]
	if not profile or not profile.plot then
		return
	end
	local pad = profile.plot.slots[index]
	local old = profile.models[index]
	if old then
		old.model:Destroy()
		profile.models[index] = nil
	end
	local slot = profile.data.slots[index]
	if not slot then
		return
	end
	local def = Config.CreatureById[slot.id]
	if not def then
		profile.data.slots[index] = nil
		return
	end

	local model = buildCreatureModel(def, slot.mut)
	local scale = slot.grown and 1 or 0.45
	model:ScaleTo(scale)
	model:PivotTo(pad.CFrame * CFrame.new(0, 0.3 + Config.Rarities[def.rarity].size * scale / 2, 0))
	model:SetAttribute("BasePivot", model:GetPivot())
	CollectionService:AddTag(model, "Glimmling") -- Client lässt getaggte Modelle schweben
	model.Parent = profile.plot.creatures

	local text = label(model.PrimaryPart, "", UDim2.fromOffset(200, 50), Vector3.new(0, 3 + Config.Rarities[def.rarity].size * scale / 2, 0))
	text.Text = creatureText(def, slot, multiplier(profile))

	if slot.grown then
		-- Besitzer: verkaufen | andere: klauen (Client blendet das jeweils andere aus)
		local sell = Instance.new("ProximityPrompt")
		sell.Name = "SellPrompt"
		sell.ActionText = "Verkaufen"
		sell.ObjectText = string.format("%s (%s 💰)", def.id, Config.FormatNumber(def.price * Config.SellFactor * ((slot.mut and Config.MutationById[slot.mut].mult) or 1)))
		sell.HoldDuration = 1
		sell:SetAttribute("OwnerId", player.UserId)
		sell:SetAttribute("Role", "Owner")
		sell.Parent = model.PrimaryPart

		local steal = Instance.new("ProximityPrompt")
		steal.Name = "StealPrompt"
		steal.ActionText = "Klauen!"
		steal.ObjectText = def.id
		steal.HoldDuration = Config.StealHoldTime
		steal.KeyboardKeyCode = Enum.KeyCode.F
		steal.RequiresLineOfSight = false
		sell.RequiresLineOfSight = false
		steal:SetAttribute("OwnerId", player.UserId)
		steal:SetAttribute("Role", "Other")
		steal.Parent = model.PrimaryPart

		sell.Triggered:Connect(function(who)
			if who ~= player then
				return
			end
			local s = profile.data.slots[index]
			if not s or not s.grown then
				return
			end
			local d = Config.CreatureById[s.id]
			local m = s.mut and Config.MutationById[s.mut]
			local value = math.floor(d.price * Config.SellFactor * (m and m.mult or 1))
			local sellPos = profile.plot.slots[index].Position
			profile.data.slots[index] = nil
			profile.data.coins += value
			renderSlot(player, index)
			fx("Sell", sellPos, Color3.fromRGB(255, 210, 60), nil, player.UserId, d.rank)
			notify(player, string.format("%s verkauft für %s 💰", d.id, Config.FormatNumber(value)))
		end)

		steal.Triggered:Connect(function(thief)
			trySteal(thief, player, index)
		end)
	end

	profile.models[index] = { model = model, text = text }
end

local function renderAllSlots(player)
	local profile = profiles[player]
	for i = 1, MAX_SLOTS do
		renderSlot(player, i)
		local pad = profile.plot.slots[i]
		local unlocked = i <= slotCount(profile)
		pad.Color = unlocked and Color3.fromRGB(95, 70, 50) or Color3.fromRGB(30, 30, 35)
		local existing = pad:FindFirstChild("LockedLabel")
		if existing then
			existing:Destroy()
		end
		if not unlocked then
			local l = label(pad, "🔒 +4 Beete (Gamepass)", UDim2.fromOffset(160, 40), Vector3.new(0, 2, 0))
			l.Parent.Name = "LockedLabel"
		end
	end
end

----------------------------------------------------------------------
-- Shop / Restock
----------------------------------------------------------------------
local function sendStock(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local remaining = {}
	for id, qty in stockQty do
		remaining[id] = math.max(0, qty - (profile.bought[id] or 0))
	end
	StockRemote:FireClient(player, remaining, nextRestock)
end

local function restock(byPlayer)
	table.clear(stockQty)
	for _, c in Config.Creatures do
		if math.random() < c.stockChance then
			stockQty[c.id] = math.random(c.stock[1], c.stock[2])
		end
	end
	nextRestock = now() + Config.RestockInterval
	for player, profile in profiles do
		table.clear(profile.bought)
		sendStock(player)
	end
	-- Seltene Ware ankündigen -> alle rennen zum Shop
	for _, c in Config.Creatures do
		if stockQty[c.id] and (c.rarity == "Legendary" or c.rarity == "Mythic" or c.rarity == "Secret") then
			notifyAll(string.format("🔥 %s ist im Shop! (%s)", c.id, Config.Rarities[c.rarity].label), Config.Rarities[c.rarity].color)
		end
	end
	if byPlayer then
		notifyAll(byPlayer.DisplayName .. " hat den Shop für alle aufgefüllt! 🎁", Color3.fromRGB(255, 220, 80))
	end
end

local function buy(player, creatureId)
	local profile = profiles[player]
	local def = Config.CreatureById[creatureId]
	if not profile or not def then
		return
	end
	local remaining = (stockQty[creatureId] or 0) - (profile.bought[creatureId] or 0)
	if remaining <= 0 then
		return notify(player, "Ausverkauft! Warte auf den nächsten Restock.")
	end
	if profile.data.coins < def.price then
		return notify(player, "Nicht genug Münzen.")
	end
	local idx = freeSlotIndex(profile)
	if not idx then
		return notify(player, "Alle Beete voll! Verkaufe etwas oder hol dir +4 Beete.")
	end
	profile.data.coins -= def.price
	profile.bought[creatureId] = (profile.bought[creatureId] or 0) + 1
	profile.data.slots[idx] = { id = def.id, growEnd = os.time() + def.growTime, grown = false }
	renderSlot(player, idx)
	sendStock(player)
	fx("Summon", profile.plot.slots[idx].Position, def.style and def.style.accent or Color3.new(1, 1, 1), nil, player.UserId, def.rank)
	notify(player, def.id .. " gepflanzt! 🌱")
end

----------------------------------------------------------------------
-- Wetter-Events
----------------------------------------------------------------------
local defaultAmbient = Lighting.Ambient
local weatherColors = {
	Gewitter = Color3.fromRGB(90, 90, 140),
	Sternenregen = Color3.fromRGB(120, 80, 200),
	Blutmond = Color3.fromRGB(170, 20, 30),
}

local function startWeather(def, byPlayer)
	if not def then
		local total = 0
		for _, w in Config.Weather do
			total += w.weight
		end
		local roll = math.random() * total
		for _, w in Config.Weather do
			roll -= w.weight
			if roll <= 0 then
				def = w
				break
			end
		end
	end
	currentWeather = { def = def, endsAt = now() + def.duration }
	nextWeatherAt = currentWeather.endsAt + Config.WeatherInterval
	Lighting.Ambient = weatherColors[def.id] or defaultAmbient
	WeatherRemote:FireAllClients(def.id, def.label, currentWeather.endsAt)
	local by = byPlayer and (" – beschworen von " .. byPlayer.DisplayName) or ""
	notifyAll(def.label .. " hat begonnen! Wachsende Glimmlinge können mutieren!" .. by, weatherColors[def.id])
end

local function endWeather()
	currentWeather = nil
	Lighting.Ambient = defaultAmbient
	WeatherRemote:FireAllClients(nil, nil, nextWeatherAt)
end

----------------------------------------------------------------------
-- Klauen
----------------------------------------------------------------------
local function clearCarry(thief, returnToOwner)
	local tp = profiles[thief]
	local carry = tp and tp.carrying
	if not carry then
		return
	end
	tp.carrying = nil
	if carry.model then
		carry.model:Destroy()
	end
	local hum = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16
	end
	if returnToOwner then
		local op = profiles[carry.owner]
		if op then
			local idx = op.data.slots[carry.index] == nil and carry.index or freeSlotIndex(op)
			if idx then
				op.data.slots[idx] = carry.slot
				renderSlot(carry.owner, idx)
			end
			notify(carry.owner, "Dein " .. carry.slot.id .. " ist zurück! 🛡️")
		end
	end
end

trySteal = function(thief, owner, index)
	if thief == owner then
		return
	end
	local tp, op = profiles[thief], profiles[owner]
	if not tp or not op or tp.carrying then
		return
	end
	if op.lockUntil > now() then
		return notify(thief, "Diese Basis ist gesperrt! 🔒")
	end
	local slot = op.data.slots[index]
	if not slot or not slot.grown then
		return
	end
	local char = thief.Character
	local head = char and char:FindFirstChild("Head")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not head or not hum or hum.Health <= 0 then
		return
	end

	op.data.slots[index] = nil
	renderSlot(owner, index)

	local def = Config.CreatureById[slot.id]
	local model = buildCreatureModel(def, slot.mut)
	model:ScaleTo(0.6)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= model.PrimaryPart then
			local w = Instance.new("WeldConstraint")
			w.Part0 = model.PrimaryPart
			w.Part1 = p
			w.Parent = p
		end
	end
	model:PivotTo(head.CFrame * CFrame.new(0, 2.5, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = model.PrimaryPart
	weld.Parent = model.PrimaryPart
	model.Parent = char

	hum.WalkSpeed = Config.StealCarrySpeed
	tp.carrying = { owner = owner, index = index, slot = slot, model = model, startedAt = now() }
	notify(thief, "Lauf zu deiner Basis! 🏃 Lass dich nicht vom Besitzer berühren!")
	notify(owner, "⚠️ " .. thief.DisplayName .. " klaut deinen " .. def.id .. "! Fang ihn!", Color3.fromRGB(255, 80, 80))
end

local function updateCarries()
	for thief, tp in profiles do
		local carry = tp.carrying
		if carry then
			local char = thief.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local ownerRoot = carry.owner.Character and carry.owner.Character:FindFirstChild("HumanoidRootPart")
			if not root or not hum or hum.Health <= 0 or not profiles[carry.owner] then
				clearCarry(thief, true)
			elseif now() - carry.startedAt > Config.StealTimeout then
				notify(thief, "Zu langsam! Der Glimmling ist zurückgelaufen.")
				clearCarry(thief, true)
			elseif ownerRoot and (ownerRoot.Position - root.Position).Magnitude < 7 then
				notify(thief, "Erwischt! 😵")
				clearCarry(thief, true)
			elseif tp.plot and isInsidePlot(tp.plot, root.Position) then
				local idx = freeSlotIndex(tp)
				if idx then
					local slot = carry.slot
					clearCarry(thief, false)
					tp.data.slots[idx] = slot
					tp.data.stolen += 1
					renderSlot(thief, idx)
					notify(thief, "Erfolgreich geklaut: " .. slot.id .. "! 💎", Color3.fromRGB(120, 255, 120))
					fx("Steal", tp.plot.slots[idx].Position, Color3.fromRGB(255, 60, 60), nil, thief.UserId, 1)
					notifyAll(thief.DisplayName .. " hat einen " .. slot.id .. " von " .. carry.owner.DisplayName .. " geklaut!")
				end
			end
		end
	end
end

----------------------------------------------------------------------
-- Schloss
----------------------------------------------------------------------
local function activateLock(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local t = now()
	if profile.lockCooldownUntil > t then
		return notify(player, string.format("Schloss lädt noch %ds", math.ceil(profile.lockCooldownUntil - t)))
	end
	local duration = profile.passes.SuperLock and Config.SuperLockDuration or Config.LockDuration
	profile.lockUntil = t + duration
	profile.lockCooldownUntil = profile.lockUntil + Config.LockCooldown
	notify(player, string.format("Basis für %ds gesperrt 🔒", duration))
end

for _, plot in plots do
	plot.lockPrompt.Triggered:Connect(function(player)
		if plot.owner == player then
			activateLock(player)
		end
	end)
end

local function updatePlots()
	local t = now()
	for owner, profile in profiles do
		local plot = profile.plot
		if plot then
			local locked = profile.lockUntil > t
			plot.shield.Transparency = locked and 0.6 or 1
			if locked then
				plot.lockLabel.Text = string.format("🔒 %ds", math.ceil(profile.lockUntil - t))
				-- Fremde hinauswerfen
				for _, other in Players:GetPlayers() do
					if other ~= owner then
						local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
						if root and isInsidePlot(plot, root.Position) then
							other.Character:PivotTo(CFrame.new(spawn.Position + Vector3.new(0, 4, 0)))
							notify(other, "Diese Basis ist gesperrt! 🔒")
						end
					end
				end
			elseif profile.lockCooldownUntil > t then
				plot.lockLabel.Text = string.format("⏳ %ds", math.ceil(profile.lockCooldownUntil - t))
			else
				plot.lockLabel.Text = "🔓 Bereit"
			end
		end
	end
end

----------------------------------------------------------------------
-- Rebirth & Tagesbonus
----------------------------------------------------------------------
local function rebirth(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local cost = Config.RebirthCost(profile.data.rebirths)
	if profile.data.coins < cost then
		return notify(player, "Du brauchst " .. Config.FormatNumber(cost) .. " Münzen für einen Rebirth.")
	end
	clearCarry(player, true)
	profile.data.coins = Config.StartCoins
	profile.data.slots = {}
	profile.data.rebirths += 1
	renderAllSlots(player)
	local rroot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if rroot then
		fx("Rebirth", rroot.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 210, 60), nil, player.UserId, 7)
	end
	notifyAll(string.format("🌟 %s hat Rebirth %d erreicht!", player.DisplayName, profile.data.rebirths), Color3.fromRGB(255, 200, 60))
end

local function dailyReady(profile)
	return os.time() - profile.data.daily.last >= 20 * 3600
end

local function claimDaily(player)
	local profile = profiles[player]
	if not profile or not dailyReady(profile) then
		return
	end
	local d = profile.data.daily
	if os.time() - d.last > 48 * 3600 then
		d.streak = 0 -- Serie gerissen
	end
	d.streak += 1
	d.last = os.time()
	local reward = Config.DailyBase * math.min(d.streak, 7) * (1 + profile.data.rebirths)
	reward = math.max(reward, math.floor(incomePerSecond(profile) * 120))
	profile.data.coins += reward
	notify(player, string.format("Tag %d: +%s Münzen! Komm morgen wieder 🔥", d.streak, Config.FormatNumber(reward)), Color3.fromRGB(255, 200, 60))
end

ActionRemote.OnServerEvent:Connect(function(player, action, arg)
	if type(action) ~= "string" then
		return
	end
	if action == "Buy" and type(arg) == "string" then
		buy(player, arg)
	elseif action == "Lock" then
		activateLock(player)
	elseif action == "Rebirth" then
		rebirth(player)
	elseif action == "Daily" then
		claimDaily(player)
	elseif action == "GetStock" then
		sendStock(player)
	end
end)

----------------------------------------------------------------------
-- Monetarisierung
----------------------------------------------------------------------
local function checkPasses(player, profile)
	for name, id in Config.GamePasses do
		if id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
			profile.passes[name] = ok and owns or false
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local profile = profiles[player]
	if not purchased or not profile then
		return
	end
	for name, id in Config.GamePasses do
		if id == passId then
			profile.passes[name] = true
			notify(player, "Danke für deinen Kauf: " .. Config.ShopTexts[name].name .. "! 💜", Color3.fromRGB(255, 200, 60))
			if name == "ExtraSlots" then
				renderAllSlots(player)
			end
		end
	end
end)

local productHandlers = {
	CoinsSmall = function(player, profile)
		local amount = math.max(1000, math.floor(incomePerSecond(profile) * 600))
		profile.data.coins += amount
		notify(player, "+" .. Config.FormatNumber(amount) .. " Münzen!")
	end,
	CoinsBig = function(player, profile)
		local amount = math.max(10000, math.floor(incomePerSecond(profile) * 3600))
		profile.data.coins += amount
		notify(player, "+" .. Config.FormatNumber(amount) .. " Münzen!")
	end,
	Restock = function(player)
		restock(player)
	end,
	Weather = function(player)
		if currentWeather then
			currentWeather.endsAt += 120 -- läuft schon: verlängern
			WeatherRemote:FireAllClients(currentWeather.def.id, currentWeather.def.label, currentWeather.endsAt)
			notifyAll(player.DisplayName .. " hat das Wetter-Event verlängert! ⏳")
		else
			startWeather(nil, player)
		end
	end,
	GrowAll = function(player, profile)
		for i, slot in profile.data.slots do
			if not slot.grown then
				slot.growEnd = os.time()
			end
		end
		notify(player, "Turbo-Dünger wirkt! 🌿")
	end,
	LuckPotion = function(player, profile)
		profile.data.luckUntil = math.max(os.time(), profile.data.luckUntil) + 900
		notify(player, "Glückstrank aktiv: 3x Mutations-Chance für 15 Min! 🍀")
	end,
}

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and profiles[player]
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox versucht es später erneut
	end
	if table.find(profile.data.receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local handler
	for name, id in Config.DevProducts do
		if id == info.ProductId then
			handler = productHandlers[name]
		end
	end
	if not handler then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, err = pcall(handler, player, profile)
	if not ok then
		warn("[Kauf] Fehler:", err)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(profile.data.receipts, info.PurchaseId)
	while #profile.data.receipts > 50 do
		table.remove(profile.data.receipts, 1)
	end
	if profile.canSave then
		task.spawn(DataService.Save, player.UserId, profile.data)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

----------------------------------------------------------------------
-- Spieler beitreten / verlassen
----------------------------------------------------------------------
local function setupLeaderstats(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player
	local coins = Instance.new("StringValue")
	coins.Name = "Münzen"
	coins.Parent = ls
	local rb = Instance.new("IntValue")
	rb.Name = "Rebirths"
	rb.Parent = ls
end

local function onPlayerAdded(player)
	local data, canSave = DataService.Load(player.UserId)
	if not player.Parent then
		return
	end
	local profile = {
		data = data,
		canSave = canSave,
		passes = {},
		plot = nil,
		models = {},
		lockUntil = 0,
		lockCooldownUntil = 0,
		bought = {},
		carrying = nil,
	}
	profiles[player] = profile
	checkPasses(player, profile)
	setupLeaderstats(player)

	for _, plot in plots do
		if plot.owner == nil then
			plot.owner = player
			profile.plot = plot
			plot.signText.Text = (profile.passes.VIP and "👑 " or "") .. player.DisplayName .. "s Glimmhain"
			break
		end
	end

	-- Offline-Wachstum: Was offline ausgewachsen ist, mutiert ohne Wetter-Bonus
	for _, slot in data.slots do
		if not slot.grown and slot.growEnd <= os.time() then
			slot.grown = true
			slot.mut = rollMutation(profile, false)
		end
	end
	if data.lastSeen > 0 then
		local away = math.min(os.time() - data.lastSeen, Config.OfflineMaxSeconds)
		local earned = math.floor(incomePerSecond(profile) * away * Config.OfflineRate)
		if earned > 0 then
			data.coins += earned
			task.delay(3, notify, player, "Willkommen zurück! Offline verdient: " .. Config.FormatNumber(earned) .. " 💰", Color3.fromRGB(255, 200, 60))
		end
	end
	if not canSave then
		task.delay(4, notify, player, "⚠️ Daten konnten nicht geladen werden – Fortschritt wird diesmal nicht gespeichert.", Color3.fromRGB(255, 80, 80))
	end

	if profile.plot then
		renderAllSlots(player)
	else
		notify(player, "Server ist voll – du kannst zuschauen.")
	end

	player.CharacterAdded:Connect(function(char)
		if profile.plot then
			task.defer(function()
				char:PivotTo(profile.plot.spawnPoint)
			end)
		end
	end)
	if player.Character and profile.plot then
		player.Character:PivotTo(profile.plot.spawnPoint)
	end

	sendStock(player)
	if currentWeather then
		WeatherRemote:FireClient(player, currentWeather.def.id, currentWeather.def.label, currentWeather.endsAt)
	else
		WeatherRemote:FireClient(player, nil, nil, nextWeatherAt)
	end
end

local function onPlayerRemoving(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	clearCarry(player, true)
	-- Was gerade von diesem Spieler geklaut wird, geht vor dem Speichern an ihn zurück
	for thief, tp in profiles do
		if tp.carrying and tp.carrying.owner == player then
			clearCarry(thief, true)
			notify(thief, "Der Besitzer ist gegangen – der Glimmling ist zurückgelaufen.")
		end
	end
	if profile.plot then
		for _, m in profile.models do
			m.model:Destroy()
		end
		profile.plot.owner = nil
		profile.plot.signText.Text = "Freie Basis"
		profile.plot.shield.Transparency = 1
		profile.plot.lockLabel.Text = "🔓 Schloss"
	end
	if profile.canSave then
		DataService.Save(player.UserId, profile.data)
	end
	profiles[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

game:BindToClose(function()
	for player, profile in profiles do
		if profile.canSave then
			task.spawn(DataService.Save, player.UserId, profile.data)
		end
	end
	task.wait(3)
end)

----------------------------------------------------------------------
-- Haupt-Schleifen
----------------------------------------------------------------------
restock()
nextWeatherAt = now() + 180 -- erstes Event nach 3 Minuten

-- Jede Sekunde: Einkommen, Wachstum, UI-State, Timer
task.spawn(function()
	while true do
		task.wait(1)
		local t = now()
		if t >= nextRestock then
			restock()
		end
		if currentWeather and t >= currentWeather.endsAt then
			endWeather()
		elseif not currentWeather and t >= nextWeatherAt then
			startWeather()
		end

		for player, profile in profiles do
			local mult = multiplier(profile)
			for i, slot in profile.data.slots do
				if not slot.grown and slot.growEnd <= os.time() then
					slot.grown = true
					slot.mut = rollMutation(profile, true)
					renderSlot(player, i)
					local padPos = profile.plot.slots[i].Position
					local sdef = Config.CreatureById[slot.id]
					if slot.mut then
						local m = Config.MutationById[slot.mut]
						fx("Mutation", padPos, m.color, string.upper(m.label), player.UserId, sdef.rank)
					else
						fx("Mature", padPos, sdef.style and sdef.style.accent or Color3.new(1, 1, 1), nil, player.UserId, sdef.rank)
					end
					if slot.mut then
						notify(player, string.format("✨ Dein %s ist %s mutiert!", slot.id, Config.MutationById[slot.mut].label), Config.MutationById[slot.mut].color)
					end
				else
					local m = profile.models[i]
					local def = Config.CreatureById[slot.id]
					if m and def then
						m.text.Text = creatureText(def, slot, mult)
					end
				end
			end
			local income = incomePerSecond(profile)
			profile.data.coins += income
			profile.data.totalEarned += income

			local ls = player:FindFirstChild("leaderstats")
			if ls then
				ls["Münzen"].Value = Config.FormatNumber(profile.data.coins)
				ls.Rebirths.Value = profile.data.rebirths
			end
			StateRemote:FireClient(player, {
				coins = profile.data.coins,
				income = income,
				multiplier = mult,
				rebirths = profile.data.rebirths,
				rebirthCost = Config.RebirthCost(profile.data.rebirths),
				lockUntil = profile.lockUntil,
				lockCooldownUntil = profile.lockCooldownUntil,
				luckLeft = math.max(0, profile.data.luckUntil - os.time()),
				dailyReady = dailyReady(profile),
				streak = profile.data.daily.streak,
				carrying = profile.carrying ~= nil,
				passes = profile.passes,
			})
		end
	end
end)

-- Schneller Takt für Klau- und Schloss-Logik
task.spawn(function()
	while true do
		task.wait(0.2)
		updateCarries()
		updatePlots()
	end
end)

-- Globale Bestenliste (über alle Server) alle 2 Minuten aktualisieren
local okOrdered, orderedStore = pcall(function()
	return DataStoreService:GetOrderedDataStore("Glimmhain_TopEarned_v1")
end)
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = ok and name or ("#" .. userId)
	return nameCache[userId]
end
task.spawn(function()
	if not okOrdered then
		boardText.Text = "🏆 TOP GLIMMHAINE 🏆\n(Bestenliste nur im veröffentlichten Spiel)"
		return
	end
	while true do
		for player, profile in profiles do
			if profile.canSave then
				local value = math.floor(math.min(profile.data.totalEarned, 9e15))
				pcall(orderedStore.SetAsync, orderedStore, tostring(player.UserId), value)
			end
		end
		local ok, pages = pcall(orderedStore.GetSortedAsync, orderedStore, false, 10)
		if ok then
			local lines = { '<font color="#FFC83C">🏆 TOP GLIMMHAINE 🏆</font>' }
			for rank, entry in pages:GetCurrentPage() do
				table.insert(lines, string.format("%d. %s – %s 💰", rank, nameOf(tonumber(entry.key)), Config.FormatNumber(entry.value)))
			end
			if #lines == 1 then
				table.insert(lines, "Noch keine Einträge – sei der Erste!")
			end
			boardText.Text = table.concat(lines, "\n")
		else
			boardText.Text = "🏆 TOP GLIMMHAINE 🏆\n(Bestenliste nur im veröffentlichten Spiel)"
		end
		task.wait(120)
	end
end)

-- Autosave alle 2 Minuten
task.spawn(function()
	while true do
		task.wait(120)
		for player, profile in profiles do
			if profile.canSave then
				task.spawn(DataService.Save, player.UserId, profile.data)
			end
		end
	end
end)
