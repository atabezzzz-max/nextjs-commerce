-- Glimmhain – zentrale Spielkonfiguration (Balancing + Monetarisierung)
-- Alle Zahlen hier anpassen, der restliche Code liest nur aus dieser Datei.

local Config = {}

----------------------------------------------------------------------
-- MONETARISIERUNG: Nach dem Anlegen im Creator Hub die echten IDs eintragen
----------------------------------------------------------------------
Config.GamePasses = {
	VIP = 0,          -- 2x Münzen für immer + goldener Name (ca. 199 Robux)
	ExtraSlots = 0,   -- +4 Beet-Plätze (ca. 149 Robux)
	SuperLock = 0,    -- Schloss hält 120s statt 60s (ca. 99 Robux)
	LuckyCharm = 0,   -- dauerhaft 2x Mutations-Glück (ca. 249 Robux)
}

Config.DevProducts = {
	CoinsSmall = 0,   -- 10 Min. Einkommen (ca. 25 Robux)
	CoinsBig = 0,     -- 60 Min. Einkommen (ca. 99 Robux)
	Restock = 0,      -- Shop für den GANZEN Server sofort auffüllen (ca. 39 Robux)
	Weather = 0,      -- Wetter-Event für den GANZEN Server starten (ca. 149 Robux)
	GrowAll = 0,      -- alle eigenen Glimmlinge sofort ausgewachsen (ca. 29 Robux)
	LuckPotion = 0,   -- 15 Min. 3x Mutations-Glück (ca. 49 Robux)
}

-- Anzeige-Texte für den Robux-Shop im Spiel
Config.ShopTexts = {
	VIP = { name = "VIP", desc = "2x Münzen für immer" },
	ExtraSlots = { name = "+4 Beete", desc = "Mehr Platz für Glimmlinge" },
	SuperLock = { name = "Super-Schloss", desc = "Basis 120s statt 60s gesperrt" },
	LuckyCharm = { name = "Glücksbringer", desc = "2x Mutations-Chance für immer" },
	CoinsSmall = { name = "Münzbeutel", desc = "10 Minuten Einkommen sofort" },
	CoinsBig = { name = "Münztruhe", desc = "60 Minuten Einkommen sofort" },
	Restock = { name = "Server-Restock", desc = "Shop für ALLE auffüllen" },
	Weather = { name = "Wetter beschwören", desc = "Mutations-Event für ALLE" },
	GrowAll = { name = "Turbo-Dünger", desc = "Alles sofort ausgewachsen" },
	LuckPotion = { name = "Glückstrank", desc = "15 Min. 3x Mutations-Glück" },
}

----------------------------------------------------------------------
-- RARITÄTEN
----------------------------------------------------------------------
Config.Rarities = {
	Common = { label = "Gewöhnlich", color = Color3.fromRGB(200, 200, 200), size = 2.2 },
	Uncommon = { label = "Ungewöhnlich", color = Color3.fromRGB(90, 220, 110), size = 2.6 },
	Rare = { label = "Selten", color = Color3.fromRGB(70, 150, 255), size = 3.0 },
	Epic = { label = "Episch", color = Color3.fromRGB(180, 90, 255), size = 3.5 },
	Legendary = { label = "Legendär", color = Color3.fromRGB(255, 190, 40), size = 4.0 },
	Mythic = { label = "Mythisch", color = Color3.fromRGB(255, 70, 120), size = 4.6 },
	Secret = { label = "GEHEIM", color = Color3.fromRGB(20, 20, 20), size = 5.2 },
}

