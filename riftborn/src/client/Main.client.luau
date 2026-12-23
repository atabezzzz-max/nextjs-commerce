-- RIFTBORN – client: input, prediction and reactions to server events
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Config = require(RS.Shared.Config)
local F = require(RS.Shared.Fighters)
local Util = require(RS.Shared.Util)
local Animator = require(script.Parent.Animator)
local Fx = require(script.Parent.Fx)
local Cinema = require(script.Parent.Cinema)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local Remotes = RS:WaitForChild("Remotes")
local Ev, Act = Remotes:WaitForChild("Ev"), Remotes:WaitForChild("Act")
UI.send = function(kind, a)
	Act:FireServer(kind, a)
end

local char, root, hum, def = nil :: any, nil :: any, nil :: any, nil :: any
local busy, combo, lastM1, dashAt, holding, blocking = 0, 0, 0, 0, false, false
local cds = {}
local predicted = {} -- [key] = time, so the server echo is not played twice
local session = "lobby"

local function onChar(c)
	char = c
	if not c then
		return
	end
	root = c:WaitForChild("HumanoidRootPart", 8)
	hum = c:WaitForChild("Humanoid", 8)
	if not root or not hum or char ~= c then
		return
	end
	def = F.get(c:GetAttribute("Fighter") or "Kairo")
	busy, combo, lastM1, dashAt, holding, blocking = 0, 0, 0, 0, false, false
	cds = {}
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	workspace.CurrentCamera.CameraSubject = hum
	UI.bind(c)
end
player.CharacterAdded:Connect(onChar)
if player.Character then
	task.spawn(onChar, player.Character)
end

----------------------------------------------------------------------
-- actions
----------------------------------------------------------------------
local function free(slack)
	return char and char.Parent and root and not UI.menuOpen and not char:GetAttribute("KO") and not char:GetAttribute("Frozen") and not Cinema.active and workspace:GetServerTimeNow() >= (char:GetAttribute("Stun") or 0) and os.clock() >= busy - (slack or 0)
end

local function nearest(range)
	local best, bd = nil, range
	local cam = workspace.CurrentCamera.CFrame.LookVector
	for _, m in CollectionService:GetTagged("Fighter") do
		if m ~= char and m:GetAttribute("Team") ~= char:GetAttribute("Team") and not m:GetAttribute("KO") then
			local r = m:FindFirstChild("HumanoidRootPart")
			if r then
				local d = r.Position - root.Position
				-- prefer what the player looks at
				local score = d.Magnitude * (1.4 - 0.4 * Util.flat(d):Dot(Util.flat(cam)))
				if d.Magnitude < range and score < bd then
					best, bd = m, score
				end
			end
		end
	end
	return best
end

local function aim(range)
	local t = if Cinema.target and Cinema.target.Parent then Cinema.target else nearest(range)
	if t then
		local r = t:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - root.Position).Magnitude < range * 1.6 then
			return Util.flat(r.Position - root.Position)
		end
	end
	if hum.MoveDirection.Magnitude > 0.1 then
		return Util.flat(hum.MoveDirection)
	end
	return Util.flat(workspace.CurrentCamera.CFrame.LookVector)
end

local function playMove(model, id, key, dir)
	local d = F.get(id)
	local mv = F.move(d, key)
	if not mv then
		return
	end
	Animator.play(model, mv.anim, mv.animSpeed, mv.anim2 and { t = mv.anim2.t, name = mv.anim2[1], speed = 1 / mv.anim2[2] })
	Fx.move(model, id, key, dir)
	UI.sound(if d.look.weapon and d.look.weapon ~= "orbs" then "swordslash.wav" else "swordlunge.wav", 0.35, 0.9 + math.random() * 0.25)
	if key == "ult" then
		local mine = model == char
		UI.cutin(id, mv.name, mine or model:GetAttribute("Rank") == "boss")
		if mine then
			UI.letterbox(true)
			Cinema.ultimate(model, mv.anim2.t)
			task.delay(mv.anim2.t, UI.letterbox, false)
		end
	end
end

