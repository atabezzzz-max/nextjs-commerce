-- RIFTBORN – operator rigs: anatomical proportions, tactical gear, cloth chains and weapons.
-- Invisible joint parts carry sculpted pieces (see Sculpt). Animation: client Animator via Motor6D C0.
local Sculpt = require(script.Parent.Sculpt)
local Rig = {}

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material
local def = Sculpt.define

----------------------------------------------------------------------
-- skeleton. Root part centre = 3 studs above the floor.
----------------------------------------------------------------------
Rig.Joints = {
	Root = { "HumanoidRootPart", "LowerTorso", CF(0, 0, 0), CF() },
	Waist = { "LowerTorso", "Abdomen", CF(0, 0.16, 0), CF(0, -0.24, 0) },
	Chest = { "Abdomen", "UpperTorso", CF(0, 0.24, 0), CF(0, -0.52, 0) },
	Neck = { "UpperTorso", "Head", CF(0, 0.62, 0.02), CF(0, -0.5, 0.04) },
	LS = { "UpperTorso", "LeftUpperArm", CF(-0.93, 0.36, 0), CF(0, 0.46, 0) },
	LE = { "LeftUpperArm", "LeftLowerArm", CF(0, -0.52, 0), CF(0, 0.48, 0) },
	RS = { "UpperTorso", "RightUpperArm", CF(0.93, 0.36, 0), CF(0, 0.46, 0) },
	RE = { "RightUpperArm", "RightLowerArm", CF(0, -0.52, 0), CF(0, 0.48, 0) },
	LH = { "LowerTorso", "LeftUpperLeg", CF(-0.36, -0.12, 0), CF(0, 0.66, 0) },
	LK = { "LeftUpperLeg", "LeftLowerLeg", CF(0, -0.66, 0), CF(0, 0.64, 0) },
	LA = { "LeftLowerLeg", "LeftFoot", CF(0, -0.64, 0), CF(0, 0.12, 0.16) },
	RH = { "LowerTorso", "RightUpperLeg", CF(0.36, -0.12, 0), CF(0, 0.66, 0) },
	RK = { "RightUpperLeg", "RightLowerLeg", CF(0, -0.66, 0), CF(0, 0.64, 0) },
	RA = { "RightLowerLeg", "RightFoot", CF(0, -0.64, 0), CF(0, 0.12, 0.16) },
	Weapon = { "RightLowerArm", "WeaponGrip", CF(0, -0.72, 0), CF() },
	Weapon2 = { "LeftLowerArm", "WeaponGrip2", CF(0, -0.72, 0), CF() },
	-- cloth: driven by springs, only present when the outfit uses them
	C1 = { "UpperTorso", "Cape1", CF(0, 0.42, 0.44), CF(0, 0.55, 0) },
	C2 = { "Cape1", "Cape2", CF(0, -0.55, 0), CF(0, 0.55, 0) },
	C3 = { "Cape2", "Cape3", CF(0, -0.55, 0), CF(0, 0.55, 0) },
	K1 = { "LowerTorso", "CoatB", CF(0, -0.05, 0.36), CF(0, 0.7, 0) },
	K2 = { "LowerTorso", "CoatL", CF(-0.52, -0.05, 0.05), CF(0, 0.7, 0) },
	K3 = { "LowerTorso", "CoatR", CF(0.52, -0.05, 0.05), CF(0, 0.7, 0) },
	H1 = { "Head", "Hair1", CF(0, 0.2, 0.46), CF(0, 0.42, 0) },
	H2 = { "Hair1", "Hair2", CF(0, -0.42, 0), CF(0, 0.42, 0) },
}
Rig.Order = { "Root", "Waist", "Chest", "Neck", "LS", "LE", "RS", "RE", "LH", "LK", "LA", "RH", "RK", "RA", "Weapon", "Weapon2", "C1", "C2", "C3", "K1", "K2", "K3", "H1", "H2" }
Rig.Cloth = { C1 = "cape", C2 = "cape", C3 = "cape", K1 = "coat", K2 = "coat", K3 = "coat", H1 = "hair", H2 = "hair" }

local BODY = {
	LowerTorso = V(1.1, 0.5, 0.75), Abdomen = V(1.05, 0.55, 0.7), UpperTorso = V(1.6, 1.15, 0.9), Head = V(0.9, 1.1, 1),
	LeftUpperArm = V(0.55, 1.1, 0.58), LeftLowerArm = V(0.48, 1, 0.5), RightUpperArm = V(0.55, 1.1, 0.58), RightLowerArm = V(0.48, 1, 0.5),
	LeftUpperLeg = V(0.72, 1.4, 0.78), LeftLowerLeg = V(0.55, 1.35, 0.6), RightUpperLeg = V(0.72, 1.4, 0.78), RightLowerLeg = V(0.55, 1.35, 0.6),
	LeftFoot = V(0.46, 0.3, 1.0), RightFoot = V(0.46, 0.3, 1.0),
}

----------------------------------------------------------------------
-- shapes
----------------------------------------------------------------------
-- body
def("pelvis", { rings = { { -0.3, 0.3, 0.26 }, { -0.16, 0.56, 0.38 }, { 0.05, 0.6, 0.4 }, { 0.3, 0.54, 0.36 } }, n = 2.4, fb = "ball" })
def("abdomen", { rings = { { -0.34, 0.54, 0.36 }, { 0, 0.52, 0.35 }, { 0.34, 0.6, 0.39 } }, n = 2.5, fb = "cyl" })
def("chest", { rings = { { -0.62, 0.56, 0.36 }, { -0.3, 0.7, 0.44, 0, -0.02 }, { 0.05, 0.84, 0.5, 0, -0.03 }, { 0.34, 0.86, 0.46 }, { 0.52, 0.6, 0.36, 0, 0.03 }, { 0.68, 0.26, 0.26, 0, 0.05 }, { 0.8, 0.22, 0.23, 0, 0.05 } }, n = 2.5, seg = 32, fb = "ball" })
def("traps", { rings = { { 0.3, 0.7, 0.3, 0, 0.1 }, { 0.55, 0.48, 0.28, 0, 0.1 }, { 0.8, 0.2, 0.2, 0, 0.08 } }, fb = "ball" })
def("upperarm", { rings = { { 0.62, 0.05, 0.05 }, { 0.56, 0.2, 0.22 }, { 0.38, 0.31, 0.33 }, { 0.12, 0.28, 0.3, 0, -0.01 }, { -0.12, 0.27, 0.3, 0, -0.02 }, { -0.4, 0.21, 0.23 }, { -0.58, 0.19, 0.2 }, { -0.66, 0.1, 0.1 } }, fb = "ball" })
def("forearm", { rings = { { 0.56, 0.12, 0.12 }, { 0.48, 0.2, 0.21 }, { 0.26, 0.245, 0.26 }, { -0.05, 0.21, 0.22 }, { -0.36, 0.15, 0.17 }, { -0.5, 0.14, 0.16 } }, fb = "ball" })
def("fist", { rings = { { 0.2, 0.13, 0.15 }, { 0.12, 0.17, 0.2, 0, -0.01 }, { -0.04, 0.19, 0.23, 0, -0.03 }, { -0.18, 0.17, 0.2, 0, -0.03 }, { -0.25, 0.1, 0.12, 0, -0.03 } }, n = 3.4, fb = "ball" })
def("knuckles", { rings = { { -0.06, 0.15, 0.06 }, { 0, 0.18, 0.08 }, { 0.06, 0.15, 0.06 } }, n = 4, seg = 16, sub = 3, fb = "ball" })
def("thigh", { rings = { { 0.74, 0.16, 0.18 }, { 0.62, 0.36, 0.4 }, { 0.32, 0.385, 0.43, 0, -0.01 }, { -0.1, 0.33, 0.37, 0, -0.02 }, { -0.5, 0.25, 0.28, 0, -0.01 }, { -0.7, 0.24, 0.27 }, { -0.8, 0.12, 0.13 } }, fb = "ball" })
def("calf", { rings = { { 0.74, 0.14, 0.15 }, { 0.62, 0.235, 0.26 }, { 0.34, 0.27, 0.31, 0, 0.05 }, { 0, 0.23, 0.27, 0, 0.04 }, { -0.36, 0.175, 0.2 }, { -0.62, 0.17, 0.2 } }, fb = "ball" })
def("bootshaft", { rings = { { -0.7, 0.21, 0.25 }, { -0.4, 0.225, 0.26, 0, 0.01 }, { -0.12, 0.26, 0.3, 0, 0.03 }, { 0.02, 0.29, 0.33, 0, 0.04 }, { 0.08, 0.27, 0.31, 0, 0.04 } }, n = 2.6, fb = "cyl" })
def("boot", { rings = { { -0.52, 0.14, 0.09, 0, 0.05 }, { -0.42, 0.2, 0.14, 0, 0.03 }, { -0.15, 0.23, 0.17, 0, 0 }, { 0.12, 0.2, 0.2, 0, -0.03 }, { 0.34, 0.2, 0.22, 0, -0.05 }, { 0.42, 0.13, 0.15, 0, -0.03 } }, n = 3, fb = "ball" })
def("sole", { rings = { { -0.55, 0.17, 0.045 }, { -0.42, 0.235, 0.055 }, { -0.1, 0.25, 0.055 }, { 0.15, 0.21, 0.055 }, { 0.42, 0.22, 0.055 }, { 0.47, 0.17, 0.045 } }, n = 5, fb = "ball" })
def("head", { rings = { { -0.52, 0.12, 0.16, 0, -0.14 }, { -0.42, 0.26, 0.34, 0, -0.1 }, { -0.2, 0.36, 0.44, 0, -0.03 }, { 0.08, 0.41, 0.5, 0, 0 }, { 0.32, 0.38, 0.47, 0, 0.03 }, { 0.5, 0.22, 0.3, 0, 0.05 }, { 0.56, 0.04, 0.05, 0, 0.05 } }, n = 2.3, seg = 28, fb = "ball" })

