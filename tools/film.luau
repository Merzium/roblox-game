-- Film strips of the real CreatureController: one row per entity, one column per moment of its arrival (or `idle`).
--   lune run tools/film <out.rbxm> <arrive|idle> <columns> Species ...   then: node tools/render.mjs <out.rbxm> <out.png> --shots <out.rbxm>.json
local fs, process, roblox, serde = require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local H = require("../tests/harness")
H.boot()
local RS = H.game:GetService("ReplicatedStorage")
H.import(roblox.deserializeModel(fs.readFile("assets/Creatures.rbxm"))[1], RS.Assets)
local out, mode, columns = process.args[1], process.args[2], tonumber(process.args[3])
local GAP, ROW = 9, 10
local CF = roblox.CFrame
local player = H.addPlayer(1, "Ana")
H.moveTo(player, roblox.Vector3.new(0, 3, -12))
H.game:GetService("Workspace").CurrentCamera.CFrame = CF.new(0, 5, -15)
local Controller
H.asClient(player, function()
	Controller = H.require(RS.ClientSource.Controllers.CreatureController)
	Controller.start()
end)
H.step(0.1)
local Species, Rarities = H.require(RS.Shared.Config.Species), H.require(RS.Shared.Config.Rarities)
local group = roblox.Instance.new("Model")
local rows = #process.args - 3
for r = 1, rows do
	local id = process.args[r + 3]
	H.asClient(player, function() Controller.addDrop("d", id, "none", CF.new(0, 0, 0)) end)
	local arrive = 0.6 + Rarities.byId[Species.byId[id].rarity].order * 0.14
	if mode == "idle" then H.step(3, 1 / 30) end
	for c = 1, columns do
		H.step(if mode == "idle" then 0.35 else arrive * 1.02 / columns, 1 / 60)
		local at = CF.new(-(c - 1) * GAP, -(r - 1) * ROW, 0) * CF.Angles(0, math.rad(155), 0)
		for _, m in H.game:GetService("Workspace").Objects:GetChildren() do
			for _, p in m:GetChildren() do
				if p.Transparency < 1 then
					local q = roblox.Instance.new(p.ClassName)
					q.Size, q.CFrame, q.Color, q.Material, q.Transparency = p.Size, at * p.CFrame, p.Color, p.Material, p.Transparency
					if p.ClassName == "Part" then q.Shape = p.Shape end
					q.Parent = group
				end
			end
		end
	end
	H.asClient(player, function() Controller.removeDrop("d") end)
	H.step(0.1)
end
fs.writeFile(out, roblox.serializeModel({ group }))
local w, h = columns * GAP, rows * ROW
local cx, cy = -(columns - 1) * GAP / 2, -(rows - 1) * ROW / 2 + 3.5
local dist = math.max(h, w * 9 / 16) / 2 / math.tan(math.rad(9)) * 1.08
fs.writeFile(out .. ".json", serde.encode("json", { { out = (string.gsub(out, "%.rbxm$", ".png")), cam = { cx, cy + dist * 0.12, -dist }, at = { cx, cy, 0 }, fov = 18 } }))
process.exit(0)
