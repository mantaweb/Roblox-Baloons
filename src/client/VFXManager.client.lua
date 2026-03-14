--[[
	VFXManager (Client)
	Arthur and the Magical World

	Manages all visual effects: spell enhancements, coin collection,
	enemy defeat, level transitions, checkpoint activation, boss fight
	sequences, and ambient per-level particles.

	Listens to events from ReplicatedStorage.Events and exposes a
	VFXManager table with callable functions for other client scripts.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Modules
local Modules = ReplicatedStorage:WaitForChild("Modules")
local EventSetup = require(Modules:WaitForChild("EventSetup"))

-- Player references
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

--------------------------------------------------------------------------------
-- VFXManager Table
--------------------------------------------------------------------------------

local VFXManager = {}

--------------------------------------------------------------------------------
-- Screen GUI Setup (for fade, flash, vignette overlays)
--------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VFXOverlay"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 100
screenGui.Parent = playerGui

-- Fade overlay (black rectangle for transitions)
local fadeFrame = Instance.new("Frame")
fadeFrame.Name = "FadeOverlay"
fadeFrame.Size = UDim2.new(1, 0, 1, 0)
fadeFrame.Position = UDim2.new(0, 0, 0, 0)
fadeFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
fadeFrame.BackgroundTransparency = 1
fadeFrame.BorderSizePixel = 0
fadeFrame.ZIndex = 10
fadeFrame.Parent = screenGui

-- Flash overlay (white rectangle for burst effects)
local flashFrame = Instance.new("Frame")
flashFrame.Name = "FlashOverlay"
flashFrame.Size = UDim2.new(1, 0, 1, 0)
flashFrame.Position = UDim2.new(0, 0, 0, 0)
flashFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.ZIndex = 11
flashFrame.Parent = screenGui

-- Vignette overlay (dark edges for boss fights)
local vignetteFrame = Instance.new("Frame")
vignetteFrame.Name = "VignetteOverlay"
vignetteFrame.Size = UDim2.new(1, 0, 1, 0)
vignetteFrame.Position = UDim2.new(0, 0, 0, 0)
vignetteFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
vignetteFrame.BackgroundTransparency = 1
vignetteFrame.BorderSizePixel = 0
vignetteFrame.ZIndex = 9
vignetteFrame.Parent = screenGui

-- Level name label (centered text for transitions)
local levelLabel = Instance.new("TextLabel")
levelLabel.Name = "LevelNameLabel"
levelLabel.Size = UDim2.new(0.8, 0, 0.15, 0)
levelLabel.Position = UDim2.new(0.1, 0, 0.425, 0)
levelLabel.BackgroundTransparency = 1
levelLabel.Font = Enum.Font.GothamBold
levelLabel.TextColor3 = Color3.fromRGB(245, 245, 250)
levelLabel.TextScaled = true
levelLabel.TextTransparency = 1
levelLabel.Text = ""
levelLabel.ZIndex = 12
levelLabel.Parent = screenGui

--------------------------------------------------------------------------------
-- Utility
--------------------------------------------------------------------------------

--[[
	Returns the local player's character and HumanoidRootPart.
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
	Creates a simple ParticleEmitter with common defaults and attaches it
	to the given parent. Returns the emitter for further customization.

	@param parent Instance -- The parent to attach the emitter to
	@param config table -- Configuration overrides
	@return ParticleEmitter
]]
local function createParticleEmitter(parent: Instance, config: {
	Color: ColorSequence?,
	Lifetime: NumberRange?,
	Rate: number?,
	Speed: NumberRange?,
	SpreadAngle: Vector2?,
	Size: NumberSequence?,
	Transparency: NumberSequence?,
	RotSpeed: NumberRange?,
	Drag: number?,
	Enabled: boolean?,
}): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = config.Color or ColorSequence.new(Color3.new(1, 1, 1))
	emitter.Lifetime = config.Lifetime or NumberRange.new(0.5, 1.0)
	emitter.Rate = config.Rate or 30
	emitter.Speed = config.Speed or NumberRange.new(2, 5)
	emitter.SpreadAngle = config.SpreadAngle or Vector2.new(30, 30)
	emitter.Size = config.Size or NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = config.Transparency or NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	if config.RotSpeed then
		emitter.RotSpeed = config.RotSpeed
	end
	if config.Drag then
		emitter.Drag = config.Drag
	end
	if config.Enabled ~= nil then
		emitter.Enabled = config.Enabled
	end
	emitter.Parent = parent
	return emitter
end

--------------------------------------------------------------------------------
-- Camera Shake
--------------------------------------------------------------------------------

local shakeIntensity: number = 0
local shakeDuration: number = 0
local shakeTimer: number = 0

--[[
	Triggers a camera shake effect.

	@param intensity number -- Max offset in studs
	@param duration number -- Duration in seconds
]]
local function startCameraShake(intensity: number, duration: number)
	shakeIntensity = intensity
	shakeDuration = duration
	shakeTimer = 0
end

-- Camera shake RenderStepped connection
RunService.RenderStepped:Connect(function(deltaTime: number)
	if shakeDuration <= 0 then
		return
	end

	shakeTimer += deltaTime
	if shakeTimer >= shakeDuration then
		shakeDuration = 0
		shakeIntensity = 0
		return
	end

	-- Decay intensity over time
	local progress = shakeTimer / shakeDuration
	local currentIntensity = shakeIntensity * (1 - progress)

	local offsetX = (math.random() - 0.5) * 2 * currentIntensity
	local offsetY = (math.random() - 0.5) * 2 * currentIntensity
	local offsetZ = (math.random() - 0.5) * 2 * currentIntensity * 0.3

	camera.CFrame = camera.CFrame * CFrame.new(offsetX, offsetY, offsetZ)
end)

--------------------------------------------------------------------------------
-- Screen Effect Helpers
--------------------------------------------------------------------------------

--[[
	Flashes the screen white (or a given color) briefly.

	@param color Color3? -- Flash color, defaults to white
	@param duration number? -- Duration in seconds, defaults to 0.3
]]
local function screenFlash(color: Color3?, duration: number?)
	local flashColor = color or Color3.fromRGB(255, 255, 255)
	local flashDur = duration or 0.3

	flashFrame.BackgroundColor3 = flashColor
	flashFrame.BackgroundTransparency = 0.3

	local fadeOut = TweenService:Create(flashFrame, TweenInfo.new(flashDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	})
	fadeOut:Play()
end

--[[
	Fades the screen to black over the given duration.

	@param duration number -- Fade duration in seconds
	@return Tween -- The playing tween (for waiting on completion)
]]
local function fadeToBlack(duration: number)
	fadeFrame.BackgroundTransparency = 1
	local tween = TweenService:Create(fadeFrame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		BackgroundTransparency = 0,
	})
	tween:Play()
	return tween
end

--[[
	Fades the screen from black to clear over the given duration.

	@param duration number -- Fade duration in seconds
	@return Tween -- The playing tween
]]
local function fadeFromBlack(duration: number)
	fadeFrame.BackgroundTransparency = 0
	local tween = TweenService:Create(fadeFrame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		BackgroundTransparency = 1,
	})
	tween:Play()
	return tween
