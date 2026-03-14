--[[
	ShopManager (ModuleScript)
	Arthur and the Magical World

	Manages the in-game shop: coin-based item purchases,
	Game Pass handling, and Developer Product receipt processing.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local EventSetup = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("EventSetup"))

local ShopManager = {}

-- Reference to DataManager (set during init)
local dataManager = nil

-- Coin-based shop items: itemId -> price in coins
local COIN_ITEMS = {
	speed_candy = 50,
	shield_candy = 75,
	memory_balloon = 100,
}

-- Game Pass IDs (placeholder values — update after creating in Roblox Dashboard)
local GAME_PASS_IDS = {
	VIP_ACCESS = 0,         -- Replace with actual Game Pass ID
	DOUBLE_COINS = 0,       -- Replace with actual Game Pass ID
	ALL_PETS_UNLOCKED = 0,  -- Replace with actual Game Pass ID
}

-- Developer Product IDs (placeholder values — update after creating in Roblox Dashboard)
local DEV_PRODUCT_IDS = {
	COINS_100 = 0,   -- Replace with actual Developer Product ID
	COINS_500 = 0,   -- Replace with actual Developer Product ID
	COINS_1000 = 0,  -- Replace with actual Developer Product ID
}

-- Reverse lookup: productId -> reward info
local PRODUCT_REWARDS = {
	-- Populated during init from DEV_PRODUCT_IDS
}

--[[
	Initializes the ShopManager with a reference to DataManager.
	Sets up remote event listeners and marketplace callbacks.

	@param dm table -- The DataManager module
]]
function ShopManager.init(dm)
	dataManager = dm

	-- Build product rewards lookup (only for non-zero IDs)
	if DEV_PRODUCT_IDS.COINS_100 > 0 then
		PRODUCT_REWARDS[DEV_PRODUCT_IDS.COINS_100] = { type = "coins", amount = 100 }
	end
	if DEV_PRODUCT_IDS.COINS_500 > 0 then
		PRODUCT_REWARDS[DEV_PRODUCT_IDS.COINS_500] = { type = "coins", amount = 500 }
	end
	if DEV_PRODUCT_IDS.COINS_1000 > 0 then
		PRODUCT_REWARDS[DEV_PRODUCT_IDS.COINS_1000] = { type = "coins", amount = 1000 }
	end

	-- Handle coin-based item purchases from client
	local purchaseEvent = EventSetup.getEvent("PurchaseItem")
	purchaseEvent.OnServerEvent:Connect(function(player, itemId)
		ShopManager.handleCoinPurchase(player, itemId)
	end)

	-- Handle Game Pass purchase completion
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
		if wasPurchased then
			ShopManager._onGamePassPurchased(player, gamePassId)
		end
	end)

	-- Handle Developer Product receipt processing (idempotent)
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		return ShopManager._processReceipt(receiptInfo)
	end

	print("[ShopManager] Initialized")
end

--[[
	Handles a coin-based item purchase request from a player.
	Validates the item exists, checks balance, deducts coins, and grants the item.

	@param player Player
	@param itemId string -- The item to purchase
]]
function ShopManager.handleCoinPurchase(player: Player, itemId: string)
	-- Validate item exists
	local price = COIN_ITEMS[itemId]
	if not price then
		warn("[ShopManager] Unknown item: " .. tostring(itemId))
		return
	end

	-- Get player data
	local data = dataManager.getData(player)
	if not data then
		warn("[ShopManager] No data for " .. player.Name)
		return
	end

	-- Check balance
	if (data.coinsBalance or 0) < price then
		warn("[ShopManager] " .. player.Name .. " has insufficient coins for " .. itemId)
		return
	end

	-- Deduct coins
	data.coinsBalance -= price

	-- Grant item (add to purchasedItems with quantity tracking)
	if not data.purchasedItems then
		data.purchasedItems = {}
	end

	if not data.purchasedItems[itemId] then
		data.purchasedItems[itemId] = 0
	end
	data.purchasedItems[itemId] += 1

	-- Notify client of updated coin balance
	local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
	updateCoinsEvent:FireClient(player, data.coinsBalance)

	print(string.format(
		"[ShopManager] %s purchased %s for %d coins (balance: %d)",
		player.Name, itemId, price, data.coinsBalance
	))
