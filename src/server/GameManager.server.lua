--[[
	GameManager (Server Script)
	Arthur and the Magical World

	Main game orchestrator that ties together all server-side modules.
	Handles player joins, lobby setup, portal teleportation, spell
	casting, level loading/unloading, and level completion rewards.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Shared modules (ReplicatedStorage)
local Modules = ReplicatedStorage:WaitForChild("Modules")
local EventSetup = require(Modules:WaitForChild("EventSetup"))
local SpellModule = require(Modules:WaitForChild("SpellModule"))
local LevelModule = require(Modules:WaitForChild("LevelModule"))
local EnemyModule = require(Modules:WaitForChild("EnemyModule"))
local PuzzleModule = require(Modules:WaitForChild("PuzzleModule"))

-- Server modules (siblings under the same parent)
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local CoinManager = require(script.Parent:WaitForChild("CoinManager"))
local LobbyGenerator = require(script.Parent:WaitForChild("LobbyGenerator"))
local PetManager = require(script.Parent:WaitForChild("PetManager"))
local DailyRewardsManager = require(script.Parent:WaitForChild("DailyRewardsManager"))
local ShopManager = require(script.Parent:WaitForChild("ShopManager"))
local LeaderboardManager = require(script.Parent:WaitForChild("LeaderboardManager"))

-- Level generator modules (may not exist yet)
local LevelGenerators: { [number]: any } = {}
for i = 1, 5 do
	local success, generator = pcall(function()
		return require(script.Parent:WaitForChild("levels"):WaitForChild("Level" .. i .. "Generator"))
	end)
	if success then
		LevelGenerators[i] = generator
		print("[GameManager] Loaded Level" .. i .. "Generator")
	else
		warn("[GameManager] Level" .. i .. "Generator not found — will use ServerStorage fallback")
	end
end

-- Tracks which level each player is currently in (nil = lobby)
local playerCurrentLevel: { [number]: number? } = {}

-- Debounce table for portal touches (prevents rapid re-entry)
local portalDebounce: { [number]: boolean } = {}

-- Reference to the lobby model
local lobbyModel: Model? = nil

-- Lobby spawn position (center of the lobby)
local LOBBY_SPAWN_POS = Vector3.new(0, 5, 0)

-- Test coin positions scattered around the lobby
local LOBBY_COIN_POSITIONS = {
	Vector3.new(10, 3, -10),
	Vector3.new(-10, 3, -10),
	Vector3.new(15, 3, 5),
	Vector3.new(-15, 3, 5),
	Vector3.new(20, 3, -20),
	Vector3.new(-20, 3, -20),
	Vector3.new(5, 3, -25),
	Vector3.new(-5, 3, -25),
	Vector3.new(25, 3, 0),
	Vector3.new(-25, 3, 0),
}

-------------------------------------------------------------------------------
-- Initialization
-------------------------------------------------------------------------------

-- Step 1: Create all RemoteEvents and RemoteFunctions
EventSetup.createEvents()
print("[GameManager] Events created")

-- Step 2: Initialize all manager modules
DataManager.init()
CoinManager.init(DataManager)
PetManager.init(DataManager)
DailyRewardsManager.init(DataManager)
ShopManager.init(DataManager)
LeaderboardManager.init(DataManager)
print("[GameManager] All managers initialized")

-- Step 3: Generate the lobby
lobbyModel = LobbyGenerator.generate()
print("[GameManager] Lobby generated")

-- Step 4: Place test coins in the lobby
for _, pos in ipairs(LOBBY_COIN_POSITIONS) do
	CoinManager.createCoin(pos, 1, lobbyModel)
end
print("[GameManager] Placed " .. #LOBBY_COIN_POSITIONS .. " test coins in lobby")

-------------------------------------------------------------------------------
-- Helper Functions
-------------------------------------------------------------------------------

--[[
	Teleports a player's character to a given position.
	Waits for the character and HumanoidRootPart if needed.

	@param player Player
	@param position Vector3
]]
local function teleportPlayer(player: Player, position: Vector3)
	local character = player.Character
	if not character then
		character = player.CharacterAdded:Wait()
	end

	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart then
		rootPart.CFrame = CFrame.new(position)
	else
		warn("[GameManager] Could not find HumanoidRootPart for " .. player.Name)
	end
end

--[[
	Loads a level into Workspace. First checks if the level already
	exists in Workspace, then tries the level generator, then falls
	back to cloning from ServerStorage.

	@param levelId number -- The level ID to load (1-5)
	@return Model? -- The level model, or nil on failure
]]
local function loadLevel(levelId: number): Model?
	local levelName = "Level_" .. tostring(levelId)

	-- Check if level already exists in Workspace
	local existing = workspace:FindFirstChild(levelName)
	if existing then
		return existing
	end

	-- Try the procedural generator first
	if LevelGenerators[levelId] then
		local success, result = pcall(function()
			return LevelGenerators[levelId].generate()
		end)

		if success and result then
			result.Name = levelName
			if not result.Parent then
				result.Parent = workspace
			end
			print("[GameManager] Generated level " .. levelId .. " via generator")
			return result
		else
			warn("[GameManager] Level generator failed for level " .. levelId .. ": " .. tostring(result))
		end
	end

	-- Fallback: clone from ServerStorage
	local template = ServerStorage:FindFirstChild(levelName)
	if template then
		local clone = template:Clone()
		clone.Name = levelName
		clone.Parent = workspace
		print("[GameManager] Cloned level " .. levelId .. " from ServerStorage")
		return clone
	end

	warn("[GameManager] Could not load level " .. levelId .. " — no generator or template found")
	return nil
end

--[[
	Unloads a level from Workspace if no other players are in it.

	@param levelId number -- The level ID to potentially unload
]]
local function unloadLevelIfEmpty(levelId: number)
	-- Check if any other player is still in this level
	for _, otherUserId in pairs(playerCurrentLevel) do
		if otherUserId == levelId then
			return -- Someone else is still in this level
		end
	end

	-- No one is in this level, remove it
	local levelName = "Level_" .. tostring(levelId)
	local levelModel = workspace:FindFirstChild(levelName)
	if levelModel then
		levelModel:Destroy()
		print("[GameManager] Unloaded level " .. levelId .. " (no players remaining)")
	end
end

-------------------------------------------------------------------------------
-- Player Join / Leave
-------------------------------------------------------------------------------

local function onPlayerAdded(player: Player)
	-- Load player data from DataStore
	local data = DataManager.loadPlayerData(player)

	-- Send initial coin count to client
	local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
	updateCoinsEvent:FireClient(player, data.coinsBalance or 0)

	-- Track player as being in the lobby
	playerCurrentLevel[player.UserId] = nil

	print("[GameManager] Player " .. player.Name .. " joined — coins: " .. tostring(data.coinsBalance))
end

local function onPlayerRemoving(player: Player)
	local userId = player.UserId
	local currentLevel = playerCurrentLevel[userId]

	-- Clean up level tracking
	playerCurrentLevel[userId] = nil
	portalDebounce[userId] = nil

	-- Reset coin tracking for this player
	CoinManager.resetForPlayer(player)

	-- Unload level if empty
	if currentLevel then
		unloadLevelIfEmpty(currentLevel)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Handle players that joined before this script ran
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-------------------------------------------------------------------------------
-- Portal Touch Handling
-------------------------------------------------------------------------------

--[[
	Connects portal touch zones in the lobby to handle player teleportation
	into levels. Portals have a "LevelId" attribute set by LobbyGenerator.
]]
local function connectPortalTouchZones()
	if not lobbyModel then return end

	-- Find all touch zones in the lobby
	for _, descendant in ipairs(lobbyModel:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "TouchZone" then
			local levelIdStr = descendant:GetAttribute("LevelId")
			if not levelIdStr then continue end

			descendant.Touched:Connect(function(hit)
				local character = hit.Parent
				if not character then return end

				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if not humanoid then return end

				local player = Players:GetPlayerFromCharacter(character)
				if not player then return end

				local userId = player.UserId

				-- Debounce to prevent rapid re-entry
				if portalDebounce[userId] then return end
				portalDebounce[userId] = true

				-- Extract numeric level ID from string like "level_1"
				local levelNum = tonumber(string.match(levelIdStr, "%d+"))
				if not levelNum then
					portalDebounce[userId] = nil
					return
				end

				-- Check if player has unlocked this level
				local data = DataManager.getData(player)
				if not data then
					portalDebounce[userId] = nil
					return
				end

				local unlockedLevel = data.unlockedLevel or 1
				if not LevelModule.isLevelUnlocked(levelNum, unlockedLevel) then
					warn("[GameManager] " .. player.Name .. " tried to enter locked level " .. levelNum)
					portalDebounce[userId] = nil
					return
				end

				-- Load the level
				local levelModel = loadLevel(levelNum)
				if not levelModel then
					portalDebounce[userId] = nil
					return
				end

				-- Get level config for spawn position
				local levelConfig = LevelModule.getLevel(levelNum)
				if not levelConfig then
					portalDebounce[userId] = nil
					return
				end

				-- Track player's current level
				playerCurrentLevel[userId] = levelNum

				-- Teleport player to level spawn
				teleportPlayer(player, levelConfig.spawnPos)
				print("[GameManager] " .. player.Name .. " entered level " .. levelNum .. " (" .. levelConfig.name .. ")")

				-- Release debounce after a short delay
				task.delay(3, function()
					portalDebounce[userId] = nil
				end)
			end)
		end
	end
end

connectPortalTouchZones()

-------------------------------------------------------------------------------
-- Spell Casting (Server-Side Effects)
-------------------------------------------------------------------------------

local castSpellEvent = EventSetup.getEvent("CastSpell")

castSpellEvent.OnServerEvent:Connect(function(player: Player, spellId: string)
	-- Validate spell exists
	local spellConfig = SpellModule.getSpell(spellId)
	if not spellConfig then
		warn("[GameManager] Unknown spell: " .. tostring(spellId))
		return
	end

	-- Validate player has the spell unlocked
	local data = DataManager.getData(player)
	if not data then return end

	if not SpellModule.isSpellUnlocked(spellId, data.spellsUnlocked or {}) then
		warn("[GameManager] " .. player.Name .. " tried to cast locked spell: " .. spellId)
		return
	end

	-- Get player character
	local character = player.Character
	if not character then return end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	-- Handle spell effects based on type
	if spellId == "magic_shield" then
		-- Create a transparent protective bubble around the player
		local shield = Instance.new("Part")
		shield.Name = "MagicShield_" .. player.Name
		shield.Shape = Enum.PartType.Ball
		shield.Size = Vector3.new(10, 10, 10)
		shield.Transparency = 0.6
		shield.Material = Enum.Material.ForceField
		shield.Color = spellConfig.color
		shield.Anchored = false
		shield.CanCollide = false
		shield.CFrame = rootPart.CFrame

		-- Weld the shield to the player's root part
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = rootPart
		weld.Part1 = shield
		weld.Parent = shield

		-- Add a glow effect
		local light = Instance.new("PointLight")
		light.Brightness = 2
		light.Range = 15
		light.Color = spellConfig.color
		light.Parent = shield

		shield.Parent = workspace

		-- Destroy after duration
		local duration = spellConfig.duration
		if type(duration) == "number" then
			task.delay(duration, function()
				if shield and shield.Parent then
					shield:Destroy()
				end
			end)
		end

		print("[GameManager] " .. player.Name .. " cast Magic Shield")

	elseif spellId == "colorful_burst" then
		-- Create an expanding ring of colorful energy
		local burst = Instance.new("Part")
		burst.Name = "ColorfulBurst_" .. player.Name
		burst.Shape = Enum.PartType.Cylinder
		burst.Size = Vector3.new(1, 2, 2) -- Starts small
		burst.Transparency = 0.3
		burst.Material = Enum.Material.Neon
		burst.Color = spellConfig.color
		burst.Anchored = true
		burst.CanCollide = false
		-- Orient the cylinder flat (ring shape) at the player's position
		burst.CFrame = CFrame.new(rootPart.Position) * CFrame.Angles(0, 0, math.rad(90))
		burst.Parent = workspace

		-- Tween the burst to expand outward and fade
		local expandInfo = TweenInfo.new(
			0.8,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		)

		local expandGoal = {
			Size = Vector3.new(2, 40, 40),
			Transparency = 1,
		}

		local expandTween = TweenService:Create(burst, expandInfo, expandGoal)
		expandTween:Play()

		-- Destroy when the tween completes
		expandTween.Completed:Connect(function()
			if burst and burst.Parent then
				burst:Destroy()
			end
		end)

		print("[GameManager] " .. player.Name .. " cast Colorful Burst")

	else
		-- Placeholder for other spells (invisibility, candy_light, cloud_wings, party_explosion)
		print("[GameManager] " .. player.Name .. " cast " .. spellConfig.name .. " (server effect not yet implemented)")
	end
end)

-------------------------------------------------------------------------------
-- Level Completion
-------------------------------------------------------------------------------

local levelCompleteEvent = EventSetup.getEvent("LevelComplete")

levelCompleteEvent.OnServerEvent:Connect(function(player: Player, levelId: number)
	local userId = player.UserId

	-- Validate the player is actually in this level
	if playerCurrentLevel[userId] ~= levelId then
		warn("[GameManager] " .. player.Name .. " sent LevelComplete for level " .. levelId .. " but is not in that level")
		return
	end

	local data = DataManager.getData(player)
	if not data then return end

	local levelConfig = LevelModule.getLevel(levelId)
	if not levelConfig then return end

	-- Check if this level was already completed (avoid duplicate rewards)
	local alreadyCompleted = false
	for _, completedId in ipairs(data.completedLevels or {}) do
		if completedId == levelId then
			alreadyCompleted = true
			break
		end
	end

	if not alreadyCompleted then
		-- Mark level as completed
		table.insert(data.completedLevels, levelId)

		-- Award coins
		data.coinsBalance = (data.coinsBalance or 0) + levelConfig.rewardCoins

		-- Unlock the reward spell if applicable
		if levelConfig.rewardSpell and levelConfig.rewardSpell ~= "" then
			local hasSpell = false
			for _, sid in ipairs(data.spellsUnlocked or {}) do
				if sid == levelConfig.rewardSpell then
					hasSpell = true
					break
				end
			end
			if not hasSpell then
				table.insert(data.spellsUnlocked, levelConfig.rewardSpell)

				-- Notify client about the new spell
				local spellUnlockedEvent = EventSetup.getEvent("SpellUnlocked")
				spellUnlockedEvent:FireClient(player, levelConfig.rewardSpell)
			end
		end

		-- Unlock next level
		local nextLevel = LevelModule.getNextLevel(levelId)
		if nextLevel and (data.unlockedLevel or 1) < nextLevel.unlockLevel then
			data.unlockedLevel = nextLevel.unlockLevel
		end

		-- Update coin display on client
		local updateCoinsEvent = EventSetup.getEvent("UpdateCoins")
		updateCoinsEvent:FireClient(player, data.coinsBalance)

		-- Save player data
		task.spawn(function()
			DataManager.savePlayerData(player)
		end)

		print("[GameManager] " .. player.Name .. " completed level " .. levelId
			.. " — awarded " .. levelConfig.rewardCoins .. " coins"
			.. (levelConfig.rewardSpell ~= "" and (", unlocked spell: " .. levelConfig.rewardSpell) or ""))
	else
		print("[GameManager] " .. player.Name .. " re-completed level " .. levelId .. " (no duplicate rewards)")
	end

	-- Move player out of the level and back to lobby
	playerCurrentLevel[userId] = nil

	-- Teleport player back to lobby spawn
	teleportPlayer(player, LOBBY_SPAWN_POS)

	-- Unload the level if no other players are in it
	unloadLevelIfEmpty(levelId)

	print("[GameManager] " .. player.Name .. " returned to lobby")
end)

-------------------------------------------------------------------------------

print("[GameManager] Arthur and the Magical World server initialized successfully")