end

--[[
	Shows or hides a dark vignette overlay.

	@param show boolean -- Whether to show or hide
	@param duration number? -- Transition duration
]]
local function setVignette(show: boolean, duration: number?)
	local dur = duration or 0.5
	local targetTransparency = show and 0.4 or 1
	TweenService:Create(vignetteFrame, TweenInfo.new(dur, Enum.EasingStyle.Quad), {
		BackgroundTransparency = targetTransparency,
	}):Play()
end

--------------------------------------------------------------------------------
-- 1. Spell VFX (Enhanced)
--------------------------------------------------------------------------------

--[[
	Magic Shield: Blue particle ring swirling around the player with sparkles.

	@param character Model -- The character to apply the effect to
]]
function VFXManager.playMagicShield(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Swirling ring attachment
	local ringAttachment = Instance.new("Attachment")
	ringAttachment.Name = "ShieldRing_VFX"
	ringAttachment.Parent = rootPart

	-- Blue swirling ring particles
	local ringEmitter = createParticleEmitter(ringAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(50, 120, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 180, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 120, 255)),
		}),
		Lifetime = NumberRange.new(0.6, 1.0),
		Rate = 60,
		Speed = NumberRange.new(8, 12),
		SpreadAngle = Vector2.new(0, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.5, 0.7),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.7, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	ringEmitter.Rotation = NumberRange.new(0, 360)
	ringEmitter.RotSpeed = NumberRange.new(-200, 200)

	-- Sparkle particles floating upward
	local sparkleEmitter = createParticleEmitter(ringAttachment, {
		Color = ColorSequence.new(Color3.fromRGB(180, 220, 255)),
		Lifetime = NumberRange.new(0.4, 0.8),
		Rate = 25,
		Speed = NumberRange.new(3, 6),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	sparkleEmitter.LightEmission = 1

	-- Blue point light
	local light = Instance.new("PointLight")
	light.Name = "ShieldLight_VFX"
	light.Color = Color3.fromRGB(70, 130, 230)
	light.Range = 18
	light.Brightness = 0
	light.Parent = rootPart

	TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 2 }):Play()

	-- Disable emitters before cleanup so trailing particles finish
	task.delay(2.5, function()
		ringEmitter.Enabled = false
		sparkleEmitter.Enabled = false
		TweenService:Create(light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	end)

	Debris:AddItem(ringAttachment, 4)
	Debris:AddItem(light, 4)
end

--[[
	Colorful Burst: Rainbow particle explosion outward with a screen flash.

	@param character Model -- The character casting the spell
]]
function VFXManager.playColorfulBurst(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Screen flash
	screenFlash(Color3.fromRGB(255, 180, 220), 0.25)

	-- Burst attachment
	local burstAttachment = Instance.new("Attachment")
	burstAttachment.Name = "ColorBurst_VFX"
	burstAttachment.Parent = rootPart

	-- Rainbow explosion particles
	local burstEmitter = createParticleEmitter(burstAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 80)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 165, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 220, 100)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 150, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(160, 50, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 60, 180)),
		}),
		Lifetime = NumberRange.new(0.5, 1.2),
		Rate = 300,
		Speed = NumberRange.new(15, 30),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.3, 0.8),
			NumberSequenceKeypoint.new(1, 0),
		}),
		RotSpeed = NumberRange.new(-200, 200),
		Drag = 3,
	})
	burstEmitter.LightEmission = 0.8

	-- Bright burst light
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 220)
	light.Range = 40
	light.Brightness = 4
	light.Parent = rootPart

	TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 0 }):Play()

	-- Short burst
	task.delay(0.15, function()
		burstEmitter.Enabled = false
	end)

	Debris:AddItem(burstAttachment, 2)
	Debris:AddItem(light, 1)
