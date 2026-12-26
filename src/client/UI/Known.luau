--!strict
-- True once the player has brought one home.
local Store = require(script.Parent.Parent.Store)

return function(species: string): boolean
	return (Store.get("codex") or {})[species .. ":none"] == true
end
