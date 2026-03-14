--[[
	SpellController (Client)
	Arthur and the Magical World

	Handles spell selection, input binding, casting logic,
	client-side VFX, and cooldown tracking.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

-- Modules
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpellModule = require(Modules:WaitForChild("SpellModule"))
local EventSetup = require(Modules:WaitForChild("EventSetup"))

-- Player references
local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- Remote events
local CastSpellEvent = EventSetup.getEvent("CastSpell")
local SpellUnlockedEvent = EventSetup.getEvent("SpellUnlocked")
local GetPlayerData = EventSetup.getFunction("GetPlayerData")

-- State
local selectedSlot: number = 1
local cooldowns: { [number]: number } = {} -- slot -> end time (os.clock)
local unlockedSpells: { string } = { "magic_shield" } -- default unlocked
local candyLightActive: boolean = false
local isGamepad: boolean = false

-- BindableEvent for UI communication
local SpellEvents = Instance.new("Folder")
SpellEvents.Name = "SpellEvents"
SpellEvents.Parent = player

local SlotChanged = Instance.new("BindableEvent")
SlotChanged.Name = "SlotChanged"
SlotChanged.Parent = SpellEvents

local CooldownStarted = Instance.new("BindableEvent")
CooldownStarted.Name = "CooldownStarted"
CooldownStarted.Parent = SpellEvents

local SpellCastRequested = Instance.new("BindableEvent")
SpellCastRequested.Name = "SpellCastRequested"
SpellCastRequested.Parent = SpellEvents

--------------------------------------------------------------------------------
-- Utility
--------------------------------------------------------------------------------

--[[
	Returns the character and HumanoidRootPart, or nil if unavailable.
]]
local function getCharacterParts(): (Model?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return character, rootPart
end

--[[
	Checks if the given slot is currently on cooldown.

	@param slot number -- The spell slot to check
	@return boolean -- True if the spell is still cooling down
]]
local function isOnCooldown(slot: number): boolean
	local endTime = cooldowns[slot]
	if endTime and os.clock() < endTime then
		return true
	end
	return false
end

--[[
	Returns remaining cooldown seconds for a slot, or 0 if ready.

	@param slot number -- The spell slot to check
	@return number -- Seconds remaining
]]
local function getCooldownRemaining(slot: number): number
	local endTime = cooldowns[slot]
	if endTime then
		local remaining = endTime - os.clock()
		if remaining > 0 then
			return remaining
		end
	end
	return 0
end

--[[
	Checks if a spell ID is in the unlocked list.

	@param spellId string -- The spell ID to check
	@return boolean
]]
local function isUnlocked(spellId: string): boolean
	return SpellModule.isSpellUnlocked(spellId, unlockedSpells)
end

--------------------------------------------------------------------------------
-- VFX Functions
--------------------------------------------------------------------------------

--[[
	Magic Shield: Blue ForceField-like sphere around character for 3 seconds.
]]
local function vfxMagicShield()
	local character, rootPart = getCharacterParts()
	if not character or not rootPart then return end

	-- Create a translucent blue sphere
	local shield = Instance.new("Part")
	shield.Name = "MagicShield_VFX"
	shield.Shape = Enum.PartType.Ball
	shield.Size = Vector3.new(10, 10, 10)
	shield.Anchored = false
	shield.CanCollide = false
	shield.Transparency = 0.6
	shield.Color = Color3.fromRGB(70, 130, 230)
	shield.Material = Enum.Material.ForceField
	shield.CastShadow = false
	shield.Parent = character

	-- Weld to root part
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = rootPart
	weld.Part1 = shield
	weld.Parent = shield
	shield.CFrame = rootPart.CFrame

	-- Add glow
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(70, 130, 230)
	light.Range = 15
	light.Brightness = 1.5
	light.Parent = shield

	-- Fade in
	shield.Transparency = 1
	local fadeIn = TweenService:Create(shield, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 0.6,
	})
	fadeIn:Play()

	-- Remove after 3 seconds with fade out
	task.delay(2.5, function()
		if shield and shield.Parent then
			local fadeOut = TweenService:Create(shield, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 1,
			})
			fadeOut:Play()
			fadeOut.Completed:Connect(function()
				shield:Destroy()
			end)
		end
	end)

	Debris:AddItem(shield, 4)
end

--[[
	Colorful Burst: Expanding colorful ring from character.
]]
local function vfxColorfulBurst()
	local character, rootPart = getCharacterParts()
	if not character or not rootPart then return end

	local ring = Instance.new("Part")
	ring.Name = "ColorfulBurst_VFX"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.Anchored = true
	ring.CanCollide = false
	ring.Transparency = 0.3
	ring.Color = Color3.fromRGB(255, 105, 180)
	ring.Material = Enum.Material.Neon
	ring.CastShadow = false
	ring.CFrame = rootPart.CFrame * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	-- Add particles
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 105, 180)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(135, 206, 250)),
	})
	particles.Lifetime = NumberRange.new(0.3, 0.6)
	particles.Rate = 200
	particles.Speed = NumberRange.new(10, 20)
	particles.SpreadAngle = Vector2.new(360, 360)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Parent = ring

	-- Expand ring
	local expandTween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, 30, 30),
		Transparency = 1,
	})
	expandTween:Play()

	task.delay(0.3, function()
		particles.Enabled = false
	end)

	Debris:AddItem(ring, 1.5)
