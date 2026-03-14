--[[
	EventSetup Module
	Arthur and the Magical World

	Creates and manages all RemoteEvents and RemoteFunctions
	in ReplicatedStorage/Events for client-server communication.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EventSetup = {}

-- All RemoteEvent names organized by direction
local REMOTE_EVENTS = {
	-- Client -> Server
	"CollectCoin",
	"CastSpell",
	"InteractEnemy",
	"ActivateSwitch",
	"SubmitPuzzle",
	"PurchaseItem",
	"EquipPet",
	"EquipCosmetic",
	"ClaimDailyReward",
	"PlaceCheckpoint",

	-- Server -> Client
	"UpdateCoins",
	"SpellUnlocked",
	"EnemyDefeated",
	"PuzzleResult",
	"LevelComplete",
	"ShowDailyReward",
	"CoopSwitchUpdate",
}

-- All RemoteFunction names
local REMOTE_FUNCTIONS = {
	"GetPlayerData",
	"GetLeaderboard",
}

-- Internal reference to the Events folder
local eventsFolder: Folder? = nil

--[[
	Creates all RemoteEvents and RemoteFunctions inside
	ReplicatedStorage/Events. Should only be called on the server.
]]
function EventSetup.createEvents()
	assert(RunService:IsServer(), "EventSetup.createEvents() must be called from the server")

	-- Create or reuse the Events folder
	eventsFolder = ReplicatedStorage:FindFirstChild("Events")
	if not eventsFolder then
		eventsFolder = Instance.new("Folder")
		eventsFolder.Name = "Events"
		eventsFolder.Parent = ReplicatedStorage
	end

	-- Create RemoteEvents
	for _, eventName in ipairs(REMOTE_EVENTS) do
		if not eventsFolder:FindFirstChild(eventName) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = eventName
			remote.Parent = eventsFolder
		end
	end

	-- Create RemoteFunctions
	for _, funcName in ipairs(REMOTE_FUNCTIONS) do
		if not eventsFolder:FindFirstChild(funcName) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = funcName
			remote.Parent = eventsFolder
		end
	end

	print("[EventSetup] All events and functions created successfully")
end

--[[
	Returns a RemoteEvent by name.
	On the client, uses WaitForChild to ensure the event exists.
	On the server, uses FindFirstChild (events should already be created).

	@param name string -- The name of the RemoteEvent
	@return RemoteEvent
]]
function EventSetup.getEvent(name: string): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild("Events")

	if RunService:IsClient() then
		-- Client waits for the folder and event to replicate
		if not folder then
			folder = ReplicatedStorage:WaitForChild("Events", 10)
		end
		assert(folder, "[EventSetup] Events folder not found after waiting")

		local event = folder:WaitForChild(name, 10)
		assert(event, "[EventSetup] RemoteEvent '" .. name .. "' not found after waiting")
		return event :: RemoteEvent
	else
		-- Server should already have created events
		assert(folder, "[EventSetup] Events folder not found. Did you call createEvents()?")

		local event = folder:FindFirstChild(name)
		assert(event, "[EventSetup] RemoteEvent '" .. name .. "' not found")
		return event :: RemoteEvent
	end
end

--[[
	Returns a RemoteFunction by name.
	On the client, uses WaitForChild to ensure the function exists.
	On the server, uses FindFirstChild (functions should already be created).

	@param name string -- The name of the RemoteFunction
	@return RemoteFunction
]]
function EventSetup.getFunction(name: string): RemoteFunction
	local folder = ReplicatedStorage:FindFirstChild("Events")

	if RunService:IsClient() then
		-- Client waits for the folder and function to replicate
		if not folder then
			folder = ReplicatedStorage:WaitForChild("Events", 10)
		end
		assert(folder, "[EventSetup] Events folder not found after waiting")

		local func = folder:WaitForChild(name, 10)
		assert(func, "[EventSetup] RemoteFunction '" .. name .. "' not found after waiting")
		return func :: RemoteFunction
	else
		-- Server should already have created functions
		assert(folder, "[EventSetup] Events folder not found. Did you call createEvents()?")

		local func = folder:FindFirstChild(name)
		assert(func, "[EventSetup] RemoteFunction '" .. name .. "' not found")
		return func :: RemoteFunction
	end
end

return EventSetup
