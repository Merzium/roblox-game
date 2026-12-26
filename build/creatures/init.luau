-- lune run build/creatures  ->  assets/Creatures.rbxm (Folder "Creatures", one Model per species)
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")

local folder = roblox.Instance.new("Folder")
folder.Name = "Creatures"
local failed = false
for _, file in { "objects", "forest", "desert", "frost", "secret" } do
	for _, build in (require :: any)("@self/" .. file) do
		local k = build():finish()
		-- 5 parts of the budget (60) are reserved for the mutation sparks added by CreatureModel
		if k.count > 55 then
			print(`{k.model.Name}: {k.count} parts, over budget`)
			failed = true
		end
		k.model.Parent = folder
	end
end
fs.writeFile("assets/Creatures.rbxm", roblox.serializeModel({ folder }))
local list = {}
for _, m in folder:GetChildren() do
	table.insert(list, `{m.Name} {#m:GetChildren() - 1}`)
end
print(#list .. " creatures: " .. table.concat(list, ", "))
process.exit(if failed then 1 else 0)
