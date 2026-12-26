--!strict
-- Robux: developer products (receipts) and gamepasses. Fixed contents only, see Config/Products.
-- A receipt is answered PurchaseGranted only once the grant AND its id are stored, so Roblox keeps
-- retrying anything else, and the stored id makes every retry harmless.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared.Config.Products)
local ProfileSchema = require(script.Parent.Parent.ProfileSchema)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local AnalyticsService = require(script.Parent.AnalyticsService)

type Profile = Profiles.Profile
local MonetizationService = {}
-- UserOwnsGamePassAsync can answer "no" for a while after a purchase.
local LOAD_TIMEOUT = 60
local VERIFY_WAITS = { 0, 2, 5, 10, 20, 30 }
local verifying: { [string]: boolean } = {} -- "userId:passId"; exploiters can fire the prompt signal at will

local function byRobloxId(list: { any }, id: number): any
	for _, row in list do
		if row.robloxId == id and id ~= 0 then
			return row
		end
	end
	return nil
end

local function grant(player: Player, profile: Profile, product: any, receipt: any)
	table.insert(profile.purchases, receipt.PurchaseId)
	while #profile.purchases > ProfileSchema.PURCHASE_LOG do
		table.remove(profile.purchases, 1)
	end
	if product.gems then
		Profiles.earn(player, product.gems, "product_" .. product.key, "gems")
	end
	if product.fireworks then
		Replicator.fxAll("Fireworks", { from = player.DisplayName })
	end
	Replicator.notify(player, "good", "toast_purchase", { item = "product_" .. product.key })
	AnalyticsService.custom(player, "purchase_" .. product.key, receipt.CurrencySpent)
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	-- Pending receipts arrive right on join; answering "not yet" would postpone them to the next join.
	local deadline = os.clock() + LOAD_TIMEOUT
	while player and player.Parent and not Profiles.get(player) and os.clock() < deadline do
		task.wait(0.5)
	end
	local profile = if player then Profiles.get(player) else nil
	if not player or not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(profile.purchases, receipt.PurchaseId) then
		local product = byRobloxId(Products.products, receipt.ProductId)
		if not product then
			warn(`[Monetization] unknown product {receipt.ProductId}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		grant(player, profile, product, receipt)
	end
	return if Profiles.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

local function owns(player: Player, passId: number): boolean?
	local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	return if ok then owned else nil
end

local function givePass(player: Player, key: string)
	local profile = Profiles.get(player)
	if profile and not profile.passes[key] then
		profile.passes[key] = true
		for _, inside in (Products.passByKey[key] :: any).includes or {} do
			profile.passes[inside] = true
		end
		Replicator.touch(player, "passes")
	end
end

function MonetizationService.init()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		local pass, key, profile = byRobloxId(Products.passes, passId), `{player.UserId}:{passId}`, Profiles.get(player)
		if not pass or not purchased or verifying[key] or (profile and profile.passes[pass.key]) then
			return
		end
		verifying[key] = true
		for _, seconds in VERIFY_WAITS do
			task.wait(seconds)
			if owns(player, passId) then
				verifying[key] = nil
				givePass(player, pass.key)
				Replicator.notify(player, "good", "toast_purchase", { item = "pass_" .. pass.key })
				AnalyticsService.custom(player, "purchase_" .. pass.key, pass.robux)
				return
			end
		end
		verifying[key] = nil
		warn(`[Monetization] pass {pass.key} of {player.UserId} could not be verified, it will load on the next join`)
	end)
end

function MonetizationService.onLoad(player: Player)
	for _, pass in Products.passes do
		if pass.robloxId ~= 0 then
			task.spawn(function()
				for try = 1, 3 do
					local owned = owns(player, pass.robloxId)
					if owned then
						givePass(player, pass.key)
					end
					if owned ~= nil then
						return
					end
					task.wait(2 ^ try)
				end
			end)
		end
	end
end

return MonetizationService
