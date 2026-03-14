--[[
	BossManager (ModuleScript)
	Arthur and the Magical World

	Handles the Level 5 boss fight against the Balloon King.
	Three-phase encounter: Balloon Barrage, Ground Pound, and Final Stand.
	Awards rewards on defeat including spells, pets, coins, and level unlocks.
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossManager = {}

-- Module references
local dataManager = nil

-- Boss configuration
local BOSS_SIZE = Vector3.new(15, 15, 15)
local BOSS_COLOR = Color3.fromRGB(255, 80, 120)
local MINI_BOSS_SIZE = Vector3.new(7, 7, 7)
local MINI_BOSS_HP = 3

-- Phase timing
local PHASE1_DURATION = 10       -- seconds
local PHASE2_CHARGE_COUNT = 5
local PHASE2_CHARGE_SPEED = 1    -- seconds per charge tween

-- Reward configuration
local REWARD_COINS = 300
local REWARD_SPELL = "party_explosion"
local REWARD_PET = "candy_dragon"

-- Active boss state per player
local activeBossFights: { [number]: { phase: number, bossModel: Model?, active: boolean } } = {}

-- Mini-boss compass positions (offsets from arena center)
local MINI_BOSS_OFFSETS = {
	Vector3.new(25, 8, 0),   -- East
	Vector3.new(-25, 8, 0),  -- West
	Vector3.new(0, 8, 25),   -- South
	Vector3.new(0, 8, -25),  -- North
}

-- Balloon barrage colors
local BARRAGE_COLORS = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(80, 180, 255),
	Color3.fromRGB(255, 220, 50),
	Color3.fromRGB(180, 100, 255),
	Color3.fromRGB(100, 255, 150),
	Color3.fromRGB(255, 150, 200),
	Color3.fromRGB(255, 165, 0),
	Color3.fromRGB(50, 200, 200),
	Color3.fromRGB(200, 200, 80),
	Color3.fromRGB(255, 100, 180),
}

--[[
	Creates a particle burst effect at the given position.

	@param position Vector3
	@param parent Instance
]]
local function createParticleBurst(position: Vector3, parent: Instance)
	local emitterPart = Instance.new("Part")
	emitterPart.Name = "BurstEffect"
	emitterPart.Size = Vector3.new(1, 1, 1)
	emitterPart.Position = position
	emitterPart.Anchored = true
	emitterPart.Transparency = 1
	emitterPart.CanCollide = false
	emitterPart.Parent = parent

	local particles = Instance.new("ParticleEmitter")
	particles.Rate = 0
	particles.Speed = NumberRange.new(20, 40)
	particles.Lifetime = NumberRange.new(0.5, 1.5)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 100, 150)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 200, 255)),
	})
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 2),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Parent = emitterPart

	-- Emit burst
	particles:Emit(50)

	-- Clean up after particles fade
	task.delay(2, function()
		if emitterPart and emitterPart.Parent then
			emitterPart:Destroy()
		end
	end)
end

