--[[
	CoinManager (ModuleScript)
	Arthur and the Magical World

	Handles coin creation, collection, and anti-cheat tracking.
	Creates spinning gold coins that players collect on touch.
]]

local TweenService = game:GetService("TweenService")

local EventSetup = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("EventSetup"))

local CoinManager = {}

-- Reference to the DataManager module (set during init)
local dataManager = nil

-- Anti-cheat: tracks which coins each player has already collected
-- Structure: { [userId: number]: { [coinId: string]: true } }
local collectedCoins: { [number]: { [string]: boolean } } = {}

-- Incrementing ID for unique coin identification
local nextCoinId = 1

-- Coin visual constants
local COIN_COLOR = Color3.fromRGB(255, 200, 50) -- Gold
local COIN_MATERIAL = Enum.Material.Neon
local COIN_SIZE = Vector3.new(2, 0.4, 2)
local SPIN_DURATION = 2 -- seconds per full rotation
local GLOW_BRIGHTNESS = 1.5
local GLOW_RANGE = 10

--[[
	Initializes the CoinManager with a reference to DataManager.

	@param dm table -- The DataManager module
]]
function CoinManager.init(dm)
	dataManager = dm
	print("[CoinManager] Initialized")
end

--[[
	Creates a spinning gold coin at the given position.

	@param position Vector3 -- World position for the coin
	@param value number -- How many coins this is worth when collected
	@param parent Instance -- The parent to place the coin under
	@return Part -- The created coin Part
]]
function CoinManager.createCoin(position: Vector3, value: number, parent: Instance): Part
	local coinId = "coin_" .. tostring(nextCoinId)
	nextCoinId += 1

	-- Create the coin part (cylinder)
	local coin = Instance.new("Part")
	coin.Name = coinId
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = COIN_SIZE
	coin.Position = position
	coin.Anchored = true
	coin.CanCollide = false
	coin.Material = COIN_MATERIAL
	coin.Color = COIN_COLOR

	-- Orient cylinder to stand upright (rotate 90 degrees on Z axis)
	coin.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))

	-- Store the coin value as an attribute
	coin:SetAttribute("CoinValue", value)
	coin:SetAttribute("CoinId", coinId)

	-- Add a glow effect
	local pointLight = Instance.new("PointLight")
	pointLight.Brightness = GLOW_BRIGHTNESS
	pointLight.Range = GLOW_RANGE
	pointLight.Color = COIN_COLOR
	pointLight.Parent = coin

	-- Spin animation (continuous rotation)
	local spinInfo = TweenInfo.new(
		SPIN_DURATION,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In,
		-1, -- Repeat forever
		false,
		0
	)

	local spinGoal = {
		CFrame = coin.CFrame * CFrame.Angles(0, math.rad(360), 0),
	}

	local spinTween = TweenService:Create(coin, spinInfo, spinGoal)
	spinTween:Play()

	-- Touch handler for collection
	coin.Touched:Connect(function(hit)
		local character = hit.Parent
		if not character then return end

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local player = game:GetService("Players"):GetPlayerFromCharacter(character)
		if not player then return end

		CoinManager._onCoinTouched(player, coin)
	end)

	coin.Parent = parent
	return coin
end

--[[
	Internal handler for when a player touches a coin.
	Validates the collection server-side to prevent double-collection.

	@param player Player
	@param coin Part
]]
function CoinManager._onCoinTouched(player: Player, coin: Part)
	local userId = player.UserId
	local coinId = coin:GetAttribute("CoinId")

	if not coinId then return end

	-- Initialize tracking table for this player if needed
	if not collectedCoins[userId] then
		collectedCoins[userId] = {}
	end

	-- Anti-cheat: check if this player already collected this coin
	if collectedCoins[userId][coinId] then
		return
	end

	-- Mark as collected immediately to prevent double-collection
	collectedCoins[userId][coinId] = true

	-- Get coin value and award to player
	local value = coin:GetAttribute("CoinValue") or 1
	local data = dataManager.getData(player)

	if data then
		data.coinsBalance = (data.coinsBalance or 0) + value

		-- Notify the client of updated coin count
		local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
		updateCoinsEvent:FireClient(player, data.coinsBalance)
	end

	-- Destroy the coin
	coin:Destroy()
end

--[[
	Clears the collected coins tracking for a specific player.
	Call this when a player restarts a level or leaves the game.

	@param player Player
]]
function CoinManager.resetForPlayer(player: Player)
	collectedCoins[player.UserId] = nil
end

return CoinManager
