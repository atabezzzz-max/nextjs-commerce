-- RIFTBORN – sculpts smooth meshes from code.
-- A shape is a stack of rings along Y: { y, rx, rz, ox, oz }. Rings are splined, cross sections are
-- superellipses (n = 2 round, 4+ boxy with soft edges, 1 = blade diamond).
-- arc = { from, to } in degrees (0 = front) turns the solid into a shell of thickness th: visors, hoods, plates, capes.
-- Real meshes need Roblox's Mesh API; without it every shape falls back to a rounded primitive (fb).
local AssetService = game:GetService("AssetService")
local Sculpt = { shapes = {} :: any, geo = {} :: any, ready = false }
local V3 = Vector3.new

function Sculpt.define(key: string, s)
	Sculpt.shapes[key] = s
end

local function spline(a, b, c, d, t)
	local t2, t3 = t * t, t * t * t
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
end

local function rings(s)
	local src = s.rings
	local sub = s.sub or 4
	if s.hard then
		return src
	end
	local out = {}
	for i = 1, #src - 1 do
		local p0, p1, p2, p3 = src[math.max(1, i - 1)], src[i], src[i + 1], src[math.min(#src, i + 2)]
		for k = 0, sub - 1 do
			local r = {}
			for j = 1, 5 do
				r[j] = spline(p0[j] or 0, p1[j] or 0, p2[j] or 0, p3[j] or 0, k / sub)
			end
			r[2], r[3] = math.max(0, r[2]), math.max(0, r[3])
			table.insert(out, r)
		end
	end
	table.insert(out, src[#src])
	return out
end

-- returns { pos = {Vector3 normalised to -0.5..0.5}, nrm, tri = {{a,b,c}}, size, center }
function Sculpt.build(key: string)
	if Sculpt.geo[key] then
		return Sculpt.geo[key]
	end
	local s = Sculpt.shapes[key]
	assert(s, "no shape " .. key)
	local pos, tri = {}, {}
	local rs = if s.gen then {} else rings(s)
	local seg, n = s.seg or 24, s.n or 2.2
	local function pt(r, a, inset)
		local sn, cs = math.sin(a), math.cos(a)
		local e = 2 / n
		local rx, rz = math.max(0.001, r[2] - inset), math.max(0.001, r[3] - inset)
		return V3((r[4] or 0) + math.sign(sn) * math.abs(sn) ^ e * rx, r[1], (r[5] or 0) - math.sign(cs) * math.abs(cs) ^ e * rz)
	end
	local function add(p)
		table.insert(pos, p)
		return #pos
	end
	local function quad(a, b, c, d)
		table.insert(tri, { a, b, c })
		table.insert(tri, { a, c, d })
	end
	if s.gen then
		s.gen(pos, tri)
	elseif s.arc then
		local a0, a1 = math.rad(s.arc[1]), math.rad(s.arc[2])
		local th = s.th or 0.06
		local function sheet(inset, flip)
			local g = {}
			for i, r in rs do
				g[i] = {}
				-- optional tapering opening (hoods, torn hems)
				local w = if s.open then s.open((i - 1) / (#rs - 1)) else 1
				local mid, half = (a0 + a1) / 2, (a1 - a0) / 2 * w
				for j = 0, seg do
					local a = mid - half + 2 * half * j / seg
					local p = pt(r, a, inset)
					if s.hem and i == 1 then
						p += V3(0, s.hem(j), 0)
					end
					g[i][j] = add(p)
				end
			end
			for i = 1, #rs - 1 do
				for j = 0, seg - 1 do
					local a, b, c, d = g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]
					if flip then
						quad(a, b, c, d)
					else
						quad(a, d, c, b)
					end
				end
			end
			return g
		end
		local o, q = sheet(0, false), sheet(th, true)
		-- rim, own vertices so the edge stays crisp
		local function edge(p1, p2, p3, p4)
			local a, b, c, d = add(pos[p1]), add(pos[p2]), add(pos[p3]), add(pos[p4])
			quad(a, b, c, d)
		end
		for j = 0, seg - 1 do
			edge(o[1][j], o[1][j + 1], q[1][j + 1], q[1][j])
			edge(o[#rs][j + 1], o[#rs][j], q[#rs][j], q[#rs][j + 1])
		end
		for i = 1, #rs - 1 do
			edge(o[i + 1][0], o[i][0], q[i][0], q[i + 1][0])
			edge(o[i][seg], o[i + 1][seg], q[i + 1][seg], q[i][seg])
		end
	else
		local g = {}
		for i, r in rs do
			g[i] = {}
			for j = 0, seg - 1 do
				g[i][j] = add(pt(r, j / seg * math.pi * 2, 0))
			end
		end
		for i = 1, #rs - 1 do
			for j = 0, seg - 1 do
				local k = (j + 1) % seg
				quad(g[i][j], g[i + 1][j], g[i + 1][k], g[i][k])
			end
		end
		for _, cap in { { 1, false }, { #rs, true } } do
			local r = rs[cap[1]]
			local flat = {}
			local c = add(V3(r[4] or 0, r[1], r[5] or 0))
			for j = 0, seg - 1 do
				flat[j] = add(pos[g[cap[1]][j]])
			end
			for j = 0, seg - 1 do
				local a, b = flat[j], flat[(j + 1) % seg]
				table.insert(tri, if cap[2] then { c, b, a } else { c, a, b })
			end
		end
	end
	-- normals from faces, weighted by area
	local nrm = table.create(#pos, Vector3.zero)
	for _, t in tri do
		local a, b, c = pos[t[1]], pos[t[2]], pos[t[3]]
		local f = (b - a):Cross(c - a)
		for _, i in t do
			nrm[i] += f
		end
	end
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for _, p in pos do
		lo, hi = lo:Min(p), hi:Max(p)
	end
	local size, center = hi - lo, (hi + lo) / 2
	size = V3(math.max(size.X, 0.01), math.max(size.Y, 0.01), math.max(size.Z, 0.01))
	for i, p in pos do
		pos[i] = (p - center)
		nrm[i] = if nrm[i].Magnitude > 1e-9 then nrm[i].Unit else Vector3.yAxis
	end
	local r = { pos = pos, nrm = nrm, tri = tri, size = size, center = center }
	Sculpt.geo[key] = r
	return r
end

----------------------------------------------------------------------
-- runtime meshes (client)
----------------------------------------------------------------------
local templates: { [string]: any } = {}
Sculpt.enabled = true
local fails = 0

function Sculpt.template(key: string): MeshPart?
	while templates[key] == "pending" do
		task.wait()
	end
	if templates[key] ~= nil then
		return templates[key] or nil
	end
	if not Sculpt.enabled then
		return nil
	end
	templates[key] = "pending"
	local g = Sculpt.build(key)
	local ok, res = pcall(function()
		local em = AssetService:CreateEditableMesh()
		assert(em, "mesh budget used up")
		local v, nn = {}, {}
		for i, p in g.pos do
			v[i] = em:AddVertex(p)
			nn[i] = em:AddNormal(g.nrm[i])
		end
		for _, t in g.tri do
			local f = em:AddTriangle(v[t[1]], v[t[2]], v[t[3]])
			em:SetFaceNormals(f, { nn[t[1]], nn[t[2]], nn[t[3]] })
		end
		return AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	if ok and res then
		local m = res :: MeshPart
		m.CanCollide, m.CanQuery, m.CanTouch, m.Massless = false, false, false, true
		pcall(function()
			(m :: any).DoubleSided = true
		end)
		templates[key] = m
		return m
	end
	fails += 1
	templates[key] = false
	if fails == 1 then
		warn("[Riftborn] smooth meshes unavailable, using rounded shapes: " .. tostring(res))
	end
	if fails >= 3 then
		Sculpt.enabled = false
	end
	return nil
end

-- swaps every sculptable placeholder of a rig for its smooth mesh.
-- info (from Rig.build) is given for menu previews, where nothing is welded.
function Sculpt.skin(model: Model, info: any?)
	local byPart = {}
	if info then
		for _, d in info.decos do
			byPart[d.part] = d
		end
	end
	for _, p in model:GetDescendants() do
		local key = p:GetAttribute("Loft")
		if key and p:IsA("BasePart") and not p:GetAttribute("Skinned") then
			local t = Sculpt.template(key)
			if t then
				local m = t:Clone()
				m.Name = "Mesh"
				-- cylinder placeholders lie on their side
				local up = p:GetAttribute("Upright")
				m.Size = if up then V3(p.Size.Y, p.Size.X, p.Size.Z) else p.Size
				local fix = if up then CFrame.Angles(0, 0, -math.pi / 2) else CFrame.identity
				m.CFrame = p.CFrame * fix
				m.Color = p.Color
				m.Material = p.Material
				m.Reflectance = p.Reflectance
				m.Transparency = p:GetAttribute("T") or 0
				m.CastShadow = p.CastShadow
				if p:GetAttribute("Main") then
					m:SetAttribute("Main", true)
				end
				p:SetAttribute("Skinned", true)
				if info then
					local d = byPart[p]
					if d then
						d.part = m
					end
					m.Anchored = true
					m.Parent = model
					p:Destroy()
				else
					-- weld to the body directly, the placeholder is no longer needed
					local old = p:FindFirstChildOfClass("Weld")
					if old and old.Part0 then
						local w = Instance.new("Weld")
						w.Part0, w.Part1, w.C0 = old.Part0, m, old.C0 * fix
						w.Parent = m
						m.Parent = model
						p:Destroy()
					end
				end
			elseif p:GetAttribute("Hide") then
				p.Transparency = 1
			end
		end
	end
end

-- builds every mesh once while the loading screen is up
function Sculpt.prewarm(onProgress: (number) -> ()?)
	local keys = {}
	for k in Sculpt.shapes do
		table.insert(keys, k)
	end
	table.sort(keys)
	local last = os.clock()
	for i, k in keys do
		Sculpt.template(k)
		if os.clock() - last > 0.02 then
			task.wait()
			last = os.clock()
		end
		if onProgress then
			onProgress(i / #keys)
		end
	end
	Sculpt.ready = true
end

return Sculpt
