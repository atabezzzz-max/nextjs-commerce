-- RIFTBORN – visual effects toolkit. Everything is procedural; colours come from the fighter.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local F = require(RS.Shared.Fighters)

local Fx = { timeScale = 1, flashes = true, shakePower = 1 }
Fx.shake = nil :: any -- function(power), set by Cinema
Fx.impact = nil :: any -- function(dark), set by Cinema

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad, pi = math.rad, math.pi
local WHITE = Color3.new(1, 1, 1)
local M = Enum.Material

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace

----------------------------------------------------------------------
-- pooled parts + one update loop
----------------------------------------------------------------------
local pools = { Block = {}, Ball = {}, Cylinder = {}, Wedge = {} }
local items = {}
local FAR = CF(0, -4000, 0)

local function get(shape: string)
	local p = table.remove(pools[shape])
	if not p then
		p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
		if shape ~= "Wedge" then
			p.Shape = (Enum.PartType :: any)[shape]
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
	end
	return p
end

-- f(k, part) is called with k = 0..1 over dur
local function spawnPart(shape, size, cf, color, material, transparency, dur, f, delay)
	local p = get(shape)
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, if delay and delay > 0 then FAR else cf, color, material or M.Neon, transparency or 0
	table.insert(items, { p = p, shape = shape, t = -(delay or 0), dur = dur, f = f, cf = cf, live = not (delay and delay > 0) })
	return p
end
Fx.part = spawnPart

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05) * Fx.timeScale
	local i = 1
	while i <= #items do
		local it = items[i]
		it.t += dt
		if it.t >= it.dur then
			it.p.CFrame = FAR
			table.insert(pools[it.shape], it.p)
			items[i] = items[#items]
			items[#items] = nil
		else
			if it.t >= 0 then
				if not it.live then
					it.live = true
					it.p.CFrame = it.cf
				end
				it.f(it.t / it.dur, it.p, it.cf)
			end
			i += 1
		end
	end
end)

local function wait_(t)
	-- effect timing follows slow motion
	while t > 0 do
		t -= task.wait() * Fx.timeScale
	end
end

local function particles(pos, o)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. (o.tex or "sparkles") .. "_main.dds"
	e.Color = ColorSequence.new(o.c0 or WHITE, o.c1 or o.c0 or WHITE)
	e.LightEmission = o.glow or 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size or 1), NumberSequenceKeypoint.new(1, o.size1 or 0) })
	e.Transparency = NumberSequence.new(o.t0 or 0, 1)
	e.Lifetime = NumberRange.new((o.life or 0.6) * 0.5, o.life or 0.6)
	e.Speed = NumberRange.new((o.speed or 20) * 0.35, o.speed or 20)
	e.SpreadAngle = o.spread or Vector2.new(180, 180)
	e.Drag = o.drag or 4
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Acceleration = o.acc or Vector3.zero
	if o.streak then
		-- long needles flying along their path
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(o.streak)
		e.Rotation, e.RotSpeed = NumberRange.new(0), NumberRange.new(0)
	end
	e.TimeScale = math.max(0.2, Fx.timeScale)
	e.Rate = 0
	e.Parent = a
	e:Emit(o.n or 20)
	task.delay((o.life or 0.6) + 1, a.Destroy, a)
end
Fx.particles = particles

local function light(pos, color, range, dur, bright)
	local p = spawnPart("Block", V(0.1, 0.1, 0.1), CF(pos), color, M.Neon, 1, dur, function(k, part)
		local l = part:FindFirstChildOfClass("PointLight")
		if l then
			l.Brightness = (bright or 6) * (1 - k)
			if k > 0.93 then
				l:Destroy()
			end
		end
	end)
	local l = p:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(range, 60), bright or 6, false
	l.Parent = p
end

local function out(k)
	return 1 - (1 - k) ^ 3
end

----------------------------------------------------------------------
-- kinds: K.name(ctx, params). ctx = { cf = facing frame on the ground, c, c2, s = scale, model }
----------------------------------------------------------------------
local K = {}

function K.slash(x, p)
	local size, n = (p.size or 7), if p.full then 30 else 18
	local arc = if p.full then 350 else 170
	local plane = x.cf * CF(0, 3.7 * x.s, -1.2) * ANG(0, 0, rad(p.roll or 0))
	local dir = p.dir or 1
	for layer = 1, 3 do
		local r = size * (1 - (layer - 1) * 0.07)
		local col = if layer == 1 then x.c elseif layer == 2 then x.c2 else WHITE
		for i = 0, n - 1 do
			local u = i / (n - 1)
			local a = rad(-arc / 2 + arc * u) * dir
			local taper = math.sin(math.clamp(u * 0.94 + 0.03, 0, 1) * pi) ^ 0.7
			local len = r * rad(arc) / n * 1.35
			local cf = plane * ANG(0, -a, 0) * CF(0, 0, -r)
			local th = (if layer == 1 then 0.95 elseif layer == 2 then 0.55 else 0.22) * taper * (size / 7)
			spawnPart("Block", V(len, 0.12 + 0.05 * layer, th), cf, col, M.Neon, if layer == 1 then 0.35 else 0.05, 0.2 + layer * 0.015, function(k, part, base)
				part.CFrame = base * CF(0, 0, -k * size * 0.22)
				part.Size = V(len, 0.12, math.max(0.03, th * (1 - k ^ 2)))
				part.Transparency = math.max(if layer == 1 then 0.35 else 0, k ^ 2)
			end, u * 0.075)
		end
	end
	light((x.cf * CF(0, 3, -size * 0.6)).Position, x.c, size * 3, 0.2)
