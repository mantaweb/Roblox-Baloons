--[[
	DataManager (ModuleScript)
	Arthur and the Magical World

	Manages DataStore persistence for all player data.
	Provides load, save, get, and update functions with retry logic
	and automatic periodic saving.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local EventSetup = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("EventSetup"))

local DataManager = {}

-- Constants
local DATASTORE_NAME = "PlayerData_v1"
local MAX_RETRIES = 3
local AUTO_SAVE_INTERVAL = 60 -- seconds

-- DataStore reference
local playerDataStore = DataStoreService:GetDataStore(DATASTORE_NAME)

-- In-memory cache: UserId -> PlayerData table
local playerDataCache: { [number]: { [string]: any } } = {}

-- Default schema for new players
local DEFAULT_PLAYER_DATA = {
	coinsBalance = 0,
	unlockedLevel = 1,
	completedLevels = {},
	collectedPets = {},
	equippedPet = "",
	purchasedItems = {},
	equippedCosmetics = {
		robe = "default",
		hat = "default",
		wand = "default",
	},
	dailyReward = {
		lastClaimDate = "",
		currentStreak = 0,
	},
	goldenBalloonKeys = 0,
	spellsUnlocked = { "magic_shield" },
	totalPlayTime = 0,
}

--[[
	Deep copies a table to avoid shared references.
]]
local function deepCopy(original: { [any]: any }): { [any]: any }
	local copy = {}
	for key, value in pairs(original) do
		if type(value) == "table" then
			copy[key] = deepCopy(value)
		else
			copy[key] = value
		end
	end
	return copy
end

--[[
	Reconciles loaded data with the default schema, filling in any
	missing keys with default values. This ensures forward compatibility
	when new fields are added to the schema.
]]
local function reconcileWithDefaults(data: { [string]: any }): { [string]: any }
	local defaults = deepCopy(DEFAULT_PLAYER_DATA)

	for key, defaultValue in pairs(defaults) do
		if data[key] == nil then
			data[key] = defaultValue
		elseif type(defaultValue) == "table" and type(data[key]) == "table" then
			-- Reconcile nested tables one level deep
			for subKey, subDefault in pairs(defaultValue) do
				if data[key][subKey] == nil then
					data[key][subKey] = subDefault
				end
			end
		end
	end

	return data
end

--[[
	Attempts a DataStore operation with exponential backoff retries.

	@param operation function -- The pcall-wrapped function to execute
	@param operationName string -- For logging purposes
	@return boolean, any -- success flag and result/error
]]
local function retryWithBackoff(operation: () -> any, operationName: string): (boolean, any)
	local waitTime = 1 -- Start at 1 second, doubles each retry

	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(operation)
		if success then
			return true, result
		end

		warn(string.format(
			"[DataManager] %s failed (attempt %d/%d): %s",
			operationName, attempt, MAX_RETRIES, tostring(result)
		))

		if attempt < MAX_RETRIES then
			task.wait(waitTime)
			waitTime *= 2 -- Exponential backoff: 1s, 2s, 4s
		end
	end

	return false, string.format("[DataManager] %s failed after %d retries", operationName, MAX_RETRIES)
end

--[[
	Loads player data from the DataStore. Falls back to defaults on
	failure or first-time join. Reconciles with defaults to fill
	any missing fields.

	@param player Player
	@return { [string]: any } -- The loaded (or default) player data
]]
function DataManager.loadPlayerData(player: Player): { [string]: any }
	local userId = player.UserId
	local key = "Player_" .. tostring(userId)

	local success, data = retryWithBackoff(function()
		return playerDataStore:GetAsync(key)
	end, "Load(" .. player.Name .. ")")

	if success and data then
		data = reconcileWithDefaults(data)
		playerDataCache[userId] = data
		print("[DataManager] Loaded data for " .. player.Name)
	else
		-- Use defaults for new players or on failure
		playerDataCache[userId] = deepCopy(DEFAULT_PLAYER_DATA)
		if not success then
			warn("[DataManager] Using defaults for " .. player.Name .. " due to load failure")
		else
			print("[DataManager] New player " .. player.Name .. " — using defaults")
		end
	end

	return playerDataCache[userId]
end

--[[
	Saves the cached player data to the DataStore.

	@param player Player
	@return boolean -- Whether the save succeeded
]]
function DataManager.savePlayerData(player: Player): boolean
	local userId = player.UserId
	local data = playerDataCache[userId]

	if not data then
		warn("[DataManager] No cached data to save for " .. player.Name)
		return false
	end

	local key = "Player_" .. tostring(userId)

	local success, err = retryWithBackoff(function()
		playerDataStore:SetAsync(key, data)
	end, "Save(" .. player.Name .. ")")

	if success then
		print("[DataManager] Saved data for " .. player.Name)
	else
		warn("[DataManager] " .. tostring(err))
	end

	return success
end

--[[
	Returns the cached data table for a player.

	@param player Player
	@return { [string]: any }? -- The cached data, or nil if not loaded
]]
function DataManager.getData(player: Player): { [string]: any }?
	return playerDataCache[player.UserId]
end

--[[
	Updates a single key in the player's cached data.

	@param player Player
	@param key string -- The data key to update
	@param value any -- The new value
	@return boolean -- Whether the update succeeded
]]
function DataManager.updateData(player: Player, key: string, value: any): boolean
	local data = playerDataCache[player.UserId]
	if not data then
		warn("[DataManager] Cannot update — no cached data for " .. player.Name)
		return false
	end

	data[key] = value
	return true
end

--[[
	Removes a player's cached data (called on leave, after saving).

	@param player Player
]]
function DataManager.clearCache(player: Player)
	playerDataCache[player.UserId] = nil
end

--[[
	Sets up the GetPlayerData RemoteFunction handler so clients
	can request their own data.
]]
function DataManager.setupRemotes()
	local getPlayerDataFunc = EventSetup.getFunction("GetPlayerData")

	getPlayerDataFunc.OnServerInvoke = function(player: Player)
		local data = playerDataCache[player.UserId]
		if data then
			return deepCopy(data)
		end
		return nil
	end
end

--[[
	Starts the auto-save loop that periodically saves all
	online players' data.
]]
function DataManager.startAutoSave()
	task.spawn(function()
		while true do
			task.wait(AUTO_SAVE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(function()
					DataManager.savePlayerData(player)
				end)
			end
		end
	end)
	print("[DataManager] Auto-save loop started (every " .. AUTO_SAVE_INTERVAL .. "s)")
end

--[[
	Handles a player leaving: saves their data, then clears the cache.
]]
function DataManager.onPlayerRemoving(player: Player)
	DataManager.savePlayerData(player)
	DataManager.clearCache(player)
end

--[[
	Handles server shutdown: saves all remaining players' data.
]]
function DataManager.onBindToClose()
	local saveTasks = {}
	for _, player in ipairs(Players:GetPlayers()) do
		table.insert(saveTasks, task.spawn(function()
			DataManager.savePlayerData(player)
		end))
	end
	-- Wait briefly for saves to complete
	task.wait(3)
end

--[[
	Full initialization: sets up remotes, event listeners, and auto-save.
	Call this from the main GameManager script.
]]
function DataManager.init()
	DataManager.setupRemotes()
	DataManager.startAutoSave()

	Players.PlayerRemoving:Connect(DataManager.onPlayerRemoving)
	game:BindToClose(DataManager.onBindToClose)

	print("[DataManager] Initialized")
end

return DataManager
