--[[
	UIController (Client)
	Arthur and the Magical World

	Creates and manages all ScreenGuis including HUD elements,
	spell bar, popups, and event-driven UI updates.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

-- Modules
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpellModule = require(Modules:WaitForChild("SpellModule"))
local EventSetup = require(Modules:WaitForChild("EventSetup"))

-- Player references
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Remote events
local UpdateCoinsEvent = EventSetup.getEvent("UpdateCoins")
local SpellUnlockedEvent = EventSetup.getEvent("SpellUnlocked")
local PuzzleResultEvent = EventSetup.getEvent("PuzzleResult")
local LevelCompleteEvent = EventSetup.getEvent("LevelComplete")
local ShowDailyRewardEvent = EventSetup.getEvent("ShowDailyReward")
local ClaimDailyRewardEvent = EventSetup.getEvent("ClaimDailyReward")

-- SpellController communication via BindableEvents
local spellEvents = player:WaitForChild("SpellEvents", 10)
local SlotChanged = spellEvents and spellEvents:FindFirstChild("SlotChanged")
local CooldownStarted = spellEvents and spellEvents:FindFirstChild("CooldownStarted")
local SpellCastRequested = spellEvents and spellEvents:FindFirstChild("SpellCastRequested")

-- Platform detection
local isMobile: boolean = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- UI Constants
local COLORS = {
	background = Color3.fromRGB(30, 41, 59),     -- #1e293b
	backgroundLight = Color3.fromRGB(51, 65, 85), -- #334155
	gold = Color3.fromRGB(255, 215, 0),
	goldDark = Color3.fromRGB(218, 165, 32),
	purple = Color3.fromRGB(139, 92, 246),
	purpleLight = Color3.fromRGB(167, 139, 250),
	white = Color3.fromRGB(248, 250, 252),
	textMuted = Color3.fromRGB(148, 163, 184),
	success = Color3.fromRGB(16, 185, 129),
	error = Color3.fromRGB(239, 68, 68),
	overlay = Color3.fromRGB(15, 23, 42),
}

local CORNER_RADIUS = UDim.new(0, 12)
local CORNER_RADIUS_SM = UDim.new(0, 8)
local SLOT_SIZE = 52 -- px, above 48px minimum for touch targets

-- State
local currentCoins: number = 0
local selectedSlot: number = 1
local spellSlotButtons: { [number]: TextButton } = {}
local cooldownOverlays: { [number]: Frame } = {}
local cooldownLabels: { [number]: TextLabel } = {}
local coinLabel: TextLabel? = nil

--------------------------------------------------------------------------------
-- GUI Creation Helpers
--------------------------------------------------------------------------------

--[[
	Creates a UICorner with the given radius and parents it.

	@param parent GuiObject -- The parent GUI object
	@param radius UDim? -- Corner radius (defaults to CORNER_RADIUS)
	@return UICorner
]]
local function addCorner(parent: GuiObject, radius: UDim?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or CORNER_RADIUS
	corner.Parent = parent
	return corner
end

--[[
	Creates a UIPadding with uniform padding.

	@param parent GuiObject -- The parent GUI object
	@param padding number -- Padding in pixels
	@return UIPadding
]]
local function addPadding(parent: GuiObject, padding: number): UIPadding
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, padding)
	pad.PaddingBottom = UDim.new(0, padding)
	pad.PaddingLeft = UDim.new(0, padding)
	pad.PaddingRight = UDim.new(0, padding)
	pad.Parent = parent
	return pad
end

--[[
	Creates a UIStroke for border styling.

	@param parent GuiObject -- The parent GUI object
	@param color Color3 -- Stroke color
	@param thickness number -- Stroke thickness
	@param transparency number? -- Stroke transparency
	@return UIStroke
]]
local function addStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = parent
	return stroke
end

--------------------------------------------------------------------------------
-- HUD: Coin Counter (Top-Right)
--------------------------------------------------------------------------------

local hudGui = Instance.new("ScreenGui")
hudGui.Name = "HUD"
hudGui.ResetOnSpawn = false
hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hudGui.Parent = playerGui

--[[
	Creates the coin counter display in the top-right corner.
]]
local function createCoinCounter()
	local coinFrame = Instance.new("Frame")
	coinFrame.Name = "CoinCounter"
	coinFrame.Size = UDim2.new(0, 140, 0, 44)
	coinFrame.Position = UDim2.new(1, -156, 0, 16)
	coinFrame.BackgroundColor3 = COLORS.background
	coinFrame.BackgroundTransparency = 0.2
	coinFrame.Parent = hudGui
	addCorner(coinFrame, CORNER_RADIUS_SM)
	addStroke(coinFrame, COLORS.gold, 1.5, 0.5)

	-- Coin emoji
	local coinIcon = Instance.new("TextLabel")
	coinIcon.Name = "CoinIcon"
	coinIcon.Size = UDim2.new(0, 32, 0, 32)
	coinIcon.Position = UDim2.new(0, 8, 0.5, -16)
	coinIcon.BackgroundTransparency = 1
	coinIcon.Text = "coin"
	coinIcon.TextSize = 22
	coinIcon.Font = Enum.Font.GothamBold
	coinIcon.TextColor3 = COLORS.gold
	coinIcon.Parent = coinFrame

	-- Gold circle behind coin text
	local coinCircle = Instance.new("Frame")
	coinCircle.Name = "CoinCircle"
	coinCircle.Size = UDim2.new(0, 28, 0, 28)
	coinCircle.Position = UDim2.new(0, 10, 0.5, -14)
	coinCircle.BackgroundColor3 = COLORS.gold
	coinCircle.BackgroundTransparency = 0.8
	coinCircle.Parent = coinFrame
	addCorner(coinCircle, UDim.new(0.5, 0))

	-- Coin amount label
	coinLabel = Instance.new("TextLabel")
	coinLabel.Name = "CoinAmount"
	coinLabel.Size = UDim2.new(1, -48, 1, 0)
	coinLabel.Position = UDim2.new(0, 44, 0, 0)
	coinLabel.BackgroundTransparency = 1
	coinLabel.Text = "0"
	coinLabel.TextSize = 20
	coinLabel.Font = Enum.Font.GothamBold
	coinLabel.TextColor3 = COLORS.gold
	coinLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinLabel.Parent = coinFrame
end

--------------------------------------------------------------------------------
-- HUD: Level Name (Top-Center)
--------------------------------------------------------------------------------

local levelLabel: TextLabel? = nil

--[[
	Creates the level name display at the top center.
]]
local function createLevelNameDisplay()
	levelLabel = Instance.new("TextLabel")
	levelLabel.Name = "LevelName"
	levelLabel.Size = UDim2.new(0, 300, 0, 40)
	levelLabel.Position = UDim2.new(0.5, -150, 0, 16)
	levelLabel.BackgroundColor3 = COLORS.background
	levelLabel.BackgroundTransparency = 0.2
	levelLabel.Text = ""
	levelLabel.TextSize = 18
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.TextColor3 = COLORS.white
	levelLabel.TextTransparency = 1
	levelLabel.BackgroundTransparency = 1
	levelLabel.Parent = hudGui
	addCorner(levelLabel, CORNER_RADIUS_SM)
end

--[[
	Shows the level name briefly, then fades it out after 3 seconds.

	@param name string -- The level name to display
]]
local function showLevelName(name: string)
	if not levelLabel then return end

	levelLabel.Text = name
	levelLabel.TextTransparency = 0
	levelLabel.BackgroundTransparency = 0.2

	-- Fade in
	local fadeIn = TweenService:Create(levelLabel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TextTransparency = 0,
		BackgroundTransparency = 0.2,
	})
	fadeIn:Play()

	-- Fade out after 3 seconds
	task.delay(3, function()
		if levelLabel then
			local fadeOut = TweenService:Create(levelLabel, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				TextTransparency = 1,
				BackgroundTransparency = 1,
			})
			fadeOut:Play()
		end
	end)
