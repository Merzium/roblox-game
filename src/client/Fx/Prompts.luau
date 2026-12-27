--!strict
-- Keeps ProximityPrompts only on what is close. Each scan hands over the wanted list; this creates, updates and removes.
export type Spec = {
	parent: Instance,
	action: string, -- already translated
	object: string?,
	hold: number?,
	range: number?,
	second: boolean?, -- on its own key, below the main one
	run: () -> (),
	began: ((ProximityPrompt) -> ())?,
	ended: (() -> ())?,
}
local Prompts = {}
local live: { [any]: { prompt: ProximityPrompt, spec: Spec } } = {}

function Prompts.set(wanted: { [any]: Spec })
	for key, row in table.clone(live) do
		local want = wanted[key]
		-- a prompt whose parent streamed out is gone with it
		if not want or want.parent ~= row.spec.parent or not row.prompt.Parent then
			live[key] = nil
			row.prompt:Destroy()
		end
	end
	for key, want in wanted do
		local row = live[key] or { prompt = Instance.new("ProximityPrompt"), spec = want }
		if not live[key] then
			local p = row.prompt
			p.RequiresLineOfSight = false
			p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
			if want.second then
				p.KeyboardKeyCode, p.GamepadKeyCode, p.UIOffset = Enum.KeyCode.F, Enum.KeyCode.ButtonY, Vector2.new(0, 84)
			end
			p.Triggered:Connect(function()
				row.spec.run()
			end)
			p.PromptButtonHoldBegan:Connect(function()
				if row.spec.began then
					row.spec.began(p)
				end
			end)
			p.PromptButtonHoldEnded:Connect(function()
				if row.spec.ended then
					row.spec.ended()
				end
			end)
			live[key] = row
		end
		row.spec = want
		local p = row.prompt
		p.ActionText, p.ObjectText = want.action, want.object or ""
		p.HoldDuration, p.MaxActivationDistance = want.hold or 0, want.range or 12
		if p.Parent ~= want.parent then
			p.Parent = want.parent
		end
	end
end

-- Is the second key (F, gamepad Y) busy with a prompt that can be used from here?
function Prompts.secondNear(from: Vector3): boolean
	for _, row in live do
		local parent: any = row.spec.parent
		local at = if parent:IsA("Attachment") then parent.WorldPosition elseif parent:IsA("BasePart") then parent.Position else nil
		if row.spec.second and at and (at - from).Magnitude <= (row.spec.range or 12) then
			return true
		end
	end
	return false
end

function Prompts.count(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

return Prompts
