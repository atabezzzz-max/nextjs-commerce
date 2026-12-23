-- RIFTBORN – battlegrounds-style effects built from sculpted ribbons.
-- Layering rule everywhere: coloured body, white-hot core, thin black cut, loose wisps, star flare, streak particles.
-- Overrides the basic kinds in Fx; if meshes are unavailable the basic versions stay in charge.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
require(RS.Shared.VfxShapes)
local Sculpt = require(RS.Shared.Sculpt)
local F = require(RS.Shared.Fighters)
local Fx = require(script.Parent.Fx)
local K = Fx.K
local Vfx = {}

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local pi, rad = math.pi, math.rad
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(6, 4, 10)
local M = Enum.Material
local FAR = CF(0, -4000, 0)
local rnd = math.random

local folder = Instance.new("Folder")
folder.Name = "Vfx"
folder.Parent = workspace

----------------------------------------------------------------------
-- pooled effect meshes
----------------------------------------------------------------------
local pools: { [string]: { any } } = {}
local live = {}
local EASE = {
	out = function(k) return 1 - (1 - k) ^ 3 end,
	outx = function(k) return 1 - (1 - k) ^ 6 end,
	lin = function(k) return k end,
	["in"] = function(k) return k * k * k end,
	pop = function(k) return if k < 0.16 then 1 - (1 - k / 0.16) ^ 3 else 1 + (k - 0.16) * 0.12 end,
}
local function vec(s): Vector3
	return if typeof(s) == "Vector3" then s else V(s, s, s)
end

-- o = { s0, s1, c = {colours over life}, t0, dur, delay, spin = V(rad/s), move = V(local studs), ease, fade, on = () -> CFrame }
local function mesh(key: string, cf: CFrame, o)
	local tpl = Sculpt.ready and Sculpt.template(key)
	if not tpl then
		return false
	end
	pools[key] = pools[key] or {}
	local p = table.remove(pools[key])
	if not p then
		p = tpl:Clone()
		p.Anchored = true
		p.CastShadow = false
		p.Parent = folder
	end
	local g = Sculpt.geo[key]
	p.Material = o.mat or M.Neon
	p.Color = o.c[1]
	p.CFrame = FAR
	table.insert(live, { p = p, key = key, cf = cf, o = o, t = -(o.delay or 0), size = g.size, center = g.center, s0 = vec(o.s0), s1 = vec(o.s1 or o.s0), ease = EASE[o.ease or "out"] })
	return true