end

function K.cross(x, p)
	K.slash(x, { roll = 45, size = p.size, dir = 1 })
	K.slash(x, { roll = -45, size = p.size, dir = 1 })
	K.burst(x, { size = p.size * 0.6, off = p.size * 0.7 })
end

function K.punch(x, p)
	local big = if p.big then 1.5 else 1
	local at = x.cf * CF((p.side or 0) * 0.4, 4.3 * x.s + (p.y or 0), -4.4 * x.s)
	-- compressed air cone: three rings flying forward
	for i = 0, 2 do
		local r = (1.6 - i * 0.35) * big * x.s
		for j = 0, 11 do
			local a = j / 12 * pi * 2
			spawnPart("Block", V(r * 0.6, 0.14, 0.14), at * CF(math.cos(a) * r, math.sin(a) * r, 0) * ANG(0, 0, a + pi / 2), if i == 0 then WHITE else x.c, M.Neon, 0.1, 0.22, function(k, part, base)
				part.CFrame = base * CF(0, 0, 0) + x.cf.LookVector * (k * (3 + i * 2.4) * big)
				part.Transparency = 0.1 + k * 0.9
			end, i * 0.02)
		end
	end
	K.spark(at.Position, x.c, 10 * big, 24)
end

function K.spark(pos, color, n, speed)
	for _ = 1, n do
		local d = V(math.random() - 0.5, math.random() - 0.35, math.random() - 0.5).Unit
		local cf = CFrame.lookAt(pos, pos + d)
		local len, sp = 0.8 + math.random() * 2.2, speed * (0.4 + math.random() * 0.6)
		spawnPart("Block", V(0.12, 0.12, len), cf, if math.random() < 0.4 then WHITE else color, M.Neon, 0, 0.18 + math.random() * 0.16, function(k, part, base)
			part.CFrame = base * CF(0, 0, -out(k) * sp * 0.25)
			part.Size = V(0.12 * (1 - k), 0.12 * (1 - k), len * (1 - k * 0.6))
		end)
	end
end

function K.stab(x, p)
	local len = p.len or 9
	local at = x.cf * CF(0.4, 4 * x.s, -len / 2 - 1)
	for i = 1, 3 do
		local w = ({ 1.5, 0.8, 0.3 })[i]
		spawnPart("Block", V(w, w, len), at * ANG(0, 0, pi / 4), ({ x.c, x.c2, WHITE })[i], M.Neon, ({ 0.5, 0.2, 0 })[i], 0.22, function(k, part, base)
			part.CFrame = base * CF(0, 0, -k * 3)
			part.Size = V(w * (1 - k), w * (1 - k), len * (1 + k * 0.3))
		end)
	end
	K.ring(x, { size = 7, off = len * 0.7, vertical = true })
end

function K.burst(x, p)
	local pos = (x.cf * CF(0, 3 * x.s + (p.y or 0), -(p.off or 0))).Position
	local s = p.size or 6
	for i = 1, 2 do
		spawnPart("Ball", V(1, 1, 1), CF(pos), if i == 1 then x.c else WHITE, M.Neon, 0.2, 0.26, function(k, part)
			local d = s * (if i == 1 then 1 else 0.62) * out(k)
			part.Size = V(d, d, d)
			part.Transparency = 0.15 + k * 0.85
		end)
	end
	K.spark(pos, x.c, 14, s * 7)
	particles(pos, { n = 16, c0 = x.c2, c1 = x.c, size = s * 0.35, speed = s * 5, life = 0.7 })
	particles(pos, { tex = "smoke", n = 8, c0 = x.c, size = s * 0.4, size1 = s, t0 = 0.6, speed = s * 2, life = 0.9, glow = 0.3 })
	light(pos, x.c, s * 5, 0.3, 9)
end

function K.ring(x, p)
	local s = p.size or 16
	local cf = x.cf * CF(0, if p.vertical then 3 * x.s else 0.4, -(p.off or 0))
	if p.vertical then
		cf *= ANG(pi / 2, 0, 0)
	end
	local n = 28
	for layer = 0, 1 do
		for i = 0, n - 1 do
			local a = i / n * pi * 2
			spawnPart("Block", V(1, 0.2, 0.5), cf, if layer == 0 then x.c else WHITE, M.Neon, 0, 0.42, function(k, part, base)
				local r = s / 2 * out(k) * (1 - layer * 0.08)
				part.CFrame = base * ANG(0, a, 0) * CF(0, 0, -r)
				part.Size = V(r * 2 * pi / n * 1.1, 0.16 + (1 - k) * 0.5, (1 - k) * (if layer == 0 then 1.6 else 0.5))
				part.Transparency = k ^ 2
			end)
		end
	end
end

