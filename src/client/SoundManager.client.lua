--[[
	SoundManager.client.lua
	Arthur and the Magical World

	Client-side LocalScript that manages all game audio: background music
	and sound effects. Creates Sound instances with placeholder asset IDs
	that should be replaced with real Roblox audio library IDs.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-------------------------------------------------------------------------------
-- Module table
-------------------------------------------------------------------------------
local SoundManager = {}

-------------------------------------------------------------------------------
-- Volume settings (0 to 1)
-------------------------------------------------------------------------------
local musicVolume = 0.5
local sfxVolume = 0.7

-------------------------------------------------------------------------------
-- SoundGroup containers
-------------------------------------------------------------------------------
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "MusicGroup"
musicGroup.Volume = musicVolume
musicGroup.Parent = playerGui

local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "SFXGroup"
sfxGroup.Volume = sfxVolume
sfxGroup.Parent = playerGui

-------------------------------------------------------------------------------
-- Currently playing music reference
-------------------------------------------------------------------------------
local currentMusic: Sound? = nil
local currentTrackName: string? = nil

-------------------------------------------------------------------------------
-- Music track definitions
-- TODO: Replace all SoundId values (0) with real Roblox audio asset IDs.
-------------------------------------------------------------------------------
local MusicTracks = {
	lobby = {
		SoundId = "rbxassetid://0", -- TODO: Calm magical/whimsical theme for the lobby
		Volume = 0.5,
		Looped = true,
	},
	level_1_candy_forest = {
		SoundId = "rbxassetid://0", -- TODO: Upbeat adventure music for Candy Forest
		Volume = 0.5,
		Looped = true,
	},
	level_2_chocolate_river = {
		SoundId = "rbxassetid://0", -- TODO: Playful flowing music for Chocolate River
		Volume = 0.5,
		Looped = true,
	},
	level_3_jelly_cave = {
		SoundId = "rbxassetid://0", -- TODO: Mysterious/spooky-cute music for Jelly Cave
		Volume = 0.5,
		Looped = true,
	},
	level_4_cloud_world = {
		SoundId = "rbxassetid://0", -- TODO: Airy/ethereal music for Cloud World
		Volume = 0.5,
		Looped = true,
	},
	level_5_balloon_palace = {
		SoundId = "rbxassetid://0", -- TODO: Epic/grand music for Balloon Palace
		Volume = 0.5,
		Looped = true,
	},
	boss_fight = {
		SoundId = "rbxassetid://0", -- TODO: Intense dramatic boss fight music
		Volume = 0.6,
		Looped = true,
	},
	victory = {
		SoundId = "rbxassetid://0", -- TODO: Triumphant fanfare (short, non-looping)
		Volume = 0.6,
		Looped = false,
	},
}

-------------------------------------------------------------------------------
-- Sound effect definitions
-- TODO: Replace all SoundId values (0) with real Roblox audio asset IDs.
-------------------------------------------------------------------------------
local SFXDefinitions = {
	coin_collect = {
		SoundId = "rbxassetid://0", -- TODO: Short sparkle ding for coin collection
		Volume = 0.6,
	},
	spell_cast = {
		SoundId = "rbxassetid://0", -- TODO: Magical whoosh for casting spells
		Volume = 0.7,
	},
	spell_shield = {
		SoundId = "rbxassetid://0", -- TODO: Bubble pop / shield-up sound
		Volume = 0.6,
	},
	spell_burst = {
		SoundId = "rbxassetid://0", -- TODO: Colorful explosion burst sound
		Volume = 0.7,
	},
	enemy_defeat = {
		SoundId = "rbxassetid://0", -- TODO: Poof/pop when enemy is defeated
		Volume = 0.6,
	},
	checkpoint_activate = {
		SoundId = "rbxassetid://0", -- TODO: Chime for checkpoint activation
		Volume = 0.6,
	},
	portal_enter = {
		SoundId = "rbxassetid://0", -- TODO: Whoosh/warp sound for entering portals
		Volume = 0.7,
	},
	level_complete = {
		SoundId = "rbxassetid://0", -- TODO: Victory jingle for level completion
		Volume = 0.7,
	},
	button_click = {
		SoundId = "rbxassetid://0", -- TODO: UI click sound for buttons
		Volume = 0.4,
	},
	jump = {
		SoundId = "rbxassetid://0", -- TODO: Soft bounce sound for jumping
		Volume = 0.4,
	},
	damage = {
		SoundId = "rbxassetid://0", -- TODO: Soft thud when player takes damage
		Volume = 0.5,
	},
	puzzle_correct = {
		SoundId = "rbxassetid://0", -- TODO: Success ding for correct puzzle answer
		Volume = 0.6,
	},
	puzzle_wrong = {
		SoundId = "rbxassetid://0", -- TODO: Error buzz for wrong puzzle answer
		Volume = 0.5,
	},
	boss_roar = {
		SoundId = "rbxassetid://0", -- TODO: Dramatic roar/growl for boss entrance
		Volume = 0.8,
	},
	boss_defeat = {
		SoundId = "rbxassetid://0", -- TODO: Epic victory sound for defeating a boss
		Volume = 0.8,
	},
}

-------------------------------------------------------------------------------
-- Persistent music Sound instances (created once, reused)
-------------------------------------------------------------------------------
local musicInstances: { [string]: Sound } = {}

local function getMusicInstance(trackName: string): Sound?
	if musicInstances[trackName] then
		return musicInstances[trackName]
	end

	local trackDef = MusicTracks[trackName]
	if not trackDef then
		warn("[SoundManager] Unknown music track: " .. tostring(trackName))
		return nil
	end

	local sound = Instance.new("Sound")
	sound.Name = "Music_" .. trackName
	sound.SoundId = trackDef.SoundId
	sound.Volume = 0 -- start silent; crossfade will bring it up
	sound.Looped = trackDef.Looped
	sound.SoundGroup = musicGroup
	sound.Parent = playerGui

	musicInstances[trackName] = sound
	return sound
end

-------------------------------------------------------------------------------
-- playMusic(trackName)
-- Crossfade to a new music track. Fades out the current track over 1 second,
-- then fades in the new track over 1 second.
-------------------------------------------------------------------------------
function SoundManager.playMusic(trackName: string)
	if currentTrackName == trackName and currentMusic and currentMusic.IsPlaying then
		return -- already playing this track
	end

	local newSound = getMusicInstance(trackName)
	if not newSound then
		return
	end

	local trackDef = MusicTracks[trackName]
	local targetVolume = trackDef and trackDef.Volume or 0.5

	-- Fade out current music
	if currentMusic and currentMusic.IsPlaying then
		local fadingOut = currentMusic
		local fadeOutTween = TweenService:Create(
			fadingOut,
			TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Volume = 0 }
		)
		fadeOutTween:Play()
		fadeOutTween.Completed:Connect(function()
			fadingOut:Stop()
		end)
	end

	-- Fade in new music
	newSound.Volume = 0
	newSound:Play()

	local fadeInTween = TweenService:Create(
		newSound,
		TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Volume = targetVolume }
	)
	fadeInTween:Play()

	currentMusic = newSound
	currentTrackName = trackName
