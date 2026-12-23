-- RIFTBORN – interface: menus, fighter select with live 3D previews, combat HUD, cut-ins
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MPS = game:GetService("MarketplaceService")
local SG = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Config = require(RS.Shared.Config)
local F = require(RS.Shared.Fighters)
local Rig = require(RS.Shared.Rig)
local Anims = require(RS.Shared.Anims)
local Sculpt = require(RS.Shared.Sculpt)
local Util = require(RS.Shared.Util)

local player = Players.LocalPlayer
local UI = { data = nil :: any, send = nil :: any, touch = UIS.TouchEnabled and not UIS.KeyboardEnabled, inFight = false, menuOpen = false }
local C3 = Color3.fromRGB
local BG, PANEL, LINE, TXT, DIM, ACC, GOLD = C3(14, 11, 26), C3(26, 21, 46), C3(70, 58, 118), C3(245, 242, 255), C3(168, 158, 205), C3(255, 78, 74), C3(255, 206, 84)
local HEAVY, BOLD, COMIC = Enum.Font.GothamBlack, Enum.Font.GothamBold, Enum.Font.Bangers

local gui = Instance.new("ScreenGui")
gui.Name = "Riftborn"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local cine = Instance.new("ScreenGui")
cine.Name = "RiftbornCinema"
cine.ResetOnSpawn = false
cine.IgnoreGuiInset = true
cine.DisplayOrder = 10
cine.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
cine.Parent = player.PlayerGui

-- everything is laid out for 720p height and scaled
local scales = {}
local function scaled(parent)
	local s = Instance.new("UIScale")
	s.Parent = parent
	table.insert(scales, s)
	return s
end
local function rescale()
	local v = workspace.CurrentCamera.ViewportSize
	for _, s in scales do
		s.Scale = math.clamp(math.min(v.Y / 720, v.X / 1120), 0.45, 2)
	end
end

local function new(class, parent, props): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(o, r)
	new("UICorner", o, { CornerRadius = UDim.new(0, r or 10) })
	return o