function K.crack(x, p)
	local r = p.r or 9
	local c = x.cf * CF(0, 0, -(p.off or 0))
	-- slabs of ground kicked up in a crown, glowing seams between them
	local n = math.clamp(math.floor(r * 1.5), 10, 30)
	for i = 1, n do
		local a = i / n * pi * 2 + math.random() * 0.3
		local d = r * (0.55 + math.random() * 0.45)
		local s = math.min(r, 11) * (0.09 + math.random() * 0.11)
		local cf = c * ANG(0, a, 0) * CF(0, 0, -d) * ANG(rad(-24 - math.random() * 34), math.random(), 0)
		spawnPart("Block", V(s * 1.4, s * 0.7, s), cf, Color3.fromRGB(72, 64, 74), M.Slate, 0, 1.5, function(k, part, base)
			local up = if k < 0.1 then k / 0.1 else 1
			local sink = if k > 0.7 then (k - 0.7) / 0.3 else 0
			part.CFrame = base + V(0, (up - 1) * 2 - sink * s * 1.6, 0)
		end)
		if i % 2 == 0 then
			spawnPart("Block", V(0.4, 0.12, d), c * ANG(0, a, 0) * CF(0, 0.12, -d / 2) * ANG(0, math.random() * 0.2, 0), x.c, M.Neon, 0, 1.2, function(k, part)
				part.Transparency = k ^ 2
				part.Size = V(0.55 * (1 - k), 0.12, d)
			end)
		end
	end
	for _ = 1, math.min(14, n) do -- flying debris
		local a, sp, h = math.random() * pi * 2, r * (0.5 + math.random()), 7 + math.random() * r
		local s = 0.4 + math.random() * math.min(r, 12) * 0.07
		spawnPart("Block", V(s, s, s), c, Color3.fromRGB(86, 78, 88), M.Slate, 0, 0.9, function(k, part, base)
			part.CFrame = base * CF(math.cos(a) * sp * k, h * 4 * k * (1 - k) + 0.3, math.sin(a) * sp * k) * ANG(k * 9, k * 7, 0)
		end)
	end
	particles(c.Position + V(0, 1, 0), { tex = "smoke", n = 22, c0 = Color3.fromRGB(170, 160, 170), size = r * 0.3, size1 = r * 0.8, t0 = 0.55, speed = r * 3.4, life = 1.2, glow = 0, spread = Vector2.new(180, 20) })
end

function K.spikes(x, p)
	local n, len, size = p.n or 9, p.len or 26, p.size or 5
	for i = 1, n do
		local u = i / n
		local h = size * (0.6 + u * 0.7) * (0.8 + math.random() * 0.4)
		for s = -1, 1 do
			local hh = h * (if s == 0 then 1.2 else 0.75)
			local w = hh * 0.3
			local cf = x.cf * CF(s * w * 1.1, 0, -3 - u * (len - 3)) * ANG(rad(-14), math.random() * 3, rad(-s * 22))
			K.shard(cf, hh, w, x.c, x.c2, i * 0.018, 0.95)
		end
	end
	K.crack(x, { r = 5, off = len * 0.5 })
end

-- one glowing crystal: grows, holds, shatters
function K.shard(cf, h, w, c, c2, delay, dur): any
	-- four fins that all rise to one point: reads as a sharp crystal from every side
	for s = 0, 3 do
		spawnPart("Wedge", V(w * 0.45, h, w / 2), cf, if s % 2 == 0 then c else c:Lerp(c2, 0.35), M.Glass, 0.05, dur, function(k, part, base)
			local g = if k < 0.12 then out(k / 0.12) elseif k > 0.8 then 1 - (k - 0.8) / 0.2 else 1
			local hh = math.max(0.05, h * g)
			part.Size = V(w * 0.45 * math.max(0.1, g), hh, w / 2)
			part.CFrame = base * ANG(0, s * pi / 2, 0) * CF(0, hh / 2, -w / 4)
		end, delay)
	end
	spawnPart("Block", V(w * 0.14, h * 0.8, w * 0.14), cf, c2, M.Neon, 0, dur, function(k, part, base)
		local g = if k < 0.12 then out(k / 0.12) elseif k > 0.8 then 1 - (k - 0.8) / 0.2 else 1
		local hh = math.max(0.05, h * 0.75 * g)
		part.Size = V(w * 0.14, hh, w * 0.14)
		part.CFrame = base * CF(0, hh / 2, 0)
	end, delay)
end

function K.spikering(x, p)
	local r, n, size = p.r or 10, p.n or 14, p.size or 6
	local c = x.cf * CF(0, 0, -(p.off or 0))
	for i = 1, n do
		local h = size * (0.75 + math.random() * 0.5)
		K.shard(c * ANG(0, i / n * pi * 2, 0) * CF(0, 0, -r) * ANG(rad(-24), math.random() * 3, 0), h, h * 0.26, x.c, x.c2, math.random() * 0.05, 1.1)
		K.shard(c * ANG(0, (i + 0.5) / n * pi * 2, 0) * CF(0, 0, -r * 0.62) * ANG(rad(-12), 0, 0), h * 0.6, h * 0.17, x.c, x.c2, math.random() * 0.05, 1.0)
	end
end

