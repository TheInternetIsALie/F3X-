local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local rootPart = char:WaitForChild("HumanoidRootPart")


local function findSyncAPI(container)
	for _, v in container:GetDescendants() do
		if v.Name == "SyncAPI" then
			return v.Parent
		end
	end
end

local tool = findSyncAPI(player) or findSyncAPI(game.ReplicatedStorage)
local remote = tool
	and tool:FindFirstChild("SyncAPI")
	and tool.SyncAPI:FindFirstChild("ServerEndpoint")

local function remoteExecute(args)
	if remote then
		remote:InvokeServer(unpack(args))
	end
end


local function SetCollision(part, boolean)
	remoteExecute({ "SyncCollision", { { Part = part, CanCollide = boolean } } })
end

local function CreatePart(cf, parent)
	remoteExecute({ "CreatePart", "Normal", cf, parent })
end

local FE_SIZE = Vector3.new(0.01, 0.01, 0.01)

local function Resize(part, size, cf)
	remoteExecute({ "SyncResize", { { Part = part, CFrame = cf, Size = size } } })
end

local function AddMesh(part)
	remoteExecute({ "CreateMeshes", { { Part = part } } })
end

local function SetMesh(part, meshid)
	remoteExecute({ "SyncMesh", { { Part = part, MeshId = "rbxassetid://" .. meshid } } })
end

local function SetName(part, name)
	remoteExecute({ "SetName", { part }, name })
end

local function SetLocked(part, boolean)
	remoteExecute({ "SetLocked", { part }, boolean })
end

local function SetTrans(part, transparency)
	remoteExecute({ "SyncMaterial", { { Part = part, Transparency = transparency } } })
end

local function Color(part, color)
	remoteExecute({ "SyncColor", { { Part = part, Color = color, UnionColoring = false } } })
end


if not char:FindFirstChild("Torso") then
	return
end

local torso = char.Torso


pcall(function()
	for _, name in ipairs({ "Right Arm", "Left Arm", "Torso", "Left Leg", "Right Leg", "Head" }) do
		local p = char[name]
		if p then SetTrans(p, 1) end
	end
end)


local partNames = {
	"Right Arm FE", "Left Arm FE",
	"Right Leg FE", "Left Leg FE",
	"Head FE", "Torso FE",
}

local spawnCF = rootPart.CFrame * CFrame.new(0, 3, 0)

for _ = 1, #partNames do
	CreatePart(spawnCF, torso)
end

local feParts = {}
local ok = pcall(function()
	for _, name in ipairs(partNames) do
		local p = torso:WaitForChild("Part", 5)
		if p then
			SetCollision(p, false)
			Resize(p, Vector3.new(0.9, 1.9, 0.9), spawnCF)
			SetName(p, name)
			feParts[name] = p
		end
	end
end)
if not ok then return end


pcall(function()
	local head = feParts["Head FE"]
	local torsoFE = feParts["Torso FE"]

	if head then
		AddMesh(head)
		SetMesh(head, "6571349341")
		Color(head, Color3.fromRGB(255, 255, 255))
	end
	if torsoFE then
		AddMesh(torsoFE)
		SetMesh(torsoFE, "12800536037")
		Color(torsoFE, Color3.fromRGB(180, 210, 228))
	end

	for _, name in ipairs({ "Left Leg FE", "Right Leg FE", "Right Arm FE", "Left Arm FE" }) do
		local limb = feParts[name]
		if limb then
			AddMesh(limb)
			SetMesh(limb, "127739625807358")
		end
	end

	Color(feParts["Right Arm FE"], Color3.fromRGB(255, 255, 255))
	Color(feParts["Left Arm FE"],  Color3.fromRGB(255, 255, 255))
	Color(feParts["Right Leg FE"], Color3.fromRGB(20, 20, 20))
	Color(feParts["Left Leg FE"],  Color3.fromRGB(20, 20, 20))

	for _, name in ipairs(partNames) do
		local p = feParts[name]
		if p then SetLocked(p, true) end
	end
end)


local rightArm = char:FindFirstChild("Right Arm")
local leftArm  = char:FindFirstChild("Left Arm")
local rightLeg = char:FindFirstChild("Right Leg")
local leftLeg  = char:FindFirstChild("Left Leg")
local head     = char:FindFirstChild("Head")

local feRightArm = feParts["Right Arm FE"]
local feLeftArm  = feParts["Left Arm FE"]
local feRightLeg = feParts["Right Leg FE"]
local feLeftLeg  = feParts["Left Leg FE"]
local feHead     = feParts["Head FE"]
local feTorso    = feParts["Torso FE"]


local MAX_ENTRIES = 6
local entryPool = table.create(MAX_ENTRIES)
for i = 1, MAX_ENTRIES do
	entryPool[i] = { Part = nil, CFrame = CFrame.identity }
end


local function MoveParts(entries, count)
	
	for i = 1, count do
		local e = entries[i]
		local part = e.Part
		part.CFrame = e.CFrame
		part.Size = FE_SIZE
	end

	
	task.spawn(function()
		local payload = table.create(count)
		for i = 1, count do
			local e = entries[i]
			payload[i] = { Part = e.Part, CFrame = e.CFrame, Size = FE_SIZE }
		end
		remoteExecute({ "SyncResize", payload })
	end)
end


local animTick = 0

local POS_EPS = 0.02
local ROT_EPS = 0.9995

local function step(dt)
	local speed = rootPart.AssemblyLinearVelocity.Magnitude
	local isMoving = speed > 0.5
	local count = 0

	local function add(fe, real, goalCF)
		if not fe or not real then return end
		local goal = goalCF or real.CFrame
		local cur = fe.CFrame

		if (cur.Position - goal.Position).Magnitude < POS_EPS
			and cur.LookVector:Dot(goal.LookVector) > ROT_EPS then
			return
		end

		count += 1
		local slot = entryPool[count]
		slot.Part = fe
		slot.CFrame = goal
	end

	if not isMoving then
		animTick += dt * 2
		local bob = math.sin(animTick) * 0.03

		add(feRightArm, rightArm, rightArm and rightArm.CFrame * CFrame.new(0, bob, 0))
		add(feLeftArm,  leftArm,  leftArm  and leftArm.CFrame  * CFrame.new(0, -bob, 0))
		add(feLeftLeg,  leftLeg)
		add(feRightLeg, rightLeg)
		add(feHead,     head,     head    and head.CFrame * CFrame.new(0, bob * 0.5, 0))
		add(feTorso,    torso,    torso   and torso.CFrame * CFrame.new(0, bob, 0))
	else
		animTick += dt * 8
		local swing = math.sin(animTick) * 0.15

		add(feRightArm, rightArm, rightArm and rightArm.CFrame * CFrame.Angles(swing, 0, 0))
		add(feLeftArm,  leftArm,  leftArm  and leftArm.CFrame  * CFrame.Angles(-swing, 0, 0))
		add(feLeftLeg,  leftLeg,  leftLeg  and leftLeg.CFrame  * CFrame.Angles(swing, 0, 0))
		add(feRightLeg, rightLeg, rightLeg and rightLeg.CFrame * CFrame.Angles(-swing, 0, 0))
		add(feHead,     head)
		add(feTorso,    torso)
	end

	if count > 0 then
		MoveParts(entryPool, count)
	end
end

RunService.RenderStepped:Connect(function(dt)
	pcall(step, dt)
end)