end

-------------------------------------------------------------------------------
-- stopMusic(fadeTime?)
-- Fade out the current music. Default fade time is 1 second.
-------------------------------------------------------------------------------
function SoundManager.stopMusic(fadeTime: number?)
	if not currentMusic or not currentMusic.IsPlaying then
		return
	end

	local duration = fadeTime or 1
	local fadingOut = currentMusic

	local tween = TweenService:Create(
		fadingOut,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = 0 }
	)
	tween:Play()
	tween.Completed:Connect(function()
		fadingOut:Stop()
	end)

	currentMusic = nil
	currentTrackName = nil
end

-------------------------------------------------------------------------------
-- playSFX(sfxName, position?)
-- Play a sound effect. If position (a BasePart) is provided, the sound is
-- created as a child of that part for 3D spatial audio. Otherwise it plays
-- as a 2D sound in PlayerGui. The Sound instance is destroyed after playback.
-------------------------------------------------------------------------------
function SoundManager.playSFX(sfxName: string, position: BasePart?)
	local sfxDef = SFXDefinitions[sfxName]
	if not sfxDef then
		warn("[SoundManager] Unknown SFX: " .. tostring(sfxName))
		return
	end

	local sound = Instance.new("Sound")
	sound.Name = "SFX_" .. sfxName
	sound.SoundId = sfxDef.SoundId
	sound.Volume = sfxDef.Volume
	sound.Looped = false
	sound.PlayOnRemove = false
	sound.SoundGroup = sfxGroup

	if position then
		-- 3D positional audio: parent to the given part
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = 100
		sound.Parent = position
	else
		-- 2D UI sound
		sound.Parent = playerGui
	end

	sound:Play()

	-- Destroy the Sound instance after it finishes playing
	sound.Ended:Connect(function()
		sound:Destroy()
	end)

	-- Safety cleanup: if the sound somehow never fires Ended (e.g. asset fails
	-- to load), destroy after a generous timeout
	task.delay(30, function()
		if sound and sound.Parent then
			sound:Destroy()
		end
	end)