function K.pillar(x, p)
	local s = p.size or 6
	local c = x.cf * CF(0, 0, -(p.off or 0))
	local H = s * 5 + 20
	for i = 1, 3 do
		local w = s * ({ 1, 0.66, 0.3 })[i]
		spawnPart("Cylinder", V(H, w, w), c * CF(0, H / 2, 0) * ANG(0, 0, pi / 2), ({ x.c, x.c2, WHITE })[i], M.Neon, ({ 0.6, 0.35, 0.05 })[i], 0.5, function(k, part)
			local g = if k < 0.2 then out(k / 0.2) else 1 - (k - 0.2) / 0.8
			part.Size = V(H, w * g + 0.05, w * g + 0.05)
		end)
	end
	K.ring(x, { size = s * 3, off = p.off })
	particles(c.Position + V(0, 2, 0), { n = 24, c0 = x.c2, c1 = x.c, size = s * 0.22, speed = s * 9, life = 0.9, spread = Vector2.new(25, 25) })
	light(c.Position + V(0, 5, 0), x.c, s * 6, 0.5, 10)
end

function K.pillars(x, p)
	for i = 1, p.n do
		local a = i / p.n * pi * 2
		local y = { cf = x.cf * ANG(0, a, 0) * CF(0, 0, -p.r), c = x.c, c2 = x.c2, s = x.s }
		task.delay(i * 0.015, K.pillar, y, { size = p.size, off = 0 })
	end
end

local function boltPath(a: Vector3, b: Vector3, color, width, dur)
	local n = math.clamp(math.floor((b - a).Magnitude / 4), 5, 14)
	local prev = a
	for i = 1, n do
		local q = a:Lerp(b, i / n)
		if i < n then
			q += V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 4.5
		end
		local mid, L = (prev + q) / 2, (q - prev).Magnitude
		for l = 1, 2 do
			local w = width * (if l == 1 then 1 else 0.4)
			spawnPart("Block", V(w, w, L + 0.3), CFrame.lookAt(mid, q), if l == 1 then color else WHITE, M.Neon, if l == 1 then 0.25 else 0, dur, function(k, part)
				local f = if k > 0.35 and k < 0.5 then 0.2 else 1 - k
				part.Size = V(w * f + 0.02, w * f + 0.02, L + 0.3)
			end)
		end
		prev = q
	end
end
Fx.bolt = boltPath

function K.bolts(x, p)
	for i = 1, p.n do
		task.delay(math.random() * 0.16, function()
			local a, d = math.random() * pi * 2, math.random() * (p.r or 6)
			local g = (x.cf * CF(math.cos(a) * d, 0, -(p.off or 0) + math.sin(a) * d)).Position
			boltPath(g + V(math.random(-10, 10), 48, math.random(-10, 10)), g, x.c, 1, 0.3)
			K.spark(g, x.c, 8, 40)
			light(g + V(0, 3, 0), x.c, 26, 0.18, 10)
			spawnPart("Cylinder", V(0.15, 6, 6), CF(g + V(0, 0.15, 0)) * ANG(0, 0, pi / 2), x.c, M.Neon, 0.3, 0.4, function(k, part)
				part.Transparency = 0.3 + k * 0.7
			end)
		end)
	end
end

function K.line(x, p)
	local a = (x.cf * CF(0, 3, 0)).Position
	local b = (x.cf * CF(0, 3, -p.len)).Position
	if p.zig then
		for _ = 1, 3 do
			boltPath(a, b, x.c, 0.9, 0.35)
		end
	else
		for i = 1, 3 do
			local w = ({ 1.6, 0.8, 0.25 })[i]
			spawnPart("Block", V(w, w * 0.4, p.len), CFrame.lookAt((a + b) / 2, b), ({ x.c, x.c2, WHITE })[i], M.Neon, ({ 0.5, 0.2, 0 })[i], 0.5, function(k, part)
				part.Size = V(w * (1 - k), w * 0.4 * (1 - k), p.len)
			end)
		end
	end
end

function K.cuts(x, p)
	for i = 1, p.n do
		task.delay((i - 1) / p.n * (p.dur or 0.4) / math.max(0.2, Fx.timeScale), function()
			local root = x.model and x.model:FindFirstChild("HumanoidRootPart")
			local cf = if root and p.kind == "punch" then CFrame.lookAlong(root.Position - V(0, 3 * x.s, 0), x.cf.LookVector) else x.cf
			local at = cf * CF((math.random() - 0.5) * 2 * p.r, 3 * x.s + (math.random() - 0.4) * p.r * 1.2, -(p.off or 0) + (math.random() - 0.5) * p.r)
			if p.kind == "punch" then
				local y = { cf = at * CF(0, -4.3 * x.s, 4.4 * x.s), c = x.c, c2 = x.c2, s = x.s }
				K.punch(y, {})
				return
			end
			local L = p.r * (1.4 + math.random() * 1.6)
			local rot = CF(at.Position) * ANG(math.random() * pi, math.random() * pi, math.random() * pi)
			for l = 1, 2 do
				local w = if l == 1 then 0.5 else 0.16
				spawnPart("Block", V(w, 0.08, L), rot, if l == 1 then x.c else WHITE, M.Neon, if l == 1 then 0.3 else 0, 0.24, function(k, part)
					part.Size = V(w * (1 - k), 0.08, L * out(math.min(1, k * 4)))
				end)
			end
		end)
	end
