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
			m1("elbowR", 0.16, 48, 0.34, { "punch", { side = 1, big = true } }), m1("uppercut", 0.22, 70, 0.62, { "pillar", { size = 5, off = 4 } }, { kb = 34, up = 42, stun = 0.9 }),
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
			fx = { { 0, "dim", { dur = 2.6 } }, { 0, "aura", { dur = 1.1, size = 7 } }, { 0.05, "runes", { r = 15, dur = 1.9 } }, { 0.3, "fan", { size = 16, dur = 1.15 } }, { 0.45, "sun", { r = 4.6, off = -2.5, y = 13, dur = 0.85 } }, { 1.12, "speed", {} }, { 1.15, "after", { n = 6, dur = 0.25 } }, { 1.35, "flash", {} }, { 1.35, "ring", { size = 24, off = 6, vertical = true } }, { 1.42, "sun", { r = 7, off = 11, y = 8, dur = 0.5 } }, { 1.9, "flash", {} }, { 1.9, "nova", { r = 24, off = 9 } }, { 1.95, "pillar", { size = 14, off = 9, dur = 0.8 } }, { 1.9, "crack", { r = 20, off = 9 } }, { 1.9, "shake", { p = 2.2 } } } },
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
			fx = { { 0, "dim", { dur = 2.9 } }, { 0, "aura", { dur = 1.2, size = 6 } }, { 0.05, "runes", { r = 13, dur = 1.5 } }, { 0.1, "gather", { r = 14, dur = 1.1 } }, { 1.38, "flash", { dark = true } }, { 1.4, "line", { len = 44 } }, { 1.42, "speed", {} }, { 1.5, "cuts", { n = 34, r = 13, off = -14, dur = 0.8 } }, { 2.35, "flash", {} }, { 2.35, "spikering", { r = 14, n = 20, size = 12, off = -14 } }, { 2.35, "nova", { r = 22, off = -14 } }, { 2.35, "shake", { p = 2 } } } },
	},

	Volt = {
		gait = "sprint", flourish = "fHop",
		name = "VOLT", title = "The Storm Runner", style = "Kickboxing", element = "Lightning", stance = "kicker", price = 2500,
		hp = 880, speed = 25, color = C3(255, 232, 60), color2 = C3(120, 190, 255), difficulty = 2,
		look = { suit = C3(24, 24, 30), armor = C3(36, 36, 44), trim = C3(96, 92, 70), glow = C3(255, 226, 40), head = "racer", slim = true, bulk = 0.95, gear = { "pads", "legplates", "shortcape" }, cloth = C3(28, 28, 34) },
		combo = {
			m1("kneeR", 0.14, 38, 0.3, { "punch", { side = 1, y = -0.6 } }, { r = 5, off = 4 }), m1("kickRound", 0.17, 42, 0.32, { "slash", { roll = 6, size = 6, dir = 1 } }, { r = 5.5 }),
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
			fx = { { 0, "dim", { dur = 2.7 } }, { 0, "aura", { dur = 2.2, size = 7 } }, { 0.1, "runes", { r = 12, dur = 2 } }, { 0.3, "bolts", { n = 7, r = 10, off = 0 } }, { 0.7, "rays", { r = 14, dur = 0.6 } }, { 1.1, "flash", {} }, { 1.1, "speed", {} }, { 1.1, "after", { n = 7, dur = 0.9 } }, { 1.15, "rain", { n = 14, r = 14, off = 4, dur = 0.9, kind = "bolt" } }, { 1.12, "cuts", { n = 14, r = 3.4, off = 6, dur = 0.8, kind = "punch" } }, { 2.1, "flash", {} }, { 2.1, "bolts", { n = 9, r = 12, off = 5 } }, { 2.1, "nova", { r = 22, off = 5 } }, { 2.1, "crack", { r = 16, off = 5 } }, { 2.1, "shake", { p = 2.2 } } } },
	},

	Brom = {
		gait = "stomp", flourish = "fKnuckles",
		name = "BROM", title = "The Living Mountain", style = "Grappler", element = "Earth", stance = "brute", price = 6000,
		hp = 1300, speed = 17, color = C3(120, 220, 90), color2 = C3(210, 170, 110), difficulty = 1, scale = 1.18,
		look = { suit = C3(34, 38, 32), armor = C3(58, 66, 54), trim = C3(92, 98, 84), glow = C3(140, 255, 80), head = "juggernaut", bulk = 1.3, gear = { "bigpads", "hugecollar", "gauntlets", "legplates", "pack" } },
		combo = {
			m1("crossR", 0.17, 52, 0.38, { "punch", { side = 1, big = true } }), m1("backfist", 0.22, 54, 0.46, { "punch", { side = -1, big = true } }),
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
			fx = { { 0, "dim", { dur = 2.8 } }, { 0, "aura", { dur = 1.6, size = 9 } }, { 0.1, "runes", { r = 18, dur = 1.8 } }, { 0.5, "ring", { size = 40, off = 0 } }, { 0.6, "rays", { r = 18, dur = 0.8 } }, { 1.42, "flash", {} }, { 1.42, "crack", { r = 26, off = 0 } }, { 1.45, "spikering", { r = 12, n = 12, size = 11 } }, { 1.6, "spikering", { r = 21, n = 18, size = 14 } }, { 2.05, "flash", {} }, { 2.05, "pillars", { n = 6, r = 17, size = 6 } }, { 2.05, "nova", { r = 28, off = 0 } }, { 1.42, "shake", { p = 2.4 } } } },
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
			fx = { { 0, "dim", { dur = 2.9 } }, { 0, "aura", { dur = 1.1, size = 6 } }, { 0.1, "gather", { r = 12, dur = 0.9 } }, { 1.08, "flash", { dark = true } }, { 1.1, "smoke", { size = 9 } }, { 1.12, "runes", { r = 14, dur = 1.2 } }, { 1.2, "after", { n = 7, dur = 0.8 } }, { 1.25, "cuts", { n = 34, r = 10, off = 3, dur = 0.85 } }, { 1.5, "rays", { r = 14, off = 3, dur = 0.7 } }, { 2.2, "flash", {} }, { 2.2, "cross", { size = 20 } }, { 2.2, "nova", { r = 20, off = 3 } }, { 2.2, "bolts", { n = 5, r = 14, off = 3 } }, { 2.2, "shake", { p = 2 } } } },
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
			fx = { { 0, "dim", { dur = 2.8 } }, { 0, "aura", { dur = 1.2, size = 8 } }, { 0.05, "runes", { r = 11, dur = 1.8 } }, { 0.2, "runes", { r = 9, dur = 1.5, upright = true, off = -3, y = 8 } }, { 0.6, "runes", { r = 20, off = 16, dur = 1.3 } }, { 0.8, "tele", { r = 20, off = 16, dur = 0.9 } }, { 1.35, "meteor", { off = 16, size = 6, dur = 0.35, kind = "spear" } }, { 1.7, "flash", {} }, { 1.7, "pillar", { size = 14, off = 16, dur = 1 } }, { 1.7, "rays", { r = 26, off = 16, dur = 1 } }, { 1.7, "nova", { r = 24, off = 16 } }, { 1.7, "crack", { r = 20, off = 16 } }, { 1.7, "shake", { p = 2.4 } } } },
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
			fx = { { 0, "dim", { dur = 2.8 } }, { 0, "aura", { dur = 1.4, size = 8 } }, { 0.2, "rays", { r = 18, dur = 0.9 } }, { 0.35, "pillar", { size = 7, off = 0, dur = 0.8 } }, { 0.3, "bolts", { n = 4, r = 13, off = 0 } }, { 1.12, "speed", {} }, { 1.4, "flash", {} }, { 1.42, "slash", { roll = 90, size = 27, dir = -1 } }, { 1.45, "crack", { r = 20, off = 12 } }, { 1.5, "spikes", { n = 14, len = 38, size = 11 } }, { 1.55, "rays", { r = 20, off = 14, dur = 0.8 } }, { 1.95, "flash", {} }, { 1.95, "nova", { r = 24, off = 14 } }, { 1.95, "pillar", { size = 14, off = 14, dur = 0.9 } }, { 1.45, "shake", { p = 2.4 } } } },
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
			fx = { { 0, "dim", { dur = 3 } }, { 0, "aura", { dur = 1, size = 7 } }, { 0.05, "runes", { r = 13, dur = 2 } }, { 0.3, "vortex", { r = 21, off = 15, dur = 1.65, hole = true } }, { 2.0, "flash", {} }, { 2.0, "nova", { r = 34, off = 14 } }, { 2.05, "ring", { size = 80, off = 14 } }, { 2.0, "rays", { r = 34, off = 14, dur = 1 } }, { 2.0, "crack", { r = 24, off = 14 } }, { 2.0, "shake", { p = 2.8 } } } },
	},
}

-- training dummy
F.Enemies = {
	Dummy = {
		name = "Training Dummy", gait = "march", flourish = "fKnuckles", stance = "brute", hp = 2000, speed = 0, power = 0.4, color = C3(150, 160, 180), color2 = C3(230, 235, 245), rank = "dummy",
		look = { suit = C3(46, 48, 56), armor = C3(70, 74, 86), trim = C3(110, 116, 130), glow = C3(200, 210, 230), head = "riot", bulk = 1.05, gear = { "pads", "legplates" } },
		combo = { m1("crossR", 0.26, 60, 0.8, { "punch", { side = 1 } }) }, skills = {},
	},
}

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
