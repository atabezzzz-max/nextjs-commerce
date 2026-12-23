-- RIFTBORN – procedural animator: blends stance, locomotion and attack clips on every fighter
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Anims = require(RS.Shared.Anims)
local F = require(RS.Shared.Fighters)

local Animator = { states = {}, timeScale = 1, onStep = nil :: any }

local function register(model)
	if Animator.states[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local joints, base, trails = {}, {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[d.Name] = d
			base[d.Name] = d.C0
		elseif d:IsA("Trail") and d.Name == "SwingTrail" then
			table.insert(trails, d)
		end
	end
	local def = F.get(model:GetAttribute("Fighter") or "Kairo")
	Animator.states[model] = {
		model = model, root = root, hum = model:FindFirstChildOfClass("Humanoid"), def = def, stance = Anims.Stance[def.stance], joints = joints, base = base, trails = trails,
		scale = model:GetAttribute("Scale") or 1, phase = math.random() * 6, amount = 0, cur = Anims.toCFrames(Anims.Stance[def.stance]), t = math.random() * 5,
		clip = nil, ct = 0, cs = 1, queue = nil, freeze = 0, jolt = 0, air = 0, trail = false, fwd = 1, side = 0,
	}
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
		s.clip, s.name, s.ct, s.cs, s.queue = clip, name, 0, speed or 1, queue
	end
end

function Animator.stop(model)
	local s = Animator.states[model]
	if s then
		s.clip, s.queue = nil, nil
	end
end

function Animator.freeze(model, dur: number, jolt: number?)
	local s = Animator.states[model]
	if s then
		s.freeze = math.max(s.freeze, dur)
		s.jolt = jolt or 0
	end
end

local function step(s, dt)
	local model = s.model
	s.t += dt
	-- hitstop: hold the pose and shake it, this is what makes hits feel heavy
	if s.freeze > 0 then
		s.freeze -= dt
		local j = s.joints.Root
		if j and s.jolt > 0 then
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

	local target = math.clamp(sp / (s.def.speed * 0.8), 0, 1)
	s.amount += (target - s.amount) * math.min(1, dt * 12)
	s.phase += dt * (sp / s.scale) * 0.62
	if sp > 2 then
		local k = math.min(1, dt * 10)
		s.fwd += (math.clamp(-loc.Z / sp, -1, 1) - s.fwd) * k
		s.side += (math.clamp(loc.X / sp, -1, 1) - s.side) * k
	end

	local pose, rate
	if s.clip then
		s.ct += dt * s.cs
		if s.queue and s.ct >= s.queue.t * s.cs then
			local q = s.queue
			Animator.play(model, q.name, q.speed)
		elseif s.ct >= s.clip.len then
			s.clip, s.name = nil, nil
		end
	end
	if s.clip then
		pose = Anims.sample(s.clip, s.ct, s.stance)
		rate = 38
	elseif model:GetAttribute("Block") then
		pose = {}
		for _, j in Anims.JointNames do
			pose[j] = Anims.Block[j] or s.stance[j]
		end
		rate = 30
	else
		pose = Anims.locomotion(s.stance, s.phase, s.amount, s.t, s.fwd, s.side, s.def.floaty)
		rate = 16
		local st = s.hum and s.hum:GetState()
		if (st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping) and math.abs(vel.Y) > 6 then
			local a = if vel.Y > 0 then Anims.Air.up else Anims.Air.down
			for _, j in Anims.JointNames do
				pose[j] = a[j] or pose[j]
			end
			rate = 13
		end
	end

	local trail = s.clip ~= nil and s.name ~= "ko" and s.name ~= "victory" and s.name ~= "hitA" and s.name ~= "hitB" and s.name ~= "launched" and s.ct > s.clip.keys[1].t * 0.7 and s.ct < s.clip.len * 0.75
	if trail ~= s.trail then
		s.trail = trail
		for _, tr in s.trails do
			tr.Enabled = trail
		end
	end

	local k = 1 - math.exp(-rate * dt)
	local want = Anims.toCFrames(pose)
	for name, m in s.joints do
		local w = want[name]
		if w then
			local c = s.cur[name]:Lerp(w, k)
			-- fast spins must not be smoothed the short way round
			if name == "Root" and s.clip then
				c = w
			end
			s.cur[name] = c
			local cf = if s.scale == 1 then c else CFrame.new(c.Position * s.scale) * c.Rotation
			m.C0 = s.base[name] * cf
			if name == "Root" then
				s.lastRoot = cf
			end
		end
	end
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
