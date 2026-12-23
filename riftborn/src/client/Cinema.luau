-- RIFTBORN – camera direction, impact frames, slow motion and map lighting
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Animator = require(script.Parent.Animator)
local Fx = require(script.Parent.Fx)

local Cinema = { target = nil :: any, active = false }
local C3 = Color3.fromRGB

----------------------------------------------------------------------
-- lighting
----------------------------------------------------------------------
local function make(class, parent)
	local o = Lighting:FindFirstChildOfClass(class) or Instance.new(class)
	o.Parent = parent or Lighting
	return o
end
local atmo: any = make("Atmosphere")
local bloom: any = make("BloomEffect")
local rays: any = make("SunRaysEffect")
local grade: any = Instance.new("ColorCorrectionEffect")
grade.Parent = Lighting
local punch: any = Instance.new("ColorCorrectionEffect")
punch.Name = "Impact"
punch.Parent = Lighting
local blur: any = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

local MAPS = {
	Garden = { clock = 16.4, bright = 2.6, ambient = C3(120, 112, 140), out = C3(150, 140, 160), atmo = { 0.26, C3(214, 200, 230), C3(255, 190, 150), 0.6, 1.4 }, bloom = { 0.7, 26, 1.25 }, sat = 0.18, con = 0.08, tint = C3(255, 248, 240) },
	Neon = { clock = 0, bright = 1.6, ambient = C3(70, 60, 120), out = C3(70, 60, 130), atmo = { 0.34, C3(80, 50, 150), C3(255, 40, 160), 0.4, 2.2 }, bloom = { 1.25, 34, 0.95 }, sat = 0.25, con = 0.16, tint = C3(236, 236, 255) },
	Crater = { clock = 18.1, bright = 1.8, ambient = C3(120, 62, 46), out = C3(130, 70, 50), atmo = { 0.42, C3(150, 60, 40), C3(255, 100, 40), 0.5, 2.6 }, bloom = { 1.15, 32, 1.0 }, sat = 0.2, con = 0.16, tint = C3(255, 236, 222) },
	Frost = { clock = 7.2, bright = 2.1, ambient = C3(130, 150, 190), out = C3(150, 170, 205), atmo = { 0.36, C3(196, 218, 246), C3(150, 190, 240), 0.3, 1.9 }, bloom = { 0.6, 26, 1.4 }, sat = 0.05, con = 0.1, tint = C3(238, 246, 255) },
	Citadel = { clock = 0, bright = 1.5, ambient = C3(86, 62, 130), out = C3(80, 60, 130), atmo = { 0.3, C3(90, 50, 150), C3(200, 60, 220), 0.4, 2 }, bloom = { 1.3, 36, 0.95 }, sat = 0.22, con = 0.18, tint = C3(246, 236, 255) },
}
function Cinema.lighting(id: string)
	local m = MAPS[id] or MAPS.Garden
	Lighting.ClockTime = m.clock
	Lighting.Brightness = m.bright
	Lighting.Ambient = m.ambient
	Lighting.OutdoorAmbient = m.out
	atmo.Density, atmo.Color, atmo.Decay, atmo.Glare, atmo.Haze = m.atmo[1], m.atmo[2], m.atmo[3], m.atmo[4], m.atmo[5]
	bloom.Intensity, bloom.Size, bloom.Threshold = m.bloom[1], m.bloom[2], m.bloom[3]
	rays.Intensity, rays.Spread = 0.08, 0.8
	grade.Saturation, grade.Contrast, grade.TintColor = m.sat, m.con, m.tint
end

----------------------------------------------------------------------
-- impact frame: one stark black/white beat, then a flash that settles
----------------------------------------------------------------------
Fx.impact = function(dark)
	if not Fx.flashes then
		return
	end
	punch.Saturation, punch.Contrast, punch.Brightness = -1, 1.6, if dark then -0.35 else 0.12
	task.delay(0.07, function()
		punch.Contrast, punch.Brightness = 0.4, if dark then 0.1 else 0.45
		TweenService:Create(punch, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Saturation = 0, Contrast = 0, Brightness = 0 }):Play()
	end)
end

local shakeP = 0
Fx.shake = function(p)
	shakeP = math.max(shakeP, p * Fx.shakePower)
end

----------------------------------------------------------------------
-- slow motion
----------------------------------------------------------------------
local slowId = 0
function Cinema.slow(scale: number, dur: number)
	slowId += 1
	local id = slowId
	Animator.timeScale, Fx.timeScale = scale, scale
	task.delay(dur, function()
		if id ~= slowId then
			return
		end
		for i = 1, 10 do
			local s = scale + (1 - scale) * i / 10
			Animator.timeScale, Fx.timeScale = s, s
			task.wait(0.025)
		end
	end)
end

----------------------------------------------------------------------
-- shots: list of { dur, function(k) -> CFrame, fov }
----------------------------------------------------------------------
local shotId, current, shotK, shotDur, shotFov = 0, nil :: any, 0, 1, 70
function Cinema.play(shots, onEnd)
	shotId += 1
	local id = shotId
	Cinema.active = true
	task.spawn(function()
		for _, s in shots do
			current, shotK, shotDur, shotFov = s[2], 0, s[1], s[3] or 60
			while shotK < 1 and id == shotId do
				task.wait()
			end
			if id ~= shotId then
				return
			end
		end
		current = nil
		Cinema.active = false
		if onEnd then
			onEnd()
		end
	end)
end
function Cinema.stop()
	shotId += 1
	current = nil
	Cinema.active = false
