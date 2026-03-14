--[[
	LightingManager.lua
	Arthur and the Magical World

	Server-side ModuleScript that configures lighting per level with smooth
	transitions between presets using TweenService.
]]

local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LightingManager = {}

-- ============================================================================
-- Lighting Presets
-- ============================================================================

local TRANSITION_DURATION = 1 -- seconds

local presets = {
	lobby = {
		ClockTime = 14,
		Brightness = 2,
		Ambient = Color3.fromRGB(140, 130, 160),
		OutdoorAmbient = Color3.fromRGB(170, 160, 190),
		FogEnd = 10000,
		FogColor = Color3.fromRGB(200, 190, 220),
		Bloom = {
			Enabled = true,
			Intensity = 0.3,
			Size = 24,
			Threshold = 0.8,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = 0.02,
			Contrast = 0.05,
			Saturation = 0.1,
			TintColor = Color3.fromRGB(255, 220, 230), -- pink tint
		},
		Atmosphere = nil,
		DepthOfField = nil,
	},

	candy_forest = {
		ClockTime = 12,
		Brightness = 2.5,
		Ambient = Color3.fromRGB(120, 160, 120),
		OutdoorAmbient = Color3.fromRGB(150, 200, 150),
		FogEnd = 10000,
		FogColor = Color3.fromRGB(180, 220, 180),
		Bloom = {
			Enabled = true,
			Intensity = 0.2,
			Size = 20,
			Threshold = 0.9,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = 0.05,
			Contrast = 0.1,
			Saturation = 0.2,
			TintColor = Color3.fromRGB(240, 255, 240),
		},
		Atmosphere = {
			Enabled = true,
			Density = 0.2,
			Offset = 0.25,
			Color = Color3.fromRGB(200, 230, 200),
			Decay = Color3.fromRGB(180, 210, 180),
			Glare = 0.1,
			Haze = 2,
		},
		DepthOfField = nil,
	},

	chocolate_river = {
		ClockTime = 16,
		Brightness = 2,
		Ambient = Color3.fromRGB(160, 130, 90),
		OutdoorAmbient = Color3.fromRGB(190, 160, 110),
		FogEnd = 800,
		FogColor = Color3.fromRGB(180, 150, 100),
		Bloom = {
			Enabled = true,
			Intensity = 0.25,
			Size = 28,
			Threshold = 0.75,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = 0.03,
			Contrast = 0.08,
			Saturation = 0.15,
			TintColor = Color3.fromRGB(255, 230, 190), -- warm amber tint
		},
		Atmosphere = {
			Enabled = true,
			Density = 0.1,
			Offset = 0.15,
			Color = Color3.fromRGB(200, 170, 130),
			Decay = Color3.fromRGB(180, 150, 110),
			Glare = 0.05,
			Haze = 1.5,
		},
		DepthOfField = nil,
	},

	jelly_cave = {
		ClockTime = 0,
		Brightness = 0.5,
		Ambient = Color3.fromRGB(20, 15, 30),
		OutdoorAmbient = Color3.fromRGB(10, 8, 20),
		FogEnd = 100,
		FogColor = Color3.fromRGB(15, 10, 25),
		Bloom = nil, -- NO bloom
		ColorCorrection = {
			Enabled = true,
			Brightness = -0.05,
			Contrast = 0.3,
			Saturation = 0.05,
			TintColor = Color3.fromRGB(200, 180, 255),
		},
		Atmosphere = nil,
		DepthOfField = {
			Enabled = true,
			FarIntensity = 0.5,
			FocusDistance = 30,
			InFocusRadius = 20,
			NearIntensity = 0.2,
		},
	},

	cloud_world = {
		ClockTime = 10,
		Brightness = 3,
		Ambient = Color3.fromRGB(140, 180, 230),
		OutdoorAmbient = Color3.fromRGB(180, 210, 255),
		FogEnd = 10000,
		FogColor = Color3.fromRGB(220, 235, 255),
		Bloom = {
			Enabled = true,
			Intensity = 0.4,
			Size = 32,
			Threshold = 0.7,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = 0.08,
			Contrast = 0.05,
			Saturation = 0.1,
			TintColor = Color3.fromRGB(230, 240, 255),
		},
		Atmosphere = {
			Enabled = true,
			Density = 0.35,
			Offset = 0.5,
			Color = Color3.fromRGB(230, 240, 255),
			Decay = Color3.fromRGB(200, 220, 255),
			Glare = 0.2,
			Haze = 6,
		},
		DepthOfField = nil,
	},

	balloon_palace = {
		ClockTime = 18,
		Brightness = 2.2,
		Ambient = Color3.fromRGB(160, 120, 180),
		OutdoorAmbient = Color3.fromRGB(190, 150, 210),
		FogEnd = 5000,
		FogColor = Color3.fromRGB(200, 170, 220),
		Bloom = {
			Enabled = true,
			Intensity = 0.5,
			Size = 36,
			Threshold = 0.65,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = 0.06,
			Contrast = 0.1,
			Saturation = 0.25,
			TintColor = Color3.fromRGB(255, 220, 250), -- sparkle / warm pink
		},
		Atmosphere = {
			Enabled = true,
			Density = 0.15,
			Offset = 0.2,
			Color = Color3.fromRGB(220, 190, 240),
			Decay = Color3.fromRGB(200, 170, 220),
			Glare = 0.15,
			Haze = 2,
		},
		DepthOfField = nil,
	},

	boss_fight = {
		ClockTime = 21,
		Brightness = 1,
		Ambient = Color3.fromRGB(80, 30, 30),
		OutdoorAmbient = Color3.fromRGB(60, 20, 20),
		FogEnd = 300,
		FogColor = Color3.fromRGB(40, 15, 15),
		Bloom = {
			Enabled = true,
			Intensity = 0.6,
			Size = 40,
			Threshold = 0.6,
		},
		ColorCorrection = {
			Enabled = true,
			Brightness = -0.08,
			Contrast = 0.25,
			Saturation = -0.1,
			TintColor = Color3.fromRGB(255, 180, 180), -- red tint
		},
		Atmosphere = {
			Enabled = true,
			Density = 0.4,
			Offset = 0.1,
			Color = Color3.fromRGB(80, 30, 30),
			Decay = Color3.fromRGB(50, 15, 15),
			Glare = 0,
			Haze = 4,
		},
		DepthOfField = {
			Enabled = true,
			FarIntensity = 0.3,
			FocusDistance = 50,
			InFocusRadius = 30,
			NearIntensity = 0.1,
		},
	},
}

