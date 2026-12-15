-- Glimmhain – Client-Oberfläche (komplett per Code erstellt)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

local state = { coins = 0, income = 0, multiplier = 1, rebirths = 0, rebirthCost = 0, passes = {} }
local stock, nextRestock = {}, 0
local weatherLabelText, weatherEndsAt = nil, 0

----------------------------------------------------------------------
-- UI-Bausteine
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "GlimmhainUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local FONT = Enum.Font.FredokaOne

local function corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = inst
end

local function stroke(inst, color, t)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.new(0, 0, 0)
	s.Thickness = t or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
end

local function text(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.RichText = true
	for k, v in props do
		l[k] = v
	end
	l.Parent = parent
	return l
end

local function button(parent, props, onClick)
	local b = Instance.new("TextButton")
	b.Font = FONT
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.AutoButtonColor = true
	b.BackgroundColor3 = Color3.fromRGB(120, 80, 220)
	for k, v in props do
		b[k] = v
	end
	corner(b, 10)
	stroke(b, Color3.fromRGB(20, 10, 40), 2)
	b.Parent = parent
	b.MouseButton1Click:Connect(onClick)
	return b
end

local function panel(name, size)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = Color3.fromRGB(30, 22, 50)
	f.Visible = false
	f.Parent = gui
	corner(f, 16)
	stroke(f, Color3.fromRGB(255, 200, 60), 3)
	local ratio = Instance.new("UISizeConstraint")
	ratio.MaxSize = Vector2.new(620, 520)
	ratio.Parent = f
	button(f, {
		Text = "X",
		Size = UDim2.fromOffset(36, 36),
		Position = UDim2.new(1, -44, 0, 8),
		BackgroundColor3 = Color3.fromRGB(220, 60, 70),
	}, function()
		f.Visible = false
	end)
	return f
end

----------------------------------------------------------------------
-- HUD
----------------------------------------------------------------------
local hud = Instance.new("Frame")
hud.Size = UDim2.fromOffset(260, 92)
hud.Position = UDim2.fromOffset(12, 60)
hud.BackgroundColor3 = Color3.fromRGB(30, 22, 50)
hud.BackgroundTransparency = 0.15
hud.Parent = gui
corner(hud, 14)
stroke(hud, Color3.fromRGB(255, 200, 60), 2)

local coinsLabel = text(hud, { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left, Text = "💰 0" })
local incomeLabel = text(hud, { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 44), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(140, 255, 140), Text = "+0/s" })
local multLabel = text(hud, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 66), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 220, 120), Text = "x1" })

-- Wetter-Banner oben Mitte
local banner = text(gui, {
	Size = UDim2.fromOffset(420, 40),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Text = "",
	BackgroundTransparency = 0.3,
	BackgroundColor3 = Color3.fromRGB(30, 22, 50),
})
corner(banner, 12)

-- Knöpfe links
local sideButtons = Instance.new("Frame")
sideButtons.BackgroundTransparency = 1
sideButtons.Size = UDim2.fromOffset(150, 330)
sideButtons.Position = UDim2.fromOffset(12, 165)
sideButtons.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = sideButtons

local shopPanel = panel("Shop", UDim2.fromScale(0.6, 0.75))
local robuxPanel = panel("Robux", UDim2.fromScale(0.6, 0.75))

local function openOnly(p)
	shopPanel.Visible = false
	robuxPanel.Visible = false
	p.Visible = true
end

button(sideButtons, { Text = "🛒 Shop", Size = UDim2.fromOffset(150, 46) }, function()
	Remotes.Action:FireServer("GetStock")
	openOnly(shopPanel)
end)
button(sideButtons, { Text = "💎 Robux-Shop", Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(0, 170, 90) }, function()
	openOnly(robuxPanel)
end)
local lockBtn = button(sideButtons, { Text = "🔒 Sperren", Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(40, 140, 220) }, function()
	Remotes.Action:FireServer("Lock")
end)
local rebirthBtn = button(sideButtons, { Text = "🌟 Rebirth", Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(220, 150, 30) }, function()
	Remotes.Action:FireServer("Rebirth")
end)
local dailyBtn = button(sideButtons, { Text = "🎁 Tagesbonus", Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(220, 70, 140) }, function()
	Remotes.Action:FireServer("Daily")
end)

