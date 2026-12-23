-- RIFTBORN – effect meshes: wisps, crescents, lances, bursts, flame blades, magic circles, bolts.
-- Everything is a "ribbon": a tapering tube with a diamond cross-section swept along a path.
local Sculpt = require(script.Parent.Sculpt)
local V = Vector3.new
local pi, sin, cos = math.pi, math.sin, math.cos

-- deterministic random so every client sculpts the same shapes
local function rng(seed)
	local s = seed
	return function(a, b)
		s = (s * 16807) % 2147483647
		return a + (b - a) * (s / 2147483647)
	end
end

-- path = { { p = centre, a = half width vector, b = half thickness vector } }
local function ribbon(pos, tri, path)
	local base = #pos
	for _, q in path do
		table.insert(pos, q.p + q.a)
		table.insert(pos, q.p + q.b)
		table.insert(pos, q.p - q.a)
		table.insert(pos, q.p - q.b)
	end
	for i = 0, #path - 2 do
		for j = 0, 3 do
			local a, b = base + i * 4 + j + 1, base + i * 4 + (j + 1) % 4 + 1
			local c, d = b + 4, a + 4
			table.insert(tri, { a, b, c })
			table.insert(tri, { a, c, d })
		end
	end
end

-- straight needle, sharp at both ends, fattest at `fat` (0..1)
local function needle(pos, tri, p0, p1, w, fat, up)
	local d = p1 - p0
	local u = if math.abs(d.Unit.Y) > 0.9 then V(1, 0, 0) else (up or V(0, 1, 0))
	local a = d:Cross(u).Unit * w
	local b = d:Cross(a).Unit * w
	fat = fat or 0.35
	local path = {}
	for _, k in { 0, fat * 0.4, fat, fat + (1 - fat) * 0.45, 1 } do
		local t = if k <= fat then (k / fat) ^ 0.7 else (1 - (k - fat) / (1 - fat)) ^ 1.1
		t = math.max(t, 0.004)
		table.insert(path, { p = p0 + d * k, a = a * t, b = b * t })
	end
	ribbon(pos, tri, path)
end

-- crescent in the XZ plane around the origin. a0/a1 radians (0 = -Z), r may drift, y may climb
local function crescent(pos, tri, r0, r1, a0, a1, w, th, y0, y1, seg, power)
	local path = {}
	for i = 0, seg do
		local k = i / seg
		local a = a0 + (a1 - a0) * k
		local r = r0 + (r1 - r0) * k
		local out = V(sin(a), 0, -cos(a))
		local t = math.max(0.006, sin(pi * k ^ 0.8) ^ (power or 1))
		table.insert(path, { p = out * r + V(0, (y0 or 0) + ((y1 or 0) - (y0 or 0)) * k, 0), a = out * w * t, b = V(0, th * t, 0) })
	end
	ribbon(pos, tri, path)
end

local function def(key, gen)
	Sculpt.define(key, { gen = gen, fb = "none", vfx = true })
end

-- slashes --------------------------------------------------------------------
def("vSlash", function(p, t) -- one clean crescent, sharp outer edge
	crescent(p, t, 0.9, 1.0, -1.75, 1.75, 0.13, 0.02, 0, 0, 44, 1.25)
end)
def("vSlashThin", function(p, t)
	crescent(p, t, 1.0, 1.05, -1.9, 1.7, 0.03, 0.012, 0, 0, 40, 1)
	crescent(p, t, 0.78, 0.84, -1.3, 1.5, 0.018, 0.01, 0.02, 0.02, 32, 1)
	crescent(p, t, 0.68, 0.7, -1.0, 0.9, 0.012, 0.01, -0.02, -0.02, 26, 1)
end)
def("vRingSlash", function(p, t)
	crescent(p, t, 0.94, 1.0, -3.6, 2.2, 0.11, 0.02, 0, 0, 64, 1.1)
end)

-- wisps: broken rings of air -----------------------------------------------------
local function wisps(seed, n, spread)
	return function(p, t)
		local r = rng(seed)
		for _ = 1, n do
			local a, len = r(0, pi * 2), r(0.7, 3.4)
			local rad = r(0.62, 1)
			local y = r(-spread, spread)
			crescent(p, t, rad, rad + r(-0.1, 0.1), a, a + len, r(0.006, 0.03), r(0.004, 0.014), y, y + r(-spread, spread) * 0.6, 26, 1)
		end
	end
end
def("vWisp1", wisps(11, 11, 0.05))
def("vWisp2", wisps(77, 9, 0.12))
def("vWisp3", wisps(301, 14, 0.03))
-- hair-thin versions for big radii
local function wispsFine(seed, n, spread)
	return function(p, t)
		local r = rng(seed)
		for _ = 1, n do
			local a, len = r(0, pi * 2), r(0.6, 3.8)
			local rad = r(0.55, 1)
			local y = r(-spread, spread)
			crescent(p, t, rad, rad + r(-0.12, 0.12), a, a + len, r(0.0015, 0.009), r(0.0015, 0.005), y, y + r(-spread, spread) * 0.6, 34, 1)
		end
	end