end

-- silhouettes cloned from the fighter's own meshes
local ghosts = 0
function K.after(x, p)
	if not x.model then
		return
	end
	for i = 1, p.n do
		task.delay((i - 1) / p.n * (p.dur or 0.25), function()
			if ghosts > 160 or not x.model.Parent then
				return
			end
			local set = {}
			for _, b in x.model:GetChildren() do
				if b:GetAttribute("Main") and b:IsA("BasePart") then
					local g = b:Clone()
					for _, c in g:GetChildren() do
						if not c:IsA("DataModelMesh") then
							c:Destroy()
						end
					end
					g.Anchored = true
					g.CanCollide = false
					g.CastShadow = false
					g.Material = M.Neon
					g.Color = if i % 2 == 0 then x.c else x.c2
					g.Transparency = 0.55
					g.CFrame = b.CFrame
					g.Parent = folder
					table.insert(set, g)
				end
			end
			ghosts += #set
			local t = 0
			while t < 0.32 do
				t += task.wait() * Fx.timeScale
				for _, g in set do
					g.Transparency = 0.55 + 0.45 * math.min(1, t / 0.32)
				end
			end
			for _, g in set do
				g:Destroy()
			end
			ghosts -= #set
		end)
	end
end

local function follow(model, dur, f)
	-- runs f(root, dt) each frame while an effect sticks to a fighter
	task.spawn(function()
		local t = 0
		while t < dur and model and model.Parent do
			local dt = task.wait() * Fx.timeScale
			t += dt
			local r = model:FindFirstChild("HumanoidRootPart")
			if r then
				f(r, dt, t)
			end
		end
	end)
end

function K.flame(x, p)
	local acc = 0
	follow(x.model, p.dur or 0.3, function(r, dt)
		acc += dt
		if acc > 0.03 then
			acc = 0
			particles(r.Position, { tex = "fire", n = 7, c0 = x.c2, c1 = x.c, size = 3.4 * x.s, speed = 9, life = 0.5 })
		end
	end)
end

function K.aura(x, p)
	local s = (p.size or 6)
	local acc, ringT = 0, 0
	follow(x.model, p.dur or 1.5, function(r, dt)
		acc += dt
		ringT += dt
		local foot = r.Position - V(0, 3 * x.s, 0)
		if acc > 0.045 then
			acc = 0
			-- upward energy streaks
			for _ = 1, 3 do
				local a, d = math.random() * pi * 2, s * (0.25 + math.random() * 0.35)
				local h = s * (0.5 + math.random())
				spawnPart("Block", V(0.22, h, 0.22), CF(foot + V(math.cos(a) * d, 0.5, math.sin(a) * d)), if math.random() < 0.35 then WHITE else x.c, M.Neon, 0.15, 0.42, function(k, part, base)
					part.CFrame = base + V(0, k * s * 2.2, 0)
					part.Size = V(0.22 * (1 - k), h, 0.22 * (1 - k))
				end)
			end
			particles(foot + V(0, 1.5, 0), { tex = "fire", n = 5, c0 = x.c2, c1 = x.c, size = s * 0.6, speed = s * 1.4, life = 0.6, t0 = 0.35, spread = Vector2.new(30, 30) })
		end
		if ringT > 0.32 then
			ringT = 0
			K.ring({ cf = CF(foot), c = x.c, c2 = x.c2, s = 1 }, { size = s * 3 })
		end
	end)
end

function K.gather(x, p)
	local n = math.floor(p.dur * 60)
	for i = 1, n do
		task.delay(i / n * p.dur * 0.7, function()
			local d = V(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5).Unit * p.r * (0.7 + math.random() * 0.5)
			local c = (x.cf * CF(0, 3 * x.s, 0)).Position
			spawnPart("Block", V(0.16, 0.16, 1.6), CFrame.lookAt(c + d, c), if i % 3 == 0 then WHITE else x.c, M.Neon, 0, 0.3, function(k, part, base)
				part.CFrame = base * CF(0, 0, -k * k * d.Magnitude * 0.95)
				part.Transparency = 0.6 * (1 - k)
			end)
		end)
	end
end

function K.vortex(x, p)
	local c = x.cf * CF(0, if p.hole then 4 else 0.5, -(p.off or 0))
	for i = 1, 54 do
		local a0, r0, y = math.random() * pi * 2, p.r * (0.55 + math.random() * 0.5), math.random() * 5
		spawnPart("Block", V(2.6, 0.2, 0.3), c, if i % 3 == 0 then x.c2 elseif i % 7 == 0 then WHITE else x.c, M.Neon, 0.1, p.dur * 0.55, function(k, part, base)
			local a, r = a0 + k * 6, r0 * (1 - k) + 0.6
			part.CFrame = base * ANG(0, a, 0) * CF(0, y * (1 - k) * (if p.hole then (i % 2) * 2 - 1 else 1) * 0.6, -r)
			part.Size = V(2.8 * (1 - k * 0.6), 0.2, 0.32)
		end, math.random() * p.dur * 0.45)
	end
	if p.hole then
		spawnPart("Ball", V(1, 1, 1), c, Color3.new(0, 0, 0), M.Neon, 0, p.dur + 0.1, function(k, part)
			local d = p.r * 0.42 * math.min(1, k * 4) * (if k > 0.9 then (1 - k) * 10 else 1) + 0.05
			part.Size = V(d, d, d)
		end)
		spawnPart("Ball", V(1, 1, 1), c, x.c, M.ForceField, 0, p.dur + 0.1, function(k, part)
			local d = p.r * 0.56 * math.min(1, k * 4) + math.sin(k * 40) * 0.4
			part.Size = V(d, d, d)
		end)
	end
