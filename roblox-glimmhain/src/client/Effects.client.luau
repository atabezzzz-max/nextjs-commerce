-- Glimmhain – Animationen & Effekte (läuft nur beim Spieler, kostet den Server nichts)
-- * Glimmlinge hüpfen/schweben/schauen sich um, Ohren wackeln, Flügel schlagen, Ringe kreisen
-- * Blitze knistern, Lichter flackern
-- * Legendäre+ machen zufällige "Power-Ups" (Sprung, Drehung, Funkenexplosion, Schockwelle)
-- * Server-Events: Beschwörungs-Lichtsäule, Schockwellen, Anime-Mutations-Text, Verkaufs-Puff

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local FxFolder = Instance.new("Folder")
FxFolder.Name = "LocalFx"
FxFolder.Parent = workspace

----------------------------------------------------------------------
-- Glimmling-Registrierung
----------------------------------------------------------------------
local tracked = {} -- [model] = { parts = {...}, zaps = {...}, lights = {...}, bursts = {...}, phase, nextPower, power }

local function register(model)
	if tracked[model] then
		return
	end
	local info = { parts = {}, zaps = {}, lights = {}, bursts = {}, phase = math.random() * 10, nextPower = os.clock() + 3 + math.random() * 8, power = nil }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("AnimType") then
			table.insert(info.parts, d)
		elseif d:IsA("Beam") and d:GetAttribute("Zap") then
			table.insert(info.zaps, d)
		elseif d:IsA("PointLight") and d:GetAttribute("Flicker") then
			table.insert(info.lights, d)
		elseif d:IsA("ParticleEmitter") and d.Name == "Burst" then
			table.insert(info.bursts, d)
		end
	end
	tracked[model] = info
end

CollectionService:GetInstanceAddedSignal("Glimmling"):Connect(function(m)
	-- kurz warten, bis alle Teile repliziert sind
	task.delay(0.2, register, m)
end)
CollectionService:GetInstanceRemovedSignal("Glimmling"):Connect(function(m)
	tracked[m] = nil
end)
for _, m in CollectionService:GetTagged("Glimmling") do
	register(m)
end

local function scaled(cf, sc)
	return CFrame.new(cf.Position * sc) * cf.Rotation
end

----------------------------------------------------------------------
-- Einzel-Effekte
----------------------------------------------------------------------
local function fxPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = FxFolder
	return p
end

local function tween(obj, time, goal, style)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- flacher, sich ausbreitender Ring am Boden
local function shockwave(pos, color, size, time)
	local ring = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 1, 1),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Transparency = 0.2,
	})
	tween(ring, time or 0.6, { Size = Vector3.new(0.3, size, size), Transparency = 1 })
	task.delay((time or 0.6) + 0.1, ring.Destroy, ring)
end

local function sparkBurst(pos, color, count, speed, texture)
	local holder = fxPart({ Size = Vector3.one * 0.2, CFrame = CFrame.new(pos), Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = holder
	e:Emit(count)
	task.delay(1.6, holder.Destroy, holder)
end

-- Lichtsäule vom Himmel (Beschwörung)
local function pillar(pos, color, width)
	local beam = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, 0.2, 0.2),
		CFrame = CFrame.new(pos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Transparency = 0.1,
	})
	local core = fxPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, 0.1, 0.1),
		CFrame = beam.CFrame,
		Color = Color3.new(1, 1, 1),
	})
	tween(beam, 0.25, { Size = Vector3.new(120, width, width) }, Enum.EasingStyle.Back)
	tween(core, 0.25, { Size = Vector3.new(120, width * 0.35, width * 0.35) })
	task.delay(0.35, function()
		tween(beam, 0.5, { Size = Vector3.new(120, 0.1, 0.1), Transparency = 1 })
		tween(core, 0.5, { Size = Vector3.new(120, 0.05, 0.05), Transparency = 1 })
	end)
	task.delay(1, function()
		beam:Destroy()
		core:Destroy()
	end)
