-- RIFTBORN – server-authoritative combat. Everything that hurts goes through here.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(RS.Shared.Config)
local F = require(RS.Shared.Fighters)
local Rig = require(RS.Shared.Rig)
local Util = require(RS.Shared.Util)

local Combat = {}
Combat.list = {} -- [model] = combatant
Combat.Ev = nil :: any -- RemoteEvent, set by Main
Combat.onKO = nil :: any -- function(victim, attacker)

local function now()
	return workspace:GetServerTimeNow()
end
Combat.now = now

-- only people in the same arena need the event
function Combat.send(session, ...)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Session") == session.id then
			Combat.Ev:FireClient(p, ...)
		end
	end
end

function Combat.spawn(id: string, cf: CFrame, session, team: string, player: Player?, opts)
	opts = opts or {}
	local def = F.get(id)
	local model, info = Rig.build(def.look, if player then player.Name else def.name)
	local scale = def.scale or 1
	local hum = Rig.addHumanoid(model, def.speed)
	if scale ~= 1 then
		model:ScaleTo(scale)
		hum.HipHeight = 2 * scale
	end
	local hp = def.hp * (opts.hpMult or 1)
	local c = {
		id = id, def = def, model = model, hum = hum, root = info.parts.HumanoidRootPart, player = player, team = team, session = session,
		hp = hp, maxHp = hp, ult = 0, power = (def.power or 1) * (opts.power or 1), speed = def.speed, scale = scale,
		busy = 0, stun = 0, iframe = 0, armor = 0, combo = 0, lastM1 = 0, dashAt = 0, blocking = false, blockAt = 0, guard = Config.Block.guard,
		cds = {}, poise = 0, frozen = false, ko = false, token = 0, hitsTaken = 0, lastHit = 0, boss = def.rank == "boss",
	}
	model:SetAttribute("Fighter", id)
	model:SetAttribute("Team", team)
	model:SetAttribute("HP", hp)
	model:SetAttribute("MaxHP", hp)
	model:SetAttribute("Ult", 0)
	model:SetAttribute("Stun", 0)
	model:SetAttribute("Scale", scale)
	model:SetAttribute("Display", if player then player.DisplayName else def.name)
	if def.rank then
		model:SetAttribute("Rank", def.rank)
	end
	if opts.aura and opts.aura ~= "None" then
		model:SetAttribute("Aura", opts.aura)
	end
	model:PivotTo(cf * CFrame.new(0, 3 * scale + 0.1, 0))
	model:AddTag("Fighter")
	Combat.list[model] = c
	if player then
		player.Character = model
	end
	model.Parent = workspace
	if not player then
		pcall(function()
			c.root:SetNetworkOwner(nil)
		end)
	end
	return c
end

function Combat.remove(c)
	Combat.list[c.model] = nil
	c.gone = true
	c.token += 1
	if c.player and c.player.Character == c.model then
		c.player.Character = nil
	end
	c.model:Destroy()
end

local function setHP(c, hp)
	c.hp = math.clamp(hp, 0, c.maxHp)
	c.model:SetAttribute("HP", c.hp)
end
Combat.setHP = setHP

local function addUlt(c, n)
	c.ult = math.clamp(c.ult + n, 0, Config.UltMax)
	c.model:SetAttribute("Ult", c.ult)
end
Combat.addUlt = addUlt

local function setBlock(c, on)
	if c.blocking ~= on then
		c.blocking = on
		c.model:SetAttribute("Block", on)
		if on then
			c.blockAt = now()
		end
		Combat.refreshSpeed(c)
	end
end
Combat.setBlock = setBlock

function Combat.refreshSpeed(c)
	if c.gone then
		return
	end
	local t = now()
	local s = c.speed
	if c.frozen or c.ko or t < c.stun then
		s = 0
	elseif c.blocking then
		s *= 0.35
	elseif t < c.busy then
		s *= 0.3
	end
	c.hum.WalkSpeed = s
	c.hum.JumpPower = if s == 0 or c.blocking or t < c.busy then 0 else 55
end

local function later(c, dt, f)
	local tok = c.token
	task.delay(dt, function()
		if c.token == tok and not c.gone and not c.ko then
			f()
		end
	end)
end

local function stun(c, dur)
	local t = now()
	c.token += 1 -- cancels the running move
	c.stun = math.max(c.stun, t + dur)
	c.busy = t
	setBlock(c, false)
	c.model:SetAttribute("Stun", c.stun)
	Combat.refreshSpeed(c)
	task.delay(dur + 0.03, Combat.refreshSpeed, c)
