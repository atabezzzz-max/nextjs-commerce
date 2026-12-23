-- RIFTBORN – procedural animator.
-- Layers: stance/gait or clip -> look-at and inertia -> foot planting -> spring cloth -> hitstop.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Anims = require(RS.Shared.Anims)
local F = require(RS.Shared.Fighters)
local Rig = require(RS.Shared.Rig)
local Sculpt = require(RS.Shared.Sculpt)

local Animator = { states = {}, timeScale = 1 }

local function register(model)
	if Animator.states[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	-- wait until every piece has arrived
	local want = model:GetAttribute("Pieces") or 0
	for _ = 1, 60 do
		local n = 0
		for _, d in model:GetChildren() do
			if d:GetAttribute("Loft") then
				n += 1
			end
		end
		if n >= want then
			break
		end
		task.wait(0.05)
	end
	if not model.Parent or Animator.states[model] then
		return
	end
	local joints, base, trails, cloth = {}, {}, {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[d.Name] = d
			base[d.Name] = d.C0
		elseif d:IsA("Trail") and d.Name == "SwingTrail" then
			table.insert(trails, d)
		end
	end
	for _, n in Rig.Order do
		if Rig.Cloth[n] and joints[n] then
			table.insert(cloth, { n = n, kind = Rig.Cloth[n], j = joints[n], x = -0.12, z = 0, vx = 0, vz = 0, first = n == "C1" or n == "H1" or Rig.Cloth[n] == "coat" })
		end
	end
	local def = F.get(model:GetAttribute("Fighter") or "Kairo")
	local stance = Anims.Stance[def.stance]
	Animator.states[model] = {
		model = model, root = root, hum = model:FindFirstChildOfClass("Humanoid"), def = def, stance = stance, joints = joints, base = base, trails = trails, cloth = cloth,
		scale = model:GetAttribute("Scale") or 1, phase = math.random() * 6, amount = 0, cur = Anims.toCFrames(stance), t = math.random() * 5,
		clip = nil, ct = 0, cs = 1, queue = nil, freeze = 0, jolt = 0, trail = false, fwd = 1, side = 0,
		leanX = 0, leanZ = 0, lvX = 0, lvZ = 0, lastLoc = Vector3.zero, look = CFrame.identity, idle = math.random() * 3, lastYaw = nil, air = false, fallV = 0, step = 0,
	}
	task.spawn(function()
		while not Sculpt.ready do
			task.wait(0.1)
		end
		if model.Parent then
			Sculpt.skin(model)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("Fighter"):Connect(function(m)
	task.spawn(register, m)
end)
CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(m)
	Animator.states[m] = nil
end)
for _, m in CollectionService:GetTagged("Fighter") do
	task.spawn(register, m)
end

function Animator.play(model, name: string, speed: number?, queue)
	local s = Animator.states[model]
	local clip = Anims.Clips[name]
	if s and clip then
		s.clip, s.name, s.ct, s.cs, s.queue, s.idle = clip, name, 0, speed or 1, queue, 0
	end
end
function Animator.stop(model)
	local s = Animator.states[model]
	if s then
		s.clip, s.queue, s.name = nil, nil, nil
	end
end
function Animator.freeze(model, dur: number, jolt: number?)
	local s = Animator.states[model]
	if s then
		s.freeze = math.max(s.freeze, dur)
		s.jolt = jolt or 0
	end
end
Animator.onStep = nil :: any -- function(state) on heavy footfalls

-- everyone keeps their eyes on the closest rival
local function rival(s)
	local best, bd = nil, 70
	local team = s.model:GetAttribute("Team")
	for m, o in Animator.states do
		if o ~= s and m:GetAttribute("Team") ~= team and not m:GetAttribute("KO") then
			local d = (o.root.Position - s.root.Position).Magnitude
			if d < bd then
				best, bd = o, d
			end
		end
	end
	return best
end

local QUIET = { ko = true, victory = true, hitA = true, hitB = true, launched = true, land = true, fKnuckles = true, fBlade = true, fShoulder = true, fHop = true, fTwirl = true, fOrbit = true }

local function springCloth(s, dt)
	local vel = s.root.AssemblyLinearVelocity
	for i, c in s.cloth do
		local parent = c.j.Part0
		if parent then
			local gust = math.sin(s.t * 1.7 + i * 0.8) * 1.6 + math.sin(s.t * 3.9 + i * 1.7) * 0.8
			local side = parent.CFrame.RightVector
			-- hangs down, dragged by motion, stirred by wind
			local dir = Vector3.new(0, -1, 0) - Vector3.new(vel.X, vel.Y * 0.8, vel.Z) * 0.034 + side * gust * 0.02 - s.root.CFrame.LookVector * (0.09 + gust * 0.018)
			local l = parent.CFrame:VectorToObjectSpace(dir.Unit)
			local tx = math.atan2(-l.Z, -l.Y)
			local tz = math.atan2(l.X, math.max(0.15, -l.Y))
			if c.kind == "coat" then
				if c.n == "K1" then
					tx, tz = math.clamp(tx, -1.5, -0.05), math.clamp(tz, -0.5, 0.5)
				else
					tx = math.clamp(tx, -1.1, 1.0)
					tz = if c.n == "K2" then math.clamp(tz, -1.0, -0.05) else math.clamp(tz, 0.05, 1.0)
				end
			elseif c.first then
				tx, tz = math.clamp(tx, -1.9, -0.05), math.clamp(tz, -0.7, 0.7)
			else
				tx, tz = math.clamp(tx, -0.8, 0.3), math.clamp(tz, -0.5, 0.5)
			end
			local k, d = if c.first then 95 else 62, if c.first then 11 else 7.5
			c.vx += ((tx - c.x) * k - c.vx * d) * dt
			c.vz += ((tz - c.z) * k - c.vz * d) * dt
			c.x += c.vx * dt
			c.z += c.vz * dt
			c.j.C0 = s.base[c.n] * CFrame.Angles(c.x, 0, c.z)
		end
	end
end

local function step(s, dt)
	local model = s.model
	s.t += dt
	-- hitstop: hold the pose and shake it, this is what makes hits feel heavy
	if s.freeze > 0 then
		s.freeze -= dt
		local j = s.joints.Root
		if j and s.jolt > 0 and s.lastRoot then
			j.C0 = s.base.Root * CFrame.new((math.random() - 0.5) * s.jolt, 0, (math.random() - 0.5) * s.jolt) * s.lastRoot
		end
		return
	end
	local vel = s.root.AssemblyLinearVelocity
	local loc = s.root.CFrame:VectorToObjectSpace(Vector3.new(vel.X, 0, vel.Z))
	local sp = loc.Magnitude
	local ko, victory = model:GetAttribute("KO"), model:GetAttribute("Victory")
	if ko and s.name ~= "ko" then
		Animator.play(model, "ko")
	elseif victory and not s.clip then
		Animator.play(model, "victory")
	end

	local target = math.clamp(sp / (s.def.speed * 0.85), 0, 1)
	s.amount += (target - s.amount) * math.min(1, dt * 11)
	local before = math.sin(s.phase)
	s.phase += dt * (sp / s.scale) * 0.56
	if s.amount > 0.5 and before * math.sin(s.phase) < 0 and Animator.onStep and s.scale > 1.1 then
		Animator.onStep(s)
	end
	if sp > 2 then
		local k = math.min(1, dt * 10)
		s.fwd += (math.clamp(-loc.Z / sp, -1, 1) - s.fwd) * k
		s.side += (math.clamp(loc.X / sp, -1, 1) - s.side) * k
	end
	-- inertia: the body leans into starts, stops and turns, then settles
	local acc = (loc - s.lastLoc) / math.max(dt, 1e-3)
	s.lastLoc = loc
	local yaw = math.atan2(-s.root.CFrame.LookVector.X, -s.root.CFrame.LookVector.Z)
	local turn = if s.lastYaw then (yaw - s.lastYaw + math.pi) % (math.pi * 2) - math.pi else 0
	s.lastYaw = yaw
	local gx = math.clamp(acc.Z * 0.0014, -0.3, 0.3)
	local gz = math.clamp(-acc.X * 0.0012, -0.24, 0.24) + math.clamp(turn / math.max(dt, 1e-3) * 0.02 * s.amount, -0.26, 0.26)
	s.lvX += ((gx - s.leanX) * 120 - s.lvX * 15) * dt
	s.lvZ += ((gz - s.leanZ) * 120 - s.lvZ * 15) * dt
	s.leanX += s.lvX * dt
	s.leanZ += s.lvZ * dt

	local st = s.hum and s.hum:GetState()
	local inAir = (st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping) and math.abs(vel.Y) > 5
	if inAir then
		s.air, s.fallV = true, math.min(s.fallV, vel.Y)
	elseif s.air then
		s.air = false
		if s.fallV < -26 and not s.clip then
			Animator.play(model, "land")
		end
		s.fallV = 0
	end

	local pose, rate
	if s.clip then
		s.ct += dt * s.cs
		if s.queue and s.ct >= s.queue.t * s.cs then
			local q = s.queue
			Animator.play(model, q.name, q.speed)
		elseif s.ct >= s.clip.len then
			s.clip, s.name = nil, nil
		elseif QUIET[s.name] and string.sub(s.name, 1, 1) == "f" and s.amount > 0.25 then
			s.clip, s.name = nil, nil -- moving cancels a flourish
		end
	end
	local attacking = s.clip ~= nil and not QUIET[s.name]
	if s.clip then
		pose = Anims.sample(s.clip, s.ct, s.stance)
		rate = if attacking then 60 else 22
	elseif model:GetAttribute("Block") then
		pose = {}
		for _, j in Anims.JointNames do
			pose[j] = Anims.Block[j] or s.stance[j]
		end
		rate = 30
		s.idle = 0
	else
		pose = Anims.locomotion(s.stance, s.phase, s.amount, s.t, s.fwd, s.side, s.def.floaty, s.def.gait)
		rate = 15
		if inAir then
			local a = if vel.Y > 0 then Anims.Air.up else Anims.Air.down
			for _, j in Anims.JointNames do
				pose[j] = a[j] or pose[j]
			end
			rate = 12
		end
		-- standing still for a while: show some attitude
		s.idle = if s.amount < 0.1 and not inAir then s.idle + dt else 0
		if s.idle > 6 + (s.phase % 3) and s.def.flourish and not model:GetAttribute("Frozen") then
			Animator.play(model, s.def.flourish)
		end
	end

	local trail = attacking and s.clip ~= nil and s.ct > s.clip.keys[1].t * 0.7 and s.ct < s.clip.len * 0.75
	if trail ~= s.trail then
		s.trail = trail
		for _, tr in s.trails do
			tr.Enabled = trail
		end
	end

	local want = Anims.toCFrames(pose)
	want.Root = want.Root * CFrame.Angles(s.leanX, 0, s.leanZ)
	if not ko and not attacking then
		local r = rival(s)
		local goal = CFrame.identity
		if r then
			local d = s.root.CFrame:PointToObjectSpace(r.root.Position + Vector3.new(0, 1.8 * r.scale, 0)) - Vector3.new(0, 2.1 * s.scale, 0)
			local y = math.atan2(-d.X, -d.Z)
			if math.abs(y) < 1.9 then
				local _, by = (want.Root * want.Waist * want.Neck):ToEulerAnglesYXZ()
				goal = CFrame.Angles(math.clamp(math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude), -0.5, 0.5), math.clamp(y - by, -0.95, 0.95), 0)
			end
		end
		s.look = s.look:Lerp(goal, math.min(1, dt * 7))
		want.Neck = want.Neck * s.look
	else
		s.look = s.look:Lerp(CFrame.identity, math.min(1, dt * 10))
	end

	local k = 1 - math.exp(-rate * dt)
	local cur = s.cur
	for _, name in Anims.JointNames do
		local w = want[name]
		cur[name] = if attacking and (name == "Root" or name == "Weapon" or name == "Weapon2") then w else cur[name]:Lerp(w, k)
	end
	local final = {}
	for n, c in cur do
		final[n] = c
	end
	Anims.solve(final, Rig.footHeight, not inAir)
	for name, m in s.joints do
		local c = final[name]
		if c then
			local cf = if s.scale == 1 then c else CFrame.new(c.Position * s.scale) * c.Rotation
			m.C0 = s.base[name] * cf
			if name == "Root" then
				s.lastRoot = cf
			end
		end
	end
	springCloth(s, math.min(dt, 1 / 40))
end

RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.05) * Animator.timeScale
	for model, s in Animator.states do
		if model.Parent then
			step(s, dt)
		end
	end
end)

return Animator