end

-- großer Anime-Schriftzug, der aufpoppt ("GOLDEN!!")
local function animeText(pos, text, color)
	local anchor = fxPart({ Size = Vector3.one * 0.2, CFrame = CFrame.new(pos), Transparency = 1 })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(10, 10)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(40, 12)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Rotation = -8
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = label
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	grad.Rotation = 90
	grad.Parent = label
	gui.Size = UDim2.fromOffset(420, 120)
	tween(label, 0.35, { Size = UDim2.fromOffset(420, 120), Rotation = 4 }, Enum.EasingStyle.Back)
	task.delay(1.4, function()
		tween(label, 0.4, { TextTransparency = 1, Rotation = 10 })
		tween(stroke, 0.4, { Transparency = 1 })
		tween(gui, 0.4, { StudsOffset = Vector3.new(0, 11, 0) })
	end)
	task.delay(2, anchor.Destroy, anchor)
end

local shakeUntil, shakeStrength = 0, 0
local function shake(strength, time)
	shakeStrength = strength
	shakeUntil = os.clock() + time
end

----------------------------------------------------------------------
-- Events vom Server
----------------------------------------------------------------------
Remotes:WaitForChild("Fx").OnClientEvent:Connect(function(kind, pos, color, text, ownerId, rank)
	local mine = ownerId == player.UserId
	rank = rank or 1
	if kind == "Summon" then
		pillar(pos, color, 3 + rank)
		shockwave(pos, color, 14 + rank * 3)
		sparkBurst(pos + Vector3.new(0, 2, 0), color, 20 + rank * 8, 18)
		if mine and rank >= 5 then
			shake(0.4, 0.5)
		end
	elseif kind == "Mature" then
		shockwave(pos, color, 12)
		sparkBurst(pos + Vector3.new(0, 2, 0), color, 25, 14)
	elseif kind == "Mutation" then
		pillar(pos, color, 6)
		shockwave(pos, color, 30, 0.9)
		shockwave(pos + Vector3.new(0, 1, 0), Color3.new(1, 1, 1), 18, 0.5)
		sparkBurst(pos + Vector3.new(0, 3, 0), color, 80, 30)
		animeText(pos, (text or "MUTATION") .. "!!", color)
		if mine then
			shake(0.6, 0.6)
		end
	elseif kind == "Sell" then
		sparkBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 210, 60), 40, 16)
		sparkBurst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(200, 200, 220), 12, 6, "rbxasset://textures/particles/smoke_main.dds")
	elseif kind == "Steal" then
		shockwave(pos, Color3.fromRGB(255, 60, 60), 26, 0.7)
		sparkBurst(pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 80, 80), 40, 20)
		animeText(pos, "GEKLAUT!!", Color3.fromRGB(255, 80, 80))
	elseif kind == "Rebirth" then
		pillar(pos, Color3.fromRGB(255, 210, 60), 14)
		for i = 1, 3 do
			task.delay(i * 0.15, shockwave, pos, Color3.fromRGB(255, 210, 60), 40 + i * 20, 1)
		end
		sparkBurst(pos + Vector3.new(0, 4, 0), Color3.fromRGB(255, 230, 120), 120, 40)
		animeText(pos, "REBIRTH!!", Color3.fromRGB(255, 210, 60))
		if mine then
			shake(1, 0.8)
		end
	end
end)

