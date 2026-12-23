-- RIFTBORN – shop, economy, IDs. Create the items in Creator Hub, then put the IDs here.
local Config = {}

Config.Passes = {
	{ key = "AllFighters", id = 0, name = "All Fighters", desc = "Unlock every fighter, now and in the future", robux = 799, icon = "★" },
	{ key = "VIP", id = 0, name = "VIP", desc = "2x coins forever + gold name + VIP aura", robux = 299, icon = "♛" },
	{ key = "DoubleXP", id = 0, name = "2x XP", desc = "Level up twice as fast, forever", robux = 199, icon = "▲" },
	{ key = "AuraPack", id = 0, name = "Aura Pack", desc = "5 animated auras for every fighter", robux = 249, icon = "✦" },
	{ key = "Seren", id = 0, name = "Seren – Lance of Dawn", desc = "Unlock Seren instantly (also earnable with coins)", robux = 349, icon = "☀" },
	{ key = "Raze", id = 0, name = "Raze – Crimson Knight", desc = "Unlock Raze instantly (also earnable with coins)", robux = 399, icon = "⚔" },
	{ key = "Astra", id = 0, name = "Astra – Dead Stars", desc = "Unlock Astra instantly (also earnable with coins)", robux = 449, icon = "☾" },
}
Config.Products = {
	{ key = "Coins1", id = 0, name = "2,500 Coins", desc = "A pouch of coins", robux = 49, coins = 2500 },
	{ key = "Coins2", id = 0, name = "8,000 Coins", desc = "Enough for a new fighter", robux = 129, coins = 8000 },
	{ key = "Coins3", id = 0, name = "25,000 Coins", desc = "Best value", robux = 349, coins = 25000 },
}
Config.Auras = {
	{ key = "None", name = "None" },
	{ key = "Flame", name = "Flame", color = Color3.fromRGB(255, 120, 30) },
	{ key = "Frost", name = "Frost", color = Color3.fromRGB(120, 220, 255) },
	{ key = "Storm", name = "Storm", color = Color3.fromRGB(255, 235, 80) },
	{ key = "Void", name = "Void", color = Color3.fromRGB(180, 80, 255) },
	{ key = "Royal", name = "Royal", color = Color3.fromRGB(255, 205, 70) },
}
Config.VipAura = "Royal"

Config.StartCoins = 300
-- per knockout; bots pay less
Config.Rewards = { koCoins = 45, koXp = 40, botFactor = 0.5, streakBonus = 10 }
Config.Daily = { 200, 300, 400, 500, 650, 800, 1500 }
Config.RespawnTime = 3.5
Config.SpawnShield = 3
Config.MinFighters = 4 -- bots fill the arena up to this many, so it never feels empty
Config.SwitchLock = 6 -- seconds after a hit before you can change fighter

Config.Block = { reduce = 0.2, guard = 220, parryWindow = 0.2, parryStun = 1.1, breakStun = 1.3, regen = 40 }
Config.Dash = { cd = 1.4, speed = 88, dur = 0.2, iframes = 0.24 }
Config.UltMax = 1000

function Config.xpFor(level: number): number
	return 100 + (level - 1) * 60
end

return Config
