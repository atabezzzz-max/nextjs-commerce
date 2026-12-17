-- Glimmhain – baut die Glimmlinge im Anime-Stil
-- Große glänzende Augen, Wangenröte, Element-Körperteile (Flügel, Hörner, Krone…)
-- und Element-Effekte (Feuer, Eis, Blitz, Leere…). Animiert wird im Client (Effects.client.luau).
--
-- Animierte Teile bekommen Attribute, die der Client liest:
--   AnimType  = "spin" | "flap" | "wiggle"
--   AnimHinge = CFrame des Gelenks relativ zum Körper
--   AnimLocal = CFrame des Teils relativ zum Gelenk
--   AnimSpeed, AnimAmp, AnimSign
-- Beams mit Attribut "Zap" flackern wie Blitze, PointLights mit "Flicker" flackern.

local Config = require(script.Parent.Config)

local Builder = {}

local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	ember = "rbxasset://textures/particles/fire_sparks_main.dds",
}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local function lighten(c, a)
	return c:Lerp(WHITE, a)
end
local function darken(c, a)
	return c:Lerp(BLACK, a)
end
local function ns(a, b)
	return NumberSequence.new(a, b or a)
end
local function nr(a, b)
	return NumberRange.new(a, b or a)
end
local function cs(a, b)
	return ColorSequence.new(a, b or a)
end