end

--[[
	Invisibility: Shimmer dissolve with character parts fading out
	and sparkle particles.

	@param character Model -- The character becoming invisible
]]
function VFXManager.playInvisibility(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Shimmer sparkles during dissolve
	local shimmerAttachment = Instance.new("Attachment")
	shimmerAttachment.Name = "Invisibility_VFX"
	shimmerAttachment.Parent = rootPart

	local shimmerEmitter = createParticleEmitter(shimmerAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 220, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 240, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 200, 255)),
		}),
		Lifetime = NumberRange.new(0.3, 0.7),
		Rate = 50,
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	shimmerEmitter.LightEmission = 1

	-- Tween character parts to transparent with sparkle trail
	local originalTransparencies: { [BasePart]: number } = {}
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			originalTransparencies[part] = part.Transparency
			TweenService:Create(part, TweenInfo.new(0.6, Enum.EasingStyle.Sine), {
				Transparency = 0.85,
			}):Play()
		end
	end

	-- Restore after 4 seconds
	task.delay(3.5, function()
		shimmerEmitter.Enabled = false
	end)

	task.delay(4, function()
		for part, originalTransparency in pairs(originalTransparencies) do
			if part and part.Parent then
				TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
					Transparency = originalTransparency,
				}):Play()
			end
		end
	end)

	Debris:AddItem(shimmerAttachment, 5)
end

--[[
	Candy Light: Warm glow aura with floating light particles.

	@param character Model -- The character toggling the light
]]
function VFXManager.playCandyLight(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Check if already active and toggle off
	local existing = rootPart:FindFirstChild("CandyLightAura_VFX")
	if existing then
		local light = rootPart:FindFirstChild("CandyAuraLight_VFX")
		if light then
			TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 0 }):Play()
			Debris:AddItem(light, 0.4)
		end
		existing:Destroy()
		return
	end

	-- Warm floating particles
	local auraAttachment = Instance.new("Attachment")
	auraAttachment.Name = "CandyLightAura_VFX"
	auraAttachment.Parent = rootPart

	createParticleEmitter(auraAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 100)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 200, 50)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 30)),
		}),
		Lifetime = NumberRange.new(0.8, 1.5),
		Rate = 20,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.4, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}).LightEmission = 1

	-- Warm point light
	local auraLight = Instance.new("PointLight")
	auraLight.Name = "CandyAuraLight_VFX"
	auraLight.Color = Color3.fromRGB(255, 215, 80)
	auraLight.Range = 25
	auraLight.Brightness = 0
	auraLight.Parent = rootPart

	TweenService:Create(auraLight, TweenInfo.new(0.4), { Brightness = 1.8 }):Play()