end

--[[
	Invisibility: Fade character transparency to 0.8 for 4 seconds.
]]
local function vfxInvisibility()
	local character = getCharacterParts()
	if not character then return end

	local originalTransparencies: { [BasePart]: number } = {}

	-- Fade all parts to near-invisible
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			originalTransparencies[part] = part.Transparency
			TweenService:Create(part, TweenInfo.new(0.5), {
				Transparency = 0.8,
			}):Play()
		end
	end

	-- Sparkle effect
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(Color3.fromRGB(135, 206, 250))
	sparkle.Lifetime = NumberRange.new(0.5, 1)
	sparkle.Rate = 30
	sparkle.Speed = NumberRange.new(1, 3)
	sparkle.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkle.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		sparkle.Parent = rootPart
	end

	-- Restore after 4 seconds
	task.delay(4, function()
		if sparkle and sparkle.Parent then
			sparkle:Destroy()
		end

		for part, originalTransparency in pairs(originalTransparencies) do
			if part and part.Parent then
				TweenService:Create(part, TweenInfo.new(0.5), {
					Transparency = originalTransparency,
				}):Play()
			end
		end
	end)
end

--[[
	Candy Light: Toggle a PointLight on the character (yellow, range 30).
]]
local function vfxCandyLight()
	local character, rootPart = getCharacterParts()
	if not character or not rootPart then return end

	local existingLight = rootPart:FindFirstChild("CandyLight_VFX")

	if candyLightActive and existingLight then
		-- Turn off: fade out and remove
		candyLightActive = false
		local light = existingLight :: PointLight
		TweenService:Create(light, TweenInfo.new(0.3), {
			Brightness = 0,
		}):Play()
		task.delay(0.3, function()
			if existingLight and existingLight.Parent then
				existingLight:Destroy()
			end
		end)
	else
		-- Turn on: create light with fade in
		candyLightActive = true
		local light = Instance.new("PointLight")
		light.Name = "CandyLight_VFX"
		light.Color = Color3.fromRGB(255, 215, 0)
		light.Range = 30
		light.Brightness = 0
		light.Parent = rootPart

		TweenService:Create(light, TweenInfo.new(0.3), {
			Brightness = 2,
		}):Play()

		-- Small glow part around character
		local glow = Instance.new("Part")
		glow.Name = "CandyLight_Glow"
		glow.Shape = Enum.PartType.Ball
		glow.Size = Vector3.new(2, 2, 2)
		glow.Anchored = false
		glow.CanCollide = false
		glow.Transparency = 0.7
		glow.Color = Color3.fromRGB(255, 215, 0)
		glow.Material = Enum.Material.Neon
		glow.CastShadow = false
		glow.Parent = character

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = rootPart
		weld.Part1 = glow
		weld.Parent = glow
		glow.CFrame = rootPart.CFrame
	end
end

