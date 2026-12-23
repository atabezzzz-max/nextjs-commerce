-- RIFTBORN – enemy brains: minions, bosses (two phases) and PvP bots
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
	if off.Magnitude > 54 then
		off = off.Unit * 54
	end
	c.hum:MoveTo(Vector3.new(center.X + off.X, c.root.Position.Y, center.Z + off.Z))
end

local function minion(c)
	local gap, side, sideT = 0, 1, 0
	while not c.gone and not c.ko do
		task.wait(0.1)
		local e, d = Combat.nearest(c, 200)
		local t = os.clock()
		if e and Combat.canAct(c) then
			local reach = if c.def.ranged then 34 else 6 + e.scale
			local dir = toward(c, e)
			if t > sideT then
				sideT = t + rng:NextNumber(0.8, 1.8)
				side = if rng:NextNumber() < 0.5 then -1 else 1
			end
			if d > reach then
				moveTo(c, e.root.Position)
			elseif t > gap then
				Combat.attack(c, dir)
				if c.combo == #c.def.combo then
					gap = t + rng:NextNumber(1.1, 2.3)
				end
			else
				-- circle while waiting for the next opening
				local want = if c.def.ranged then 24 else 11
				moveTo(c, e.root.Position - dir * want + Vector3.new(-dir.Z, 0, dir.X) * side * 9)
			end
		end
	end
end

local function boss(c)
	local nextSkill, phase2 = os.clock() + 2.5, false
	while not c.gone and not c.ko do
		task.wait(0.1)
		local e, d = Combat.nearest(c, 300)
		local t = os.clock()
		if not phase2 and c.hp < c.maxHp * 0.5 and Combat.canAct(c) then
			phase2 = true
			c.power *= 1.2
			c.speed *= 1.2
			c.model:SetAttribute("Phase", 2)
			c.iframe = Combat.now() + 1.4
			c.busy = Combat.now() + 1.4
			Combat.refreshSpeed(c)
			Combat.send(c.session, "Phase", c.model, c.id)
			task.wait(1.5)
			Combat.addUlt(c, Config.UltMax)
			nextSkill = 0
		elseif e and Combat.canAct(c) then
			local dir = toward(c, e)
			if c.ult >= Config.UltMax and d < 30 then
				Combat.ultimate(c, dir)
				nextSkill = t + 4.5
			elseif t > nextSkill then
				local options = {}
				for i, s in c.def.skills do
					if Combat.now() >= (c.cds[i] or 0) and d <= (s.range or 60) then
						table.insert(options, i)
					end
				end
				if #options > 0 then
					local i = options[rng:NextInteger(1, #options)]
					Combat.skill(c, i, dir)
					nextSkill = t + c.def.skills[i].lock + (if phase2 then rng:NextNumber(0.9, 1.9) else rng:NextNumber(1.8, 3.2))
				else
					nextSkill = t + 0.6
				end
			elseif d < 7 + 3 * c.scale then
				Combat.attack(c, dir)
			else
				moveTo(c, e.root.Position)
			end
		end
	end
end

-- plays like a decent human: combos, blocks late, dashes, uses the whole kit
local function bot(c, skill: number)
	local plan, planT, side, readAt = "in", 0, 1, 0
	while not c.gone and not c.ko do
		task.wait(0.08)
		local e, d = Combat.nearest(c, 300)
		local t = os.clock()
		if e and not c.frozen then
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
	task.spawn(function()
		if c.boss then
			boss(c)
		elseif c.def.rank == "minion" then
			minion(c)
		else
			bot(c, skill or 0.7)
		end
	end)
end

return AI