end

--[[
	Cloud Wings: Cloud trail particles behind the player with feather particles.

	@param character Model -- The character using cloud wings
]]
function VFXManager.playCloudWings(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Cloud trail attachment
	local trailAttachment = Instance.new("Attachment")
	trailAttachment.Name = "CloudTrail_VFX"
	trailAttachment.Parent = rootPart

	-- Cloud puff trail
	local cloudEmitter = createParticleEmitter(trailAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 248, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 235, 250)),
		}),
		Lifetime = NumberRange.new(0.8, 1.8),
		Rate = 35,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(45, 45),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.3, 1.5),
			NumberSequenceKeypoint.new(1, 0.3),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Drag = 2,
	})
	cloudEmitter.Acceleration = Vector3.new(0, -1, 0)

	-- Feather sparkle particles
	local featherEmitter = createParticleEmitter(trailAttachment, {
		Color = ColorSequence.new(Color3.fromRGB(200, 225, 245)),
		Lifetime = NumberRange.new(0.5, 1.2),
		Rate = 15,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(90, 90),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
		RotSpeed = NumberRange.new(-120, 120),
	})
	featherEmitter.LightEmission = 0.6

	-- Disable after 4.5 seconds, destroy after particles finish
	task.delay(4.5, function()
		cloudEmitter.Enabled = false
		featherEmitter.Enabled = false
	end)

	Debris:AddItem(trailAttachment, 7)
end