--[[
	Cloud Wings: Add gentle upward BodyVelocity for 5 seconds.
]]
local function vfxCloudWings()
	local character, rootPart = getCharacterParts()
	if not character or not rootPart then return end

	-- Create upward body velocity for gliding
	local bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.Name = "CloudWings_VFX"
	bodyVelocity.Velocity = Vector3.new(0, 12, 0)
	bodyVelocity.MaxForce = Vector3.new(0, 5000, 0)
	bodyVelocity.P = 1250
	bodyVelocity.Parent = rootPart

	-- Cloud particles on each side
	local cloudParticles = Instance.new("ParticleEmitter")
	cloudParticles.Name = "CloudWings_Particles"
	cloudParticles.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	cloudParticles.Lifetime = NumberRange.new(0.5, 1.5)
	cloudParticles.Rate = 40
	cloudParticles.Speed = NumberRange.new(2, 5)
	cloudParticles.SpreadAngle = Vector2.new(60, 60)
	cloudParticles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 2),
		NumberSequenceKeypoint.new(1, 0),
	})
	cloudParticles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloudParticles.Parent = rootPart

	-- Remove after 5 seconds with gradual slowdown
	task.delay(4, function()
		if bodyVelocity and bodyVelocity.Parent then
			TweenService:Create(bodyVelocity, TweenInfo.new(1), {
				Velocity = Vector3.new(0, 0, 0),
			}):Play()
		end
		if cloudParticles and cloudParticles.Parent then
			cloudParticles.Enabled = false
		end
	end)

	Debris:AddItem(bodyVelocity, 5.5)
	Debris:AddItem(cloudParticles, 6)
end

--[[
	Party Explosion: Large golden expanding sphere + particles.
]]
local function vfxPartyExplosion()
	local character, rootPart = getCharacterParts()
	if not character or not rootPart then return end

	-- Golden explosion sphere
	local sphere = Instance.new("Part")
	sphere.Name = "PartyExplosion_VFX"
	sphere.Shape = Enum.PartType.Ball
	sphere.Size = Vector3.new(2, 2, 2)
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.Transparency = 0.3
	sphere.Color = Color3.fromRGB(255, 215, 0)
	sphere.Material = Enum.Material.Neon
	sphere.CastShadow = false
	sphere.CFrame = rootPart.CFrame
	sphere.Parent = workspace

	-- Bright flash light
	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromRGB(255, 215, 0)
	flash.Range = 60
	flash.Brightness = 5
	flash.Parent = sphere

	-- Confetti particles
	local confetti = Instance.new("ParticleEmitter")
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0, 255, 100)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(0, 150, 255)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(200, 50, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 105, 180)),
	})
	confetti.Lifetime = NumberRange.new(1, 3)
	confetti.Rate = 500
	confetti.Speed = NumberRange.new(20, 40)
	confetti.SpreadAngle = Vector2.new(360, 360)
	confetti.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	confetti.RotSpeed = NumberRange.new(-180, 180)
	confetti.Parent = sphere

	-- Expand and fade
	local expandTween = TweenService:Create(sphere, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(50, 50, 50),
		Transparency = 1,
	})
	expandTween:Play()

	-- Fade flash
	TweenService:Create(flash, TweenInfo.new(1.5), {
		Brightness = 0,
	}):Play()

	task.delay(0.5, function()
		confetti.Enabled = false
	end)

	Debris:AddItem(sphere, 4)
end

-- VFX dispatch table
local VFX_HANDLERS: { [string]: () -> () } = {
	magic_shield = vfxMagicShield,
	colorful_burst = vfxColorfulBurst,
	invisibility = vfxInvisibility,
	candy_light = vfxCandyLight,
	cloud_wings = vfxCloudWings,
	party_explosion = vfxPartyExplosion,
}

--------------------------------------------------------------------------------
-- Spell Casting
--------------------------------------------------------------------------------

--[[
	Selects a spell slot (1-6).

	@param slot number -- The slot number to select
]]
local function selectSlot(slot: number)
	if slot < 1 or slot > 6 then return end
	selectedSlot = slot
	SlotChanged:Fire(selectedSlot)
end

--[[
	Attempts to cast the spell in the currently selected slot.
	Validates unlock status and cooldown before firing the server event.
	Plays client-side VFX on success.

	@param targetPos Vector3? -- Optional target position (mouse hit or character pos)
]]
local function castSpell(targetPos: Vector3?)
	local spellConfig = SpellModule.getSpellBySlot(selectedSlot)
	if not spellConfig then
		return
	end

	-- Check if spell is unlocked
	if not isUnlocked(spellConfig.id) then
		return
	end

	-- Check cooldown
	if isOnCooldown(selectedSlot) then
		return
	end

	-- Determine target position
	local castTarget = targetPos
	if not castTarget then
		local _, rootPart = getCharacterParts()
		if rootPart then
			castTarget = rootPart.Position
		else
			return
		end
	end

	-- Start cooldown (candy_light toggle has short cooldown too)
	local cooldownDuration = spellConfig.cooldown
	cooldowns[selectedSlot] = os.clock() + cooldownDuration
	CooldownStarted:Fire(selectedSlot, cooldownDuration)

	-- Fire server event
	CastSpellEvent:FireServer({
		spellId = spellConfig.id,
		targetPos = castTarget,
	})

	-- Play client-side VFX
	local vfxHandler = VFX_HANDLERS[spellConfig.id]
	if vfxHandler then
		task.spawn(vfxHandler)
	end
