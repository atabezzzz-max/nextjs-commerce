-- RIFTBORN – fighters, bosses and enemies. Pure data: server reads hits, client reads anim + fx.
-- Times are seconds from the start of the move. Distances are studs.
-- hit = { t, off = distance in front, r = radius, dmg, kb, up, stun, brk = breaks guard }
-- fx  = { t, kind, {params} }  (see client/Fx.luau for the kinds)
local C3 = Color3.fromRGB
local F = {}

local function m1(anim, t, dmg, lock, fx, o)
	o = o or {}
	return {
		anim = anim, lock = lock,
		lunge = { t = math.max(0, t - 0.08), speed = o.lunge or 34, dur = 0.1 },
		hits = { { t = t, off = o.off or 4, r = o.r or 4.5, dmg = dmg, kb = o.kb or 8, up = o.up or 0, stun = o.stun or 0.5 } },
		fx = { { t, fx[1], fx[2] or {} } },
	}
end

----------------------------------------------------------------------
-- PLAYABLE FIGHTERS
----------------------------------------------------------------------
F.Order = { "Kairo", "Yuna", "Volt", "Brom", "Nyx", "Seren", "Raze", "Astra" }
F.List = {
	Kairo = {
		gait = "march", flourish = "fKnuckles",
		name = "KAIRO", title = "The Ember Fist", style = "Boxing", element = "Fire", stance = "boxer", price = 0,
		hp = 1000, speed = 20, color = C3(255, 110, 30), color2 = C3(255, 215, 90), difficulty = 1,
		look = { suit = C3(30, 30, 34), armor = C3(52, 50, 52), trim = C3(82, 78, 78), glow = C3(255, 118, 30), head = "operator", bulk = 1.06, gear = { "pads", "gauntlets", "collar", "pack" }, cloth = C3(40, 36, 36) },
		combo = {
			m1("jabL", 0.14, 40, 0.28, { "punch", { side = -1 } }), m1("crossR", 0.15, 44, 0.3, { "punch", { side = 1 } }),
			m1("hookL", 0.16, 48, 0.32, { "punch", { side = -1, big = true } }), m1("uppercut", 0.22, 70, 0.62, { "pillar", { size = 5, off = 4 } }, { kb = 34, up = 42, stun = 0.9 }),
		},
		skills = {
			{ name = "Flame Barrage", anim = "barrage", lock = 1.05, cd = 8, lunge = { t = 0.02, speed = 16, dur = 0.8 },
				hits = { { t = 0.12, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.24, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.36, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.48, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.6, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.72, off = 4, r = 5, dmg = 18, kb = 4, stun = 0.4 }, { t = 0.92, off = 5, r = 6, dmg = 55, kb = 60, up = 22, stun = 0.9 } },
				fx = { { 0.1, "cuts", { n = 14, r = 2.6, off = 5, dur = 0.7, kind = "punch" } }, { 0.92, "burst", { size = 9, off = 6 } }, { 0.92, "ring", { size = 16, off = 4, vertical = true } }, { 0.92, "shake", { p = 0.7 } } } },
			{ name = "Rocket Dive", anim = "dashStrike", lock = 0.65, cd = 9, lunge = { t = 0.12, speed = 105, dur = 0.24 }, iframes = { t = 0.1, dur = 0.25 },
				hits = { { t = 0.22, off = 3, r = 6, dmg = 60, kb = 20, up = 20, stun = 0.8 }, { t = 0.38, off = 4, r = 7, dmg = 60, kb = 45, up = 30, stun = 0.9 } },
				fx = { { 0.1, "after", { n = 5, dur = 0.28 } }, { 0.12, "flame", { dur = 0.3 } }, { 0.38, "burst", { size = 10, off = 5 } }, { 0.38, "crack", { r = 8, off = 4 } } } },
			{ name = "Volcano Slam", anim = "slam", lock = 0.85, cd = 13,
				hits = { { t = 0.3, off = 0, r = 13, dmg = 115, kb = 40, up = 48, stun = 1.1, brk = true } },
				fx = { { 0.3, "crack", { r = 13, off = 0 } }, { 0.3, "ring", { size = 30, off = 0 } }, { 0.3, "pillars", { n = 8, r = 9, size = 4 } }, { 0.3, "shake", { p = 1 } } } },
		},
		ult = { name = "SOLAR EXTINCTION", anim = "charge", anim2 = { t = 1.15, "crossR", 0.6 }, lock = 2.6, lunge = { t = 1.15, speed = 120, dur = 0.2 },
			hits = { { t = 1.35, off = 6, r = 9, dmg = 90, kb = 0, up = 0, stun = 1.4, brk = true }, { t = 1.9, off = 9, r = 18, dmg = 240, kb = 85, up = 55, stun = 1.5, brk = true } },
			fx = { { 0, "aura", { dur = 2.4, size = 7 } }, { 0.2, "vortex", { r = 12, off = 0, dur = 0.9 } }, { 1.15, "after", { n = 6, dur = 0.25 } }, { 1.35, "flash", {} }, { 1.35, "ring", { size = 22, off = 6, vertical = true } }, { 1.4, "sun", { r = 10, off = 11, y = 9, dur = 0.5 } }, { 1.9, "nova", { r = 22, off = 9 } }, { 1.9, "crack", { r = 20, off = 9 } }, { 1.9, "shake", { p = 2 } } } },
	},

	Yuna = {
		gait = "ninja", flourish = "fBlade",
		name = "YUNA", title = "Blade of First Snow", style = "Katana", element = "Ice", stance = "blade", price = 0,
		hp = 920, speed = 22, color = C3(110, 215, 255), color2 = C3(235, 250, 255), difficulty = 2,
		look = { suit = C3(22, 26, 38), armor = C3(40, 50, 70), trim = C3(120, 138, 168), glow = C3(120, 220, 255), head = "ghost", skin = C3(206, 180, 168), hair = C3(206, 218, 232), slim = true, bulk = 0.92, weapon = "katana", gear = { "pads", "coat", "ponytail", "collar", "legplates" }, cloth = C3(26, 32, 50) },
		combo = {
			m1("slashR", 0.15, 40, 0.3, { "slash", { roll = 10, size = 6.5, dir = 1 } }), m1("slashL", 0.15, 42, 0.3, { "slash", { roll = -14, size = 6.5, dir = -1 } }),
			m1("slashUp", 0.17, 46, 0.34, { "slash", { roll = 78, size = 7, dir = 1 } }), m1("spinSlash", 0.26, 66, 0.6, { "slash", { roll = 0, size = 8.5, dir = 1, full = true } }, { kb = 48, up = 16, r = 6.5, off = 3, stun = 0.9 }),
		},
		skills = {
			{ name = "Frost Fang", anim = "slashDown", lock = 0.62, cd = 7,
				hits = { { t = 0.24, off = 7, r = 6, dmg = 45, kb = 5, up = 14, stun = 0.8 }, { t = 0.34, off = 16, r = 6, dmg = 45, kb = 5, up = 14, stun = 0.8 }, { t = 0.44, off = 25, r = 7, dmg = 45, kb = 15, up = 26, stun = 0.9 } },
				fx = { { 0.2, "slash", { roll = 88, size = 9, dir = -1 } }, { 0.22, "spikes", { n = 9, len = 28, size = 5 } } } },
			{ name = "Winter's Draw", anim = "sheathe", lock = 0.95, cd = 11, lunge = { t = 0.42, speed = 190, dur = 0.14 }, iframes = { t = 0.35, dur = 0.3 },
				hits = { { t = 0.46, off = -4, r = 8, dmg = 60, kb = 0, stun = 0.8 }, { t = 0.5, off = -14, r = 8, dmg = 60, kb = 0, stun = 0.8 }, { t = 0.72, off = -10, r = 12, dmg = 60, kb = 12, up = 28, stun = 0.8 } },
				fx = { { 0.1, "gather", { r = 6, dur = 0.3 } }, { 0.42, "after", { n = 6, dur = 0.16 } }, { 0.44, "line", { len = 28 } }, { 0.72, "cuts", { n = 10, r = 7, off = -10, dur = 0.16 } }, { 0.72, "shake", { p = 0.6 } } } },
			{ name = "Glacier Bloom", anim = "castUp", lock = 0.8, cd = 14,
				hits = { { t = 0.32, off = 0, r = 14, dmg = 95, kb = 6, up = 6, stun = 1.7 } },
				fx = { { 0.3, "spikering", { r = 11, n = 14, size = 7 } }, { 0.3, "ring", { size = 30, off = 0 } }, { 0.32, "dome", { r = 14, off = 0, dur = 0.7 } } } },
		},
		ult = { name = "THOUSAND WINTERS", anim = "sheathe", anim2 = { t = 1.0, "sheathe", 1.2 }, lock = 2.9, lunge = { t = 1.4, speed = 210, dur = 0.16 },
			hits = { { t = 1.45, off = -8, r = 14, dmg = 60, kb = 0, stun = 1.6, brk = true }, { t = 2.35, off = -14, r = 20, dmg = 270, kb = 50, up = 50, stun = 1.5, brk = true } },
			fx = { { 0, "aura", { dur = 1.4, size = 6 } }, { 0.1, "gather", { r = 14, dur = 1.1 } }, { 1.38, "flash", { dark = true } }, { 1.4, "line", { len = 44 } }, { 1.5, "cuts", { n = 34, r = 13, off = -14, dur = 0.8 } }, { 2.35, "flash", {} }, { 2.35, "spikering", { r = 14, n = 20, size = 12, off = -14 } }, { 2.35, "nova", { r = 22, off = -14 } }, { 2.35, "shake", { p = 1.8 } } } },
	},

	Volt = {
		gait = "sprint", flourish = "fHop",
		name = "VOLT", title = "The Storm Runner", style = "Kickboxing", element = "Lightning", stance = "kicker", price = 2500,
		hp = 880, speed = 25, color = C3(255, 232, 60), color2 = C3(120, 190, 255), difficulty = 2,
		look = { suit = C3(24, 24, 30), armor = C3(36, 36, 44), trim = C3(96, 92, 70), glow = C3(255, 226, 40), head = "racer", slim = true, bulk = 0.95, gear = { "pads", "legplates", "shortcape" }, cloth = C3(28, 28, 34) },
		combo = {
			m1("kickFront", 0.14, 38, 0.28, { "punch", { side = 1, y = 0.5 } }, { r = 5, off = 5 }), m1("kickRound", 0.17, 42, 0.32, { "slash", { roll = 6, size = 6, dir = 1 } }, { r = 5.5 }),
			m1("kickSpin", 0.2, 46, 0.38, { "slash", { roll = -10, size = 7, dir = -1, full = true } }, { r = 6 }), m1("flipKick", 0.23, 66, 0.72, { "slash", { roll = 90, size = 8, dir = 1 } }, { kb = 20, up = 56, stun = 1 }),
		},
		skills = {
			{ name = "Thunder Step", anim = "dashStrike", lock = 0.5, cd = 6, blink = { t = 0.12, dist = 26 }, iframes = { t = 0.05, dur = 0.25 },
				hits = { { t = 0.16, off = -10, r = 8, dmg = 40, kb = 4, stun = 0.7 }, { t = 0.22, off = 2, r = 8, dmg = 60, kb = 26, up = 20, stun = 0.8 } },
				fx = { { 0.1, "line", { len = 28, zig = true } }, { 0.2, "bolts", { n = 4, r = 6, off = 0 } } } },
			{ name = "Lightning Legs", anim = "kickBarrage", lock = 1.05, cd = 9, lunge = { t = 0.02, speed = 18, dur = 0.8 },
				hits = { { t = 0.12, off = 5, r = 5.5, dmg = 17, kb = 5, stun = 0.4 }, { t = 0.26, off = 5, r = 5.5, dmg = 17, kb = 5, stun = 0.4 }, { t = 0.4, off = 5, r = 5.5, dmg = 17, kb = 5, stun = 0.4 }, { t = 0.54, off = 5, r = 5.5, dmg = 17, kb = 5, stun = 0.4 }, { t = 0.68, off = 5, r = 5.5, dmg = 17, kb = 5, stun = 0.4 }, { t = 0.9, off = 6, r = 7, dmg = 60, kb = 70, up = 18, stun = 0.9 } },
				fx = { { 0.1, "cuts", { n = 14, r = 2.8, off = 6, dur = 0.7, kind = "punch" } }, { 0.9, "slash", { roll = 8, size = 9, dir = 1 } }, { 0.9, "bolts", { n = 3, r = 3, off = 7 } } } },
			{ name = "Skyfall Axe", anim = "axeKick", lock = 0.75, cd = 12, lunge = { t = 0.05, speed = 48, dur = 0.18 },
				hits = { { t = 0.26, off = 5, r = 10, dmg = 125, kb = 30, up = 44, stun = 1.1, brk = true } },
				fx = { { 0.26, "bolts", { n = 7, r = 9, off = 5 } }, { 0.26, "crack", { r = 11, off = 5 } }, { 0.26, "shake", { p = 0.9 } } } },
		},
		ult = { name = "HEAVEN'S VOLTAGE", anim = "charge", anim2 = { t = 1.1, "kickBarrage", 1.0 }, lock = 2.7, blink = { t = 1.1, dist = 14 },
			hits = { { t = 1.2, off = 4, r = 12, dmg = 45, kb = 0, stun = 0.9, brk = true }, { t = 1.45, off = 4, r = 12, dmg = 45, kb = 0, stun = 0.9, brk = true }, { t = 1.7, off = 4, r = 12, dmg = 45, kb = 0, stun = 0.9, brk = true }, { t = 2.1, off = 5, r = 18, dmg = 190, kb = 70, up = 60, stun = 1.5, brk = true } },
			fx = { { 0, "aura", { dur = 2.4, size = 7 } }, { 0.3, "bolts", { n = 8, r = 9, off = 0 } }, { 1.1, "flash", {} }, { 1.1, "after", { n = 10, dur = 0.9 } }, { 1.15, "rain", { n = 16, r = 14, off = 4, dur = 0.9, kind = "bolt" } }, { 2.1, "bolts", { n = 14, r = 14, off = 5 } }, { 2.1, "nova", { r = 20, off = 5 } }, { 2.1, "shake", { p = 2 } } } },
	},

	Brom = {
		gait = "stomp", flourish = "fKnuckles",
		name = "BROM", title = "The Living Mountain", style = "Grappler", element = "Earth", stance = "brute", price = 6000,
		hp = 1300, speed = 17, color = C3(120, 220, 90), color2 = C3(210, 170, 110), difficulty = 1, scale = 1.18,
		look = { suit = C3(34, 38, 32), armor = C3(58, 66, 54), trim = C3(92, 98, 84), glow = C3(140, 255, 80), head = "juggernaut", bulk = 1.3, gear = { "bigpads", "hugecollar", "gauntlets", "legplates", "pack" } },
		combo = {
			m1("hookL", 0.17, 52, 0.38, { "punch", { side = -1, big = true } }), m1("crossR", 0.17, 54, 0.4, { "punch", { side = 1, big = true } }),
			m1("stomp", 0.28, 58, 0.55, { "crack", { r = 7, off = 3 } }, { r = 7, up = 10 }), m1("slam", 0.31, 90, 0.8, { "crack", { r = 9, off = 4 } }, { kb = 50, up = 30, r = 8, stun = 1 }),
		},
		skills = {
			{ name = "Quake Line", anim = "stomp", lock = 0.72, cd = 8,
				hits = { { t = 0.28, off = 7, r = 6, dmg = 45, kb = 5, up = 20, stun = 0.8 }, { t = 0.4, off = 16, r = 7, dmg = 45, kb = 5, up = 24, stun = 0.8 }, { t = 0.52, off = 26, r = 8, dmg = 50, kb = 15, up = 34, stun = 0.9 } },
				fx = { { 0.27, "spikes", { n = 8, len = 30, size = 6 } }, { 0.27, "shake", { p = 0.8 } } } },
			{ name = "Boulder Toss", anim = "castPush", lock = 0.65, cd = 8,
				proj = { t = 0.22, speed = 85, life = 1.1, r = 5, dmg = 110, kb = 55, up = 22, stun = 1, kind = "rock", size = 5 },
				fx = { { 0.02, "gather", { r = 7, dur = 0.2 } } } },
			{ name = "Titan Charge", anim = "dashStrike", lock = 0.85, cd = 12, lunge = { t = 0.12, speed = 85, dur = 0.42 }, armor = 0.6,
				hits = { { t = 0.2, off = 3, r = 7, dmg = 40, kb = 60, stun = 0.7 }, { t = 0.34, off = 3, r = 7, dmg = 40, kb = 60, stun = 0.7 }, { t = 0.55, off = 5, r = 9, dmg = 75, kb = 75, up = 34, stun = 1, brk = true } },
				fx = { { 0.12, "after", { n = 5, dur = 0.4 } }, { 0.55, "crack", { r = 12, off = 5 } }, { 0.55, "ring", { size = 22, off = 5 } }, { 0.55, "shake", { p = 1 } } } },
		},
		ult = { name = "WORLDBREAKER", anim = "roar", anim2 = { t = 1.1, "slam", 0.9 }, lock = 2.7,
			hits = { { t = 1.45, off = 0, r = 26, dmg = 160, kb = 0, up = 66, stun = 1.6, brk = true }, { t = 2.05, off = 0, r = 26, dmg = 190, kb = 55, up = 30, stun = 1.4, brk = true } },
			fx = { { 0, "aura", { dur = 2.4, size = 9 } }, { 0.5, "ring", { size = 40, off = 0 } }, { 1.42, "flash", {} }, { 1.42, "crack", { r = 26, off = 0 } }, { 1.45, "spikering", { r = 12, n = 14, size = 11 } }, { 1.6, "spikering", { r = 21, n = 22, size = 14 } }, { 2.05, "rain", { n = 14, r = 22, off = 0, dur = 0.3, kind = "rock" } }, { 2.05, "nova", { r = 26, off = 0 } }, { 1.42, "shake", { p = 2.2 } } } },
	},

	Nyx = {
		gait = "ninja", flourish = "fTwirl",
		name = "NYX", title = "Whisper of the Void", style = "Twin Daggers", element = "Shadow", stance = "dagger", price = 12000,
		hp = 840, speed = 25, color = C3(170, 70, 255), color2 = C3(255, 90, 200), difficulty = 3,
		look = { suit = C3(20, 17, 28), armor = C3(38, 32, 52), trim = C3(82, 66, 112), glow = C3(178, 72, 255), head = "stalker", slim = true, bulk = 0.94, weapon = "daggers", gear = { "cape", "legplates" }, cloth = C3(30, 22, 44) },
		combo = {
			m1("slashR", 0.13, 34, 0.24, { "slash", { roll = 24, size = 5, dir = 1 } }), m1("stabL", 0.12, 34, 0.24, { "punch", { side = -1 } }),
			m1("slashL", 0.13, 38, 0.26, { "slash", { roll = -24, size = 5.5, dir = -1 } }), m1("twinSlash", 0.17, 62, 0.46, { "cross", { size = 7 } }, { kb = 42, up = 18, stun = 0.9 }),
		},
		skills = {
			{ name = "Shadow Swap", anim = "twinSlash", lock = 0.5, cd = 7, behind = { t = 0.1, range = 34 }, iframes = { t = 0, dur = 0.25 },
				hits = { { t = 0.2, off = 4, r = 7, dmg = 95, kb = 22, up = 10, stun = 0.9, brk = true } },
				fx = { { 0, "smoke", { size = 6 } }, { 0.12, "smoke", { size = 6 } }, { 0.18, "cross", { size = 8 } } } },
			{ name = "Phantom Knives", anim = "castPush", lock = 0.6, cd = 7,
				proj = { t = 0.2, speed = 120, life = 0.7, r = 3.5, dmg = 34, kb = 12, stun = 0.6, kind = "knife", size = 2.4, n = 5, spread = 9 },
				fx = { { 0.18, "slash", { roll = 0, size = 5, dir = 1 } } } },
			{ name = "Night Dance", anim = "spinSlash", lock = 0.9, cd = 12, lunge = { t = 0.08, speed = 42, dur = 0.6 }, iframes = { t = 0.1, dur = 0.4 },
				hits = { { t = 0.16, off = 0, r = 8, dmg = 30, kb = 3, stun = 0.5 }, { t = 0.3, off = 0, r = 8, dmg = 30, kb = 3, stun = 0.5 }, { t = 0.44, off = 0, r = 8, dmg = 30, kb = 3, stun = 0.5 }, { t = 0.62, off = 0, r = 9, dmg = 55, kb = 40, up = 30, stun = 0.9 } },
				fx = { { 0.08, "after", { n = 7, dur = 0.55 } }, { 0.12, "cuts", { n = 16, r = 6, off = 0, dur = 0.5 } }, { 0.62, "slash", { roll = 0, size = 10, dir = 1, full = true } } } },
		},
		ult = { name = "ECLIPSE EXECUTION", anim = "charge", anim2 = { t = 1.1, "twinSlash", 0.5 }, lock = 2.8, behind = { t = 1.1, range = 60 },
			hits = { { t = 1.2, off = 3, r = 12, dmg = 60, kb = 0, stun = 1.7, brk = true }, { t = 2.2, off = 3, r = 16, dmg = 280, kb = 60, up = 45, stun = 1.5, brk = true } },
			fx = { { 0, "aura", { dur = 1.2, size = 6 } }, { 0.1, "dome", { r = 26, off = 0, dur = 2.3 } }, { 1.08, "flash", { dark = true } }, { 1.1, "smoke", { size = 9 } }, { 1.2, "after", { n = 9, dur = 0.8 } }, { 1.25, "cuts", { n = 40, r = 10, off = 3, dur = 0.8 } }, { 2.2, "flash", {} }, { 2.2, "cross", { size = 20 } }, { 2.2, "nova", { r = 18, off = 3 } }, { 2.2, "shake", { p = 1.8 } } } },
	},

	Seren = {
		gait = "march", flourish = "fBlade",
		name = "SEREN", title = "Lance of Dawn", style = "Spear", element = "Light", stance = "spear", price = 15000, pass = "Seren",
		hp = 960, speed = 21, color = C3(255, 220, 110), color2 = C3(255, 255, 240), difficulty = 2,
		look = { suit = C3(38, 36, 36), armor = C3(196, 186, 164), trim = C3(188, 142, 52), glow = C3(255, 208, 96), head = "seraph", bulk = 1.0, weapon = "spear", gear = { "bigpads", "legplates", "coat", "wings" }, cloth = C3(58, 52, 48) },
		combo = {
			m1("thrust", 0.16, 42, 0.32, { "stab", { len = 9 } }, { off = 6, r = 4.5 }), m1("slashL", 0.16, 44, 0.32, { "slash", { roll = -8, size = 8, dir = -1 } }, { r = 6 }),
			m1("slashUp", 0.18, 46, 0.36, { "slash", { roll = 80, size = 8, dir = 1 } }, { r = 5.5 }), m1("spinSlash", 0.28, 68, 0.62, { "slash", { roll = 0, size = 10, dir = 1, full = true } }, { kb = 50, up = 18, r = 8, off = 2, stun = 0.9 }),
		},
		skills = {
			{ name = "Comet Lance", anim = "thrust", lock = 0.6, cd = 7, lunge = { t = 0.1, speed = 130, dur = 0.18 },
				hits = { { t = 0.16, off = 4, r = 6, dmg = 50, kb = 30, stun = 0.8 }, { t = 0.26, off = 6, r = 7, dmg = 60, kb = 50, up = 16, stun = 0.9 } },
				fx = { { 0.1, "after", { n = 5, dur = 0.2 } }, { 0.14, "stab", { len = 20 } }, { 0.26, "ring", { size = 14, off = 8, vertical = true } } } },
			{ name = "Judgement Rain", anim = "castUp", lock = 0.8, cd = 12,
				hits = { { t = 0.5, off = 16, r = 11, dmg = 35, kb = 3, stun = 0.5 }, { t = 0.7, off = 16, r = 11, dmg = 35, kb = 3, stun = 0.5 }, { t = 0.9, off = 16, r = 11, dmg = 35, kb = 3, stun = 0.5 }, { t = 1.1, off = 16, r = 12, dmg = 50, kb = 20, up = 30, stun = 0.9 } },
				fx = { { 0.3, "tele", { r = 11, off = 16, dur = 0.8 } }, { 0.4, "rain", { n = 20, r = 10, off = 16, dur = 0.75, kind = "spear" } } } },
			{ name = "Halo Guard", anim = "castUp", lock = 0.7, cd = 15, heal = 110, iframes = { t = 0, dur = 0.7 },
				hits = { { t = 0.32, off = 0, r = 11, dmg = 60, kb = 65, up = 20, stun = 0.8 } },
				fx = { { 0.05, "dome", { r = 9, off = 0, dur = 0.8 } }, { 0.32, "ring", { size = 24, off = 0 } }, { 0.32, "pillar", { size = 8, off = 0 } } } },
		},
		ult = { name = "SPEAR OF THE FIRST DAWN", anim = "castUp", anim2 = { t = 1.2, "castPush", 0.7 }, lock = 2.8, float = 1.4,
			hits = { { t = 1.7, off = 16, r = 20, dmg = 260, kb = 40, up = 60, stun = 1.5, brk = true }, { t = 2.15, off = 16, r = 20, dmg = 90, kb = 30, up = 20, stun = 1, brk = true } },
			fx = { { 0, "aura", { dur = 1.8, size = 8 } }, { 0.2, "gather", { r = 16, dur = 1 } }, { 0.8, "tele", { r = 20, off = 16, dur = 0.9 } }, { 1.35, "meteor", { off = 16, size = 6, dur = 0.35, kind = "spear" } }, { 1.7, "flash", {} }, { 1.7, "pillar", { size = 34, off = 16 } }, { 1.7, "nova", { r = 24, off = 16 } }, { 1.7, "crack", { r = 20, off = 16 } }, { 1.7, "shake", { p = 2.2 } } } },
	},

	Raze = {
		gait = "drag", flourish = "fShoulder",
		name = "RAZE", title = "The Crimson Knight", style = "Greatsword", element = "Blood", stance = "heavy", price = 18000, pass = "Raze",
		hp = 1150, speed = 18, color = C3(255, 40, 60), color2 = C3(120, 0, 20), difficulty = 2, scale = 1.08,
		look = { suit = C3(26, 22, 24), armor = C3(44, 38, 42), trim = C3(86, 74, 78), glow = C3(255, 34, 48), head = "skull", bulk = 1.16, weapon = "greatsword", gear = { "bigpads", "spikes", "cape", "legplates" }, cloth = C3(74, 14, 22) },
		combo = {
			m1("heavyR", 0.26, 58, 0.44, { "slash", { roll = 8, size = 9, dir = 1 } }, { r = 7, off = 5 }), m1("heavyL", 0.26, 60, 0.44, { "slash", { roll = -8, size = 9, dir = -1 } }, { r = 7, off = 5 }),
			m1("overhead", 0.33, 96, 0.8, { "slash", { roll = 90, size = 11, dir = -1 } }, { kb = 40, up = 34, r = 7.5, off = 6, stun = 1 }),
		},
		skills = {
			{ name = "Blood Crescent", anim = "heavyR", lock = 0.68, cd = 7,
				proj = { t = 0.26, speed = 95, life = 0.65, r = 6.5, dmg = 100, kb = 28, up = 14, stun = 0.9, kind = "crescent", size = 9, pierce = true },
				fx = { { 0.24, "slash", { roll = 0, size = 11, dir = 1 } } } },
			{ name = "Iron Maiden", anim = "overhead", lock = 0.9, cd = 11, lunge = { t = 0.08, speed = 64, dur = 0.26 }, armor = 0.4, drain = 0.35,
				hits = { { t = 0.34, off = 6, r = 10, dmg = 135, kb = 30, up = 40, stun = 1.1, brk = true } },
				fx = { { 0.33, "slash", { roll = 90, size = 13, dir = -1 } }, { 0.34, "spikering", { r = 7, n = 10, size = 7, off = 6 } }, { 0.34, "crack", { r = 11, off = 6 } }, { 0.34, "shake", { p = 1 } } } },
			{ name = "Red Cyclone", anim = "spinSlash", animSpeed = 0.8, lock = 1.0, cd = 12, lunge = { t = 0.1, speed = 30, dur = 0.7 }, armor = 0.7, drain = 0.2,
				hits = { { t = 0.2, off = 0, r = 10, dmg = 36, kb = 4, stun = 0.5 }, { t = 0.38, off = 0, r = 10, dmg = 36, kb = 4, stun = 0.5 }, { t = 0.56, off = 0, r = 10, dmg = 36, kb = 4, stun = 0.5 }, { t = 0.72, off = 0, r = 11, dmg = 50, kb = 55, up = 24, stun = 0.9 } },
				fx = { { 0.18, "slash", { roll = 4, size = 11, dir = 1, full = true } }, { 0.36, "slash", { roll = -6, size = 11, dir = 1, full = true } }, { 0.54, "slash", { roll = 6, size = 12, dir = 1, full = true } }, { 0.7, "ring", { size = 26, off = 0 } } } },
		},
		ult = { name = "CRIMSON GUILLOTINE", anim = "charge", anim2 = { t = 1.1, "overhead", 1.1 }, lock = 2.7, lunge = { t = 1.1, speed = 90, dur = 0.26 }, drain = 0.4,
			hits = { { t = 1.45, off = 10, r = 17, dmg = 230, kb = 0, up = 40, stun = 1.5, brk = true }, { t = 1.95, off = 14, r = 20, dmg = 130, kb = 65, up = 45, stun = 1.4, brk = true } },
			fx = { { 0, "aura", { dur = 2.4, size = 8 } }, { 0.2, "vortex", { r = 13, off = 0, dur = 0.8 } }, { 1.4, "flash", {} }, { 1.42, "slash", { roll = 90, size = 30, dir = -1 } }, { 1.45, "crack", { r = 20, off = 12 } }, { 1.5, "spikes", { n = 14, len = 38, size = 11 } }, { 1.95, "nova", { r = 20, off = 14 } }, { 1.45, "shake", { p = 2.2 } } } },
	},

	Astra = {
		gait = "march", flourish = "fOrbit",
		name = "ASTRA", title = "Keeper of Dead Stars", style = "Gravity Magic", element = "Cosmos", stance = "caster", price = 22000, pass = "Astra",
		hp = 860, speed = 21, color = C3(110, 120, 255), color2 = C3(255, 120, 240), difficulty = 3, floaty = true,
		look = { suit = C3(18, 20, 38), armor = C3(34, 36, 68), trim = C3(150, 134, 206), glow = C3(128, 138, 255), head = "oracle", slim = true, bulk = 0.96, weapon = "orbs", gear = { "novest", "pads", "coat", "cape", "core" }, cloth = C3(26, 26, 54) },
		combo = {
			m1("castPush", 0.2, 38, 0.32, { "burst", { size = 5, off = 7 } }, { off = 7, r = 5, lunge = 12 }), m1("castPushL", 0.17, 38, 0.32, { "burst", { size = 5, off = 7 } }, { off = 7, r = 5, lunge = 12 }),
			m1("doublePalm", 0.24, 46, 0.42, { "ring", { size = 11, off = 7, vertical = true } }, { off = 7, r = 6, lunge = 12 }), m1("castUp", 0.3, 66, 0.62, { "pillar", { size = 8, off = 7 } }, { kb = 20, up = 50, off = 7, r = 7, stun = 1, lunge = 6 }),
		},
		skills = {
			{ name = "Star Shards", anim = "castPush", lock = 0.55, cd = 6,
				proj = { t = 0.2, speed = 100, life = 0.9, r = 3.5, dmg = 45, kb = 12, stun = 0.6, kind = "star", size = 2.6, n = 3, spread = 10 },
				fx = { { 0.18, "burst", { size = 5, off = 4 } } } },
			{ name = "Event Horizon", anim = "castUp", lock = 0.75, cd = 13, pull = { t = 0.35, off = 16, r = 22, dur = 1.0, speed = 46 },
				hits = { { t = 0.6, off = 16, r = 10, dmg = 28, kb = 0, stun = 0.5 }, { t = 0.9, off = 16, r = 10, dmg = 28, kb = 0, stun = 0.5 }, { t = 1.4, off = 16, r = 14, dmg = 85, kb = 40, up = 40, stun = 1, brk = true } },
				fx = { { 0.3, "vortex", { r = 14, off = 16, dur = 1.1, hole = true } }, { 1.4, "nova", { r = 15, off = 16 } }, { 1.4, "shake", { p = 0.9 } } } },
			{ name = "Gravity Well", anim = "slam", lock = 0.8, cd = 12,
				hits = { { t = 0.3, off = 0, r = 15, dmg = 100, kb = 0, up = -60, stun = 1.5, brk = true } },
				fx = { { 0.28, "dome", { r = 15, off = 0, dur = 0.9 } }, { 0.3, "ring", { size = 32, off = 0 } }, { 0.3, "crack", { r = 14, off = 0 } } } },
		},
		ult = { name = "SUPERNOVA REQUIEM", anim = "castUp", anim2 = { t = 1.5, "doublePalm", 0.8 }, lock = 3.0, float = 1.8, pull = { t = 0.5, off = 14, r = 34, dur = 1.3, speed = 40 },
			hits = { { t = 1.2, off = 14, r = 14, dmg = 60, kb = 0, stun = 1.2, brk = true }, { t = 2.0, off = 14, r = 26, dmg = 290, kb = 90, up = 60, stun = 1.6, brk = true } },
			fx = { { 0, "aura", { dur = 2, size = 7 } }, { 0.3, "vortex", { r = 24, off = 14, dur = 1.6, hole = true } }, { 0.4, "sun", { r = 6, off = 14, y = 10, dur = 1.5 } }, { 2.0, "flash", {} }, { 2.0, "nova", { r = 34, off = 14 } }, { 2.05, "ring", { size = 70, off = 14 } }, { 2.0, "crack", { r = 24, off = 14 } }, { 2.0, "shake", { p = 2.6 } } } },
	},
}