end

-------------------------------------------------------------------------------
-- setMusicVolume(volume)
-- Set the master music volume (0 to 1). Applies to the SoundGroup so it
-- affects all music sounds immediately.
-------------------------------------------------------------------------------
function SoundManager.setMusicVolume(volume: number)
	musicVolume = math.clamp(volume, 0, 1)
	musicGroup.Volume = musicVolume
end

-------------------------------------------------------------------------------
-- setSFXVolume(volume)
-- Set the master SFX volume (0 to 1). Applies to the SoundGroup so it
-- affects all sound effects immediately.
-------------------------------------------------------------------------------
function SoundManager.setSFXVolume(volume: number)
	sfxVolume = math.clamp(volume, 0, 1)
	sfxGroup.Volume = sfxVolume
end

-------------------------------------------------------------------------------
-- Event listeners
-- Hook into game RemoteEvents to automatically play sounds in response to
-- gameplay actions. Events are expected under ReplicatedStorage.Events.
-------------------------------------------------------------------------------
local function safeGetEvent(name: string): RemoteEvent?
	local eventsFolder = ReplicatedStorage:FindFirstChild("Events")
	if not eventsFolder then
		return nil
	end
	return eventsFolder:FindFirstChild(name) :: RemoteEvent?
end

local function connectEvent(eventName: string, callback: (...any) -> ())
	local event = safeGetEvent(eventName)
	if event then
		(event :: RemoteEvent).OnClientEvent:Connect(callback)
	end
end

-- Wait for Events folder to exist, then wire up listeners
task.spawn(function()
	local eventsFolder = ReplicatedStorage:WaitForChild("Events", 15)
	if not eventsFolder then
		warn("[SoundManager] Events folder not found in ReplicatedStorage. Sound events will not fire.")
		return
	end

	-- Coin collection
	connectEvent("UpdateCoins", function()
		SoundManager.playSFX("coin_collect")
	end)

	-- Enemy defeated (optionally receives the enemy model/part for 3D audio)
	connectEvent("EnemyDefeated", function(enemyPart: BasePart?)
		SoundManager.playSFX("enemy_defeat", enemyPart)
	end)

	-- Level complete
	connectEvent("LevelComplete", function()
		SoundManager.playSFX("level_complete")
	end)

	-- Checkpoint activated (optionally receives checkpoint part)
	connectEvent("CheckpointActivated", function(checkpointPart: BasePart?)
		SoundManager.playSFX("checkpoint_activate", checkpointPart)
	end)

	-- Portal entered
	connectEvent("PortalEnter", function()
		SoundManager.playSFX("portal_enter")
	end)

	-- Player damaged
	connectEvent("PlayerDamaged", function()
		SoundManager.playSFX("damage")
	end)

	-- Spell cast (type determines which SFX)
	connectEvent("SpellCast", function(spellType: string?)
		if spellType == "shield" then
			SoundManager.playSFX("spell_shield")
		elseif spellType == "burst" then
			SoundManager.playSFX("spell_burst")
		else
			SoundManager.playSFX("spell_cast")
		end
	end)

	-- Puzzle feedback
	connectEvent("PuzzleResult", function(correct: boolean)
		if correct then
			SoundManager.playSFX("puzzle_correct")
		else
			SoundManager.playSFX("puzzle_wrong")
		end
	end)

	-- Boss events
	connectEvent("BossRoar", function(bossPart: BasePart?)
		SoundManager.playSFX("boss_roar", bossPart)
	end)

	connectEvent("BossDefeated", function()
		SoundManager.playSFX("boss_defeat")
	end)

	-- Boss fight music trigger
	connectEvent("BossFightStarted", function()
		SoundManager.playMusic("boss_fight")
	end)

	-- Victory music trigger
	connectEvent("VictoryFanfare", function()
		SoundManager.playMusic("victory")
	end)

	-- Level / area music switching
	-- Expects a string matching a key in MusicTracks
	connectEvent("AreaChanged", function(areaName: string)
		if MusicTracks[areaName] then
			SoundManager.playMusic(areaName)
		else
			warn("[SoundManager] No music track defined for area: " .. tostring(areaName))
		end
	end)
end)

-------------------------------------------------------------------------------
-- Start lobby music on load
-------------------------------------------------------------------------------
task.defer(function()
	SoundManager.playMusic("lobby")
end)

return SoundManager