end

--------------------------------------------------------------------------------
-- HUD: Spell Bar (Bottom-Center)
--------------------------------------------------------------------------------

--[[
	Creates the spell bar with 6 slots at the bottom center of the screen.
	Each slot shows the spell color, key binding, and cooldown overlay.
	On mobile, tapping a slot selects and casts it.
]]
local function createSpellBar()
	local barWidth = (SLOT_SIZE * 6) + (8 * 5) + 24 -- slots + gaps + padding
	local spellBar = Instance.new("Frame")
	spellBar.Name = "SpellBar"
	spellBar.Size = UDim2.new(0, barWidth, 0, SLOT_SIZE + 16)
	spellBar.Position = UDim2.new(0.5, -barWidth / 2, 1, -(SLOT_SIZE + 32))
	spellBar.BackgroundColor3 = COLORS.background
	spellBar.BackgroundTransparency = 0.2
	spellBar.Parent = hudGui
	addCorner(spellBar, CORNER_RADIUS)
	addStroke(spellBar, COLORS.purple, 1, 0.6)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.Parent = spellBar

	addPadding(spellBar, 8)

	for slotNum = 1, 6 do
		local spellConfig = SpellModule.getSpellBySlot(slotNum)
		local slotColor = spellConfig and spellConfig.color or Color3.fromRGB(100, 100, 100)
		local spellName = spellConfig and spellConfig.name or "Locked"

		-- Slot button
		local slotButton = Instance.new("TextButton")
		slotButton.Name = "Slot_" .. slotNum
		slotButton.Size = UDim2.new(0, SLOT_SIZE, 0, SLOT_SIZE)
		slotButton.BackgroundColor3 = slotColor
		slotButton.BackgroundTransparency = 0.4
		slotButton.Text = ""
		slotButton.AutoButtonColor = false
		slotButton.Parent = spellBar
		addCorner(slotButton, CORNER_RADIUS_SM)

		-- Selection border (initially hidden)
		local selectionStroke = addStroke(slotButton, COLORS.white, 2, slotNum == 1 and 0 or 1)
		selectionStroke.Name = "SelectionStroke"

		-- Key binding label (top-left corner)
		local keyLabel = Instance.new("TextLabel")
		keyLabel.Name = "KeyLabel"
		keyLabel.Size = UDim2.new(0, 18, 0, 18)
		keyLabel.Position = UDim2.new(0, 3, 0, 3)
		keyLabel.BackgroundColor3 = COLORS.background
		keyLabel.BackgroundTransparency = 0.3
		keyLabel.Text = tostring(slotNum)
		keyLabel.TextSize = 11
		keyLabel.Font = Enum.Font.GothamBold
		keyLabel.TextColor3 = COLORS.white
		keyLabel.Parent = slotButton
		addCorner(keyLabel, UDim.new(0, 4))

		-- Spell name label (center)
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "SpellName"
		nameLabel.Size = UDim2.new(1, -8, 0, 14)
		nameLabel.Position = UDim2.new(0, 4, 1, -18)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = spellName
		nameLabel.TextSize = 9
		nameLabel.TextScaled = false
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.Font = Enum.Font.GothamMedium
		nameLabel.TextColor3 = COLORS.white
		nameLabel.Parent = slotButton

		-- Cooldown overlay (dark overlay that covers the button)
		local cdOverlay = Instance.new("Frame")
		cdOverlay.Name = "CooldownOverlay"
		cdOverlay.Size = UDim2.new(1, 0, 1, 0)
		cdOverlay.BackgroundColor3 = COLORS.overlay
		cdOverlay.BackgroundTransparency = 1 -- hidden by default
		cdOverlay.ZIndex = 2
		cdOverlay.Parent = slotButton
		addCorner(cdOverlay, CORNER_RADIUS_SM)

		-- Cooldown text
		local cdLabel = Instance.new("TextLabel")
		cdLabel.Name = "CooldownLabel"
		cdLabel.Size = UDim2.new(1, 0, 1, 0)
		cdLabel.BackgroundTransparency = 1
		cdLabel.Text = ""
		cdLabel.TextSize = 18
		cdLabel.Font = Enum.Font.GothamBold
		cdLabel.TextColor3 = COLORS.white
		cdLabel.ZIndex = 3
		cdLabel.Visible = false
		cdLabel.Parent = slotButton

		-- Store references
		spellSlotButtons[slotNum] = slotButton
		cooldownOverlays[slotNum] = cdOverlay
		cooldownLabels[slotNum] = cdLabel

		-- Button click handler
		slotButton.MouseButton1Click:Connect(function()
			if isMobile then
				-- Mobile: tap to select and cast
				if SpellCastRequested then
					SpellCastRequested:Fire(slotNum)
				end
			else
				-- Desktop: click to select only
				selectedSlot = slotNum
				updateSlotSelection(slotNum)
				if SlotChanged then
					-- Sync with SpellController (this is just UI selection)
				end
			end
		end)

		-- Hover effects (desktop only)
		if not isMobile then
			slotButton.MouseEnter:Connect(function()
				if slotButton.BackgroundTransparency > 0.1 then
					TweenService:Create(slotButton, TweenInfo.new(0.15), {
						BackgroundTransparency = 0.2,
					}):Play()
				end
			end)

			slotButton.MouseLeave:Connect(function()
				local isSelected = (selectedSlot == slotNum)
				TweenService:Create(slotButton, TweenInfo.new(0.15), {
					BackgroundTransparency = isSelected and 0.2 or 0.4,
				}):Play()
			end)
		end
	end