end

local function knock(c, vel, dur)
	if c.player then
		Combat.Ev:FireClient(c.player, "Knock", vel, dur)
	else
		Util.push(c.root, vel, dur)
	end
end

function Combat.facing(c)
	return Util.flat(c.root.CFrame.LookVector)
end

function Combat.canAct(c)
	local t = now()
	return not (c.ko or c.gone or c.frozen or t < c.stun or t < c.busy - 0.08)
end

----------------------------------------------------------------------
-- damage
----------------------------------------------------------------------
function Combat.hurt(att, vic, h, dir: Vector3, isUlt: boolean?)
	local t = now()
	if vic.ko or vic.gone or vic.frozen or t < vic.iframe or t < (vic.shield or 0) or vic.hp <= 0 then
		return false
	end
	local pos = vic.root.Position
	local dmg = h.dmg * att.power
	-- long juggles deal less, so nobody dies to one endless combo
	if t - vic.lastHit > 1.4 then
		vic.hitsTaken = 0
	end
	vic.hitsTaken += 1
	vic.lastHit = t
	dmg *= math.max(0.45, 1 - math.max(0, vic.hitsTaken - 4) * 0.06)

	if vic.blocking and Combat.facing(vic):Dot(Util.flat(att.root.Position - pos)) > 0 then
		if t - vic.blockAt < Config.Block.parryWindow and not isUlt then
			Combat.send(vic.session, "Parry", vic.model, att.model)
			addUlt(vic, 90)
			if att.boss then
				Combat.poise(att, 350)
			else
				stun(att, Config.Block.parryStun)
			end
			return false
		end
		if h.brk then
			Combat.send(vic.session, "Break", vic.model)
			stun(vic, Config.Block.breakStun)
			vic.guard = Config.Block.guard
		else
			vic.guard -= dmg
			dmg *= Config.Block.reduce
			if vic.guard <= 0 then
				vic.guard = Config.Block.guard
				Combat.send(vic.session, "Break", vic.model)
				stun(vic, Config.Block.breakStun)
			else
				setHP(vic, math.max(1, vic.hp - dmg))
				addUlt(att, dmg * 0.3)
				Combat.send(vic.session, "Hit", vic.model, att.model, math.floor(dmg), true)
				knock(vic, dir * 12, 0.08)
				return true
			end
		end
	end

	att.lastHit, vic.hitBy = t, att
	setHP(vic, vic.hp - dmg)
	if not isUlt then
		addUlt(att, dmg * 0.75)
	end
	addUlt(vic, dmg * 0.4)
	Combat.send(vic.session, "Hit", vic.model, att.model, math.max(1, math.floor(dmg)), false, (h.kb or 0) + math.abs(h.up or 0) > 45)

	if vic.hp <= 0 then
		vic.ko = true
		vic.token += 1
		setBlock(vic, false)
		vic.model:SetAttribute("KO", true)
		Combat.refreshSpeed(vic)
		knock(vic, dir * 40 + Vector3.new(0, 24, 0), 0.25)
		Combat.send(vic.session, "KO", vic.model, att.model)
		if Combat.onKO then
			Combat.onKO(vic, att)
		end
		return true
	end
	if vic.boss then
		Combat.poise(vic, dmg)
	elseif t >= vic.armor then
		stun(vic, h.stun or 0.4)
		local kb = (h.kb or 0) / math.sqrt(vic.scale)
		knock(vic, dir * kb + Vector3.new(0, h.up or 0, 0), 0.12 + math.min(kb, 90) / 400)
	end
	return true
end

-- bosses do not flinch; enough damage breaks their poise and opens them up
function Combat.poise(c, amount)
	if now() < c.stun then
		return
	end
	c.poise += amount
	if c.poise >= c.def.poise then
		c.poise = 0
		Combat.send(c.session, "Break", c.model)
		stun(c, 2.6)
	end
end

local function enemiesNear(c, pos: Vector3, r: number)
	local out = {}
	for _, o in Combat.list do
		if o.session == c.session and o.team ~= c.team and not o.ko then
			local d = o.root.Position - pos
			if Vector2.new(d.X, d.Z).Magnitude <= r + 1.2 * o.scale and math.abs(d.Y) < math.max(9, r * 0.8) * math.max(1, o.scale * 0.7) then
				table.insert(out, o)
			end
		end
	end
	return out