--[[
	Party Explosion: Massive confetti burst, golden light rays, and screen shake.

	@param character Model -- The character casting the ultimate
]]
function VFXManager.playPartyExplosion(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then return end

	-- Screen shake
	startCameraShake(1.2, 0.6)

	-- Screen flash (golden)
	screenFlash(Color3.fromRGB(255, 215, 0), 0.4)

	-- Confetti burst attachment
	local confettiAttachment = Instance.new("Attachment")
	confettiAttachment.Name = "PartyConfetti_VFX"
	confettiAttachment.Parent = rootPart

	-- Massive confetti
	local confettiEmitter = createParticleEmitter(confettiAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 50)),
			ColorSequenceKeypoint.new(0.15, Color3.fromRGB(255, 165, 0)),
			ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 200, 100)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(0, 120, 255)),
			ColorSequenceKeypoint.new(0.85, Color3.fromRGB(180, 50, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 100, 200)),
		}),
		Lifetime = NumberRange.new(1.5, 3.0),
		Rate = 400,
		Speed = NumberRange.new(25, 50),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.5, 0.8),
			NumberSequenceKeypoint.new(1, 0.2),
		}),
		RotSpeed = NumberRange.new(-300, 300),
		Drag = 4,
	})
	confettiEmitter.Acceleration = Vector3.new(0, -15, 0)

	-- Golden light rays
	local rayLight = Instance.new("PointLight")
	rayLight.Name = "PartyLight_VFX"
	rayLight.Color = Color3.fromRGB(255, 215, 0)
	rayLight.Range = 60
	rayLight.Brightness = 6
	rayLight.Parent = rootPart

	-- Golden glow particles rising up
	local glowEmitter = createParticleEmitter(confettiAttachment, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 100)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 50)),
		}),
		Lifetime = NumberRange.new(0.5, 1.0),
		Rate = 60,
		Speed = NumberRange.new(10, 20),
		SpreadAngle = Vector2.new(60, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	glowEmitter.LightEmission = 1

	-- Short burst then fade
	task.delay(0.3, function()
		confettiEmitter.Enabled = false
		glowEmitter.Enabled = false
	end)

	TweenService:Create(rayLight, TweenInfo.new(1.5, Enum.EasingStyle.Quad), {
		Brightness = 0,
	}):Play()

	Debris:AddItem(confettiAttachment, 4)
	Debris:AddItem(rayLight, 2)
end

--------------------------------------------------------------------------------
-- Spell VFX Dispatch
--------------------------------------------------------------------------------

--[[
	Plays the enhanced VFX for the given spell ID on the given character.

	@param spellId string -- The spell identifier
	@param character Model -- The character model
]]
function VFXManager.playSpellCast(spellId: string, character: Model)
	local handlers = {
		magic_shield = VFXManager.playMagicShield,
		colorful_burst = VFXManager.playColorfulBurst,
		invisibility = VFXManager.playInvisibility,
		candy_light = VFXManager.playCandyLight,
		cloud_wings = VFXManager.playCloudWings,
		party_explosion = VFXManager.playPartyExplosion,
	}

	local handler = handlers[spellId]
	if handler then
		task.spawn(handler, character)
	end
end

--------------------------------------------------------------------------------
-- 2. Coin Collection VFX
--------------------------------------------------------------------------------

--[[
	Plays a gold sparkle burst at the given position with a floating "+1"
	text that fades upward.

	@param position Vector3 -- World position of the collected coin
]]
function VFXManager.playCoinCollect(position: Vector3)
	-- Gold sparkle burst part
	local burstPart = Instance.new("Part")
	burstPart.Name = "CoinCollect_VFX"
	burstPart.Size = Vector3.new(0.5, 0.5, 0.5)
	burstPart.Anchored = true
	burstPart.CanCollide = false
	burstPart.Transparency = 1
	burstPart.CFrame = CFrame.new(position)
	burstPart.Parent = workspace

	-- Gold sparkle particles
	local sparkles = createParticleEmitter(burstPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 240, 100)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 50)),
		}),
		Lifetime = NumberRange.new(0.3, 0.7),
		Rate = 120,
		Speed = NumberRange.new(5, 12),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.5, 0.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	sparkles.LightEmission = 1

	-- Quick burst then stop
	task.delay(0.1, function()
		sparkles.Enabled = false
	end)

	-- Floating "+1" BillboardGui
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CoinText_VFX"
	billboard.Size = UDim2.new(0, 80, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = burstPart
	billboard.Parent = burstPart

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = "+1"
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
	textLabel.TextStrokeColor3 = Color3.fromRGB(150, 100, 0)
	textLabel.TextStrokeTransparency = 0.3
	textLabel.TextScaled = true
	textLabel.TextTransparency = 0
	textLabel.Parent = billboard

	-- Animate: float up and fade out
	local floatUp = TweenService:Create(billboard, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 5, 0),
	})
	floatUp:Play()

	local fadeText = TweenService:Create(textLabel, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	fadeText:Play()

	Debris:AddItem(burstPart, 1.5)
end

--------------------------------------------------------------------------------
-- 3. Enemy Defeat VFX
--------------------------------------------------------------------------------

--[[
	Plays a colored smoke puff and star particles at the defeated enemy position.

	@param position Vector3 -- World position of the defeated enemy
	@param color Color3? -- Optional color for the smoke (defaults to purple)
]]
function VFXManager.playEnemyDefeat(position: Vector3, color: Color3?)
	local smokeColor = color or Color3.fromRGB(180, 100, 220)

	local defeatPart = Instance.new("Part")
	defeatPart.Name = "EnemyDefeat_VFX"
	defeatPart.Size = Vector3.new(0.5, 0.5, 0.5)
	defeatPart.Anchored = true
	defeatPart.CanCollide = false
	defeatPart.Transparency = 1
	defeatPart.CFrame = CFrame.new(position)
	defeatPart.Parent = workspace

	-- Colored smoke puff
	local smokeEmitter = createParticleEmitter(defeatPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, smokeColor),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 200, 200)),
		}),
		Lifetime = NumberRange.new(0.5, 1.2),
		Rate = 80,
		Speed = NumberRange.new(5, 10),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.5, 1.5),
			NumberSequenceKeypoint.new(1, 0.3),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Drag = 3,
	})

	-- Star particles bursting outward
	local starEmitter = createParticleEmitter(defeatPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 100)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 50)),
		}),
		Lifetime = NumberRange.new(0.4, 0.8),
		Rate = 40,
		Speed = NumberRange.new(8, 15),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(1, 0),
		}),
		RotSpeed = NumberRange.new(-200, 200),
	})
	starEmitter.LightEmission = 1

	-- Short burst
	task.delay(0.15, function()
		smokeEmitter.Enabled = false
		starEmitter.Enabled = false
	end)

	Debris:AddItem(defeatPart, 2)
end

--------------------------------------------------------------------------------
-- 4. Level Transition VFX
--------------------------------------------------------------------------------

