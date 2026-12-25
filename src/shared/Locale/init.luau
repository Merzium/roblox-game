--!strict
-- Every child module returns { [key] = { es = "...", en = "..." } }; each lane owns one child.
-- {name} placeholders are filled from args. Missing keys return the key, so gaps are visible.
local Locale = { lang = "en" }
local strings: { [string]: { [string]: string } } = {}
for _, child in script:GetChildren() do
	if child:IsA("ModuleScript") then
		for key, row in require(child) :: any do
			strings[key] = row
		end
	end
end

function Locale.setLanguage(localeId: string)
	Locale.lang = if string.sub(localeId, 1, 2) == "es" then "es" else "en"
end

function Locale.t(key: string, args: { [string]: any }?): string
	local row = strings[key]
	local text = if row then row[Locale.lang] or row.en else key
	if args then
		text = string.gsub(text, "{(%w+)}", function(k)
			local v = args[k]
			if v == nil then
				return "{" .. k .. "}"
			end
			-- args may be Locale keys themselves (species_Mossbun, quest_d_feed...), filled from the same args
			if type(v) == "string" and string.find(v, "^%l+_") and strings[v] then
				local rest = table.clone(args)
				rest[k] = nil
				return Locale.t(v, rest)
			end
			return tostring(v)
		end)
	end
	return text
end

return Locale