-- generic
def("rbox", { rings = { { -0.5, 0.36, 0.36 }, { -0.46, 0.45, 0.45 }, { -0.36, 0.5, 0.5 }, { 0.36, 0.5, 0.5 }, { 0.46, 0.45, 0.45 }, { 0.5, 0.36, 0.36 } }, n = 7, seg = 28, hard = true, fb = "box" })
def("orb", { rings = { { -0.5, 0.01, 0.01 }, { -0.46, 0.19, 0.19 }, { -0.35, 0.36, 0.36 }, { -0.18, 0.467, 0.467 }, { 0, 0.5, 0.5 }, { 0.18, 0.467, 0.467 }, { 0.35, 0.36, 0.36 }, { 0.46, 0.19, 0.19 }, { 0.5, 0.01, 0.01 } }, n = 2, sub = 2, fb = "ball" })
def("tube", { rings = { { -0.5, 0.5, 0.5 }, { 0.5, 0.5, 0.5 } }, n = 2, hard = true, fb = "cyl" })
def("spike", { rings = { { -0.5, 0.5, 0.5 }, { -0.2, 0.36, 0.36, 0, 0.03 }, { 0.2, 0.17, 0.17, 0, 0.14 }, { 0.5, 0.01, 0.01, 0, 0.32 } }, n = 1.7, seg = 12, fb = "wedge" })

-- armour
def("vestF", { rings = { { -0.56, 0.6, 0.45 }, { -0.3, 0.77, 0.54, 0, -0.02 }, { 0.05, 0.88, 0.6, 0, -0.03 }, { 0.24, 0.84, 0.58, 0, -0.02 }, { 0.36, 0.7, 0.53, 0, -0.01 } }, n = 3.4, arc = { -64, 64 }, th = 0.13, fb = "ball" })
def("vestB", { rings = { { -0.56, 0.6, 0.45 }, { -0.3, 0.77, 0.52, 0, 0.02 }, { 0.05, 0.88, 0.57, 0, 0.03 }, { 0.36, 0.76, 0.53, 0, 0.02 } }, n = 3.4, arc = { 116, 244 }, th = 0.12, fb = "none" })
def("vestSide", { rings = { { -0.52, 0.6, 0.41 }, { -0.25, 0.77, 0.49 }, { 0.02, 0.86, 0.53 } }, n = 2.6, arc = { -128, 128 }, th = 0.05, fb = "none" })
def("strap", { rings = { { 0.2, 0.6, 0.56 }, { 0.45, 0.6, 0.47 }, { 0.6, 0.53, 0.3 } }, n = 3, arc = { -40, 40 }, th = 0.05, fb = "none" })
def("belt", { rings = { { -0.1, 0.6, 0.42 }, { -0.07, 0.63, 0.45 }, { 0.07, 0.63, 0.45 }, { 0.1, 0.6, 0.42 } }, n = 2.6, hard = true, fb = "cyl" })
def("collar", { rings = { { 0.42, 0.62, 0.48 }, { 0.6, 0.5, 0.46, 0, 0.03 }, { 0.92, 0.5, 0.52, 0, 0.05 }, { 1.0, 0.54, 0.57, 0, 0.05 } }, n = 2.4, arc = { -150, 150 }, th = 0.07, fb = "none" })
def("hugecollar", { rings = { { 0.3, 0.8, 0.6 }, { 0.6, 0.74, 0.66, 0, 0.02 }, { 1.0, 0.68, 0.7, 0, 0.04 }, { 1.14, 0.62, 0.64, 0, 0.04 } }, n = 2.6, arc = { -165, 165 }, th = 0.14, fb = "none" })
def("pauldron", { rings = { { -0.2, 0.42, 0.42 }, { 0.02, 0.44, 0.45 }, { 0.22, 0.4, 0.41 }, { 0.36, 0.25, 0.26 }, { 0.42, 0.03, 0.03 } }, n = 2.4, arc = { -112, 112 }, th = 0.07, fb = "ball" })
def("pauldron2", { rings = { { -0.34, 0.39, 0.4 }, { -0.2, 0.42, 0.43 }, { 0.04, 0.4, 0.4 } }, n = 2.4, arc = { -96, 96 }, th = 0.05, fb = "none" })
def("bracer", { rings = { { -0.36, 0.2, 0.22 }, { -0.1, 0.255, 0.275 }, { 0.2, 0.3, 0.32 }, { 0.3, 0.28, 0.3 } }, n = 3, arc = { -130, 130 }, th = 0.05, fb = "cyl" })
def("gauntlet", { rings = { { -0.62, 0.24, 0.26 }, { -0.54, 0.36, 0.38 }, { -0.1, 0.42, 0.44 }, { 0.26, 0.38, 0.4 }, { 0.34, 0.27, 0.29 } }, n = 3.4, fb = "ball" })
def("kneepad", { rings = { { -0.24, 0.2, 0.22 }, { -0.12, 0.27, 0.32, 0, -0.03 }, { 0.06, 0.28, 0.34, 0, -0.04 }, { 0.22, 0.22, 0.26, 0, -0.01 } }, n = 2.8, arc = { -92, 92 }, th = 0.06, fb = "ball" })
def("shin", { rings = { { -0.42, 0.22, 0.27 }, { 0, 0.28, 0.32, 0, 0 }, { 0.32, 0.31, 0.35, 0, 0 }, { 0.44, 0.26, 0.31, 0, -0.03 } }, n = 3, arc = { -84, 84 }, th = 0.05, fb = "none" })
def("cuisse", { rings = { { -0.34, 0.33, 0.37 }, { 0, 0.41, 0.45 }, { 0.32, 0.44, 0.48 } }, n = 2.8, arc = { -74, 74 }, th = 0.05, fb = "none" })

