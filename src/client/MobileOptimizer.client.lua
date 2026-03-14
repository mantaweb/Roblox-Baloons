--[[
	MobileOptimizer.client.lua
	Arthur and the Magical World

	Client-side LocalScript that detects the player's platform and applies
	mobile-specific optimizations for performance and usability.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

-- ============================================================================
-- Platform Detection
-- ============================================================================

local Platform = {
	IsMobile = false,
	IsTablet = false,
	IsConsole = false,
	IsDesktop = false,
	ScreenWidth = 0,
	ScreenHeight = 0,
}

local function detectPlatform()
	local isTouchEnabled = UserInputService.TouchEnabled
	local isTenFoot = GuiService:IsTenFootInterface()
	local viewportSize = camera.ViewportSize

	Platform.ScreenWidth = viewportSize.X
	Platform.ScreenHeight = viewportSize.Y

	if isTenFoot then
		Platform.IsConsole = true
	elseif isTouchEnabled then
		-- Distinguish phone from tablet based on screen diagonal
		local diagonal = math.sqrt(viewportSize.X ^ 2 + viewportSize.Y ^ 2)
		if diagonal >= 1100 then
			Platform.IsTablet = true
		else
			Platform.IsMobile = true
		end
	else
		Platform.IsDesktop = true
	end
end

detectPlatform()

-- ============================================================================
-- Quality State
-- ============================================================================

local QualityState = {
	Full = "Full",
	Reduced = "Reduced",
}

local currentQuality = QualityState.Full
local originalParticleRates = {} -- [ParticleEmitter] = originalRate
local originalMaxParticles = {} -- [ParticleEmitter] = originalMax

-- ============================================================================
-- Mobile-Specific Optimizations
-- ============================================================================

local function reduceParticleCounts()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			if not originalMaxParticles[descendant] then
				originalMaxParticles[descendant] = descendant.MaxParticles
			end
			if not originalParticleRates[descendant] then
				originalParticleRates[descendant] = descendant.Rate
			end
			descendant.MaxParticles = math.floor(originalMaxParticles[descendant] / 2)
		end
	end
end

local function lowerShadowQuality()
	-- Set graphics quality to a lower level for mobile
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level04
end

local function reduceDecorativeRenderDistance()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant:FindFirstChild("Decorative") then
			-- Tag decorative parts with a BoolValue named "Decorative"
			local modelAncestor = descendant:FindFirstAncestorWhichIsA("Model")
			if modelAncestor then
				modelAncestor.ModelStreamingMode = Enum.ModelStreamingMode.Opportunistic
			end
		end
	end
end

local function reduceBloomIntensity()
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("BloomEffect") then
			effect.Intensity = math.max(effect.Intensity * 0.5, 0)
		end
	end
end

local function applyMobileOptimizations()
	if not (Platform.IsMobile or Platform.IsTablet) then
		return
	end

	reduceParticleCounts()
	lowerShadowQuality()
	reduceDecorativeRenderDistance()
	reduceBloomIntensity()

	print("[MobileOptimizer] Mobile optimizations applied")
end

-- ============================================================================
-- Adaptive UI Scaling
-- ============================================================================

local function getScaleFactor()
	local width = Platform.ScreenWidth
	if width < 400 then
		return 0.75 -- Small phones
	elseif width < 600 then
		return 0.85 -- Standard phones
	elseif width < 900 then
		return 0.95 -- Tablets
	else
		return 1.0 -- Large tablets / desktop
	end
end

local function ensureMinimumTouchTargets(gui)
	if not gui then
		return
	end

	local MIN_TOUCH_PX = 48

	for _, element in ipairs(gui:GetDescendants()) do
		if element:IsA("GuiButton") or element:IsA("TextButton") or element:IsA("ImageButton") then
			local absSize = element.AbsoluteSize
			if absSize.X < MIN_TOUCH_PX or absSize.Y < MIN_TOUCH_PX then
				local newWidth = math.max(absSize.X, MIN_TOUCH_PX)
				local newHeight = math.max(absSize.Y, MIN_TOUCH_PX)
				element.Size = UDim2.new(0, newWidth, 0, newHeight)
			end
		end
	end
end

local function scaleHUDElements()
	if not (Platform.IsMobile or Platform.IsTablet) then
		return
	end

	local scaleFactor = getScaleFactor()

	-- Look for HUD ScreenGui
	local hudGui = playerGui:FindFirstChild("HUD")
	if not hudGui then
		return
	end

	-- Apply UIScale if it doesn't exist
	local uiScale = hudGui:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Parent = hudGui
	end
	uiScale.Scale = scaleFactor

	-- Ensure minimum touch targets after scaling
	task.defer(function()
		ensureMinimumTouchTargets(hudGui)
	end)
end

-- ============================================================================
-- Virtual Joystick Overlay Hint
-- ============================================================================

local function showJoystickHint()
	if not (Platform.IsMobile or Platform.IsTablet) then
		return
	end

	-- Only show on first play
	local hintKey = "MobileJoystickHintShown"
	local success, alreadyShown = pcall(function()
		return player:GetAttribute(hintKey)
	end)

	if success and alreadyShown then
		return
	end

	-- Create hint overlay
	local hintGui = Instance.new("ScreenGui")
	hintGui.Name = "JoystickHintOverlay"
	hintGui.ResetOnSpawn = false
	hintGui.DisplayOrder = 100
	hintGui.Parent = playerGui

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = hintGui

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Name = "HintText"
	hintLabel.Size = UDim2.new(0.8, 0, 0, 80)
	hintLabel.Position = UDim2.new(0.1, 0, 0.4, 0)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Text = "Use the virtual joystick on the left to move\nTap buttons on the right to cast spells!"
	hintLabel.TextColor3 = Color3.fromRGB(248, 250, 252)
	hintLabel.TextSize = 18
	hintLabel.Font = Enum.Font.GothamMedium
	hintLabel.TextWrapped = true
	hintLabel.Parent = overlay

	local tapToDismiss = Instance.new("TextLabel")
	tapToDismiss.Name = "DismissText"
	tapToDismiss.Size = UDim2.new(0.6, 0, 0, 40)
	tapToDismiss.Position = UDim2.new(0.2, 0, 0.55, 0)
	tapToDismiss.BackgroundTransparency = 1
	tapToDismiss.Text = "Tap anywhere to continue"
	tapToDismiss.TextColor3 = Color3.fromRGB(148, 163, 184)
	tapToDismiss.TextSize = 14
	tapToDismiss.Font = Enum.Font.Gotham
	tapToDismiss.Parent = overlay

	local dismissButton = Instance.new("TextButton")
	dismissButton.Name = "DismissButton"
	dismissButton.Size = UDim2.new(1, 0, 1, 0)
	dismissButton.BackgroundTransparency = 1
	dismissButton.Text = ""
	dismissButton.Parent = overlay

	dismissButton.Activated:Connect(function()
		hintGui:Destroy()
		pcall(function()
			player:SetAttribute(hintKey, true)
		end)
	end)

	-- Auto-dismiss after 6 seconds
	task.delay(6, function()
		if hintGui and hintGui.Parent then
			hintGui:Destroy()
			pcall(function()
				player:SetAttribute(hintKey, true)
			end)
		end
	end)
end

-- ============================================================================
-- Performance Monitor
-- ============================================================================

local FPS_LOW_THRESHOLD = 30
local FPS_RECOVERY_THRESHOLD = 50
local LOW_FPS_DURATION = 5 -- seconds before reducing quality
local RECOVERY_DURATION = 10 -- seconds before restoring quality

local fpsHistory = {}
local frameCount = 0
local timeAccumulator = 0
local currentFPS = 60
local lowFpsTimer = 0
local recoveryTimer = 0

local function updateFPS(deltaTime)
	frameCount = frameCount + 1
	timeAccumulator = timeAccumulator + deltaTime

	if timeAccumulator >= 1 then
		currentFPS = frameCount / timeAccumulator
		frameCount = 0
		timeAccumulator = 0
	end
end

local function reduceQuality()
	if currentQuality == QualityState.Reduced then
		return
	end
	currentQuality = QualityState.Reduced

	-- Disable bloom and color correction
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("BloomEffect") then
			effect.Enabled = false
		elseif effect:IsA("ColorCorrectionEffect") then
			effect.Enabled = false
		end
	end

	-- Reduce particle emitter rates by 50%
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			if not originalParticleRates[descendant] then
				originalParticleRates[descendant] = descendant.Rate
			end
			descendant.Rate = originalParticleRates[descendant] * 0.5
		end
	end

	-- Lower rendering quality level
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level01

	print("[MobileOptimizer] Quality reduced due to low FPS")
end

local function restoreQuality()
	if currentQuality == QualityState.Full then
		return
	end
	currentQuality = QualityState.Full

	-- Re-enable bloom and color correction
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("BloomEffect") then
			effect.Enabled = true
		elseif effect:IsA("ColorCorrectionEffect") then
			effect.Enabled = true
		end
	end

	-- Restore particle emitter rates
	for emitter, rate in pairs(originalParticleRates) do
		if emitter and emitter.Parent then
			emitter.Rate = rate
		end
	end

	-- Restore rendering quality
	if Platform.IsMobile then
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level04
	elseif Platform.IsTablet then
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level06
	else
		settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
	end

	print("[MobileOptimizer] Quality restored after FPS recovery")
end

local function monitorPerformance(deltaTime)
	updateFPS(deltaTime)

	if currentFPS < FPS_LOW_THRESHOLD then
		recoveryTimer = 0
		lowFpsTimer = lowFpsTimer + deltaTime
		if lowFpsTimer >= LOW_FPS_DURATION then
			reduceQuality()
			lowFpsTimer = 0
		end
	elseif currentFPS > FPS_RECOVERY_THRESHOLD then
		lowFpsTimer = 0
		recoveryTimer = recoveryTimer + deltaTime
		if recoveryTimer >= RECOVERY_DURATION then
			restoreQuality()
			recoveryTimer = 0
		end
	else
		-- FPS is between thresholds, reset both timers
		lowFpsTimer = 0
		recoveryTimer = 0
	end
end

-- ============================================================================
-- Touch Controls Enhancement
-- ============================================================================

local SPELL_BUTTON_SIZE_MOBILE = 56
local SPELL_BUTTON_SIZE_DEFAULT = 48

local function enlargeSpellBarButtons()
	if not (Platform.IsMobile or Platform.IsTablet) then
		return
	end

	local spellBar = playerGui:FindFirstChild("SpellBar", true)
	if not spellBar then
		return
	end

	for _, button in ipairs(spellBar:GetDescendants()) do
		if button:IsA("GuiButton") or button:IsA("TextButton") or button:IsA("ImageButton") then
			button.Size = UDim2.new(0, SPELL_BUTTON_SIZE_MOBILE, 0, SPELL_BUTTON_SIZE_MOBILE)
		end
	end
end

-- Swipe gesture detection for spell slot cycling
local swipeStartPosition = nil
local swipeStartTime = 0
local SWIPE_MIN_DISTANCE = 50 -- pixels
local SWIPE_MAX_TIME = 0.4 -- seconds

local function onTouchStarted(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		swipeStartPosition = input.Position
		swipeStartTime = tick()
	end
end

local function onTouchEnded(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not swipeStartPosition then
		return
	end

	local swipeEndPosition = input.Position
	local elapsed = tick() - swipeStartTime

	if elapsed > SWIPE_MAX_TIME then
		swipeStartPosition = nil
		return
	end

	local delta = swipeEndPosition - swipeStartPosition
	local horizontalDistance = math.abs(delta.X)
	local verticalDistance = math.abs(delta.Y)

	-- Only detect horizontal swipes (ignore vertical scrolls)
	if horizontalDistance > SWIPE_MIN_DISTANCE and horizontalDistance > verticalDistance * 1.5 then
		if delta.X > 0 then
			-- Swipe right: next spell slot
			local spellController = playerGui:FindFirstChild("SpellController", true)
			if spellController then
				local bindable = spellController:FindFirstChild("CycleSpellSlot")
				if bindable and bindable:IsA("BindableEvent") then
					bindable:Fire("next")
				end
			end
		else
			-- Swipe left: previous spell slot
			local spellController = playerGui:FindFirstChild("SpellController", true)
			if spellController then
				local bindable = spellController:FindFirstChild("CycleSpellSlot")
				if bindable and bindable:IsA("BindableEvent") then
					bindable:Fire("previous")
				end
			end
		end
	end

	swipeStartPosition = nil
end

local function setupSwipeDetection()
	if not (Platform.IsMobile or Platform.IsTablet) then
		return
	end

	UserInputService.TouchStarted:Connect(onTouchStarted)
	UserInputService.TouchEnded:Connect(onTouchEnded)
end

-- ============================================================================
-- Viewport Change Listener
-- ============================================================================

local function onViewportChanged()
	local viewportSize = camera.ViewportSize
	Platform.ScreenWidth = viewportSize.X
	Platform.ScreenHeight = viewportSize.Y

	scaleHUDElements()
end

-- ============================================================================
-- Initialization
-- ============================================================================

local function initialize()
	print("[MobileOptimizer] Platform detected -",
		Platform.IsMobile and "Mobile Phone" or
		Platform.IsTablet and "Tablet" or
		Platform.IsConsole and "Console" or
		"Desktop"
	)
	print(string.format("[MobileOptimizer] Screen resolution: %dx%d",
		Platform.ScreenWidth, Platform.ScreenHeight
	))

	-- Apply mobile-specific optimizations
	applyMobileOptimizations()

	-- Scale HUD for the current screen size
	scaleHUDElements()

	-- Enlarge spell bar buttons on touch devices
	enlargeSpellBarButtons()

	-- Show joystick hint on first mobile play
	showJoystickHint()

	-- Set up swipe gesture detection
	setupSwipeDetection()

	-- Listen for viewport size changes (orientation, resize)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)

	-- Wait for HUD to load then re-apply scaling
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "HUD" or child.Name == "SpellBar" then
			task.defer(function()
				scaleHUDElements()
				enlargeSpellBarButtons()
				ensureMinimumTouchTargets(child)
			end)
		end
	end)

	-- Connect performance monitor to RenderStepped
	RunService.RenderStepped:Connect(monitorPerformance)

	-- Also track new particle emitters added at runtime
	workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ParticleEmitter") and (Platform.IsMobile or Platform.IsTablet) then
			task.defer(function()
				if not originalMaxParticles[descendant] then
					originalMaxParticles[descendant] = descendant.MaxParticles
				end
				descendant.MaxParticles = math.floor(originalMaxParticles[descendant] / 2)

				if currentQuality == QualityState.Reduced then
					if not originalParticleRates[descendant] then
						originalParticleRates[descendant] = descendant.Rate
					end
					descendant.Rate = originalParticleRates[descendant] * 0.5
				end
			end)
		end
	end)

	-- Clean up references when emitters are removed
	workspace.DescendantRemoving:Connect(function(descendant)
		if descendant:IsA("ParticleEmitter") then
			originalMaxParticles[descendant] = nil
			originalParticleRates[descendant] = nil
		end
	end)
end

initialize()