end
local function stroke(o, c, t)
	return new("UIStroke", o, { Color = c or LINE, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function grad(o, a, b, rot)
	return new("UIGradient", o, { Color = ColorSequence.new(a, b), Rotation = rot or 90 })
end
local function label(parent, text, size, pos, dim, props)
	local l = new("TextLabel", parent, { BackgroundTransparency = 1, Text = text, TextSize = size, Font = BOLD, TextColor3 = TXT, Position = pos, Size = dim, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center })
	for k, v in props or {} do
		l[k] = v
	end
	return l
end
local function tween(o, t, goal, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function sound(id, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. id
	s.Volume = vol or 0.4
	s.PlaybackSpeed = pitch or 1
	s.Parent = gui
	s:Play()
	task.delay(3, s.Destroy, s)
end
UI.sound = sound

local function button(parent, text, pos, dim, color, onClick, size)
	local b = new("TextButton", parent, { Text = text, Font = HEAVY, TextSize = size or 18, TextColor3 = TXT, BackgroundColor3 = color, Position = pos, Size = dim, AutoButtonColor = false })
	corner(b, 8)
	grad(b, Color3.new(1, 1, 1), C3(190, 180, 205))
	local st = stroke(b, color:Lerp(Color3.new(1, 1, 1), 0.35), 1.5)
	b.MouseEnter:Connect(function()
		tween(st, 0.15, { Thickness = 3 })
	end)
	b.MouseLeave:Connect(function()
		tween(st, 0.15, { Thickness = 1.5 })
	end)
	b.Activated:Connect(function()
		sound("button.wav", 0.3)
		onClick(b)
	end)
	return b
end

----------------------------------------------------------------------
-- live fighter preview (runs the real animation library)
----------------------------------------------------------------------
local previews = {}
local function preview(parent, id: string, o)
	local vp = new("ViewportFrame", parent, { BackgroundTransparency = 1, Size = o.size or UDim2.fromScale(1, 1), Position = o.pos or UDim2.new(), Ambient = C3(170, 160, 200), LightColor = C3(255, 244, 230), LightDirection = Vector3.new(0.5, -0.8, 0.9), ZIndex = o.z or 1 })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local def = F.get(id)
	local model, info = Rig.build(def.look, id)
	for _, d in model:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("Trail") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = vp
	local pv = { vp = vp, cam = cam, info = info, def = def, stance = Anims.Stance[def.stance], t = math.random() * 5, clip = nil :: any, ct = 0, o = o, yaw = o.yaw or 0 }
	pv.cur = Anims.toCFrames(pv.stance)
	previews[pv] = true
	vp.Destroying:Connect(function()
		previews[pv] = nil
	end)
	local function frame(dt)
		pv.t += dt
		local pose
		if pv.clip then
			pv.ct += dt
			if pv.ct >= pv.clip.len or (o.hold and pv.ct > o.hold) then
				if o.hold then
					pv.ct = o.hold
				else
					pv.clip = nil
				end
			end
		end
		if pv.clip then
			pose = Anims.sample(pv.clip, pv.ct, pv.stance)
		else
			pose = Anims.locomotion(pv.stance, 0, 0, pv.t, 1, 0, def.floaty, def.gait)
		end
		local want = Anims.toCFrames(pose)
		local k = 1 - math.exp(-(if pv.clip then 40 else 12) * dt)
		for n, w in want do
			pv.cur[n] = if n == "Root" and pv.clip then w else pv.cur[n]:Lerp(w, k)
		end
		local yaw = math.rad(pv.yaw) + (if o.spin then pv.t * 0.5 else 0)
		local final = {}
		for n, c in pv.cur do
			final[n] = c
		end
		Anims.solve(final, Rig.footHeight, true)
		for i, n in { "C1", "C2", "C3", "K1", "K2", "K3", "H1", "H2" } do
			local sway = math.sin(pv.t * 1.6 + i * 0.9) * 0.05
			final[n] = CFrame.Angles(if n == "K2" or n == "K3" then sway else -0.12 + sway, 0, if n == "K2" then -0.12 else (if n == "K3" then 0.12 else sway * 0.5))
		end
		Rig.applyPose(info, CFrame.new(0, 3, 0) * CFrame.Angles(0, yaw, 0), final)
	end
	pv.frame = frame
	local dist = o.dist or 13
	cam.CFrame = CFrame.lookAt(Vector3.new(o.cx or 0, o.cy or 3.4, -dist), Vector3.new(o.lx or 0, o.ly or 3, 0))
	frame(0.016)
	task.spawn(function()
		while not Sculpt.ready do
			task.wait(0.1)
		end
		if previews[pv] then
			Sculpt.skin(model, info)
			frame(0.016)
		end
	end)
	return pv
end
RunService.RenderStepped:Connect(function(dt)
	for pv in previews do
		if pv.o.live ~= false and pv.vp.Parent and pv.vp.Visible then
			pv.frame(dt)
		end
	end
end)
local function playPreview(pv, name)
	pv.clip, pv.ct = Anims.Clips[name], 0
end

----------------------------------------------------------------------
-- lobby bar
----------------------------------------------------------------------
local lobby = new("Frame", gui, { Name = "Lobby", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
local top = new("Frame", lobby, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 16), Size = UDim2.fromOffset(520, 46) })
scaled(top)
new("UIListLayout", top, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8) })
local function chip(icon, color)
	local f = corner(new("Frame", top, { BackgroundColor3 = BG, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(150, 42) }), 21)
	stroke(f, color, 1.5)
	label(f, icon, 20, UDim2.fromOffset(14, 0), UDim2.new(0, 24, 1, 0), { TextColor3 = color, Font = HEAVY })
	return label(f, "0", 18, UDim2.fromOffset(42, 0), UDim2.new(1, -54, 1, 0), { Font = HEAVY, TextXAlignment = Enum.TextXAlignment.Right })
end
local lvlL = chip("LV", C3(120, 210, 255))
local trophyL = chip("KO", C3(255, 110, 90))
local coinL = chip("●", GOLD)
local xpBar = corner(new("Frame", lobby, { BackgroundColor3 = C3(120, 210, 255), Size = UDim2.new(0, 0, 0, 4), Position = UDim2.fromScale(0, 0) }), 2)

local side = new("Frame", lobby, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Size = UDim2.fromOffset(210, 400) })
scaled(side)
new("UIListLayout", side, { Padding = UDim.new(0, 9), VerticalAlignment = Enum.VerticalAlignment.Center })
local logo = label(side, "RIFTBORN", 30, UDim2.new(), UDim2.fromOffset(190, 36), { Font = HEAVY })
grad(logo, C3(255, 120, 90), C3(180, 90, 255), 0)
new("UIStroke", logo, { Thickness = 2, Color = C3(20, 10, 40) })
local panels = {}
local openPanel = nil :: string?
local function show(name: string?)
	openPanel = name
	UI.menuOpen = name ~= nil
	for n, p in panels do
		p.root.Visible = n == name
		if n == name then
			p.scale.Scale = 0.94
			tween(p.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			if p.open then
				p.open()
			end
		end
	end
	if UI.onMenu then
		UI.onMenu(name ~= nil)
	end
end
UI.show = show
local function sideBtn(text, color, f)
	return button(side, text, UDim2.new(), UDim2.fromOffset(158, 40), color, f, 16)
end
sideBtn("FIGHTERS", C3(46, 112, 220), function() show("fighters") end)
sideBtn("SHOP", C3(222, 146, 28), function() show("shop") end)
sideBtn("AURAS", C3(60, 160, 130), function() show("auras") end)
local dailyBtn = sideBtn("DAILY", C3(216, 74, 150), function() UI.send("Daily") end)

local function panel(name, title, w, h, color)
	local root = new("Frame", gui, { Name = name, BackgroundColor3 = C3(4, 2, 12), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Visible = false, Active = true })
	local holder = new("Frame", root, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h) })
	scaled(holder)
	local f = corner(new("Frame", holder, { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }), 16)
	grad(f, C3(34, 27, 62), C3(14, 11, 28))
	stroke(f, color, 2)
	local sc = new("UIScale", f, {})
	local t = label(f, title, 32, UDim2.fromOffset(26, 12), UDim2.fromOffset(500, 48), { Font = HEAVY })
	grad(t, Color3.new(1, 1, 1), color, 0)
	button(f, "✕", UDim2.new(1, -56, 0, 14), UDim2.fromOffset(42, 42), C3(150, 44, 60), function() show(nil) end, 20)
	panels[name] = { root = root, scale = sc, f = f }
	return f, panels[name]
end