end

--[[
	Updates the visual selection state of spell slot buttons.

	@param slot number -- The newly selected slot
]]
function updateSlotSelection(slot: number)
	for slotNum, button in pairs(spellSlotButtons) do
		local stroke = button:FindFirstChild("SelectionStroke") :: UIStroke?
		if stroke then
			stroke.Transparency = (slotNum == slot) and 0 or 1
		end
		button.BackgroundTransparency = (slotNum == slot) and 0.2 or 0.4
	end
end

--------------------------------------------------------------------------------
-- Cooldown Display
--------------------------------------------------------------------------------

--[[
	Starts a cooldown visual on the given spell slot.
	Shows a dark overlay with countdown text.

	@param slot number -- The slot number
	@param duration number -- Cooldown duration in seconds
]]
local function startCooldownDisplay(slot: number, duration: number)
	local overlay = cooldownOverlays[slot]
	local label = cooldownLabels[slot]
	if not overlay or not label then return end

	-- Show overlay
	overlay.BackgroundTransparency = 0.4
	label.Visible = true

	local endTime = os.clock() + duration

	-- Update cooldown countdown each frame
	local connection: RBXScriptConnection?
	connection = RunService.Heartbeat:Connect(function()
		local remaining = endTime - os.clock()
		if remaining <= 0 then
			-- Cooldown finished
			overlay.BackgroundTransparency = 1
			label.Visible = false
			label.Text = ""
			if connection then
				connection:Disconnect()
			end
		else
			label.Text = string.format("%.1f", remaining)
		end
	end)