----------------------------------------------------------------------
-- GLIMMLINGE (die Sammel-Kreaturen)
-- price: Münzen im Shop | income: Münzen/Sek. ausgewachsen | growTime: Sekunden
-- stockChance: Chance, beim Restock im Shop zu sein | stock: {min,max} Stück
----------------------------------------------------------------------
Config.Creatures = {
	{ id = "Funkelmaus", rarity = "Common", price = 15, income = 1, growTime = 15, stockChance = 1.0, stock = { 4, 8 } },
	{ id = "Moospilz", rarity = "Common", price = 60, income = 3, growTime = 30, stockChance = 1.0, stock = { 3, 6 } },
	{ id = "Glühwurmi", rarity = "Uncommon", price = 300, income = 12, growTime = 60, stockChance = 0.8, stock = { 2, 5 } },
	{ id = "Nebelfuchs", rarity = "Uncommon", price = 1200, income = 40, growTime = 90, stockChance = 0.65, stock = { 2, 4 } },
	{ id = "Kristallkröte", rarity = "Rare", price = 5000, income = 140, growTime = 150, stockChance = 0.5, stock = { 1, 3 } },
	{ id = "Sternenkatze", rarity = "Rare", price = 20000, income = 480, growTime = 240, stockChance = 0.38, stock = { 1, 3 } },
	{ id = "Lavaigel", rarity = "Epic", price = 90000, income = 1800, growTime = 360, stockChance = 0.25, stock = { 1, 2 } },
	{ id = "Aurorahirsch", rarity = "Epic", price = 400000, income = 7000, growTime = 480, stockChance = 0.17, stock = { 1, 2 } },
	{ id = "Donnerdrache", rarity = "Legendary", price = 2000000, income = 30000, growTime = 720, stockChance = 0.1, stock = { 1, 1 } },
	{ id = "Mondphönix", rarity = "Legendary", price = 9000000, income = 120000, growTime = 900, stockChance = 0.06, stock = { 1, 1 } },
	{ id = "Leerenwal", rarity = "Mythic", price = 50000000, income = 600000, growTime = 1200, stockChance = 0.03, stock = { 1, 1 } },
	{ id = "Glimmkönig", rarity = "Secret", price = 300000000, income = 3000000, growTime = 1800, stockChance = 0.01, stock = { 1, 1 } },
}

Config.CreatureById = {}
for i, c in Config.Creatures do
	c.order = i
	Config.CreatureById[c.id] = c
end

----------------------------------------------------------------------
-- ANIME-STIL: Element, Farben und Animation pro Glimmling
-- element bestimmt Körperteile (Ohren, Flügel, Hörner…) und Effekte (Feuer, Eis, Blitz…)
-- anim: hop = hüpft | bounce = federt | float = schwebt | prowl = schaut sich um
----------------------------------------------------------------------
local C3 = Color3.fromRGB
Config.Styles = {
	Funkelmaus = { element = "Funken", color = C3(240, 238, 250), accent = C3(255, 140, 200), anim = "hop", title = "Funken" },
	Moospilz = { element = "Natur", color = C3(120, 205, 110), accent = C3(235, 60, 70), anim = "bounce", title = "Natur" },
	["Glühwurmi"] = { element = "Licht", color = C3(255, 228, 120), accent = C3(130, 255, 150), anim = "float", title = "Licht" },
	Nebelfuchs = { element = "Nebel", color = C3(170, 200, 255), accent = C3(240, 248, 255), anim = "prowl", title = "Nebel" },
	["Kristallkröte"] = { element = "Eis", color = C3(110, 220, 255), accent = C3(225, 250, 255), anim = "hop", title = "Eis" },
	Sternenkatze = { element = "Kosmos", color = C3(70, 60, 150), accent = C3(255, 228, 120), anim = "prowl", title = "Kosmos" },
	Lavaigel = { element = "Feuer", color = C3(95, 40, 30), accent = C3(255, 120, 20), anim = "bounce", title = "Feuer" },
	Aurorahirsch = { element = "Aurora", color = C3(232, 240, 255), accent = C3(120, 255, 210), anim = "prowl", title = "Aurora" },
	Donnerdrache = { element = "Blitz", color = C3(45, 65, 150), accent = C3(255, 240, 80), anim = "float", title = "Blitz" },
	["Mondphönix"] = { element = "Phoenix", color = C3(70, 115, 255), accent = C3(255, 200, 60), anim = "float", title = "Phönix" },
	Leerenwal = { element = "Leere", color = C3(35, 15, 65), accent = C3(200, 80, 255), anim = "float", title = "Leere" },
	["Glimmkönig"] = { element = "Goettlich", color = C3(255, 242, 205), accent = C3(255, 200, 40), anim = "float", title = "Göttlich" },
}
local rarityRank = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7 }
for _, c in Config.Creatures do
	c.style = Config.Styles[c.id]
	c.rank = rarityRank[c.rarity]