----------------------------------------------------------------------
-- fighters
----------------------------------------------------------------------
local ff, fp = panel("fighters", "CHOOSE YOUR FIGHTER", 1080, 640, C3(90, 150, 255))
local gridF = new("Frame", ff, { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 72), Size = UDim2.fromOffset(330, 548) })
new("UIGridLayout", gridF, { CellSize = UDim2.fromOffset(158, 128), CellPadding = UDim2.fromOffset(10, 11), SortOrder = Enum.SortOrder.LayoutOrder })
local stage = corner(new("Frame", ff, { BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(368, 72), Size = UDim2.fromOffset(340, 548), ClipsDescendants = true }), 14)
local stageG = grad(stage, C3(60, 50, 110), BG)
local info = new("Frame", ff, { BackgroundTransparency = 1, Position = UDim2.fromOffset(726, 72), Size = UDim2.fromOffset(332, 548) })
local selected = "Kairo"
local cards = {}
local stagePv = nil :: any
local function promptPass(p)
	if p.id == 0 then
		UI.toast("Set the ID for \"" .. p.name .. "\" in Shared/Config", ACC)
	else
		MPS:PromptGamePassPurchase(player, p.id)
	end
end
local function passByKey(k)
	for _, p in Config.Passes do
		if p.key == k then
			return p
		end
	end
	return nil