--[[
	Creates a BillboardGui text display on a Part.

	@param text string
	@param position Vector3
	@param parent Instance
	@return Part
]]
local function createBillboardText(text: string, position: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = "BossText"
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.Parent = parent

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BossLabel"
	billboard.Size = UDim2.new(0, 400, 0, 60)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = part

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 0.2
	label.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 24
	label.Text = text
	label.TextScaled = true
	label.Parent = billboard

	local cornerRadius = Instance.new("UICorner")
	cornerRadius.CornerRadius = UDim.new(0, 8)
	cornerRadius.Parent = label

	return part
end

--[[
	Gets the player's character root position, or nil if unavailable.

	@param player Player
	@return Vector3?
]]
local function getPlayerPosition(player: Player): Vector3?
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		return rootPart.Position
	end
	return nil
end

--[[
	Phase 1: Balloon Barrage
	Boss floats above center and spawns balloons that fly toward the player.

	@param player Player
	@param arena Part
	@param bossModel Model
]]
local function runPhase1(player: Player, arena: Part, bossModel: Model)
	local arenaCenter = arena.Position + Vector3.new(0, 15, 0)

	-- Create the boss Part
	local boss = Instance.new("Part")
	boss.Name = "BalloonKing"
	boss.Shape = Enum.PartType.Ball
	boss.Size = BOSS_SIZE
	boss.Position = arenaCenter + Vector3.new(0, 15, 0)
	boss.Anchored = true
	boss.Material = Enum.Material.Neon
	boss.Color = BOSS_COLOR
	boss.CanCollide = false
	boss.Parent = bossModel

	local phaseText = createBillboardText("Phase 1: Balloon Barrage!", arenaCenter + Vector3.new(0, 30, 0), bossModel)

	-- Spawn 10 balloons that fly toward the player
	for i = 1, 10 do
		task.delay(i * 0.8, function()
			if not bossModel or not bossModel.Parent then return end

			local playerPos = getPlayerPosition(player)
			if not playerPos then return end

			-- Spawn balloon from random direction around boss
			local angle = math.random() * math.pi * 2
			local spawnOffset = Vector3.new(math.cos(angle) * 20, math.random(5, 15), math.sin(angle) * 20)
			local spawnPos = boss.Position + spawnOffset

			local balloon = Instance.new("Part")
			balloon.Name = "BarrageBalloon_" .. tostring(i)
			balloon.Shape = Enum.PartType.Ball
			balloon.Size = Vector3.new(4, 4, 4)
			balloon.Position = spawnPos
			balloon.Anchored = true
			balloon.Material = Enum.Material.Neon
			balloon.Color = BARRAGE_COLORS[i]
			balloon.CanCollide = false
			balloon.Parent = bossModel

			-- Tween toward player position
			local targetPos = playerPos
			local flyTween = TweenService:Create(balloon, TweenInfo.new(1.5, Enum.EasingStyle.Linear), {
				Position = targetPos,
			})
			flyTween:Play()

			-- Damage on touch
			balloon.Touched:Connect(function(hit)
				local character = hit.Parent
				local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
				if humanoid and humanoid.Health > 0 then
					humanoid:TakeDamage(10)
					if balloon and balloon.Parent then
						balloon:Destroy()
					end
				end
			end)

			-- Clean up after flying past
			flyTween.Completed:Connect(function()
				task.delay(0.5, function()
					if balloon and balloon.Parent then
						balloon:Destroy()
					end
				end)
			end)
		end)
	end

	-- Wait for phase duration
	task.wait(PHASE1_DURATION)

	-- Clean up phase text
	if phaseText and phaseText.Parent then
		phaseText:Destroy()
	end
end

--[[
	Phase 2: Ground Pound
	Boss drops to ground and charges at the player 5 times.

	@param player Player
	@param arena Part
	@param bossModel Model
]]
local function runPhase2(player: Player, arena: Part, bossModel: Model)
	local arenaCenter = arena.Position

	local boss = bossModel:FindFirstChild("BalloonKing")
	if not boss then return end

	local phaseText = createBillboardText("Phase 2: Ground Pound!", arenaCenter + Vector3.new(0, 30, 0), bossModel)

	-- Drop boss to ground level
	local dropTween = TweenService:Create(boss, TweenInfo.new(0.8, Enum.EasingStyle.Bounce), {
		Position = arenaCenter + Vector3.new(0, 8, 0),
	})
	dropTween:Play()
	dropTween.Completed:Wait()

	-- Create expanding ring effect
	local ring = Instance.new("Part")
	ring.Name = "GroundRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(1, 5, 5)
	ring.CFrame = CFrame.new(arenaCenter + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 50, 50)
	ring.Transparency = 0.5
	ring.CanCollide = false
	ring.Parent = bossModel

	local ringExpand = TweenService:Create(ring, TweenInfo.new(1, Enum.EasingStyle.Quad), {
		Size = Vector3.new(1, 60, 60),
		Transparency = 1,
	})
	ringExpand:Play()
	ringExpand.Completed:Connect(function()
		if ring and ring.Parent then
			ring:Destroy()
		end
	end)

	task.wait(1)

	-- 5 charges toward the player
	for i = 1, PHASE2_CHARGE_COUNT do
		if not bossModel or not bossModel.Parent then break end
		if not boss or not boss.Parent then break end

		local playerPos = getPlayerPosition(player)
		if not playerPos then
			task.wait(PHASE2_CHARGE_SPEED + 0.5)
			continue
		end

		-- Charge telegraph: flash red
		local flashTween = TweenService:Create(boss, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 1, true), {
			Color = Color3.fromRGB(255, 0, 0),
		})
		flashTween:Play()
		task.wait(0.6)

		-- Charge at player's last known position
		local targetPos = Vector3.new(playerPos.X, boss.Position.Y, playerPos.Z)
		local chargeTween = TweenService:Create(boss, TweenInfo.new(PHASE2_CHARGE_SPEED, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = targetPos,
		})
		chargeTween:Play()
		chargeTween.Completed:Wait()

		-- Damage nearby players on impact
		boss.Touched:Connect(function(hit)
			local character = hit.Parent
			local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
			if humanoid and humanoid.Health > 0 then
				humanoid:TakeDamage(15)
			end
		end)

		-- Brief pause between charges
		task.wait(1)

		-- Return to center
		local returnTween = TweenService:Create(boss, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			Position = arenaCenter + Vector3.new(0, 8, 0),
		})
		returnTween:Play()
		returnTween.Completed:Wait()

		task.wait(0.5)
	end

	-- Clean up phase text
	if phaseText and phaseText.Parent then
		phaseText:Destroy()
	end