----------------------------------------------------------------------
-- ENEMIES
----------------------------------------------------------------------
local function tele(t, off, r)
	return { 0, "tele", { r = r, off = off, dur = t } }
end
F.Enemies = {
	Husk = {
		gait = "march", flourish = "fKnuckles",
		name = "Rift Trooper", stance = "brute", hp = 230, speed = 13, power = 0.45, color = C3(170, 90, 255), color2 = C3(70, 30, 120), rank = "minion",
		look = { suit = C3(28, 26, 34), armor = C3(44, 42, 54), trim = C3(76, 72, 90), glow = C3(180, 90, 255), head = "riot", bulk = 1.1, gear = { "pads", "legplates" } },
		combo = { m1("hookL", 0.26, 70, 0.7, { "punch", { side = -1 } }), m1("crossR", 0.26, 80, 0.8, { "punch", { side = 1 } }) }, skills = {},
	},
	Blade = {
		gait = "ninja", flourish = "fBlade",
		name = "Rift Operative", stance = "blade", hp = 280, speed = 17, power = 0.5, color = C3(255, 90, 120), color2 = C3(120, 20, 50), rank = "minion",
		look = { suit = C3(28, 24, 28), armor = C3(50, 40, 46), trim = C3(88, 70, 78), glow = C3(255, 70, 100), head = "operator", weapon = "katana", gear = { "pads", "coat" }, cloth = C3(44, 26, 32) },
		combo = { m1("slashR", 0.24, 72, 0.6, { "slash", { roll = 10, size = 6, dir = 1 } }), m1("slashL", 0.24, 72, 0.6, { "slash", { roll = -12, size = 6, dir = -1 } }), m1("slashDown", 0.3, 100, 0.9, { "slash", { roll = 90, size = 7, dir = -1 } }, { kb = 30 }) }, skills = {},
	},
	Caster = {
		gait = "march", flourish = "fOrbit",
		name = "Rift Phantom", stance = "caster", hp = 200, speed = 13, power = 0.5, color = C3(90, 220, 255), color2 = C3(20, 80, 140), rank = "minion", ranged = true, floaty = true,
		look = { suit = C3(20, 28, 38), armor = C3(34, 48, 62), trim = C3(70, 96, 118), glow = C3(90, 220, 255), head = "stalker", slim = true, weapon = "orbs", gear = { "shortcape", "coat" }, cloth = C3(22, 34, 48) },
		combo = { { anim = "castPush", lock = 1.1, hits = {}, proj = { t = 0.35, speed = 48, life = 2, r = 3.5, dmg = 90, kb = 14, stun = 0.5, kind = "star", size = 3 }, fx = { { 0.1, "gather", { r = 4, dur = 0.25 } } } } }, skills = {},
	},

	-- BOSSES --------------------------------------------------------------
	Gridlock = {
		gait = "stomp", flourish = "fKnuckles",
		name = "GRIDLOCK", title = "Warden of Neon District", rank = "boss", stance = "boxer", hp = 5200, speed = 16, power = 0.8, scale = 1.9, poise = 900,
		color = C3(0, 235, 255), color2 = C3(255, 40, 160),
		look = { suit = C3(28, 32, 42), armor = C3(60, 68, 86), trim = C3(112, 124, 150), glow = C3(0, 235, 255), head = "juggernaut", bulk = 1.34, armorMaterial = Enum.Material.Metal, gear = { "bigpads", "hugecollar", "gauntlets", "legplates", "core", "pack" } },
		combo = { m1("hookL", 0.4, 90, 0.8, { "punch", { side = -1, big = true } }, { off = 7, r = 8, kb = 20 }), m1("crossR", 0.4, 110, 0.9, { "punch", { side = 1, big = true } }, { off = 8, r = 8, kb = 50, up = 16 }) },
		skills = {
			{ name = "Piston Slam", anim = "slam", animSpeed = 0.42, lock = 1.5, cd = 7, range = 16, hits = { { t = 0.75, off = 0, r = 18, dmg = 150, kb = 45, up = 40, stun = 0.9, brk = true } }, fx = { tele(0.75, 0, 18), { 0.75, "crack", { r = 18, off = 0 } }, { 0.75, "ring", { size = 40, off = 0 } }, { 0.75, "shake", { p = 1.4 } } } },
			{ name = "Overclock Rush", anim = "dashStrike", animSpeed = 0.6, lock = 1.4, cd = 9, range = 50, lunge = { t = 0.7, speed = 120, dur = 0.35 }, hits = { { t = 0.8, off = 4, r = 9, dmg = 120, kb = 60, up = 20, stun = 0.8 }, { t = 0.98, off = 4, r = 10, dmg = 120, kb = 60, up = 20, stun = 0.8 } }, fx = { { 0, "teleline", { len = 46, w = 12, dur = 0.7 } }, { 0.7, "after", { n = 6, dur = 0.35 } }, { 1.0, "burst", { size = 14, off = 6 } } } },
			{ name = "Neon Volley", anim = "castUp", animSpeed = 0.6, lock = 1.5, cd = 10, range = 70, proj = { t = 0.6, speed = 62, life = 1.6, r = 4, dmg = 80, kb = 16, stun = 0.5, kind = "orb", size = 3.6, n = 9, spread = 16 }, fx = { { 0, "gather", { r = 9, dur = 0.55 } } } },
		},
		ult = { name = "TOTAL SHUTDOWN", anim = "roar", anim2 = { t = 1.4, "slam", 1 }, lock = 2.9, hits = { { t = 1.75, off = 0, r = 30, dmg = 260, kb = 60, up = 50, stun = 1.2, brk = true } }, fx = { { 0, "aura", { dur = 1.7, size = 12 } }, tele(1.75, 0, 30), { 1.75, "flash", {} }, { 1.75, "bolts", { n = 14, r = 26, off = 0 } }, { 1.75, "nova", { r = 32, off = 0 } }, { 1.75, "shake", { p = 2.4 } } } },
	},
	Magmaroth = {
		gait = "stomp", flourish = "fKnuckles",
		name = "MAGMAROTH", title = "Heart of the Crater", rank = "boss", stance = "brute", hp = 7200, speed = 13, power = 0.9, scale = 2.3, poise = 1200,
		color = C3(255, 95, 20), color2 = C3(255, 210, 80),
		look = { suit = C3(40, 26, 22), armor = C3(58, 42, 38), trim = C3(104, 72, 58), glow = C3(255, 104, 20), head = "skull", bone = C3(92, 66, 56), bulk = 1.42, armorMaterial = Enum.Material.Basalt, gear = { "bigpads", "spikes", "horns", "hugecollar", "gauntlets", "legplates", "core" } },
		combo = { m1("hookL", 0.45, 100, 0.95, { "punch", { side = -1, big = true } }, { off = 8, r = 9, kb = 30 }), m1("stomp", 0.45, 110, 1.0, { "crack", { r = 13, off = 5 } }, { off = 5, r = 12, kb = 26, up = 26 }) },
		skills = {
			{ name = "Eruption", anim = "slam", animSpeed = 0.36, lock = 1.7, cd = 8, range = 40, hits = { { t = 0.85, off = 10, r = 11, dmg = 120, kb = 10, up = 34, stun = 0.8 }, { t = 1.05, off = 24, r = 12, dmg = 120, kb = 10, up = 34, stun = 0.8 }, { t = 1.25, off = 38, r = 13, dmg = 120, kb = 20, up = 40, stun = 0.8 } }, fx = { { 0, "teleline", { len = 48, w = 20, dur = 0.85 } }, { 0.83, "spikes", { n = 14, len = 46, size = 10 } }, { 0.85, "shake", { p = 1.5 } } } },
			{ name = "Meteor Shower", anim = "castUp", animSpeed = 0.5, lock = 1.6, cd = 13, range = 80, targeted = { n = 5, every = 0.35, delay = 0.95, r = 9, dmg = 120, kb = 25, up = 30, stun = 0.8 }, fx = { { 0, "gather", { r = 12, dur = 0.7 } } } },
			{ name = "Molten Hurl", anim = "castPush", animSpeed = 0.45, lock = 1.3, cd = 7, range = 80, proj = { t = 0.5, speed = 66, life = 1.8, r = 7, dmg = 150, kb = 45, up = 24, stun = 0.9, kind = "rock", size = 8 }, fx = { { 0, "gather", { r = 10, dur = 0.45 } } } },
		},
		ult = { name = "CORE MELTDOWN", anim = "roar", anim2 = { t = 1.5, "slam", 1 }, lock = 3.1, hits = { { t = 1.85, off = 0, r = 34, dmg = 280, kb = 60, up = 60, stun = 1.2, brk = true } }, fx = { { 0, "aura", { dur = 1.9, size = 15 } }, tele(1.85, 0, 34), { 1.85, "flash", {} }, { 1.85, "pillars", { n = 16, r = 26, size = 8 } }, { 1.85, "nova", { r = 36, off = 0 } }, { 1.85, "crack", { r = 32, off = 0 } }, { 1.85, "shake", { p = 2.8 } } } },
	},
	Isolde = {
		gait = "march", flourish = "fBlade",
		name = "QUEEN ISOLDE", title = "Sovereign of the Frozen Shrine", rank = "boss", stance = "spear", hp = 8200, speed = 20, power = 0.95, scale = 1.6, poise = 1000,
		color = C3(130, 225, 255), color2 = C3(255, 255, 255),
		look = { suit = C3(32, 40, 58), armor = C3(148, 172, 204), trim = C3(214, 228, 244), glow = C3(130, 225, 255), head = "ghost", skin = C3(196, 208, 224), hair = C3(232, 240, 250), slim = true, weapon = "spear", gear = { "bigpads", "crown", "cape", "coat", "legplates", "ponytail", "wings" }, cloth = C3(60, 84, 124) },
		combo = { m1("thrust", 0.32, 95, 0.6, { "stab", { len = 14 } }, { off = 8, r = 7, kb = 16, lunge = 60 }), m1("slashL", 0.3, 95, 0.6, { "slash", { roll = -8, size = 11, dir = -1 } }, { off = 5, r = 9, kb = 14, lunge = 50 }), m1("spinSlash", 0.4, 120, 0.9, { "slash", { roll = 0, size = 14, dir = 1, full = true } }, { off = 0, r = 12, kb = 50, up = 20 }) },
		skills = {
			{ name = "Glacial Line", anim = "slashDown", animSpeed = 0.42, lock = 1.3, cd = 7, range = 45, hits = { { t = 0.62, off = 9, r = 8, dmg = 110, kb = 6, up = 26, stun = 1 }, { t = 0.76, off = 22, r = 9, dmg = 110, kb = 6, up = 26, stun = 1 }, { t = 0.9, off = 36, r = 10, dmg = 110, kb = 6, up = 26, stun = 1 } }, fx = { { 0, "teleline", { len = 44, w = 15, dur = 0.6 } }, { 0.6, "spikes", { n = 14, len = 42, size = 10 } } } },
			{ name = "Mirror Step", anim = "twinSlash", animSpeed = 0.5, lock = 1.0, cd = 9, range = 70, behind = { t = 0.25, range = 80 }, hits = { { t = 0.6, off = 4, r = 11, dmg = 140, kb = 40, up = 20, stun = 0.9 } }, fx = { { 0.2, "smoke", { size = 9 } }, { 0.28, "tele", { r = 11, off = 4, dur = 0.32 } }, { 0.6, "slash", { roll = 0, size = 13, dir = 1, full = true } } } },
			{ name = "Icicle Court", anim = "castUp", animSpeed = 0.5, lock = 1.5, cd = 12, range = 80, targeted = { n = 6, every = 0.28, delay = 0.85, r = 8, dmg = 105, kb = 10, up = 20, stun = 1, kind = "ice" }, fx = { { 0, "gather", { r = 11, dur = 0.7 } } } },
		},
		ult = { name = "ABSOLUTE ZERO", anim = "castUp", anim2 = { t = 1.4, "castUp", 1.2 }, lock = 3, float = 1.8, hits = { { t = 1.8, off = 0, r = 34, dmg = 270, kb = 10, up = 10, stun = 2, brk = true } }, fx = { { 0, "aura", { dur = 1.8, size = 11 } }, tele(1.8, 0, 34), { 1.8, "flash", {} }, { 1.8, "spikering", { r = 16, n = 20, size = 13 } }, { 1.88, "spikering", { r = 28, n = 32, size = 16 } }, { 1.8, "dome", { r = 34, off = 0, dur = 0.9 } }, { 1.8, "shake", { p = 2.2 } } } },
	},
	Vael = {
		gait = "drag", flourish = "fShoulder",
		name = "VAEL, THE RIFTLORD", title = "He Who Opened the Sky", rank = "boss", stance = "heavy", hp = 11500, speed = 19, power = 1.05, scale = 1.8, poise = 1500,
		color = C3(190, 70, 255), color2 = C3(255, 60, 120),
		look = { suit = C3(20, 16, 30), armor = C3(38, 30, 58), trim = C3(92, 70, 132), glow = C3(200, 70, 255), head = "skull", bone = C3(70, 58, 92), bulk = 1.22, weapon = "greatsword", gear = { "bigpads", "spikes", "horns", "cape", "legplates", "wings", "core" }, cloth = C3(40, 14, 60) },
		combo = { m1("heavyR", 0.34, 105, 0.6, { "slash", { roll = 8, size = 15, dir = 1 } }, { off = 7, r = 11, kb = 16, lunge = 60 }), m1("heavyL", 0.34, 105, 0.6, { "slash", { roll = -8, size = 15, dir = -1 } }, { off = 7, r = 11, kb = 16, lunge = 60 }), m1("overhead", 0.44, 150, 1.0, { "slash", { roll = 90, size = 18, dir = -1 } }, { off = 9, r = 12, kb = 50, up = 36, lunge = 40 }) },
		skills = {
			{ name = "Void Crescents", anim = "spinSlash", animSpeed = 0.55, lock = 1.3, cd = 8, range = 80, proj = { t = 0.5, speed = 80, life = 1.3, r = 7, dmg = 115, kb = 24, up = 12, stun = 0.8, kind = "crescent", size = 11, n = 3, spread = 26, pierce = true }, fx = { { 0, "gather", { r = 9, dur = 0.45 } }, { 0.46, "slash", { roll = 0, size = 16, dir = 1, full = true } } } },
			{ name = "Rift Step", anim = "overhead", animSpeed = 0.6, lock = 1.2, cd = 8, range = 80, behind = { t = 0.2, range = 90 }, hits = { { t = 0.62, off = 6, r = 13, dmg = 170, kb = 45, up = 36, stun = 1, brk = true } }, fx = { { 0.15, "smoke", { size = 10 } }, { 0.24, "tele", { r = 13, off = 6, dur = 0.38 } }, { 0.6, "slash", { roll = 90, size = 18, dir = -1 } }, { 0.62, "crack", { r = 13, off = 6 } }, { 0.62, "shake", { p = 1.3 } } } },
			{ name = "Collapse", anim = "castUp", animSpeed = 0.5, lock = 1.6, cd = 13, range = 80, pull = { t = 0.5, off = 0, r = 50, dur = 1.0, speed = 34 }, hits = { { t = 1.6, off = 0, r = 20, dmg = 180, kb = 70, up = 40, stun = 1, brk = true } }, fx = { { 0.3, "vortex", { r = 26, off = 0, dur = 1.25, hole = true } }, tele(1.6, 0, 20), { 1.6, "nova", { r = 22, off = 0 } }, { 1.6, "shake", { p = 1.6 } } } },
			{ name = "Falling Sky", anim = "roar", animSpeed = 0.9, lock = 1.6, cd = 14, range = 90, targeted = { n = 8, every = 0.24, delay = 0.85, r = 8, dmg = 110, kb = 20, up = 26, stun = 0.8 }, fx = { { 0, "aura", { dur = 1.4, size = 11 } } } },
		},
		ult = { name = "END OF ALL SKIES", anim = "charge", anim2 = { t = 1.5, "overhead", 1.2 }, lock = 3.2, hits = { { t = 1.95, off = 0, r = 38, dmg = 330, kb = 80, up = 60, stun = 1.3, brk = true } }, fx = { { 0, "aura", { dur = 2, size = 13 } }, { 0.2, "vortex", { r = 30, off = 0, dur = 1.6, hole = true } }, tele(1.95, 0, 38), { 1.95, "flash", {} }, { 1.95, "nova", { r = 42, off = 0 } }, { 2.0, "ring", { size = 90, off = 0 } }, { 1.95, "crack", { r = 36, off = 0 } }, { 1.95, "shake", { p = 3 } } } },
	},
}