end

--------------------------------------------------------------------------------
-- Popups: Feedback Text
--------------------------------------------------------------------------------

--[[
	Shows a brief feedback text in the center of the screen.
	Used for puzzle results and other quick notifications.

	@param message string -- The message to display
	@param color Color3 -- Text color
]]
local function showFeedbackText(message: string, color: Color3)
	local feedbackGui = Instance.new("ScreenGui")
	feedbackGui.Name = "FeedbackPopup"
	feedbackGui.ResetOnSpawn = false
	feedbackGui.DisplayOrder = 10
	feedbackGui.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 300, 0, 60)
	label.Position = UDim2.new(0.5, -150, 0.4, -30)
	label.BackgroundColor3 = COLORS.background
	label.BackgroundTransparency = 0.15
	label.Text = message
	label.TextSize = 28
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color
	label.Parent = feedbackGui
	addCorner(label)

	-- Scale in
	label.Size = UDim2.new(0, 0, 0, 0)
	label.Position = UDim2.new(0.5, 0, 0.4, 0)
	TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 300, 0, 60),
		Position = UDim2.new(0.5, -150, 0.4, -30),
	}):Play()

	-- Fade out and remove
	task.delay(1.5, function()
		TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.6, function()
			feedbackGui:Destroy()
		end)
	end)
end

--------------------------------------------------------------------------------
-- Popups: Level Complete Reward Popup
--------------------------------------------------------------------------------