-- ============================================================================
-- Effect References (for cleanup)
-- ============================================================================

local managedEffects = {
	BloomEffect = nil,
	ColorCorrectionEffect = nil,
	Atmosphere = nil,
	DepthOfFieldEffect = nil,
}

-- ============================================================================
-- Internal Helpers
-- ============================================================================

local function getOrCreateEffect(className, name)
	-- Check if we already have a managed reference
	if managedEffects[className] and managedEffects[className].Parent then
		return managedEffects[className]
	end

	-- Look for an existing one in Lighting
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		managedEffects[className] = existing
		return existing
	end

	-- Create a new one
	local effect = Instance.new(className)
	effect.Name = name or className
	effect.Parent = Lighting
	managedEffects[className] = effect
	return effect
end

local function removeEffect(className)
	if managedEffects[className] and managedEffects[className].Parent then
		managedEffects[className]:Destroy()
		managedEffects[className] = nil
	else
		-- Also check Lighting directly
		local existing = Lighting:FindFirstChildOfClass(className)
		if existing then
			existing:Destroy()
		end
		managedEffects[className] = nil
	end
end

local function cleanupAllEffects()
	removeEffect("BloomEffect")
	removeEffect("ColorCorrectionEffect")
	removeEffect("Atmosphere")
	removeEffect("DepthOfFieldEffect")
end