end

----------------------------------------------------------------------
-- MUTATIONEN (werden beim Auswachsen gewürfelt)
-- chance = Grundchance; event = nur während dieses Wetters möglich
----------------------------------------------------------------------
Config.Mutations = {
	{ id = "Golden", label = "Golden", mult = 3, chance = 0.03, color = Color3.fromRGB(255, 215, 0) },
	{ id = "Diamant", label = "Diamant", mult = 6, chance = 0.006, color = Color3.fromRGB(150, 240, 255) },
	{ id = "Elektro", label = "Elektro", mult = 2.5, chance = 0.35, event = "Gewitter", color = Color3.fromRGB(255, 255, 90) },
	{ id = "Kosmisch", label = "Kosmisch", mult = 8, chance = 0.08, event = "Sternenregen", color = Color3.fromRGB(120, 60, 255) },
	{ id = "Blutmond", label = "Blutmond", mult = 12, chance = 0.05, event = "Blutmond", color = Color3.fromRGB(200, 0, 30) },
}
Config.MutationById = {}
for _, m in Config.Mutations do
	Config.MutationById[m.id] = m
end

----------------------------------------------------------------------
-- WETTER-EVENTS (Server-weit, erzeugen FOMO und Rückkehr-Gründe)
----------------------------------------------------------------------
Config.Weather = {
	{ id = "Gewitter", label = "⚡ Gewitter", duration = 150, weight = 50 },
	{ id = "Sternenregen", label = "🌠 Sternenregen", duration = 120, weight = 35 },
	{ id = "Blutmond", label = "🌑 Blutmond", duration = 90, weight = 15 },
}
Config.WeatherInterval = 600 -- alle 10 Minuten ein Event

----------------------------------------------------------------------
-- WIRTSCHAFT / SYSTEME
----------------------------------------------------------------------
Config.StartCoins = 50
Config.RestockInterval = 300 -- Shop füllt sich alle 5 Minuten neu
Config.BaseSlots = 8
Config.ExtraSlotCount = 4
Config.SellFactor = 0.5 -- Verkauf bringt 50% vom (mutierten) Preis
Config.VipMultiplier = 2
Config.RebirthBonus = 0.5 -- +50% Einkommen pro Rebirth
Config.RebirthBaseCost = 1000000
Config.RebirthCostGrowth = 4
Config.OfflineRate = 0.25 -- 25% Einkommen offline
Config.OfflineMaxSeconds = 8 * 3600
Config.DailyBase = 250 -- Tagesbonus = DailyBase * Streak (max 7) * Rebirth-Multiplikator

-- Klauen
Config.StealHoldTime = 2
Config.StealCarrySpeed = 11
Config.StealTimeout = 45
Config.LockDuration = 60
Config.SuperLockDuration = 120
Config.LockCooldown = 150

function Config.RebirthCost(rebirths: number): number
	return Config.RebirthBaseCost * Config.RebirthCostGrowth ^ rebirths
end

function Config.FormatNumber(n: number): string
	n = math.floor(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	local v = n
	while math.abs(v) >= 1000 and i < #suffixes do
		v /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(n)
	end
	return string.format(v < 10 and "%.2f%s" or (v < 100 and "%.1f%s" or "%.0f%s"), v, suffixes[i])
end

return Config