--[[
	Creates a full-screen overlay with a centered reward card.
	Displays coins earned, spells unlocked, pets, and balloons.

	@param rewardData table -- { coins: number, spell: string?, pet: string?, balloon: string? }
]]
local function showRewardPopup(rewardData: any)
	local popupGui = Instance.new("ScreenGui")
	popupGui.Name = "RewardPopup"
	popupGui.ResetOnSpawn = false
	popupGui.DisplayOrder = 20
	popupGui.Parent = playerGui

	-- Full-screen overlay
	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = COLORS.overlay
	overlay.BackgroundTransparency = 1
	overlay.Parent = popupGui

	TweenService:Create(overlay, TweenInfo.new(0.3), {
		BackgroundTransparency = 0.5,
	}):Play()

	-- Reward card
	local card = Instance.new("Frame")
	card.Name = "RewardCard"
	card.Size = UDim2.new(0, 320, 0, 380)
	card.Position = UDim2.new(0.5, -160, 0.5, -190)
	card.BackgroundColor3 = COLORS.background
	card.BackgroundTransparency = 0.05
	card.Parent = popupGui
	addCorner(card)
	addStroke(card, COLORS.gold, 2)

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -32, 0, 40)
	title.Position = UDim2.new(0, 16, 0, 16)
	title.BackgroundTransparency = 1
	title.Text = "Level Complete!"
	title.TextSize = 26
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = COLORS.gold
	title.Parent = card

	-- Rewards list container
	local rewardsList = Instance.new("Frame")
	rewardsList.Size = UDim2.new(1, -32, 0, 200)
	rewardsList.Position = UDim2.new(0, 16, 0, 70)
	rewardsList.BackgroundTransparency = 1
	rewardsList.Parent = card

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 12)
	listLayout.Parent = rewardsList

	-- Helper to add a reward line
	local function addRewardLine(icon: string, text: string, lineColor: Color3)
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 32)
		line.BackgroundColor3 = lineColor
		line.BackgroundTransparency = 0.85
		line.Parent = rewardsList
		addCorner(line, CORNER_RADIUS_SM)

		local lineLabel = Instance.new("TextLabel")
		lineLabel.Size = UDim2.new(1, -16, 1, 0)
		lineLabel.Position = UDim2.new(0, 12, 0, 0)
		lineLabel.BackgroundTransparency = 1
		lineLabel.Text = icon .. "  " .. text
		lineLabel.TextSize = 16
		lineLabel.Font = Enum.Font.GothamMedium
		lineLabel.TextColor3 = COLORS.white
		lineLabel.TextXAlignment = Enum.TextXAlignment.Left
		lineLabel.Parent = line
	end

	-- Add reward lines based on data
	if rewardData then
		if rewardData.coins and rewardData.coins > 0 then
			addRewardLine("+", rewardData.coins .. " Coins", COLORS.gold)
		end
		if rewardData.spell and rewardData.spell ~= "" then
			local spellConfig = SpellModule.getSpell(rewardData.spell)
			local spellName = spellConfig and spellConfig.name or rewardData.spell
			addRewardLine("*", "Spell: " .. spellName, COLORS.purple)
		end
		if rewardData.pet and rewardData.pet ~= "" then
			addRewardLine("~", "Pet: " .. tostring(rewardData.pet), COLORS.success)
		end
		if rewardData.balloon and rewardData.balloon ~= "" then
			addRewardLine("^", "Balloon: " .. tostring(rewardData.balloon), Color3.fromRGB(236, 72, 153))
		end
	end

	-- Continue button
	local continueBtn = Instance.new("TextButton")
	continueBtn.Name = "ContinueBtn"
	continueBtn.Size = UDim2.new(1, -48, 0, 48)
	continueBtn.Position = UDim2.new(0, 24, 1, -68)
	continueBtn.BackgroundColor3 = COLORS.gold
	continueBtn.Text = "Continue"
	continueBtn.TextSize = 18
	continueBtn.Font = Enum.Font.GothamBold
	continueBtn.TextColor3 = COLORS.background
	continueBtn.AutoButtonColor = false
	continueBtn.Parent = card
	addCorner(continueBtn, CORNER_RADIUS_SM)

	-- Button hover effect
	continueBtn.MouseEnter:Connect(function()
		TweenService:Create(continueBtn, TweenInfo.new(0.15), {
			BackgroundColor3 = COLORS.goldDark,
		}):Play()
	end)
	continueBtn.MouseLeave:Connect(function()
		TweenService:Create(continueBtn, TweenInfo.new(0.15), {
			BackgroundColor3 = COLORS.gold,
		}):Play()
	end)

	-- Dismiss popup
	local function dismissPopup()
		TweenService:Create(overlay, TweenInfo.new(0.3), {
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, -160, 1.5, 0),
		}):Play()
		task.delay(0.4, function()
			popupGui:Destroy()
		end)
	end

	continueBtn.MouseButton1Click:Connect(dismissPopup)

	-- Scale-in animation for card
	card.Position = UDim2.new(0.5, -160, 1.5, 0)
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -160, 0.5, -190),
	}):Play()

	-- Auto-dismiss after 5 seconds
	task.delay(5, function()
		if popupGui and popupGui.Parent then
			dismissPopup()
		end
	end)