end

function K.dome(x, p)
	local c = x.cf * CF(0, 0, -(p.off or 0))
	for i = 1, 2 do
		spawnPart("Ball", V(1, 1, 1), c, if i == 1 then x.c else x.c2, if i == 1 then M.ForceField else M.Neon, if i == 1 then 0 else 0.86, p.dur, function(k, part)
			local d = p.r * 2 * out(math.min(1, k * 5))
			part.Size = V(d, d, d)
			part.Transparency = if i == 1 then k ^ 4 else 0.86 + k * 0.14
		end)
	end
end

function K.sun(x, p)
	local c = x.cf * CF(0, p.y or 9, -(p.off or 0))
	for i = 1, 3 do
		local m = ({ 1, 0.8, 0.55 })[i]
		spawnPart("Ball", V(1, 1, 1), c, ({ x.c, x.c2, WHITE })[i], M.Neon, ({ 0.55, 0.25, 0 })[i], p.dur, function(k, part)
			local d = p.r * 2 * m * out(k) * (1 + math.sin(k * 50) * 0.03)
			part.Size = V(d, d, d)
		end)
	end
	for i = 1, 16 do
		local a = i / 16 * pi * 2
		spawnPart("Block", V(0.3, 0.3, p.r * 3), c * ANG(0, 0, a) * ANG(0, pi / 2, 0) * CF(0, 0, -p.r * 1.8), x.c2, M.Neon, 0.3, p.dur, function(k, part)
			part.Size = V(0.35 * k, 0.35 * k, p.r * 3 * k + 0.1)
		end)
	end
	light(c.Position, x.c, 60, p.dur, 14)
end

function K.nova(x, p)
	local c = x.cf * CF(0, 2, -(p.off or 0))
	for i = 1, 4 do
		local m = ({ 1.08, 1, 0.8, 0.5 })[i]
		spawnPart("Ball", V(1, 1, 1), c, ({ x.c, x.c, x.c2, WHITE })[i], if i == 1 then M.ForceField else M.Neon, ({ 0, 0.6, 0.35, 0 })[i], 0.62, function(k, part)
			local d = p.r * 2 * m * out(k)
			part.Size = V(d, d, d)
			part.Transparency = math.min(1, ({ 0, 0.6, 0.35, 0 })[i] + k ^ (if i == 4 then 0.8 else 2))
		end)
	end
	local y = { cf = x.cf * CF(0, 0, -(p.off or 0)), c = x.c, c2 = x.c2, s = 1 }
	K.ring(y, { size = p.r * 3.4 })
	task.delay(0.1, K.ring, y, { size = p.r * 2.6 })
	K.spark(c.Position, x.c, 34, p.r * 9)
	particles(c.Position, { n = 60, c0 = x.c2, c1 = x.c, size = p.r * 0.14, speed = p.r * 5, life = 1.4 })
	particles(c.Position, { tex = "smoke", n = 26, c0 = x.c, size = p.r * 0.3, size1 = p.r * 0.9, t0 = 0.5, speed = p.r * 3, life = 1.5, glow = 0.4 })
	light(c.Position + V(0, 4, 0), x.c, 60, 0.7, 16)
end

function K.smoke(x, p)
	local r = x.model and x.model:FindFirstChild("HumanoidRootPart")
	local pos = if r then r.Position else (x.cf * CF(0, 3, 0)).Position
	particles(pos, { tex = "smoke", n = 20, c0 = x.c, c1 = Color3.new(0, 0, 0), size = p.size * 0.5, size1 = p.size, t0 = 0.2, speed = p.size * 2.4, life = 0.7, glow = 0.2 })
	K.spark(pos, x.c, 12, 40)
end

