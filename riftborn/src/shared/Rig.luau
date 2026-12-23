-- RIFTBORN – character rigs built from code (elbows, knees, outfits, weapons).
-- No uploaded assets are needed. Animation is done by Animator (client) through joint C0.
local Rig = {}

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material

-- joint = { parent part, child part, offset in parent, offset in child }. Root part centre is 3 studs above the floor.
Rig.Joints = {
	Root = { "HumanoidRootPart", "LowerTorso", CF(0, -0.55, 0), CF(0, 0, 0) },
	Waist = { "LowerTorso", "UpperTorso", CF(0, 0.2, 0), CF(0, -0.75, 0) },
	Neck = { "UpperTorso", "Head", CF(0, 0.72, 0), CF(0, -0.6, 0) },
	LS = { "UpperTorso", "LeftUpperArm", CF(-1.18, 0.5, 0), CF(0.0, 0.42, 0) },
	LE = { "LeftUpperArm", "LeftLowerArm", CF(0, -0.5, 0), CF(0, 0.5, 0) },
	RS = { "UpperTorso", "RightUpperArm", CF(1.18, 0.5, 0), CF(0.0, 0.42, 0) },
	RE = { "RightUpperArm", "RightLowerArm", CF(0, -0.5, 0), CF(0, 0.5, 0) },
	LH = { "LowerTorso", "LeftUpperLeg", CF(-0.42, -0.2, 0), CF(0, 0.55, 0) },
	LK = { "LeftUpperLeg", "LeftLowerLeg", CF(0, -0.55, 0), CF(0, 0.55, 0) },
	RH = { "LowerTorso", "RightUpperLeg", CF(0.42, -0.2, 0), CF(0, 0.55, 0) },
	RK = { "RightUpperLeg", "RightLowerLeg", CF(0, -0.55, 0), CF(0, 0.55, 0) },
	Weapon = { "RightLowerArm", "WeaponGrip", CF(0, -0.6, 0), CF(0, 0, 0) },
	Weapon2 = { "LeftLowerArm", "WeaponGrip2", CF(0, -0.6, 0), CF(0, 0, 0) },
}
Rig.Order = { "Root", "Waist", "Neck", "LS", "LE", "RS", "RE", "LH", "LK", "RH", "RK", "Weapon", "Weapon2" }

local BODY = {
	LowerTorso = V(1.35, 0.55, 0.85),
	UpperTorso = V(1.75, 1.5, 0.95),
	Head = V(1.2, 1.2, 1.15),
	LeftUpperArm = V(0.68, 1.1, 0.72),
	LeftLowerArm = V(0.62, 1.15, 0.66),
	RightUpperArm = V(0.68, 1.1, 0.72),
	RightLowerArm = V(0.62, 1.15, 0.66),
	LeftUpperLeg = V(0.78, 1.2, 0.82),
	LeftLowerLeg = V(0.7, 1.15, 0.74),
	RightUpperLeg = V(0.78, 1.2, 0.82),
	RightLowerLeg = V(0.7, 1.15, 0.74),
}

local function newPart(class: string, name: string, size: Vector3, color: Color3, material: Enum.Material?)
	local p = Instance.new(class) :: any
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	return p
end

