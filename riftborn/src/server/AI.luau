-- RIFTBORN – arena bots
local Combat = require(script.Parent.Combat)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Util = require(game:GetService("ReplicatedStorage").Shared.Util)
local AI = {}

local rng = Random.new()

local function toward(c, e)
	return Util.flat(e.root.Position - c.root.Position)
end

local function moveTo(c, pos)
	local center = c.session.origin.Position
	local off = Vector3.new(pos.X - center.X, 0, pos.Z - center.Z)
	local lim = c.session.radius
	if off.Magnitude > lim then
		off = off.Unit * lim
	end
	c.hum:MoveTo(Vector3.new(center.X + off.X, c.root.Position.Y, center.Z + off.Z))
end

-- plays like a decent human: combos, blocks late, dashes, uses the whole kit
local function bot(c, skill: number)
	local plan, planT, side, readAt = "in", 0, 1, 0
	while not c.gone and not c.ko do
		task.wait(0.08)
		local e, d = Combat.nearest(c, 110)
		local t = os.clock()
		if not e then
			-- nobody around: stroll across the plate
			if t > planT then
				planT = t + rng:NextNumber(3, 6)
				local o = c.session.origin.Position
				moveTo(c, o + Vector3.new(rng:NextNumber(-70, 70), 0, rng:NextNumber(-70, 70)))
			end
		elseif not c.frozen then
			local dir = toward(c, e)
			if t > planT then
				local r = rng:NextNumber()
				plan = if r < 0.62 then "in" elseif r < 0.84 then "side" else "out"
				planT = t + rng:NextNumber(0.6, 1.5)
				side = if rng:NextNumber() < 0.5 then -1 else 1
			end
			local threatened = Combat.now() < e.busy and d < 14
			if threatened and t > readAt then
				readAt = t + 0.5
				local r = rng:NextNumber()
				if r < 0.34 * skill then
					Combat.block(c, true)
					task.delay(rng:NextNumber(0.35, 0.7), Combat.block, c, false)
				elseif r < 0.5 * skill then
					Combat.dash(c, Vector3.new(-dir.Z, 0, dir.X) * side)
				end
			end
			if Combat.canAct(c) and not c.blocking then
				if c.ult >= Config.UltMax and d < 16 and Combat.now() < e.stun then
					Combat.ultimate(c, dir)
				elseif d < 8.5 then
					local used = false
					if rng:NextNumber() < 0.16 * skill then
						used = Combat.skill(c, rng:NextInteger(1, 3), dir)
					end
					if not used and rng:NextNumber() < 0.08 + 0.55 * skill then
						Combat.attack(c, dir)
					end
				elseif d < 26 and rng:NextNumber() < 0.05 * skill then
					Combat.skill(c, rng:NextInteger(1, 3), dir)
				elseif d > 18 and rng:NextNumber() < 0.04 then
					Combat.dash(c, dir)
				end
				if plan == "in" or d > 22 then
					moveTo(c, e.root.Position - dir * 4)
				elseif plan == "side" then
					moveTo(c, c.root.Position + Vector3.new(-dir.Z, 0, dir.X) * side * 12)
				else
					moveTo(c, c.root.Position - dir * 10)
				end
			end
		end
	end
end

function AI.start(c, skill: number?)
	task.spawn(bot, c, skill or 0.4)
end

return AI
