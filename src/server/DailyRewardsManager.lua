--[[
	DailyRewardsManager (ModuleScript)
	Arthur and the Magical World

	Manages the 7-day daily login reward cycle with streak tracking.
	Awards coins, consumables, pets, and cosmetics based on the
	current streak day.
]]

local EventSetup = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("EventSetup"))

local DailyRewardsManager = {}

-- Reference to DataManager (set during init)
local dataManager = nil

-- 7-day reward cycle definitions
local DAILY_REWARDS = {
	[1] = {
		type = "coins",
		amount = 25,
		displayName = "25 Coins",
		description = "A handful of shiny coins to start your journey!",
	},
	[2] = {
		type = "coins",
		amount = 50,
		displayName = "50 Coins",
		description = "Even more coins for coming back!",
	},
	[3] = {
		type = "consumable",
		itemId = "speed_candy",
		amount = 1,
		displayName = "Speed Candy",
		description = "A magical candy that makes you run faster!",
	},
	[4] = {
		type = "coins",
		amount = 100,
		displayName = "100 Coins",
		description = "A big pile of coins for your dedication!",
	},
	[5] = {
		type = "pet_egg",
		itemId = "random_egg",
		amount = 1,
		displayName = "Random Pet Egg",
		description = "Hatch a mystery pet companion!",
	},
	[6] = {
		type = "coins",
		amount = 200,
		displayName = "200 Coins",
		description = "A treasure chest of coins!",
	},
	[7] = {
		type = "cosmetic",
		itemId = "rainbow_hat",
		amount = 1,
		displayName = "Rainbow Hat",
		description = "An exclusive cosmetic for completing the weekly cycle!",
	},
}

-- Possible pets from the random egg (weighted by rarity)
local PET_EGG_POOL = {
	{ petId = "candy_puppy", weight = 40 },    -- Common
	{ petId = "chocolate_fish", weight = 30 },  -- Uncommon
	{ petId = "jelly_bat", weight = 18 },       -- Rare
	{ petId = "sugar_phoenix", weight = 10 },   -- Epic
	{ petId = "candy_dragon", weight = 2 },     -- Legendary
}

--[[
	Initializes the DailyRewardsManager with a reference to DataManager
	and sets up the ClaimDailyReward RemoteEvent handler.

	@param dm table -- The DataManager module
]]
function DailyRewardsManager.init(dm)
	dataManager = dm

	-- Listen for client claim requests
	local claimEvent = EventSetup.getEvent("ClaimDailyReward")
	claimEvent.OnServerEvent:Connect(function(player)
		DailyRewardsManager._handleClaimRequest(player)
	end)

	print("[DailyRewardsManager] Initialized")
end

--[[
	Checks if a player is eligible for a daily reward and notifies
	the client. Called when a player joins the game.

	@param player Player
]]
function DailyRewardsManager.checkAndAwardDailyReward(player: Player)
	local data = dataManager.getData(player)
	if not data then
		warn("[DailyRewardsManager] No data for " .. player.Name)
		return
	end

	local dailyReward = data.dailyReward
	local today = os.date("%Y-%m-%d")
	local lastClaimDate = dailyReward.lastClaimDate or ""

	-- If already claimed today, skip
	if lastClaimDate == today then
		return
	end

	-- Determine the current streak day
	local streakDay = dailyReward.currentStreak or 0

	-- Check if the streak should reset (more than 1 day gap)
	if lastClaimDate ~= "" then
		local yesterday = os.date("%Y-%m-%d", os.time() - 86400)
		if lastClaimDate ~= yesterday then
			-- Streak broken — reset to day 1
			streakDay = 0
		end
	end

	-- Next reward day (1-indexed, wraps around the 7-day cycle)
	local rewardDay = (streakDay % 7) + 1
	local reward = DAILY_REWARDS[rewardDay]

	-- Notify the client to show the daily reward UI
	local showEvent = EventSetup.getEvent("ShowDailyReward")
	showEvent:FireClient(player, {
		day = rewardDay,
		streak = streakDay + 1,
		reward = {
			type = reward.type,
			displayName = reward.displayName,
			description = reward.description,
		},
	})
