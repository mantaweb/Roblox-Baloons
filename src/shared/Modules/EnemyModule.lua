--[[
	EnemyModule
	Arthur and the Magical World

	Defines enemy type configurations and provides a createEnemy
	function that spawns enemy models with behavior, animations,
	and defeat mechanics.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyModule = {}

-- Type definition for enemy configuration
export type EnemyConfig = {
	id: string,
	name: string,
	color: Color3,
	transparency: number,
	size: Vector3,
	health: number,
	speed: number,
	patrolType: string,
	patrolRadius: number,
	pushForce: number,
	defeatMethod: string,
	defeatDetail: string,
	coinDrop: number,
	respawnTime: number,
	description: string,
}

-- All enemy type definitions
local ENEMY_TYPES: { [string]: EnemyConfig } = {
	sugar_ghost = {
		id = "sugar_ghost",
		name = "Sugar Ghost",
		color = Color3.fromRGB(245, 245, 245),  -- White
		transparency = 0.3,
		size = Vector3.new(4, 4, 4),
		health = 1,
		speed = 8,
		patrolType = "circular",
		patrolRadius = 15,
		pushForce = 30,
		defeatMethod = "proximity_prompt",
		defeatDetail = "Offer candy via ProximityPrompt to befriend the ghost",
		coinDrop = 10,
		respawnTime = 30,
		description = "A friendly but mischievous ghost made of sugar. Offer it candy to make it your friend!",
	},

	chocolate_ghost = {
		id = "chocolate_ghost",
		name = "Chocolate Ghost",
		color = Color3.fromRGB(101, 67, 33),  -- Brown
		transparency = 0.4,
		size = Vector3.new(5, 5, 5),
		health = 1,
		speed = 0,
		patrolType = "stationary",
		patrolRadius = 0,
		pushForce = 50,
		defeatMethod = "spell",
		defeatDetail = "Hit with colorful_burst spell to melt it away",
		coinDrop = 15,
		respawnTime = 30,
		description = "A sneaky ghost that hides in dark corners and jumps out to scare you. Use Colorful Burst to defeat it!",
	},

	jelly_ghost = {
		id = "jelly_ghost",
		name = "Jelly Ghost",
		color = Color3.fromRGB(255, 105, 180),  -- Colorful / Pink
		transparency = 0.25,
		size = Vector3.new(4, 6, 4),
		health = 1,
		speed = 6,
		patrolType = "bouncing",
		patrolRadius = 10,
		pushForce = 25,
		defeatMethod = "simon_says",
		defeatDetail = "Step on the correct color tiles in the Simon Says sequence",
		coinDrop = 20,
		respawnTime = 30,
		description = "A bouncy, colorful ghost that loves to play games. Match the color sequence to defeat it!",
	},

	wind_ghost = {
		id = "wind_ghost",
		name = "Wind Ghost",
		color = Color3.fromRGB(200, 220, 255),  -- Transparent / Light
		transparency = 0.6,
		size = Vector3.new(5, 5, 5),
		health = 3,
		speed = 14,
		patrolType = "swooping",
		patrolRadius = 20,
		pushForce = 60,
		defeatMethod = "spell_or_stealth",
		defeatDetail = "Hit with 3 spell attacks or use invisibility to avoid it",
		coinDrop = 25,
		respawnTime = 30,
		description = "A powerful ghost made of wind that swoops down from above. Hit it 3 times with spells or sneak past with Invisibility!",
	},

	ghost_king = {
		id = "ghost_king",
		name = "Ghost King",
		color = Color3.fromRGB(75, 0, 130),  -- Dark purple
		transparency = 0.15,
		size = Vector3.new(8, 10, 8),
		health = 10,
		speed = 10,
		patrolType = "scripted",
		patrolRadius = 25,
		pushForce = 80,
		defeatMethod = "boss_phases",
		defeatDetail = "Defeat through scripted boss phases combining all learned skills",
		coinDrop = 100,
		respawnTime = 30,
		description = "The ruler of all ghosts! Defeat this mighty boss by using every spell and skill you have learned.",
	},
}

--[[
	Returns the configuration for a given enemy type.

	@param enemyType string -- The enemy type ID
	@return EnemyConfig? -- The enemy config, or nil if not found
]]
function EnemyModule.getEnemyConfig(enemyType: string): EnemyConfig?
	return ENEMY_TYPES[enemyType]
end

--[[
	Returns all enemy type configurations.

	@return { [string]: EnemyConfig }
]]
function EnemyModule.getAllEnemyTypes(): { [string]: EnemyConfig }
	return ENEMY_TYPES
end

--[[
	Creates a floating tween animation for the ghost body.

	@param part BasePart -- The ghost body part
	@param amplitude number -- How far up/down the ghost floats
]]
local function addFloatingAnimation(part: BasePart, amplitude: number)
	local startPos = part.Position
	amplitude = amplitude or 1.5

	local floatUp = TweenService:Create(
		part,
		TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = startPos + Vector3.new(0, amplitude, 0) }
	)
	floatUp:Play()
end

--[[
	Adds circular patrol behavior to an enemy.

	@param model Model -- The enemy model
	@param center Vector3 -- The center point of patrol
	@param radius number -- The patrol radius
	@param speed number -- Movement speed
]]
local function addCircularPatrol(model: Model, center: Vector3, radius: number, speed: number)
	local angle = 0
	local primaryPart = model.PrimaryPart

	-- Store the connection so it can be cleaned up
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not model.Parent or not primaryPart then
			if connection then
				connection:Disconnect()
			end
			return
		end

		angle += dt * (speed / radius)
		local targetX = center.X + math.cos(angle) * radius
		local targetZ = center.Z + math.sin(angle) * radius
		local targetPos = Vector3.new(targetX, center.Y, targetZ)

		primaryPart.CFrame = CFrame.new(targetPos)
	end)

	-- Store the connection on the model for cleanup
	model:SetAttribute("PatrolActive", true)
	model.Destroying:Connect(function()
		if connection then
			connection:Disconnect()
		end
	end)