----------------------------------------------------------------------
-- Bausteine
----------------------------------------------------------------------
local function mk(model, props)
	local p = Instance.new(props.class or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		if k ~= "mesh" and k ~= "class" then
			p[k] = v
		end
	end
	if props.mesh then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType[props.mesh]
		m.Parent = p
	end
	p.Parent = model
	return p
end

-- Ellipsoid (Kugel mit beliebigen Maßen)
local function blob(model, size, cf, color, material, transparency)
	return mk(model, {
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Transparency = transparency or 0,
		mesh = "Sphere",
	})
end

local function wedge(model, size, cf, color, material)
	return mk(model, { class = "WedgePart", Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic })
end

local function rod(model, length, width, cf, color, material)
	-- Zylinder entlang der lokalen Y-Achse
	return mk(model, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, width, width),
		CFrame = cf * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

local function animate(part, kind, hinge, speed, amp, sign)
	part:SetAttribute("AnimType", kind)
	part:SetAttribute("AnimHinge", hinge)
	part:SetAttribute("AnimLocal", hinge:Inverse() * part.CFrame)
	part:SetAttribute("AnimSpeed", speed or 1)
	part:SetAttribute("AnimAmp", amp or 0.3)
	part:SetAttribute("AnimSign", sign or 1)
end

local function emitter(part, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 10
	e.Lifetime = nr(1, 1.6)
	e.Speed = nr(1, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Texture = TEX.spark
	for k, v in props do
		e[k] = v
	end
	e.Parent = part
	return e
end

local function light(part, color, range, brightness, flicker)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	if flicker then
		l:SetAttribute("Flicker", brightness)
	end
	l.Parent = part
	return l
end

-- Ring aus kleinen Teilen, der sich um den Körper dreht
local function orbitRing(model, s, count, radius, y, tilt, color, material, size, speed, shape)
	local hinge = CFrame.new(0, y, 0) * CFrame.Angles(tilt, 0, 0)
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		local cf = hinge * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius) * CFrame.Angles(a, a * 2, 0)
		local p
		if shape == "shard" then
			p = mk(model, { Size = Vector3.new(size * 0.6, size * 1.6, size * 0.6), CFrame = cf * CFrame.Angles(0, math.pi / 4, 0), Color = color, Material = material, Transparency = 0.15 })
		else
			p = mk(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * size, CFrame = cf, Color = color, Material = material })
		end
		animate(p, "spin", hinge, speed, 0, 1)
	end
end

----------------------------------------------------------------------
-- Anime-Gesicht
----------------------------------------------------------------------
local function face(model, s, irisColor, eyeScale)
	eyeScale = eyeScale or 1
	local r = s / 2
	local function onSurface(x, y, depth)
		local yaw = -math.asin(math.clamp(x / r, -0.95, 0.95))
		local pitch = math.asin(math.clamp(y / r, -0.95, 0.95))
		local z = -math.sqrt(math.max(0, r * r - x * x - y * y)) + depth
		return CFrame.new(x, y, z) * CFrame.Angles(pitch, yaw, 0)
	end
	for _, side in { -1, 1 } do
		local ex, ey = side * s * 0.21, s * 0.04
		-- große dunkle Iris
		blob(model, Vector3.new(s * 0.22, s * 0.3, s * 0.06) * eyeScale, onSurface(ex, ey, s * 0.02), darken(irisColor, 0.55))
		-- farbiger Schimmer unten in der Iris
		blob(model, Vector3.new(s * 0.15, s * 0.12, s * 0.05) * eyeScale, onSurface(ex, ey - s * 0.07, 0), irisColor, Enum.Material.Neon)
		-- Glanzpunkte (das typische Anime-Funkeln)
		blob(model, Vector3.new(s * 0.09, s * 0.09, s * 0.04) * eyeScale, onSurface(ex - side * s * 0.04, ey + s * 0.07, -s * 0.01), WHITE, Enum.Material.Neon)
		blob(model, Vector3.new(s * 0.04, s * 0.04, s * 0.03) * eyeScale, onSurface(ex + side * s * 0.04, ey - s * 0.02, -s * 0.015), WHITE, Enum.Material.Neon)
		-- Wangenröte
		blob(model, Vector3.new(s * 0.14, s * 0.06, s * 0.03), onSurface(side * s * 0.33, -s * 0.12, 0), Color3.fromRGB(255, 120, 160), Enum.Material.Neon, 0.35)
	end
	-- kleiner Mund
	blob(model, Vector3.new(s * 0.07, s * 0.035, s * 0.03), onSurface(0, -s * 0.15, 0), Color3.fromRGB(60, 20, 40))
end

----------------------------------------------------------------------
-- Körperteile
----------------------------------------------------------------------
local function pointyEars(model, s, color, inner, len)
	len = len or 0.5
	for _, side in { -1, 1 } do
		local hinge = CFrame.new(side * s * 0.25, s * 0.38, 0)
		local cf = hinge * CFrame.Angles(0, 0, side * -0.35) * CFrame.new(0, s * len / 2, 0) * CFrame.Angles(0, math.pi / 2, 0)
		local ear = wedge(model, Vector3.new(s * 0.12, s * len, s * 0.32), cf, color)
		animate(ear, "wiggle", hinge, 2.2, 0.12, side)
		local inside = wedge(model, Vector3.new(s * 0.05, s * len * 0.7, s * 0.2), cf * CFrame.new(-s * 0.04, -s * len * 0.1, 0), inner, Enum.Material.Neon)
		animate(inside, "wiggle", hinge, 2.2, 0.12, side)
	end
end

local function roundEars(model, s, color, inner)
	for _, side in { -1, 1 } do
		local hinge = CFrame.new(side * s * 0.3, s * 0.38, 0)
		local ear = blob(model, Vector3.new(s * 0.42, s * 0.42, s * 0.12), hinge * CFrame.new(side * s * 0.05, s * 0.12, 0), color)
		animate(ear, "wiggle", hinge, 2.5, 0.15, side)
		local inside = blob(model, Vector3.new(s * 0.26, s * 0.26, s * 0.1), hinge * CFrame.new(side * s * 0.05, s * 0.12, -s * 0.02), inner, Enum.Material.Neon)
		animate(inside, "wiggle", hinge, 2.5, 0.15, side)
	end
end

local function tails(model, s, color, tip, count)
	for i = 1, count do
		local spread = (i - (count + 1) / 2) * 0.55
		local hinge = CFrame.new(0, -s * 0.15, s * 0.42) * CFrame.Angles(0, spread, 0)
		local tail = blob(model, Vector3.new(s * 0.22, s * 0.22, s * 0.7), hinge * CFrame.Angles(0.7, 0, 0) * CFrame.new(0, 0, s * 0.32), color)
		animate(tail, "wiggle", hinge, 2 + i * 0.3, 0.25, i % 2 == 0 and 1 or -1)
		if tip then
			local t = blob(model, Vector3.one * s * 0.2, hinge * CFrame.Angles(0.7, 0, 0) * CFrame.new(0, 0, s * 0.65), tip, Enum.Material.Neon)
			animate(t, "wiggle", hinge, 2 + i * 0.3, 0.25, i % 2 == 0 and 1 or -1)
		end
	end
end

local function wings(model, s, color, material, size, fire)
	size = size or 1
	local list = {}
	for _, side in { -1, 1 } do
		local hinge = CFrame.new(side * s * 0.35, s * 0.15, s * 0.2)
		for j = 0, 2 do
			local w = blob(
				model,
				Vector3.new(s * 0.9 * size - j * s * 0.15, s * (0.32 - j * 0.06) * size, s * 0.06),
				hinge * CFrame.Angles(0, side * 0.35, side * (0.35 - j * 0.3)) * CFrame.new(side * s * 0.42 * size, j * -s * 0.1, 0),
				j == 0 and color or lighten(color, 0.3),
				material
			)
			animate(w, "flap", hinge, 5, 0.45, side)
			if fire and j == 0 then
				local f = Instance.new("Fire")
				f.Color = fire[1]
				f.SecondaryColor = fire[2]
				f.Size = s * 1.2
				f.Heat = 6
				f.Parent = w
			end
			table.insert(list, w)
		end
	end
	return list
end

local function horns(model, s, color, material)
	for _, side in { -1, 1 } do
		local base = CFrame.new(side * s * 0.22, s * 0.38, s * 0.05) * CFrame.Angles(-0.4, 0, side * -0.4)
		rod(model, s * 0.4, s * 0.1, base * CFrame.new(0, s * 0.18, 0), color, material)
		mk(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.1, CFrame = base * CFrame.new(0, s * 0.4, 0), Color = color, Material = Enum.Material.Neon })
	end