-- heads
def("helmet", { rings = { { -0.12, 0.49, 0.55, 0, 0.05 }, { 0.06, 0.5, 0.58, 0, 0.04 }, { 0.3, 0.47, 0.55, 0, 0.04 }, { 0.5, 0.33, 0.4, 0, 0.05 }, { 0.6, 0.12, 0.16, 0, 0.05 }, { 0.62, 0.01, 0.01, 0, 0.05 } }, n = 2.5, seg = 32, fb = "ball" })
def("helmband", { rings = { { -0.3, 0.46, 0.5, 0, 0.06 }, { -0.1, 0.5, 0.56, 0, 0.05 }, { 0.1, 0.51, 0.59, 0, 0.04 } }, n = 2.5, arc = { 52, 308 }, th = 0.06, fb = "none" })
def("fullhelm", { rings = { { -0.56, 0.2, 0.26, 0, -0.1 }, { -0.44, 0.36, 0.46, 0, -0.06 }, { -0.18, 0.47, 0.58, 0, -0.01 }, { 0.12, 0.5, 0.61, 0, 0.02 }, { 0.36, 0.44, 0.55, 0, 0.05 }, { 0.54, 0.26, 0.35, 0, 0.07 }, { 0.61, 0.02, 0.02, 0, 0.07 } }, n = 2.4, seg = 36, fb = "ball" })
def("visorL", { rings = { { -0.16, 0.45, 0.585, 0, -0.03 }, { 0.02, 0.505, 0.63, 0, -0.01 }, { 0.2, 0.5, 0.62, 0, 0.01 }, { 0.3, 0.46, 0.575, 0, 0.03 } }, n = 2.4, arc = { -78, 78 }, th = 0.05, open = function(k) return 0.72 + 0.28 * math.sin(k * math.pi) end, fb = "ball" })
def("slit", { rings = { { -0.045, 0.5, 0.63, 0, -0.005 }, { 0, 0.515, 0.645, 0, -0.005 }, { 0.045, 0.505, 0.635, 0, 0 } }, n = 2.4, arc = { -58, 58 }, th = 0.05, fb = "box" })
def("goggle", { rings = { { -0.13, 0.43, 0.54, 0, 0 }, { -0.06, 0.46, 0.6, 0, 0 }, { 0.08, 0.46, 0.6, 0, 0.01 }, { 0.15, 0.43, 0.55, 0, 0.02 } }, n = 2.9, arc = { -62, 62 }, th = 0.1, fb = "box" })
def("lens", { rings = { { -0.085, 0.41, 0.6, 0, -0.005 }, { 0, 0.43, 0.625, 0, -0.005 }, { 0.09, 0.42, 0.605, 0, 0 } }, n = 2.9, arc = { -50, 50 }, th = 0.05, fb = "box" })
def("lowermask", { rings = { { -0.55, 0.16, 0.22, 0, -0.14 }, { -0.42, 0.31, 0.42, 0, -0.1 }, { -0.2, 0.41, 0.53, 0, -0.04 }, { -0.05, 0.43, 0.55, 0, -0.01 } }, n = 2.3, arc = { -110, 110 }, th = 0.05, fb = "ball" })
def("snout", { rings = { { -0.17, 0.12, 0.13 }, { -0.1, 0.2, 0.2 }, { 0.06, 0.18, 0.19 }, { 0.16, 0.1, 0.12 } }, n = 3, fb = "ball" })
def("filter", { rings = { { -0.12, 0.13, 0.13 }, { -0.1, 0.16, 0.16 }, { 0.1, 0.16, 0.16 }, { 0.12, 0.13, 0.13 } }, n = 2, hard = true, seg = 20, fb = "cyl" })
def("skull", { rings = { { -0.56, 0.14, 0.2, 0, -0.16 }, { -0.44, 0.25, 0.37, 0, -0.13 }, { -0.24, 0.3, 0.46, 0, -0.09 }, { -0.1, 0.41, 0.53, 0, -0.04 }, { 0.1, 0.43, 0.56, 0, -0.01 }, { 0.32, 0.41, 0.53, 0, 0.02 }, { 0.46, 0.32, 0.42, 0, 0.04 } }, n = 2.5, arc = { -98, 98 }, th = 0.05, fb = "ball" })
def("socket", { rings = { { -0.12, 0.05, 0.05 }, { -0.04, 0.13, 0.06 }, { 0.05, 0.14, 0.06 }, { 0.1, 0.07, 0.05 } }, n = 2.4, seg = 16, fb = "ball" })
def("eye", { rings = { { -0.03, 0.02, 0.03, -0.09 }, { -0.022, 0.09, 0.04, -0.01 }, { 0.02, 0.1, 0.04, 0.02 }, { 0.045, 0.03, 0.03, 0.1 } }, n = 2, seg = 14, fb = "box" })
local function hoodOpen(k)
	return 1 - 0.0 * k
end
def("hood", { rings = { { -0.74, 0.62, 0.56, 0, 0.1 }, { -0.5, 0.52, 0.55, 0, 0.06 }, { -0.15, 0.54, 0.66, 0, 0.02 }, { 0.2, 0.55, 0.7, 0, 0.0 }, { 0.48, 0.44, 0.62, 0, 0.0 }, { 0.68, 0.22, 0.42, 0, 0.0 }, { 0.76, 0.03, 0.2, 0, 0.02 } }, n = 2.1, arc = { 42, 318 }, th = 0.06, seg = 32, open = hoodOpen, fb = "none" })
def("hoodtall", { rings = { { -0.8, 0.7, 0.6, 0, 0.12 }, { -0.5, 0.54, 0.58, 0, 0.06 }, { -0.1, 0.55, 0.66, 0, 0.0 }, { 0.3, 0.53, 0.68, 0, 0.0 }, { 0.7, 0.36, 0.54, 0, 0.04 }, { 1.05, 0.14, 0.26, 0, 0.12 }, { 1.2, 0.02, 0.05, 0, 0.2 } }, n = 2, arc = { 38, 322 }, th = 0.06, seg = 32, fb = "none" })
def("hoodback", { rings = { { -0.5, 0.5, 0.36, 0, 0.12 }, { 0, 0.5, 0.4, 0, 0.12 }, { 0.5, 0.36, 0.34, 0, 0.1 }, { 0.68, 0.05, 0.08, 0, 0.05 } }, fb = "ball" })
def("faceless", { rings = { { -0.6, 0.1, 0.16, 0, -0.16 }, { -0.42, 0.3, 0.42, 0, -0.1 }, { -0.1, 0.42, 0.55, 0, -0.03 }, { 0.2, 0.42, 0.55, 0, 0 }, { 0.46, 0.26, 0.38, 0, 0.03 }, { 0.56, 0.05, 0.1, 0, 0.05 } }, n = 2.2, seg = 32, fb = "ball" })
def("horn", { rings = { { -0.5, 0.13, 0.14 }, { -0.15, 0.115, 0.12, 0.1, 0.02 }, { 0.2, 0.08, 0.085, 0.14, -0.05 }, { 0.5, 0.012, 0.012, 0.05, -0.2 } }, n = 2, seg = 16, fb = "wedge" })
def("haircap", { rings = { { -0.3, 0.42, 0.4, 0, 0.12 }, { 0.0, 0.47, 0.5, 0, 0.09 }, { 0.3, 0.45, 0.52, 0, 0.06 }, { 0.5, 0.31, 0.4, 0, 0.06 }, { 0.62, 0.03, 0.05, 0, 0.06 } }, n = 2.2, arc = { 62, 298 }, th = 0.08, seg = 30, fb = "ball" })
def("fringe", { rings = { { -0.12, 0.44, 0.55, 0, 0.0 }, { 0.12, 0.46, 0.57, 0, 0.0 }, { 0.34, 0.43, 0.53, 0, 0.03 }, { 0.56, 0.16, 0.24, 0, 0.06 } }, n = 2.2, arc = { -74, 74 }, th = 0.07, seg = 28, hem = function(j) return ((j * 7) % 5) * 0.055 - 0.04 end, fb = "none" })
def("lock", { rings = { { -0.46, 0.01, 0.01, 0.03, 0.08 }, { -0.2, 0.12, 0.09, 0.02, 0.04 }, { 0.1, 0.17, 0.13 }, { 0.42, 0.13, 0.11 }, { 0.5, 0.04, 0.04 } }, n = 1.8, seg = 14, fb = "ball" })
def("halo", { rings = { { -0.03, 0.62, 0.62 }, { 0.03, 0.62, 0.62 } }, n = 2, arc = { -179.5, 179.5 }, th = 0.06, hard = true, seg = 40, fb = "none" })

