--[[
	PetManager (ModuleScript)
	Arthur and the Magical World

	Manages the pet system: definitions, equipping, follower
	creation, and passive bonus application.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PetManager = {}

-- Reference to DataManager (set during init)
local dataManager = nil

-- Active pet follower models: { [userId]: Model }
local activePetModels: { [number]: Model } = {}

-- Active pet follow connections: { [userId]: RBXScriptConnection }
local followConnections: { [number]: RBXScriptConnection } = {}

-- Pet definitions with rarity and passive bonuses
local PET_DEFINITIONS = {
	candy_puppy = {
		name = "Candy Puppy",
		rarity = "Common",
		bonus = "coin_radius",
		bonusValue = 0.05, -- +5% coin collection radius
		description = "+5% coin collection radius",
		color = Color3.fromRGB(255, 182, 193), -- Light pink
		shape = "Ball",
		size = Vector3.new(2, 2, 2),
	},
	chocolate_fish = {
		name = "Chocolate Fish",
		rarity = "Uncommon",
		bonus = "water_speed",
		bonusValue = 0.10, -- +10% water speed
		description = "+10% water speed",
		color = Color3.fromRGB(139, 90, 43), -- Chocolate brown
		shape = "Block",
		size = Vector3.new(2.5, 1.5, 1),
	},
	jelly_bat = {
		name = "Jelly Bat",
		rarity = "Rare",
		bonus = "clue_visibility",
		bonusValue = 1, -- Clues become visible
		description = "Hidden clues become visible",
		color = Color3.fromRGB(128, 0, 128), -- Purple
		shape = "Block",
		size = Vector3.new(1.5, 1.5, 2.5),
	},
	sugar_phoenix = {
		name = "Sugar Phoenix",
		rarity = "Epic",
		bonus = "slow_fall",
		bonusValue = 0.5, -- 50% slower falling
		description = "Slow fall when airborne",
		color = Color3.fromRGB(255, 120, 50), -- Fiery orange
		shape = "Ball",
		size = Vector3.new(2.5, 2.5, 2.5),
	},
	candy_dragon = {
		name = "Candy Dragon",
		rarity = "Legendary",
		bonus = "all_stats",
		bonusValue = 0.15, -- +15% all stats
		description = "+15% to all bonuses",
		color = Color3.fromRGB(255, 215, 0), -- Gold
		shape = "Block",
		size = Vector3.new(3, 2, 3),
	},
}

-- Follow distance and speed constants
local FOLLOW_DISTANCE = 5
local FOLLOW_HEIGHT_OFFSET = 3
local FOLLOW_SPEED = 16

--[[
	Initializes the PetManager with a reference to DataManager.

	@param dm table -- The DataManager module
]]
function PetManager.init(dm)
	dataManager = dm

	-- Clean up pet followers when players leave
	Players.PlayerRemoving:Connect(function(player)
		PetManager._removePetFollower(player)
	end)

	print("[PetManager] Initialized")
end

--[[
	Returns the definition table for a given pet ID.

	@param petId string
	@return table? -- The pet definition, or nil if not found
]]
function PetManager.getPetDefinition(petId: string)
	return PET_DEFINITIONS[petId]
end

--[[
	Equips a pet for a player. Validates ownership before equipping.

	@param player Player
	@param petId string -- The pet to equip (empty string to unequip)
	@return boolean -- Whether the equip succeeded
]]
function PetManager.equipPet(player: Player, petId: string): boolean
	local data = dataManager.getData(player)
	if not data then
		warn("[PetManager] No data for " .. player.Name)
		return false
	end

	-- Allow unequipping (empty string)
	if petId == "" then
		data.equippedPet = ""
		PetManager._removePetFollower(player)
		print("[PetManager] " .. player.Name .. " unequipped their pet")
		return true
	end

	-- Validate the pet exists
	if not PET_DEFINITIONS[petId] then
		warn("[PetManager] Unknown pet: " .. petId)
		return false
	end

	-- Validate the player owns this pet
	local owned = false
	for _, ownedPetId in ipairs(data.collectedPets) do
		if ownedPetId == petId then
			owned = true
			break
		end
	end

	if not owned then
		warn("[PetManager] " .. player.Name .. " does not own pet: " .. petId)
		return false
	end

	-- Equip the pet
	data.equippedPet = petId

	-- Remove old follower and create new one
	PetManager._removePetFollower(player)
	PetManager.createPetFollower(player, petId)
	PetManager.applyPassiveBonus(player, petId)

	print("[PetManager] " .. player.Name .. " equipped: " .. PET_DEFINITIONS[petId].name)
	return true
end

--[[
	Creates a visual pet model that follows the player around.

	@param player Player
	@param petId string
	@return Model? -- The created pet model, or nil on failure
]]
function PetManager.createPetFollower(player: Player, petId: string): Model?
	local petDef = PET_DEFINITIONS[petId]
	if not petDef then return nil end

	local character = player.Character
	if not character then return nil end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return nil end

	-- Remove existing follower first
	PetManager._removePetFollower(player)

	-- Build the pet model
	local petModel = PetManager.getPetModel(petId)
	if not petModel then return nil end

	petModel.Name = "Pet_" .. petId .. "_" .. player.Name
	petModel.Parent = workspace

	-- Get the primary part for positioning
	local primaryPart = petModel.PrimaryPart

	-- Position the pet near the player initially
	local offset = Vector3.new(FOLLOW_DISTANCE, FOLLOW_HEIGHT_OFFSET, 0)
	petModel:PivotTo(CFrame.new(rootPart.Position + offset))

	-- Store reference
	activePetModels[player.UserId] = petModel

	-- Create a follow loop using Heartbeat
	local connection = RunService.Heartbeat:Connect(function()
		-- Safety checks
		if not player.Parent then return end
		if not character or not character.Parent then return end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		if not petModel or not petModel.Parent then return end
		if not primaryPart or not primaryPart.Parent then return end

		-- Calculate target position (behind and above the player)
		local lookVector = hrp.CFrame.LookVector
		local targetPos = hrp.Position
			- lookVector * FOLLOW_DISTANCE
			+ Vector3.new(0, FOLLOW_HEIGHT_OFFSET, 0)

		-- Smooth interpolation toward target
		local currentPos = primaryPart.Position
		local newPos = currentPos:Lerp(targetPos, 0.1)

		petModel:PivotTo(CFrame.new(newPos))
	end)

	followConnections[player.UserId] = connection

	return petModel
end

--[[
	Removes the active pet follower for a player.

	@param player Player
]]
function PetManager._removePetFollower(player: Player)
	local userId = player.UserId

	-- Disconnect the follow loop
	if followConnections[userId] then
		followConnections[userId]:Disconnect()
		followConnections[userId] = nil
	end

	-- Destroy the pet model
	if activePetModels[userId] then
		activePetModels[userId]:Destroy()
		activePetModels[userId] = nil
	end
end

--[[
	Applies the passive bonus of the equipped pet to the player.
	Bonuses are stored as attributes on the player's character
	for other systems to read.

	@param player Player
	@param petId string
]]
function PetManager.applyPassiveBonus(player: Player, petId: string)
	local petDef = PET_DEFINITIONS[petId]
	if not petDef then return end

	local character = player.Character
	if not character then return end

	-- Clear previous pet bonuses
	character:SetAttribute("PetBonus_coin_radius", nil)
	character:SetAttribute("PetBonus_water_speed", nil)
	character:SetAttribute("PetBonus_clue_visibility", nil)
	character:SetAttribute("PetBonus_slow_fall", nil)
	character:SetAttribute("PetBonus_all_stats", nil)

	-- Apply the new pet's bonus
	character:SetAttribute("PetBonus_" .. petDef.bonus, petDef.bonusValue)

	-- If the pet boosts all stats, also set individual bonuses
	if petDef.bonus == "all_stats" then
		character:SetAttribute("PetBonus_coin_radius", petDef.bonusValue)
		character:SetAttribute("PetBonus_water_speed", petDef.bonusValue)
		character:SetAttribute("PetBonus_slow_fall", petDef.bonusValue)
	end

	print("[PetManager] Applied bonus for " .. player.Name .. ": " .. petDef.description)
end

--[[
	Creates and returns a simple Part-based pet model
	(sphere or cube depending on definition).

	@param petId string
	@return Model? -- The pet model with PrimaryPart set
]]
function PetManager.getPetModel(petId: string): Model?
	local petDef = PET_DEFINITIONS[petId]
	if not petDef then return nil end

	local model = Instance.new("Model")
	model.Name = petDef.name

	-- Create the body part
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.Size = petDef.size
	body.Material = Enum.Material.SmoothPlastic
	body.Color = petDef.color

	if petDef.shape == "Ball" then
		body.Shape = Enum.PartType.Ball
	end

	body.Parent = model

	-- Add a subtle glow
	local glow = Instance.new("PointLight")
	glow.Brightness = 0.8
	glow.Range = 6
	glow.Color = petDef.color
	glow.Parent = body

	-- BillboardGui with pet name
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 100, 0, 25)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = body

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 1, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = petDef.name
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.Parent = billboard

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(30, 30, 30)
	stroke.Thickness = 1.5
	stroke.Parent = nameLabel

	-- Set the primary part for model positioning
	model.PrimaryPart = body

	return model
end

return PetManager