-- look = { skin, top, pants, trim, glow, hair, hairStyle, weapon, extras = {..}, eye, boots }
function Rig.build(look, name: string?)
	local model = Instance.new("Model")
	model.Name = name or "Fighter"
	local parts, joints, decos = {}, {}, {}

	local hrp = newPart("Part", "HumanoidRootPart", V(2, 2, 1), look.top)
	hrp.Transparency = 1
	hrp.Massless = false
	hrp.CanCollide = true
	hrp.CanQuery = true
	hrp.CFrame = CF(0, 3, 0)
	hrp.Parent = model
	parts.HumanoidRootPart = hrp

	local boots = look.boots or look.trim
	local colors = {
		LowerTorso = look.pants, UpperTorso = look.top, Head = look.skin,
		LeftUpperArm = look.sleeves or look.top, RightUpperArm = look.sleeves or look.top,
		LeftLowerArm = look.skin, RightLowerArm = look.skin,
		LeftUpperLeg = look.pants, RightUpperLeg = look.pants,
		LeftLowerLeg = look.pants, RightLowerLeg = look.pants,
	}
	for n, size in BODY do
		local p = newPart("Part", n, size, colors[n], look.bodyMaterial)
		if n == "Head" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = V(1.12, 1.12, 1.12)
			mesh.Parent = p
		end
		p.CastShadow = true
		p.Parent = model
		parts[n] = p
	end
	local function grip(n)
		local p = newPart("Part", n, V(0.2, 0.2, 0.2), look.trim)
		p.Transparency = 1
		p.Parent = model
		parts[n] = p
	end
	grip("WeaponGrip")
	grip("WeaponGrip2")

	for _, jn in Rig.Order do
		local j = Rig.Joints[jn]
		local a, b = parts[j[1]], parts[j[2]]
		b.CFrame = a.CFrame * j[3] * j[4]:Inverse()
		local m = Instance.new("Motor6D")
		m.Name = jn
		m.Part0 = a
		m.Part1 = b
		m.C0 = j[3]
		m.C1 = j[4]
		m.Parent = b
		joints[jn] = m
	end

	-- decoration welded to a body part
	local function deco(base: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: string?)
		local p = newPart(if shape == "wedge" then "WedgePart" else "Part", "Deco", size, color, material)
		if shape == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif shape == "cyl" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.CastShadow = false
		p.CFrame = parts[base].CFrame * offset
		local w = Instance.new("Weld")
		w.Part0 = parts[base]
		w.Part1 = p
		w.C0 = offset
		w.Parent = p
		p.Parent = model
		table.insert(decos, { part = p, base = base, offset = offset })
		return p
	end

	local trim, glow = look.trim, look.glow
	local dark = look.top:Lerp(Color3.new(0, 0, 0), 0.35)

	-- face -----------------------------------------------------------------
	if look.mask then
		deco("Head", V(1.08, 0.5, 0.12), CF(0, -0.24, -0.62), look.mask, M.SmoothPlastic)
	else
		deco("Head", V(0.2, 0.05, 0.05), CF(0, -0.33, -0.66), look.skin:Lerp(Color3.fromRGB(90, 20, 30), 0.6))
	end
	for _, s in { -1, 1 } do
		deco("Head", V(0.27, 0.32, 0.05), CF(s * 0.27, 0.02, -0.635), Color3.new(1, 1, 1))
		deco("Head", V(0.18, 0.28, 0.05), CF(s * 0.25, 0.0, -0.66), look.eye or glow, M.Neon)
		deco("Head", V(0.08, 0.14, 0.05), CF(s * 0.25, 0.0, -0.68), Color3.fromRGB(15, 12, 25))
		deco("Head", V(0.34, 0.07, 0.06), CF(s * 0.28, 0.25, -0.65) * ANG(0, 0, rad(s * 14)), look.hair)
	end

	-- hair -----------------------------------------------------------------
	local hair = look.hair
	local style = look.hairStyle
	if style ~= "none" and style ~= "helm" then
		deco("Head", V(1.4, 0.55, 1.4), CF(0, 0.45, 0.06), hair, nil, "ball")
		deco("Head", V(1.36, 1.0, 0.6), CF(0, 0.1, 0.42), hair, nil, "ball")
	end
	local function spike(x, y, z, rx, ry, rz, len, wid)
		-- wedge pair = pointed lock of hair
		local c = CF(x, y, z) * ANG(rad(rx), rad(ry), rad(rz)) * ANG(0, math.pi / 2, 0)
		deco("Head", V(wid * 0.8, len, wid * 0.55), c * CF(0, len / 2, -wid * 0.27), hair, nil, "wedge")
		deco("Head", V(wid * 0.8, len, wid * 0.55), c * ANG(0, math.pi, 0) * CF(0, len / 2, -wid * 0.27), hair:Lerp(Color3.new(1, 1, 1), 0.08), nil, "wedge")
	end
	if style == "spiky" then
		for i = -2, 2 do
			spike(i * 0.27, 0.5, -0.32, -38, 0, -i * 16, 0.75, 0.42)
			spike(i * 0.27, 0.6, 0.05, 5, 0, -i * 20, 1.0, 0.46)
			spike(i * 0.27, 0.45, 0.4, 55, 0, -i * 20, 0.95, 0.46)
		end
	elseif style == "long" then
		for i = -2, 2 do
			spike(i * 0.25, 0.55, -0.42, -140, 0, i * 6, 0.5, 0.3)
			deco("Head", V(0.32, 1.9, 0.28), CF(i * 0.26, -0.75, 0.55) * ANG(rad(-8), 0, rad(i * 3)), hair)
			spike(i * 0.26, -1.65, 0.68, 172, 0, -i * 3, 0.6, 0.3)
		end
		for _, s in { -1, 1 } do
			deco("Head", V(0.2, 1.05, 0.26), CF(s * 0.66, -0.3, -0.3) * ANG(0, 0, rad(s * 4)), hair)
		end
	elseif style == "ponytail" then
		for i = -2, 2 do
			spike(i * 0.25, 0.6, -0.4, -128, 0, i * 12, 0.5, 0.34)
		end
		deco("Head", V(0.36, 0.3, 0.36), CF(0, 0.6, 0.68), glow, M.Neon, "ball")
		deco("Head", V(0.42, 0.9, 0.42), CF(0, 0.45, 1.0) * ANG(rad(60), 0, 0), hair, nil, "ball")
		deco("Head", V(0.38, 1.5, 0.34), CF(0, -0.35, 1.3) * ANG(rad(-14), 0, 0), hair, nil, "ball")
	elseif style == "swept" then
		for i = -2, 2 do
			spike(i * 0.25, 0.55, -0.3 + math.abs(i) * 0.05, 58, 0, -i * 12, 1.25, 0.44)
			spike(i * 0.26, 0.2, 0.45, 95, 0, -i * 14, 0.85, 0.42)
		end
		spike(0.35, 0.55, -0.5, -150, 0, -14, 0.7, 0.28)
	elseif style == "bob" then
		deco("Head", V(1.5, 1.15, 1.0), CF(0, -0.05, 0.35), hair, nil, "ball")
		for i = -2, 2 do
			spike(i * 0.26, 0.55, -0.45, -150, 0, i * 5, 0.42, 0.34)
		end
		for _, s in { -1, 1 } do
			deco("Head", V(0.24, 0.95, 0.5), CF(s * 0.66, -0.15, -0.12), hair)
			spike(s * 0.45, 0.85, 0.1, 0, 0, -s * 25, 0.65, 0.42)
		end
	elseif style == "mohawk" then
		for i = 0, 5 do
			spike(0, 0.55 - math.max(0, i - 3) * 0.16, -0.5 + i * 0.22, -25 + i * 22, 0, 0, 0.95, 0.4)
		end
	elseif style == "helm" then
		deco("Head", V(1.36, 1.0, 1.36), CF(0, 0.22, 0.04), trim, M.Metal)
		deco("Head", V(1.1, 0.16, 0.1), CF(0, 0.02, -0.7), glow, M.Neon)
		deco("Head", V(0.18, 0.7, 1.3), CF(0, 0.8, 0.05), glow:Lerp(trim, 0.4), M.Metal)
		for _, s in { -1, 1 } do
			spike(s * 0.68, 0.35, 0, 0, 0, -s * 32, 0.95, 0.3)
		end
	end

	-- outfit ----------------------------------------------------------------
	-- jacket panels, collar, belt, glow lines, boots, gloves: gives layered silhouette
	deco("UpperTorso", V(0.62, 1.52, 0.1), CF(-0.6, 0, -0.5), dark)
	deco("UpperTorso", V(0.62, 1.52, 0.1), CF(0.6, 0, -0.5), dark)
	deco("UpperTorso", V(0.07, 1.45, 0.05), CF(-0.28, 0, -0.55), glow, M.Neon)
	deco("UpperTorso", V(0.07, 1.45, 0.05), CF(0.28, 0, -0.55), glow, M.Neon)
	deco("UpperTorso", V(1.2, 0.3, 1.08), CF(0, 0.72, 0.02), trim)
	deco("LowerTorso", V(1.45, 0.22, 0.95), CF(0, 0.2, 0), trim)
	deco("LowerTorso", V(0.34, 0.26, 0.1), CF(0, 0.2, -0.5), glow, M.Neon)
	for _, side in { "Left", "Right" } do
		local s = if side == "Left" then -1 else 1
		deco(side .. "LowerLeg", V(0.82, 0.72, 0.86), CF(0, -0.2, 0), boots)
		deco(side .. "LowerLeg", V(0.84, 0.3, 1.12), CF(0, -0.45, -0.16), boots)
		deco(side .. "LowerLeg", V(0.86, 0.08, 0.9), CF(0, 0.14, 0), glow, M.Neon)
		deco(side .. "LowerArm", V(0.72, 0.5, 0.76), CF(0, -0.02, 0), trim)
		deco(side .. "LowerArm", V(0.6, 0.36, 0.64), CF(0, -0.5, 0), look.gloves or dark)
		deco(side .. "UpperArm", V(0.76, 0.1, 0.8), CF(0, -0.38, 0), glow, M.Neon)
		deco(side .. "UpperLeg", V(0.1, 0.8, 0.5), CF(s * 0.38, 0, 0), trim)
	end

	for _, e in look.extras or {} do
		if e == "pads" then
			for _, s in { -1, 1 } do
				local b = if s < 0 then "LeftUpperArm" else "RightUpperArm"
				deco(b, V(1.02, 0.62, 1.05), CF(s * 0.12, 0.42, 0) * ANG(0, 0, rad(-s * 12)), trim, M.Metal, "ball")
				deco(b, V(0.9, 0.12, 0.92), CF(s * 0.16, 0.2, 0) * ANG(0, 0, rad(-s * 12)), glow, M.Neon)
			end
		elseif e == "spikes" then
			for _, s in { -1, 1 } do
				local b = if s < 0 then "LeftUpperArm" else "RightUpperArm"
				for i = 0, 2 do
					deco(b, V(0.26, 0.9 - i * 0.14, 0.3), CF(s * 0.3, 0.75 - i * 0.12, -0.3 + i * 0.3) * ANG(0, 0, rad(-s * 40)) * ANG(0, rad(s * 90), 0), glow, M.Neon, "wedge")
				end
			end
		elseif e == "scarf" then
			deco("UpperTorso", V(1.3, 0.42, 1.25), CF(0, 0.82, 0), look.accent or glow, M.Fabric, "ball")
			deco("UpperTorso", V(0.42, 1.7, 0.1), CF(-0.35, 0.15, 0.85) * ANG(rad(-24), 0, rad(8)), look.accent or glow, M.Fabric)
			deco("UpperTorso", V(0.38, 1.4, 0.1), CF(0.12, 0.25, 0.86) * ANG(rad(-32), 0, rad(-8)), look.accent or glow, M.Fabric)
		elseif e == "coat" then
			for i = -1, 1 do
				deco("LowerTorso", V(0.55, 1.7, 0.1), CF(i * 0.5, -0.75, 0.55) * ANG(rad(-14), 0, rad(i * 6)), look.top, M.Fabric)
				deco("LowerTorso", V(0.55, 0.09, 0.12), CF(i * 0.58, -1.55, 0.76) * ANG(rad(-14), 0, rad(i * 6)), glow, M.Neon)
			end
			for _, s in { -1, 1 } do
				deco("LowerTorso", V(0.1, 1.5, 0.75), CF(s * 0.78, -0.65, 0.15) * ANG(0, 0, rad(s * 9)), look.top, M.Fabric)
			end
		elseif e == "skirt" then
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				deco("LowerTorso", V(0.66, 0.85, 0.08), ANG(0, a, 0) * CF(0, -0.38, -0.66) * ANG(rad(22), 0, 0), if i % 2 == 0 then look.top else trim, M.Fabric)
			end
		elseif e == "sash" then
			deco("UpperTorso", V(0.35, 1.95, 1.08), ANG(0, 0, rad(38)), look.accent or trim, M.Fabric)
			deco("LowerTorso", V(0.4, 1.3, 0.1), CF(-0.55, -0.6, -0.48) * ANG(rad(5), 0, rad(-6)), look.accent or trim, M.Fabric)
		elseif e == "wings" then
			for _, s in { -1, 1 } do
				for i = 0, 4 do
					deco("UpperTorso", V(0.12, 2.6 - i * 0.32, 0.42), CF(s * (0.7 + i * 0.42), 0.9 - i * 0.32, 0.75) * ANG(rad(-12), 0, rad(-s * (28 + i * 19))), glow, M.Neon, "ball")
				end
			end
		elseif e == "horns" then
			for _, s in { -1, 1 } do
				deco("Head", V(0.3, 0.6, 0.3), CF(s * 0.6, 0.62, -0.1) * ANG(0, 0, rad(-s * 50)), trim)
				deco("Head", V(0.24, 1.0, 0.26), CF(s * 0.98, 1.15, -0.14) * ANG(0, 0, rad(-s * 12)) * ANG(0, rad(s * 90), 0), glow, M.Neon, "wedge")
			end
		elseif e == "halo" then
			for i = 0, 9 do
				local a = i / 10 * math.pi * 2
				deco("Head", V(0.42, 0.09, 0.09), CF(0, 1.15, 0.2) * ANG(rad(-14), a, 0) * CF(0, 0, -0.68), glow, M.Neon)
			end
		elseif e == "core" then
			deco("UpperTorso", V(0.75, 0.75, 0.4), CF(0, 0.15, -0.48), glow, M.Neon, "ball")
			deco("UpperTorso", V(1.0, 1.0, 0.25), CF(0, 0.15, -0.46), trim, M.Metal, "ball")
		elseif e == "rocks" then
			for _, s in { -1, 1 } do
				local side = if s < 0 then "Left" else "Right"
				deco(side .. "LowerArm", V(1.15, 1.1, 1.2), CF(0, -0.3, 0) * ANG(0.2, 0.4, 0.1), trim, M.Slate)
				deco(side .. "LowerArm", V(0.3, 0.7, 1.25), CF(s * 0.2, -0.3, 0), glow, M.Neon)
				deco(side .. "UpperArm", V(1.25, 0.95, 1.3), CF(s * 0.2, 0.35, 0) * ANG(0.3, 0.2, 0.3), trim, M.Slate)
			end
			deco("UpperTorso", V(2.1, 1.1, 1.3), CF(0, 0.25, 0.05) * ANG(0.05, 0.06, 0), trim, M.Slate)
		elseif e == "gauntlets" then
			for _, side in { "Left", "Right" } do
				deco(side .. "LowerArm", V(0.95, 0.9, 1.0), CF(0, -0.28, 0), trim, M.Metal)
				deco(side .. "LowerArm", V(0.85, 0.2, 0.9), CF(0, -0.78, 0), glow, M.Neon)
				deco(side .. "LowerArm", V(0.2, 0.75, 0.2), CF(0, -0.2, 0.52), glow, M.Neon)
			end
		elseif e == "crown" then
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				deco("Head", V(0.22, if i % 2 == 0 then 1.0 else 0.6, 0.2), CF(0, 0.72, 0.03) * ANG(0, a, 0) * CF(0, 0.28, -0.6) * ANG(rad(14), 0, 0) * ANG(0, math.pi / 2, 0), glow, M.Neon, "wedge")
			end
		end
	end

	-- weapon (blade points along the grip's -Z) ------------------------------
	local w = look.weapon
	local function handle(g, len, off)
		deco(g, V(0.17, 0.17, len), CF(0, 0, off or 0), Color3.fromRGB(35, 28, 40))
	end
	if w == "katana" then
		handle("WeaponGrip", 1.0, 0.1)
		deco("WeaponGrip", V(0.5, 0.5, 0.09), CF(0, 0, -0.42), trim, M.Metal)
		deco("WeaponGrip", V(0.09, 0.28, 3.4), CF(0, 0, -2.15), Color3.fromRGB(225, 235, 250), M.Metal)
		deco("WeaponGrip", V(0.1, 0.08, 3.4), CF(0, -0.15, -2.15), glow, M.Neon)
		deco("WeaponGrip", V(0.09, 0.5, 0.28), CF(0, 0, -4.1) * ANG(rad(-90), 0, 0), Color3.fromRGB(225, 235, 250), M.Metal, "wedge")
	elseif w == "greatsword" then
		handle("WeaponGrip", 1.5, 0.35)
		deco("WeaponGrip", V(0.3, 1.5, 0.3), CF(0, 0, -0.5), trim, M.Metal)
		deco("WeaponGrip", V(0.22, 0.95, 4.0), CF(0, 0, -2.6), Color3.fromRGB(60, 55, 70), M.Metal)
		deco("WeaponGrip", V(0.24, 0.16, 3.9), CF(0, 0, -2.55), glow, M.Neon)
		deco("WeaponGrip", V(0.2, 0.1, 4.0), CF(0, -0.5, -2.6), glow, M.Neon)
		deco("WeaponGrip", V(0.22, 1.1, 0.48), CF(0, 0.24, -5.1) * ANG(rad(-90), 0, 0), Color3.fromRGB(60, 55, 70), M.Metal, "wedge")
		deco("WeaponGrip", V(0.22, 1.1, 0.48), CF(0, -0.24, -5.1) * ANG(rad(-90), 0, math.pi), Color3.fromRGB(60, 55, 70), M.Metal, "wedge")
	elseif w == "spear" then
		handle("WeaponGrip", 5.6, -0.4)
		deco("WeaponGrip", V(0.3, 0.3, 0.4), CF(0, 0, -3.1), trim, M.Metal)
		for _, s in { 0, 1 } do
			deco("WeaponGrip", V(0.12, 1.5, 0.32), CF(0, 0, -3.95) * ANG(rad(-90), s * math.pi, 0) * CF(0, 0, -0.16), glow, M.Neon, "wedge")
		end
		deco("WeaponGrip", V(0.1, 1.1, 0.12), CF(0, 0, -3.15), glow, M.Neon)
		deco("WeaponGrip", V(0.3, 0.3, 0.3), CF(0, 0, 2.45), glow, M.Neon, "ball")
	elseif w == "daggers" then
		for _, g in { "WeaponGrip", "WeaponGrip2" } do
			handle(g, 0.7, 0.05)
			deco(g, V(0.1, 0.6, 0.12), CF(0, 0, -0.35), trim, M.Metal)
			deco(g, V(0.09, 0.26, 1.5), CF(0, 0, -1.1), Color3.fromRGB(45, 35, 65), M.Metal)
			deco(g, V(0.1, 0.09, 1.5), CF(0, -0.14, -1.1), glow, M.Neon)
			deco(g, V(0.09, 0.45, 0.26), CF(0, 0, -2.05) * ANG(rad(-90), 0, 0), glow, M.Neon, "wedge")
		end
	elseif w == "orbs" then
		for _, g in { "WeaponGrip", "WeaponGrip2" } do
			deco(g, V(0.75, 0.75, 0.75), CF(0, -0.35, 0), glow, M.Neon, "ball")
			deco(g, V(1.2, 1.2, 1.2), CF(0, -0.35, 0), glow, M.ForceField, "ball")
		end
	elseif w == "hammer" then
		handle("WeaponGrip", 4.6, -0.8)
		deco("WeaponGrip", V(1.3, 2.3, 1.3), CF(0, 0, -3.3), trim, look.weaponMaterial or M.Slate)
		deco("WeaponGrip", V(1.36, 0.3, 1.36), CF(0, 0.7, -3.3), glow, M.Neon)
		deco("WeaponGrip", V(1.36, 0.3, 1.36), CF(0, -0.7, -3.3), glow, M.Neon)
	elseif w == "scythe" then
		handle("WeaponGrip", 5.4, -0.5)
		for i = 0, 4 do
			local a = i * 17
			deco("WeaponGrip", V(0.12, 0.85, 0.62 - i * 0.1), CF(0, 0, -3.1) * ANG(rad(a), 0, 0) * CF(0, -0.35 - i * 0.62, 0.02 * i), if i % 2 == 0 then glow else trim, if i % 2 == 0 then M.Neon else M.Metal)
		end
	end

	-- weapon / fist trails (switched on by the client while attacking)
	local function trail(base, a, b)
		local a0 = Instance.new("Attachment")
		a0.Name = "T0"
		a0.CFrame = a
		a0.Parent = parts[base]
		local a1 = Instance.new("Attachment")
		a1.Name = "T1"
		a1.CFrame = b
		a1.Parent = parts[base]
		local t = Instance.new("Trail")
		t.Name = "SwingTrail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Color = ColorSequence.new(Color3.new(1, 1, 1), glow)
		t.Transparency = NumberSequence.new(0.25, 1)
		t.WidthScale = NumberSequence.new(1, 0.4)
		t.Lifetime = 0.2
		t.LightEmission = 1
		t.FaceCamera = false
		t.Enabled = false
		t.Parent = parts[base]
	end
	local reach = ({ katana = 4.3, greatsword = 5.3, spear = 4.6, daggers = 2.2, hammer = 4, scythe = 3.6 })[w]
	if reach then
		trail("WeaponGrip", CF(0, 0, -reach * 0.35), CF(0, 0, -reach))
		if w == "daggers" then
			trail("WeaponGrip2", CF(0, 0, -reach * 0.3), CF(0, 0, -reach))
		end
	else
		trail("RightLowerArm", CF(-0.35, -0.6, 0), CF(0.35, -0.6, 0))
		trail("LeftLowerArm", CF(-0.35, -0.6, 0), CF(0.35, -0.6, 0))
	end
	trail("RightLowerLeg", CF(-0.35, -0.5, 0), CF(0.35, -0.5, 0))
	trail("LeftLowerLeg", CF(-0.35, -0.5, 0), CF(0.35, -0.5, 0))

	model.PrimaryPart = hrp
	return model, { parts = parts, joints = joints, decos = decos }
end

-- Humanoid for a playable / AI body
function Rig.addHumanoid(model, speed: number)
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.RequiresNeck = false
	h.BreakJointsOnDeath = false
	h.AutomaticScalingEnabled = false
	h.HipHeight = 2
	h.WalkSpeed = speed
	h.UseJumpPower = true
	h.JumpPower = 55
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.Parent = model
	return h
end

-- Forward kinematics: used for menu previews where physics joints do not run
function Rig.applyPose(info, rootCF: CFrame, pose, scale: number?)
	local s = scale or 1
	local p = info.parts
	p.HumanoidRootPart.CFrame = rootCF
	local function sc(cf)
		return if s == 1 then cf else CFrame.new(cf.Position * s) * cf.Rotation
	end
	for _, jn in Rig.Order do
		local j = Rig.Joints[jn]
		p[j[2]].CFrame = p[j[1]].CFrame * sc(j[3]) * sc(pose[jn] or CFrame.identity) * sc(j[4]):Inverse()
	end
	for _, d in info.decos do
		d.part.CFrame = p[d.base].CFrame * sc(d.offset)
	end
end

return Rig