end

--[[
	Adds bouncing patrol behavior to an enemy.

	@param model Model -- The enemy model
	@param center Vector3 -- The center point of patrol
	@param radius number -- The bounce area radius
	@param speed number -- Bounce speed
]]
local function addBouncingPatrol(model: Model, center: Vector3, radius: number, speed: number)
	local primaryPart = model.PrimaryPart
	if not primaryPart then
		return
	end

	-- Pick a random target within radius, bounce to it
	local function pickTarget(): Vector3
		local offsetX = (math.random() * 2 - 1) * radius
		local offsetZ = (math.random() * 2 - 1) * radius
		return Vector3.new(center.X + offsetX, center.Y, center.Z + offsetZ)
	end

	local function bounceToTarget()
		if not model.Parent or not primaryPart then
			return
		end

		local target = pickTarget()
		local distance = (target - primaryPart.Position).Magnitude
		local duration = math.max(0.5, distance / speed)

		-- Bounce up then to target
		local midPoint = (primaryPart.Position + target) / 2 + Vector3.new(0, 5, 0)

		local tweenUp = TweenService:Create(
			primaryPart,
			TweenInfo.new(duration / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = midPoint }
		)
		local tweenDown = TweenService:Create(
			primaryPart,
			TweenInfo.new(duration / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = target }
		)

		tweenUp:Play()
		tweenUp.Completed:Connect(function()
			if model.Parent then
				tweenDown:Play()
				tweenDown.Completed:Connect(function()
					if model.Parent then
						task.delay(0.3, bounceToTarget)
					end
				end)
			end
		end)
	end

	task.defer(bounceToTarget)
end

--[[
	Adds swooping patrol behavior (up-down sweeps) to an enemy.

	@param model Model -- The enemy model
	@param center Vector3 -- The center point of patrol
	@param radius number -- The swoop area radius
	@param speed number -- Swoop speed
]]
local function addSwoopingPatrol(model: Model, center: Vector3, radius: number, speed: number)
	local primaryPart = model.PrimaryPart
	if not primaryPart then
		return
	end

	local angle = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not model.Parent or not primaryPart then
			if connection then
				connection:Disconnect()
			end
			return
		end

		angle += dt * (speed / radius) * 0.8

		local targetX = center.X + math.cos(angle) * radius
		local targetZ = center.Z + math.sin(angle * 0.7) * radius
		-- Swooping Y motion: high up then diving down
		local targetY = center.Y + math.sin(angle * 1.5) * 12 + 8
		local targetPos = Vector3.new(targetX, targetY, targetZ)

		primaryPart.CFrame = CFrame.new(targetPos)
	end)

	model.Destroying:Connect(function()
		if connection then
			connection:Disconnect()
		end
	end)
end