end
local function select(id)
	selected = id
	local def = F.List[id]
	local d = UI.data
	for cid, c in cards do
		c.stroke.Color = if cid == id then F.List[cid].color else LINE
		c.stroke.Thickness = if cid == id then 3.5 else 1.5
		local owned = d and d.owned[cid]
		c.lock.Visible = not owned
		c.tag.Text = if d and d.fighter == cid then "EQUIPPED" elseif owned then "" elseif F.List[cid].price > 0 then "● " .. Util.fmt(F.List[cid].price) else ""
	end
	stageG.Color = ColorSequence.new(def.color:Lerp(BG, 0.35), BG)
	if stagePv and stagePv.id ~= id then
		stagePv.pv.vp:Destroy()
		stagePv = nil
	end
	if not stagePv then
		stagePv = { id = id, pv = preview(stage, id, { dist = 16.5, cy = 3.9, ly = 3.05, yaw = -18 }) }
	end
	for _, c in info:GetChildren() do
		c:Destroy()
	end
	label(info, def.name, 40, UDim2.fromOffset(0, -4), UDim2.fromOffset(330, 44), { Font = HEAVY, TextColor3 = def.color })
	label(info, def.title, 17, UDim2.fromOffset(0, 38), UDim2.fromOffset(330, 22), { TextColor3 = DIM })
	local y = 68
	for i, t in { def.style, def.element, "HP " .. def.hp, string.rep("★", def.difficulty) .. string.rep("☆", 3 - def.difficulty) } do
		local x = (i - 1) % 2
		local chipF = corner(new("Frame", info, { BackgroundColor3 = PANEL, Position = UDim2.fromOffset(x * 166, y + ((i - 1) // 2) * 36), Size = UDim2.fromOffset(160, 30) }), 6)
		label(chipF, t, 15, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center })
	end
	y = 148
	label(info, "Tap a move to preview it", 14, UDim2.fromOffset(0, y), UDim2.fromOffset(330, 20), { TextColor3 = DIM, Font = Enum.Font.Gotham })
	y += 24
	local function row(key, name, desc, col, anims)
		local b = corner(new("TextButton", info, { Text = "", AutoButtonColor = true, BackgroundColor3 = PANEL, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(326, 54) }), 8)
		stroke(b, col, 1.5)
		local k = corner(new("Frame", b, { BackgroundColor3 = col, Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(36, 36) }), 6)
		label(k, key, 17, UDim2.new(), UDim2.fromScale(1, 1), { Font = HEAVY, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = BG })
		label(b, name, 17, UDim2.fromOffset(54, 5), UDim2.fromOffset(268, 24), { Font = HEAVY, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd })
		label(b, desc, 13, UDim2.fromOffset(54, 28), UDim2.fromOffset(264, 18), { TextColor3 = DIM, Font = Enum.Font.Gotham })
		b.Activated:Connect(function()
			task.spawn(function()
				local pv = stagePv and stagePv.pv
				for _, a in anims do
					if not pv or not pv.vp.Parent then
						return
					end
					playPreview(pv, a[1])
					task.wait(a[2])
				end
			end)
		end)
		y += 60
	end
	local chain = {}
	for _, m in def.combo do
		table.insert(chain, { m.anim, m.lock })
	end
	row("M1", "Combo", #def.combo .. " hits, last one launches", TXT, chain)
	for i, m in def.skills do
		row(tostring(i), m.name, m.cd .. "s cooldown", def.color, { { m.anim, m.lock } })
	end
	row("G", def.ult.name, "Ultimate", GOLD, { { def.ult.anim, def.ult.anim2.t }, { def.ult.anim2[1], 1 } })
	local own = d and d.owned[id]
	local by = 492
	if d and d.fighter == id then
		button(info, "EQUIPPED", UDim2.fromOffset(0, by), UDim2.fromOffset(326, 50), C3(60, 60, 90), function() end)
	elseif own then
		button(info, "EQUIP", UDim2.fromOffset(0, by), UDim2.fromOffset(326, 50), C3(40, 160, 90), function() UI.send("Equip", id) end, 22)
	else
		local pass = def.pass and passByKey(def.pass)
		local w = if pass then 158 else 326
		button(info, "● " .. Util.fmt(def.price), UDim2.fromOffset(0, by), UDim2.fromOffset(w, 50), C3(206, 138, 26), function() UI.send("Buy", id) end, 20)
		if pass then
			button(info, "R$ " .. pass.robux, UDim2.fromOffset(168, by), UDim2.fromOffset(158, 50), C3(34, 160, 96), function() promptPass(pass) end, 20)
		end
	end
end
for i, id in F.Order do
	local def = F.List[id]
	local c = corner(new("TextButton", gridF, { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i, ClipsDescendants = true }), 10)
	grad(c, def.color:Lerp(BG, 0.3), BG)
	local st = stroke(c, LINE)
	preview(c, id, { live = false, dist = 6.2, cy = 5.3, ly = 5.15, yaw = -24, size = UDim2.new(1, 0, 1, -8) })
	local shade = new("Frame", c, { BackgroundColor3 = BG, BackgroundTransparency = 0.25, Position = UDim2.new(0, 0, 1, -30), Size = UDim2.new(1, 0, 0, 30), ZIndex = 2 })
	label(shade, def.name, 17, UDim2.fromOffset(10, 0), UDim2.new(1, -10, 1, 0), { Font = HEAVY, ZIndex = 3 })
	local lock = new("Frame", c, { BackgroundColor3 = BG, BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false })
	corner(lock, 10)
	local tag = label(c, "", 13, UDim2.fromOffset(8, 5), UDim2.new(1, -16, 0, 18), { ZIndex = 4, Font = HEAVY, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	c.Activated:Connect(function()
		select(id)
	end)
	cards[id] = { stroke = st, lock = lock, tag = tag }
end
fp.open = function()
	select(if UI.data then UI.data.fighter else "Kairo")
end

----------------------------------------------------------------------
-- shop
----------------------------------------------------------------------
local shf, shp = panel("shop", "SHOP", 980, 620, GOLD)
local scroll = new("ScrollingFrame", shf, { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 74), Size = UDim2.fromOffset(938, 526), ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() })
new("UIGridLayout", scroll, { CellSize = UDim2.fromOffset(298, 158), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", scroll, { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) })
local shopBtns = {}
local function shopCard(p, isPass, i)
	local col = if F.List[p.key] then F.List[p.key].color elseif isPass then C3(170, 100, 255) else GOLD
	local c = corner(new("Frame", scroll, { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i }), 12)
	grad(c, col:Lerp(BG, 0.5), PANEL)
	stroke(c, col, 1.5)
	label(c, p.icon or "●", 40, UDim2.fromOffset(14, 12), UDim2.fromOffset(48, 48), { TextColor3 = col, Font = HEAVY, TextXAlignment = Enum.TextXAlignment.Center })
	label(c, p.name, 18, UDim2.fromOffset(72, 12), UDim2.fromOffset(216, 24), { Font = HEAVY, TextTruncate = Enum.TextTruncate.AtEnd })
	label(c, p.desc, 13, UDim2.fromOffset(72, 38), UDim2.fromOffset(214, 46), { TextWrapped = true, TextColor3 = DIM, Font = Enum.Font.Gotham, TextYAlignment = Enum.TextYAlignment.Top })
	local b = button(c, "R$ " .. p.robux, UDim2.fromOffset(14, 102), UDim2.fromOffset(270, 44), C3(34, 160, 96), function()
		if isPass then
			promptPass(p)
		elseif p.id == 0 then
			UI.toast("Set the ID for \"" .. p.name .. "\" in Shared/Config", ACC)
		else
			MPS:PromptProductPurchase(player, p.id)
		end
	end, 19)
	if isPass then
		shopBtns[p.key] = b
	end
end
for i, p in Config.Passes do
	shopCard(p, true, i)
end
for i, p in Config.Products do
	shopCard(p, false, 50 + i)
end
shp.open = function()
	for k, b in shopBtns do
		if UI.data and UI.data.passes[k] then
			b.Text = "OWNED"
		end
	end
end

----------------------------------------------------------------------
-- auras
----------------------------------------------------------------------
local af, ap = panel("auras", "AURAS", 720, 330, C3(90, 220, 170))
local auraBtns = {}
for i, a in Config.Auras do
	local col = a.color or C3(90, 84, 120)
	auraBtns[a.key] = button(af, a.name, UDim2.fromOffset(28 + ((i - 1) % 3) * 224, 84 + ((i - 1) // 3) * 112), UDim2.fromOffset(212, 98), col:Lerp(BG, 0.35), function()
		UI.send("Aura", a.key)
	end, 24)
end
ap.open = function()
	for k, b in auraBtns do
		local st = b:FindFirstChildOfClass("UIStroke")
		if st and UI.data then
			st.Color = if UI.data.aura == k then Color3.new(1, 1, 1) else LINE
		end
	end
end

----------------------------------------------------------------------
-- toasts, knockout feed
----------------------------------------------------------------------
local toasts = new("Frame", cine, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(600, 200) })
scaled(toasts)
new("UIListLayout", toasts, { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) })
function UI.toast(text, color)
	local t = corner(new("TextLabel", toasts, { BackgroundColor3 = BG, BackgroundTransparency = 0.12, Text = text, TextColor3 = color or TXT, Font = BOLD, TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40) }), 20)
	new("UIPadding", t, { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) })
	stroke(t, color or LINE)
	task.delay(3, function()
		tween(t, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		task.wait(0.45)
		t:Destroy()
	end)
end

----------------------------------------------------------------------
-- combat HUD
----------------------------------------------------------------------
local hud = new("Frame", gui, { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
local function hpBar(parent, w, h, right)
	local f = corner(new("Frame", parent, { BackgroundColor3 = BG, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(w, h) }), 6)
	stroke(f, C3(230, 225, 250), 1.5)
	local function fill(col, z)
		local x = corner(new("Frame", f, { BackgroundColor3 = col, Size = UDim2.new(1, -6, 1, -6), Position = if right then UDim2.new(1, -3, 0, 3) else UDim2.fromOffset(3, 3), AnchorPoint = Vector2.new(if right then 1 else 0, 0), ZIndex = z }), 4)
		return x
	end
	local ghost = fill(C3(255, 240, 200), 1)
	local bar = fill(Color3.new(1, 1, 1), 2)
	local g = grad(bar, C3(120, 255, 160), C3(30, 190, 100))
	return { f = f, set = function(k)
		k = math.clamp(k, 0, 1)
		bar.Size = UDim2.new(k, -6 * k, 1, -6)
		g.Color = if k > 0.5 then ColorSequence.new(C3(120, 255, 160), C3(30, 190, 100)) elseif k > 0.22 then ColorSequence.new(C3(255, 226, 110), C3(236, 140, 30)) else ColorSequence.new(C3(255, 130, 110), C3(214, 30, 50))
		tween(ghost, 0.55, { Size = UDim2.new(k, -6 * k, 1, -6) }, Enum.EasingStyle.Quad)
	end }
end

-- own bars, bottom centre
local own = new("Frame", hud, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(520, 150) })
scaled(own)
local ownHp = hpBar(own, 520, 26, false)
ownHp.f.Position = UDim2.fromOffset(0, 92)
local hpText = label(ownHp.f, "", 15, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5, Font = HEAVY, TextStrokeTransparency = 0.4 })
local ultB = corner(new("Frame", own, { BackgroundColor3 = BG, BackgroundTransparency = 0.15, Position = UDim2.fromOffset(0, 124), Size = UDim2.fromOffset(520, 18) }), 6)
local ultStroke = stroke(ultB, GOLD, 1.5)
local ultFill = corner(new("Frame", ultB, { BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0, 0, 1, -6) }), 4)
local ultGrad = grad(ultFill, GOLD, C3(255, 120, 40), 0)
local ultText = label(ultB, "ULTIMATE", 12, UDim2.new(), UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Font = HEAVY })
local skillUI = {}
for i = 1, 5 do
	local key = ({ "1", "2", "3", "Q", "F" })[i]
	local s = corner(new("Frame", own, { BackgroundColor3 = PANEL, BackgroundTransparency = 0.1, Position = UDim2.fromOffset((i - 1) * 105, 24), Size = UDim2.fromOffset(100, 60), ClipsDescendants = true }), 8)
	local st = stroke(s, LINE)
	local n = label(s, "", 13, UDim2.fromOffset(6, 24), UDim2.fromOffset(88, 34), { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
	label(s, key, 18, UDim2.fromOffset(0, 3), UDim2.new(1, 0, 0, 22), { Font = HEAVY, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
	local cd = new("Frame", s, { BackgroundColor3 = C3(6, 4, 14), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 3 })
	local ct = label(s, "", 24, UDim2.new(), UDim2.fromScale(1, 1), { Font = HEAVY, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
	skillUI[i] = { n = n, cd = cd, ct = ct, st = st }
end
skillUI[4].n.Text, skillUI[5].n.Text = "Dash", "Block / Parry"

-- combo counter
local comboF = new("Frame", hud, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.4, 0), Size = UDim2.fromOffset(260, 130) })
scaled(comboF)
local comboS = new("UIScale", comboF, {})
local comboN = label(comboF, "", 92, UDim2.new(), UDim2.fromOffset(260, 88), { Font = COMIC, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GOLD, Rotation = -6 })
new("UIStroke", comboN, { Thickness = 4, Color = C3(30, 8, 20) })
local comboT = label(comboF, "", 32, UDim2.fromOffset(0, 80), UDim2.fromOffset(260, 34), { Font = COMIC, TextXAlignment = Enum.TextXAlignment.Right, Rotation = -6 })
new("UIStroke", comboT, { Thickness = 3, Color = C3(30, 8, 20) })
local comboCount, comboDmg, comboId = 0, 0, 0
local RANKS = { { 3, "NICE" }, { 6, "GREAT" }, { 10, "BRUTAL" }, { 15, "SAVAGE" }, { 22, "RIFTBORN!" } }
function UI.combo(dmg)
	comboCount += 1
	comboDmg += dmg
	comboId += 1
	local id = comboId
	if comboCount >= 2 then
		comboN.Text = comboCount .. " HITS"
		local r = ""
		for _, k in RANKS do
			if comboCount >= k[1] then
				r = k[2] .. "  "
			end
		end
		comboT.Text = r .. comboDmg .. " DMG"
		comboS.Scale = 1.35
		tween(comboS, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	task.delay(1.6, function()
		if id == comboId then
			comboCount, comboDmg = 0, 0
			comboN.Text, comboT.Text = "", ""
		end
	end)
end

-- floating damage numbers
function UI.damage(pos: Vector3, dmg: number, blocked: boolean, heavy: boolean, mine: boolean)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos + Vector3.new(math.random(-20, 20) / 10, 2, math.random(-20, 20) / 10)
	a.Parent = workspace.Terrain
	local b = new("BillboardGui", gui, { Adornee = a, Size = UDim2.fromOffset(160, 60), AlwaysOnTop = true, StudsOffset = Vector3.zero })
	local l = new("TextLabel", b, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = COMIC, Text = tostring(dmg), TextSize = if heavy then 46 elseif blocked then 20 else 30, TextColor3 = if blocked then C3(150, 190, 255) elseif mine then C3(255, 90, 90) elseif heavy then GOLD else TXT })
	new("UIStroke", l, { Thickness = 3, Color = C3(20, 8, 24) })
	tween(b, 0.7, { StudsOffset = Vector3.new(0, 3.6, 0) }, Enum.EasingStyle.Quad)
	task.delay(0.35, function()
		tween(l, 0.35, { TextTransparency = 1 })
		task.wait(0.4)
		b:Destroy()
		a:Destroy()
	end)
end

-- overhead bars for enemies and players
local heads = {}
local function head(model)
	if heads[model] or model == player.Character then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local s = model:GetAttribute("Scale") or 1
	local b = new("BillboardGui", gui, { Adornee = root, Size = UDim2.fromScale(6, 1.3), StudsOffsetWorldSpace = Vector3.new(0, 4.4 * s, 0), MaxDistance = 110, LightInfluence = 0 })
	new("TextLabel", b, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.58), Font = HEAVY, TextScaled = true, Text = model:GetAttribute("Display") or "", TextColor3 = if model:GetAttribute("Rank") then DIM else TXT, TextStrokeTransparency = 0.3 })
	local bg = corner(new("Frame", b, { BackgroundColor3 = BG, Position = UDim2.fromScale(0.1, 0.66), Size = UDim2.fromScale(0.8, 0.26) }), 4)
	local fl = corner(new("Frame", bg, { BackgroundColor3 = C3(255, 80, 80), Size = UDim2.fromScale(1, 1) }), 4)
	heads[model] = b
	local function upd()
		fl.Size = UDim2.fromScale((model:GetAttribute("HP") or 1) / (model:GetAttribute("MaxHP") or 1), 1)
		b.Enabled = not model:GetAttribute("KO") and true
	end
	model.AttributeChanged:Connect(upd)
	upd()
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(m)
	task.delay(0.1, head, m)
end)
for _, m in CollectionService:GetTagged("Fighter") do
	task.spawn(head, m)
end
CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(m)
	if heads[m] then
		heads[m]:Destroy()
		heads[m] = nil
	end
end)

----------------------------------------------------------------------
-- cinematic layer
----------------------------------------------------------------------
local bars = {}
for i = 0, 1 do
	bars[i] = new("Frame", cine, { BackgroundColor3 = Color3.new(0, 0, 0), AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0) })
end
function UI.letterbox(on)
	for i = 0, 1 do
		tween(bars[i], 0.35, { Size = UDim2.fromScale(1, if on then 0.115 else 0) })
	end
	hud.Visible = UI.inFight and not on
	lobby.Visible = UI.inFight and not on
end
local fade = new("Frame", cine, { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 })
function UI.fade()
	fade.BackgroundTransparency = 0
	task.delay(0.35, function()
		tween(fade, 0.6, { BackgroundTransparency = 1 })
	end)
end

-- speed lines radiating from the centre
local function speedlines(parent, color, dur)
	local f = new("Frame", parent, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	for i = 1, 44 do
		local a = i / 44 * math.pi * 2 + math.random() * 0.1
		local d = 0.34 + math.random() * 0.16
		local l = new("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = if i % 3 == 0 then color else Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Position = UDim2.fromScale(0.5 + math.cos(a) * d * 1.1, 0.5 + math.sin(a) * d * 1.1), Size = UDim2.new(0.3, 0, 0, 1 + math.random() * 4), Rotation = 0 })
		local v = workspace.CurrentCamera.ViewportSize
		l.Rotation = math.deg(math.atan2(math.sin(a) * v.Y, math.cos(a) * v.X))
		tween(l, dur, { Position = UDim2.fromScale(0.5 + math.cos(a) * d * 1.9, 0.5 + math.sin(a) * d * 1.9), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	end
	task.delay(dur, f.Destroy, f)
end

-- anime cut-in: slanted colour band, character close-up, ultimate name
function UI.cutin(id: string, title: string, big: boolean)
	local def = F.get(id)
	local h = if big then 0.42 else 0.2
	local root = new("Frame", cine, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	if big then
		speedlines(root, def.color, 0.7)
	end
	local band = new("Frame", root, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if big then 0.5 else 0.24), Size = UDim2.fromScale(1.3, 0), Rotation = -7, BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = false })
	grad(band, def.color, def.color:Lerp(C3(10, 4, 20), 0.75), 0)
	for i = 0, 1 do
		new("Frame", band, { BackgroundColor3 = if i == 0 then Color3.new(1, 1, 1) else def.color2, AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.new(1, 0, 0, if big then 7 else 4) })
	end
	tween(band, 0.14, { Size = UDim2.fromScale(1.3, h) })
	local view = workspace.CurrentCamera.ViewportSize
	local pv = preview(root, id, { dist = 5.4, cy = 5.1, ly = 5.3, cx = 1.1, yaw = -14, z = 7, size = UDim2.fromOffset(view.Y * h * 1.9, view.Y * h * 1.5), pos = UDim2.fromScale(0, 0) })
	pv.vp.AnchorPoint = Vector2.new(0.5, 0.5)
	pv.vp.Position = UDim2.fromScale(-0.2, if big then 0.5 else 0.24)
	tween(pv.vp, 0.25, { Position = UDim2.fromScale(0.27, if big then 0.5 else 0.24) }, Enum.EasingStyle.Quint)
	local function line(text, y, sz, col, font, delay)
		local l = new("TextLabel", root, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(1.1, y), Size = UDim2.fromScale(0.54, sz), Text = text, Font = font, TextScaled = true, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left, Rotation = -7, ZIndex = 8 })
		new("UIStroke", l, { Thickness = if big then 5 else 3, Color = C3(12, 4, 20) })
		task.delay(delay, function()
			tween(l, 0.22, { Position = UDim2.fromScale(0.42, y) })
			task.wait(0.22)
			tween(l, 1.2, { Position = UDim2.fromScale(0.4, y) }, Enum.EasingStyle.Linear)
		end)
	end
	local cy = if big then 0.5 else 0.24
	line(def.name, cy - h * 0.24, h * 0.2, def.color2, HEAVY, 0.03)
	line(title, cy + h * 0.02, h * 0.34, Color3.new(1, 1, 1), COMIC, 0.07)
	sound("unsheath.wav", 0.6, 0.8)
	task.delay(if big then 0.95 else 1.1, function()
		tween(band, 0.14, { Size = UDim2.fromScale(1.3, 0) })
		task.wait(0.06)
		root:Destroy()
	end)
end

-- huge centre text: ROUND 1 / FIGHT / K.O.
function UI.banner(text, color, dur, sub)
	local s = new("Frame", cine, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.9, 0.24), ZIndex = 6 })
	local sc = new("UIScale", s, { Scale = 2.6 })
	local l = new("TextLabel", s, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, if sub then 0.74 else 1), Text = text, Font = COMIC, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, Rotation = -3 })
	grad(l, Color3.new(1, 1, 1), color)
	new("UIStroke", l, { Thickness = 6, Color = C3(16, 6, 24) })
	if sub then
		local q = new("TextLabel", s, { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.76), Size = UDim2.fromScale(1, 0.24), Text = sub, Font = HEAVY, TextScaled = true, TextColor3 = TXT })
		new("UIStroke", q, { Thickness = 3, Color = C3(16, 6, 24) })
	end
	tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Quart)
	tween(l, 0.12, { TextTransparency = 0 })
	task.delay(dur or 1, function()
		tween(sc, 0.2, { Scale = 1.5 }, Enum.EasingStyle.Quad)
		for _, d in s:GetDescendants() do
			if d:IsA("TextLabel") then
				tween(d, 0.18, { TextTransparency = 1 })
			elseif d:IsA("UIStroke") then
				tween(d, 0.18, { Transparency = 1 })
			end
		end
		task.wait(0.25)
		s:Destroy()
	end)