end
Combat.enemiesNear = enemiesNear

function Combat.nearest(c, range: number)
	local best, bd = nil, range
	for _, o in Combat.list do
		if o.session == c.session and o.team ~= c.team and not o.ko and not o.gone then
			local d = (o.root.Position - c.root.Position).Magnitude
			if d < bd then
				best, bd = o, d
			end
		end
	end
	return best, bd
end

----------------------------------------------------------------------
-- moves
----------------------------------------------------------------------
local projId = 0
local function projectile(c, pr, dir)
	local n = pr.n or 1
	for i = 1, n do
		projId += 1
		local id = projId
		local ang = math.rad((i - (n + 1) / 2) * (pr.spread or 0))
		local d = (CFrame.Angles(0, ang, 0) * dir).Unit
		local pos = c.root.Position + d * (3 * c.scale)
		pos = Vector3.new(pos.X, c.root.Position.Y - (c.scale - 1) * 1.6, pos.Z)
		Combat.send(c.session, "Proj", id, c.id, pos, d * pr.speed, pr.life, pr.kind, pr.size)
		task.spawn(function()
			local hit = {}
			local t0, last = os.clock(), os.clock()
			while os.clock() - t0 < pr.life and not c.gone and not c.session.over do
				task.wait()
				local t = os.clock()
				pos += d * pr.speed * (t - last)
				last = t
				for _, v in enemiesNear(c, pos, pr.r) do
					if not hit[v] then
						hit[v] = true
						Combat.hurt(c, v, pr, d)
						if not pr.pierce then
							Combat.send(c.session, "ProjEnd", id, pos)
							return
						end
					end
				end
			end
			Combat.send(c.session, "ProjEnd", id, pos)
		end)
	end
end