----------------------------------------------------------------------
-- Glimmling-Shop
----------------------------------------------------------------------
text(shopPanel, { Size = UDim2.new(1, -60, 0, 40), Position = UDim2.fromOffset(16, 8), Text = "✨ Glimmling-Shop", TextXAlignment = Enum.TextXAlignment.Left })
local restockLabel = text(shopPanel, { Size = UDim2.new(1, -32, 0, 22), Position = UDim2.fromOffset(16, 48), Text = "", TextColor3 = Color3.fromRGB(255, 220, 120), TextXAlignment = Enum.TextXAlignment.Left })

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -32, 1, -112)
list.Position = UDim2.fromOffset(16, 76)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = shopPanel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

-- Transparenz: Chance, dass ein Glimmling beim Restock erscheint (Shop kostet nur Ingame-Münzen)
text(shopPanel, {
	Size = UDim2.new(1, -32, 0, 22),
	Position = UDim2.new(0, 16, 1, -30),
	Text = "Prozent = Chance, beim nächsten Restock im Shop zu sein",
	TextColor3 = Color3.fromRGB(180, 170, 210),
})

local rows = {}
for _, def in Config.Creatures do
	local rarity = Config.Rarities[def.rarity]
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 54)
	row.LayoutOrder = def.order
	row.BackgroundColor3 = Color3.fromRGB(45, 35, 75)
	row.Parent = list
	corner(row, 10)
	stroke(row, rarity.color, 2)

	text(row, {
		Size = UDim2.new(0.42, 0, 0, 28),
		Position = UDim2.fromOffset(10, 2),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format('<font color="#%s">%s</font>', rarity.color:ToHex(), def.id),
	})
	text(row, {
		Size = UDim2.new(0.42, 0, 0, 20),
		Position = UDim2.fromOffset(10, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 190, 220),
		Text = string.format("%s · %s/s · %d%%", rarity.label, Config.FormatNumber(def.income), math.floor(def.stockChance * 100 + 0.5)),
	})
	local stockLabel = text(row, { Size = UDim2.new(0.2, 0, 0, 30), Position = UDim2.new(0.44, 0, 0, 12), Text = "" })
	local buyBtn = button(row, {
		Size = UDim2.new(0.32, 0, 0, 40),
		Position = UDim2.new(0.66, 0, 0, 7),
		Text = "💰 " .. Config.FormatNumber(def.price),
		BackgroundColor3 = Color3.fromRGB(0, 170, 90),
	}, function()
		Remotes.Action:FireServer("Buy", def.id)
	end)
	rows[def.id] = { stock = stockLabel, buy = buyBtn }
end

local function refreshShop()
	for id, r in rows do
		local qty = stock[id] or 0
		r.stock.Text = qty > 0 and ("x" .. qty) or "–"
		r.stock.TextColor3 = qty > 0 and Color3.fromRGB(140, 255, 140) or Color3.fromRGB(150, 150, 150)
		local affordable = state.coins >= Config.CreatureById[id].price
		r.buy.BackgroundColor3 = (qty > 0 and affordable) and Color3.fromRGB(0, 170, 90) or Color3.fromRGB(90, 90, 100)
	end
end