--[[
	Creates and returns an enemy model in the game world.

	The enemy includes:
	- A Neon Ball part (ghost body, semi-transparent)
	- BillboardGui with ghost face and name label
	- Floating tween animation
	- Patrol behavior based on enemy type
	- Touched handler that pushes players away
	- ProximityPrompt for interact-based defeats
	- Coin drop on defeat
	- Respawn after 30 seconds
	- EnemyType and EnemyId attributes

	@param enemyType string -- The enemy type ID from ENEMY_TYPES
	@param position Vector3 -- World position to spawn the enemy
	@param parent Instance -- Parent instance for the enemy model
	@return Model? -- The created enemy model, or nil if type is invalid
]]
function EnemyModule.createEnemy(enemyType: string, position: Vector3, parent: Instance): Model?
	local config = ENEMY_TYPES[enemyType]
	if not config then
		warn("[EnemyModule] Unknown enemy type: " .. tostring(enemyType))
		return nil
	end

	-- Only create enemies on the server
	if not RunService:IsServer() then
		warn("[EnemyModule] createEnemy should only be called on the server")
		return nil
	end

	-- Generate a unique ID for this enemy instance
	local enemyId = config.id .. "_" .. tostring(os.clock()):gsub("%.", "")

	-- Create the enemy model
	local model = Instance.new("Model")
	model.Name = config.name

	-- Create the ghost body (Neon Ball)
	local body = Instance.new("Part")
	body.Name = "GhostBody"
	body.Shape = Enum.PartType.Ball
	body.Size = config.size
	body.Color = config.color
	body.Transparency = config.transparency
	body.Material = Enum.Material.Neon
	body.Anchored = true
	body.CanCollide = false
	body.Position = position
	body.Parent = model

	-- Set as primary part
	model.PrimaryPart = body

	-- Create BillboardGui for face and name
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GhostFace"
	billboard.Size = UDim2.new(4, 0, 4, 0)
	billboard.StudsOffset = Vector3.new(0, 0, 0)
	billboard.AlwaysOnTop = false
	billboard.Adornee = body
	billboard.Parent = body

	-- Ghost face emoji
	local faceLabel = Instance.new("TextLabel")
	faceLabel.Name = "Face"
	faceLabel.Size = UDim2.new(1, 0, 0.7, 0)
	faceLabel.Position = UDim2.new(0, 0, 0, 0)
	faceLabel.BackgroundTransparency = 1
	faceLabel.Text = "\u{1F47B}"  -- Ghost emoji
	faceLabel.TextScaled = true
	faceLabel.Font = Enum.Font.GothamBold
	faceLabel.TextColor3 = Color3.new(1, 1, 1)
	faceLabel.Parent = billboard

	-- Name label below the face
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0.3, 0)
	nameLabel.Position = UDim2.new(0, 0, 0.7, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = config.name
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLabel.Parent = billboard

	-- Store enemy info as attributes
	model:SetAttribute("EnemyType", enemyType)
	model:SetAttribute("EnemyId", enemyId)
	model:SetAttribute("Health", config.health)
	model:SetAttribute("MaxHealth", config.health)
	model:SetAttribute("IsAlive", true)

	-- Add floating animation
	addFloatingAnimation(body, 1.5)

	-- Add patrol behavior based on type
	if config.patrolType == "circular" then
		addCircularPatrol(model, position, config.patrolRadius, config.speed)
	elseif config.patrolType == "bouncing" then
		addBouncingPatrol(model, position, config.patrolRadius, config.speed)
	elseif config.patrolType == "swooping" then
		addSwoopingPatrol(model, position, config.patrolRadius, config.speed)
	end
	-- "stationary" and "scripted" types don't need automatic patrol

	-- Add ProximityPrompt for interact-based defeats
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractPrompt"
	prompt.ObjectText = config.name
	prompt.MaxActivationDistance = 8
	prompt.HoldDuration = 0.5
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	if config.defeatMethod == "proximity_prompt" then
		prompt.ActionText = "Offer Candy"
		prompt.Enabled = true
	else
		-- Other enemy types use the prompt for info or secondary interactions
		prompt.ActionText = "Interact"
		prompt.Enabled = true
	end

	-- Handle ProximityPrompt activation
	prompt.Triggered:Connect(function(player)
		if not model:GetAttribute("IsAlive") then
			return
		end

		if config.defeatMethod == "proximity_prompt" then
			-- Direct defeat via prompt (sugar_ghost)
			defeatEnemy(model, config, position, parent)

			-- Fire the InteractEnemy event
			local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
			if eventsFolder then
				local enemyDefeated = eventsFolder:FindFirstChild("EnemyDefeated")
				if enemyDefeated then
					enemyDefeated:FireClient(player, {
						enemyType = enemyType,
						enemyId = enemyId,
						coins = config.coinDrop,
					})
				end
			end
		end
	end)

	-- Touched handler: push player away on contact
	body.Touched:Connect(function(hit)
		if not model:GetAttribute("IsAlive") then
			return
		end

		-- Check if the touching part belongs to a player character
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		local rootPart = character:FindFirstChild("HumanoidRootPart")
		if not rootPart then
			return
		end

		-- Calculate push direction (away from ghost)
		local pushDirection = (rootPart.Position - body.Position).Unit
		-- Add slight upward force
		pushDirection = (pushDirection + Vector3.new(0, 0.5, 0)).Unit

		-- Apply push force via VectorForce or direct velocity
		rootPart.AssemblyLinearVelocity = pushDirection * config.pushForce
	end)

	-- Parent the model
	model.Parent = parent

	return model
end

--[[
	Handles enemy defeat: plays effects, drops coins, and starts respawn timer.
	This is an internal function called when an enemy is defeated.

	@param model Model -- The enemy model
	@param config EnemyConfig -- The enemy configuration
	@param spawnPosition Vector3 -- Original spawn position for respawn
	@param parent Instance -- Parent for the respawned enemy
]]
function defeatEnemy(model: Model, config: EnemyConfig, spawnPosition: Vector3, parent: Instance)
	if not model:GetAttribute("IsAlive") then
		return
	end

	model:SetAttribute("IsAlive", false)

	local body = model:FindFirstChild("GhostBody")
	if not body then
		return
	end

	-- Disable the prompt
	local prompt = body:FindFirstChild("InteractPrompt")
	if prompt then
		prompt.Enabled = false
	end

	-- Defeat animation: shrink and fade out
	local defeatTween = TweenService:Create(
		body,
		TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In),
		{
			Size = Vector3.new(0.5, 0.5, 0.5),
			Transparency = 1,
		}
	)
	defeatTween:Play()

	-- Drop coins using CoinManager if available
	local coinCount = config.coinDrop
	local dropPosition = body.Position

	-- Try to use CoinManager for coin drops
	local CoinManager = nil
	pcall(function()
		CoinManager = require(ReplicatedStorage:FindFirstChild("Modules") and
			ReplicatedStorage.Modules:FindFirstChild("CoinManager"))
	end)

	if CoinManager and CoinManager.dropCoins then
		CoinManager.dropCoins(dropPosition, coinCount)
	else
		-- Fallback: create simple coin parts
		for i = 1, math.min(coinCount / 5, 5) do
			local coin = Instance.new("Part")
			coin.Name = "DroppedCoin"
			coin.Shape = Enum.PartType.Cylinder
			coin.Size = Vector3.new(0.5, 2, 2)
			coin.Color = Color3.fromRGB(255, 215, 0)
			coin.Material = Enum.Material.Neon
			coin.Anchored = false
			coin.CanCollide = true
			coin.Position = dropPosition + Vector3.new(
				math.random(-3, 3),
				2,
				math.random(-3, 3)
			)
			coin:SetAttribute("CoinValue", 5)
			coin.Parent = parent

			-- Auto-destroy after 15 seconds
			task.delay(15, function()
				if coin.Parent then
					coin:Destroy()
				end
			end)
		end
	end

	-- Clean up the defeated model after animation
	defeatTween.Completed:Connect(function()
		model:Destroy()
	end)

	-- Respawn the enemy after the configured respawn time
	task.delay(config.respawnTime, function()
		if parent and parent.Parent then
			EnemyModule.createEnemy(config.id, spawnPosition, parent)
		end
	end)