end

local function spikes(model, s, color, material, n)
	for i = 1, n do
		local a = (i / n) * math.pi * 1.4 - math.pi * 0.7
		local cf = CFrame.Angles(0, 0, 0) * CFrame.Angles(-0.35 + math.sin(i * 1.7) * 0.25, a, 0) * CFrame.new(0, 0, s * 0.45) * CFrame.Angles(math.pi / 2 - 0.4, 0, 0)
		wedge(model, Vector3.new(s * 0.12, s * 0.38, s * 0.16), cf * CFrame.new(0, s * 0.12, 0), color, material)
	end
end

local function crown(model, s, gold, gem)
	local base = CFrame.new(0, s * 0.5, 0)
	rod(model, s * 0.14, s * 0.5, base, gold, Enum.Material.Foil)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		wedge(model, Vector3.new(s * 0.06, s * 0.2, s * 0.14), base * CFrame.Angles(0, a, 0) * CFrame.new(0, s * 0.16, -s * 0.22) * CFrame.Angles(0, math.pi / 2, 0), gold, Enum.Material.Foil)
	end
	mk(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.12, CFrame = base * CFrame.new(0, s * 0.02, -s * 0.26), Color = gem, Material = Enum.Material.Neon })
end

----------------------------------------------------------------------
-- Effekte
----------------------------------------------------------------------
-- Anime-Aura: Flammen-artiges Leuchten, das um den Körper nach oben steigt
local function aura(body, s, color, strength)
	return emitter(body, {
		Name = "Aura",
		Texture = TEX.fire,
		Color = cs(lighten(color, 0.4), color),
		Rate = 14 * strength,
		Lifetime = nr(0.5, 0.9),
		Speed = nr(s * 0.6, s * 1.2),
		Acceleration = Vector3.new(0, s * 2, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = ns(0.45, 1),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(20, 20),
		ZOffset = -1,
	})
end

-- Burst-Emitter: Rate 0, wird vom Client per :Emit() bei Power-Ups gezündet
local function burst(body, s, color, texture)
	return emitter(body, {
		Name = "Burst",
		Texture = texture or TEX.spark,
		Color = cs(WHITE, color),
		Rate = 0,
		Lifetime = nr(0.5, 1),
		Speed = nr(s * 3, s * 6),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.4), NumberSequenceKeypoint.new(1, 0) }),
		Drag = 4,
	})