----------------------------------------------------------------------
-- Robux-Shop
----------------------------------------------------------------------
text(robuxPanel, { Size = UDim2.new(1, -60, 0, 40), Position = UDim2.fromOffset(16, 8), Text = "💎 Robux-Shop", TextXAlignment = Enum.TextXAlignment.Left })
local rlist = Instance.new("ScrollingFrame")
rlist.Size = UDim2.new(1, -32, 1, -64)
rlist.Position = UDim2.fromOffset(16, 56)
rlist.BackgroundTransparency = 1
rlist.ScrollBarThickness = 6
rlist.AutomaticCanvasSize = Enum.AutomaticSize.Y
rlist.CanvasSize = UDim2.new()
rlist.Parent = robuxPanel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -6, 0, 90)
grid.CellPadding = UDim2.fromOffset(6, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = rlist

local passOrder = { "VIP", "ExtraSlots", "LuckyCharm", "SuperLock" }
local productOrder = { "Weather", "Restock", "CoinsBig", "CoinsSmall", "LuckPotion", "GrowAll" }
local passButtons = {}

local function shopCard(key, isPass, order)
	local info = Config.ShopTexts[key]
	local id = isPass and Config.GamePasses[key] or Config.DevProducts[key]
	local card = button(rlist, {
		Text = "",
		LayoutOrder = order,
		BackgroundColor3 = isPass and Color3.fromRGB(60, 40, 110) or Color3.fromRGB(35, 80, 60),
	}, function()
		if id == 0 then
			warn("[Glimmhain] ID für " .. key .. " fehlt in Config.luau")
			return
		end
		if isPass then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end)
	text(card, { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 6), Text = (isPass and "⭐ " or "⚡ ") .. info.name })
	text(card, { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 38), Text = info.desc, TextColor3 = Color3.fromRGB(210, 210, 230) })
	local price = text(card, { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 62), Text = id == 0 and "(ID fehlt)" or "…", TextColor3 = Color3.fromRGB(140, 255, 140) })
	if id ~= 0 then
		task.spawn(function()
			local ok, data = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
			if ok and data and data.PriceInRobux then
				price.Text = "R$ " .. data.PriceInRobux
			end
		end)
	end
	if isPass then
		passButtons[key] = price
	end
end

for i, k in passOrder do
	shopCard(k, true, i)
end
for i, k in productOrder do
	shopCard(k, false, 10 + i)
end

----------------------------------------------------------------------
-- Benachrichtigungen
----------------------------------------------------------------------
local toastHolder = Instance.new("Frame")
toastHolder.BackgroundTransparency = 1
toastHolder.Size = UDim2.fromOffset(460, 300)
toastHolder.AnchorPoint = Vector2.new(0.5, 1)
toastHolder.Position = UDim2.new(0.5, 0, 1, -110)
toastHolder.Parent = gui
local toastLayout = Instance.new("UIListLayout")
toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.Padding = UDim.new(0, 4)
toastLayout.Parent = toastHolder

Remotes.Notify.OnClientEvent:Connect(function(msg, color)
	local t = text(toastHolder, {
		Size = UDim2.fromOffset(460, 34),
		Text = msg,
		TextColor3 = color or Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 15, 35),
		BackgroundTransparency = 0.25,
	})
	corner(t, 8)
	task.delay(4, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		t:Destroy()
	end)
end)