end

--[[
	Phase 3: Final Stand
	Boss splits into 4 mini-bosses at compass points.
	Each has 3 HP and must be defeated via InteractEnemy event.

	@param player Player
	@param arena Part
	@param bossModel Model
]]
local function runPhase3(player: Player, arena: Part, bossModel: Model)
	local arenaCenter = arena.Position

	-- Remove main boss
	local boss = bossModel:FindFirstChild("BalloonKing")
	if boss then
		-- Split animation: shrink then destroy
		local shrinkTween = TweenService:Create(boss, TweenInfo.new(0.5), {
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
		})
		shrinkTween:Play()
		shrinkTween.Completed:Wait()
		boss:Destroy()
	end

	local phaseText = createBillboardText("Phase 3: Final Stand!", arenaCenter + Vector3.new(0, 30, 0), bossModel)

	local miniBossColors = {
		Color3.fromRGB(255, 80, 80),
		Color3.fromRGB(80, 120, 255),
		Color3.fromRGB(80, 255, 120),
		Color3.fromRGB(255, 200, 50),
	}

	local remainingMiniBosses = 4

	-- Setup InteractEnemy remote event listener
	local interactEvent = ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("InteractEnemy")
	if not interactEvent then
		-- Create the event if it does not exist
		local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
		if not eventsFolder then
			eventsFolder = Instance.new("Folder")
			eventsFolder.Name = "Events"
			eventsFolder.Parent = ReplicatedStorage
		end
		interactEvent = Instance.new("RemoteEvent")
		interactEvent.Name = "InteractEnemy"
		interactEvent.Parent = eventsFolder
	end

	-- Create 4 mini-bosses
	for i, offset in ipairs(MINI_BOSS_OFFSETS) do
		local miniBoss = Instance.new("Part")
		miniBoss.Name = "MiniBoss_" .. tostring(i)
		miniBoss.Shape = Enum.PartType.Ball
		miniBoss.Size = MINI_BOSS_SIZE
		miniBoss.Position = arenaCenter + offset
		miniBoss.Anchored = true
		miniBoss.Material = Enum.Material.Neon
		miniBoss.Color = miniBossColors[i]
		miniBoss.CanCollide = false
		miniBoss:SetAttribute("HP", MINI_BOSS_HP)
		miniBoss:SetAttribute("MiniBoss", true)
		miniBoss.Parent = bossModel

		-- Health billboard
		local hpBillboard = Instance.new("BillboardGui")
		hpBillboard.Name = "HPLabel"
		hpBillboard.Size = UDim2.new(0, 80, 0, 30)
		hpBillboard.StudsOffset = Vector3.new(0, 5, 0)
		hpBillboard.AlwaysOnTop = true
		hpBillboard.Parent = miniBoss

		local hpLabel = Instance.new("TextLabel")
		hpLabel.Name = "Text"
		hpLabel.Size = UDim2.new(1, 0, 1, 0)
		hpLabel.BackgroundTransparency = 0.3
		hpLabel.BackgroundColor3 = Color3.fromRGB(40, 20, 20)
		hpLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
		hpLabel.Font = Enum.Font.GothamBold
		hpLabel.TextSize = 18
		hpLabel.Text = "HP: " .. tostring(MINI_BOSS_HP)
		hpLabel.TextScaled = true
		hpLabel.Parent = hpBillboard

		local cornerRadius = Instance.new("UICorner")
		cornerRadius.CornerRadius = UDim.new(0, 6)
		cornerRadius.Parent = hpLabel

		-- Idle bobbing animation
		local bobTween = TweenService:Create(miniBoss, TweenInfo.new(
			1.5,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true
		), { Position = miniBoss.Position + Vector3.new(0, 3, 0) })
		bobTween:Play()
	end

	-- Listen for player attacks on mini-bosses
	local connection
	connection = interactEvent.OnServerEvent:Connect(function(attackingPlayer, targetName)
		if attackingPlayer ~= player then return end
		if not bossModel or not bossModel.Parent then
			connection:Disconnect()
			return
		end

		local target = bossModel:FindFirstChild(targetName)
		if not target or not target:GetAttribute("MiniBoss") then return end

		local currentHP = target:GetAttribute("HP")
		if not currentHP or currentHP <= 0 then return end

		currentHP -= 1
		target:SetAttribute("HP", currentHP)

		-- Flash white on hit
		local originalColor = target.Color
		target.Color = Color3.fromRGB(255, 255, 255)
		task.delay(0.15, function()
			if target and target.Parent then
				target.Color = originalColor
			end
		end)

		-- Update HP display
		local hpLabel = target:FindFirstChild("HPLabel")
		if hpLabel then
			local text = hpLabel:FindFirstChild("Text")
			if text then
				text.Text = "HP: " .. tostring(currentHP)
			end
		end

		if currentHP <= 0 then
			-- Defeat mini-boss with particle burst
			createParticleBurst(target.Position, bossModel)
			target:Destroy()

			remainingMiniBosses -= 1
		end
	end)

	-- Wait until all mini-bosses are defeated or timeout
	local elapsed = 0
	local maxWait = 120 -- 2 minute timeout
	while remainingMiniBosses > 0 and elapsed < maxWait do
		task.wait(0.5)
		elapsed += 0.5

		-- Also check directly in case events were missed
		local count = 0
		for _, child in ipairs(bossModel:GetChildren()) do
			if child:GetAttribute("MiniBoss") then
				count += 1
			end
		end
		remainingMiniBosses = count
	end

	connection:Disconnect()

	-- Clean up phase text
	if phaseText and phaseText.Parent then
		phaseText:Destroy()
	end
