--!strict
-- Button -> server. The button is disabled while waiting and a refusal becomes a toast.
-- Returns the reply's data when it worked (true if the server sent none), nil otherwise.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Remote = require(script.Parent.Parent.Remote)
local Toasts = require(script.Parent.Toasts)

return function(button: Kit.Button?, action: string, ...: any): any
	if button then
		button.setBusy(true)
	end
	local reply = Remote.call(action, ...)
	if button then
		button.setBusy(false)
	end
	if not reply.ok then
		Toasts.show("bad", Locale.t(reply.err or "err_internal"))
		return nil
	end
	return if reply.data == nil then true else reply.data
end