local function perform(key, dir)
	local mv = F.move(def, key)
	busy = os.clock() + mv.lock
	predicted[key] = os.clock()
	root.CFrame = CFrame.lookAlong(root.Position, dir)
	hum.AutoRotate = false
	local c = char
	task.delay(mv.lock * 0.92, function()
		if char == c and hum and os.clock() >= busy - 0.12 then
			hum.AutoRotate = true
		end
	end)
	playMove(char, def and char:GetAttribute("Fighter"), key, dir)
	if mv.lunge then
		task.delay(mv.lunge.t, function()
			if char == c and root and workspace:GetServerTimeNow() >= (c:GetAttribute("Stun") or 0) then
				local sp = mv.lunge.speed
				-- do not run through someone standing right in front
				local t = nearest(12)
				local r = t and t:FindFirstChild("HumanoidRootPart")
				if string.sub(key, 1, 1) == "m" and r and (r.Position - root.Position).Magnitude < 4.5 then
					sp *= 0.15
				end
				Util.push(root, dir * sp, mv.lunge.dur)
			end
		end)
	end
	if mv.float then
		task.delay(0.1, function()
			if char == c and root then
				local bv = Instance.new("LinearVelocity")
				local a = root:FindFirstChild("PushAtt") or Instance.new("Attachment")
				a.Name = "PushAtt"
				a.Parent = root
				bv.Attachment0 = a
				bv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
				bv.LineDirection = Vector3.yAxis
				bv.LineVelocity = 7
				bv.MaxForce = 1e6
				bv.Parent = root
				task.delay(mv.float * 0.5, function()
					bv.LineVelocity = 0
				end)
				task.delay(mv.float, bv.Destroy, bv)
			end
		end)
	end
end

local do_ = {}
function do_.attack()
	if not free() or blocking then
		return
	end
	local t = os.clock()
	combo = if t - lastM1 > 1.1 then 1 else combo % #def.combo + 1
	local dir = aim(20)
	perform("m" .. combo, dir)
	lastM1 = busy
	if combo == #def.combo then
		busy += 0.25
	end
	Act:FireServer("Attack", dir)
end
function do_.skill(n)
	if not free() or blocking or os.clock() < (cds[n] or 0) then
		return
	end
	local mv = def.skills[n]
	cds[n] = os.clock() + mv.cd
	UI.setCooldown(n, mv.cd)
	combo = 0
	local dir = aim(45)
	perform("s" .. n, dir)
	Act:FireServer("Skill", dir, n)
end
function do_.ult()
	if not free() or blocking or (char:GetAttribute("Ult") or 0) < Config.UltMax then
		return
	end
	combo = 0
	local dir = aim(45)
	perform("ult", dir)
	Act:FireServer("Ult", dir)
end
function do_.dash()
	local t = os.clock()
	if t < dashAt or not free(10) then
		return
	end
	local dir = if hum.MoveDirection.Magnitude > 0.1 then Util.flat(hum.MoveDirection) else Util.flat(root.CFrame.LookVector)
	dashAt = t + Config.Dash.cd
	UI.setCooldown(4, Config.Dash.cd)
	busy = t + 0.12
	hum.AutoRotate = true
	predicted.dash = t
	Util.push(root, dir * Config.Dash.speed, Config.Dash.dur)
	root.CFrame = CFrame.lookAlong(root.Position, dir)
	Animator.play(char, "dash")
	Fx.K.after({ model = char, c = def.color, c2 = def.color2, s = 1, cf = root.CFrame }, { n = 4, dur = 0.16 })
	Cinema.fovKick = 9
	Act:FireServer("Dash", dir)
end
function do_.block(on)
	if on and not free() then
		return
	end
	if blocking ~= on then
		blocking = on
		Act:FireServer("Block", on)
	end
end
function do_.emote()
	if free() and hum.MoveDirection.Magnitude < 0.1 then
		Animator.play(char, def.flourish)
		Act:FireServer("Emote")
	end
end
function do_.lock()
	if Cinema.target then
		Cinema.target = nil
	elseif char and root then
		Cinema.target = nearest(120)
	end
end

RunService.Heartbeat:Connect(function()
	if holding then
		do_.attack()
	end
end)