end

--[[
	Awards all boss defeat rewards to the player.

	@param player Player
	@param arena Part
	@param bossModel Model
]]
local function awardRewards(player: Player, arena: Part, bossModel: Model)
	local arenaCenter = arena.Position

	-- Particle celebration
	createParticleBurst(arenaCenter + Vector3.new(0, 10, 0), bossModel)
	createParticleBurst(arenaCenter + Vector3.new(15, 10, 0), bossModel)
	createParticleBurst(arenaCenter + Vector3.new(-15, 10, 0), bossModel)
	createParticleBurst(arenaCenter + Vector3.new(0, 10, 15), bossModel)
	createParticleBurst(arenaCenter + Vector3.new(0, 10, -15), bossModel)

	-- Victory message
	createBillboardText(
		"Congratulations! You saved the Balloon Party!",
		arenaCenter + Vector3.new(0, 25, 0),
		bossModel
	)

	-- Award coins
	if dataManager then
		local success, err = pcall(function()
			dataManager.updateData(player, "coinsBalance", function(current)
				return (current or 0) + REWARD_COINS
			end)
		end)
		if not success then
			warn("[BossManager] Failed to award coins: " .. tostring(err))
		end
	end

	-- Award spell
	if dataManager then
		pcall(function()
			dataManager.updateData(player, "purchasedItems", function(items)
				items = items or {}
				if not table.find(items, REWARD_SPELL) then
					table.insert(items, REWARD_SPELL)
				end
				return items
			end)
		end)
	end

	-- Award pet
	if dataManager then
		pcall(function()
			dataManager.updateData(player, "collectedPets", function(pets)
				pets = pets or {}
				if not table.find(pets, REWARD_PET) then
					table.insert(pets, REWARD_PET)
				end
				return pets
			end)
		end)
	end

	-- Unlock all levels
	if dataManager then
		pcall(function()
			dataManager.updateData(player, "unlockedLevel", function()
				return 5
			end)

			dataManager.updateData(player, "completedLevels", function(completed)
				completed = completed or {}
				for i = 1, 5 do
					local levelKey = "level_" .. tostring(i)
					if not table.find(completed, levelKey) then
						table.insert(completed, levelKey)
					end
				end
				return completed
			end)
		end)
	end

	-- Fire LevelComplete event to client
	local levelCompleteEvent = ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events:FindFirstChild("LevelComplete")
	if not levelCompleteEvent then
		local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
		if not eventsFolder then
			eventsFolder = Instance.new("Folder")
			eventsFolder.Name = "Events"
			eventsFolder.Parent = ReplicatedStorage
		end
		levelCompleteEvent = Instance.new("RemoteEvent")
		levelCompleteEvent.Name = "LevelComplete"
		levelCompleteEvent.Parent = eventsFolder
	end

	levelCompleteEvent:FireClient(player, {
		level = 5,
		rewards = {
			coins = REWARD_COINS,
			spell = REWARD_SPELL,
			pet = REWARD_PET,
			allLevelsUnlocked = true,
		},
	})