end

local function zap(model, body, s, color, count)
	for i = 1, count do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(math.cos(i * 2.1) * s * 0.4, math.sin(i * 1.3) * s * 0.4, math.sin(i * 2.1) * s * 0.4)
		a0.Parent = body
		local a1 = Instance.new("Attachment")
		a1.Position = a0.Position * 2.6
		a1.Parent = body
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Color = cs(WHITE, color)
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Width0 = s * 0.08
		b.Width1 = s * 0.02
		b.FaceCamera = true
		b.Segments = 12
		b:SetAttribute("Zap", true)
		b.Parent = body
	end
end

----------------------------------------------------------------------
-- Element-Rezepte: Körperteile + Effekte
----------------------------------------------------------------------
local ELEMENTS = {}

ELEMENTS.Funken = function(model, body, s, c, a)
	roundEars(model, s, c, a)
	tails(model, s, c, a, 1)
	emitter(body, { Color = cs(a, WHITE), Rate = 6, Size = ns(s * 0.25, 0), Speed = nr(1, 2) })
end

ELEMENTS.Natur = function(model, body, s, c, a)
	-- Pilzhut mit Punkten
	local cap = blob(model, Vector3.new(s * 1.25, s * 0.55, s * 1.25), CFrame.new(0, s * 0.42, 0), a)
	animate(cap, "wiggle", CFrame.new(0, s * 0.3, 0), 1.6, 0.08, 1)
	for i = 1, 6 do
		local ang = i / 6 * math.pi * 2
		local dot = blob(model, Vector3.new(s * 0.18, s * 0.1, s * 0.18), CFrame.new(math.cos(ang) * s * 0.38, s * 0.6, math.sin(ang) * s * 0.38), WHITE, Enum.Material.Neon)
		animate(dot, "wiggle", CFrame.new(0, s * 0.3, 0), 1.6, 0.08, 1)
	end
	emitter(body, { Color = cs(Color3.fromRGB(150, 255, 120), Color3.fromRGB(60, 200, 80)), Rate = 5, Size = ns(s * 0.18, 0), Acceleration = Vector3.new(0, -1, 0), Speed = nr(0.5, 1.5) })
end

ELEMENTS.Licht = function(model, body, s, c, a)
	for _, side in { -1, 1 } do
		local hinge = CFrame.new(side * s * 0.15, s * 0.42, 0)
		local stalk = rod(model, s * 0.5, s * 0.05, hinge * CFrame.Angles(0, 0, side * -0.3) * CFrame.new(0, s * 0.25, 0), darken(c, 0.3))
		animate(stalk, "wiggle", hinge, 3, 0.2, side)
		local tip = mk(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.18, CFrame = hinge * CFrame.Angles(0, 0, side * -0.3) * CFrame.new(0, s * 0.52, 0), Color = a, Material = Enum.Material.Neon })
		animate(tip, "wiggle", hinge, 3, 0.2, side)
	end
	wings(model, s, lighten(a, 0.5), Enum.Material.Glass, 0.6)
	orbitRing(model, s, 4, s * 0.9, 0, 0.3, a, Enum.Material.Neon, s * 0.14, 1.4)
	emitter(body, { Color = cs(a), Rate = 8, Size = ns(s * 0.15, 0), Speed = nr(0.5, 1) })
	light(body, a, s * 6, 2.5)
end