end
def("vWispFine1", wispsFine(12, 17, 0.04))
def("vWispFine2", wispsFine(78, 15, 0.09))
def("vWispFine3", wispsFine(302, 20, 0.02))
def("vRiseFine", function(p, t)
	local r = rng(94)
	for _ = 1, 44 do
		local a, d, y, l = r(0, pi * 2), r(0.4, 1), r(0, 0.5), r(0.15, 0.9)
		needle(p, t, V(cos(a) * d, y, sin(a) * d), V(cos(a) * d, y + l, sin(a) * d), r(0.0015, 0.007), 0.25)
	end
end)
def("vSwirl", function(p, t) -- funnel of air along -Z (mouth at +Z)
	local r = rng(5)
	for i = 1, 16 do
		local k = i / 16
		local a, rad = r(0, pi * 2), 0.18 + 0.82 * (1 - k) ^ 1.3
		local path, z, len, w = {}, 0.5 - k, r(1.6, 4), r(0.012, 0.04) * (0.5 + rad)
		for j = 0, 22 do
			local q = j / 22
			local an = a + len * q
			local o = V(cos(an), sin(an), 0)
			local tp = math.max(0.01, sin(pi * q))
			table.insert(path, { p = o * rad + V(0, 0, z - q * 0.12), a = o * w * tp, b = V(0, 0, w * 0.7 * tp) })
		end
		ribbon(p, t, path)
	end
end)

-- thrusts and streaks ---------------------------------------------------------------
def("vLance", function(p, t)
	needle(p, t, V(0, 0, 0), V(0, 0, -1), 0.055, 0.16)
end)
def("vStreaks", function(p, t) -- bundle of needles along Z
	local r = rng(21)
	for _ = 1, 26 do
		local a, d, z, l = r(0, pi * 2), r(0.08, 0.5) , r(-0.35, 0.35), r(0.25, 0.75)
		needle(p, t, V(cos(a) * d, sin(a) * d, z + l / 2), V(cos(a) * d, sin(a) * d, z - l / 2), r(0.004, 0.016), 0.4)
	end
end)
def("vRise", function(p, t) -- vertical streaks around a ring
	local r = rng(93)
	for _ = 1, 30 do
		local a, d, y, l = r(0, pi * 2), r(0.55, 1), r(0, 0.5), r(0.2, 0.9)
		needle(p, t, V(cos(a) * d, y, sin(a) * d), V(cos(a) * d, y + l, sin(a) * d), r(0.006, 0.026), 0.25)
	end
end)

-- bursts ------------------------------------------------------------------------------
local function burst(seed, n, w0, w1, l0, up)
	return function(p, t)
		local r = rng(seed)
		for _ = 1, n do
			local y = if up then r(0.02, 1) else r(-1, 1)
			local a = r(0, pi * 2)
			local q = math.sqrt(1 - y * y)
			local d = V(cos(a) * q, y, sin(a) * q)
			needle(p, t, d * r(0.02, 0.2), d * r(l0, 1), r(w0, w1), r(0.15, 0.45))
		end
	end
end
def("vBurst", burst(8, 54, 0.012, 0.045, 0.45, false))
def("vBurstFine", burst(19, 70, 0.004, 0.014, 0.4, false))
def("vRays", burst(44, 42, 0.006, 0.03, 0.55, true))
def("vStar", function(p, t) -- lens star in the XY plane
	for i = 0, 7 do
		local a = i * pi / 4
		local l = if i % 2 == 0 then (if i % 4 == 0 then 1 else 0.82) else 0.3
		local d = V(sin(a), cos(a), 0)
		needle(p, t, d * -0.03, d * l, if i % 2 == 0 then 0.045 else 0.03, 0.06, V(0, 0, 1))
	end
end)
def("vCrown", function(p, t) -- ground wave: curling tongues thrown outward
	local r = rng(63)
	for i = 1, 46 do
		local a = i / 46 * pi * 2 + r(-0.06, 0.06)
		local o, s = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
		local h, lean, w, tw = r(0.16, 0.5), r(0.1, 0.36), r(0.02, 0.055), r(-0.1, 0.22)
		local path = {}
		for j = 0, 7 do
			local k = j / 7
			local tp = math.max(0.02, (1 - k) ^ 0.8 * (0.35 + 0.65 * math.min(1, k * 4)))
			table.insert(path, { p = o * (0.72 + lean * k ^ 1.6) + V(0, h * k, 0) + s * tw * k * k, a = s * w * tp, b = o * w * 0.5 * tp })
		end
		ribbon(p, t, path)
	end
end)