end

local feed = new("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 72), Size = UDim2.fromOffset(380, 220) })
scaled(feed)
new("UIListLayout", feed, { HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 5) })
function UI.feed(killer, kid, victim, vid)
	local f = corner(new("Frame", feed, { BackgroundColor3 = BG, BackgroundTransparency = 0.2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32) }), 6)
	new("UIPadding", f, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
	new("UIListLayout", f, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, t in { { killer, F.get(kid).color }, { "KO", TXT }, { victim, F.get(vid).color } } do
		new("TextLabel", f, { LayoutOrder = i, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Text = t[1] or "", TextColor3 = t[2], Font = if i == 2 then COMIC else BOLD, TextSize = if i == 2 then 20 else 15 })
	end
	task.delay(5, f.Destroy, f)
end
function UI.reward(coins, xp, streak)
	UI.toast("+" .. coins .. " coins   +" .. xp .. " XP", GOLD)
	if streak >= 2 then
		local names = { [2] = "DOUBLE KO", [3] = "TRIPLE KO", [4] = "RAMPAGE", [5] = "UNSTOPPABLE" }
		UI.banner(names[streak] or (if streak > 5 then "GODLIKE" else "KO"), GOLD, 0.9, streak .. " KO STREAK")
	end
end
function UI.down(by, t)
	local root = new("Frame", cine, { BackgroundColor3 = C3(4, 2, 12), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 })
	tween(root, 0.5, { BackgroundTransparency = 0.45 })
	local a = new("TextLabel", root, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.7, 0.15), Font = COMIC, Text = "KNOCKED OUT", TextScaled = true, TextColor3 = ACC })
	new("UIStroke", a, { Thickness = 5, Color = C3(12, 4, 20) })
	local b = new("TextLabel", root, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.6, 0.045), Font = BOLD, Text = "", TextScaled = true, TextColor3 = TXT })
	task.spawn(function()
		local left = t
		while left > 0 do
			b.Text = "by " .. (by or "?") .. "   -   back in " .. math.ceil(left)
			left -= task.wait(0.1)
		end
		root:Destroy()
	end)
