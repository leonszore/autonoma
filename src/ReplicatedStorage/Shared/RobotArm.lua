-- Shared robot arm: the server builds it (WorldBuilder), every client poses it (GarageFX).
-- Four joints: yaw (turret), shoulder, elbow, wrist. Forward = +Z of the arm's origin.
-- Poses are client-only CFrame changes on anchored parts, so animation costs no network.

local CollectionService = game:GetService("CollectionService")

local RobotArm = {}

RobotArm.Tag = "RobotArm"
RobotArm.UPPER = 5.5
RobotArm.FORE = 4.2

local rgb = Color3.fromRGB
local SHELL = rgb(226, 224, 219) -- white composite shell
local JOINT = rgb(34, 37, 42)
local STRIP = rgb(150, 205, 230) -- cool status light
local AMBER = rgb(242, 162, 58)

local ORDER = { "Turret", "ShoulderJoint", "UpperArm", "ElbowJoint", "Forearm", "Strip", "Wrist", "Tool", "Tip" }
RobotArm.Moving = ORDER

local function mk(m, name, size, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = name == "UpperArm" or name == "Forearm"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = m
	return p
end

-- Joint frames for a pose. origin = floor point under the arm, +Z facing the work.
function RobotArm.Frames(origin, yaw, shoulder, elbow, wrist)
	local turret = origin * CFrame.Angles(0, yaw, 0)
	local s = turret * CFrame.new(0, 3, 0) * CFrame.Angles(shoulder, 0, 0)
	local e = s * CFrame.new(0, RobotArm.UPPER, 0) * CFrame.Angles(elbow, 0, 0)
	local w = e * CFrame.new(0, RobotArm.FORE, 0) * CFrame.Angles(wrist, 0, 0)
	-- joint cylinders: the Cylinder shape axis is X, which is already the pivot axis
	return {
		Turret = turret * CFrame.new(0, 1.9, 0),
		ShoulderJoint = s,
		UpperArm = s * CFrame.new(0, RobotArm.UPPER / 2, 0),
		ElbowJoint = e,
		Forearm = e * CFrame.new(0, RobotArm.FORE / 2, 0),
		Strip = e * CFrame.new(0, RobotArm.FORE / 2, 0.46),
		Wrist = w,
		Tool = w * CFrame.new(0, 0.75, 0),
		Tip = w * CFrame.new(0, 1.35, 0),
	}
end

function RobotArm.Build(parent, name, origin)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Origin", origin)
	local M = Enum.Material
	local base = mk(m, "Base", Vector3.new(0.9, 3.6, 3.6), JOINT, M.Metal, Enum.PartType.Cylinder)
	base.CFrame = origin * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90))
	base.CanCollide = true
	local ring = mk(m, "BaseRing", Vector3.new(0.12, 3.8, 3.8), AMBER, M.Neon, Enum.PartType.Cylinder)
	ring.CFrame = origin * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90))
	mk(m, "Turret", Vector3.new(2.3, 1.8, 2.3), SHELL, M.SmoothPlastic)
	mk(m, "ShoulderJoint", Vector3.new(2.6, 1.7, 1.7), JOINT, M.Metal, Enum.PartType.Cylinder)
	mk(m, "UpperArm", Vector3.new(1.25, RobotArm.UPPER, 1.25), SHELL, M.SmoothPlastic)
	mk(m, "ElbowJoint", Vector3.new(2.0, 1.35, 1.35), JOINT, M.Metal, Enum.PartType.Cylinder)
	mk(m, "Forearm", Vector3.new(0.9, RobotArm.FORE, 0.9), SHELL, M.SmoothPlastic)
	mk(m, "Strip", Vector3.new(0.3, RobotArm.FORE * 0.7, 0.06), STRIP, M.Neon)
	mk(m, "Wrist", Vector3.new(0.95, 0.95, 0.95), JOINT, M.Metal, Enum.PartType.Ball)
	mk(m, "Tool", Vector3.new(0.6, 1.1, 0.6), JOINT, M.Metal)
	mk(m, "Tip", Vector3.new(0.3, 0.3, 0.3), AMBER, M.Neon, Enum.PartType.Ball)
	RobotArm.Pose(m, 0, -0.15, 2.5, 1.5, true)
	m.Parent = parent
	CollectionService:AddTag(m, RobotArm.Tag)
	return m
end

-- Returns the origin CFrame, or nil if the model is not fully streamed in.
function RobotArm.Origin(m)
	local o = m:GetAttribute("Origin")
	if typeof(o) == "CFrame" then
		return o
	end
	local base = m:FindFirstChild("Base")
	return base and base.CFrame * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.new(0, -0.45, 0) or nil
end

-- Poses the arm. With `direct`, sets CFrames one by one (server build); otherwise returns parts, cframes
-- for workspace:BulkMoveTo so a client can move many arms in one call.
function RobotArm.Pose(m, yaw, shoulder, elbow, wrist, direct, partsOut, cfsOut)
	local origin = RobotArm.Origin(m)
	if not origin then
		return
	end
	local f = RobotArm.Frames(origin, yaw, shoulder, elbow, wrist)
	for _, n in ipairs(ORDER) do
		local p = m:FindFirstChild(n)
		if p then
			if direct then
				p.CFrame = f[n]
			else
				table.insert(partsOut, p)
				table.insert(cfsOut, f[n])
			end
		end
	end
end

return RobotArm