--[[
	Plays a full level transition: fade to black, show level name,
	then fade back in.

	@param levelName string -- The name of the level to display
	@param callback (() -> ())? -- Optional callback to run while screen is black
]]
function VFXManager.playLevelTransition(levelName: string, callback: (() -> ())?)
	task.spawn(function()
		-- Fade to black
		local fadeOutTween = fadeToBlack(0.6)
		fadeOutTween.Completed:Wait()

		-- Show level name
		levelLabel.Text = levelName
		local showText = TweenService:Create(levelLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			TextTransparency = 0,
		})
		showText:Play()
		showText.Completed:Wait()

		-- Run callback while screen is black (e.g., teleport player)
		if callback then
			callback()
		end

		-- Hold for a moment
		task.wait(1.2)

		-- Hide level name
		local hideText = TweenService:Create(levelLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
		})
		hideText:Play()
		hideText.Completed:Wait()

		-- Fade back in
		local fadeInTween = fadeFromBlack(0.6)
		fadeInTween.Completed:Wait()
	end)
end

--------------------------------------------------------------------------------
-- 5. Checkpoint Activation VFX
--------------------------------------------------------------------------------

--[[
	Plays a purple glow pulse and ascending sparkle column at the
	checkpoint position.

	@param position Vector3 -- World position of the checkpoint
]]
function VFXManager.playCheckpointActivation(position: Vector3)
	local checkpointPart = Instance.new("Part")
	checkpointPart.Name = "Checkpoint_VFX"
	checkpointPart.Size = Vector3.new(1, 1, 1)
	checkpointPart.Anchored = true
	checkpointPart.CanCollide = false
	checkpointPart.Transparency = 1
	checkpointPart.CFrame = CFrame.new(position)
	checkpointPart.Parent = workspace

	-- Purple glow pulse (expanding ring)
	local pulseRing = Instance.new("Part")
	pulseRing.Name = "CheckpointPulse_VFX"
	pulseRing.Shape = Enum.PartType.Cylinder
	pulseRing.Size = Vector3.new(0.3, 2, 2)
	pulseRing.Anchored = true
	pulseRing.CanCollide = false
	pulseRing.Transparency = 0.3
	pulseRing.Color = Color3.fromRGB(160, 80, 220)
	pulseRing.Material = Enum.Material.Neon
	pulseRing.CastShadow = false
	pulseRing.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	pulseRing.Parent = workspace

	TweenService:Create(pulseRing, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, 20, 20),
		Transparency = 1,
	}):Play()

	-- Ascending sparkle column
	local columnEmitter = createParticleEmitter(checkpointPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 100, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 180, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 60, 220)),
		}),
		Lifetime = NumberRange.new(0.8, 1.5),
		Rate = 60,
		Speed = NumberRange.new(10, 20),
		SpreadAngle = Vector2.new(10, 10),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.4),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.7, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	columnEmitter.LightEmission = 1
	-- Emit upward by default (EmissionDirection is Top)

	-- Purple point light pulse
	local purpleLight = Instance.new("PointLight")
	purpleLight.Color = Color3.fromRGB(160, 80, 220)
	purpleLight.Range = 25
	purpleLight.Brightness = 3
	purpleLight.Parent = checkpointPart

	-- Pulse the light then fade
	task.delay(0.5, function()
		TweenService:Create(purpleLight, TweenInfo.new(1.0), { Brightness = 0 }):Play()
		columnEmitter.Enabled = false
	end)

	Debris:AddItem(checkpointPart, 3)
	Debris:AddItem(pulseRing, 1.5)
end

--------------------------------------------------------------------------------
-- 6. Boss Fight VFX
--------------------------------------------------------------------------------

--[[
	Boss entrance: dramatic camera shake and dark vignette.
]]
function VFXManager.playBossEntrance()
	startCameraShake(1.5, 1.0)
	setVignette(true, 0.8)

	-- Auto-remove vignette after a few seconds
	task.delay(3, function()
		setVignette(false, 1.0)
	end)
end

--[[
	Boss phase change: white flash and expanding shockwave ring.

	@param position Vector3 -- Boss position for shockwave origin
]]
function VFXManager.playBossPhaseChange(position: Vector3)
	-- Screen flash
	screenFlash(Color3.fromRGB(255, 255, 255), 0.4)

	-- Shockwave ring
	local ring = Instance.new("Part")
	ring.Name = "BossShockwave_VFX"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.5, 3, 3)
	ring.Anchored = true
	ring.CanCollide = false
	ring.Transparency = 0.2
	ring.Color = Color3.fromRGB(255, 255, 255)
	ring.Material = Enum.Material.Neon
	ring.CastShadow = false
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.5, 60, 60),
		Transparency = 1,
	}):Play()

	-- Camera shake
	startCameraShake(0.8, 0.5)

	Debris:AddItem(ring, 1)
end

