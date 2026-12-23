-- RIFTBORN – lobby + arenas, built from code at any origin. Every match gets its own copy.
local Arenas = {}
local V, CF, ANG, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local rad, pi = math.rad, math.pi

Arenas.Radius = 62

local function kit(folder: Instance, origin: CFrame)
	local k = {}
	function k.part(size, cf, color, material, o)
		o = o or {}
		local p: any = Instance.new(if o.wedge then "WedgePart" else "Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if o.shape == "cyl" then
			p.Shape = Enum.PartType.Cylinder
		elseif o.shape == "ball" then
			p.Shape = Enum.PartType.Ball
		end
		p.Size = size
		p.CFrame = origin * cf
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.CanCollide = not o.ghost
		p.CanTouch = false
		p.CastShadow = not o.ghost and not o.noShadow
		p.Transparency = o.t or 0
		if o.name then
			p.Name = o.name
		end
		if o.anim then
			-- client animates tagged decoration: "spin" / "float" / "pulse"
			p:SetAttribute("Deco", o.anim)
			p:AddTag("Deco")
		end
		p.Parent = folder
		return p
	end
	function k.disc(r, h, cf, color, material, o)
		o = o or {}
		o.shape = "cyl"
		return k.part(V(h, r * 2, r * 2), cf * ANG(0, 0, pi / 2), color, material, o)
	end
	function k.ring(r, n, y, size, color, material, o)
		for i = 1, n do
			local a = i / n * pi * 2
			k.part(size, ANG(0, a, 0) * CF(0, y, -r), color, material, o)
		end
	end
	function k.light(p, color, range, brightness)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, range, brightness or 2
		l.Parent = p
	end
	function k.emit(p, color, rate, size, life, speed, accel)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Rate = rate
		e.Size = NumberSequence.new(size, 0)
		e.Lifetime = NumberRange.new(life * 0.6, life)
		e.Speed = NumberRange.new(speed * 0.4, speed)
		e.SpreadAngle = Vector2.new(50, 50)
		e.Acceleration = accel or Vector3.zero
		e.Parent = p
	end
	-- crystal = stretched, rotated box with glow
	function k.crystal(cf, h, w, color, o)
		k.part(V(w, h, w), cf * CF(0, h * 0.35, 0) * ANG(0, rad(45), 0), color, M.Glass, o or { t = 0.15 })
		k.part(V(w * 0.45, h * 0.86, w * 0.45), cf * CF(0, h * 0.35, 0), color:Lerp(Color3.new(1, 1, 1), 0.4), M.Neon, { ghost = true })
	end
	return k
end

local function walls(k, r, h)
	for i = 1, 16 do
		local a = i / 16 * pi * 2
		k.part(V(r * 0.42, h, 2), ANG(0, a, 0) * CF(0, h / 2, -r), Color3.new(1, 1, 1), nil, { t = 1, noShadow = true, name = "Boundary" })
	end
end

local B = {}

function B.Neon(k, R, rng)
	k.part(V(R * 2 + 12, 6, R * 2 + 12), CF(0, -3, 0), C3(24, 26, 38), M.DiamondPlate)
	k.part(V(R * 2 + 12, 90, R * 2 + 12), CF(0, -51, 0), C3(18, 20, 32), M.Concrete)
	for i = -5, 5 do
		k.part(V(0.35, 0.08, R * 2), CF(i * 11, 0.05, 0), C3(0, 180, 215), M.Neon, { ghost = true })
		k.part(V(R * 2, 0.08, 0.35), CF(0, 0.05, i * 11), C3(0, 180, 215), M.Neon, { ghost = true })
	end
	k.disc(16, 0.12, CF(0, 0.04, 0), C3(255, 40, 160), M.Neon, { ghost = true })
	k.disc(15.2, 0.16, CF(0, 0.05, 0), C3(24, 26, 38), M.DiamondPlate, { ghost = true })
	k.disc(9, 0.14, CF(0, 0.09, 0), C3(0, 235, 255), M.Neon, { ghost = true })
	k.disc(8.4, 0.18, CF(0, 0.1, 0), C3(24, 26, 38), M.DiamondPlate, { ghost = true })
	-- roof edge + railings
	for i = 0, 3 do
		local c = ANG(0, i * pi / 2, 0)
		k.part(V(R * 2 + 12, 3, 3), c * CF(0, 1.5, -R - 5), C3(40, 44, 62), M.Metal)
		k.part(V(R * 2 + 12, 0.4, 3.2), c * CF(0, 3.1, -R - 5), if i % 2 == 0 then C3(255, 40, 160) else C3(0, 235, 255), M.Neon, { ghost = true })
	end
	-- props: vents, antennas
	for i = 1, 6 do
		local a = i / 6 * pi * 2 + 0.4
		local c = ANG(0, a, 0) * CF(0, 0, -R + 3)
		k.part(V(9, 6, 6), c * CF(0, 3, 0), C3(54, 60, 80), M.Metal)
		k.part(V(7, 0.5, 6.2), c * CF(0, 4, 0), C3(0, 235, 255), M.Neon, { ghost = true })
		k.part(V(0.6, 18, 0.6), c * CF(3, 13, 0), C3(70, 76, 98), M.Metal)
		k.part(V(1, 1, 1), c * CF(3, 22.4, 0), C3(255, 40, 80), M.Neon, { ghost = true, shape = "ball", anim = "pulse" })
	end
	-- skyline with lit window bands
	local cols = { C3(0, 235, 255), C3(255, 40, 160), C3(255, 190, 60), C3(150, 90, 255) }
	for i = 1, 26 do
		local a = i / 26 * pi * 2 + rng:NextNumber(-0.08, 0.08)
		local d = R + rng:NextNumber(55, 150)
		local w, h = rng:NextNumber(22, 44), rng:NextNumber(60, 190)
		local c = ANG(0, a, 0) * CF(0, h / 2 - 70, -d)
		k.part(V(w, h, w), c, C3(16, 18, 32), M.Concrete, { noShadow = true })
		local col = cols[rng:NextInteger(1, 4)]
		for j = 1, 4 do
			k.part(V(w * 0.8, 1.1, w + 0.4), c * CF(0, h * 0.5 - j * h * 0.17, 0), col, M.Neon, { ghost = true, t = 0.15 })
		end
		k.part(V(1, h * 0.96, 1), c * CF(w / 2, 0, w / 2), col, M.Neon, { ghost = true })
	end
	-- giant holo billboards + rings
	for i = 0, 2 do
		local c = ANG(0, i * pi * 2 / 3 + 0.5, 0) * CF(0, 26, -R - 26)
		k.part(V(44, 22, 1), c, C3(20, 20, 40), M.Metal)
		k.part(V(42, 20, 1.2), c, cols[i + 1], M.Neon, { ghost = true, t = 0.35, anim = "pulse" })
		for j = -2, 2 do
			k.part(V(3, 4 + math.abs(j) * 3, 1.6), c * CF(j * 7, 0, 0), Color3.new(1, 1, 1), M.Neon, { ghost = true })
		end
	end
	k.ring(24, 24, 46, V(5, 0.6, 0.6), C3(0, 235, 255), M.Neon, { ghost = true, anim = "spin" })
end

function B.Crater(k, R, rng)
	k.disc(R + 5, 10, CF(0, -5, 0), C3(48, 36, 36), M.Basalt)
	k.disc(R + 130, 3, CF(0, -14, 0), C3(255, 88, 14), M.CrackedLava, { noShadow = true })
	k.disc(R + 128, 1, CF(0, -12.8, 0), C3(255, 110, 20), M.Neon, { ghost = true, t = 0.45 })
	-- glowing cracks
	for i = 1, 26 do
		local a, d = rng:NextNumber(0, pi * 2), rng:NextNumber(6, R - 6)
		local c = ANG(0, a, 0) * CF(0, 0.05, -d) * ANG(0, rng:NextNumber(0, pi), 0)
		k.part(V(0.7, 0.12, rng:NextNumber(5, 13)), c, C3(255, 120, 20), M.Neon, { ghost = true })
		k.part(V(0.5, 0.12, rng:NextNumber(3, 7)), c * CF(1.6, 0, 3) * ANG(0, 0.9, 0), C3(255, 160, 40), M.Neon, { ghost = true })
	end
	for i = 1, 40 do
		local a, d = rng:NextNumber(0, pi * 2), rng:NextNumber(4, R)
		k.disc(rng:NextNumber(3, 7), rng:NextNumber(0.1, 0.35), ANG(0, a, 0) * CF(0, 0, -d), C3(58 + rng:NextInteger(0, 14), 44, 44), M.Basalt, { noShadow = true, ghost = true })
	end
	-- spires around the rim, some leaning in like claws
	for i = 1, 18 do
		local a = i / 18 * pi * 2
		local h = rng:NextNumber(18, 46)
		local c = ANG(0, a, 0) * CF(0, -4, -R - 7) * ANG(rad(rng:NextNumber(4, 20)), 0, rad(rng:NextNumber(-8, 8)))
		k.part(V(11, h, 10), c * CF(0, h / 2, 0), C3(52, 40, 42), M.Basalt)
		k.part(V(9, h * 0.6, 10), c * CF(0, h + h * 0.3, 0), C3(44, 34, 36), M.Basalt, { wedge = true })
		k.part(V(1.2, h * 0.9, 10.3), c * CF(rng:NextNumber(-3, 3), h * 0.45, 0), C3(255, 110, 20), M.Neon, { ghost = true })
	end
	-- lava falls + volcano
	for i = 0, 3 do
		local c = ANG(0, i * pi / 2 + 0.6, 0)
		k.part(V(58, 110, 40), c * CF(0, 30, -R - 95), C3(40, 30, 32), M.Basalt, { noShadow = true })
		k.part(V(16, 104, 2), c * CF(0, 28, -R - 74.5), C3(255, 120, 20), M.Neon, { ghost = true, anim = "pulse" })
		k.part(V(24, 98, 1.5), c * CF(0, 26, -R - 74.8), C3(200, 50, 8), M.CrackedLava, { ghost = true })
	end
	for i = 1, 10 do
		local p = k.part(V(6, 1, 6), ANG(0, i / 10 * pi * 2, 0) * CF(0, -8, -R - 14), C3(255, 120, 20), M.Neon, { ghost = true, t = 1 })
		k.emit(p, C3(255, 160, 50), 12, 1.1, 5, 14, V(0, 4, 0))
		k.light(p, C3(255, 110, 30), 46, 3)
	end
	for i = 1, 9 do
		local a, d = rng:NextNumber(0, pi * 2), rng:NextNumber(R + 30, R + 80)
		k.part(V(rng:NextNumber(6, 14), rng:NextNumber(5, 10), rng:NextNumber(6, 14)), ANG(0, a, 0) * CF(0, rng:NextNumber(8, 40), -d) * ANG(a, a, 0), C3(60, 46, 46), M.Basalt, { noShadow = true, anim = "float" })
	end
end

local function gate(k, c, s, main, cap, glow)
	for _, x in { -1, 1 } do
		k.part(V(2.4 * s, 22 * s, 2.4 * s), c * CF(x * 9 * s, 11 * s, 0) * ANG(0, 0, rad(-x * 2)), main, M.Wood)
		k.part(V(3.4 * s, 2 * s, 3.4 * s), c * CF(x * 9.3 * s, 1 * s, 0), cap, M.Slate)
	end
	k.part(V(28 * s, 2 * s, 3 * s), c * CF(0, 22.6 * s, 0), main, M.Wood)
	k.part(V(31 * s, 1.2 * s, 4 * s), c * CF(0, 24.2 * s, 0), cap, M.Slate)
	k.part(V(22 * s, 1.5 * s, 1.8 * s), c * CF(0, 17.6 * s, 0), main, M.Wood)
	k.part(V(3 * s, 4 * s, 0.8 * s), c * CF(0, 20 * s, 0), glow, M.Neon, { ghost = true })
end

function B.Frost(k, R, rng)
	k.disc(R + 6, 8, CF(0, -4, 0), C3(196, 210, 226), M.Snow)
	k.disc(R - 16, 0.5, CF(0, 0, 0), C3(110, 164, 204), M.Ice, { noShadow = true })
	k.disc(R - 17.4, 0.56, CF(0, 0.01, 0), C3(122, 166, 202), M.Ice, { noShadow = true })
	k.ring(20, 32, 0.32, V(3.2, 0.1, 0.5), C3(120, 220, 255), M.Neon, { ghost = true })
	k.ring(9, 18, 0.32, V(2.4, 0.1, 0.4), C3(255, 255, 255), M.Neon, { ghost = true })
	for i = 1, 8 do
		k.part(V(0.5, 0.1, 12), ANG(0, i / 8 * pi * 2, 0) * CF(0, 0.32, -14.5), C3(120, 220, 255), M.Neon, { ghost = true })
	end
	k.disc(R + 240, 4, CF(0, -40, 0), C3(206, 222, 240), M.Snow, { noShadow = true })
	for i = 0, 3 do
		gate(k, ANG(0, i * pi / 2, 0) * CF(0, 0, -R - 1), 1.15, C3(176, 42, 52), C3(44, 50, 66), C3(140, 225, 255))
	end
	-- lantern posts + crystals
	for i = 1, 16 do
		local a = i / 16 * pi * 2 + pi / 16
		if i % 2 == 0 then
			local c = ANG(0, a, 0) * CF(0, 0, -R + 3)
			k.part(V(2.4, 3, 2.4), c * CF(0, 1.5, 0), C3(92, 100, 116), M.Slate)
			local l = k.part(V(2.2, 2.4, 2.2), c * CF(0, 4.2, 0), C3(255, 206, 130), M.Neon, {})
			k.light(l, C3(255, 200, 130), 24, 2)
			k.part(V(4, 0.8, 4), c * CF(0, 5.8, 0), C3(70, 78, 94), M.Slate)
			k.part(V(5, 0.5, 5), c * CF(0, 6.3, 0), C3(240, 248, 255), M.Snow)
		else
			for _ = 1, 4 do
				k.crystal(ANG(0, a + rng:NextNumber(-0.1, 0.1), 0) * CF(0, -1, -R - rng:NextNumber(4, 16)) * ANG(rad(rng:NextNumber(-22, 22)), 0, rad(rng:NextNumber(-22, 22))), rng:NextNumber(14, 34), rng:NextNumber(3, 6), C3(120, 205, 250))
			end
		end
	end
	-- pagodas
	for i = 0, 3 do
		local c = ANG(0, i * pi / 2 + pi / 4, 0) * CF(0, -12, -R - 56)
		for f = 0, 3 do
			local w = 34 - f * 6
			k.part(V(w * 0.72, 13, w * 0.72), c * CF(0, 6 + f * 16, 0), C3(140, 52, 58), M.Wood, { noShadow = true })
			k.part(V(w * 0.74, 3, w * 0.4), c * CF(0, 6 + f * 16, 0), C3(255, 210, 140), M.Neon, { ghost = true })
			k.part(V(w, 1.8, w), c * CF(0, 13.4 + f * 16, 0), C3(48, 56, 74), M.Slate, { noShadow = true })
			k.part(V(w * 0.94, 1.4, w * 0.94), c * CF(0, 14.8 + f * 16, 0), C3(240, 248, 255), M.Snow, { noShadow = true })
		end
		k.part(V(1.4, 14, 1.4), c * CF(0, 70, 0), C3(214, 178, 90), M.Metal)
	end
	-- mountains
	for i = 1, 16 do
		local a = i / 16 * pi * 2
		local h = rng:NextNumber(90, 190)
		for s = 0, 1 do
			k.part(V(110, h, 60), ANG(0, a, 0) * CF(0, h / 2 - 50, -R - 190) * ANG(0, s * pi, 0) * CF(0, 0, -30), C3(176, 198, 224), M.Glacier, { wedge = true, noShadow = true })
		end
	end
	local sky = k.part(V(150, 1, 150), CF(0, 60, 0), C3(255, 255, 255), nil, { ghost = true, t = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rate, e.Lifetime, e.Speed = 90, NumberRange.new(7, 9), NumberRange.new(7, 11)
	e.Size, e.SpreadAngle = NumberSequence.new(0.35), Vector2.new(25, 25)
	e.Parent = sky
end

function B.Citadel(k, R, rng)
	k.disc(R + 5, 6, CF(0, -3, 0), C3(34, 28, 50), M.Slate)
	k.disc(R - 2, 0.4, CF(0, 0, 0), C3(46, 38, 68), M.Marble, { noShadow = true })
	for _, rr in { { 48, 44 }, { 30, 30 }, { 14, 18 } } do
		k.ring(rr[1], rr[2], 0.26, V(rr[1] * 0.1, 0.12, 0.7), C3(190, 80, 255), M.Neon, { ghost = true })
	end
	for i = 1, 6 do
		k.part(V(0.6, 0.12, 33), ANG(0, i / 6 * pi * 2, 0) * CF(0, 0.26, -31), C3(190, 80, 255), M.Neon, { ghost = true })
		k.part(V(0.5, 0.12, 26), ANG(0, i / 6 * pi * 2, 0) * CF(0, 0.26, -12) * ANG(0, pi / 2, 0), C3(255, 70, 140), M.Neon, { ghost = true })
	end
	-- underside + chains of rock
	for i = 1, 5 do
		k.disc(R - i * 9, 14, CF(0, -6 - i * 12, 0), C3(28, 24, 42), M.Slate, { noShadow = true })
	end
	-- broken pillars with floating tops
	for i = 1, 12 do
		local c = ANG(0, i / 12 * pi * 2, 0) * CF(0, 0, -R - 1)
		local h = rng:NextNumber(14, 26)
		k.part(V(7, 2, 7), c * CF(0, 1, 0), C3(60, 50, 88), M.Marble)
		k.part(V(h, 5, 5), c * CF(0, h / 2, 0) * ANG(0, 0, pi / 2), C3(52, 44, 78), M.Marble, { shape = "cyl" })
		k.part(V(1, h * 0.8, 5.3), c * CF(0, h / 2, 0), C3(190, 80, 255), M.Neon, { ghost = true })
		k.part(V(6, 5, 5), c * CF(0, h + 7, 0) * ANG(0, 0.4, pi / 2 + 0.15), C3(52, 44, 78), M.Marble, { shape = "cyl", anim = "float" })
	end
	-- the rift: black hole with accretion rings
	local hole = CF(0, 86, -R - 170)
	k.part(V(84, 84, 84), hole, C3(4, 2, 10), M.Neon, { shape = "ball", ghost = true })
	for j = 0, 3 do
		for i = 1, 48 do
			local a = i / 48 * pi * 2
			k.part(V(9 + j * 2, 1.1, 5 - j), hole * ANG(rad(68), 0, rad(14)) * ANG(0, a, 0) * CF(0, 0, -(56 + j * 11)), if j % 2 == 0 then C3(200, 90, 255) else C3(255, 120, 190), M.Neon, { ghost = true, t = 0.1 + j * 0.18 })
		end
	end
	for i = 1, 34 do
		local a, d = rng:NextNumber(0, pi * 2), rng:NextNumber(R + 26, R + 130)
		local s = rng:NextNumber(5, 20)
		k.part(V(s, s * 0.7, s), ANG(0, a, 0) * CF(0, rng:NextNumber(-40, 60), -d) * ANG(a * 3, a, a), C3(44, 38, 64), M.Slate, { noShadow = true, anim = "float" })
	end
	for i = 1, 6 do
		k.crystal(ANG(0, i / 6 * pi * 2 + 0.26, 0) * CF(0, -1, -R + 1) * ANG(rad(-12), 0, 0), 14, 3, C3(170, 80, 255))
	end
	local p = k.part(V(R * 2, 1, R * 2), CF(0, -2, 0), C3(0, 0, 0), nil, { ghost = true, t = 1 })
	k.emit(p, C3(200, 110, 255), 34, 0.9, 6, 7, V(0, 2, 0))
end

local function blossom(k, c, s, rng, leaf)
	k.part(V(13 * s, 2.2 * s, 2.2 * s), c * CF(0, 6 * s, 0) * ANG(0, 0, pi / 2 + 0.08), C3(92, 62, 54), M.Wood, { shape = "cyl" })
	for i = 1, 3 do
		k.part(V(9 * s, 1.1 * s, 1.1 * s), c * CF(0, 11 * s, 0) * ANG(0, i * 2.1, 0) * CF(3 * s, 2 * s, 0) * ANG(0, 0, 0.7), C3(92, 62, 54), M.Wood, { shape = "cyl" })
	end
	for i = 1, 9 do
		local a = i * 2.4
		local d = (if i <= 2 then 1 else 5.2) * s
		local z = rng:NextNumber(8, 11.5) * s
		local p = k.part(V(z, z * 0.8, z), c * CF(math.cos(a) * d, (15 + rng:NextNumber(-1.5, 3)) * s, math.sin(a) * d) * ANG(a, a, 0), leaf:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.28)), M.Grass, { ghost = true })
		p.CastShadow = true
		local puff = Instance.new("SpecialMesh")
		puff.MeshType = Enum.MeshType.Sphere
		puff.Parent = p
		if i == 1 then
			k.emit(p, leaf, 5, 0.6, 7, 3, V(0.8, -1.4, 0))
		end
	end
end

function B.Garden(k, R, rng)
	k.disc(R + 6, 7, CF(0, -3.5, 0), C3(104, 168, 92), M.Grass)
	k.disc(R - 12, 0.4, CF(0, 0, 0), C3(136, 128, 118), M.Limestone, { noShadow = true })
	k.disc(R - 14, 0.46, CF(0, 0, 0), C3(158, 150, 138), M.Marble, { noShadow = true })
	k.ring(30, 40, 0.28, V(3.8, 0.1, 0.6), C3(255, 205, 100), M.Neon, { ghost = true })
	k.ring(12, 20, 0.28, V(2.8, 0.1, 0.5), C3(255, 205, 100), M.Neon, { ghost = true })
	for i = 1, 8 do
		k.part(V(0.5, 0.1, 17), ANG(0, i / 8 * pi * 2, 0) * CF(0, 0.28, -21), C3(255, 205, 100), M.Neon, { ghost = true })
	end
	for i = 1, 5 do
		k.disc(R - i * 9, 13, CF(0, -7 - i * 11, 0), C3(128, 104, 88), M.Rock, { noShadow = true })
	end
	for i = 1, 10 do
		local a = i / 10 * pi * 2 + 0.31
		blossom(k, ANG(0, a, 0) * CF(0, 0, -R - 1), rng:NextNumber(1, 1.4), rng, if i % 3 == 0 then C3(255, 240, 250) else C3(255, 160, 200))
	end
	for i = 1, 12 do
		local a = i / 12 * pi * 2
		local c = ANG(0, a, 0) * CF(0, 0, -R + 9)
		if i % 3 ~= 0 then
			k.part(V(3.4, 1, 3.4), c * CF(0, 0.5, 0), C3(236, 230, 218), M.Marble)
			k.part(V(12, 2.2, 2.2), c * CF(0, 6.5, 0) * ANG(0, 0, pi / 2), C3(246, 242, 234), M.Marble, { shape = "cyl" })
			k.part(V(3.4, 1, 3.4), c * CF(0, 12.8, 0), C3(236, 230, 218), M.Marble)
			local b = k.part(V(2, 2, 2), c * CF(0, 15, 0), C3(255, 214, 120), M.Neon, { shape = "ball", ghost = true, anim = "float" })
			k.light(b, C3(255, 210, 130), 22, 1.6)
		end
	end
	-- floating islands with waterfalls and clouds
	for i = 1, 12 do
		local a, d, y = rng:NextNumber(0, pi * 2), rng:NextNumber(R + 60, R + 170), rng:NextNumber(-30, 60)
		local r = rng:NextNumber(12, 26)
		local c = ANG(0, a, 0) * CF(0, y, -d)
		k.disc(r, 5, c, C3(112, 178, 98), M.Grass, { noShadow = true })
		for j = 1, 3 do
			k.disc(r - j * r * 0.24, 9, c * CF(0, -2 - j * 8, 0), C3(128, 104, 88), M.Rock, { noShadow = true })
		end
		if i % 2 == 0 then
			k.part(V(4, 60, 1), c * CF(0, -28, r), C3(170, 226, 255), M.Neon, { ghost = true, t = 0.4 })
		else
			blossom(k, c * CF(0, 2, 0), 1.5, rng, C3(255, 160, 200))
		end
	end
	for i = 1, 22 do
		local a, d = rng:NextNumber(0, pi * 2), rng:NextNumber(R + 30, R + 260)
		local c = ANG(0, a, 0) * CF(0, rng:NextNumber(-70, -30), -d)
		for j = 1, 3 do
			local cloud = k.part(V(46, 16, 32) * rng:NextNumber(0.7, 1.4), c * CF(j * 22 - 44, rng:NextNumber(-4, 4), 0), Color3.new(1, 1, 1), M.SmoothPlastic, { ghost = true, t = 0.25 })
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = cloud
		end
	end
end

function Arenas.build(id: string, origin: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "Arena_" .. id
	local k = kit(folder, origin)
	B[id](k, Arenas.Radius, Random.new(#id * 97 + 5))
	walls(k, Arenas.Radius - 1, 60)
	folder.Parent = workspace
	return folder
end

-- Lobby = sky garden plus portals, statues and training dummies' plaza
function Arenas.lobby(origin: CFrame, text: (Instance, string, Color3, number) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	local k = kit(folder, origin)
	B.Garden(k, Arenas.Radius, Random.new(11))
	walls(k, Arenas.Radius - 1, 60)

	local function portal(a, color, title, name)
		local c = ANG(0, rad(a), 0) * CF(0, 0, -42)
		k.disc(9, 1, c * CF(0, 0.5, 0), C3(236, 230, 218), M.Marble)
		k.disc(7.4, 0.2, c * CF(0, 1.05, 0), color, M.Neon, { ghost = true })
		for i = 0, 17 do
			local t = i / 18 * pi * 2
			k.part(V(2.5, 1.6, 1.8), c * CF(math.cos(t) * 6.6, 8 + math.sin(t) * 6.6, 0) * ANG(0, 0, t + pi / 2), if i % 3 == 0 then color else C3(70, 62, 92), if i % 3 == 0 then M.Neon else M.Slate, { ghost = i % 3 == 0 })
		end
		local surf = k.part(V(0.3, 12, 12), c * CF(0, 8, 0) * ANG(0, pi / 2, 0), color, M.ForceField, { shape = "cyl", ghost = true, anim = "pulse", name = name })
		k.light(surf, color, 34, 3)
		k.emit(surf, color, 22, 0.9, 1.6, 4)
		text(surf, title, color, 12)
		return surf
	end
	local story = portal(28, C3(190, 90, 255), "STORY MODE", "StoryPortal")
	local pvp = portal(-28, C3(255, 90, 60), "PVP 1v1", "PvPPortal")

	-- centre monument
	k.disc(6, 1.2, CF(0, 0.6, 0), C3(236, 230, 218), M.Marble)
	k.disc(4, 1.4, CF(0, 1.6, 0), C3(214, 206, 192), M.Marble)
	k.crystal(CF(0, 5, 0), 11, 3, C3(150, 110, 255), { t = 0.15, anim = "float" })
	k.ring(5, 12, 9, V(1.6, 0.4, 0.4), C3(255, 205, 100), M.Neon, { ghost = true, anim = "spin" })
	folder.Parent = workspace
	return folder, story, pvp
end

return Arenas