end

--[[
	Called when a Game Pass purchase is completed.
	Grants the corresponding benefits to the player.

	@param player Player
	@param gamePassId number
]]
function ShopManager._onGamePassPurchased(player: Player, gamePassId: number)
	local data = dataManager.getData(player)
	if not data then return end

	if gamePassId == GAME_PASS_IDS.VIP_ACCESS then
		-- VIP status is checked via MarketplaceService:UserOwnsGamePassAsync
		print("[ShopManager] " .. player.Name .. " purchased VIP Access")

	elseif gamePassId == GAME_PASS_IDS.DOUBLE_COINS then
		-- Double coins is also checked dynamically
		print("[ShopManager] " .. player.Name .. " purchased Double Coins")

	elseif gamePassId == GAME_PASS_IDS.ALL_PETS_UNLOCKED then
		-- Grant all pets
		local allPets = { "candy_puppy", "chocolate_fish", "jelly_bat", "sugar_phoenix", "candy_dragon" }
		for _, petId in ipairs(allPets) do
			local alreadyOwned = false
			for _, owned in ipairs(data.collectedPets) do
				if owned == petId then
					alreadyOwned = true
					break
				end
			end
			if not alreadyOwned then
				table.insert(data.collectedPets, petId)
			end
		end
		print("[ShopManager] " .. player.Name .. " purchased All Pets Unlocked")
	end
end

--[[
	Processes a Developer Product receipt. Must be idempotent — checks
	if the product has already been granted before awarding.

	@param receiptInfo table -- The receipt info from MarketplaceService
	@return Enum.ProductPurchaseDecision
]]
function ShopManager._processReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local productId = receiptInfo.ProductId
	local playerId = receiptInfo.PlayerId
	local purchaseId = receiptInfo.PurchaseId

	-- Find the player
	local player = Players:GetPlayerByUserId(playerId)
	if not player then
		-- Player left; don't acknowledge so it retries next session
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Get player data
	local data = dataManager.getData(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Idempotency check: track processed purchase IDs
	if not data._processedPurchases then
		data._processedPurchases = {}
	end

	if data._processedPurchases[purchaseId] then
		-- Already processed this receipt — acknowledge without re-granting
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	-- Look up the reward for this product
	local reward = PRODUCT_REWARDS[productId]
	if not reward then
		warn("[ShopManager] Unknown product ID: " .. tostring(productId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Grant the reward
	if reward.type == "coins" then
		data.coinsBalance = (data.coinsBalance or 0) + reward.amount

		local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
		updateCoinsEvent:FireClient(player, data.coinsBalance)

		print(string.format(
			"[ShopManager] %s purchased %d coins (Developer Product)",
			player.Name, reward.amount
		))
	end

	-- Mark this purchase as processed
	data._processedPurchases[purchaseId] = true

	-- Save immediately after Robux purchase
	task.spawn(function()
		dataManager.savePlayerData(player)
	end)

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

--[[
	Returns the price of a coin-based item.

	@param itemId string
	@return number? -- The price in coins, or nil if item not found
]]
function ShopManager.getItemPrice(itemId: string): number?
	return COIN_ITEMS[itemId]
end

--[[
	Checks if a player owns a specific Game Pass.

	@param player Player
	@param passName string -- Key from GAME_PASS_IDS
	@return boolean
]]
function ShopManager.playerOwnsGamePass(player: Player, passName: string): boolean
	local passId = GAME_PASS_IDS[passName]
	if not passId or passId == 0 then
		return false
	end

	local success, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)

	return success and owns
end

return ShopManager