end

function UI.unlocked(id)
	show(nil)
	local def = F.List[id]
	UI.cutin(id, "UNLOCKED!", true)
	UI.toast(def.name .. " joined your roster", def.color)
end

----------------------------------------------------------------------
-- state
----------------------------------------------------------------------
UI.char = nil :: any
UI.cds = {} -- [i] = { until, length }
function UI.setCooldown(i, len)
	UI.cds[i] = { os.clock() + len, len }
end
function UI.bind(char)
	UI.char = char
	UI.cds = {}
	local def = F.get(char:GetAttribute("Fighter") or "Kairo")
	for i = 1, 3 do
		skillUI[i].n.Text = def.skills[i].name
		skillUI[i].st.Color = def.color
	end
	ultGrad.Color = ColorSequence.new(def.color2, def.color)
end
function UI.ready()
	UI.inFight = true
	lobby.Visible = true
	hud.Visible = true
end
function UI.setData(d)
	UI.data = d
	coinL.Text = Util.fmt(d.coins)
	trophyL.Text = tostring(d.kills)
	lvlL.Text = tostring(d.level)
	xpBar.Size = UDim2.new(d.xp / d.need, 0, 0, 4)
	dailyBtn.Text = if d.dailyReady then "DAILY REWARD!" else "DAY " .. d.dailyDay
	dailyBtn.BackgroundTransparency = if d.dailyReady then 0 else 0.45
	if openPanel == "fighters" then
		select(selected)
	elseif openPanel and panels[openPanel].open then
		panels[openPanel].open()
	end