local function applyBloom(bloomConfig)
	if not bloomConfig then
		removeEffect("BloomEffect")
		return
	end

	local bloom = getOrCreateEffect("BloomEffect", "ManagedBloom")
	bloom.Enabled = bloomConfig.Enabled
	bloom.Intensity = bloomConfig.Intensity
	bloom.Size = bloomConfig.Size
	bloom.Threshold = bloomConfig.Threshold
end

local function applyColorCorrection(ccConfig)
	if not ccConfig then
		removeEffect("ColorCorrectionEffect")
		return
	end

	local cc = getOrCreateEffect("ColorCorrectionEffect", "ManagedColorCorrection")
	cc.Enabled = ccConfig.Enabled
	cc.Brightness = ccConfig.Brightness
	cc.Contrast = ccConfig.Contrast
	cc.Saturation = ccConfig.Saturation
	cc.TintColor = ccConfig.TintColor
end

local function applyAtmosphere(atmosConfig)
	if not atmosConfig then
		removeEffect("Atmosphere")
		return
	end

	local atmos = getOrCreateEffect("Atmosphere", "ManagedAtmosphere")
	atmos.Enabled = atmosConfig.Enabled
	atmos.Density = atmosConfig.Density
	atmos.Offset = atmosConfig.Offset
	atmos.Color = atmosConfig.Color
	atmos.Decay = atmosConfig.Decay
	atmos.Glare = atmosConfig.Glare
	atmos.Haze = atmosConfig.Haze
end

local function applyDepthOfField(dofConfig)
	if not dofConfig then
		removeEffect("DepthOfFieldEffect")
		return
	end

	local dof = getOrCreateEffect("DepthOfFieldEffect", "ManagedDepthOfField")
	dof.Enabled = dofConfig.Enabled
	dof.FarIntensity = dofConfig.FarIntensity
	dof.FocusDistance = dofConfig.FocusDistance
	dof.InFocusRadius = dofConfig.InFocusRadius
	dof.NearIntensity = dofConfig.NearIntensity
end

-- ============================================================================
-- Public API
-- ============================================================================

--- Returns the preset configuration table for a given preset name.
--- @param presetName string
--- @return table|nil
function LightingManager.getPreset(presetName)
	local preset = presets[presetName]
	if not preset then
		warn("[LightingManager] Unknown preset: " .. tostring(presetName))
		return nil
	end

	-- Return a shallow copy to prevent external mutation
	local copy = {}
	for key, value in pairs(preset) do
		copy[key] = value
	end
	return copy
end

--- Smoothly transitions the Lighting properties to the specified preset over
--- TRANSITION_DURATION seconds. Post-processing effects are applied instantly
--- after cleaning up old effects.
--- @param presetName string
function LightingManager.applyPreset(presetName)
	local preset = presets[presetName]
	if not preset then
		warn("[LightingManager] Cannot apply unknown preset: " .. tostring(presetName))
		return
	end

	print("[LightingManager] Transitioning to preset: " .. presetName)

	-- Clean up old post-processing effects before applying new ones
	cleanupAllEffects()

	-- Tween the core Lighting properties for a smooth transition
	local tweenInfo = TweenInfo.new(
		TRANSITION_DURATION,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.InOut
	)

	local lightingGoal = {
		ClockTime = preset.ClockTime,
		Brightness = preset.Brightness,
		Ambient = preset.Ambient,
		OutdoorAmbient = preset.OutdoorAmbient,
		FogEnd = preset.FogEnd,
		FogColor = preset.FogColor,
	}

	local tween = TweenService:Create(Lighting, tweenInfo, lightingGoal)
	tween:Play()

	-- Apply post-processing effects (these don't tween well, so apply directly)
	applyBloom(preset.Bloom)
	applyColorCorrection(preset.ColorCorrection)
	applyAtmosphere(preset.Atmosphere)
	applyDepthOfField(preset.DepthOfField)

	-- Wait for the tween to complete
	tween.Completed:Wait()

	print("[LightingManager] Preset applied: " .. presetName)
end

return LightingManager