end

--[[
	Stores a reference to the DataManager module for reward persistence.

	@param dm table -- DataManager module
]]
function BossManager.init(dm)
	dataManager = dm
end

--[[
	Initiates the 3-phase boss fight for a player in the given arena.

	@param player Player
	@param arena Part -- The BossArena Part from Level5
]]
function BossManager.startBossFight(player: Player, arena: Part)
	local userId = player.UserId

	-- Prevent duplicate boss fights
	if activeBossFights[userId] and activeBossFights[userId].active then
		warn("[BossManager] Boss fight already active for " .. player.Name)
		return
	end

	-- Create boss model container
	local bossModel = Instance.new("Model")
	bossModel.Name = "BossFight_" .. player.Name
	bossModel.Parent = workspace

	activeBossFights[userId] = {
		phase = 1,
		bossModel = bossModel,
		active = true,
	}

	-- Run boss fight phases in a spawned thread
	task.spawn(function()
		local state = activeBossFights[userId]
		if not state then return end

		-- Phase 1: Balloon Barrage
		state.phase = 1
		runPhase1(player, arena, bossModel)

		-- Check if fight was cancelled
		if not state.active then return end

		-- Phase 2: Ground Pound
		state.phase = 2
		task.wait(1.5) -- Brief pause between phases
		runPhase2(player, arena, bossModel)

		-- Check if fight was cancelled
		if not state.active then return end

		-- Phase 3: Final Stand
		state.phase = 3
		task.wait(1.5)
		runPhase3(player, arena, bossModel)

		-- Check if fight was cancelled
		if not state.active then return end

		-- Boss defeated - award rewards
		task.wait(1)
		awardRewards(player, arena, bossModel)

		-- Mark fight as complete
		state.active = false

		-- Clean up boss model after a delay so player can see the victory
		task.delay(10, function()
			if bossModel and bossModel.Parent then
				bossModel:Destroy()
			end
			activeBossFights[userId] = nil
		end)
	end)
end

return BossManager
