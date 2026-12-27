--!strict
-- Client entry point. Order matters: language, then the interface, then what draws on top of both.
-- One broken controller must not take the others down, so each is loaded and started on its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
ReplicatedStorage:WaitForChild("Shared")
ReplicatedStorage:WaitForChild("Remotes")

local Client = script.Parent
local ORDER: { any } = {
	Client:WaitForChild("Fx"):WaitForChild("Lang"),
	Client:WaitForChild("UI"),
}
for _, name in { "Audio", "Creature", "Drop", "Temper", "Event", "Fx", "Ambient", "Secrets", "Trial", "Interaction", "Carry", "Power", "Rank", "Guide" } do
	table.insert(ORDER, Client:WaitForChild("Controllers"):WaitForChild(name .. "Controller"))
end
for _, name in { "MeshProps", "Vista", "Steps" } do
	table.insert(ORDER, Client:WaitForChild("Fx"):WaitForChild(name))
end

for _, module in ORDER do
	local ok, err = pcall(function()
		(require :: any)(module).start()
	end)
	if not ok then
		warn(`[Client] {module.Name} did not start: {err}`)
	end
end
