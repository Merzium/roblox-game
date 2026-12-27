--!strict
-- 3D picture of an object in a ViewportFrame. Models are built a few per frame, so a full Codex
-- opens without a hitch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Economy = require(ReplicatedStorage.Shared.Logic.Economy)
local Icons = require(script.Parent.Icons)
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)
local Theme = require(script.Parent.Theme)

local PER_FRAME = 2
local SHADOW = Color3.fromRGB(16, 10, 26)

local Portrait = {}
local queue: { ViewportFrame } = {}
local running: RBXScriptConnection? = nil

local function build(view: ViewportFrame)
	local species = view:GetAttribute("Species") :: string
	local builder = require(ReplicatedStorage.Shared.Visual.CreatureModel) :: any
	local ok, model = pcall(builder.build, species, view:GetAttribute("Level"), view:GetAttribute("Mutation"))
	view:ClearAllChildren()
	if not ok or not model then
		warn(`[Portrait] {species}: {model}`)
		Icons.new(view, "eye", 40, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), tint = Theme.soft })
		return
	end
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	local radius = math.max(size.X, size.Y, size.Z * 0.8) / 2
	local distance = radius / math.tan(math.rad(12)) * 1.12
	local from = box.Position + Vector3.new(-0.42, 0.2, -1).Unit * distance
	camera.CFrame = CFrame.lookAt(from, box.Position)
	model.Parent = view
	camera.Parent = view
	view.CurrentCamera = camera
end

local function pump()
	for _ = 1, PER_FRAME do
		local view = table.remove(queue, 1)
		if not view then
			local connection = running
			if connection then
				running = nil
				connection:Disconnect()
			end
			return
		end
		if view.Parent then
			view:SetAttribute("Queued", nil)
			build(view)
		end
	end
end

local function ask(view: ViewportFrame)
	if not view:GetAttribute("Queued") then
		view:SetAttribute("Queued", true)
		table.insert(queue, view)
		running = running or RunService.Heartbeat:Connect(pump)
	end
end

-- Pictures taken of the Part model while the sculpted one was on its way are taken again.
local shown: { [ViewportFrame]: true } = setmetatable({}, { __mode = "k" }) :: any
MeshLibrary.onReady(function(species)
	for view in shown do
		if view.Parent and view:GetAttribute("Species") == species then
			ask(view)
		end
	end
end)

-- Changes who is shown. Does nothing when it is already the same picture.
function Portrait.set(view: ViewportFrame, species: string, level: number, mutation: string?, hidden: boolean?)
	local key = `{species}|{Economy.stage(level)}|{mutation}`
	view.ImageColor3 = if hidden then SHADOW else Color3.new(1, 1, 1)
	view.LightColor = if hidden then Color3.new(0, 0, 0) else Color3.fromRGB(160, 155, 150)
	view.Ambient = if hidden then Color3.new(1, 1, 1) else Color3.fromRGB(185, 185, 195)
	if view:GetAttribute("Key") == key then
		return
	end
	view:SetAttribute("Key", key)
	view:SetAttribute("Species", species)
	view:SetAttribute("Level", level)
	view:SetAttribute("Mutation", mutation or "none")
	ask(view)
end

function Portrait.new(parent: Instance, props: { [string]: any }): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait"
	view.BackgroundTransparency = 1
	view.LightDirection = Vector3.new(0.5, -1, 0.8)
	for k, v in props do
		(view :: any)[k] = v
	end
	view.Parent = parent
	shown[view] = true
	return view
end

return Portrait