end

--------------------------------------------------------------------------------
-- Popups: Daily Reward
--------------------------------------------------------------------------------

--[[
	Shows the daily reward popup with a 7-day calendar and claim button.

	@param dailyData table -- { currentDay: number, claimed: boolean, rewards: {any}? }
]]
local function showDailyRewardPopup(dailyData: any)
	local currentDay = dailyData and dailyData.currentDay or 1
	local alreadyClaimed = dailyData and dailyData.claimed or false

	local popupGui = Instance.new("ScreenGui")
	popupGui.Name = "DailyRewardPopup"
	popupGui.ResetOnSpawn = false
	popupGui.DisplayOrder = 25
	popupGui.Parent = playerGui

	-- Full-screen overlay
	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = COLORS.overlay
	overlay.BackgroundTransparency = 1
	overlay.Parent = popupGui

	TweenService:Create(overlay, TweenInfo.new(0.3), {
		BackgroundTransparency = 0.5,
	}):Play()

	-- Daily reward card
	local card = Instance.new("Frame")
	card.Name = "DailyCard"
	card.Size = UDim2.new(0, 340, 0, 420)
	card.Position = UDim2.new(0.5, -170, 0.5, -210)
	card.BackgroundColor3 = COLORS.background
	card.BackgroundTransparency = 0.05
	card.Parent = popupGui
	addCorner(card)
	addStroke(card, COLORS.gold, 2)

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -32, 0, 36)
	title.Position = UDim2.new(0, 16, 0, 16)
	title.BackgroundTransparency = 1
	title.Text = "Daily Reward"
	title.TextSize = 24
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = COLORS.gold
	title.Parent = card

	-- Subtitle
	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, -32, 0, 20)
	subtitle.Position = UDim2.new(0, 16, 0, 52)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "Day " .. currentDay .. " of 7"
	subtitle.TextSize = 14
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextColor3 = COLORS.textMuted
	subtitle.Parent = card

	-- Calendar grid (7 days in a row)
	local calendarFrame = Instance.new("Frame")
	calendarFrame.Size = UDim2.new(1, -32, 0, 200)
	calendarFrame.Position = UDim2.new(0, 16, 0, 84)
	calendarFrame.BackgroundTransparency = 1
	calendarFrame.Parent = card

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0, 38, 0, 85)
	gridLayout.CellPadding = UDim2.new(0, 6, 0, 8)
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = calendarFrame

	-- Default daily coin rewards
	local dayRewards = { 10, 20, 30, 40, 50, 75, 150 }

	for day = 1, 7 do
		local dayFrame = Instance.new("Frame")
		dayFrame.Name = "Day_" .. day
		dayFrame.LayoutOrder = day
		dayFrame.BackgroundTransparency = 1
		dayFrame.Parent = calendarFrame

		-- Day box
		local dayBox = Instance.new("Frame")
		dayBox.Size = UDim2.new(1, 0, 0, 56)
		dayBox.Position = UDim2.new(0, 0, 0, 18)
		dayBox.Parent = dayFrame

		local isPast = day < currentDay
		local isCurrent = day == currentDay
		local isFuture = day > currentDay

		if isPast then
			dayBox.BackgroundColor3 = COLORS.success
			dayBox.BackgroundTransparency = 0.6
		elseif isCurrent then
			dayBox.BackgroundColor3 = COLORS.gold
			dayBox.BackgroundTransparency = 0.2
		else
			dayBox.BackgroundColor3 = COLORS.backgroundLight
			dayBox.BackgroundTransparency = 0.5
		end
		addCorner(dayBox, CORNER_RADIUS_SM)

		if isCurrent then
			addStroke(dayBox, COLORS.gold, 2)
		end

		-- Day number label
		local dayLabel = Instance.new("TextLabel")
		dayLabel.Size = UDim2.new(1, 0, 0, 16)
		dayLabel.Position = UDim2.new(0, 0, 0, 0)
		dayLabel.BackgroundTransparency = 1
		dayLabel.Text = "Day " .. day
		dayLabel.TextSize = 10
		dayLabel.Font = Enum.Font.GothamBold
		dayLabel.TextColor3 = isCurrent and COLORS.gold or COLORS.textMuted
		dayLabel.Parent = dayFrame

		-- Reward amount
		local rewardLabel = Instance.new("TextLabel")
		rewardLabel.Size = UDim2.new(1, 0, 1, -8)
		rewardLabel.Position = UDim2.new(0, 0, 0, 4)
		rewardLabel.BackgroundTransparency = 1
		rewardLabel.Text = tostring(dayRewards[day] or 10)
		rewardLabel.TextSize = 16
		rewardLabel.Font = Enum.Font.GothamBold
		rewardLabel.TextColor3 = isPast and COLORS.success or (isCurrent and COLORS.background or COLORS.white)
		rewardLabel.Parent = dayBox

		-- Checkmark for past days
		if isPast then
			local checkmark = Instance.new("TextLabel")
			checkmark.Size = UDim2.new(1, 0, 0, 14)
			checkmark.Position = UDim2.new(0, 0, 1, -16)
			checkmark.BackgroundTransparency = 1
			checkmark.Text = "Done"
			checkmark.TextSize = 9
			checkmark.Font = Enum.Font.GothamMedium
			checkmark.TextColor3 = COLORS.success
			checkmark.Parent = dayBox
		end
	end

	-- Claim button
	local claimBtn = Instance.new("TextButton")
	claimBtn.Name = "ClaimBtn"
	claimBtn.Size = UDim2.new(1, -48, 0, 48)
	claimBtn.Position = UDim2.new(0, 24, 1, -68)
	claimBtn.Text = alreadyClaimed and "Already Claimed" or "Claim Reward"
	claimBtn.TextSize = 18
	claimBtn.Font = Enum.Font.GothamBold
	claimBtn.AutoButtonColor = false
	claimBtn.Parent = card
	addCorner(claimBtn, CORNER_RADIUS_SM)

	if alreadyClaimed then
		claimBtn.BackgroundColor3 = COLORS.backgroundLight
		claimBtn.TextColor3 = COLORS.textMuted
	else
		claimBtn.BackgroundColor3 = COLORS.gold
		claimBtn.TextColor3 = COLORS.background

		-- Hover
		claimBtn.MouseEnter:Connect(function()
			TweenService:Create(claimBtn, TweenInfo.new(0.15), {
				BackgroundColor3 = COLORS.goldDark,
			}):Play()
		end)
		claimBtn.MouseLeave:Connect(function()
			TweenService:Create(claimBtn, TweenInfo.new(0.15), {
				BackgroundColor3 = COLORS.gold,
			}):Play()
		end)
	end

	-- Dismiss function
	local function dismissPopup()
		TweenService:Create(overlay, TweenInfo.new(0.3), {
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, -170, 1.5, 0),
		}):Play()
		task.delay(0.4, function()
			popupGui:Destroy()
		end)
	end

	-- Claim action
	claimBtn.MouseButton1Click:Connect(function()
		if not alreadyClaimed then
			ClaimDailyRewardEvent:FireServer()
			alreadyClaimed = true
			claimBtn.Text = "Claimed!"
			claimBtn.BackgroundColor3 = COLORS.success
			claimBtn.TextColor3 = COLORS.white

			-- Show coin animation on the coin counter
			task.delay(0.5, function()
				dismissPopup()
			end)
		else
			dismissPopup()
		end
	end)

	-- Scale-in animation
	card.Position = UDim2.new(0.5, -170, 1.5, 0)
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -170, 0.5, -210),
	}):Play()

	-- Click overlay to dismiss
	local overlayButton = Instance.new("TextButton")
	overlayButton.Size = UDim2.new(1, 0, 1, 0)
	overlayButton.BackgroundTransparency = 1
	overlayButton.Text = ""
	overlayButton.ZIndex = -1
	overlayButton.Parent = popupGui
	overlayButton.MouseButton1Click:Connect(dismissPopup)
