-- Contact sheets: runs the real CreatureModel on real instances and lays the results out in a grid.
--   lune run build/creatures/sheet <out.rbxm> <columns> Species:stage:form:mutation ...
--   then: node tools/render.mjs <out.rbxm> <out.png> --shots <out.rbxm>.json
local fs, process, roblox, luau, serde = require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau"), require("@lune/serde")

local storage = roblox.Instance.new("Folder")
local assets = roblox.Instance.new("Folder")
assets.Name, assets.Parent = "Assets", storage
roblox.deserializeModel(fs.readFile("assets/Creatures.rbxm"))[1].Parent = assets
roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
local env = table.clone(roblox :: any)
env.game = { GetService = function() return storage end }
local function load(path: string)
	local dir = string.match(path, "^(.*)/[^/]*$") :: string
	local e = table.clone(env)
	local function node(p) -- script.Parent.Parent.Config.X resolves to a file path
		return setmetatable({ path = p }, { __index = function(_, k)
			return node(if k == "Parent" then (string.match(p, "^(.*)/[^/]*$") :: string) else p .. "/" .. k)
		end })
	end
	e.script = node(string.gsub(path, "%.luau$", ""))
	e.require = function(n) return load(n.path .. ".luau") end
	assert(dir)
	return luau.load(luau.compile(fs.readFile(path)), { debugName = path, environment = e, injectGlobals = true })()
end
local CreatureModel = load("src/shared/Visual/CreatureModel.luau")

local out, columns = process.args[1], tonumber(process.args[2]) :: number
local GAP = tonumber(process.env.GAP or "7") :: number
local ROW = tonumber(process.env.ROW or "1.12") :: number -- row height, in gaps
local YAW = tonumber(process.env.YAW or "-25") :: number
local specs = {}
for i = 3, #process.args do table.insert(specs, process.args[i]) end
local group = roblox.Instance.new("Model")
for i, spec in specs do
	local s = string.split(spec, ":")
	local m = CreatureModel.build(s[1], tonumber(s[2] or "3"), s[3], s[4])
	local col, row = (i - 1) % columns, (i - 1) // columns
	-- camera looks towards +Z, so columns run towards -X
	local at = roblox.CFrame.new(-col * GAP, -row * GAP * ROW, 0) * roblox.CFrame.Angles(0, math.rad(YAW), 0)
	for _, p in m:GetChildren() do p.CFrame = at * p.CFrame end
	m.Parent = group
	local tile = roblox.Instance.new("Part")
	tile.Size, tile.CFrame, tile.Color = roblox.Vector3.new(GAP * 0.86, 0.3, 5.4), roblox.CFrame.new(-col * GAP, -row * GAP * ROW - 0.16, 0), roblox.Color3.fromRGB(150, 205, 120)
	tile.Parent = group
end
fs.writeFile(out, roblox.serializeModel({ group }))
local rows = math.ceil(#specs / columns)
local w, h = columns * GAP, rows * GAP * ROW
local cx, cy = -(columns - 1) * GAP / 2, -(rows - 1) * GAP * ROW / 2 + GAP * ROW * 0.42
local fov, aspect = 18, 16 / 9
local dist = math.max(h, w / aspect) / 2 / math.tan(math.rad(fov / 2)) * 1.06
local png = string.gsub(out, "%.rbxm$", ".png")
fs.writeFile(out .. ".json", serde.encode("json", { { out = png, cam = { cx, cy + dist * 0.16, -dist }, at = { cx, cy, 0 }, fov = fov } }))
