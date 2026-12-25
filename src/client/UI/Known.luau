--!strict
-- True once the player has found any form of the species.
local Forms = require(game:GetService("ReplicatedStorage").Shared.Config.Forms)
local Store = require(script.Parent.Parent.Store)

return function(species: string): boolean
	local codex = Store.get("codex") or {}
	for _, f in Forms.list do
		if codex[`{species}:{f.id}`] then
			return true
		end
	end
	return false
end
