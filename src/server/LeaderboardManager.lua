--[[
	LeaderboardManager (ModuleScript)
	Arthur and the Magical World

	Manages global leaderboards using OrderedDataStore.
	Tracks fastest completion, total coins, and total balloons.
	Creates a physical leaderboard display in the lobby.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local EventSetup = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("EventSetup"))

local LeaderboardManager = {}

-- Reference to DataManager (set during init)
local dataManager = nil

-- OrderedDataStore references per category
local leaderboardStores = {
	fastest_completion = DataStoreService:GetOrderedDataStore("Leaderboard_FastestCompletion"),
	total_coins = DataStoreService:GetOrderedDataStore("Leaderboard_TotalCoins"),
	total_balloons = DataStoreService:GetOrderedDataStore("Leaderboard_TotalBalloons"),
}

-- Display names for each category (shown on the lobby board)
local CATEGORY_DISPLAY_NAMES = {
	fastest_completion = "Fastest Completion",
	total_coins = "Total Coins",
	total_balloons = "Total Balloons",
}

-- Board refresh interval
local BOARD_REFRESH_INTERVAL = 60 -- seconds

-- Reference to the lobby board SurfaceGui (set when created)
local boardSurfaceGui = nil
local boardCategory = "total_coins" -- Default category shown

--[[
	Initializes the LeaderboardManager with a reference to DataManager.
	Sets up the GetLeaderboard RemoteFunction handler.

	@param dm table -- The DataManager module
]]
function LeaderboardManager.init(dm)
	dataManager = dm

	-- Handle client leaderboard requests
	local getLeaderboardFunc = EventSetup.getFunction("GetLeaderboard")
	getLeaderboardFunc.OnServerInvoke = function(player, category, count)
		return LeaderboardManager.getTopPlayers(category, count or 10)
	end

	print("[LeaderboardManager] Initialized")
end

--[[
	Updates a player's score on a specific leaderboard.

	@param player Player
	@param category string -- "fastest_completion", "total_coins", or "total_balloons"
	@param value number -- The score to set
]]
function LeaderboardManager.updateLeaderboard(player: Player, category: string, value: number)
	local store = leaderboardStores[category]
	if not store then
		warn("[LeaderboardManager] Unknown category: " .. tostring(category))
		return
	end

	local key = tostring(player.UserId)

	-- For fastest_completion, we want the lowest time, so store as inverse
	-- (OrderedDataStore sorts ascending, so lower = better for time)
	-- For coins and balloons, higher is better, so store directly
	local storeValue = value

	if category == "fastest_completion" then
		-- Store as a large number minus time so higher = faster
		-- This lets us use GetSortedAsync in descending order
		storeValue = math.floor(999999 - (value * 100)) -- Convert seconds to centiseconds
		if storeValue < 0 then storeValue = 0 end
	else
		storeValue = math.floor(value)
	end

	local success, err = pcall(function()
		store:SetAsync(key, storeValue)
	end)

	if not success then
		warn("[LeaderboardManager] Failed to update " .. category .. " for " .. player.Name .. ": " .. tostring(err))
	end
end

--[[
	Retrieves the top players for a specific leaderboard category.

	@param category string -- The leaderboard category
	@param count number -- How many top entries to return (default 10)
	@return { { userId: number, name: string, score: number } }
]]
function LeaderboardManager.getTopPlayers(category: string, count: number?): { { userId: number, name: string, score: number } }
	local store = leaderboardStores[category]
	if not store then
		warn("[LeaderboardManager] Unknown category: " .. tostring(category))
		return {}
	end

	count = count or 10
	local results = {}

	local success, pages = pcall(function()
		return store:GetSortedAsync(false, count) -- Descending order
	end)

	if not success or not pages then
		warn("[LeaderboardManager] Failed to fetch leaderboard: " .. tostring(category))
		return results
	end

	local entries = pages:GetCurrentPage()
	for rank, entry in ipairs(entries) do
		local userId = tonumber(entry.key) or 0
		local score = entry.value

		-- Convert fastest_completion score back to readable time
		if category == "fastest_completion" then
			score = (999999 - score) / 100 -- Back to seconds
		end

		-- Try to get player name
		local playerName = "Player"
		local nameSuccess, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if nameSuccess and name then
			playerName = name
		end

		table.insert(results, {
			rank = rank,
			userId = userId,
			name = playerName,
			score = score,
		})
	end

	return results
end

--[[
	Creates a physical leaderboard display in the lobby.
	Shows the top 10 players with automatic refresh.

	@param parent Instance -- Where to place the leaderboard board
	@return Part -- The board Part
]]
function LeaderboardManager.createLobbyBoard(parent: Instance): Part
	-- Create the board part
	local board = Instance.new("Part")
	board.Name = "LeaderboardBoard"
	board.Size = Vector3.new(16, 12, 1)
	board.Position = Vector3.new(0, 8, -60) -- Behind spawn, facing players
	board.Anchored = true
	board.Material = Enum.Material.SmoothPlastic
	board.Color = Color3.fromRGB(30, 25, 50) -- Dark purple background

	-- Create SurfaceGui on the front face
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = "LeaderboardDisplay"
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 50
	surfaceGui.Parent = board

	-- Background frame
	local background = Instance.new("Frame")
	background.Name = "Background"
	background.Size = UDim2.new(1, 0, 1, 0)
	background.BackgroundColor3 = Color3.fromRGB(20, 15, 40)
	background.BorderSizePixel = 0
	background.Parent = surfaceGui

	-- Title label
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0.1, 0)
	title.Position = UDim2.new(0, 0, 0.02, 0)
	title.BackgroundTransparency = 1
	title.Text = "Top Players - Total Coins"
	title.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold
	title.TextScaled = true
	title.Font = Enum.Font.FredokaOne
	title.Parent = background

	-- Container for leaderboard entries
	local entriesFrame = Instance.new("Frame")
	entriesFrame.Name = "Entries"
	entriesFrame.Size = UDim2.new(0.9, 0, 0.82, 0)
	entriesFrame.Position = UDim2.new(0.05, 0, 0.14, 0)
	entriesFrame.BackgroundTransparency = 1
	entriesFrame.Parent = background

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0.005, 0)
	listLayout.Parent = entriesFrame

	-- Create 10 placeholder entry rows
	for i = 1, 10 do
		local row = Instance.new("Frame")
		row.Name = "Row_" .. i
		row.Size = UDim2.new(1, 0, 0.09, 0)
		row.LayoutOrder = i
		row.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(35, 30, 55) or Color3.fromRGB(25, 20, 45)
		row.BackgroundTransparency = 0.3
		row.BorderSizePixel = 0
		row.Parent = entriesFrame

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = row

		-- Rank number
		local rankLabel = Instance.new("TextLabel")
		rankLabel.Name = "Rank"
		rankLabel.Size = UDim2.new(0.1, 0, 1, 0)
		rankLabel.Position = UDim2.new(0.02, 0, 0, 0)
		rankLabel.BackgroundTransparency = 1
		rankLabel.Text = "#" .. i
		rankLabel.TextScaled = true
		rankLabel.Font = Enum.Font.GothamBold

		-- Top 3 get special colors
		if i == 1 then
			rankLabel.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold
		elseif i == 2 then
			rankLabel.TextColor3 = Color3.fromRGB(192, 192, 192) -- Silver
		elseif i == 3 then
			rankLabel.TextColor3 = Color3.fromRGB(205, 127, 50) -- Bronze
		else
			rankLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		end
		rankLabel.Parent = row

		-- Player name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "PlayerName"
		nameLabel.Size = UDim2.new(0.55, 0, 1, 0)
		nameLabel.Position = UDim2.new(0.15, 0, 0, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = "---"
		nameLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
		nameLabel.TextScaled = true
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Font = Enum.Font.Gotham
		nameLabel.Parent = row

		-- Score
		local scoreLabel = Instance.new("TextLabel")
		scoreLabel.Name = "Score"
		scoreLabel.Size = UDim2.new(0.25, 0, 1, 0)
		scoreLabel.Position = UDim2.new(0.72, 0, 0, 0)
		scoreLabel.BackgroundTransparency = 1
		scoreLabel.Text = "0"
		scoreLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
		scoreLabel.TextScaled = true
		scoreLabel.TextXAlignment = Enum.TextXAlignment.Right
		scoreLabel.Font = Enum.Font.GothamBold
		scoreLabel.Parent = row
	end

	boardSurfaceGui = surfaceGui
	board.Parent = parent

	-- Start the refresh loop
	LeaderboardManager._startRefreshLoop()

	print("[LeaderboardManager] Lobby leaderboard board created")
	return board
end

--[[
	Updates the lobby board display with fresh data.
]]
function LeaderboardManager._refreshBoard()
	if not boardSurfaceGui then return end

	local topPlayers = LeaderboardManager.getTopPlayers(boardCategory, 10)

	local entriesFrame = boardSurfaceGui:FindFirstChild("Background")
	if entriesFrame then
		entriesFrame = entriesFrame:FindFirstChild("Entries")
	end
	if not entriesFrame then return end

	-- Update the title
	local titleLabel = boardSurfaceGui:FindFirstChild("Background")
	if titleLabel then
		titleLabel = titleLabel:FindFirstChild("Title")
	end
	if titleLabel then
		local displayName = CATEGORY_DISPLAY_NAMES[boardCategory] or boardCategory
		titleLabel.Text = "Top Players - " .. displayName
	end

	-- Update each row
	for i = 1, 10 do
		local row = entriesFrame:FindFirstChild("Row_" .. i)
		if not row then continue end

		local nameLabel = row:FindFirstChild("PlayerName")
		local scoreLabel = row:FindFirstChild("Score")

		if topPlayers[i] then
			local entry = topPlayers[i]
			if nameLabel then nameLabel.Text = entry.name end
			if scoreLabel then
				if boardCategory == "fastest_completion" then
					scoreLabel.Text = string.format("%.1fs", entry.score)
				else
					scoreLabel.Text = tostring(math.floor(entry.score))
				end
			end
		else
			if nameLabel then nameLabel.Text = "---" end
			if scoreLabel then scoreLabel.Text = "0" end
		end
	end
end

--[[
	Starts a background loop that refreshes the lobby board periodically.
]]
function LeaderboardManager._startRefreshLoop()
	task.spawn(function()
		while true do
			local success, err = pcall(function()
				LeaderboardManager._refreshBoard()
			end)

			if not success then
				warn("[LeaderboardManager] Board refresh failed: " .. tostring(err))
			end

			task.wait(BOARD_REFRESH_INTERVAL)
		end
	end)
end

return LeaderboardManager