end

--------------------------------------------------------------------------------
-- Spell Unlock Flash Effect
--------------------------------------------------------------------------------

--[[
	Flashes the newly unlocked spell slot with a bright animation.

	@param spellId string -- The spell ID that was unlocked
]]
local function flashSpellSlot(spellId: string)
	local spellConfig = SpellModule.getSpell(spellId)
	if not spellConfig then return end

	local slotNum = spellConfig.slot
	local button = spellSlotButtons[slotNum]
	if not button then return end

	-- Flash white then back to spell color
	local originalColor = spellConfig.color

	for i = 1, 3 do
		task.delay((i - 1) * 0.3, function()
			if button and button.Parent then
				TweenService:Create(button, TweenInfo.new(0.15), {
					BackgroundColor3 = COLORS.white,
					BackgroundTransparency = 0,
				}):Play()

				task.delay(0.15, function()
					if button and button.Parent then
						TweenService:Create(button, TweenInfo.new(0.15), {
							BackgroundColor3 = originalColor,
							BackgroundTransparency = 0.4,
						}):Play()
					end
				end)
			end
		end)
	end

	-- Show unlock notification
	showFeedbackText("New Spell: " .. spellConfig.name .. "!", COLORS.purple)
end

--------------------------------------------------------------------------------
-- Coin Update Animation
--------------------------------------------------------------------------------