----------------------------------------------------------------------
-- input
----------------------------------------------------------------------
local KEYS = {
	[Enum.KeyCode.One] = function() do_.skill(1) end, [Enum.KeyCode.Two] = function() do_.skill(2) end, [Enum.KeyCode.Three] = function() do_.skill(3) end,
	[Enum.KeyCode.ButtonX] = function() do_.attack() end, [Enum.KeyCode.ButtonY] = function() do_.skill(1) end, [Enum.KeyCode.ButtonB] = function() do_.dash() end, [Enum.KeyCode.ButtonR1] = function() do_.skill(2) end, [Enum.KeyCode.ButtonL1] = function() do_.skill(3) end, [Enum.KeyCode.ButtonR2] = function() do_.ult() end, [Enum.KeyCode.ButtonR3] = function() do_.lock() end,
	[Enum.KeyCode.Q] = function() do_.dash() end, [Enum.KeyCode.G] = function() do_.ult() end, [Enum.KeyCode.R] = function() do_.lock() end,
	[Enum.KeyCode.B] = function() do_.emote() end, [Enum.KeyCode.DPadDown] = function() do_.emote() end,
	[Enum.KeyCode.F] = function() do_.block(true) end, [Enum.KeyCode.ButtonL2] = function() do_.block(true) end,
}
UIS.InputBegan:Connect(function(i, processed)
	if processed then
		return
	end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
	elseif KEYS[i.KeyCode] then
		KEYS[i.KeyCode]()
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = false
	elseif i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2 then
		do_.block(false)
	end
end)
UI.touchButtons(function(kind, v)
	if kind == "Attack" then
		holding = v
	elseif kind == "Skill" then
		do_.skill(v)
	elseif kind == "Dash" then
		do_.dash()
	elseif kind == "Block" then
		do_.block(v)
	elseif kind == "Ult" then
		do_.ult()
	elseif kind == "Lock" then
		do_.lock()
	elseif kind == "Jump" and hum then
		hum.Jump = true
	end
end)
UI.onMenu = function(open)
	Cinema.blur(if open then 14 else 0, 0.25)
	holding = false
end

----------------------------------------------------------------------
-- fighters: anime outline, hit flash, auras
----------------------------------------------------------------------
local outlines = {}
local function outline(m)
	if outlines[m] then
		return
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.FillColor = Color3.new(1, 1, 1)
	-- thin rim light in the fighter's colour keeps dark gear readable
	h.OutlineColor = F.get(m:GetAttribute("Fighter") or "Kairo").color:Lerp(Color3.new(0, 0, 0), 0.25)
	h.OutlineTransparency = 0.45
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
	outlines[m] = h
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(outline)
CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(m)
	outlines[m] = nil
	if Cinema.target == m then
		Cinema.target = nil
	end
end)
for _, m in CollectionService:GetTagged("Fighter") do
	outline(m)
end
local function flash(m, color, t)
	local h = outlines[m]
	if h then
		h.FillColor, h.FillTransparency = color, 0.15
		task.delay(t, function()
			h.FillTransparency = 1
		end)
	end
end

local auraColor = {}
for _, a in Config.Auras do
	auraColor[a.key] = a.color
end
local auraT = 0
RunService.Heartbeat:Connect(function(dt)
	auraT += dt
	if auraT < 0.12 then
		return
	end
	auraT = 0
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, m in CollectionService:GetTagged("Fighter") do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - cam).Magnitude < 90 and not m:GetAttribute("KO") then
			local c = auraColor[m:GetAttribute("Aura") or ""]
			local s = m:GetAttribute("Scale") or 1
			if m:GetAttribute("Phase") == 2 then
				c = F.get(m:GetAttribute("Fighter")).color
			elseif not c and (m:GetAttribute("Ult") or 0) >= Config.UltMax then
				c = F.get(m:GetAttribute("Fighter")).color
			end
			if m:GetAttribute("Rank") ~= "minion" then
				-- dark mist rolling off the boots
				Fx.particles(r.Position - Vector3.new(0, 2.7 * s, 0), { tex = "smoke", n = 1, c0 = F.get(m:GetAttribute("Fighter")).color:Lerp(Color3.new(0, 0, 0), 0.72), size = 1.6 * s, size1 = 4 * s, speed = 2.4, life = 1.5, t0 = 0.55, glow = 0.15, spread = Vector2.new(80, 80) })
			end
			if c then
				Fx.particles(r.Position - Vector3.new(0, 2 * s, 0), { tex = "fire", n = 3, c0 = c:Lerp(Color3.new(1, 1, 1), 0.4), c1 = c, size = 2.6 * s, speed = 7 * s, life = 0.6, t0 = 0.45, spread = Vector2.new(35, 35), acc = Vector3.new(0, 9, 0) })
			end
		end
	end
end)

----------------------------------------------------------------------
-- animated map decoration
----------------------------------------------------------------------
local deco = {}
CollectionService:GetInstanceAddedSignal("Deco"):Connect(function(p)
	deco[p] = { cf = p.CFrame, a = p:GetAttribute("Deco"), t = p.Transparency, s = math.random() * 6 }
end)
CollectionService:GetInstanceRemovedSignal("Deco"):Connect(function(p)
	deco[p] = nil
end)
for _, p in CollectionService:GetTagged("Deco") do
	deco[p] = { cf = p.CFrame, a = p:GetAttribute("Deco"), t = p.Transparency, s = math.random() * 6 }