-- cloth panels
def("cape", { rings = { { -0.62, 0.66, 0.3, 0, -0.2 }, { 0, 0.6, 0.27, 0, -0.2 }, { 0.62, 0.55, 0.24, 0, -0.2 } }, n = 2.2, arc = { 104, 256 }, th = 0.035, seg = 22, fb = "box" })
def("capeend", { rings = { { -0.62, 0.74, 0.32, 0, -0.2 }, { 0, 0.7, 0.3, 0, -0.2 }, { 0.62, 0.66, 0.3, 0, -0.2 } }, n = 2.2, arc = { 104, 256 }, th = 0.035, seg = 22, hem = function(j) return ((j * 5) % 7) * 0.07 end, fb = "box" })
def("mantle", { rings = { { -0.1, 1.06, 0.62, 0, 0.02 }, { 0.2, 1.02, 0.58, 0, 0.02 }, { 0.44, 0.78, 0.48, 0, 0.02 }, { 0.64, 0.42, 0.38, 0, 0.04 } }, n = 2.3, arc = { 40, 320 }, th = 0.05, seg = 34, hem = function(j) return ((j * 5) % 7) * 0.025 end, fb = "none" })
def("coatpanel", { rings = { { -0.76, 0.4, 0.1, 0, -0.05 }, { 0, 0.34, 0.09, 0, -0.03 }, { 0.72, 0.27, 0.07, 0, -0.02 } }, n = 2.4, arc = { 95, 265 }, th = 0.04, seg = 16, fb = "box" })

-- weapons, along +Y
def("katana", { rings = { { 0, 0.03, 0.1 }, { 0.8, 0.03, 0.1, 0, 0.02 }, { 1.7, 0.028, 0.095, 0, 0.09 }, { 2.5, 0.025, 0.085, 0, 0.21 }, { 2.95, 0.018, 0.06, 0, 0.32 }, { 3.15, 0.002, 0.004, 0, 0.42 } }, n = 1.15, seg = 12, fb = "box" })
def("katanaedge", { rings = { { 0.1, 0.012, 0.03, 0, -0.09 }, { 0.8, 0.012, 0.03, 0, -0.07 }, { 1.7, 0.012, 0.03, 0, 0.005 }, { 2.5, 0.012, 0.03, 0, 0.135 }, { 3.0, 0.006, 0.02, 0, 0.29 } }, n = 1.4, seg = 10, fb = "box" })
def("greatblade", { rings = { { 0, 0.06, 0.3 }, { 0.3, 0.075, 0.4 }, { 0.6, 0.07, 0.32 }, { 2.2, 0.065, 0.36 }, { 3.5, 0.055, 0.42 }, { 3.9, 0.045, 0.34 }, { 4.5, 0.003, 0.01 } }, n = 1.25, seg = 14, fb = "box" })
def("fuller", { rings = { { 0.3, 0.08, 0.03 }, { 1.8, 0.078, 0.06 }, { 3.6, 0.062, 0.05 }, { 4.0, 0.05, 0.01 } }, n = 2, seg = 10, fb = "box" })
def("spearhead", { rings = { { 0, 0.05, 0.07 }, { 0.25, 0.06, 0.26 }, { 0.6, 0.05, 0.2 }, { 1.6, 0.003, 0.006 } }, n = 1.2, seg = 14, fb = "box" })
def("dagger", { rings = { { 0, 0.03, 0.08 }, { 0.5, 0.032, 0.13, 0, 0.02 }, { 1.0, 0.026, 0.09, 0, -0.02 }, { 1.45, 0.002, 0.004, 0, -0.13 } }, n = 1.2, seg = 12, fb = "box" })
def("guard", { rings = { { -0.05, 0.12, 0.18 }, { 0, 0.14, 0.2 }, { 0.05, 0.12, 0.18 } }, n = 3, seg = 20, fb = "ball" })
def("bigguard", { rings = { { -0.62, 0.05, 0.05, 0, -0.16 }, { -0.4, 0.1, 0.13, 0, -0.04 }, { 0, 0.14, 0.17 }, { 0.4, 0.1, 0.13, 0, -0.04 }, { 0.62, 0.05, 0.05, 0, -0.16 } }, n = 2.6, seg = 16, fb = "box" })
def("feather", { rings = { { 0, 0.03, 0.05 }, { 0.4, 0.035, 0.15 }, { 1.2, 0.03, 0.17, 0, 0.05 }, { 2.0, 0.004, 0.02, 0, 0.18 } }, n = 1.3, seg = 10, fb = "ball" })

local function newPart(class: string, name: string, size: Vector3, color: Color3, material: Enum.Material?): any
	local p = Instance.new(class) :: any
	p.Name, p.Size, p.Color, p.Material = name, size, color, material or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	return p
end