-- falling objects over an area
local function falling(target: Vector3, kind, x, size, dur)
	local from = target + V(math.random(-9, 9), 60, math.random(-9, 9))
	local dir = (target - from).Unit
	local face = CFrame.lookAlong(Vector3.zero, dir)
	if kind == "bolt" then
		boltPath(from, target, x.c, 1, 0.28)
	else
		local parts = if kind == "rock" then { { "Ball", V(size, size, size), Color3.fromRGB(70, 58, 58), M.Slate, 0 }, { "Ball", V(size, size, size) * 1.18, x.c, M.Neon, 0.5 } }
			elseif kind == "ice" then { { "Block", V(size * 0.5, size * 0.5, size * 2.4), x.c, M.Glass, 0.1 }, { "Block", V(size * 0.2, size * 0.2, size * 2.6), x.c2, M.Neon, 0 } }
			else { { "Block", V(size * 0.24, size * 0.24, size * 3.2), x.c2, M.Neon, 0 }, { "Block", V(size * 0.6, size * 0.6, size * 0.9), x.c, M.Neon, 0.2 } }
		for _, q in parts do
			spawnPart(q[1], q[2], CF(from) * face, q[3], q[4], q[5], dur, function(k, part)
				part.CFrame = CF(from:Lerp(target, k * k)) * face * ANG(0, 0, k * 4)
			end)
		end
		task.wait(dur)
	end
	local y = { cf = CF(target - V(0, target.Y - math.floor(target.Y), 0)), c = x.c, c2 = x.c2, s = 1 }
	K.spark(target + V(0, 1, 0), x.c, 10, 42)
	spawnPart("Ball", V(1, 1, 1), CF(target), x.c2, M.Neon, 0.1, 0.24, function(k, part)
		local d = size * 3 * out(k)
		part.Size = V(d, d, d)
		part.Transparency = 0.1 + k * 0.9
	end)
	if kind == "ice" then
		K.spikering(y, { r = size * 0.8, n = 6, size = size * 1.2 })
	elseif kind == "rock" then
		K.crack(y, { r = size * 1.3 })
	end
end

function K.rain(x, p)
	for i = 1, p.n do
		task.delay((i - 1) / p.n * p.dur, function()
			local a, d = math.random() * pi * 2, math.sqrt(math.random()) * p.r
			falling((x.cf * CF(math.cos(a) * d, 0.3, -(p.off or 0) + math.sin(a) * d)).Position, p.kind, x, if p.kind == "rock" then 4.5 else 2.4, 0.2)
		end)
	end
end

function K.meteor(x, p)
	task.spawn(falling, (x.cf * CF(0, 0.3, -p.off)).Position, p.kind or "rock", x, p.size, p.dur)
end

-- danger telegraphs ----------------------------------------------------------
function K.tele(x, p)
	local c = x.cf * CF(0, 0.35, -(p.off or 0))
	local red = Color3.fromRGB(255, 45, 45)
	spawnPart("Cylinder", V(0.12, p.r * 2, p.r * 2), c * ANG(0, 0, pi / 2), red, M.Neon, 0.72, p.dur, function(k, part)
		part.Transparency = 0.72 - 0.12 * math.sin(k * 26)
	end)
	spawnPart("Cylinder", V(0.16, 0.1, 0.1), c * CF(0, 0.04, 0) * ANG(0, 0, pi / 2), red, M.Neon, 0.45, p.dur, function(k, part)
		part.Size = V(0.16, p.r * 2 * k + 0.05, p.r * 2 * k + 0.05)
	end)
	for i = 1, 32 do
		spawnPart("Block", V(p.r * 0.21, 0.25, 0.4), c * ANG(0, i / 32 * pi * 2, 0) * CF(0, 0.05, -p.r), red, M.Neon, 0, p.dur, function() end)
	end
end
function K.teleline(x, p)
	local red = Color3.fromRGB(255, 45, 45)
	local c = x.cf * CF(0, 0.35, -p.len / 2)
	spawnPart("Block", V(p.w, 0.12, p.len), c, red, M.Neon, 0.72, p.dur, function() end)
	spawnPart("Block", V(p.w, 0.16, 0.1), c, red, M.Neon, 0.45, p.dur, function(k, part)
		part.Size = V(p.w, 0.16, p.len * k + 0.05)
		part.CFrame = x.cf * CF(0, 0.4, -p.len * k / 2)
	end)
end

function K.shake(x, p)
	local d = (workspace.CurrentCamera.CFrame.Position - x.cf.Position).Magnitude
	if Fx.shake then
		Fx.shake(p.p * math.clamp(1.3 - d / 120, 0, 1))
	end
end
function K.flash(_, p)
	if Fx.impact then
		Fx.impact(p.dark)
	end
end
Fx.K = K

----------------------------------------------------------------------
-- playing a move
----------------------------------------------------------------------
function Fx.move(model, id: string, key: string, dir: Vector3)
	local def = F.get(id)
	local mv = F.move(def, key)
	local s = model:GetAttribute("Scale") or 1
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not mv then
		return
	end
	for _, e in mv.fx or {} do
		task.spawn(function()
			wait_(e[1])
			if not root.Parent or (model:GetAttribute("Stun") or 0) > workspace:GetServerTimeNow() then
				return
			end
			local p = root.Position
			-- teleporting moves change direction, so trust the body once the move is running
			local look = if e[1] > 0.15 and (mv.behind or mv.blink) then Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit else dir
			local foot = p - V(0, 3 * s, 0)
			local ground = workspace:Raycast(p, V(0, -30, 0), RaycastParams.new())
			local gk = e[2]
			if ground and gk ~= "slash" and gk ~= "punch" and gk ~= "cross" and gk ~= "stab" and gk ~= "burst" and gk ~= "cuts" and gk ~= "fan" then
				foot = V(p.X, ground.Position.Y, p.Z)
			end
			local fn = K[gk]
			if fn then
				fn({ cf = CFrame.lookAlong(foot, look), c = def.color, c2 = def.color2, s = s, model = model }, e[3] or {})
			end
		end)
	end
end