end
local arenaCenter = Vector3.new(0, 200, 0)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for p, d in deco do
		if (d.cf.Position - arenaCenter).Magnitude < 500 then
			if d.a == "float" then
				p.CFrame = (d.cf + Vector3.new(0, math.sin(t * 0.7 + d.s) * 1.6, 0)) * CFrame.Angles(0, t * 0.12, 0)
			elseif d.a == "spin" then
				local c = CFrame.new(arenaCenter)
				p.CFrame = c * CFrame.Angles(0, t * 0.35, 0) * c:ToObjectSpace(d.cf)
			elseif d.a == "pulse" and p.Material == Enum.Material.Neon then
				p.Transparency = math.clamp(d.t + 0.18 + math.sin(t * 2.6 + d.s) * 0.18, 0, 1)
			end
		end
	end
end)

----------------------------------------------------------------------
-- server events
----------------------------------------------------------------------
local on = {}
function on.Data(d)
	UI.setData(d)
end
on.Toast = UI.toast
on.Queue = UI.queue
on.Result = UI.result
on.Unlocked = UI.unlocked
function on.OpenStory()
	UI.show("story")
end
function on.Map(id, kind)
	UI.fade()
	session = kind
	Cinema.stop()
	Cinema.target = nil
	Animator.timeScale, Fx.timeScale = 1, 1
	Cinema.lighting(id)
	UI.letterbox(false)
	UI.mode(kind)
	-- wait for the new character to know where the arena is
	task.spawn(function()
		local old = char
		for _ = 1, 100 do
			task.wait(0.1)
			if char and char ~= old and root then
				break
			end
		end
		if root then
			arenaCenter = Vector3.new(math.round(root.Position.X / 1400) * 1400, 200, 0)
		end
	end)
end
function on.Move(model, id, key, dir)
	if not model or not model.Parent then
		return
	end
	if model == char and predicted[key] and os.clock() - predicted[key] < 0.8 then
		predicted[key] = nil
		return
	end
	playMove(model, id, key, dir)
end
function on.Emote(model)
	if model and model ~= char then
		Animator.play(model, F.get(model:GetAttribute("Fighter")).flourish)
	end