-- vertical ---------------------------------------------------------------------------------
def("vHelix", function(p, t)
	local r = rng(37)
	for i = 0, 4 do
		local path, a0, turns, w = {}, i / 5 * pi * 2, r(1.1, 1.9), r(0.02, 0.055)
		for j = 0, 46 do
			local k = j / 46
			local a = a0 + turns * pi * 2 * k
			local o = V(cos(a), 0, sin(a))
			local tp = math.max(0.02, sin(pi * k))
			table.insert(path, { p = o * (0.5 - 0.08 * k) + V(0, k, 0), a = V(0, w * tp * 0.7, 0), b = o * w * 0.5 * tp })
		end
		ribbon(p, t, path)
	end
end)
local function bolt(seed)
	return function(p, t)
		local r = rng(seed)
		local function run(from, to, w, n, jit, branch)
			local path = {}
			for j = 0, n do
				local k = j / n
				local q = from:Lerp(to, k)
				if j > 0 and j < n then
					q += V(r(-jit, jit), r(-jit, jit) * 0.4, r(-jit, jit))
				end
				local tp = math.max(0.03, (1 - k) ^ 0.6)
				table.insert(path, { p = q, a = V(w * tp, 0, 0), b = V(0, 0, w * tp) })
				if branch and j > 1 and j < n - 1 and r(0, 1) < 0.55 then
					run(q, q + V(r(-0.3, 0.3), r(-0.3, -0.1), r(-0.3, 0.3)), w * 0.5, 5, jit * 0.5, false)
				end
			end
			ribbon(p, t, path)
		end
		run(V(0, 1, 0), V(0, 0, 0), 0.02, 13, 0.075, true)
	end
end
def("vBolt1", bolt(101))
def("vBolt2", bolt(733))
def("vBolt3", bolt(1291))

-- ground --------------------------------------------------------------------------------------
def("vCrack", function(p, t)
	local r = rng(55)
	for i = 1, 11 do
		local a = i / 11 * pi * 2 + r(-0.2, 0.2)
		local L, w = r(0.55, 1), r(0.018, 0.045)
		local path, q, an = {}, V(0, 0, 0), a
		local n = 8
		for j = 0, n do
			local k = j / n
			local s = V(-sin(an), 0, cos(an))
			local tp = math.max(0.02, (1 - k) ^ 0.7)
			table.insert(path, { p = q, a = s * w * tp, b = V(0, 0.006, 0) })
			if j == 3 or j == 5 then
				local b, bl = an + r(0.5, 1.1) * (if j == 3 then 1 else -1), r(0.12, 0.3)
				needle(p, t, q, q + V(cos(b), 0, sin(b)) * bl, w * 0.45, 0.05)
			end
			an = a + r(-0.45, 0.45)
			q += V(cos(an), 0, sin(an)) * L / n
		end
		ribbon(p, t, path)
	end
end)

local function ring(p, t, r, w, th, a0, a1, y)
	local n = math.max(8, math.floor(56 * math.abs(a1 - a0) / (pi * 2)))
	local path = {}
	for j = 0, n do
		local a = a0 + (a1 - a0) * j / n
		local o = V(sin(a), 0, -cos(a))
		table.insert(path, { p = o * r + V(0, y or 0, 0), a = o * w, b = V(0, th, 0) })
	end
	ribbon(p, t, path)
end
local function line(p, t, a, b, w)
	local d = (b - a).Unit
	local s = d:Cross(V(0, 1, 0)).Unit * w
	ribbon(p, t, { { p = a, a = s, b = V(0, 0.004, 0) }, { p = b, a = s, b = V(0, 0.004, 0) } })