end

--[[
	Handles a claim request from the client.
	Validates server-side that the player is eligible, then grants the reward.

	@param player Player
]]
function DailyRewardsManager._handleClaimRequest(player: Player)
	local data = dataManager.getData(player)
	if not data then return end

	local dailyReward = data.dailyReward
	local today = os.date("%Y-%m-%d")
	local lastClaimDate = dailyReward.lastClaimDate or ""

	-- Server-side validation: prevent double-claiming
	if lastClaimDate == today then
		warn("[DailyRewardsManager] " .. player.Name .. " already claimed today")
		return
	end

	-- Determine streak and reward day
	local streakDay = dailyReward.currentStreak or 0

	if lastClaimDate ~= "" then
		local yesterday = os.date("%Y-%m-%d", os.time() - 86400)
		if lastClaimDate ~= yesterday then
			streakDay = 0 -- Streak broken
		end
	end

	local rewardDay = (streakDay % 7) + 1
	local reward = DAILY_REWARDS[rewardDay]

	-- Grant the reward
	DailyRewardsManager._grantReward(player, data, reward)

	-- Update streak data
	dailyReward.lastClaimDate = today
	dailyReward.currentStreak = streakDay + 1

	print(string.format(
		"[DailyRewardsManager] %s claimed Day %d reward: %s (streak: %d)",
		player.Name, rewardDay, reward.displayName, streakDay + 1
	))
end

--[[
	Grants a specific reward to a player based on the reward type.

	@param player Player
	@param data table -- The player's data table
	@param reward table -- The reward definition from DAILY_REWARDS
]]
function DailyRewardsManager._grantReward(player: Player, data, reward)
	if reward.type == "coins" then
		-- Add coins
		data.coinsBalance = (data.coinsBalance or 0) + reward.amount

		-- Notify client of updated coin count
		local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
		updateCoinsEvent:FireClient(player, data.coinsBalance)

	elseif reward.type == "consumable" then
		-- Add consumable to purchasedItems
		if not data.purchasedItems[reward.itemId] then
			data.purchasedItems[reward.itemId] = 0
		end
		data.purchasedItems[reward.itemId] += reward.amount

	elseif reward.type == "pet_egg" then
		-- Roll a random pet from the egg pool
		local petId = DailyRewardsManager._rollRandomPet()
		if petId then
			-- Add pet to collection if not already owned
			local alreadyOwned = false
			for _, ownedPet in ipairs(data.collectedPets) do
				if ownedPet == petId then
					alreadyOwned = true
					break
				end
			end

			if not alreadyOwned then
				table.insert(data.collectedPets, petId)
			else
				-- If already owned, give coins as compensation
				data.coinsBalance = (data.coinsBalance or 0) + 75
				local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
				updateCoinsEvent:FireClient(player, data.coinsBalance)
			end
		end

	elseif reward.type == "cosmetic" then
		-- Add cosmetic to purchased items
		if not data.purchasedItems[reward.itemId] then
			data.purchasedItems[reward.itemId] = 1
		end
	end
end

--[[
	Rolls a random pet from the egg pool using weighted selection.

	@return string -- The selected pet ID
]]
function DailyRewardsManager._rollRandomPet(): string
	local totalWeight = 0
	for _, entry in ipairs(PET_EGG_POOL) do
		totalWeight += entry.weight
	end

	local roll = math.random(1, totalWeight)
	local cumulative = 0

	for _, entry in ipairs(PET_EGG_POOL) do
		cumulative += entry.weight
		if roll <= cumulative then
			return entry.petId
		end
	end

	-- Fallback (should never reach here)
	return PET_EGG_POOL[1].petId
end

return DailyRewardsManager