end
Animator.onStep = function(s)
	-- heavy fighters are felt before they are seen
	local d = (s.root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
	if s.scale > 1.4 and d < 70 then
		Fx.shake(0.16 * s.scale * (1 - d / 70))
		Fx.particles(s.root.Position - Vector3.new(0, 3 * s.scale, 0), { tex = "smoke", n = 5, c0 = Color3.fromRGB(120, 112, 118), size = s.scale, size1 = 3 * s.scale, speed = 8, life = 0.7, t0 = 0.6, glow = 0, spread = Vector2.new(180, 10) })
	end
end
function on.Dash(model, dir)
	if not model or model == char then
		return
	end
	Animator.play(model, "dash")
	local d = F.get(model:GetAttribute("Fighter"))
	local r = model:FindFirstChild("HumanoidRootPart")
	if r then
		Fx.K.after({ model = model, c = d.color, c2 = d.color2, s = 1, cf = r.CFrame }, { n = 4, dur = 0.16 })
	end
end
function on.Hit(vic, att, dmg, blocked, heavy)
	if not vic or not vic.Parent then
		return
	end
	local a = att and F.get(att:GetAttribute("Fighter")) or F.List.Kairo
	local r = vic:FindFirstChild("HumanoidRootPart")
	Fx.hit(vic, att, a.color, a.color2, dmg, blocked, heavy)
	if r then
		UI.damage(r.Position, dmg, blocked, heavy, vic == char)
	end
	if not blocked then
		flash(vic, if vic == char then Color3.fromRGB(255, 90, 90) else Color3.new(1, 1, 1), 0.07)
		if vic:GetAttribute("Rank") ~= "boss" then
			Animator.play(vic, if heavy then "launched" elseif math.random() < 0.5 then "hitA" else "hitB")
			if vic == char then
				busy = 0
				hum.AutoRotate = true
				blocking = false
			end
		end
		local stop = if heavy then 0.11 else 0.055
		Animator.freeze(vic, stop, if heavy then 0.5 else 0.28)
		if att then
			Animator.freeze(att, stop * 0.8, 0)
		end
		UI.sound(if heavy then "Rocket shot.wav" else "hit.wav", 0.35, 0.9 + math.random() * 0.3)
	else
		UI.sound("snap.wav", 0.3)
	end
	if att == char or vic == char then
		Fx.shake(if blocked then 0.12 elseif heavy then 0.85 else 0.3)
		if heavy then
			Cinema.fovKick = -8
		end
	end
	if att == char and not blocked then
		UI.combo(dmg)
	end
end
function on.Parry(vic, att)
	local r = vic and vic:FindFirstChild("HumanoidRootPart")
	if r then
		local x = { cf = CFrame.lookAlong(r.Position - Vector3.new(0, 3, 0), r.CFrame.LookVector), c = Color3.fromRGB(150, 220, 255), c2 = Color3.new(1, 1, 1), s = 1 }
		Fx.K.ring(x, { size = 18, vertical = true, off = 2 })
		Fx.K.spark(r.Position, Color3.fromRGB(150, 220, 255), 26, 60)
		flash(vic, Color3.fromRGB(150, 220, 255), 0.15)
		UI.sound("unsheath.wav", 0.7, 1.4)
	end
	if vic == char or att == char then
		UI.banner(if vic == char then "PARRY!" else "PARRIED!", Color3.fromRGB(120, 210, 255), 0.45)
		Fx.shake(0.7)
		Cinema.slow(0.3, 0.18)
	end
	if att == char then
		Animator.play(att, "hitA")
		busy = 0
	end
end
function on.Break(vic)
	local r = vic and vic:FindFirstChild("HumanoidRootPart")
	if r then
		local s = vic:GetAttribute("Scale") or 1
		Fx.K.burst({ cf = CFrame.new(r.Position - Vector3.new(0, 3 * s, 0)), c = Color3.fromRGB(255, 220, 90), c2 = Color3.new(1, 1, 1), s = s }, { size = 9 * s })
		Animator.play(vic, "hitB", 0.35)
		UI.toast(if vic == char then "GUARD BROKEN!" else (vic:GetAttribute("Display") or "Enemy") .. " IS STUNNED!", Color3.fromRGB(255, 220, 90))
	end
	if vic == char then
		blocking = false
		busy = 0
	end
end
function on.Knock(vel, dur)
	if root then
		hum.AutoRotate = true
		Util.push(root, vel, dur)
	end
end
function on.Teleport(cf)
	if root then
		root.CFrame = cf
		root.AssemblyLinearVelocity = Vector3.zero
	end
end
on.Proj = Fx.projectile
on.ProjEnd = Fx.projectileEnd
on.Strike = Fx.strike
function on.KO(vic, att)
	if not vic then
		return
	end
	Animator.play(vic, "ko")
	local big = vic:GetAttribute("Rank") == "boss" or session == "pvp"
	if big then
		Cinema.slow(0.22, 0.85)
		if Fx.impact then
			Fx.impact(false)
		end
		Fx.shake(1.6)
		Cinema.fovKick = -16
		UI.banner(if vic:GetAttribute("Rank") == "boss" then "BOSS DEFEATED" else "K.O.", Color3.fromRGB(255, 70, 60), 1.5)
		UI.stopTimer()
		local r = vic:FindFirstChild("HumanoidRootPart")
		if r and vic:GetAttribute("Rank") == "boss" then
			local d = F.get(vic:GetAttribute("Fighter"))
			Fx.K.nova({ cf = CFrame.new(r.Position - Vector3.new(0, 3, 0)), c = d.color, c2 = d.color2, s = 1 }, { r = 26 })
			UI.setBoss(nil)
		end
	elseif vic == char then
		UI.banner("DOWN", Color3.fromRGB(255, 70, 60), 1.4, "Your allies fight on")
	end
end
function on.Phase(model, id)
	local d = F.get(id)
	Animator.play(model, "roar")
	UI.banner("PHASE 2", d.color, 1.1)
	Fx.shake(1.6)
	local r = model:FindFirstChild("HumanoidRootPart")
	if r then
		local s = model:GetAttribute("Scale") or 1
		local x = { cf = CFrame.lookAlong(r.Position - Vector3.new(0, 3 * s, 0), r.CFrame.LookVector), c = d.color, c2 = d.color2, s = s, model = model }
		task.delay(0.45, function()
			Fx.K.nova(x, { r = 24 })
			Fx.K.ring(x, { size = 70 })
			Fx.K.crack(x, { r = 20 })
			Fx.K.flash(x, {})
		end)
	end
end
function on.Versus(a, na, b, nb)
	UI.versus(a, na, b, nb)
	UI.sound("electronicpingshort.wav", 0.5, 0.5)
end
function on.Round(n, s1, s2, ma, mb, time)
	task.wait(0.15)
	if not ma or not mb then
		return
	end
	UI.setVersus(ma, mb, s1, s2, time)
	Cinema.target = if ma == char then mb else ma
	Cinema.sweep((ma:GetPivot().Position + mb:GetPivot().Position) / 2 - Vector3.new(0, 3, 0), 1.9)
	UI.letterbox(true)
	task.delay(1.9, UI.letterbox, false)
	-- both fighters show off before the bell
	for i, m in { ma, mb } do
		task.delay(i * 0.25, function()
			local d = F.get(m:GetAttribute("Fighter") or "Kairo")
			Animator.play(m, d.flourish, 1.15)
		end)
	end
	task.wait(0.4)
	UI.banner(if s1 == Config.RoundsToWin - 1 and s2 == s1 then "FINAL ROUND" else "ROUND " .. n, Color3.fromRGB(255, 200, 80), 1.2)
end
function on.Fight()
	UI.banner("FIGHT!", Color3.fromRGB(255, 80, 60), 0.6)
	UI.startTimer(Config.RoundTime)
	Fx.shake(0.6)
	UI.sound("swordlunge.wav", 0.7, 0.6)
end
function on.RoundEnd(win)
	if win and win.Parent then
		Cinema.victory(win, 2.4)
		UI.letterbox(true)
		task.delay(2.4, UI.letterbox, false)
	end
end
function on.Chapter(title, name, lines)
	task.wait(0.5)
	UI.letterbox(true)
	Cinema.sweep(arenaCenter, 1.1 + #lines * 2.4)
	UI.banner(name, Color3.fromRGB(190, 110, 255), 1.7, title)
	task.wait(1.5)
	for _, l in lines do
		UI.caption(l, 2.2)
		task.wait(2.3)
	end
	UI.letterbox(false)
end
function on.Wave(n, total)
	UI.banner("WAVE " .. n .. " / " .. total, Color3.fromRGB(190, 110, 255), 0.9)
end
function on.SpawnFx(model)
	local r = model and model:FindFirstChild("HumanoidRootPart")
	if r then
		local d = F.get(model:GetAttribute("Fighter"))
		Fx.K.pillar({ cf = CFrame.new(r.Position - Vector3.new(0, 3, 0)), c = d.color, c2 = d.color2, s = 1 }, { size = 6 })
		Animator.play(model, "slam", 0.9)
	end
end
function on.Dissolve(model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			if math.random() < 0.3 then
				Fx.K.spark(p.Position, p.Color, 1, 12)
			end
			p.Transparency = 1
		end
	end
	local r = model:FindFirstChild("HumanoidRootPart")
	if r then
		Fx.particles(r.Position, { n = 30, c0 = Color3.fromRGB(190, 110, 255), size = 1, speed = 14, life = 1.1, acc = Vector3.new(0, 12, 0) })
	end
end
function on.BossIntro(model, id, line)
	if not model then
		return
	end
	local d = F.get(id)
	UI.letterbox(true)
	Cinema.boss(model, 5.2)
	task.delay(1.1, UI.caption, line, 3, d.name, d.color)
	task.wait(3.2)
	if not model.Parent then
		return
	end
	Animator.play(model, "roar")
	UI.bossTitle(id)
	task.wait(0.5)
	local r = model:FindFirstChild("HumanoidRootPart")
	if r then
		local s = model:GetAttribute("Scale") or 1
		local x = { cf = CFrame.lookAlong(r.Position - Vector3.new(0, 3 * s, 0), r.CFrame.LookVector), c = d.color, c2 = d.color2, s = s, model = model }
		Fx.K.flash(x, {})
		Fx.K.nova(x, { r = 18 })
		Fx.K.ring(x, { size = 80 })
		Fx.K.crack(x, { r = 18 })
		Fx.K.aura(x, { size = 6 * s, dur = 1.4 })
		Fx.shake(2)
	end
end
function on.BossFight(model)
	UI.letterbox(false)
	if model then
		UI.setBoss(model, model:GetAttribute("Fighter"))
		Cinema.target = model
	end
	UI.banner("FIGHT!", Color3.fromRGB(255, 80, 60), 0.6)
end

Ev.OnClientEvent:Connect(function(kind, ...)
	local f = on[kind]
	if f then
		f(...)
	end
end)
Cinema.lighting("Garden")
