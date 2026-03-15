local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MusicMenu = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MusicMenu"))

local SONG_IDS = {
	142376088,
	1846458016,
	140539675704509,
	1841647093,
	1842241530,
	1837070127,
}

local SONG_NAMES = {
	[1] = "track 1",
	[2] = "track 2",
	[3] = "track 3",
	[4] = "track 4",
	[5] = "track 5",
	[6] = "track 6",
}

local SONG_VOLUME_MULTIPLIERS = {}

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled
local panelPosition = isMobile and UDim2.new(1, 0, 0, 0) or UDim2.new(0, 16, 1, -24)
local panelAnchorPoint = isMobile and Vector2.new(1, 0) or Vector2.new(0, 1)

MusicMenu.start({
	titleText = "music",
	panelWidth = 360,
	panelHeight = 92,
	panelPosition = panelPosition,
	panelAnchorPoint = panelAnchorPoint,
	initialVolume = 0.20,
	maxOutputVolume = 2,
	volumeCurveExponent = 1.8,
	songIds = SONG_IDS,
	songNames = SONG_NAMES,
	songVolumeMultipliers = SONG_VOLUME_MULTIPLIERS,
	allowCustomTrackInput = false,
})