ELEMENTS.Nebel = function(model, body, s, c, a)
	pointyEars(model, s, c, a, 0.55)
	tails(model, s, c, a, 3)
	emitter(body, { Texture = TEX.smoke, Color = cs(lighten(c, 0.5)), Rate = 6, Lifetime = nr(1.5, 2.5), Size = ns(s * 0.6, s * 1.2), Transparency = ns(0.6, 1), Speed = nr(0.3, 0.8), LightEmission = 0.4 })
end

ELEMENTS.Eis = function(model, body, s, c, a)
	for i = 1, 5 do
		local ang = (i - 3) * 0.45
		mk(model, { Size = Vector3.new(s * 0.14, s * 0.45, s * 0.14), CFrame = CFrame.Angles(-0.5, ang, 0) * CFrame.new(0, s * 0.45, s * 0.1) * CFrame.Angles(0, math.pi / 4, 0), Color = a, Material = Enum.Material.Glass, Transparency = 0.2 })
	end
	orbitRing(model, s, 6, s * 0.95, s * 0.05, 0.25, lighten(c, 0.3), Enum.Material.Neon, s * 0.18, 1.6, "shard")
	emitter(body, { Color = cs(WHITE, lighten(c, 0.4)), Rate = 8, Size = ns(s * 0.18, 0), Acceleration = Vector3.new(0, -2, 0), Speed = nr(0.5, 1.5) })
end

ELEMENTS.Kosmos = function(model, body, s, c, a)
	pointyEars(model, s, c, a, 0.42)
	tails(model, s, c, a, 1)
	orbitRing(model, s, 8, s * 0.42, s * 0.78, 0.15, a, Enum.Material.Neon, s * 0.1, 1.2)
	emitter(body, { Color = cs(a, Color3.fromRGB(180, 140, 255)), Rate = 10, Size = ns(s * 0.2, 0), Speed = nr(0.5, 1.5) })
end

ELEMENTS.Feuer = function(model, body, s, c, a)
	spikes(model, s, a, Enum.Material.Neon, 11)
	roundEars(model, s, c, a)
	local f = Instance.new("Fire")
	f.Color = a
	f.SecondaryColor = Color3.fromRGB(255, 220, 80)
	f.Size = s * 1.4
	f.Heat = 9
	f.Parent = body
	emitter(body, { Texture = TEX.ember, Color = cs(Color3.fromRGB(255, 220, 80), a), Rate = 14, Speed = nr(2, 4), Acceleration = Vector3.new(0, 4, 0), Size = ns(s * 0.2, 0) })
	light(body, a, s * 6, 3, true)
end

ELEMENTS.Aurora = function(model, body, s, c, a)
	-- Geweih
	for _, side in { -1, 1 } do
		local base = CFrame.new(side * s * 0.2, s * 0.4, 0) * CFrame.Angles(0, 0, side * -0.35)
		rod(model, s * 0.6, s * 0.07, base * CFrame.new(0, s * 0.3, 0), a, Enum.Material.Neon)
		for k = 1, 2 do
			rod(model, s * 0.3, s * 0.05, base * CFrame.new(0, s * (0.2 + k * 0.15), 0) * CFrame.Angles(0, 0, side * -0.9) * CFrame.new(0, s * 0.13, 0), a, Enum.Material.Neon)
		end
	end
	local rainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 160)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(120, 255, 200)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 255)),
	})
	emitter(body, { Texture = TEX.fire, Color = rainbow, Rate = 14, Lifetime = nr(1, 1.6), Speed = nr(1, 2), Acceleration = Vector3.new(0, 3, 0), Size = ns(s * 0.4, 0), Transparency = ns(0.4, 1) })
	orbitRing(model, s, 8, s * 1.05, 0, 0.45, a, Enum.Material.Neon, s * 0.12, 1)
end

