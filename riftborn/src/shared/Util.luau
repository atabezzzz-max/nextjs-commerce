local Util = {}

-- short push that also works on grounded humanoids. Call it where the body is simulated
-- (client for players, server for AI).
function Util.push(root: BasePart, velocity: Vector3, dur: number)
	local old = root:FindFirstChild("Push")
	if old then
		old:Destroy()
	end
	local att = root:FindFirstChild("PushAtt") :: Attachment?
	if not att then
		att = Instance.new("Attachment");
		(att :: Attachment).Name = "PushAtt";
		(att :: Attachment).Parent = root
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Push"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	lv.MaxForce = 1e7
	lv.Parent = root
	if velocity.Y ~= 0 then
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, velocity.Y, root.AssemblyLinearVelocity.Z)
	end
	task.delay(dur, function()
		lv:Destroy()
	end)
end

function Util.flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else Vector3.new(0, 0, -1)
end

function Util.fmt(n: number): string
	local s = tostring(math.floor(n))
	local r = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	r = string.reverse(r)
	return if string.sub(r, 1, 1) == "," then string.sub(r, 2) else r
end

return Util