end

local last = {}
local function hpOf(m)
	return if m and m.Parent then (m:GetAttribute("HP") or 0) / (m:GetAttribute("MaxHP") or 1) else 0
end
local function put(key, bar, v)
	if last[key] ~= v then
		last[key] = v
		bar.set(v)
	end
end
RunService.Heartbeat:Connect(function()
	if not hud.Visible then
		return
	end
	local c = UI.char
	if c and c.Parent then
		put("own", ownHp, hpOf(c))
		hpText.Text = math.ceil(c:GetAttribute("HP") or 0) .. " / " .. (c:GetAttribute("MaxHP") or 0)
		local u = (c:GetAttribute("Ult") or 0) / Config.UltMax
		ultFill.Size = UDim2.new(u, -6 * u, 1, -6)
		local ready = u >= 1
		ultText.Text = if ready then (if UI.touch then "ULTIMATE READY!" else "PRESS G  -  ULTIMATE READY!") else "ULTIMATE"
		ultStroke.Thickness = if ready then 2.5 + math.sin(os.clock() * 9) * 1.2 else 1.5
		UI.ultReady = ready
	end
	local t = os.clock()
	for i, s in skillUI do
		local cd = UI.cds[i]
		local left = if cd then cd[1] - t else 0
		s.cd.Size = UDim2.fromScale(1, if left > 0 then left / cd[2] else 0)
		s.ct.Text = if left > 0 then (if left > 1 then tostring(math.ceil(left)) else string.format("%.1f", left)) else ""
	end
end)

