-- RIFTBORN – the arena: one plain checkered plate under a blue sky. Nothing distracts from the fights.
local Arenas = {}
local V, CF = Vector3.new, CFrame.new
Arenas.Size = 360

function Arenas.build(origin: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	local size = Arenas.Size
	local function part(sz, cf, color, name)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = sz
		p.CFrame = origin * cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
		return p
	end
	part(V(size, 8, size), CF(0, -4, 0), Color3.fromRGB(112, 120, 136), "Plate")
	local tile = 20
	local n = size / tile
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			if (i + j) % 2 == 0 then
				local t = part(V(tile, 0.04, tile), CF((i + 0.5) * tile - size / 2, 0.02, (j + 0.5) * tile - size / 2), Color3.fromRGB(94, 101, 117), "Tile")
				t.CanCollide = false
				t.CanQuery = false
				t.CastShadow = false
			end
		end
	end
	for i = 0, 3 do
		local w = part(V(size, 120, 4), CFrame.Angles(0, i * math.pi / 2, 0) * CF(0, 58, -size / 2 - 2), Color3.new(1, 1, 1), "Boundary")
		w.Transparency = 1
		w.CanQuery = false
	end
	folder.Parent = workspace
	return folder
end

return Arenas