----------------------------------------------------------------------
-- build
-- look = { suit, armor, trim, glow, cloth, bulk, head, gear = {..}, weapon, hair, skin }
----------------------------------------------------------------------
function Rig.build(look, name: string?)
	local model = Instance.new("Model")
	model.Name = name or "Fighter"
	local parts, joints, decos = {}, {}, {}
	local gear = {}
	for _, g in look.gear or {} do
		gear[g] = true
	end

	local hrp = newPart("Part", "HumanoidRootPart", V(2, 2, 1), look.suit)
	hrp.Transparency, hrp.Massless, hrp.CanCollide, hrp.CanQuery = 1, false, true, true
	hrp.CFrame = CF(0, 3, 0)
	hrp.Parent = model
	parts.HumanoidRootPart = hrp
	for n, size in BODY do
		local p = newPart("Part", n, size, look.suit)
		p.Transparency = 1
		p.Parent = model
		parts[n] = p
	end
	local function dummy(n)
		local p = newPart("Part", n, V(0.2, 0.2, 0.2), look.suit)
		p.Transparency = 1
		p.Parent = model
		parts[n] = p
	end
	for _, n in { "WeaponGrip", "WeaponGrip2" } do
		dummy(n)
	end
	if gear.cape or gear.shortcape then
		dummy("Cape1")
		dummy("Cape2")
		if gear.cape then
			dummy("Cape3")
		end
	end
	if gear.coat then
		dummy("CoatB")
		dummy("CoatL")
		dummy("CoatR")
	end
	if look.hair and gear.ponytail then
		dummy("Hair1")
		dummy("Hair2")
	end
	for _, jn in Rig.Order do
		local j = Rig.Joints[jn]
		local a, b = parts[j[1]], parts[j[2]]
		if a and b then
			b.CFrame = a.CFrame * j[3] * j[4]:Inverse()
			local m = Instance.new("Motor6D")
			m.Name, m.Part0, m.Part1, m.C0, m.C1 = jn, a, b, j[3], j[4]
			m.Parent = b
			joints[jn] = m
		end
	end

	-- place(base part, shape, offset, scale, colour, material, options)
	local function place(base: string, key: string, off: CFrame, sc: any, color: Color3, material: Enum.Material?, o: any?)
		o = o or {}
		local g = Sculpt.build(key)
		if type(sc) == "number" then
			sc = V(sc, sc, sc)
		end
		sc = sc or V(1, 1, 1)
		local size = g.size * sc
		local fb = o.fb or Sculpt.shapes[key].fb
		local cf = off * CF(g.center * sc)
		local p = newPart(if fb == "wedge" then "WedgePart" else "Part", "Gear", size, color, material)
		if fb == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif fb == "cyl" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Cylinder
			mesh.Parent = p
			p.Size = V(size.Y, size.X, size.Z)
		end
		p:SetAttribute("Loft", key)
		if o.main then
			p:SetAttribute("Main", true)
		end
		if o.t then
			p.Transparency = o.t
			p:SetAttribute("T", o.t)
		end
		if fb == "none" then
			p.Transparency = 1
			p:SetAttribute("Hide", true)
		end
		if fb == "cyl" then
			-- cylinders lie along X; the skinner restores the upright size
			p:SetAttribute("Upright", true)
		end
		p.Reflectance = o.refl or 0
		p.CastShadow = o.main == true or o.shadow == true
		local wcf = if fb == "cyl" then cf * ANG(0, 0, math.pi / 2) else cf
		p.CFrame = parts[base].CFrame * wcf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = parts[base], p, wcf
		w.Parent = p
		p.Parent = model
		table.insert(decos, { part = p, base = base, offset = wcf, up = cf })
		return p
	end

	local suit, armor, trim, glow = look.suit, look.armor, look.trim, look.glow
	local cloth = look.cloth or armor
	local dark = suit:Lerp(Color3.new(0, 0, 0), 0.45)
	local b = look.bulk or 1
	local w = look.slim and 0.93 or 1
	local MAIN = { main = true }
	local ARM = look.armorMaterial or M.SmoothPlastic
	local function box(base, size, off, color, material, o)
		return place(base, "rbox", off, size, color, material, o)
	end
	local function neon(base, size, off, o)
		return place(base, "rbox", off, size, glow, M.Neon, o)
	end

	-- body suit ---------------------------------------------------------------
	place("LowerTorso", "pelvis", CF(), V(b * w, 1, b), suit, M.Fabric, MAIN)
	place("Abdomen", "abdomen", CF(), V(b * w, 1, b), suit, M.Fabric, MAIN)
	place("UpperTorso", "chest", CF(), V(b * w, 1, b), suit, M.Fabric, MAIN)
	place("UpperTorso", "traps", CF(), V(b * w, 1, b), suit, M.Fabric)
	for _, side in { "Left", "Right" } do
		local s = if side == "Left" then -1 else 1
		local ab = 0.9 + (b - 1) * 1.6
		place(side .. "UpperArm", "upperarm", CF(), V(ab * w, 1, ab * w), suit, M.Fabric, MAIN)
		place(side .. "LowerArm", "forearm", CF(), V(ab * w, 1, ab * w), suit, M.Fabric, MAIN)
		place(side .. "LowerArm", "fist", CF(0, -0.7, 0), 1.02 * ab, dark, M.Rubber, MAIN)
		place(side .. "LowerArm", "orb", CF(-s * 0.13, -0.66, -0.17), V(0.14, 0.3, 0.16), dark, M.Rubber)
		place(side .. "LowerArm", "knuckles", CF(0, -0.88, -0.08) * ANG(rad(90), 0, 0), V(ab, 1, ab), armor, ARM)
		place(side .. "UpperLeg", "thigh", CF(), V(b * w, 1, b * w), suit, M.Fabric, MAIN)
		place(side .. "LowerLeg", "calf", CF(), V(b * w, 1, b * w), suit, M.Fabric, MAIN)
		place(side .. "LowerLeg", "bootshaft", CF(), V(b, 1, b), dark, M.Leather)
		-- boots: lofted along the foot
		place(side .. "Foot", "boot", CF(0, 0.02, 0) * ANG(rad(90), 0, 0), V(b, 1, 1), dark, M.Leather, MAIN)
		place(side .. "Foot", "sole", CF(0, -0.11, 0) * ANG(rad(90), 0, 0), V(b, 1, 1), trim, M.Rubber)
		place(side .. "LowerLeg", "kneepad", CF(0, 0.6, 0), V(b, 1, b), armor, ARM)
		neon(side .. "LowerLeg", V(0.16 * b, 0.035, 0.04), CF(0, 0.6, -0.385 * b))
		place(side .. "LowerArm", "bracer", CF(), V(ab * 1.0, 1, ab), armor, ARM)
		-- thigh rig
		box(side .. "UpperLeg", V(0.2, 0.42, 0.34), CF(s * 0.4 * b, 0.12, 0), dark, M.Leather)
		place(side .. "UpperLeg", "belt", CF(0, 0.26, 0), V(0.64 * b, 0.5, 0.95 * b), dark, M.Leather)
		place(side .. "UpperLeg", "belt", CF(0, -0.05, 0), V(0.6 * b, 0.4, 0.88 * b), dark, M.Leather)
	end
	place("LowerTorso", "belt", CF(0, 0.16, 0), V(b * w, 1, b), dark, M.Leather)
	box("LowerTorso", V(0.24, 0.17, 0.08), CF(0, 0.16, -0.45 * b), trim, M.Metal)
	for _, x in { -0.36, 0.36 } do
		box("LowerTorso", V(0.24, 0.26, 0.17), CF(x, 0.1, -0.42 * b) * ANG(0, rad(-x * 60), 0), armor, M.Fabric)
	end
	for _, x in { -0.3, 0, 0.3 } do
		box("LowerTorso", V(0.25, 0.28, 0.17), CF(x, 0.1, 0.44 * b), armor, M.Fabric)
	end

	-- plate carrier -------------------------------------------------------------
	if not gear.novest then
		place("UpperTorso", "vestSide", CF(), V(b * w * 1.03, 1, b * 1.03), dark, M.Fabric)
		place("UpperTorso", "vestF", CF(), V(b * w, 1, b), armor, ARM, { shadow = true })
		place("UpperTorso", "vestB", CF(), V(b * w, 1, b), armor, ARM, { shadow = true })
		for _, x in { -0.46, 0.46 } do
			box("UpperTorso", V(0.2, 0.07, 0.78), CF(x * b * w, 0.47, 0.02) * ANG(0, 0, rad(-x * 34)), dark, M.Fabric)
		end
		-- magazine row, radio, chest light
		for _, x in { -0.31, 0, 0.31 } do
			box("UpperTorso", V(0.26, 0.38, 0.14), CF(x * b, -0.31, -0.58 * b), dark, M.Fabric)
			box("UpperTorso", V(0.23, 0.08, 0.15), CF(x * b, -0.15, -0.585 * b), armor, M.Fabric)
		end
		box("UpperTorso", V(0.17, 0.34, 0.12), CF(-0.42 * b, 0.13, -0.6 * b), dark, M.SmoothPlastic)
		place("UpperTorso", "tube", CF(-0.47 * b, 0.42, -0.58 * b), V(0.03, 0.34, 0.03), dark)
		neon("UpperTorso", V(0.3, 0.045, 0.05), CF(0.2 * b, 0.14, -0.63 * b))
		neon("UpperTorso", V(0.12, 0.045, 0.05), CF(0.29 * b, 0.05, -0.63 * b))
	end
	if gear.pack then
		box("UpperTorso", V(0.9, 0.95, 0.36), CF(0, -0.05, 0.72 * b), armor, M.Fabric, { shadow = true })
		for _, x in { -0.3, 0.3 } do
			place("UpperTorso", "tube", CF(x, 0.05, 0.94 * b), V(0.2, 0.7, 0.2), dark, M.Metal)
			neon("UpperTorso", V(0.1, 0.4, 0.05), CF(x, 0.05, 1.05 * b))
		end
	end
	if gear.core then
		place("UpperTorso", "orb", CF(0, 0.12, -0.6 * b), V(0.5, 0.5, 0.2), dark, M.Metal)
		place("UpperTorso", "orb", CF(0, 0.12, -0.66 * b), V(0.34, 0.34, 0.16), glow, M.Neon)
	end
	if gear.collar then
		place("UpperTorso", "collar", CF(), V(b, 1, b), cloth, M.Fabric)
	end
	if gear.hugecollar then
		place("UpperTorso", "hugecollar", CF(), V(b * 0.92, 1, b * 0.92), armor, ARM, { shadow = true })
	end
	for _, side in { "Left", "Right" } do
		local s = if side == "Left" then -1 else 1
		local out = ANG(0, rad(-s * 90), 0)
		if gear.pads or gear.bigpads then
			local k = if gear.bigpads then 1.28 else 0.98
			place(side .. "UpperArm", "pauldron", CF(s * 0.05, 0.3, 0) * out, k * b, armor, ARM, { shadow = true })
			place(side .. "UpperArm", "pauldron2", CF(s * 0.05, 0.1, 0) * out, k * b * 0.98, trim, ARM)
			neon(side .. "UpperArm", V(0.05, 0.05, 0.3 * k), CF(s * 0.47 * k * b, 0.27, 0))
		end
		if gear.spikes then
			for i = 0, 2 do
				place(side .. "UpperArm", "spike", CF(s * (0.3 + i * 0.1) * b, 0.78 - i * 0.2, 0.05) * ANG(0, rad(-s * 90), 0) * ANG(rad(-(24 + i * 26)), 0, 0), V(0.2, 0.62 - i * 0.1, 0.24), trim, M.Metal)
			end
		end
		if gear.gauntlets then
			place(side .. "LowerArm", "gauntlet", CF(0, -0.22, 0), V(1.04 * b, 1.12, 1.04 * b), armor, M.Metal, { main = true })
			place(side .. "LowerArm", "belt", CF(0, -0.42, 0), V(0.72 * b, 0.8, 1.0 * b), glow, M.Neon)
			for _, z in { -0.3, 0.3 } do
				place(side .. "LowerArm", "tube", CF(s * 0.3 * b, -0.05, z * 0.7), V(0.13, 0.62, 0.13), trim, M.Metal)
			end
			for i = -1, 1 do
				place(side .. "LowerArm", "orb", CF(i * 0.2, -0.98, -0.02), V(0.2, 0.24, 0.26), trim, M.Metal)
			end
		end
		if gear.legplates then
			place(side .. "UpperLeg", "cuisse", CF(0, 0, 0), V(b, 1, b), armor, ARM)
			place(side .. "LowerLeg", "shin", CF(0, 0, 0), V(b, 1, b), armor, ARM)
			neon(side .. "LowerLeg", V(0.04, 0.4, 0.04), CF(0, 0, -0.33 * b))
		else
			place(side .. "LowerLeg", "shin", CF(0, -0.02, 0), V(b * 0.95, 0.9, b * 0.95), armor, ARM)
		end
	end

	-- heads -------------------------------------------------------------------------
	local h = look.head
	local GLOSS = { main = true, refl = 0.12 }
	local function slitEyes(y, z, sc)
		for _, s in { -1, 1 } do
			place("Head", "eye", CF(s * 0.17, y, z) * ANG(0, rad(-s * 16), rad(s * 10)), V(-s * sc, sc, sc) * V(-s, 1, 1), glow, M.Neon)
		end
	end
	if h == "operator" then -- balaclava, ballistic helmet, wide goggles, respirator
		place("Head", "head", CF(), nil, dark, M.Fabric, MAIN)
		place("Head", "helmet", CF(0, 0.05, 0), nil, armor, ARM, GLOSS)
		place("Head", "helmband", CF(0, 0.04, 0), nil, armor, ARM)
		place("Head", "goggle", CF(0, 0.06, 0), nil, dark, M.Rubber)
		place("Head", "lens", CF(0, 0.06, -0.01), nil, glow, M.Neon)
		place("Head", "lowermask", CF(), nil, trim, M.SmoothPlastic)
		place("Head", "snout", CF(0, -0.3, -0.58) * ANG(rad(-12), 0, 0), 0.95, dark, M.Rubber)
		for _, s in { -1, 1 } do
			place("Head", "filter", CF(s * 0.27, -0.33, -0.5) * ANG(0, rad(-s * 38), 0) * ANG(rad(90), 0, 0), 0.92, trim, M.Metal)
			box("Head", V(0.07, 0.14, 0.42), CF(s * 0.52, 0.17, 0.05), dark, M.SmoothPlastic)
			place("Head", "filter", CF(s * 0.5, -0.12, 0.08) * ANG(0, 0, rad(90)), V(1.1, 0.7, 1.1), dark, M.SmoothPlastic)
		end
		box("Head", V(0.2, 0.16, 0.12), CF(0, 0.4, -0.5) * ANG(rad(-24), 0, 0), dark, M.Metal)
	elseif h == "racer" then -- seamless helmet with one razor line
		place("Head", "fullhelm", CF(), nil, armor, M.SmoothPlastic, { main = true, refl = 0.18 })
		place("Head", "visorL", CF(), nil, Color3.fromRGB(8, 8, 12), M.Glass, { refl = 0.3 })
		place("Head", "slit", CF(0, 0.1, -0.015), nil, glow, M.Neon)
		for _, s in { -1, 1 } do
			place("Head", "spike", CF(s * 0.42, 0.24, 0.34) * ANG(rad(62), 0, rad(-s * 10)), V(0.12, 0.9, 0.24), trim, M.Metal)
			neon("Head", V(0.03, 0.05, 0.4), CF(s * 0.5, 0.0, 0.16) * ANG(rad(18), 0, 0))
		end
	elseif h == "ghost" then -- half mask, narrow eyes, hair
		place("Head", "head", CF(), nil, look.skin or dark, M.SmoothPlastic, MAIN)
		place("Head", "lowermask", CF(), 1.02, armor, M.SmoothPlastic, { refl = 0.1 })
		slitEyes(0.04, -0.5, 1.05)
		neon("Head", V(0.03, 0.2, 0.04), CF(-0.13, -0.3, -0.52) * ANG(0, 0, rad(16)))
		neon("Head", V(0.03, 0.2, 0.04), CF(0.13, -0.3, -0.52) * ANG(0, 0, rad(-16)))
	elseif h == "juggernaut" then -- bomb suit
		place("Head", "fullhelm", CF(0, 0.05, 0.02), V(1.14, 1.08, 1.06), armor, ARM, MAIN)
		place("Head", "goggle", CF(0, 0.1, -0.05), V(1.12, 1.35, 1.1), trim, M.Metal)
		place("Head", "lens", CF(0, 0.1, -0.07), V(1.14, 0.75, 1.13), glow, M.Neon)
		place("Head", "snout", CF(0, -0.32, -0.62), V(1.7, 1.1, 1), dark, M.Metal)
		for i = -2, 2 do
			box("Head", V(0.035, 0.18, 0.05), CF(i * 0.085, -0.31, -0.81), trim, M.Metal)
		end
	elseif h == "stalker" then -- deep hood, quad optics
		place("Head", "head", CF(), nil, dark, M.Fabric, MAIN)
		place("Head", "hoodback", CF(0, 0, 0.03), nil, cloth, M.Fabric)
		place("Head", "hood", CF(0, 0.02, 0), nil, cloth, M.Fabric, MAIN)
		place("Head", "lowermask", CF(), nil, armor, M.SmoothPlastic)
		box("Head", V(0.66, 0.18, 0.14), CF(0, 0.08, -0.5), dark, M.SmoothPlastic)
		for i, x in { -0.27, -0.095, 0.095, 0.27 } do
			local c = CF(x, 0.08, -0.62 + math.abs(x) * 0.25) * ANG(0, rad(-x * 60), 0) * ANG(rad(90), 0, 0)
			place("Head", "filter", c, V(0.56, 1.0, 0.56), armor, M.Metal)
			place("Head", "filter", c * CF(0, -0.11, 0), V(0.42, 0.3, 0.42), glow, M.Neon)
		end
	elseif h == "seraph" then -- narrow crested helm + halo
		place("Head", "fullhelm", CF(), V(0.97, 1.02, 0.98), armor, M.SmoothPlastic, { main = true, refl = 0.15 })
		place("Head", "slit", CF(0, 0.06, 0), V(0.98, 0.9, 1.0), glow, M.Neon)
		neon("Head", V(0.045, 0.52, 0.05), CF(0, -0.2, -0.6) * ANG(rad(10), 0, 0))
		place("Head", "spike", CF(0, 0.66, -0.1) * ANG(rad(24), 0, 0), V(0.12, 0.8, 0.7), trim, M.Metal)
		for _, s in { -1, 1 } do
			place("Head", "feather", CF(s * 0.44, 0.1, 0.06) * ANG(rad(48), 0, rad(-s * 14)), V(1.2, 0.5, 1), trim, M.Metal)
		end
		place("Head", "halo", CF(0, 0.3, 0.6) * ANG(rad(90), 0, 0), 1.12, glow, M.Neon)
	elseif h == "skull" then -- bone respirator
		place("Head", "head", CF(), nil, dark, M.Fabric, MAIN)
		if not look.hair then
			place("Head", "helmet", CF(0, 0.04, 0.03), V(0.98, 1, 0.97), armor, ARM, GLOSS)
		end
		place("Head", "skull", CF(), 1.02, look.bone or Color3.fromRGB(196, 188, 176), M.SmoothPlastic, { main = true })
		for _, s in { -1, 1 } do
			place("Head", "socket", CF(s * 0.18, 0.05, -0.54) * ANG(0, rad(-s * 14), rad(s * 8)), 1.05, Color3.fromRGB(8, 6, 10), M.SmoothPlastic)
			place("Head", "eye", CF(s * 0.18, 0.045, -0.585) * ANG(0, rad(-s * 14), rad(s * 14)), 0.75, glow, M.Neon)
			place("Head", "filter", CF(s * 0.27, -0.36, -0.42) * ANG(0, rad(-s * 46), 0) * ANG(rad(90), 0, 0), 0.8, dark, M.Metal)
		end
		place("Head", "socket", CF(0, -0.13, -0.57), V(0.42, 0.75, 0.8), Color3.fromRGB(8, 6, 10))
		for i = -2, 2 do
			box("Head", V(0.022, 0.16, 0.05), CF(i * 0.07, -0.34, -0.555 + math.abs(i) * 0.012), Color3.fromRGB(12, 9, 14))
		end
	elseif h == "oracle" then -- mirror mask under a tall hood
		place("Head", "faceless", CF(), nil, Color3.fromRGB(10, 10, 20), M.SmoothPlastic, { main = true, refl = 0.25 })
		place("Head", "hoodback", CF(0, 0, 0.04), nil, cloth, M.Fabric)
		place("Head", "hoodtall", CF(), nil, cloth, M.Fabric, MAIN)
		place("Head", "eye", CF(0, 0.12, -0.57) * ANG(0, 0, rad(90)), V(1.7, 1.5, 1), glow, M.Neon)
		neon("Head", V(0.02, 0.62, 0.03), CF(0, -0.02, -0.565))
	elseif h == "riot" then -- rank-and-file troopers
		place("Head", "head", CF(), nil, dark, M.Fabric, MAIN)
		place("Head", "helmet", CF(0, 0.04, 0), 1.03, armor, ARM, GLOSS)
		place("Head", "helmband", CF(0, 0.03, 0), 1.03, armor, ARM)
		place("Head", "visorL", CF(0, -0.08, 0), V(1, 1.5, 1), Color3.fromRGB(10, 8, 14), M.Glass, { refl = 0.25 })
		place("Head", "slit", CF(0, 0.02, -0.01), V(1, 0.8, 1), glow, M.Neon)
	end
	if gear.horns then
		for _, s in { -1, 1 } do
			place("Head", "horn", CF(s * 0.4, 0.62, -0.08) * ANG(0, 0, rad(-s * 34)) * ANG(0, if s < 0 then math.pi else 0, 0), V(1.35, 1.0, 1.35), trim, M.Metal)
		end
	end
	if gear.crown then
		for i = -3, 3 do
			place("Head", "spike", ANG(0, rad(-i * 27), 0) * CF(0, 0.55 - math.abs(i) * 0.03, -0.5) * ANG(rad(10), 0, 0) * ANG(0, math.pi, 0), V(0.13, 0.75 - math.abs(i) * 0.13, 0.13), glow, M.Neon)
		end
	end
	if look.hair then
		place("Head", "haircap", CF(), nil, look.hair, M.SmoothPlastic, MAIN)
		place("Head", "fringe", CF(), nil, look.hair, M.SmoothPlastic)
		for i = -3, 3 do
			place("Head", "lock", CF(i * 0.12, 0.42, 0.3 - math.abs(i) * 0.04) * ANG(rad(72 - math.abs(i) * 8), 0, rad(i * 13)) * ANG(math.pi, 0, 0), V(1, 0.7, 1), look.hair)
		end
		for _, s in { -1, 1 } do
			place("Head", "lock", CF(s * 0.42, -0.16, -0.22) * ANG(rad(6), 0, rad(-s * 4)), V(0.7, 0.95, 0.8), look.hair)
		end
		if gear.ponytail then
			place("Head", "orb", CF(0, 0.22, 0.5), V(0.24, 0.24, 0.2), glow, M.Neon)
			place("Hair1", "lock", CF(0, 0, 0), V(1.7, 1.15, 1.6), look.hair, nil, MAIN)
			place("Hair2", "lock", CF(0, -0.05, 0), V(1.5, 1.25, 1.4), look.hair, nil, MAIN)
		end
	end

	-- cloth ------------------------------------------------------------------------------
	if parts.Cape1 then
		place("UpperTorso", "mantle", CF(), V(b * 0.97, 1, b * 0.97), cloth, M.Fabric, MAIN)
		place("Cape1", "cape", CF(), V(b, 1, 1), cloth, M.Fabric, MAIN)
		if parts.Cape3 then
			place("Cape2", "cape", CF(), V(b * 1.12, 1, 1.1), cloth, M.Fabric, MAIN)
			place("Cape3", "capeend", CF(), V(b * 1.12, 1, 1.1), cloth, M.Fabric, MAIN)
		else
			place("Cape2", "capeend", CF(), V(b * 0.95, 1, 1), cloth, M.Fabric, MAIN)
		end
	end
	if parts.CoatB then
		for _, q in { { "CoatB", 0, 1.35 }, { "CoatL", 90, 1.0 }, { "CoatR", -90, 1.0 } } do
			place(q[1], "coatpanel", ANG(0, rad(-q[2]), 0), V(q[3] * b, 1, 1.2), cloth, M.Fabric, MAIN)
		end
	end
	if gear.wings then -- drone blades hovering behind the back
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				local c = CF(s * (0.42 + i * 0.12), 0.5 - i * 0.22, 0.75) * ANG(rad(-10), 0, rad(-s * (30 + i * 24)))
				place("UpperTorso", "feather", c, V(1.6, 0.95 - i * 0.1, 1.15), armor, M.Metal)
				place("UpperTorso", "feather", c * CF(0, 0.08, -0.03), V(1.7, 0.86 - i * 0.1, 0.35), glow, M.Neon)
			end
		end
	end

	-- weapons --------------------------------------------------------------------------------
	local wp = look.weapon
	local FWD = ANG(rad(-90), 0, 0)
	local STEEL = Color3.fromRGB(58, 60, 70)
	if wp == "katana" then
		place("WeaponGrip", "tube", CF(0, 0, 0.12) * FWD, V(0.11, 0.95, 0.15), dark, M.Fabric)
		place("WeaponGrip", "guard", CF(0, 0, -0.38) * FWD, V(1, 1, 1), trim, M.Metal)
		place("WeaponGrip", "katana", CF(0, 0, -0.42) * FWD, 1.05, Color3.fromRGB(150, 160, 178), M.Metal, { refl = 0.2, main = true })
		place("WeaponGrip", "katanaedge", CF(0, 0, -0.42) * FWD, 1.05, glow, M.Neon)
	elseif wp == "greatsword" then
		place("WeaponGrip", "tube", CF(0, 0, 0.3) * FWD, V(0.14, 1.4, 0.16), dark, M.Leather)
		place("WeaponGrip", "orb", CF(0, 0, 1.05), 0.26, glow, M.Neon)
		place("WeaponGrip", "bigguard", CF(0, 0, -0.42), V(1.2, 1.25, 1.2), trim, M.Metal)
		place("WeaponGrip", "greatblade", CF(0, 0, -0.5) * FWD, V(1.3, 1, 1.15), STEEL, M.Metal, { refl = 0.12, main = true })
		place("WeaponGrip", "fuller", CF(0, 0, -0.5) * FWD, V(1.5, 1, 1.2), glow, M.Neon)
	elseif wp == "spear" then
		place("WeaponGrip", "tube", CF(0, 0, -0.3) * FWD, V(0.12, 5.2, 0.12), dark, M.Metal)
		place("WeaponGrip", "guard", CF(0, 0, -2.85) * FWD, V(1, 2.4, 1), trim, M.Metal)
		place("WeaponGrip", "spearhead", CF(0, 0, -2.9) * FWD, V(1.5, 1.15, 1.35), STEEL:Lerp(trim, 0.5), M.Metal, { refl = 0.15, main = true })
		place("WeaponGrip", "spearhead", CF(0, 0, -2.95) * FWD, V(1.75, 1.05, 0.5), glow, M.Neon)
		place("WeaponGrip", "spike", CF(0, 0, 2.5) * ANG(rad(90), 0, 0), V(0.14, 0.6, 0.14), trim, M.Metal)
	elseif wp == "daggers" then
		for _, g in { "WeaponGrip", "WeaponGrip2" } do
			place(g, "tube", CF(0, 0, 0.08) * FWD, V(0.1, 0.55, 0.13), dark, M.Leather)
			place(g, "guard", CF(0, 0, -0.22) * FWD, V(0.8, 1, 0.8), trim, M.Metal)
			place(g, "dagger", CF(0, 0, -0.24) * FWD, V(1.2, 1.2, 1.2), STEEL, M.Metal, { refl = 0.15, main = true })
			place(g, "dagger", CF(0, 0, -0.26) * FWD, V(1.5, 1.12, 0.35), glow, M.Neon)
		end
	elseif wp == "orbs" then
		for _, g in { "WeaponGrip", "WeaponGrip2" } do
			place(g, "orb", CF(0, -0.45, 0), 0.42, glow, M.Neon)
			place(g, "halo", CF(0, -0.45, 0) * ANG(0.5, 0, 0.3), 0.62, trim, M.Metal)
			place(g, "halo", CF(0, -0.45, 0) * ANG(-0.9, 0, 0.8), 0.5, glow, M.Neon)
		end
	end

	-- trails --------------------------------------------------------------------------------------
	local function trail(name, base, a, c, life, width0, tr)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "T0", "T1"
		a0.CFrame, a1.CFrame = a, c
		a0.Parent, a1.Parent = parts[base], parts[base]
		local t = Instance.new("Trail")
		t.Name = name
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = ColorSequence.new(glow:Lerp(Color3.new(1, 1, 1), if name == "EyeTrail" then 0.1 else 0.7), glow)
		t.Transparency = NumberSequence.new(tr, 1)
		t.WidthScale = NumberSequence.new(1, width0)
		t.Lifetime = life
		t.LightEmission = 1
		t.LightInfluence = 0
		t.FaceCamera = name == "EyeTrail"
		t.Enabled = name == "EyeTrail"
		t.Parent = parts[base]
	end
	local reach = ({ katana = 3.7, greatsword = 5, spear = 4.6, daggers = 1.95 })[wp]
	if reach then
		trail("SwingTrail", "WeaponGrip", CF(0, 0, -reach * 0.3), CF(0, 0, -reach), 0.2, 0.4, 0.2)
		if wp == "daggers" then
			trail("SwingTrail", "WeaponGrip2", CF(0, 0, -reach * 0.3), CF(0, 0, -reach), 0.2, 0.4, 0.2)
		end
	else
		trail("SwingTrail", "RightLowerArm", CF(-0.3, -0.75, 0), CF(0.3, -0.75, 0), 0.2, 0.4, 0.2)
		trail("SwingTrail", "LeftLowerArm", CF(-0.3, -0.75, 0), CF(0.3, -0.75, 0), 0.2, 0.4, 0.2)
	end
	trail("SwingTrail", "RightLowerLeg", CF(-0.3, -0.6, 0), CF(0.3, -0.6, 0), 0.2, 0.4, 0.3)
	trail("SwingTrail", "LeftLowerLeg", CF(-0.3, -0.6, 0), CF(0.3, -0.6, 0), 0.2, 0.4, 0.3)
	-- light streaks from the eyes: the signature look when they move
	for _, s in { -1, 1 } do
		trail("EyeTrail", "Head", CF(s * 0.2, 0.12, -0.6), CF(s * 0.2, 0.02, -0.6), 0.38, 0, 0.15)
	end

	model:SetAttribute("Pieces", #decos)
	model.PrimaryPart = hrp
	return model, { parts = parts, joints = joints, decos = decos }
end

function Rig.addHumanoid(model, speed: number)
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.RequiresNeck = false
	h.BreakJointsOnDeath = false
	h.AutomaticScalingEnabled = false
	h.HipHeight = 2
	h.WalkSpeed = speed
	h.UseJumpPower = true
	h.JumpPower = 55
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.Parent = model
	return h
end

-- lowest foot height above the floor for a pose, in the root part's frame (root centre is 3 up)
function Rig.footHeight(pose): number
	local J = Rig.Joints
	local hip = J.Root[3] * (pose.Root or CFrame.identity)
	local low = math.huge
	for _, s in { "L", "R" } do
		local foot = hip * J[s .. "H"][3] * (pose[s .. "H"] or CFrame.identity) * J[s .. "H"][4]:Inverse() * J[s .. "K"][3] * (pose[s .. "K"] or CFrame.identity) * J[s .. "K"][4]:Inverse() * J[s .. "A"][3] * (pose[s .. "A"] or CFrame.identity)
		-- sole: heel and toe
		low = math.min(low, (foot * V(0, -0.28, 0.28)).Y, (foot * V(0, -0.28, -0.66)).Y)
	end
	return low + 3
end

-- Forward kinematics for menu previews, where physics joints do not run
function Rig.applyPose(info, rootCF: CFrame, pose, scale: number?)
	local s = scale or 1
	local p = info.parts
	p.HumanoidRootPart.CFrame = rootCF
	local function sc(cf)
		return if s == 1 then cf else CFrame.new(cf.Position * s) * cf.Rotation
	end
	for _, jn in Rig.Order do
		local j = Rig.Joints[jn]
		if p[j[1]] and p[j[2]] then
			p[j[2]].CFrame = p[j[1]].CFrame * sc(j[3]) * sc(pose[jn] or CFrame.identity) * sc(j[4]):Inverse()
		end
	end
	for _, d in info.decos do
		d.part.CFrame = p[d.base].CFrame * sc(if d.part.Name == "Mesh" then d.up else d.offset)
	end
end

return Rig