----------------------------------------------------------------------
-- touch buttons
----------------------------------------------------------------------
function UI.touchButtons(act)
	if not UI.touch then
		return
	end
	own.Position = UDim2.new(0.5, -60, 1, -10)
	for _, s in skillUI do
		s.n.Parent.Visible = false
	end
	local pad = new("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(330, 330) })
	scaled(pad)
	local function b(text, x, y, d, col, down, up)
		local t = new("TextButton", pad, { Text = text, Font = HEAVY, TextSize = 18, TextColor3 = TXT, TextWrapped = true, BackgroundColor3 = col, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(d, d), AutoButtonColor = true })
		new("UICorner", t, { CornerRadius = UDim.new(1, 0) })
		stroke(t, Color3.new(1, 1, 1), 2)
		t.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				down()
			end
		end)
		if up then
			t.InputEnded:Connect(up)
		end
		return t
	end
	b("HIT", 250, 250, 116, ACC, function() act("Attack", true) end, function() act("Attack", false) end)
	local sk = { b("1", 136, 270, 74, C3(60, 90, 200), function() act("Skill", 1) end), b("2", 158, 178, 74, C3(60, 90, 200), function() act("Skill", 2) end), b("3", 240, 134, 74, C3(60, 90, 200), function() act("Skill", 3) end) }
	b("DASH", 56, 296, 66, C3(40, 140, 120), function() act("Dash") end)
	b("BLOCK", 62, 214, 66, C3(90, 90, 120), function() act("Block", true) end, function() act("Block", false) end)
	b("JUMP", 306, 176, 58, C3(80, 70, 110), function() act("Jump") end)
	b("LOCK", 306, 104, 52, C3(80, 70, 110), function() act("Lock") end)
	local ult = b("ULT", 150, 82, 88, C3(210, 140, 20), function() act("Ult") end)
	RunService.Heartbeat:Connect(function()
		pad.Visible = not UI.menuOpen and not (openPanel ~= nil)
		ult.BackgroundTransparency = if UI.ultReady then 0 else 0.7
		for i, s in sk do
			local cd = UI.cds[i]
			local left = if cd then cd[1] - os.clock() else 0
			s.Text = if left > 0 then tostring(math.ceil(left)) else tostring(i)
			s.BackgroundTransparency = if left > 0 then 0.7 else 0.25
		end
	end)
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			SG:SetCore("ResetButtonCallback", false)
			SG:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			SG:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

-- loading screen while the meshes are sculpted
do
	local root = new("Frame", cine, { BackgroundColor3 = C3(6, 4, 12), Size = UDim2.fromScale(1, 1), ZIndex = 50 })
	local t = new("TextLabel", root, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(0.7, 0.16), Font = HEAVY, Text = "RIFTBORN", TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = 51 })
	grad(t, C3(255, 120, 90), C3(180, 90, 255), 0)
	local back = corner(new("Frame", root, { BackgroundColor3 = C3(34, 28, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.new(0.34, 0, 0, 6), ZIndex = 51 }), 3)
	local fill = corner(new("Frame", back, { BackgroundColor3 = ACC, Size = UDim2.fromScale(0, 1), ZIndex = 52 }), 3)
	task.spawn(function()
		Sculpt.prewarm(function(k)
			fill.Size = UDim2.fromScale(k, 1)
		end)
		tween(root, 0.6, { BackgroundTransparency = 1 })
		tween(t, 0.4, { TextTransparency = 1 })
		back.Visible = false
		task.wait(0.65)
		root:Destroy()
	end)
end

return UI