ELEMENTS.Blitz = function(model, body, s, c, a)
	horns(model, s, a, Enum.Material.Neon)
	wings(model, s, darken(c, 0.2), Enum.Material.SmoothPlastic, 1)
	tails(model, s, c, a, 1)
	zap(model, body, s, a, 4)
	emitter(body, { Texture = TEX.ember, Color = cs(WHITE, a), Rate = 18, Speed = nr(3, 6), Size = ns(s * 0.12, 0), Lifetime = nr(0.2, 0.4) })
	light(body, a, s * 7, 3, true)
end

ELEMENTS.Phoenix = function(model, body, s, c, a)
	-- Federkamm
	for i = -1, 1 do
		local f = wedge(model, Vector3.new(s * 0.08, s * 0.45, s * 0.25), CFrame.new(i * s * 0.1, s * 0.6, s * 0.05) * CFrame.Angles(0, math.pi / 2, i * -0.35), a, Enum.Material.Neon)
		animate(f, "wiggle", CFrame.new(0, s * 0.45, 0), 3, 0.15, 1)
	end
	wings(model, s, a, Enum.Material.Neon, 1.25, { Color3.fromRGB(90, 140, 255), a })
	tails(model, s, a, Color3.fromRGB(120, 180, 255), 3)
	emitter(body, { Texture = TEX.ember, Color = cs(a, Color3.fromRGB(90, 140, 255)), Rate = 16, Speed = nr(1, 3), Acceleration = Vector3.new(0, 3, 0), Size = ns(s * 0.2, 0) })
	light(body, a, s * 7, 3, true)
end

ELEMENTS.Leere = function(model, body, s, c, a)
	-- Flossen
	for _, side in { -1, 1 } do
		local hinge = CFrame.new(side * s * 0.45, -s * 0.1, 0)
		local fin = blob(model, Vector3.new(s * 0.6, s * 0.12, s * 0.35), hinge * CFrame.new(side * s * 0.25, 0, 0) * CFrame.Angles(0, 0, side * -0.4), c)
		animate(fin, "flap", hinge, 2.4, 0.35, side)
	end
	local tailHinge = CFrame.new(0, 0, s * 0.45)
	local fluke = blob(model, Vector3.new(s * 0.9, s * 0.12, s * 0.4), tailHinge * CFrame.new(0, s * 0.1, s * 0.3) * CFrame.Angles(-0.3, 0, 0), a, Enum.Material.Neon)
	animate(fluke, "wiggle", tailHinge, 1.8, 0.3, 1)
	-- Schwarzes-Loch-Ring
	local ringHinge = CFrame.new(0, 0, 0) * CFrame.Angles(0.35, 0, 0)
	local disc = mk(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(s * 0.04, s * 2.4, s * 2.4), CFrame = ringHinge * CFrame.Angles(0, 0, math.pi / 2), Color = a, Material = Enum.Material.Neon, Transparency = 0.7 })
	animate(disc, "spin", ringHinge, 0.8, 0, 1)
	orbitRing(model, s, 12, s * 1.2, 0, 0.35, darken(a, 0.5), Enum.Material.Neon, s * 0.12, 0.8)
	emitter(body, { Texture = TEX.smoke, Color = cs(a, BLACK), Rate = 10, Lifetime = nr(1, 1.8), Size = ns(s * 0.6, s * 1.4), Transparency = ns(0.4, 1), Speed = nr(0.5, 1), LightEmission = 0.6 })
	light(body, a, s * 6, 2.5)
end

ELEMENTS.Goettlich = function(model, body, s, c, a)
	crown(model, s, a, Color3.fromRGB(255, 70, 140))
	wings(model, s, WHITE, Enum.Material.Neon, 1.2)
	orbitRing(model, s, 12, s * 0.45, s * 0.95, 0, a, Enum.Material.Neon, s * 0.08, 1.5)
	emitter(body, { Texture = TEX.spark, Color = cs(a, WHITE), Rate = 20, Size = ns(s * 0.3, 0), Speed = nr(2, 4) })
	-- Lichtsäule
	emitter(body, { Texture = TEX.fire, Color = cs(lighten(a, 0.5)), Rate = 10, Lifetime = nr(1.5, 2), Speed = nr(4, 6), SpreadAngle = Vector2.new(4, 4), EmissionDirection = Enum.NormalId.Top, Size = ns(s * 0.8, s * 0.2), Transparency = ns(0.6, 1) })
	light(body, a, s * 8, 4)