----------------------------------------------------------------------
-- STORY
----------------------------------------------------------------------
F.Story = {
	{ map = "Neon", title = "CHAPTER 1", name = "Neon District", boss = "Gridlock", coins = 300, xp = 200, waves = { { "Husk", "Husk" }, { "Husk", "Husk", "Blade" } },
		intro = { "The sky tore open above the city tonight.", "Something mechanical woke up on the rooftops." }, bossLine = "INTRUDER DETECTED. INITIATING DEMOLITION." },
	{ map = "Crater", title = "CHAPTER 2", name = "Ember Crater", boss = "Magmaroth", coins = 500, xp = 350, waves = { { "Blade", "Blade" }, { "Caster", "Husk", "Husk" }, { "Blade", "Blade", "Caster" } },
		intro = { "The rift's heat runs under the mountain.", "Its heart is beating. It is angry." }, bossLine = "YOU ARE KINDLING." },
	{ map = "Frost", title = "CHAPTER 3", name = "Frozen Shrine", boss = "Isolde", coins = 750, xp = 500, waves = { { "Caster", "Caster", "Blade" }, { "Blade", "Blade", "Blade" }, { "Caster", "Caster", "Husk", "Husk" } },
		intro = { "The queen froze her own kingdom to keep the rift shut.", "She no longer remembers why." }, bossLine = "Kneel, and I will make your winter painless." },
	{ map = "Citadel", title = "FINAL CHAPTER", name = "Rift Citadel", boss = "Vael", coins = 1200, xp = 900, waves = { { "Blade", "Blade", "Caster" }, { "Husk", "Husk", "Husk", "Caster" }, { "Blade", "Blade", "Caster", "Caster" } },
		intro = { "Beyond the last gate there is no ground, only stars.", "And the one who opened the sky." }, bossLine = "I opened the sky to see something new. Show me." },
}
F.PvPMaps = { "Neon", "Crater", "Frost", "Citadel", "Garden" }

function F.get(id: string)
	return F.List[id] or F.Enemies[id]
end
-- key: "m1".."m4", "s1".."s3", "ult"
function F.move(def, key: string)
	if key == "ult" then
		return def.ult
	end
	local n = tonumber(string.sub(key, 2)) or 1
	return if string.sub(key, 1, 1) == "m" then def.combo[n] else def.skills[n]
end

return F