end
Vfx.mesh = mesh

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05) * Fx.timeScale
	local i = 1
	while i <= #live do
		local e = live[i]
		local o = e.o
		e.t += dt
		local k = e.t / o.dur
		if k >= 1 then
			e.p.CFrame = FAR
			table.insert(pools[e.key], e.p)
			live[i] = live[#live]
			live[#live] = nil
		else
			if k >= 0 then
				local q = e.ease(k)
				local s = e.s0:Lerp(e.s1, q)
				local base = if o.on then o.on() * e.cf else e.cf
				if o.move then
					base *= CF(o.move * q)
				end
				if o.spin then
					base *= ANG(o.spin.X * e.t, o.spin.Y * e.t, o.spin.Z * e.t)
				end
				e.p.Size = e.size * s
				e.p.CFrame = base * CF(e.center * s)
				local n = #o.c
				if n > 1 then
					local u = k * (n - 1)
					local j = math.min(n - 1, math.floor(u) + 1)
					e.p.Color = o.c[j]:Lerp(o.c[j + 1], u - j + 1)
				end
				local t0 = o.t0 or 0
				e.p.Transparency = if o.flicker and rnd() < 0.35 then 1 else t0 + (1 - t0) * k ^ (o.fade or 2.2)
			end
			i += 1
		end
	end
end)

----------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------
local function tint(c: Color3, w: number)
	return c:Lerp(WHITE, w)
end
local function shade(c: Color3, w: number)
	return c:Lerp(BLACK, w)
end
local function glow(pos: Vector3, c: Color3, size: number, life: number, alpha: number?)
	Fx.particles(pos, { tex = "forcefield_glow", n = 1, c0 = tint(c, 0.4), c1 = c, size = size, size1 = size * 0.4, speed = 0, life = life, t0 = alpha or 0.15 })
end
local function streaks(pos: Vector3, c: Color3, n: number, speed: number, size: number?)
	Fx.particles(pos, { n = n, c0 = WHITE, c1 = c, size = size or 0.5, speed = speed, life = 0.5, drag = 5, streak = 2.4 })
end
local function shock(pos: Vector3, c: Color3, size: number, life: number)
	Fx.particles(pos, { tex = "explosion01_shockwave", n = 1, c0 = tint(c, 0.6), c1 = c, size = size * 0.15, size1 = size, speed = 0, life = life, t0 = 0.25 })
end
local function face(pos: Vector3): CFrame
	return CFrame.lookAt(pos, workspace.CurrentCamera.CFrame.Position)
end
local function star(pos: Vector3, c: Color3, size: number, dur: number, delay: number?)
	local f = face(pos) * ANG(0, 0, rnd() * 0.5 - 0.25)
	mesh("vStar", f, { s0 = size * 0.25, s1 = size, c = { WHITE, tint(c, 0.7), c }, dur = dur, delay = delay, ease = "pop", spin = V(0, 0, 0.7) })
	mesh("vStar", f * CF(0, 0, 0.1) * ANG(0, 0, pi / 4), { s0 = size * 0.1, s1 = size * 0.5, c = { c, c }, t0 = 0.3, dur = dur * 0.8, delay = delay, ease = "pop", spin = V(0, 0, -1) })
end
local function ground(x, off: number?): CFrame
	return x.cf * CF(0, 0.15, -(off or 0))
end
local function wisps(cf: CFrame, c: Color3, r0: number, r1: number, dur: number, n: number, spin: number, delay: number?)
	for i = 1, n do
		mesh((if r1 > 7 then "vWispFine" else "vWisp") .. (i - 1) % 3 + 1, cf * ANG(0, rnd() * 6, 0), { s0 = r0, s1 = r1 * (0.85 + i * 0.12), c = { WHITE, tint(c, 0.55), c }, t0 = 0.05 + i * 0.08, dur = dur * (0.8 + i * 0.15), delay = (delay or 0) + (i - 1) * 0.03, spin = V(0, spin * (if i % 2 == 0 then -0.6 else 1), 0) })
	end
end
Vfx.star, Vfx.glow, Vfx.wisps, Vfx.streaks = star, glow, wisps, streaks

local base = table.clone(K)
-- wraps a new effect: runs the basic one when meshes are not available
local function kind(name: string, f)
	K[name] = function(x, p)
		if Sculpt.ready and Sculpt.enabled and Sculpt.template("vSlash") then
			f(x, p or {})
		elseif base[name] then
			base[name](x, p)
		end
	end
end

----------------------------------------------------------------------
-- strikes
----------------------------------------------------------------------
kind("punch", function(x, p)
	local s = x.s * (if p.big then 1.35 else 1)
	local at = x.cf * CF((p.side or 0) * 0.35, 4.3 * x.s + (p.y or 0), -3.4 * x.s)
	local rot = at * ANG(0, 0, rnd() * 6)
	-- piercing line of force with a torn funnel of air around it
	mesh("vLance", at * CF(0, 0, 1.2), { s0 = V(16, 16, 5) * s, s1 = V(3, 3, 14) * s, c = { WHITE, WHITE, tint(x.c, 0.5) }, dur = 0.24, ease = "outx", fade = 3 })
	mesh("vLance", at * CF(0, 0, 0.6), { s0 = V(30, 30, 4) * s, s1 = V(6, 6, 11) * s, c = { tint(x.c, 0.3), x.c }, t0 = 0.45, dur = 0.3, ease = "outx" })
	mesh("vSwirl", rot, { s0 = V(2.2, 2.2, 2) * s, s1 = V(4.6, 4.6, 7) * s, c = { WHITE, tint(x.c, 0.7), tint(x.c, 0.3) }, dur = 0.34, spin = V(0, 0, 9), move = V(0, 0, -1.6) })
	local flat = at * ANG(pi / 2, 0, 0)
	mesh("vWisp3", flat * CF(0, 1.2, 0), { s0 = 0.8 * s, s1 = 3.4 * s, c = { WHITE, tint(x.c, 0.5) }, dur = 0.3, spin = V(0, 6, 0) })
	mesh("vWisp1", flat * CF(0, 3.2, 0), { s0 = 0.5 * s, s1 = 2.4 * s, c = { WHITE, tint(x.c, 0.5) }, t0 = 0.15, dur = 0.34, delay = 0.04, spin = V(0, -7, 0) })
	glow(at.Position, x.c, 5 * s, 0.18, 0.3)
	if p.big then
		star((at * CF(0, 0, -2)).Position, x.c, 5 * s, 0.2)
		streaks((at * CF(0, 0, -2)).Position, x.c, 10, 40)
	end
end)

kind("slash", function(x, p)
	local size, dir = (p.size or 7) * 1.12, p.dir or 1
	local plane = x.cf * CF(0, 3.9 * x.s, -0.6) * ANG(0, 0, rad(p.roll or 0))
	if dir < 0 then
		plane *= ANG(0, 0, pi)
	end
	local key = if p.full then "vRingSlash" else "vSlash"
	local swing = if p.full then -13 else -4.6
	local start = plane * ANG(0, if p.full then 0 else 0.55, 0)
	mesh(key, start, { s0 = V(0.72, 1.6, 0.72) * size, s1 = V(1.05, 1, 1.05) * size, c = { tint(x.c, 0.35), x.c, shade(x.c, 0.35) }, t0 = 0.12, dur = 0.3, ease = "outx", spin = V(0, swing, 0), fade = 1.8 })
	mesh(key, start * CF(0, 0.05, 0), { s0 = V(0.7, 1, 0.7) * size, s1 = V(0.99, 1, 0.99) * size, c = { WHITE, WHITE, tint(x.c, 0.6) }, dur = 0.2, ease = "outx", spin = V(0, swing, 0), fade = 3 })
	mesh("vSlashThin", start * CF(0, -0.08, 0), { s0 = size * 0.7, s1 = size * 1.14, c = { BLACK, BLACK }, dur = 0.24, ease = "outx", spin = V(0, swing * 1.2, 0) })
	mesh("vSlashThin", start * ANG(0.04, 0.3, 0.03), { s0 = size * 0.72, s1 = size * 1.25, c = { WHITE, tint(x.c, 0.5) }, t0 = 0.1, dur = 0.36, delay = 0.02, spin = V(0, swing * 0.8, 0) })
	if size > 9 then
		mesh("vWisp3", plane, { s0 = size * 0.5, s1 = size * 1.3, c = { WHITE, x.c }, t0 = 0.3, dur = 0.42, delay = 0.04, spin = V(0, swing * 0.5, 0) })
	end
	local tip = (plane * CF(0, 0, -size * 0.85)).Position
	glow(tip, x.c, size * 0.8, 0.16, 0.45)
	streaks(tip, x.c, math.floor(size), size * 5, 0.4)
end)

kind("cross", function(x, p)
	K.slash(x, { roll = 42, size = p.size, dir = 1 })
	K.slash(x, { roll = -42, size = p.size, dir = 1 })
	local c = (x.cf * CF(0, 4 * x.s, -p.size * 0.75)).Position
	star(c, x.c, p.size * 0.95, 0.28, 0.05)
	mesh("vBurstFine", CF(c), { s0 = p.size * 0.2, s1 = p.size * 0.9, c = { WHITE, x.c }, dur = 0.26, delay = 0.04, ease = "outx" })
end)

kind("stab", function(x, p)
	local len = p.len or 9
	local at = x.cf * CF(0.3, 4 * x.s, -1.4)
	mesh("vLance", at, { s0 = V(14, 14, len * 0.5), s1 = V(3, 3, len * 1.35), c = { WHITE, WHITE, tint(x.c, 0.5) }, dur = 0.26, ease = "outx", fade = 3 })
	mesh("vLance", at, { s0 = V(26, 26, len * 0.5), s1 = V(8, 8, len * 1.2), c = { x.c, x.c2 }, t0 = 0.35, dur = 0.32, ease = "outx" })
	mesh("vStreaks", at * CF(0, 0, -len * 0.5), { s0 = V(3, 3, len * 0.6), s1 = V(5, 5, len * 1.3), c = { BLACK, shade(x.c, 0.5) }, dur = 0.26, move = V(0, 0, -3) })
	mesh("vSwirl", at * CF(0, 0, -len * 0.25), { s0 = V(1.6, 1.6, len * 0.4), s1 = V(3.6, 3.6, len), c = { WHITE, tint(x.c, 0.4) }, dur = 0.36, spin = V(0, 0, 10), move = V(0, 0, -len * 0.25) })
	star((at * CF(0, 0, -len * 1.2)).Position, x.c, 5, 0.24, 0.04)
end)

kind("line", function(x, p)
	local at = x.cf * CF(0, 3.6, 0)
	mesh("vLance", at, { s0 = V(20, 8, p.len * 0.7), s1 = V(2, 1, p.len * 1.2), c = { WHITE, WHITE, x.c }, dur = 0.5, ease = "outx", fade = 3 })
	mesh("vLance", at * CF(0, -0.05, 0), { s0 = V(44, 10, p.len * 0.7), s1 = V(10, 3, p.len * 1.15), c = { x.c, shade(x.c, 0.4) }, t0 = 0.3, dur = 0.55, ease = "outx" })
	mesh("vStreaks", at * CF(0, 0, -p.len / 2), { s0 = V(5, 4, p.len * 0.8), s1 = V(8, 6, p.len * 1.4), c = { WHITE, x.c }, dur = 0.45 })
	mesh("vStreaks", at * CF(0, 0, -p.len / 2) * ANG(0, 0, 1), { s0 = V(6, 5, p.len * 0.8), s1 = V(9, 6, p.len * 1.3), c = { BLACK, BLACK }, dur = 0.34 })
	if p.zig then
		for i = 1, 3 do
			mesh("vBolt" .. i, at * CF(0, 0, -p.len) * ANG(pi / 2, 0, 0) * ANG(0, i * 2, 0), { s0 = V(12, p.len, 12), c = { WHITE, x.c }, dur = 0.34, flicker = true })
		end
	end
	star(at.Position, x.c, 7, 0.3)
	star((at * CF(0, 0, -p.len)).Position, x.c, 6, 0.3, 0.06)
end)

kind("cuts", function(x, p)
	for i = 1, p.n do
		task.delay((i - 1) / p.n * (p.dur or 0.4) / math.max(0.2, Fx.timeScale), function()
			local root = x.model and x.model:FindFirstChild("HumanoidRootPart")
			local cf = if root and p.kind == "punch" then CFrame.lookAlong(root.Position - V(0, 3 * x.s, 0), x.cf.LookVector) else x.cf
			if p.kind == "punch" then
				local y = { cf = cf * CF((rnd() - 0.5) * p.r * 1.3, (rnd() - 0.5) * p.r, 0) * ANG((rnd() - 0.5) * 0.14, (rnd() - 0.5) * 0.2, 0), c = x.c, c2 = x.c2, s = x.s * 0.8 }
				K.punch(y, {})
				return
			end
			local at = cf * CF((rnd() - 0.5) * 2 * p.r, 3.6 * x.s + (rnd() - 0.4) * p.r, -(p.off or 0) + (rnd() - 0.5) * p.r)
			local rot = CF(at.Position) * ANG(rnd() * 6, rnd() * 6, rnd() * 6)
			local L = p.r * (1.5 + rnd() * 1.3)
			mesh("vLance", rot * CF(0, 0, L / 2), { s0 = V(9, 2, L * 0.4), s1 = V(1.5, 0.6, L), c = { WHITE, tint(x.c, 0.5) }, dur = 0.22, ease = "outx", fade = 3 })
			mesh("vLance", rot * CF(0, 0, L / 2), { s0 = V(20, 3, L * 0.4), s1 = V(5, 1, L * 0.95), c = { x.c, shade(x.c, 0.5) }, t0 = 0.25, dur = 0.28, ease = "outx" })
			if i % 3 == 0 then
				mesh("vSlashThin", rot, { s0 = L * 0.4, s1 = L * 0.75, c = { WHITE, x.c }, dur = 0.28, spin = V(0, 8, 0) })
				star(at.Position, x.c, 3.4, 0.16)
			end
		end)
	end
end)

----------------------------------------------------------------------
-- impacts
----------------------------------------------------------------------
kind("ring", function(x, p)
	local r = (p.size or 16) / 2
	if p.vertical then
		local cf = x.cf * CF(0, 4 * x.s, -(p.off or 0)) * ANG(pi / 2, 0, 0)
		wisps(cf, x.c, r * 0.2, r, 0.42, 3, 5)
		mesh("vSwirl", cf * ANG(-pi / 2, 0, 0), { s0 = V(r * 0.6, r * 0.6, 2), s1 = V(r * 1.1, r * 1.1, 6), c = { WHITE, x.c }, t0 = 0.2, dur = 0.4, spin = V(0, 0, 6) })
	else
		local cf = ground(x, p.off)
		wisps(cf, x.c, r * 0.15, r, 0.55, 3, 3)
		mesh("vCrown", cf, { s0 = V(r * 0.3, r * 0.5, r * 0.3), s1 = V(r, r * 0.3, r), c = { WHITE, tint(x.c, 0.4), x.c }, t0 = 0.15, dur = 0.5 })
		shock(cf.Position, x.c, r * 2, 0.4)
	end
end)

kind("burst", function(x, p)
	local s = p.size or 6
	local pos = (x.cf * CF(0, 3.6 * x.s + (p.y or 0), -(p.off or 0))).Position
	local c = CF(pos) * ANG(rnd() * 6, rnd() * 6, 0)
	mesh("vBurst", c, { s0 = s * 0.2, s1 = s * 1.05, c = { WHITE, tint(x.c, 0.3), x.c }, dur = 0.34, ease = "outx" })
	mesh("vBurst", c * ANG(1, 2, 0), { s0 = s * 0.15, s1 = s * 0.8, c = { BLACK, BLACK }, t0 = 0.1, dur = 0.22, ease = "outx" })
	mesh("vBurstFine", c * ANG(2, 1, 0), { s0 = s * 0.3, s1 = s * 1.6, c = { WHITE, x.c2 }, dur = 0.42, ease = "outx" })
	star(pos, x.c, s * 1.3, 0.3)
	wisps(CF(pos) * ANG(rnd(), 0, rnd()), x.c, s * 0.3, s * 1.1, 0.45, 2, 5)
	glow(pos, x.c, s * 1.8, 0.28, 0.1)
	streaks(pos, x.c, 18, s * 9)
	Fx.particles(pos, { tex = "smoke", n = 6, c0 = shade(x.c, 0.55), size = s * 0.5, size1 = s * 1.3, t0 = 0.6, speed = s * 2, life = 0.8, glow = 0.2 })
end)

kind("nova", function(x, p)
	local r = p.r or 18
	local g = ground(x, p.off)
	local pos = g.Position + V(0, r * 0.18, 0)
	local c = CF(pos)
	-- 1: blinding core and lens star
	star(pos, x.c, r * 1.5, 0.5)
	glow(pos, x.c, r * 2, 0.45, 0.35)
	-- 2: spikes of light with black cuts between them
	mesh("vRays", g, { s0 = r * 0.25, s1 = V(1.25, 1.1, 1.25) * r, c = { tint(x.c, 0.5), x.c, x.c, shade(x.c, 0.4) }, dur = 0.6, ease = "outx" })
	mesh("vRays", g * ANG(0, 1.3, 0), { s0 = r * 0.2, s1 = V(1, 0.95, 1) * r, c = { BLACK, BLACK, shade(x.c, 0.7) }, t0 = 0.05, dur = 0.45, ease = "outx" })
	mesh("vBurst", c * ANG(0.6, 2, 0), { s0 = r * 0.2, s1 = r * 1.0, c = { WHITE, x.c2, x.c, shade(x.c, 0.4) }, dur = 0.5, ease = "outx" })
	mesh("vBurstFine", c, { s0 = r * 0.4, s1 = r * 1.9, c = { WHITE, x.c }, t0 = 0.1, dur = 0.8, ease = "outx" })
	-- 3: ground wave
	mesh("vCrown", g, { s0 = V(r * 0.3, r * 0.9, r * 0.3), s1 = V(r * 1.25, r * 0.55, r * 1.25), c = { tint(x.c, 0.4), x.c, x.c, shade(x.c, 0.5) }, dur = 0.75 })
	mesh("vCrown", g * ANG(0, 0.6, 0), { s0 = V(r * 0.2, r * 0.7, r * 0.2), s1 = V(r * 1.05, r * 0.7, r * 1.05), c = { BLACK, shade(x.c, 0.5) }, t0 = 0.25, dur = 0.65, delay = 0.03 })
	wisps(g * CF(0, 1, 0), x.c, r * 0.3, r * 1.9, 0.9, 4, 2.4)
	wisps(c * ANG(1.1, 0, 0.4), x.c, r * 0.3, r * 1.2, 0.7, 2, 4, 0.05)
	shock(pos, x.c, r * 3, 0.6)
	streaks(pos, x.c, 46, r * 6, 0.9)
	Fx.particles(pos, { n = 40, c0 = x.c2, c1 = x.c, size = 0.6, speed = r * 2, life = 1.9, drag = 2, acc = V(0, 5, 0) })
	Fx.particles(g.Position, { tex = "smoke", n = 20, c0 = shade(x.c, 0.6), size = r * 0.25, size1 = r * 0.8, t0 = 0.5, speed = r * 2.6, life = 1.4, glow = 0.15, spread = Vector2.new(180, 25) })
end)

kind("rays", function(x, p) -- beams of light breaking out of a point
	local r = p.r or 16
	local g = ground(x, p.off) * CF(0, p.y or 0, 0)
	for i = 0, 2 do
		mesh("vRays", g * ANG(0, i * 2.1, 0), { s0 = r * 0.3, s1 = V(1.1 + i * 0.2, 1.4, 1.1 + i * 0.2) * r, c = if i == 1 then { BLACK, BLACK } else { WHITE, tint(x.c, 0.2), if i == 2 then x.c2 else x.c }, t0 = 0.1, dur = p.dur or 0.8, delay = i * 0.05, spin = V(0, (i - 1) * 0.9, 0), fade = 3 })
	end
	star(g.Position + V(0, 1, 0), x.c, r * 0.8, p.dur or 0.8)
end)

kind("pillar", function(x, p)
	local s = p.size or 6
	local g = ground(x, p.off)
	local H = s * 6 + 26
	local up = g * CF(0, H / 2, 0) * ANG(0, 0, pi / 2)
	for i = 1, 3 do
		local w = s * ({ 0.9, 0.55, 0.26 })[i]
		Fx.part("Cylinder", V(H, w, w), up, ({ x.c, tint(x.c, 0.5), WHITE })[i], M.Neon, ({ 0.62, 0.3, 0 })[i], p.dur or 0.6, function(k, part)
			local q = if k < 0.12 then k / 0.12 else (1 - (k - 0.12) / 0.88) ^ 0.7
			part.Size = V(H, w * q + 0.03, w * q + 0.03)
		end)
	end
	local d = (p.dur or 0.6)
	mesh("vHelix", g, { s0 = V(s * 1.5, H * 0.5, s * 1.5), s1 = V(s * 2.2, H, s * 2.2), c = { WHITE, x.c, x.c }, dur = d * 1.15, spin = V(0, 9, 0) })
	mesh("vHelix", g * ANG(0, 2, 0), { s0 = V(s, H * 0.4, s), s1 = V(s * 1.8, H * 0.9, s * 1.8), c = { BLACK, shade(x.c, 0.6) }, dur = d, spin = V(0, -11, 0) })
	mesh("vRise", g, { s0 = V(s * 0.8, H * 0.3, s * 0.8), s1 = V(s * 1.9, H * 0.7, s * 1.9), c = { WHITE, x.c }, dur = d * 1.1, move = V(0, H * 0.2, 0) })
	mesh("vCrown", g, { s0 = V(s * 0.5, s, s * 0.5), s1 = V(s * 1.9, s * 0.8, s * 1.9), c = { WHITE, x.c }, dur = 0.55 })
	wisps(g * CF(0, 0.6, 0), x.c, s * 0.4, s * 2.4, 0.6, 2, 4)
	star(g.Position + V(0, 1.4, 0), x.c, s * 1.6, 0.4)
	streaks(g.Position + V(0, 1, 0), x.c, 14, s * 9)
end)

kind("crack", function(x, p)
	local r = p.r or 9
	local g = ground(x, p.off)
	mesh("vCrack", g * CF(0, 0.02, 0) * ANG(0, rnd() * 6, 0), { s0 = V(r * 0.5, 1.2, r * 0.5), s1 = V(r * 1.15, 1, r * 1.15), c = { BLACK, BLACK }, dur = 2, ease = "outx", fade = 5, mat = M.SmoothPlastic })
	mesh("vCrack", g * CF(0, 0.08, 0) * ANG(0, rnd() * 6, 0), { s0 = V(r * 0.5, 1, r * 0.5), s1 = V(r, 0.8, r), c = { WHITE, x.c, shade(x.c, 0.3) }, dur = 1.1, ease = "outx" })
	mesh("vCrown", g, { s0 = V(r * 0.4, r * 0.5, r * 0.4), s1 = V(r * 1.1, r * 0.32, r * 1.1), c = { tint(x.c, 0.7), x.c }, t0 = 0.2, dur = 0.45 })
	-- tumbling debris
	for _ = 1, math.clamp(math.floor(r * 1.2), 8, 22) do
		local a, sp, h = rnd() * pi * 2, r * (0.4 + rnd() * 0.9), 5 + rnd() * r * 0.8
		local s = 0.35 + rnd() * math.min(r, 14) * 0.075
		local spin = V(rnd() * 9, rnd() * 9, rnd() * 9)
		Fx.part("Block", V(s, s * 0.8, s * 1.1), g, Color3.fromRGB(92, 98, 112), M.Slate, 0, 1.1 + rnd() * 0.4, function(k, part, b)
			local fly = math.min(1, k * 1.5)
			part.CFrame = b * CF(math.cos(a) * sp * fly, h * 4 * fly * (1 - fly) + s * 0.3, math.sin(a) * sp * fly) * ANG(spin.X * fly, spin.Y * fly, spin.Z * fly)
			part.Transparency = math.max(0, (k - 0.75) * 4)
		end)
	end
	Fx.particles(g.Position + V(0, 0.6, 0), { tex = "smoke", n = 16, c0 = Color3.fromRGB(190, 196, 208), size = r * 0.22, size1 = r * 0.75, t0 = 0.6, speed = r * 3, life = 1.1, glow = 0, spread = Vector2.new(180, 16) })
end)

kind("spikes", function(x, p)
	local n, len, size = p.n or 9, p.len or 26, p.size or 5
	for i = 1, n do
		local u = i / n
		for s = -1, 1 do
			local h = size * (0.7 + u * 0.7) * (0.8 + rnd() * 0.5) * (if s == 0 then 1.25 else 0.8)
			K.shard(x.cf * CF(s * h * 0.28, 0, -3 - u * (len - 3)) * ANG(rad(-14), rnd() * 3, rad(-s * 24)), h, h * 0.24, x.c, x.c2, i * 0.018, 0.95)
		end
		if i % 3 == 0 then
			task.delay(i * 0.018, function()
				local y = { cf = x.cf * CF(0, 0, -3 - u * (len - 3)), c = x.c, c2 = x.c2, s = 1 }
				mesh("vCrown", ground(y), { s0 = V(1, 4, 1), s1 = V(size, size * 0.7, size), c = { WHITE, x.c }, dur = 0.4 })
				mesh("vRays", ground(y), { s0 = 1, s1 = size * 1.4, c = { WHITE, x.c }, t0 = 0.2, dur = 0.34, ease = "outx" })
			end)
		end
	end
	K.crack(x, { r = 6, off = len * 0.5 })
end)

K.shard = function(cf, h, w, c, c2, delay, dur)
	if not (Sculpt.ready and Sculpt.template("spike")) then
		return base.shard(cf, h, w, c, c2, delay, dur)
	end
	local g = Sculpt.geo.spike
	local s = V(w * 2 / g.size.X, h / g.size.Y, w * 2 / g.size.Z)
	mesh("spike", cf * CF(0, h * 0.42, 0), { s0 = s * V(0.4, 0.05, 0.4), s1 = s, c = { tint(c, 0.6), c, shade(c, 0.25) }, t0 = 0.08, dur = dur, delay = delay, ease = "pop", fade = 7, mat = M.Glass })
	mesh("vLance", cf * ANG(pi / 2, 0, 0), { s0 = V(w * 4, w * 4, h * 0.1), s1 = V(w * 3, w * 3, h * 1.1), c = { WHITE, c2 }, dur = dur * 0.8, delay = delay, ease = "pop", fade = 5 })
	return nil
end

kind("spikering", function(x, p)
	base.spikering(x, p)
	local g = ground(x, p.off)
	local r = p.r or 10
	mesh("vRays", g, { s0 = r * 0.4, s1 = r * 1.3, c = { WHITE, x.c }, t0 = 0.15, dur = 0.5, ease = "outx" })
	mesh("vCrown", g, { s0 = V(r * 0.4, r * 0.6, r * 0.4), s1 = V(r * 1.3, r * 0.5, r * 1.3), c = { WHITE, x.c }, dur = 0.55 })
	wisps(g * CF(0, 1.2, 0), x.c, r * 0.4, r * 1.6, 0.7, 3, 3)
end)

----------------------------------------------------------------------
-- lightning
----------------------------------------------------------------------
kind("bolts", function(x, p)
	for i = 1, p.n do
		task.delay(rnd() * 0.2, function()
			local a, d = rnd() * pi * 2, rnd() * (p.r or 6)
			local g = (x.cf * CF(math.cos(a) * d, 0.1, -(p.off or 0) + math.sin(a) * d)).Position
			local h = 40 + rnd() * 16
			local cf = CF(g) * ANG(0, rnd() * 6, (rnd() - 0.5) * 0.3)
			local key = "vBolt" .. rnd(1, 3)
			mesh(key, cf, { s0 = V(h * 0.9, h, h * 0.9), c = { x.c, x.c }, t0 = 0.3, dur = 0.3, flicker = true })
			mesh(key, cf, { s0 = V(h * 0.42, h, h * 0.42), c = { WHITE, WHITE }, dur = 0.24, flicker = true })
			mesh(key, cf * ANG(0, 0.5, 0), { s0 = V(h * 0.6, h, h * 0.6), c = { BLACK, BLACK }, dur = 0.14 })
			mesh("vCrack", CF(g + V(0, 0.1, 0)) * ANG(0, rnd() * 6, 0), { s0 = V(1, 1, 1), s1 = V(5, 1, 5), c = { WHITE, x.c }, dur = 0.5, ease = "outx" })
			mesh("vRays", CF(g), { s0 = 1, s1 = 6, c = { WHITE, x.c }, dur = 0.26, ease = "outx" })
			star(g + V(0, 1, 0), x.c, 7, 0.2)
			glow(g + V(0, 2, 0), x.c, 12, 0.2, 0.2)
			streaks(g, x.c, 9, 46)
		end)
	end
end)

----------------------------------------------------------------------
-- charge-ups, circles, wings
----------------------------------------------------------------------
local function rootOf(x)
	return x.model and x.model:FindFirstChild("HumanoidRootPart")
end
local function feet(x)
	local r = rootOf(x)
	return function()
		if r and r.Parent then
			return CFrame.lookAlong(r.Position - V(0, 3 * x.s - 0.15, 0), x.cf.LookVector)
		end
		return x.cf
	end
end

kind("runes", function(x, p) -- layered magic circles; upright = behind the fighter
	local r, d = p.r or 12, p.dur or 1.5
	local g = if p.upright then x.cf * CF(0, p.y or 8, -(p.off or 0)) * ANG(pi / 2, 0, 0) else ground(x, p.off)
	local L = { WHITE, tint(x.c, 0.25), x.c, x.c }
	mesh("vRune1", g, { s0 = V(0.2, 1, 0.2) * r, s1 = V(1, 1, 1) * r, c = L, dur = d, ease = "pop", spin = V(0, 0.9, 0), fade = 6 })
	mesh("vRune2", g * CF(0, 0.12, 0), { s0 = V(1.3, 1, 1.3) * r, s1 = V(0.66, 1, 0.66) * r, c = L, dur = d, ease = "pop", spin = V(0, -1.4, 0), fade = 6 })
	mesh("vRune1", g * CF(0, if p.upright then -0.3 else 0.3, 0), { s0 = V(0.2, 1, 0.2) * r, s1 = V(0.42, 1, 0.42) * r, c = { WHITE, x.c2, x.c2 }, t0 = 0.1, dur = d, delay = 0.08, ease = "pop", spin = V(0, 2.2, 0), fade = 6 })
	if not p.upright then
		mesh("vRiseFine", g, { s0 = V(r, r * 0.4, r), s1 = V(r * 1.05, r * 0.9, r * 1.05), c = { tint(x.c, 0.5), x.c }, t0 = 0.1, dur = d, spin = V(0, 0.5, 0) })
	end
end)

kind("fan", function(x, p) -- blades of flame opening behind the back
	local r = rootOf(x)
	if not r then
		return
	end
	local size, d = p.size or 13, p.dur or 1.6
	local on = function()
		return CFrame.lookAlong(r.Position, x.cf.LookVector) * CF(0, 1.4 * x.s, 0.9 * x.s)
	end
	for _, side in { 1, -1 } do
		local tag = if side == 1 then "R" else "L"
		local open = V(0.12, 0.3, 1)
		local deep = shade(x.c, 0.45)
		local function layer(key, turn, z, w, c, t0, delay)
			mesh(key .. tag, ANG(0, side * turn, 0) * CF(0, 0, z), { s0 = open * size * w, s1 = V(1, 1, 1) * size * w, c = c, t0 = t0, dur = d, delay = delay, ease = "pop", on = on, fade = 7 })
		end
		layer("vFan", 0.3, 0.5, 1.06, { deep, deep, BLACK }, 0.45, 0)
		layer("vFan", 0.2, 0.25, 1, { WHITE, x.c, x.c, deep }, 0.3, 0.03)
		layer("vFanCore", 0.2, 0.05, 1, { WHITE, tint(x.c2, 0.4), x.c2 }, 0, 0.03)
		layer("vFan", 0.06, 0.4, 0.78, { x.c2, x.c, deep }, 0.25, 0.08)
		layer("vFanCore", 0.06, 0.2, 0.78, { WHITE, WHITE, x.c2 }, 0, 0.08)
	end
	task.spawn(function()
		local t = 0
		while t < d * 0.8 and r.Parent do
			t += task.wait(0.05)
			local c = on()
			for s = -1, 1, 2 do
				local q = 0.3 + rnd() * 0.7
				Fx.particles((c * CF(s * size * q * 0.8, size * (0.2 + rnd() * 0.6), 0)).Position, { tex = "fire", n = 1, c0 = x.c2, c1 = x.c, size = 1.6, speed = 4, life = 0.7, acc = V(0, 6, 0) })
			end
			Fx.particles(c.Position, { n = 2, c0 = WHITE, c1 = x.c, size = 0.4, speed = size * 1.6, life = 1, drag = 1.5 })
		end
	end)
end)

kind("sun", function(x, p) -- hollow burning ring with a star inside
	local r, d = p.r or 6, p.dur or 1
	local c = x.cf * CF(0, p.y or 9, -(p.off or 0))
	local up = c * ANG(pi / 2, 0, 0)
	for i = 0, 2 do
		mesh("vCrown", up * ANG(0, i * 1.1, 0), { s0 = V(0.2, 0.2, 0.2) * r, s1 = V(1, 0.12, 1) * r, c = { WHITE, if i == 1 then x.c2 else x.c, x.c }, t0 = 0.05, dur = d, ease = "pop", spin = V(0, (i - 1) * 3 + 1, 0), fade = 6 })
	end
	mesh("vHalo", up, { s0 = 0.2 * r, s1 = 0.86 * r, c = { WHITE, x.c2, WHITE }, dur = d, ease = "pop", fade = 6 })
	mesh("vRune1", up, { s0 = 0.3 * r, s1 = 1.7 * r, c = { WHITE, x.c }, t0 = 0.2, dur = d, ease = "pop", spin = V(0, 0.8, 0), fade = 6 })
	star(c.Position, x.c, r * 1.5, d)
	glow(c.Position, x.c, r * 3.4, d, 0.2)
end)

kind("aura", function(x, p)
	local s, d = p.size or 6, p.dur or 1.5
	local at = feet(x)
	local t, ringT = 0, 0
	task.spawn(function()
		while t < d and rootOf(x) do
			local g = at()
			mesh("vRise", g * ANG(0, rnd() * 6, 0), { s0 = V(s * 0.5, s * 0.5, s * 0.5), s1 = V(s * 0.8, s * 1.7, s * 0.8), c = { WHITE, x.c }, t0 = 0.1, dur = 0.42, move = V(0, s * 0.7, 0) })
			mesh("vRise", g * ANG(0, rnd() * 6, 0), { s0 = V(s * 0.6, s * 0.4, s * 0.6), s1 = V(s * 0.95, s * 1.3, s * 0.95), c = { BLACK, BLACK }, t0 = 0.2, dur = 0.34, move = V(0, s * 0.8, 0) })
			Fx.particles(g.Position + V(0, 2, 0), { tex = "fire", n = 3, c0 = x.c2, c1 = x.c, size = s * 0.45, speed = s * 1.3, life = 0.5, t0 = 0.5, spread = Vector2.new(30, 30), acc = V(0, 12, 0) })
			if ringT <= 0 then
				ringT = 0.3
				mesh("vCrown", g, { s0 = V(s * 0.3, s * 0.5, s * 0.3), s1 = V(s * 1.4, s * 0.4, s * 1.4), c = { WHITE, x.c }, t0 = 0.15, dur = 0.5 })
				wisps(g * CF(0, 1 + rnd() * 3, 0) * ANG(rnd() * 0.3, 0, rnd() * 0.3), x.c, s * 0.5, s * 1.3, 0.5, 2, 7)
			end
			local w = task.wait(0.09)
			t += w * Fx.timeScale
			ringT -= w
		end
	end)
end)

kind("gather", function(x, p)
	local c = (x.cf * CF(0, 3.6 * x.s, 0)).Position
	for i = 0, 3 do
		mesh("vBurstFine", CF(c) * ANG(i, i * 2, 0), { s0 = p.r * (1.3 - i * 0.12), s1 = 0.4, c = { x.c, WHITE }, t0 = 0.15, dur = p.dur * 0.75, delay = i * p.dur * 0.1, ease = "in", fade = 9 })
		mesh("vWisp" .. i % 3 + 1, CF(c) * ANG(rnd() * 3, 0, rnd() * 3), { s0 = p.r * 0.9, s1 = 0.5, c = { x.c, WHITE }, t0 = 0.2, dur = p.dur * 0.8, delay = i * p.dur * 0.08, ease = "in", spin = V(0, 9, 0), fade = 9 })
	end
	star(c, x.c, math.min(9, p.r * 0.9), 0.3, p.dur * 0.9)
	glow(c, x.c, p.r * 0.7, p.dur, 0.5)
end)

kind("vortex", function(x, p)
	local r, d = p.r, p.dur
	local c = x.cf * CF(0, if p.hole then math.max(6, r * 0.45) else 0.6, -(p.off or 0))
	if p.hole then
		-- black hole: void sphere, bright disc, light bent over the top
		local R = r * 0.3
		Fx.part("Ball", V(1, 1, 1), c, Color3.new(0, 0, 0), M.Neon, 0, d + 0.12, function(k, part)
			local q = math.min(1, k * 5) * (if k > 0.92 then (1 - k) / 0.08 else 1)
			local s = R * 1.7 * q + 0.05
			part.Size = V(s, s, s)
		end)
		local tilt = c * ANG(0.28, 0, 0.16)
		for i = 0, 2 do
			mesh("vDisc", tilt * ANG(0, i * 2.2, 0), { s0 = V(0.2, 1, 0.2) * r, s1 = V(1, 1.4, 1) * r * (0.9 + i * 0.12), c = ({ { WHITE, tint(x.c2, 0.5), x.c2 }, { x.c, x.c, x.c }, { shade(x.c, 0.5), shade(x.c2, 0.4) } })[i + 1], t0 = i * 0.15, dur = d + 0.1, ease = "pop", spin = V(0, 3.4 - i * 0.9, 0), fade = 9 })
		end
		local cam = face(c.Position) * ANG(pi / 2, 0, 0)
		mesh("vHalo", cam, { s0 = 0.1, s1 = R * 0.98, c = { WHITE, tint(x.c2, 0.6) }, dur = d + 0.1, ease = "pop", fade = 9 })
		mesh("vDisc", cam, { s0 = 0.1, s1 = R * 1.75, c = { WHITE, x.c2 }, t0 = 0.35, dur = d + 0.1, ease = "pop", spin = V(0, 2, 0), fade = 9 })
		glow(c.Position, x.c2, r * 1.6, d, 0.45)
	end
	local n = math.floor(d / 0.13)
	for i = 0, n do
		mesh("vWispFine" .. i % 3 + 1, c * ANG(rnd() * 0.5 - 0.25, rnd() * 6, rnd() * 0.5 - 0.25), { s0 = r * 1.15, s1 = r * 0.12, c = { x.c, tint(x.c2, 0.4), WHITE }, t0 = 0.1, dur = 0.55, delay = i * 0.13, ease = "in", spin = V(0, -7, 0), fade = 8 })
		if i % 2 == 0 then
			mesh("vBurstFine", c * ANG(rnd() * 6, rnd() * 6, 0), { s0 = r * 1.2, s1 = 0.5, c = { x.c, WHITE }, t0 = 0.3, dur = 0.5, delay = i * 0.13, ease = "in", fade = 8 })
		end
	end
end)

kind("dome", function(x, p)
	base.dome(x, p)
	local g = ground(x, p.off)
	mesh("vRune1", g, { s0 = p.r * 0.2, s1 = V(1, 1, 1) * p.r, c = { WHITE, x.c }, dur = p.dur, ease = "pop", spin = V(0, 1, 0), fade = 5 })
	wisps(g * CF(0, p.r * 0.4, 0) * ANG(0.5, 0, 0.3), x.c, p.r * 0.5, p.r * 0.98, p.dur, 3, 3)
end)

kind("smoke", function(x, p)
	base.smoke(x, p)
	local r = rootOf(x)
	local pos = if r then r.Position else (x.cf * CF(0, 3, 0)).Position
	mesh("vBurst", CF(pos), { s0 = p.size * 0.9, s1 = p.size * 0.15, c = { BLACK, x.c }, dur = 0.26, fade = 4 })
	wisps(CF(pos) * ANG(rnd(), 0, rnd()), x.c, p.size * 0.2, p.size * 0.9, 0.4, 3, 9)
end)

kind("flame", function(x, p)
	local at = rootOf(x)
	local d, t = p.dur or 0.3, 0
	task.spawn(function()
		while t < d and at do
			t += task.wait(0.035) * Fx.timeScale
			local c = CFrame.lookAlong(at.Position + V(0, 0.8, 0), x.cf.LookVector)
			mesh("vSwirl", c * ANG(0, pi, 0) * ANG(0, 0, rnd() * 6), { s0 = V(3, 3, 5), s1 = V(4.6, 4.6, 10), c = { WHITE, x.c2, x.c }, dur = 0.3, spin = V(0, 0, 12) })
			mesh("vStreaks", c, { s0 = V(4, 4, 6), s1 = V(6, 6, 12), c = { WHITE, x.c }, dur = 0.24, move = V(0, 0, 5) })
			Fx.particles(at.Position, { tex = "fire", n = 5, c0 = x.c2, c1 = x.c, size = 3, speed = 9, life = 0.5 })
		end
	end)
end)

kind("speed", function(x, p) -- horizontal motion lines around a rush
	for i = 0, 3 do
		mesh("vStreaks", x.cf * CF(0, 4, -(p.off or 6)) * ANG(0, 0, i * 1.6), { s0 = V(12, 9, 14), s1 = V(17, 12, 34), c = if i % 2 == 0 then { WHITE, x.c } else { BLACK, BLACK }, t0 = 0.1, dur = 0.38, delay = i * 0.05, move = V(0, 0, 12) })
	end
end)

kind("rain", function(x, p)
	if p.kind == "bolt" then
		for i = 1, p.n do
			task.delay((i - 1) / p.n * p.dur, K.bolts, x, { n = 1, r = p.r, off = p.off })
		end
	else
		base.rain(x, p)
	end
end)

K.dim = function(x, p)
	if Fx.dim then
		Fx.dim(p.c or x.c, p.dur or 2.4)
	end
end

----------------------------------------------------------------------
-- projectiles
----------------------------------------------------------------------
local baseProjectile, baseEnd = Fx.projectile, Fx.projectileEnd
local shots = {}
function Fx.projectile(id, fid, pos, vel, life, kindName, size)
	if kindName == "rock" or not (Sculpt.ready and Sculpt.template("vSlash")) then
		return baseProjectile(id, fid, pos, vel, life, kindName, size)
	end
	local def = F.get(fid)
	local c, c2 = def.color, def.color2
	local shot = { on = true }
	shots[id] = shot
	local dir = vel.Unit
	task.spawn(function()
		local t = 0
		while shot.on and t < life do
			local dt = task.wait() * Fx.timeScale
			t += dt
			pos += vel * dt
			local f = CFrame.lookAlong(pos + V(0, 0.8, 0), dir)
			-- redrawn every frame with short-lived layers: leaves a natural trail
			if kindName == "crescent" then
				mesh("vSlash", f, { s0 = V(1, 2, 1) * size * 0.62, s1 = V(1.02, 1, 1.02) * size * 0.62, c = { tint(c, 0.4), c, shade(c, 0.4) }, dur = 0.15 })
				mesh("vSlash", f * CF(0, 0.05, 0.1), { s0 = V(0.97, 1, 0.97) * size * 0.62, c = { WHITE, WHITE }, dur = 0.05 })
				mesh("vSlashThin", f * CF(0, 0, 0.4), { s0 = size * 0.62, s1 = size * 0.7, c = { BLACK, c }, dur = 0.2 })
			elseif kindName == "knife" then
				mesh("vLance", f * CF(0, 0, 1.4), { s0 = V(5, 9, size * 2.4), s1 = V(1, 2, size * 3), c = { WHITE, c, c }, dur = 0.11 })
				mesh("vLance", f * CF(0, 0, 0.4), { s0 = V(3, 5, size * 1.4), c = { BLACK, BLACK }, dur = 0.05 })
			else
				mesh("vBurstFine", f * ANG(t * 9, t * 7, 0), { s0 = size * 0.9, s1 = size * 0.5, c = { WHITE, c }, dur = 0.1 })
				mesh("orb", f, { s0 = size * 0.72, s1 = size * 0.1, c = { WHITE, c, c2 }, dur = 0.2 })
				mesh("vWisp3", f * ANG(pi / 2, 0, 0) * ANG(0, t * 14, 0), { s0 = size * 0.8, s1 = size * 1.1, c = { tint(c, 0.5), c }, dur = 0.16 })
			end
		end
		shots[id] = nil
		K.burst({ cf = CF(pos - V(0, 2.8, 0)), c = c, c2 = c2, s = 1 }, { size = size * 1.3 })
	end)
	return nil
end
function Fx.projectileEnd(id)
	if shots[id] then
		shots[id].on = false
	else
		baseEnd(id)
	end
end

----------------------------------------------------------------------
-- hit reaction
----------------------------------------------------------------------
local baseHit = Fx.hit
function Fx.hit(vic, att, color, color2, dmg, blocked, heavy)
	local root = vic:FindFirstChild("HumanoidRootPart")
	if blocked or not root or not (Sculpt.ready and Sculpt.template("vStar")) then
		return baseHit(vic, att, color, color2, dmg, blocked, heavy)
	end
	local pos = root.Position + V(0, 1.2, 0)
	local s = if heavy then 1.7 else 1
	local from = att and att:FindFirstChild("HumanoidRootPart")
	local dir = if from then root.Position - from.Position else root.CFrame.LookVector
	dir = if dir.Magnitude > 0.1 then dir.Unit else V(0, 0, -1)
	star(pos, color, 6.5 * s, 0.2)
	local f = CFrame.lookAt(pos, pos + dir)
	mesh("vBurst", CF(pos) * ANG(rnd() * 6, rnd() * 6, 0), { s0 = 0.8 * s, s1 = 3.8 * s, c = { WHITE, tint(color, 0.3), color }, dur = 0.24, ease = "outx" })
	mesh("vBurst", CF(pos) * ANG(rnd() * 6, rnd() * 6, 0), { s0 = 0.6 * s, s1 = 3 * s, c = { BLACK, BLACK }, dur = 0.14, ease = "outx" })
	mesh("vSwirl", f * CF(0, 0, -1) * ANG(0, 0, rnd() * 6), { s0 = V(1.5, 1.5, 1.5) * s, s1 = V(4, 4, 6.5) * s, c = { WHITE, tint(color, 0.5) }, dur = 0.34, spin = V(0, 0, 8), move = V(0, 0, -2) })
	wisps(f * ANG(pi / 2, 0, 0), color, 0.8 * s, 3.8 * s, 0.32, 2, 6)
	glow(pos, color, 6 * s, 0.16, 0.15)
	streaks(pos, color, if heavy then 22 else 10, if heavy then 80 else 50)
	if heavy then
		shock(pos, color, 16, 0.3)
		mesh("vStreaks", f * CF(0, 0, -6), { s0 = V(5, 5, 8), s1 = V(8, 8, 22), c = { WHITE, color }, dur = 0.3, move = V(0, 0, -5) })
	end
	return nil
end

return Vfx