end
def("vRune1", function(p, t) -- magic circle, outer band
	local r = rng(404)
	ring(p, t, 1, 0.012, 0.004, 0, pi * 2)
	ring(p, t, 0.84, 0.007, 0.004, 0, pi * 2)
	ring(p, t, 0.8, 0.004, 0.004, 0, pi * 2)
	for i = 0, 23 do -- invented glyphs between the bands
		local a = i / 24 * pi * 2
		local o, s = V(sin(a), 0, -cos(a)), V(cos(a), 0, sin(a))
		local c = o * 0.92
		local k = math.floor(r(0, 3.99))
		if k == 0 then
			line(p, t, c - o * 0.045, c + o * 0.045, 0.006)
			line(p, t, c - s * 0.03, c + s * 0.03, 0.006)
		elseif k == 1 then
			line(p, t, c - o * 0.045 - s * 0.025, c + o * 0.045, 0.006)
			line(p, t, c - o * 0.045 + s * 0.025, c + o * 0.045, 0.006)
		elseif k == 2 then
			line(p, t, c - o * 0.04 - s * 0.022, c + o * 0.04 - s * 0.022, 0.006)
			line(p, t, c - o * 0.04 + s * 0.022, c + o * 0.04 + s * 0.022, 0.006)
			line(p, t, c - s * 0.022, c + s * 0.022, 0.006)
		else
			line(p, t, c - s * 0.035, c + o * 0.04, 0.006)
			line(p, t, c + s * 0.035, c + o * 0.04, 0.006)
			line(p, t, c - s * 0.035, c - o * 0.04, 0.006)
			line(p, t, c + s * 0.035, c - o * 0.04, 0.006)
		end
	end
end)
def("vRune2", function(p, t) -- inner star
	ring(p, t, 1, 0.014, 0.005, 0, pi * 2)
	ring(p, t, 0.5, 0.012, 0.005, 0, pi * 2)
	for tri = 0, 1 do
		for i = 0, 2 do
			local a, b = (i / 3 + tri / 6) * pi * 2, ((i + 1) / 3 + tri / 6) * pi * 2
			line(p, t, V(sin(a), 0, -cos(a)), V(sin(b), 0, -cos(b)), 0.009)
		end
	end
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		local c = V(sin(a), 0, -cos(a))
		for j = 0, 9 do
			local q0, q1 = j / 10 * pi * 2, (j + 1) / 10 * pi * 2
			line(p, t, c + V(cos(q0), 0, sin(q0)) * 0.1, c + V(cos(q1), 0, sin(q1)) * 0.1, 0.008)
		end
	end
end)

-- flame blade (grows along +Y, curls to +X), with trailing barbs ---------------------------------
local function blade(p, t, o, ang, len, w, curl, seed, core)
	local r = rng(seed)
	local dir, sideV = V(sin(ang), cos(ang), 0), V(cos(ang), -sin(ang), 0)
	local path = {}
	local function at(k)
		return o + dir * len * k + sideV * curl * k * k
	end
	local cw = if core then w * 0.2 else w
	for j = 0, 18 do
		local k = j / 18
		local tp = math.max(0.01, (sin(pi * k ^ 0.7)) ^ 0.9)
		table.insert(path, { p = at(k) + V(0, 0, 0.1 * k * k), a = sideV * cw * tp, b = V(0, 0, (if core then w * 1.3 else w * 0.4) * tp) })
	end
	ribbon(p, t, path)
	-- filaments peeling off both edges like burning feathers
	for j = 1, 26 do
		local k = 0.12 + j * 0.031
		local q = at(k)
		local s = if j % 3 == 0 then -1 else 1
		local d = (dir * r(0.7, 1.3) + sideV * s * r(0.35, 0.95)).Unit
		local l = len * r(0.1, 0.25) * (1.15 - k * 0.5)
		needle(p, t, q, q + d * l, w * (if core then r(0.05, 0.1) else r(0.16, 0.34)), 0.18, V(0, 0, 1))
	end
end
local function fan(side, core)
	return function(p, t)
		local lens, angs = { 0.74, 0.94, 1, 0.92, 0.76, 0.56 }, { 0.12, 0.42, 0.74, 1.06, 1.38, 1.72 }
		for i = 1, 6 do
			local q, z = {}, {}
			blade(q, z, V(0.02, 0, 0), angs[i], lens[i], 0.022, 0.14 + i * 0.03, 900 + i * 37, core)
			local base = #p
			for _, v in q do
				table.insert(p, V(v.X * side, v.Y, v.Z + i * 0.015 - (if core then 0.03 else 0)))
			end
			for _, f in z do
				table.insert(t, if side > 0 then { f[1] + base, f[2] + base, f[3] + base } else { f[1] + base, f[3] + base, f[2] + base })
			end
		end
	end
end
def("vFanR", fan(1, false))
def("vFanL", fan(-1, false))
def("vFanCoreR", fan(1, true))
def("vFanCoreL", fan(-1, true))

-- black hole disc ------------------------------------------------------------------------------------
def("vDisc", function(p, t)
	local r = rng(612)
	for _ = 1, 62 do
		local k = r(0, 1)
		local rad = 0.42 + 0.58 * k ^ 1.4
		local a = r(0, pi * 2)
		crescent(p, t, rad, rad + r(-0.02, 0.05), a, a + r(1.6, 5.4), r(0.002, 0.013) * (1.4 - k * 0.7), 0.003, r(-0.012, 0.012), 0, 40, 0.8)
	end
end)
def("vHalo", function(p, t) -- light bent around the hole
	ring(p, t, 1, 0.03, 0.02, 0, pi * 2)
	ring(p, t, 1.12, 0.009, 0.01, 0, pi * 2)
end)

return true