end

--[[
	Applies damage to an enemy (for spell-based defeats).
	Reduces health and triggers defeat if health reaches 0.

	@param model Model -- The enemy model to damage
	@param damage number -- Amount of damage to apply
	@param spawnPosition Vector3 -- Original spawn position (for respawn)
	@param parent Instance -- Parent instance (for respawn)
	@return boolean -- Whether the enemy was defeated
]]
function EnemyModule.damageEnemy(model: Model, damage: number, spawnPosition: Vector3, parent: Instance): boolean
	if not model:GetAttribute("IsAlive") then
		return false
	end

	local currentHealth = model:GetAttribute("Health") or 1
	currentHealth -= damage
	model:SetAttribute("Health", math.max(0, currentHealth))

	if currentHealth <= 0 then
		local enemyType = model:GetAttribute("EnemyType")
		local config = ENEMY_TYPES[enemyType]
		if config then
			defeatEnemy(model, config, spawnPosition, parent)
		end
		return true
	end

	-- Flash the body to indicate damage
	local body = model:FindFirstChild("GhostBody")
	if body then
		local originalColor = body.Color
		body.Color = Color3.fromRGB(255, 0, 0)
		task.delay(0.2, function()
			if body and body.Parent then
				body.Color = originalColor
			end
		end)
	end

	return false
end

return EnemyModule
