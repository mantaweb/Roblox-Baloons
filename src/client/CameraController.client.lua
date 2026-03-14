--[[
	CameraController (Client)
	Arthur and the Magical World

	Configures the camera for platforming gameplay with a slightly
	top-down angle and appropriate distance. Handles mobile-specific
	auto-rotation and smooth level transitions.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- Player and camera references
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Platform detection
local isMobile: boolean = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Camera configuration
local CAMERA_DISTANCE = 20          -- studs from character
local CAMERA_PITCH_ANGLE = -25      -- degrees, negative = looking down
local TRANSITION_DURATION = 1.0     -- seconds for smooth level transitions
local MOBILE_ROTATION_SPEED = 0.05  -- how quickly camera follows character on mobile

-- State
local isTransitioning: boolean = false
local originalCameraType: Enum.CameraType? = nil

--------------------------------------------------------------------------------
-- Camera Setup
--------------------------------------------------------------------------------

--[[
	Configures the default camera settings for platforming gameplay.
	Sets distance and applies a slightly top-down angle for better
	visibility of platforms and obstacles.
]]
local function configureCamera()
	-- Wait for character to load
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid

	-- Use the default custom camera mode with our adjustments
	camera.CameraType = Enum.CameraType.Custom

	-- Set camera distance via the player's camera settings
	player.CameraMaxZoomDistance = CAMERA_DISTANCE + 5
	player.CameraMinZoomDistance = CAMERA_DISTANCE - 5

	-- Apply the slightly top-down pitch angle
	-- UserGameSettings controls the initial camera angle
	local gameSettings = UserSettings():GetService("UserGameSettings")
	gameSettings.RotationType = Enum.RotationType.MovementRelative

	if isMobile then
		-- On mobile: lock camera to auto-rotate behind character
		-- This makes platforming easier without manual camera control
		humanoid.AutoRotate = true
		gameSettings.RotationType = Enum.RotationType.MovementRelative

		-- Tighter zoom range on mobile for consistency
		player.CameraMaxZoomDistance = CAMERA_DISTANCE + 2
		player.CameraMinZoomDistance = CAMERA_DISTANCE - 2
	end
end

--------------------------------------------------------------------------------
-- Mobile Auto-Rotation
--------------------------------------------------------------------------------

--[[
	On mobile, gently rotates the camera to stay behind the character's
	look direction. This avoids players needing to manually rotate the
	camera while platforming.
]]
local function setupMobileAutoRotation()
	if not isMobile then return end

	RunService.RenderStepped:Connect(function(_deltaTime: number)
		if isTransitioning then return end

		local character = player.Character
		if not character then return end

		local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not rootPart then return end

		-- Only auto-rotate when the player is moving
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local velocity = rootPart.AssemblyLinearVelocity
		local horizontalSpeed = Vector2.new(velocity.X, velocity.Z).Magnitude

		if horizontalSpeed > 2 then
			-- Smoothly lerp camera toward behind the character
			local targetCFrame = CFrame.new(rootPart.Position)
				* CFrame.Angles(0, math.atan2(-velocity.X, -velocity.Z), 0)
				* CFrame.Angles(math.rad(CAMERA_PITCH_ANGLE), 0, 0)
				* CFrame.new(0, 0, CAMERA_DISTANCE)

			-- Gentle interpolation so it does not feel jerky
			camera.CFrame = camera.CFrame:Lerp(targetCFrame, MOBILE_ROTATION_SPEED)
		end
	end)
end

--------------------------------------------------------------------------------
-- Level Transitions
--------------------------------------------------------------------------------

--[[
	Smoothly transitions the camera to a new position when entering
	or exiting a level. Briefly takes manual control of the camera,
	then returns it to the default follow mode.

	@param targetPosition Vector3 -- The position to transition toward
	@param callback (() -> ())? -- Optional function to call when transition completes
]]
local function transitionToPosition(targetPosition: Vector3, callback: (() -> ())?)
	if isTransitioning then return end
	isTransitioning = true

	local character = player.Character
	if not character then
		isTransitioning = false
		return
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then
		isTransitioning = false
		return
	end

	-- Store original camera type and switch to scriptable
	originalCameraType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable

	-- Calculate target camera CFrame (behind and above the target position)
	local targetCFrame = CFrame.new(targetPosition)
		* CFrame.Angles(math.rad(CAMERA_PITCH_ANGLE), 0, 0)
		* CFrame.new(0, 0, CAMERA_DISTANCE)

	-- Tween the camera smoothly
	local tweenInfo = TweenInfo.new(
		TRANSITION_DURATION,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.InOut
	)

	local tween = TweenService:Create(camera, tweenInfo, {
		CFrame = targetCFrame,
	})
	tween:Play()

	tween.Completed:Connect(function()
		-- Return camera to default follow mode
		camera.CameraType = originalCameraType or Enum.CameraType.Custom
		isTransitioning = false

		if callback then
			callback()
		end
	end)
end

--[[
	Performs a smooth camera transition when the player character
	respawns or teleports to a new level.

	@param newPosition Vector3 -- The spawn position of the new level
]]
local function onLevelEnter(newPosition: Vector3)
	transitionToPosition(newPosition)
end

--[[
	Performs a fade-out transition when leaving a level.
	The camera pulls back slightly before resetting.

	@param exitPosition Vector3 -- The position of the level exit
]]
local function onLevelExit(exitPosition: Vector3)
	local pullBackPos = exitPosition + Vector3.new(0, 10, 0)
	transitionToPosition(pullBackPos)
end

--------------------------------------------------------------------------------
-- Character Respawn Handling
--------------------------------------------------------------------------------

--[[
	Reconfigures the camera each time the character respawns.
]]
local function onCharacterAdded(character: Model)
	-- Wait for humanoid root part to exist
	local rootPart = character:WaitForChild("HumanoidRootPart", 10)
	if not rootPart then return end

	-- Brief delay so Roblox default camera initializes first
	task.delay(0.2, function()
		configureCamera()

		-- Smooth transition from spawn
		if rootPart and rootPart.Parent then
			transitionToPosition(rootPart.Position)
		end
	end)
end

-- Connect to current character and future respawns
if player.Character then
	task.spawn(function()
		onCharacterAdded(player.Character :: Model)
	end)
end
player.CharacterAdded:Connect(onCharacterAdded)

--------------------------------------------------------------------------------
-- Mobile Auto-Rotation Setup
--------------------------------------------------------------------------------

setupMobileAutoRotation()

--------------------------------------------------------------------------------
-- Initial Configuration
--------------------------------------------------------------------------------

-- Wait for camera to be ready
task.spawn(function()
	-- Wait until the camera subject is assigned
	while not camera.CameraSubject do
		task.wait(0.1)
	end
	configureCamera()
end)

print("[CameraController] Camera controller loaded (mobile:", isMobile, ")")