----------------------------------------------------------------------
-- Server-Daten empfangen
----------------------------------------------------------------------
Remotes.State.OnClientEvent:Connect(function(s)
	state = s
	coinsLabel.Text = "💰 " .. Config.FormatNumber(s.coins)
	incomeLabel.Text = "+" .. Config.FormatNumber(s.income) .. "/s"
	local extra = s.luckLeft > 0 and string.format("  🍀 %d:%02d", s.luckLeft // 60, s.luckLeft % 60) or ""
	multLabel.Text = string.format("x%.1f Einkommen · Rebirth %d%s", s.multiplier, s.rebirths, extra)
	rebirthBtn.Text = "🌟 Rebirth (" .. Config.FormatNumber(s.rebirthCost) .. ")"
	dailyBtn.Text = s.dailyReady and "🎁 Tagesbonus!" or ("🔥 Serie: " .. s.streak)
	dailyBtn.BackgroundColor3 = s.dailyReady and Color3.fromRGB(220, 70, 140) or Color3.fromRGB(90, 70, 110)
	for key, label in passButtons do
		if s.passes[key] then
			label.Text = "✅ Besitzt du"
		end
	end
	if shopPanel.Visible then
		refreshShop()
	end
end)

Remotes.Stock.OnClientEvent:Connect(function(s, nxt)
	stock, nextRestock = s, nxt
	refreshShop()
end)

Remotes.OpenShop.OnClientEvent:Connect(function()
	openOnly(shopPanel)
	refreshShop()
end)

Remotes.Weather.OnClientEvent:Connect(function(_, labelText, endsAt)
	weatherLabelText, weatherEndsAt = labelText, endsAt
end)

-- Timer jede Sekunde lokal aktualisieren
task.spawn(function()
	while true do
		local t = workspace:GetServerTimeNow()
		local left = math.max(0, math.floor(nextRestock - t))
		restockLabel.Text = string.format("Neuer Bestand in %d:%02d", left // 60, left % 60)

		local wl = math.max(0, math.floor(weatherEndsAt - t))
		if weatherLabelText then
			banner.Text = string.format("%s – noch %d:%02d", weatherLabelText, wl // 60, wl % 60)
			banner.TextColor3 = Color3.fromRGB(255, 230, 120)
		else
			banner.Text = string.format("Nächstes Wetter-Event in %d:%02d", wl // 60, wl % 60)
			banner.TextColor3 = Color3.fromRGB(200, 200, 230)
		end

		if state.lockUntil and state.lockUntil > t then
			lockBtn.Text = string.format("🔒 Aktiv %ds", math.ceil(state.lockUntil - t))
		elseif state.lockCooldownUntil and state.lockCooldownUntil > t then
			lockBtn.Text = string.format("⏳ %ds", math.ceil(state.lockCooldownUntil - t))
		else
			lockBtn.Text = "🔒 Sperren"
		end
		task.wait(0.5)
	end
end)

----------------------------------------------------------------------
-- Prompts filtern: eigene Glimmlinge -> "Verkaufen", fremde -> "Klauen"
----------------------------------------------------------------------
local function filterPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local ownerId = prompt:GetAttribute("OwnerId")
	local role = prompt:GetAttribute("Role")
	if ownerId and role then
		local mine = ownerId == player.UserId
		prompt.Enabled = (role == "Owner") == mine
	end
end
workspace.DescendantAdded:Connect(filterPrompt)
for _, d in workspace:GetDescendants() do
	filterPrompt(d)
end


----------------------------------------------------------------------
-- Glimmlinge schweben und drehen sich leicht (nur lokal, kostet keinen Server)
----------------------------------------------------------------------
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, model in CollectionService:GetTagged("Glimmling") do
		local base = model:GetAttribute("BasePivot")
		if base and model.Parent then
			local phase = (base.Position.X + base.Position.Z) * 0.1
			model:PivotTo(base * CFrame.new(0, math.sin(t * 2 + phase) * 0.35, 0) * CFrame.Angles(0, math.sin(t * 0.8 + phase) * 0.4, 0))
		end
	end
end)

----------------------------------------------------------------------
-- Tutorial-Hinweise für neue Spieler
----------------------------------------------------------------------
local hint = text(gui, {
	Size = UDim2.fromOffset(520, 36),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -60),
	BackgroundColor3 = Color3.fromRGB(255, 200, 60),
	BackgroundTransparency = 0.1,
	TextColor3 = Color3.fromRGB(40, 20, 60),
	Text = "",
	Visible = false,
})
corner(hint, 10)

task.spawn(function()
	while true do
		local msg
		if state.rebirths == 0 then
			if state.income == 0 and state.coins < 200 then
				msg = "👉 Lauf zum leuchtenden Shop in der Mitte und kauf deinen ersten Glimmling!"
			elseif state.income > 0 and state.income < 20 then
				msg = "💰 Deine Glimmlinge verdienen Münzen. Kauf seltenere für mehr Einkommen!"
			elseif state.income >= 20 and state.income < 200 then
				msg = "⚡ Pflanze während Wetter-Events – dann mutieren Glimmlinge!  [F] = fremde klauen"
			end
		end
		if state.carrying then
			msg = "🏃 Bring den Glimmling in DEINE Basis, bevor der Besitzer dich berührt!"
		end
		hint.Visible = msg ~= nil
		hint.Text = msg or ""
		task.wait(1)
	end
end)