end

--------------------------------------------------------------------------------
-- Gamepad Detection
--------------------------------------------------------------------------------

--[[
	Updates the isGamepad flag based on the last input type.
]]
local function updateInputMode(lastInputType: Enum.UserInputType)
	isGamepad = (
		lastInputType == Enum.UserInputType.Gamepad1
		or lastInputType == Enum.UserInputType.Gamepad2
		or lastInputType == Enum.UserInputType.Gamepad3
		or lastInputType == Enum.UserInputType.Gamepad4
	)
end

UserInputService.LastInputTypeChanged:Connect(updateInputMode)

-- Check initial input type
updateInputMode(UserInputService:GetLastInputType())

--------------------------------------------------------------------------------
-- Input Handling
--------------------------------------------------------------------------------

--[[
	Handles keyboard and gamepad input for spell selection and casting.
]]
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end

	-- PC: Number keys 1-6 to select spell slot
	local keyToSlot: { [Enum.KeyCode]: number } = {
		[Enum.KeyCode.One] = 1,
		[Enum.KeyCode.Two] = 2,
		[Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4,
		[Enum.KeyCode.Five] = 5,
		[Enum.KeyCode.Six] = 6,
	}

	local slot = keyToSlot[input.KeyCode]
	if slot then
		selectSlot(slot)
		return
	end

	-- PC: Left-click to cast at mouse position
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local targetPos = mouse.Hit and mouse.Hit.Position or nil
		castSpell(targetPos)
		return
	end

	-- Gamepad: RB (ButtonR1) to cycle spells forward
	if input.KeyCode == Enum.KeyCode.ButtonR1 then
		local nextSlot = selectedSlot + 1
		if nextSlot > 6 then
			nextSlot = 1
		end
		selectSlot(nextSlot)
		return
	end

	-- Gamepad: RT (ButtonR2) to cast
	if input.KeyCode == Enum.KeyCode.ButtonR2 then
		castSpell(nil)
		return
	end
end)

--------------------------------------------------------------------------------
-- Listen for Mobile UI Cast Requests
--------------------------------------------------------------------------------

--[[
	The UIController fires SpellCastRequested when a mobile user taps a spell button.
	This allows the SpellBar buttons to trigger casts without direct module access.
]]
SpellCastRequested.Event:Connect(function(slot: number)
	selectSlot(slot)
	castSpell(nil)
end)

--------------------------------------------------------------------------------
-- Server Events
--------------------------------------------------------------------------------

--[[
	Listen for newly unlocked spells from the server
	and add them to the local cache.
]]
SpellUnlockedEvent.OnClientEvent:Connect(function(spellId: string)
	-- Add to unlocked list if not already there
	if not isUnlocked(spellId) then
		table.insert(unlockedSpells, spellId)
	end
end)

--------------------------------------------------------------------------------
-- Initialization
--------------------------------------------------------------------------------

--[[
	Fetch initial player data to populate the unlocked spells list.
]]
local function initialize()
	-- Request player data from server
	local success, data = pcall(function()
		return GetPlayerData:InvokeServer()
	end)

	if success and data then
		-- Update unlocked spells from saved data
		if data.unlockedSpells and type(data.unlockedSpells) == "table" then
			unlockedSpells = data.unlockedSpells
			-- Ensure default spell is always included
			if not isUnlocked("magic_shield") then
				table.insert(unlockedSpells, "magic_shield")
			end
		end
	end

	print("[SpellController] Initialized with", #unlockedSpells, "unlocked spells")
end

task.spawn(initialize)

-- Expose values for other client scripts via shared table on player
local controller = {}
controller.getSelectedSlot = function(): number
	return selectedSlot
end
controller.castSpell = castSpell
controller.selectSlot = selectSlot
controller.isOnCooldown = isOnCooldown
controller.getCooldownRemaining = getCooldownRemaining
controller.isUnlocked = isUnlocked

-- Store on a ModuleScript-like value attribute for UIController
-- The UIController will use BindableEvents in SpellEvents folder instead

print("[SpellController] Client spell controller loaded")
