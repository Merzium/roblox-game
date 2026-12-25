-- Serialises a mock GuiObject tree (tests/harness.luau) to plain tables for tools/ui_render.mjs.
local PROPS = {
	GuiObject = { "Position", "Size", "AnchorPoint", "ZIndex", "LayoutOrder", "Visible", "BackgroundColor3", "BackgroundTransparency", "ClipsDescendants", "Rotation", "AutomaticSize" },
	TextLabel = { "Text", "TextSize", "TextColor3", "TextTransparency", "TextWrapped", "TextScaled", "TextXAlignment", "TextYAlignment", "FontFace", "TextTruncate" },
	ScrollingFrame = { "CanvasPosition", "ScrollBarThickness", "ScrollBarImageColor3" },
	CanvasGroup = { "GroupTransparency" },
	ViewportFrame = { "ImageColor3", "ImageTransparency" },
	UICorner = { "CornerRadius" }, UIStroke = { "Thickness", "Color", "Transparency", "ApplyStrokeMode", "Enabled" },
	UIGradient = { "Rotation", "Color", "Transparency", "Offset" }, UIScale = { "Scale" }, UIAspectRatioConstraint = { "AspectRatio" },
	UISizeConstraint = { "MinSize", "MaxSize" }, UITextSizeConstraint = { "MinTextSize", "MaxTextSize" },
	UIPadding = { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" },
	UIListLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "Wraps" },
	UIGridLayout = { "CellSize", "CellPadding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
}
PROPS.TextButton = PROPS.TextLabel
PROPS.TextBox = PROPS.TextLabel

local pristine = {} -- the harness validates on a shared instance, so its fallbacks are not the defaults
local function default(H, class, p)
	pristine[class] = pristine[class] or H.roblox.Instance.new(class)
	local ok, v = pcall(function() return pristine[class][p] end)
	return if ok then v else nil
end

return function(H, root)
	local function enc(v)
		local t = typeof(v)
		if t == "Color3" then return { v.R, v.G, v.B }
		elseif t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
		elseif t == "UDim" then return { v.Scale, v.Offset }
		elseif t == "Vector2" then return { v.X, v.Y }
		elseif t == "EnumItem" then return v.Name
		elseif t == "Font" then return { v.Family, v.Weight.Name }
		elseif t == "NumberSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value }) end return o
		elseif t == "ColorSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end return o
		end
		return v
	end
	local function viewport(inst)
		local cam, parts = H.raw[inst].props.CurrentCamera, {}
		if not cam then return nil end
		for _, p in inst:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.98 then
				local kind = "Block"
				if p.ClassName == "WedgePart" then kind = "Wedge" elseif p.ClassName == "CornerWedgePart" then kind = "Corner"
				elseif p.ClassName == "Part" then local s = p.Shape.Name kind = if s == "CornerWedge" then "Corner" else s end
				table.insert(parts, { k = kind, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, rgb = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency, n = p.Material.Name == "Neon" })
			end
		end
		return { fov = cam.FieldOfView, cam = { cam.CFrame:GetComponents() }, parts = parts }
	end
	local function node(inst)
		local out = { class = inst.ClassName, name = inst.Name, kids = {} }
		for class, list in PROPS do
			if inst.ClassName == class or (class == "GuiObject" and inst:IsA("GuiObject")) then
				for _, p in list do
					local v = H.raw[inst].props[p]
					if v == nil then v = default(H, inst.ClassName, p) end
					if v ~= nil then out[p] = enc(v) end
				end
			end
		end
		if inst.ClassName == "ViewportFrame" then
			out.viewport = viewport(inst)
		else
			for _, k in inst:GetChildren() do table.insert(out.kids, node(k)) end
		end
		return out
	end
	return node(root)
end
