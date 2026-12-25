--!strict
-- Keeps ProximityPrompts only on what is close. Each scan hands over the wanted list; this creates, updates and removes.
export type Spec = {
	parent: Instance,
	action: string, -- already translated
	object: string?,
	hold: number?,
	range: number?,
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

function Prompts.count(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

return Prompts