----------------------------------------------------------------------
-- projectiles
----------------------------------------------------------------------
local live = {}
function Fx.projectile(id, fid, pos, vel, life, kind, size)
	local def = F.get(fid)
	local c, c2 = def.color, def.color2
	local parts = {}
	local face = CFrame.lookAlong(Vector3.zero, vel.Unit)
	local function add(shape, sz, off, col, mat, t)
		local p = get(shape)
		p.Size, p.Color, p.Material, p.Transparency = sz, col, mat or M.Neon, t or 0
		table.insert(parts, { p = p, off = off, shape = shape })
	end
	if kind == "crescent" then
		for i = -7, 7 do
			local a = rad(i * 11)
			for l = 1, 2 do
				add("Block", V(size * 0.13, 0.18, (if l == 1 then 1.5 else 0.5) * math.cos(a) + 0.1), ANG(0, -a, 0) * CF(0, 0, -size * 0.55) * CF(0, 0, 0) + V(0, 0, size * 0.4), if l == 1 then c else WHITE, M.Neon, if l == 1 then 0.25 else 0)
			end
		end
	elseif kind == "rock" then
		for i = 1, 5 do
			add("Block", V(1, 0.9, 1.1) * size * 0.72, ANG(i, i * 2, i * 0.7), Color3.fromRGB(96, 84, 80), M.Slate)
		end
		add("Ball", V(1, 1, 1) * size * 1.08, CF(), c, M.Neon, 0.6)
	elseif kind == "knife" then
		add("Block", V(0.14, 0.5, size), CF(), Color3.fromRGB(50, 40, 70), M.Metal)
		add("Block", V(0.2, 0.14, size * 1.5), CF(0, 0, 0.4), c, M.Neon)
	else -- star / orb
		add("Ball", V(1, 1, 1) * size * 0.6, CF(), WHITE)
		add("Ball", V(1, 1, 1) * size, CF(), c, M.Neon, 0.45)
		for i = 0, 3 do
			add("Block", V(0.18, 0.18, size * 2), ANG(0, 0, i * pi / 4) * ANG(0, pi / 2, 0), c2, M.Neon, 0.15)
		end
	end
	local pr = { on = true }
	live[id] = pr
	task.spawn(function()
		local t, tr = 0, 0
		while pr.on and t < life do
			local dt = task.wait() * Fx.timeScale
			t += dt
			tr += dt
			pos += vel * dt
			local spin = if kind == "crescent" or kind == "knife" then CF() else ANG(t * 9, 0, t * 7)
			for _, q in parts do
				q.p.CFrame = CF(pos) * face * spin * q.off
			end
			if tr > 0.035 then
				tr = 0
				local d = size * 0.5
				spawnPart("Ball", V(d, d, d), CF(pos), c, M.Neon, 0.4, 0.3, function(k, part)
					part.Size = V(d, d, d) * (1 - k)
				end)
			end
		end
		for _, q in parts do
			q.p.CFrame = FAR
			table.insert(pools[q.shape], q.p)
		end
		live[id] = nil
		local y = { cf = CF(pos - V(0, 3, 0)), c = c, c2 = c2, s = 1 }
		K.burst(y, { size = size * 1.5 })
	end)
end
function Fx.projectileEnd(id)
	if live[id] then
		live[id].on = false
	end
end

function Fx.strike(fid, pos, r, delay, kind)
	local def = F.get(fid)
	local x = { cf = CF(pos), c = def.color, c2 = def.color2, s = 1 }
	K.tele(x, { r = r, dur = delay })
	task.delay(delay - 0.35, function()
		falling(pos + V(0, 0.3, 0), kind, x, r * 0.55, 0.35)
		K.shake(x, { p = 0.7 })
	end)
end

-- hit reaction
function Fx.hit(vic, att, color, color2, dmg, blocked, heavy)
	local root = vic:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position + V(0, 0.8, 0)
	if blocked then
		K.spark(pos, Color3.fromRGB(150, 200, 255), 8, 26)
		spawnPart("Ball", V(6, 6, 6), CF(pos), Color3.fromRGB(150, 200, 255), M.ForceField, 0, 0.22, function(k, part)
			part.Transparency = k
		end)
		return
	end
	K.spark(pos, color, if heavy then 22 else 12, if heavy then 70 else 44)
	-- impact star facing the camera
	local cam = workspace.CurrentCamera.CFrame
	local face = CFrame.lookAt(pos, cam.Position)
	for i = 1, 4 do
		local L = (if heavy then 9 else 5.5) * (0.7 + math.random() * 0.6)
		local a = i * pi / 4 + math.random() * 0.4
		spawnPart("Block", V(L, 0.5, 0.1), face * ANG(0, 0, a), if i % 2 == 0 then WHITE else color, M.Neon, 0, 0.14, function(k, part)
			part.Size = V(L * (0.4 + k * 0.6), 0.5 * (1 - k), 0.1)
		end)
	end
	spawnPart("Ball", V(1, 1, 1), CF(pos), WHITE, M.Neon, 0, 0.12, function(k, part)
		local d = (if heavy then 5 else 3) * (1 - k)
		part.Size = V(d, d, d)
	end)
	light(pos, color, if heavy then 24 else 14, 0.15, 8)
end

return Fx