end

----------------------------------------------------------------------
-- Mutationen: zusätzliche Überlagerung
----------------------------------------------------------------------
local MUTATIONS = {
	Golden = function(model, body, s, m)
		body.Material = Enum.Material.Foil
		emitter(body, { Color = cs(m.color, WHITE), Rate = 12, Size = ns(s * 0.3, 0) })
	end,
	Diamant = function(model, body, s, m)
		body.Material = Enum.Material.Glass
		body.Transparency = 0.15
		emitter(body, { Color = cs(WHITE, m.color), Rate = 16, Size = ns(s * 0.35, 0), Speed = nr(0.5, 1.5) })
	end,
	Elektro = function(model, body, s, m)
		zap(model, body, s, m.color, 3)
		light(body, m.color, s * 5, 2, true)
	end,
	Kosmisch = function(model, body, s, m)
		body.Material = Enum.Material.Neon
		orbitRing(model, s, 10, s * 1.3, 0, -0.5, Color3.fromRGB(200, 170, 255), Enum.Material.Neon, s * 0.08, -1.2)
		emitter(body, { Color = cs(Color3.fromRGB(150, 120, 255), WHITE), Rate = 14, Size = ns(s * 0.25, 0) })
	end,
	Blutmond = function(model, body, s, m)
		body.Material = Enum.Material.Neon
		local f = Instance.new("Fire")
		f.Color = m.color
		f.SecondaryColor = BLACK
		f.Size = s * 1.6
		f.Heat = 8
		f.Parent = body
		emitter(body, { Texture = TEX.smoke, Color = cs(m.color, BLACK), Rate = 8, Size = ns(s * 0.6, s * 1.2), Transparency = ns(0.5, 1), LightEmission = 0.3 })
	end,
}

----------------------------------------------------------------------
-- Öffentlich
----------------------------------------------------------------------
function Builder.Build(def, mutId)
	local style = def.style or { element = "Funken", color = Config.Rarities[def.rarity].color, accent = WHITE, anim = "hop" }
	local mut = mutId and Config.MutationById[mutId]
	local s = Config.Rarities[def.rarity].size
	local color = mut and mut.color or style.color
	local accent = style.accent

	local model = Instance.new("Model")
	model.Name = def.id

	local body = mk(model, {
		Name = "Body",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * s,
		CFrame = CFrame.new(),
		Color = color,
		Material = (def.rank or 1) >= 6 and Enum.Material.Neon or Enum.Material.SmoothPlastic,
	})
	model.PrimaryPart = body

	-- heller Bauch
	blob(model, Vector3.new(s * 0.62, s * 0.55, s * 0.4), CFrame.new(0, -s * 0.18, -s * 0.28), lighten(color, 0.55))
	face(model, s, accent, (def.rank or 1) >= 5 and 1.1 or 1)

	local recipe = ELEMENTS[style.element]
	if recipe then
		recipe(model, body, s, color, accent)
	end
	if mut and MUTATIONS[mut.id] then
		MUTATIONS[mut.id](model, body, s, mut)
	end

	-- Ab Episch: Anime-Kraft-Aura, ab Legendär stärker
	local rank = def.rank or 1
	if rank >= 4 or mut then
		aura(body, s, mut and mut.color or accent, rank >= 5 and 1.6 or 1)
	end
	burst(body, s, mut and mut.color or accent)
	light(body, mut and mut.color or accent, s * 3, mut and 2.5 or 1.2)

	model:SetAttribute("Anim", style.anim)
	model:SetAttribute("Rank", rank)
	model:SetAttribute("FxColor", mut and mut.color or accent)
	return model
end

return Builder