function Combat.useMove(c, key: string, dir: Vector3, aim: any?)
	local mv = F.move(c.def, key)
	local t = now()
	dir = Util.flat(dir)
	if (c.shield or 0) > 0 then
		c.shield = 0 -- attacking ends spawn protection
		c.model:SetAttribute("Shield", 0)
	end
	c.token += 1
	c.busy = t + mv.lock
	setBlock(c, false)
	if not c.player then
		c.root.CFrame = CFrame.lookAt(c.root.Position, c.root.Position + dir)
	end
	Combat.refreshSpeed(c)
	later(c, mv.lock + 0.02, function()
		Combat.refreshSpeed(c)
	end)
	local isUlt = key == "ult"
	if isUlt then
		-- the cinematic wind-up cannot be interrupted
		c.iframe = math.max(c.iframe, t + (mv.anim2 and mv.anim2.t or 1))
	end
	Combat.send(c.session, "Move", c.model, c.id, key, dir)

	if mv.iframes then
		later(c, mv.iframes.t, function()
			c.iframe = math.max(c.iframe, now() + mv.iframes.dur)
		end)
	end
	if mv.armor then
		c.armor = t + mv.armor
	end
	if mv.lunge and not c.player then
		later(c, mv.lunge.t, function()
			Util.push(c.root, dir * mv.lunge.speed, mv.lunge.dur)
		end)
	end
	if mv.heal then
		later(c, 0.3, function()
			setHP(c, c.hp + mv.heal)
		end)
	end
	if mv.blink or mv.behind then
		local b = mv.blink or mv.behind
		later(c, b.t, function()
			local center = c.session.origin.Position
			local target
			if mv.behind then
				local e = Combat.nearest(c, b.range)
				if e then
					local look = Util.flat(e.root.Position - c.root.Position)
					target = e.root.Position + look * (3.5 + 1.5 * e.scale + c.scale)
					dir = -look
				else
					target = c.root.Position + dir * 14
				end
			else
				target = c.root.Position + dir * b.dist
			end
			local off = Vector3.new(target.X - center.X, 0, target.Z - center.Z)
			local lim = c.session.radius
			if off.Magnitude > lim then
				off = off.Unit * lim
			end
			local p = Vector3.new(center.X + off.X, center.Y + 3 * c.scale + 0.2, center.Z + off.Z)
			local cf = CFrame.lookAt(p, p + dir)
			c.model:PivotTo(cf)
			if c.player then
				Combat.Ev:FireClient(c.player, "Teleport", cf)
			end
		end)
	end
	if mv.pull then
		later(c, mv.pull.t, function()
			local tEnd = now() + mv.pull.dur
			local p = c.root.Position + dir * mv.pull.off
			while now() < tEnd and not c.gone and not c.ko do
				for _, v in enemiesNear(c, p, mv.pull.r) do
					local d = p - v.root.Position
					if d.Magnitude > 4 and not v.boss and now() >= v.iframe then
						knock(v, Util.flat(d) * mv.pull.speed, 0.16)
					end
				end
				task.wait(0.14)
			end
		end)
	end
	if mv.proj then
		later(c, mv.proj.t, function()
			projectile(c, mv.proj, dir)
		end)
	end
	if mv.targeted then
		-- falling strikes on enemy positions, announced by a red circle
		local g = mv.targeted
		for i = 1, g.n do
			later(c, 0.4 + (i - 1) * g.every, function()
				local targets = enemiesNear(c, c.session.origin.Position, 200)
				if #targets == 0 then
					return
				end
				local v = targets[(i - 1) % #targets + 1]
				local jitter = if i % 2 == 0 then Vector3.new(math.random(-14, 14), 0, math.random(-14, 14)) else v.root.AssemblyLinearVelocity * 0.4
				local p = v.root.Position + Vector3.new(jitter.X, 0, jitter.Z)
				p = Vector3.new(p.X, c.session.origin.Position.Y, p.Z)
				Combat.send(c.session, "Strike", c.id, p, g.r, g.delay, g.kind or "rock")
				task.delay(g.delay, function()
					if c.gone or c.session.over then
						return
					end
					for _, e in enemiesNear(c, p, g.r) do
						Combat.hurt(c, e, g, Util.flat(e.root.Position - p))
					end
				end)
			end)
		end
	end
	for _, h in mv.hits or {} do
		later(c, h.t, function()
			local p = c.root.Position + dir * h.off
			local landed = false
			for _, v in enemiesNear(c, p, h.r) do
				local d = if h.off == 0 then Util.flat(v.root.Position - c.root.Position) else dir
				landed = Combat.hurt(c, v, h, d, isUlt) or landed
			end
			if landed and mv.drain then
				setHP(c, c.hp + h.dmg * c.power * mv.drain)
			end
		end)
	end
end

-- requests ------------------------------------------------------------
function Combat.attack(c, dir)
	if not Combat.canAct(c) then
		return false
	end
	local t = now()
	c.combo = if t - c.lastM1 > 1.1 then 1 else c.combo % #c.def.combo + 1
	Combat.useMove(c, "m" .. c.combo, dir)
	c.lastM1 = c.busy
	if c.combo == #c.def.combo then
		c.busy += 0.25
	end
	return true
end

function Combat.skill(c, n: number, dir)
	local mv = c.def.skills[n]
	local t = now()
	if not mv or not Combat.canAct(c) or t < (c.cds[n] or 0) - 0.08 then
		return false
	end
	c.cds[n] = t + mv.cd
	c.combo = 0
	Combat.useMove(c, "s" .. n, dir)
	return true
end

function Combat.ultimate(c, dir)
	if not c.def.ult or c.ult < Config.UltMax or not Combat.canAct(c) then
		return false
	end
	addUlt(c, -Config.UltMax)
	c.combo = 0
	Combat.useMove(c, "ult", dir)
	return true
end

function Combat.block(c, on: boolean)
	if on then
		if Combat.canAct(c) then
			setBlock(c, true)
		end
	else
		setBlock(c, false)
	end
end

function Combat.dash(c, dir)
	local t = now()
	-- dash also cancels the end of an attack, that keeps fights fluid
	if c.ko or c.gone or c.frozen or t < c.stun or t < c.dashAt - 0.08 or t < c.iframe then
		return false
	end
	c.dashAt = t + Config.Dash.cd
	c.token += 1
	c.busy = t + 0.12
	c.iframe = math.max(c.iframe, t + Config.Dash.iframes)
	setBlock(c, false)
	Combat.refreshSpeed(c)
	task.delay(0.15, Combat.refreshSpeed, c)
	if not c.player then
		Util.push(c.root, Util.flat(dir) * Config.Dash.speed, Config.Dash.dur)
	end
	Combat.send(c.session, "Dash", c.model, Util.flat(dir))
	return true
end

-- guard regen
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, c in Combat.list do
			if not c.blocking and c.guard < Config.Block.guard then
				c.guard = math.min(Config.Block.guard, c.guard + Config.Block.regen * 0.5)
			end
		end
	end
end)

return Combat