end

local function ease(k)
	return 1 - (1 - k) ^ 3
end

-- anime ultimate: tight low angle, whip orbit, wide pull back
function Cinema.ultimate(model, total: number)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local s = model:GetAttribute("Scale") or 1
	local cf = CFrame.lookAlong(root.Position, Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z))
	local head = Vector3.new(0, 2.35 * s, 0)
	Cinema.play({
		{ total * 0.42, function(k)
			local e = ease(k)
			return CFrame.lookAt((cf * CFrame.new(2.0 * s - e * 1.1, 0.4 * s + e * 1.2 * s, -5.6 * s + e * 2.1 * s)).Position, cf.Position + head)
		end, 48 },
		{ total * 0.36, function(k)
			local a = math.rad(-120 + 150 * ease(k))
			return CFrame.lookAt((cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.5 * s + k * 2, 8.5 * s)).Position, cf.Position + head * 0.6)
		end, 62 },
		{ total * 0.22, function(k)
			local e = ease(k)
			return CFrame.lookAt((cf * CFrame.new(3 * s, 4 * s + e * 3, 11 * s + e * 7)).Position, (cf * CFrame.new(0, 0, -8)).Position)
		end, 80 },
	})
end

-- boss entrance: feet, slow rise, orbit to face, wide reveal
function Cinema.boss(model, dur: number)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local s = model:GetAttribute("Scale") or 1
	local cf = CFrame.lookAlong(root.Position, Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z))
	Cinema.play({
		{ dur * 0.3, function(k)
			local y = -2.4 * s + ease(k) * 4.4 * s
			return CFrame.lookAt((cf * CFrame.new(1.6 * s, y, -5.5 * s)).Position, (cf * CFrame.new(0, y + 0.4 * s, 0)).Position)
		end, 46 },
		{ dur * 0.34, function(k)
			local a = math.rad(-52 + 74 * k)
			return CFrame.lookAt((cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.7 * s, -5.6 * s)).Position, (cf * CFrame.new(0, 2.2 * s, 0)).Position)
		end, 44 },
		{ dur * 0.36, function(k)
			local e = ease(k)
			return CFrame.lookAt((cf * CFrame.new(-6 * s, -1.2 * s + e * 5, -(12 + e * 16) * s)).Position, (cf * CFrame.new(0, 1 * s, 0)).Position)
		end, 64 },
	})
end

-- opening / versus sweep around the arena centre
function Cinema.sweep(center: Vector3, dur: number)
	Cinema.play({ { dur, function(k)
		local a = math.rad(200 + 95 * k)
		return CFrame.lookAt(center + Vector3.new(math.cos(a) * 46, 24 - k * 13, math.sin(a) * 46), center + Vector3.new(0, 5, 0))
	end, 70 } })
end

function Cinema.victory(model, dur: number)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local s = model:GetAttribute("Scale") or 1
	Cinema.play({ { dur, function(k)
		local cf = CFrame.lookAlong(root.Position, Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z))
		local a = math.rad(-35 + 60 * ease(k))
		return CFrame.lookAt((cf * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.4 * s, -9 * s)).Position, cf.Position + Vector3.new(0, 1.5 * s, 0))
	end, 52 } })
end

function Cinema.blur(size: number, t: number)
	TweenService:Create(blur, TweenInfo.new(t), { Size = size }):Play()
end

----------------------------------------------------------------------
-- final camera pass: shots, lock-on, fov punch, shake
----------------------------------------------------------------------
local fov, tShake = 70, 0
Cinema.fovKick = 0
RunService:BindToRenderStep("RiftbornCamera", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local cam = workspace.CurrentCamera
	local wantFov = 70
	if current then
		shotK = math.min(1, shotK + dt / shotDur)
		cam.CFrame = current(shotK)
		wantFov = shotFov
		fov = wantFov
	elseif Cinema.target then
		-- soft lock-on keeps both fighters on screen
		local char = game:GetService("Players").LocalPlayer.Character
		local a = char and char:FindFirstChild("HumanoidRootPart")
		local b = Cinema.target:FindFirstChild("HumanoidRootPart")
		if a and b and not Cinema.target:GetAttribute("KO") then
			local d = b.Position - a.Position
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 2 then
				local dir = flat.Unit
				local side = Vector3.new(-dir.Z, 0, dir.X)
				local dist = math.clamp(12 + flat.Magnitude * 0.22, 13, 26)
				local pos = a.Position - dir * dist + side * 3 + Vector3.new(0, 5.5 + flat.Magnitude * 0.08, 0)
				local goal = CFrame.lookAt(pos, a.Position:Lerp(b.Position, 0.5) + Vector3.new(0, 1.6, 0))
				cam.CFrame = cam.CFrame:Lerp(goal, 1 - math.exp(-9 * dt))
			end
		else
			Cinema.target = nil
		end
	end
	Cinema.fovKick *= math.exp(-7 * dt)
	fov += (wantFov - fov) * math.min(1, dt * 8)
	cam.FieldOfView = math.clamp(fov + Cinema.fovKick, 30, 110)
	if shakeP > 0.01 then
		tShake += dt * 34
		local p = shakeP * 0.5
		cam.CFrame *= CFrame.new(math.noise(tShake, 0) * p, math.noise(0, tShake) * p, 0) * CFrame.Angles(math.noise(tShake, 9) * p * 0.05, math.noise(9, tShake) * p * 0.05, math.noise(tShake, 5) * p * 0.07)
		shakeP *= math.exp(-5.5 * dt)
	end
end)

return Cinema