--[[
	Boss defeat: golden explosion, confetti rain, and celebration.

	@param position Vector3 -- Boss position for the explosion origin
]]
function VFXManager.playBossDefeat(position: Vector3)
	-- Golden screen flash
	screenFlash(Color3.fromRGB(255, 215, 0), 0.6)

	-- Camera shake
	startCameraShake(1.0, 0.8)

	local defeatPart = Instance.new("Part")
	defeatPart.Name = "BossDefeat_VFX"
	defeatPart.Size = Vector3.new(1, 1, 1)
	defeatPart.Anchored = true
	defeatPart.CanCollide = false
	defeatPart.Transparency = 1
	defeatPart.CFrame = CFrame.new(position)
	defeatPart.Parent = workspace

	-- Golden explosion particles
	local goldBurst = createParticleEmitter(defeatPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 50)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 0)),
		}),
		Lifetime = NumberRange.new(0.5, 1.2),
		Rate = 200,
		Speed = NumberRange.new(20, 40),
		SpreadAngle = Vector2.new(360, 360),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(0.5, 1.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Drag = 3,
	})
	goldBurst.LightEmission = 1

	-- Confetti rain (falling particles)
	local confettiRain = createParticleEmitter(defeatPart, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 50, 80)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 0)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(50, 200, 100)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(50, 150, 255)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(200, 50, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 200)),
		}),
		Lifetime = NumberRange.new(2, 4),
		Rate = 100,
		Speed = NumberRange.new(5, 15),
		SpreadAngle = Vector2.new(360, 60),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(1, 0.3),
		}),
		RotSpeed = NumberRange.new(-200, 200),
		Drag = 2,
	})
	confettiRain.Acceleration = Vector3.new(0, -10, 0)

	-- Big golden light
	local bossLight = Instance.new("PointLight")
	bossLight.Color = Color3.fromRGB(255, 215, 0)
	bossLight.Range = 80
	bossLight.Brightness = 8
	bossLight.Parent = defeatPart

	-- Burst then sustained confetti
	task.delay(0.2, function()
		goldBurst.Enabled = false
	end)

	task.delay(3, function()
		confettiRain.Enabled = false
		TweenService:Create(bossLight, TweenInfo.new(1.0), { Brightness = 0 }):Play()
	end)

	Debris:AddItem(defeatPart, 6)
end

--------------------------------------------------------------------------------
-- 7. Ambient Particles Per Level
--------------------------------------------------------------------------------

-- Active ambient emitter reference (so we can clean up on level change)
local activeAmbientParts: { Instance } = {}

--[[
	Clears any currently active ambient particles.
]]
local function clearAmbientParticles()
	for _, part in ipairs(activeAmbientParts) do
		if part and part.Parent then
			part:Destroy()
		end
	end
	activeAmbientParts = {}
end

--[[
	Creates an ambient particle emitter anchored at the given position
	and adds it to the active ambient list.

	@param position Vector3 -- Where to place the emitter
	@param config table -- Emitter configuration
	@return ParticleEmitter
]]
local function createAmbientEmitter(position: Vector3, config: any): ParticleEmitter
	local part = Instance.new("Part")
	part.Name = "AmbientParticle_VFX"
	part.Size = Vector3.new(80, 1, 80) -- Large area coverage
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 1
	part.CFrame = CFrame.new(position)
	part.Parent = workspace

	local emitter = createParticleEmitter(part, config)
	table.insert(activeAmbientParts, part)
	return emitter
end