--[[
	Updates the coin counter with a bounce animation.

	@param newAmount number -- The new coin count
]]
local function updateCoinDisplay(newAmount: number)
	currentCoins = newAmount
	if not coinLabel then return end

	coinLabel.Text = tostring(newAmount)

	-- Bounce animation: scale up then back
	local originalSize = coinLabel.TextSize

	TweenService:Create(coinLabel, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		TextSize = originalSize + 6,
	}):Play()

	task.delay(0.15, function()
		if coinLabel then
			TweenService:Create(coinLabel, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TextSize = originalSize,
			}):Play()
		end
	end)
end

--------------------------------------------------------------------------------
-- Event Listeners
--------------------------------------------------------------------------------

-- Update coins display
UpdateCoinsEvent.OnClientEvent:Connect(function(newAmount: number)
	updateCoinDisplay(newAmount)
end)

-- Spell unlocked: flash the slot
SpellUnlockedEvent.OnClientEvent:Connect(function(spellId: string)
	flashSpellSlot(spellId)
end)

-- Puzzle result feedback
PuzzleResultEvent.OnClientEvent:Connect(function(success: boolean)
	if success then
		showFeedbackText("Correct!", COLORS.success)
	else
		showFeedbackText("Try Again!", COLORS.error)
	end
end)

-- Level complete: show reward popup
LevelCompleteEvent.OnClientEvent:Connect(function(rewardData: any)
	-- Show level name if provided
	if rewardData and rewardData.levelName then
		showLevelName(rewardData.levelName .. " Complete!")
	end
	task.delay(0.5, function()
		showRewardPopup(rewardData)
	end)
end)

-- Daily reward popup
ShowDailyRewardEvent.OnClientEvent:Connect(function(dailyData: any)
	showDailyRewardPopup(dailyData)
end)

-- Listen for slot changes from SpellController
if SlotChanged then
	SlotChanged.Event:Connect(function(slot: number)
		selectedSlot = slot
		updateSlotSelection(slot)
	end)
end

-- Listen for cooldown starts from SpellController
if CooldownStarted then
	CooldownStarted.Event:Connect(function(slot: number, duration: number)
		startCooldownDisplay(slot, duration)
	end)
end

--------------------------------------------------------------------------------
-- Initialization
--------------------------------------------------------------------------------

createCoinCounter()
createLevelNameDisplay()
createSpellBar()

-- Set initial selection
updateSlotSelection(1)

print("[UIController] UI loaded successfully")