----------------------------------------------------------------------
-- Haupt-Animationsschleife
----------------------------------------------------------------------
local lastZap = 0

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local camPos = camera.CFrame.Position
	local doZap = t - lastZap > 0.07
	if doZap then
		lastZap = t
	end

	for model, info in tracked do
		local base = model:GetAttribute("BasePivot")
		if not base or not model.Parent or not model.PrimaryPart then
			continue
		end
		-- weit entfernte Glimmlinge nicht animieren (spart Leistung)
		if (base.Position - camPos).Magnitude > 180 then
			continue
		end
		local p = t * 1 + info.phase
		local sc = model:GetScale()
		local kind = model:GetAttribute("Anim")
		local offset

		if kind == "hop" then
			local h = math.abs(math.sin(p * 2.6))
			offset = CFrame.new(0, h * 1.1 * sc, 0) * CFrame.Angles(0, math.sin(p * 0.7) * 0.5, math.sin(p * 2.6) * 0.06)
		elseif kind == "bounce" then
			offset = CFrame.new(0, math.abs(math.sin(p * 3.2)) * 0.5 * sc, 0) * CFrame.Angles(math.sin(p * 3.2) * 0.08, math.sin(p * 0.5) * 0.4, 0)
		elseif kind == "float" then
			offset = CFrame.new(0, (1.2 + math.sin(p * 1.3) * 0.6) * sc, 0) * CFrame.Angles(math.sin(p * 0.9) * 0.08, math.sin(p * 0.4) * 0.6, math.sin(p * 1.1) * 0.06)
		else -- prowl: schaut sich um, kleine Sprünge
			local look = math.sin(p * 0.6) * 0.8 + math.sin(p * 1.7) * 0.2
			offset = CFrame.new(0, math.abs(math.sin(p * 1.8)) * 0.25 * sc, 0) * CFrame.Angles(0, look, 0)
		end

		-- Power-Up (Legendär und höher, oder mutiert = hat Burst-Emitter mit Aura)
		local rank = model:GetAttribute("Rank") or 1
		if rank >= 5 and t >= info.nextPower and not info.power then
			info.power = t
			for _, e in info.bursts do
				e:Emit(30 + rank * 6)
			end
			local fx = model:GetAttribute("FxColor") or Color3.new(1, 1, 1)
			shockwave(base.Position - Vector3.new(0, 1.5 * sc, 0), fx, 10 + rank * 2)
		end
		if info.power then
			local k = (t - info.power) / 0.9
			if k >= 1 then
				info.power = nil
				info.nextPower = t + 6 + math.random() * 8
			else
				-- Sprung mit doppelter Drehung
				offset = offset * CFrame.new(0, math.sin(k * math.pi) * 3 * sc, 0) * CFrame.Angles(0, k * math.pi * 4, 0)
			end
		end

		local pivot = base * offset
		model:PivotTo(pivot)

		for _, part in info.parts do
			local hinge = part:GetAttribute("AnimHinge")
			local loc = part:GetAttribute("AnimLocal")
			if hinge and loc then
				local speed = part:GetAttribute("AnimSpeed") or 1
				local amp = part:GetAttribute("AnimAmp") or 0.3
				local sign = part:GetAttribute("AnimSign") or 1
				local typ = part:GetAttribute("AnimType")
				local rot
				if typ == "spin" then
					rot = CFrame.Angles(0, t * speed, 0)
				elseif typ == "flap" then
					rot = CFrame.Angles(0, 0, math.sin(p * speed) * amp * sign)
				else
					rot = CFrame.Angles(math.sin(p * speed) * amp, math.sin(p * speed * 0.7) * amp * sign, 0)
				end
				part.CFrame = pivot * scaled(hinge, sc) * rot * scaled(loc, sc)
			end
		end

		if doZap then
			for _, b in info.zaps do
				b.Enabled = math.random() < 0.6
				b.CurveSize0 = (math.random() - 0.5) * 6 * sc
				b.CurveSize1 = (math.random() - 0.5) * 6 * sc
			end
			for _, l in info.lights do
				l.Brightness = l:GetAttribute("Flicker") * (0.5 + math.random())
			end
		end
	end

	-- Kamera-Wackeln bei großen Momenten
	if t < shakeUntil then
		local k = (shakeUntil - t) * shakeStrength
		camera.CFrame = camera.CFrame * CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
	end
end)