--[[
	Sets up ambient particles for the specified level. Clears previous
	ambient effects first.

	@param levelName string -- The level identifier ("Lobby", "Level1", etc.)
	@param centerPosition Vector3? -- Center position for the ambient area
]]
function VFXManager.setAmbientParticles(levelName: string, centerPosition: Vector3?)
	clearAmbientParticles()

	local center = centerPosition or Vector3.new(0, 30, 0)

	if levelName == "Lobby" then
		-- Floating candy sparkles
		createAmbientEmitter(center, {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 200)),
				ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 220, 100)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(150, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 150, 255)),
			}),
			Lifetime = NumberRange.new(3, 6),
			Rate = 8,
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(360, 360),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.5, 0.2),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(0.5, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}).LightEmission = 1

	elseif levelName == "Level1" then
		-- Candy Forest: falling candy sprinkles
		local emitter = createAmbientEmitter(center + Vector3.new(0, 20, 0), {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 150)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(100, 220, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 100)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(150, 255, 150)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 100)),
			}),
			Lifetime = NumberRange.new(4, 7),
			Rate = 12,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(1, 0.1),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.8, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
			RotSpeed = NumberRange.new(-60, 60),
		})
		emitter.Acceleration = Vector3.new(0, -2, 0)

	elseif levelName == "Level2" then
		-- Chocolate River: chocolate splash particles
		local emitter = createAmbientEmitter(center + Vector3.new(0, -5, 0), {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(139, 90, 43)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 120, 60)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 60, 20)),
			}),
			Lifetime = NumberRange.new(0.8, 1.8),
			Rate = 10,
			Speed = NumberRange.new(3, 8),
			SpreadAngle = Vector2.new(60, 360),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.5, 0.6),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Drag = 2,
		})
		emitter.Acceleration = Vector3.new(0, -5, 0)

	elseif levelName == "Level3" then
		-- Jelly Cave: floating glowing spores
		local emitter = createAmbientEmitter(center, {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 255, 150)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 255, 200)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 200, 120)),
			}),
			Lifetime = NumberRange.new(4, 8),
			Rate = 6,
			Speed = NumberRange.new(0.3, 1.5),
			SpreadAngle = Vector2.new(360, 360),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.3, 0.25),
				NumberSequenceKeypoint.new(0.7, 0.2),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.6),
				NumberSequenceKeypoint.new(0.3, 0.2),
				NumberSequenceKeypoint.new(0.7, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		emitter.LightEmission = 1

	elseif levelName == "Level4" then
		-- Cloud World: drifting cloud wisps
		createAmbientEmitter(center + Vector3.new(0, 10, 0), {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 245, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 230, 250)),
			}),
			Lifetime = NumberRange.new(5, 10),
			Rate = 5,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 30),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(0.3, 2.0),
				NumberSequenceKeypoint.new(0.7, 2.5),
				NumberSequenceKeypoint.new(1, 0.5),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.8),
				NumberSequenceKeypoint.new(0.3, 0.5),
				NumberSequenceKeypoint.new(0.7, 0.6),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Drag = 1,
		})

	elseif levelName == "Level5" then
		-- Balloon Palace: floating confetti
		local emitter = createAmbientEmitter(center + Vector3.new(0, 15, 0), {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
				ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 50)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(80, 220, 120)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 160, 255)),
				ColorSequenceKeypoint.new(0.8, Color3.fromRGB(200, 80, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 200)),
			}),
			Lifetime = NumberRange.new(5, 10),
			Rate = 8,
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(360, 360),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.5, 0.3),
				NumberSequenceKeypoint.new(1, 0.15),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.8, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
			RotSpeed = NumberRange.new(-90, 90),
		})
		emitter.Acceleration = Vector3.new(0, -1, 0)
	end
end

--------------------------------------------------------------------------------
-- Event Listeners
--------------------------------------------------------------------------------

-- Safely connect to remote events (they may not exist yet on first load)
local function connectEvents()
	-- Enemy defeated
	local enemyDefeatedEvent = EventSetup.getEvent("EnemyDefeated")
	enemyDefeatedEvent.OnClientEvent:Connect(function(data: any)
		if data and data.position then
			local color = data.color or nil
			VFXManager.playEnemyDefeat(data.position, color)
		end
	end)

	-- Level complete / transition
	local levelCompleteEvent = EventSetup.getEvent("LevelComplete")
	levelCompleteEvent.OnClientEvent:Connect(function(data: any)
		if data and data.levelName then
			VFXManager.playLevelTransition(data.levelName)
		end
	end)
end

task.spawn(connectEvents)

-- Listen for local spell cast events via the SpellEvents BindableEvent folder
task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()

	-- Check for SpellEvents folder on the player
	local spellEvents = player:WaitForChild("SpellEvents", 10)
	if not spellEvents then
		warn("[VFXManager] SpellEvents folder not found on player")
		return
	end

	local castEvent = spellEvents:FindFirstChild("CooldownStarted")
	if castEvent and castEvent:IsA("BindableEvent") then
		-- We listen for cooldown starts as a proxy for spell casts
		-- The SpellController fires CooldownStarted when a spell is cast
		-- We can use this to trigger our enhanced VFX
		-- (The spell ID is determined from the slot)
	end
end)

--------------------------------------------------------------------------------
-- Initialization
--------------------------------------------------------------------------------

print("[VFXManager] Client VFX manager loaded")

-- Set default ambient for lobby
task.spawn(function()
	task.wait(1)
	VFXManager.setAmbientParticles("Lobby")
end)

return VFXManager
