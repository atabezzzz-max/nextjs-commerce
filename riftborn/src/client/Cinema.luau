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

local clouds: any = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Parent = workspace.Terrain

-- clean daylight; ultimates pull it down to night
local DAY = { clock = 13.4, bright = 2.4, ambient = C3(118, 124, 140), out = C3(134, 142, 160), dens = 0.24, col = C3(200, 220, 246), decay = C3(130, 160, 206), haze = 1.1, bloom = 0.9, thr = 1.05, sat = 0.12, con = 0.08, tint = C3(255, 255, 255), exp = 0, cloud = C3(255, 255, 255) }
local function apply(m, t: number)
	local ti = TweenInfo.new(t, Enum.EasingStyle.Quad)
	TweenService:Create(Lighting, ti, { Brightness = m.bright, Ambient = m.ambient, OutdoorAmbient = m.out, ExposureCompensation = m.exp }):Play()
	TweenService:Create(atmo, ti, { Density = m.dens, Color = m.col, Decay = m.decay, Haze = m.haze }):Play()
	TweenService:Create(bloom, ti, { Intensity = m.bloom, Threshold = m.thr }):Play()
	TweenService:Create(grade, ti, { Saturation = m.sat, Contrast = m.con, TintColor = m.tint }):Play()
	TweenService:Create(clouds, ti, { Color = m.cloud }):Play()
	Lighting.ClockTime = m.clock
end
function Cinema.lighting()
	bloom.Size = 30
	rays.Intensity, rays.Spread = 0.05, 0.7
	clouds.Cover, clouds.Density = 0.52, 0.6
	atmo.Glare = 0
	apply(DAY, 0.01)
end

-- the sky goes dark in the fighter's colour so the energy is all you see
local dimId = 0
Fx.dim = function(c: Color3, dur: number)
	dimId += 1
	local id = dimId
	local K0 = Color3.new(0, 0, 0)
	apply({ clock = 0, bright = 0.7, ambient = c:Lerp(K0, 0.72), out = c:Lerp(K0, 0.76), dens = 0.42, col = c:Lerp(K0, 0.72), decay = c:Lerp(K0, 0.35), haze = 2.6, bloom = 1.15, thr = 0.95, sat = 0.3, con = 0.24, tint = c:Lerp(Color3.new(1, 1, 1), 0.82), exp = -0.35, cloud = c:Lerp(K0, 0.6) }, 0.18)
	task.delay(dur, function()
		if id == dimId then
			apply(DAY, 0.7)
		end
	end)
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
