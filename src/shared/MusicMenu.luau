local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ContentProvider = game:GetService("ContentProvider")

local MusicMenu = {}
local started = false

local COLOR_BG = Color3.fromRGB(40, 40, 40)
local COLOR_BG_TRANSPARENCY = 0.2
local COLOR_STROKE = Color3.fromRGB(80, 80, 80)
local COLOR_TEXT = Color3.fromRGB(230, 230, 230)
local COLOR_TEXT_SUB = Color3.fromRGB(200, 200, 200)
local COLOR_TEXT_DIM = Color3.fromRGB(160, 160, 160)
local COLOR_ACTIVE = Color3.fromRGB(80, 120, 160)
local COLOR_ICON_BG = Color3.fromRGB(70, 70, 70)
local COLOR_ICON_STROKE = Color3.fromRGB(130, 130, 130)
local COLOR_LOCKED_BG = Color3.fromRGB(58, 58, 58)
local COLOR_LOCKED_STROKE = Color3.fromRGB(92, 92, 92)
local COLOR_LOCKED_TEXT = Color3.fromRGB(150, 150, 150)
local COLOR_SLIDER_HOVER = Color3.fromRGB(52, 52, 52)
local DEFAULT_HOVER_SOUND_ID = "rbxassetid://107511012621133"
local DEFAULT_CLICK_SOUND_ID = "rbxassetid://88442833509532"
local DEFAULT_MAX_OUTPUT_VOLUME = 3
local DEFAULT_VOLUME_CURVE_EXPONENT = 1.8
local CUSTOM_TRACK_NAME = "custom track"
local CUSTOM_TRACK_PLACEHOLDER = "music id"
local CUSTOM_TRACK_LOCKED_HINT = "you need custom tracks gamepass, press again to buy"
local CUSTOM_TRACK_BUY_DOUBLE_TAP_WINDOW = 4
local AUTO_RESUME_CHECK_INTERVAL = 0.35
local AUTO_RESUME_RETRY_COOLDOWN = 0.3
local AUTO_RESUME_END_EPSILON = 0.12
local TRACK_SWITCH_GRACE_SECONDS = 0.35
local TRACK_STUCK_TIMEOUT = 3.5
local TRACK_STUCK_RECOVER_ATTEMPTS = 2

local function normalizeSoundId(value: string): string
	if string.find(value, "rbxassetid://", 1, true) == 1 then
		return value
	end

	local numeric = string.match(value, "%d+")
	if numeric then
		return "rbxassetid://" .. numeric
	end

	return value
end

local function cloneArray(source: {any}?): {any}
	local result = {}
	if typeof(source) ~= "table" then
		return result
	end

	for i, value in ipairs(source) do
		result[i] = value
	end
	return result
end

local function cloneMap(source: {[any]: any}?): {[any]: any}
	local result = {}
	if typeof(source) ~= "table" then
		return result
	end

	for key, value in pairs(source) do
		result[key] = value
	end
	return result
end

local function formatTime(seconds: number): string
	if seconds < 0 or seconds ~= seconds then
		return "--:--"
	end
	local whole = math.floor(seconds)
	local m = math.floor(whole / 60)
	local s = whole % 60
	return string.format("%d:%02d", m, s)
end

local function isMusicLike(sound: Sound): boolean
	if sound:GetAttribute("is_music") == true then
		return true
	end

	local name = string.lower(sound.Name)
	if string.find(name, "music") or string.find(name, "song") or string.find(name, "bgm") or string.find(name, "theme") then
		return true
	end

	if sound.Looped then
		return true
	end

	if sound.TimeLength >= 20 then
		return true
	end

	return false
end

local function gatherMusicCandidates(): {Sound}
	local candidates = {}
	local seen = {}

	local function addFrom(root: Instance)
		for _, descendant in ipairs(root:GetDescendants()) do
			if descendant:IsA("Sound") and not seen[descendant] and isMusicLike(descendant) then
				seen[descendant] = true
				table.insert(candidates, descendant)
			end
		end
	end

	addFrom(SoundService)
	addFrom(Workspace)
	return candidates
end

local function chooseDetectedSound(current: Sound?): Sound?
	local candidates = gatherMusicCandidates()
	for _, sound in ipairs(candidates) do
		if sound.IsPlaying then
			return sound
		end
	end

	if current and current.Parent then
		return current
	end

	return candidates[1]
end

function MusicMenu.start(config)
	if started then
		return
	end
	started = true

	config = config or {}

	local function getUiScaleFactor(): number
		local overrideScale = config.uiScale
		if typeof(overrideScale) == "number" and overrideScale > 0 then
			return overrideScale
		end

		if GuiService:IsTenFootInterface() then
			return 1.3
		end

		if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
			return 1.18
		end

		if UserInputService.GamepadEnabled and not UserInputService.TouchEnabled then
			return 1.25
		end

		return 1
	end

	local panelWidth = config.panelWidth or 360
	local panelHeight = config.panelHeight or 92
	local panelPosition = (typeof(config.panelPosition) == "UDim2") and config.panelPosition or UDim2.new(0, 16, 1, -24)
	local panelAnchorPoint = (typeof(config.panelAnchorPoint) == "Vector2") and config.panelAnchorPoint or Vector2.new(0, 1)
	local allowCustomTrackInput = config.allowCustomTrackInput ~= false
	local customTrackLocked = config.customTrackLocked == true
	local customTrackGamePassId = 0
	if typeof(config.customTrackGamePassId) == "number" then
		customTrackGamePassId = math.max(0, math.floor(config.customTrackGamePassId))
	end
	local titleText = config.titleText or "music"
	local initialVolume = math.clamp(config.initialVolume or 0.5, 0, 1)
	local maxOutputVolume = math.clamp(config.maxOutputVolume or DEFAULT_MAX_OUTPUT_VOLUME, 0, 10)
	local volumeCurveExponent = math.clamp(config.volumeCurveExponent or DEFAULT_VOLUME_CURVE_EXPONENT, 0.5, 4)
	local scanInterval = config.scanInterval or 0.75
	local hoverSoundId = config.hoverSoundId or DEFAULT_HOVER_SOUND_ID
	local clickSoundId = config.clickSoundId or DEFAULT_CLICK_SOUND_ID
	local songIds = cloneArray(config.songIds)
	local songNames = cloneMap(config.songNames)
	local songVolumeMultipliers = cloneMap(config.songVolumeMultipliers)
	local customTracks = config.customTracks
	local customTrackCreatedCount = 0
	if typeof(config.customTrackCreatedCount) == "number" then
		customTrackCreatedCount = math.max(0, math.floor(config.customTrackCreatedCount))
	end
	local onCustomTracksChanged = config.onCustomTracksChanged
	local requestCustomTrackAccess = config.requestCustomTrackAccess
	if allowCustomTrackInput then
		panelHeight = math.max(panelHeight, 118)
	end

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MusicMenu"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = panelAnchorPoint
	panel.Position = panelPosition
	panel.Size = UDim2.new(0, panelWidth, 0, panelHeight)
	panel.BackgroundColor3 = COLOR_BG
	panel.BackgroundTransparency = COLOR_BG_TRANSPARENCY
	panel.Parent = screenGui

	local uiScaleFactor = getUiScaleFactor()
	if uiScaleFactor ~= 1 then
		local panelScale = Instance.new("UIScale")
		panelScale.Scale = uiScaleFactor
		panelScale.Parent = panel
	end

	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 8)
	panelCorner.Parent = panel

	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = COLOR_STROKE
	panelStroke.Thickness = 1
	panelStroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 10, 0, 4)
	title.Size = UDim2.new(0, 90, 0, 18)
	title.Font = Enum.Font.GothamBold
	title.Text = titleText
	title.TextColor3 = COLOR_TEXT
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local playPause = Instance.new("TextButton")
	playPause.Name = "PlayPause"
	playPause.AnchorPoint = Vector2.new(1, 0)
	playPause.Position = UDim2.new(1, -72, 0, 4)
	playPause.Size = UDim2.new(0, 56, 0, 22)
	playPause.BackgroundColor3 = COLOR_ICON_BG
	playPause.TextColor3 = COLOR_TEXT
	playPause.Font = Enum.Font.GothamBold
	playPause.TextSize = 14
	playPause.Text = "play"
	playPause.Parent = panel

	local playCorner = Instance.new("UICorner")
	playCorner.CornerRadius = UDim.new(0, 6)
	playCorner.Parent = playPause

	local playStroke = Instance.new("UIStroke")
	playStroke.Color = COLOR_ICON_STROKE
	playStroke.Thickness = 1
	playStroke.Parent = playPause

	local backButton = Instance.new("TextButton")
	backButton.Name = "Back"
	backButton.AnchorPoint = Vector2.new(1, 0)
	backButton.Position = UDim2.new(1, -134, 0, 4)
	backButton.Size = UDim2.new(0, 56, 0, 22)
	backButton.BackgroundColor3 = COLOR_ICON_BG
	backButton.TextColor3 = COLOR_TEXT
	backButton.Font = Enum.Font.GothamBold
	backButton.TextSize = 14
	backButton.Text = "back"
	backButton.Parent = panel

	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0, 6)
	backCorner.Parent = backButton

	local backStroke = Instance.new("UIStroke")
	backStroke.Color = COLOR_ICON_STROKE
	backStroke.Thickness = 1
	backStroke.Parent = backButton

	local nextButton = Instance.new("TextButton")
	nextButton.Name = "Next"
	nextButton.AnchorPoint = Vector2.new(1, 0)
	nextButton.Position = UDim2.new(1, -10, 0, 4)
	nextButton.Size = UDim2.new(0, 56, 0, 22)
	nextButton.BackgroundColor3 = COLOR_ICON_BG
	nextButton.TextColor3 = COLOR_TEXT
	nextButton.Font = Enum.Font.GothamBold
	nextButton.TextSize = 14
	nextButton.Text = "next"
	nextButton.Parent = panel

	local nextCorner = Instance.new("UICorner")
	nextCorner.CornerRadius = UDim.new(0, 6)
	nextCorner.Parent = nextButton

	local nextStroke = Instance.new("UIStroke")
	nextStroke.Color = COLOR_ICON_STROKE
	nextStroke.Thickness = 1
	nextStroke.Parent = nextButton

	local trackName = Instance.new("TextLabel")
	trackName.BackgroundTransparency = 1
	trackName.Position = UDim2.new(0, 10, 0, 24)
	trackName.Size = UDim2.new(1, -20, 0, 16)
	trackName.Font = Enum.Font.Gotham
	trackName.Text = "sin musica detectada"
	trackName.TextColor3 = COLOR_TEXT_SUB
	trackName.TextSize = 14
	trackName.TextXAlignment = Enum.TextXAlignment.Left
	trackName.TextTruncate = Enum.TextTruncate.AtEnd
	trackName.Parent = panel

	local progressTrack = Instance.new("Frame")
	progressTrack.Position = UDim2.new(0, 10, 0, 44)
	progressTrack.Size = UDim2.new(1, -20, 0, 10)
	progressTrack.BackgroundColor3 = COLOR_ICON_BG
	progressTrack.Parent = panel

	local progressCorner = Instance.new("UICorner")
	progressCorner.CornerRadius = UDim.new(0, 6)
	progressCorner.Parent = progressTrack

	local progressStroke = Instance.new("UIStroke")
	progressStroke.Color = COLOR_ICON_STROKE
	progressStroke.Thickness = 1
	progressStroke.Parent = progressTrack

	local progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.new(0, 0, 1, 0)
	progressFill.BackgroundColor3 = COLOR_ACTIVE
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressTrack

	local progressFillCorner = Instance.new("UICorner")
	progressFillCorner.CornerRadius = UDim.new(0, 6)
	progressFillCorner.Parent = progressFill

	local timeLabel = Instance.new("TextLabel")
	timeLabel.BackgroundTransparency = 1
	timeLabel.Position = UDim2.new(0, 10, 0, 56)
	timeLabel.Size = UDim2.new(0.55, 0, 0, 14)
	timeLabel.Font = Enum.Font.Gotham
	timeLabel.Text = "--:-- / --:--"
	timeLabel.TextColor3 = COLOR_TEXT_DIM
	timeLabel.TextSize = 12
	timeLabel.TextXAlignment = Enum.TextXAlignment.Left
	timeLabel.Parent = panel

	local volumeText = Instance.new("TextLabel")
	volumeText.BackgroundTransparency = 1
	volumeText.Position = UDim2.new(0.5, 8, 0, 70)
	volumeText.Size = UDim2.new(0.5, -8, 0, 14)
	volumeText.Font = Enum.Font.Gotham
	volumeText.Text = "vol: 50%"
	volumeText.TextColor3 = COLOR_TEXT_DIM
	volumeText.TextSize = 12
	volumeText.TextXAlignment = Enum.TextXAlignment.Left
	volumeText.Parent = panel

	local volumeTrack = Instance.new("Frame")
	volumeTrack.Position = UDim2.new(0, 10, 0, 72)
	volumeTrack.Size = UDim2.new(0.5, -20, 0, 10)
	volumeTrack.BackgroundColor3 = COLOR_ICON_BG
	volumeTrack.Parent = panel

	local volumeCorner = Instance.new("UICorner")
	volumeCorner.CornerRadius = UDim.new(0, 6)
	volumeCorner.Parent = volumeTrack

	local volumeStroke = Instance.new("UIStroke")
	volumeStroke.Color = COLOR_ICON_STROKE
	volumeStroke.Thickness = 1
	volumeStroke.Parent = volumeTrack

	local volumeFill = Instance.new("Frame")
	volumeFill.Size = UDim2.new(initialVolume, 0, 1, 0)
	volumeFill.BackgroundColor3 = COLOR_ACTIVE
	volumeFill.BorderSizePixel = 0
	volumeFill.Parent = volumeTrack

	local volumeFillCorner = Instance.new("UICorner")
	volumeFillCorner.CornerRadius = UDim.new(0, 6)
	volumeFillCorner.Parent = volumeFill

	local customIdBox: TextBox? = nil
	local customIdStroke: UIStroke? = nil
	local customAddButton: TextButton? = nil
	local customAddStroke: UIStroke? = nil
	local customRemoveButton: TextButton? = nil
	local customRemoveStroke: UIStroke? = nil

	if allowCustomTrackInput then
		customIdBox = Instance.new("TextBox")
		customIdBox.Name = "CustomTrackId"
		customIdBox.Position = UDim2.new(0, 10, 0, 90)
		customIdBox.Size = UDim2.new(1, -146, 0, 18)
		customIdBox.BackgroundColor3 = COLOR_ICON_BG
		customIdBox.TextColor3 = COLOR_TEXT
		customIdBox.PlaceholderColor3 = COLOR_TEXT_DIM
		customIdBox.ClearTextOnFocus = false
		customIdBox.Text = ""
		customIdBox.PlaceholderText = CUSTOM_TRACK_PLACEHOLDER
		customIdBox.TextEditable = not customTrackLocked
		customIdBox.Font = Enum.Font.Gotham
		customIdBox.TextSize = 13
		customIdBox.TextXAlignment = Enum.TextXAlignment.Left
		customIdBox.Parent = panel

		local customIdCorner = Instance.new("UICorner")
		customIdCorner.CornerRadius = UDim.new(0, 6)
		customIdCorner.Parent = customIdBox

		customIdStroke = Instance.new("UIStroke")
		customIdStroke.Color = COLOR_ICON_STROKE
		customIdStroke.Thickness = 1
		customIdStroke.Parent = customIdBox

		customAddButton = Instance.new("TextButton")
		customAddButton.Name = "CustomTrackAdd"
		customAddButton.Position = UDim2.new(1, -130, 0, 90)
		customAddButton.Size = UDim2.new(0, 56, 0, 18)
		customAddButton.BackgroundColor3 = COLOR_ICON_BG
		customAddButton.TextColor3 = COLOR_TEXT
		customAddButton.Font = Enum.Font.GothamBold
		customAddButton.TextSize = 13
		customAddButton.Text = "add"
		customAddButton.Parent = panel

		local addCorner = Instance.new("UICorner")
		addCorner.CornerRadius = UDim.new(0, 6)
		addCorner.Parent = customAddButton

		customAddStroke = Instance.new("UIStroke")
		customAddStroke.Color = COLOR_ICON_STROKE
		customAddStroke.Thickness = 1
		customAddStroke.Parent = customAddButton

		customRemoveButton = Instance.new("TextButton")
		customRemoveButton.Name = "CustomTrackRemove"
		customRemoveButton.Position = UDim2.new(1, -66, 0, 90)
		customRemoveButton.Size = UDim2.new(0, 56, 0, 18)
		customRemoveButton.BackgroundColor3 = COLOR_ICON_BG
		customRemoveButton.TextColor3 = COLOR_TEXT
		customRemoveButton.Font = Enum.Font.GothamBold
		customRemoveButton.TextSize = 13
		customRemoveButton.Text = "trash"
		customRemoveButton.Parent = panel

		local removeCorner = Instance.new("UICorner")
		removeCorner.CornerRadius = UDim.new(0, 6)
		removeCorner.Parent = customRemoveButton

		customRemoveStroke = Instance.new("UIStroke")
		customRemoveStroke.Color = COLOR_ICON_STROKE
		customRemoveStroke.Thickness = 1
		customRemoveStroke.Parent = customRemoveButton
	end

	local selectedSound: Sound? = nil
	local playlistSound: Sound? = nil
	local playlistEndedConnection: RBXScriptConnection? = nil
	local playlistIndex = 1
	local playlistHistory = {}
	local playlistHistoryPos = 0
	local playlistHistoryOrdinals = {}
	local playlistOrdinalCounter = 0
	local volumeValue = initialVolume
	local dragVolume = false
	local dragProgress = false
	local lastBackClick = 0
	local userPaused = false
	local suppressAutoResumeUntil = 0
	local lastAutoResumeAttempt = 0
	local currentTrackStartedAt = 0
	local currentTrackRecoverAttempts = 0
	local customTrackIndices: {[number]: boolean} = {}
	local customTrackBuyArmedUntil = 0
	local customStatusText: string? = nil
	local customStatusColor = COLOR_TEXT_SUB
	local customStatusUntil = 0

	local function emitCustomTracksChanged()
		if typeof(onCustomTracksChanged) ~= "function" then
			return
		end

		local payload = {}
		for index, idValue in ipairs(songIds) do
			if customTrackIndices[index] then
				table.insert(payload, {
					id = tostring(idValue),
					name = tostring(songNames[index] or (CUSTOM_TRACK_NAME .. " " .. tostring(index))),
				})
			end
		end

		task.spawn(function()
			pcall(function()
				onCustomTracksChanged(payload, customTrackCreatedCount)
			end)
		end)
	end

	local function createUiSound(name: string, soundId: string): Sound
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = soundId
		sound.Volume = 1
		sound.Parent = SoundService
		return sound
	end

	local hoverSound = createUiSound("MusicMenuHover", hoverSoundId)
	local clickSound = createUiSound("MusicMenuClick", clickSoundId)

	local function ensurePlaylistSound(): Sound
		if playlistSound and playlistSound.Parent then
			return playlistSound
		end

		local existing = SoundService:FindFirstChild("MusicMenuPlaylistSound")
		if existing and existing:IsA("Sound") then
			playlistSound = existing
		else
			playlistSound = Instance.new("Sound")
			playlistSound.Name = "MusicMenuPlaylistSound"
			playlistSound.Looped = false
			playlistSound.Parent = SoundService
		end

		playlistSound.PlaybackSpeed = 1
		local curvedVolume = math.pow(volumeValue, volumeCurveExponent)
		playlistSound.Volume = math.clamp(curvedVolume * maxOutputVolume, 0, 10)
		return playlistSound
	end

	if typeof(customTracks) == "table" then
		local seenIds: {[string]: boolean} = {}
		for _, existingId in ipairs(songIds) do
			local existingNumeric = string.match(tostring(existingId), "%d+")
			if existingNumeric then
				seenIds[existingNumeric] = true
			end
		end
		local usedCustomTrackNumbers: {[number]: boolean} = {}

		local function reserveCustomTrackNumber(rawName: any): number
			local parsedNumber = nil
			if typeof(rawName) == "string" then
				parsedNumber = tonumber(string.match(string.lower(rawName), "^custom%s+track%s+(%d+)$"))
			end

			if parsedNumber and parsedNumber >= 1 then
				local requested = math.floor(parsedNumber)
				if not usedCustomTrackNumbers[requested] then
					usedCustomTrackNumbers[requested] = true
					if requested > customTrackCreatedCount then
						customTrackCreatedCount = requested
					end
					return requested
				end
			end

			customTrackCreatedCount += 1
			while usedCustomTrackNumbers[customTrackCreatedCount] do
				customTrackCreatedCount += 1
			end
			usedCustomTrackNumbers[customTrackCreatedCount] = true
			return customTrackCreatedCount
		end

		for _, entry in ipairs(customTracks) do
			local rawId: any = nil
			local rawName: any = nil
			if typeof(entry) == "table" then
				rawId = entry.id or entry.soundId or entry[1]
				rawName = entry.name or entry[2]
			else
				rawId = entry
			end

			local numericId = string.match(tostring(rawId), "%d+")
			if numericId and not seenIds[numericId] then
				table.insert(songIds, numericId)
				local index = #songIds
				customTrackIndices[index] = true
				seenIds[numericId] = true

				local numberValue = reserveCustomTrackNumber(rawName)
				songNames[index] = ("%s %d"):format(CUSTOM_TRACK_NAME, numberValue)

				if typeof(songVolumeMultipliers[index]) ~= "number" or songVolumeMultipliers[index] <= 0 then
					songVolumeMultipliers[index] = 1
				end
			end
		end
	end

	if #songIds > 0 then
		task.spawn(function()
			local preloadSounds = {}
			for _, idValue in ipairs(songIds) do
				local preloadSound = Instance.new("Sound")
				preloadSound.SoundId = normalizeSoundId(tostring(idValue))
				table.insert(preloadSounds, preloadSound)
			end

			if #preloadSounds > 0 then
				pcall(function()
					ContentProvider:PreloadAsync(preloadSounds)
				end)
			end

			for _, preloadSound in ipairs(preloadSounds) do
				preloadSound:Destroy()
			end
		end)
	end

	local function playUiSound(sound: Sound)
		sound.TimePosition = 0
		sound:Play()
	end

	local function attachButtonSounds(button: TextButton)
		button.MouseEnter:Connect(function()
			playUiSound(hoverSound)
		end)

		button.Activated:Connect(function()
			playUiSound(clickSound)
		end)
	end

	attachButtonSounds(playPause)
	attachButtonSounds(backButton)
	attachButtonSounds(nextButton)
	if customAddButton then
		attachButtonSounds(customAddButton)
	end
	if customRemoveButton then
		attachButtonSounds(customRemoveButton)
	end

	if #songIds > 0 then
		ensurePlaylistSound()
	end

	local function getPlaylistTitle(index: number): string
		local ordinal = playlistHistoryOrdinals[playlistHistoryPos]
		if typeof(ordinal) == "number" and ordinal >= 1 then
			return ("track %d"):format(math.floor(ordinal))
		end

		local named = songNames[index]
		if typeof(named) == "string" and named ~= "" then
			return named
		end
		return ("track %d"):format(index)
	end

	local function pushHistory(index: number)
		if playlistHistoryPos < #playlistHistory then
			for i = #playlistHistory, playlistHistoryPos + 1, -1 do
				table.remove(playlistHistory, i)
				table.remove(playlistHistoryOrdinals, i)
			end
		end
		table.insert(playlistHistory, index)
		playlistHistoryPos = #playlistHistory
	end

	local function chooseRandomIndex(excludeCurrent: boolean): number
		-- mantenemos el nombre para no tocar llamadas existentes,
		-- pero ahora el avance es secuencial: 1,2,3,4...
		if #songIds <= 1 then
			return 1
		end

		if excludeCurrent then
			return (playlistIndex % #songIds) + 1
		end

		if playlistIndex >= 1 and playlistIndex <= #songIds then
			return playlistIndex
		end
		return 1
	end

	local function loadPlaylistTrack(index: number, shouldPlay: boolean, pushToHistory: boolean?)
		if not playlistSound or #songIds == 0 then
			return
		end

		suppressAutoResumeUntil = os.clock() + TRACK_SWITCH_GRACE_SECONDS
		currentTrackStartedAt = os.clock()
		currentTrackRecoverAttempts = 0

		if index < 1 then
			index = #songIds
		elseif index > #songIds then
			index = 1
		end
		playlistIndex = index
		if pushToHistory then
			pushHistory(index)
			playlistOrdinalCounter += 1
			playlistHistoryOrdinals[playlistHistoryPos] = playlistOrdinalCounter
		end

		local idValue = tostring(songIds[playlistIndex])
		playlistSound.SoundId = normalizeSoundId(idValue)
		playlistSound.TimePosition = 0
		local trackMult = songVolumeMultipliers[playlistIndex]
		if typeof(trackMult) ~= "number" or trackMult <= 0 then
			trackMult = 1
		end
		local curvedVolume = math.pow(volumeValue, volumeCurveExponent)
		playlistSound.Volume = math.clamp(curvedVolume * maxOutputVolume * trackMult, 0, 10)
		playlistSound.PlaybackSpeed = 1

		if shouldPlay then
			userPaused = false
			playlistSound:Play()
		else
			userPaused = true
			playlistSound:Pause()
		end
	end

	local function connectPlaylistEnded()
		if not playlistSound then
			return
		end
		if playlistEndedConnection then
			playlistEndedConnection:Disconnect()
			playlistEndedConnection = nil
		end
		playlistEndedConnection = playlistSound.Ended:Connect(function()
			loadPlaylistTrack(chooseRandomIndex(true), true, true)
		end)
	end

	local function recoverStuckPlaylist()
		if not playlistSound or #songIds == 0 or userPaused then
			return
		end
		if playlistSound.IsPlaying then
			return
		end
		if os.clock() < suppressAutoResumeUntil then
			return
		end
		if currentTrackStartedAt <= 0 then
			currentTrackStartedAt = os.clock()
			return
		end
		if os.clock() - currentTrackStartedAt < TRACK_STUCK_TIMEOUT then
			return
		end

		local nearEnd = false
		if playlistSound.TimeLength > 0 then
			nearEnd = playlistSound.TimePosition >= math.max(0, playlistSound.TimeLength - AUTO_RESUME_END_EPSILON)
		end
		if nearEnd then
			return
		end

		if currentTrackRecoverAttempts < TRACK_STUCK_RECOVER_ATTEMPTS then
			currentTrackRecoverAttempts += 1
			currentTrackStartedAt = os.clock()
			ensureSoundPlaying(playlistSound)
			return
		end

		loadPlaylistTrack(chooseRandomIndex(true), true, true)
		pauseOtherMusic(playlistSound)
	end

	if playlistSound then
		connectPlaylistEnded()
		loadPlaylistTrack(chooseRandomIndex(false), true, true)
	end

	local function chooseSound(): Sound?
		if playlistSound and #songIds > 0 then
			return playlistSound
		end
		selectedSound = chooseDetectedSound(selectedSound)
		return selectedSound
	end

	local function updateVolumeUI()
		volumeFill.Size = UDim2.new(volumeValue, 0, 1, 0)
		volumeText.Text = ("vol: %d%%"):format(math.floor((volumeValue * 100) + 0.5))
	end

	local function getOutputVolume(multiplier: number?): number
		local mult = multiplier
		if typeof(mult) ~= "number" or mult <= 0 then
			mult = 1
		end
		local curvedVolume = math.pow(volumeValue, volumeCurveExponent)
		return math.clamp(curvedVolume * maxOutputVolume * mult, 0, 10)
	end

	local function ensureSoundPlaying(sound: Sound?)
		if not sound or not sound.Parent then
			return
		end
		if not sound.IsPlaying then
			pcall(function()
				sound:Resume()
			end)
			if not sound.IsPlaying then
				sound:Play()
			end
		end
	end

	local function pauseSound(sound: Sound?)
		if not sound or not sound.Parent then
			return
		end

		pcall(function()
			sound:Pause()
		end)
	end

	local function forEachControllableMusic(callback: (Sound) -> ())
		local seen = {}

		local function process(sound: Sound?)
			if not sound or not sound.Parent or seen[sound] then
				return
			end
			seen[sound] = true
			callback(sound)
		end

		process(playlistSound)

		for _, candidate in ipairs(gatherMusicCandidates()) do
			process(candidate)
		end
	end

	local function pauseOtherMusic(exceptSound: Sound?)
		forEachControllableMusic(function(candidate)
			if candidate ~= exceptSound then
				pauseSound(candidate)
			end
		end)
	end

	if playlistSound and playlistSound.Parent and playlistSound.IsPlaying then
		pauseOtherMusic(playlistSound)
	end

	local function applyVolume(sound: Sound?)
		if sound and sound.Parent then
			if playlistSound and sound == playlistSound then
				local trackMult = songVolumeMultipliers[playlistIndex]
				sound.Volume = getOutputVolume(trackMult)
				sound.PlaybackSpeed = 1
			else
				sound.Volume = getOutputVolume(1)
			end
		end
	end

	local function setVolumeFromX(positionX: number)
		local left = volumeTrack.AbsolutePosition.X
		local width = volumeTrack.AbsoluteSize.X
		if width <= 0 then
			return
		end
		volumeValue = math.clamp((positionX - left) / width, 0, 1)
		updateVolumeUI()
		applyVolume(chooseSound())
	end

	local function setProgressFromX(positionX: number)
		local sound = chooseSound()
		if not sound or not sound.Parent or sound.TimeLength <= 0 then
			return
		end

		local left = progressTrack.AbsolutePosition.X
		local width = progressTrack.AbsoluteSize.X
		if width <= 0 then
			return
		end

		local alpha = math.clamp((positionX - left) / width, 0, 1)
		sound.TimePosition = sound.TimeLength * alpha
	end

	local function refreshHeader()
		local statusActive = false
		local statusText = ""
		if customStatusText then
			if customStatusUntil <= 0 or os.clock() <= customStatusUntil then
				statusActive = true
				statusText = customStatusText
			else
				customStatusText = nil
				customStatusColor = COLOR_TEXT_SUB
				customStatusUntil = 0
			end
		end

		local sound = chooseSound()
		if not sound then
			trackName.Text = statusActive and statusText or "sin musica detectada"
			trackName.TextColor3 = statusActive and customStatusColor or COLOR_TEXT_SUB
			trackName.TextSize = statusActive and 12 or 14
			trackName.TextTruncate = statusActive and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd
			playPause.Text = "play"
			playPause.BackgroundColor3 = COLOR_ICON_BG
			playStroke.Color = COLOR_ICON_STROKE
			return
		end

		if statusActive then
			trackName.Text = statusText
			trackName.TextColor3 = customStatusColor
			trackName.TextSize = 12
			trackName.TextTruncate = Enum.TextTruncate.None
		else
			if playlistSound and #songIds > 0 then
				trackName.Text = getPlaylistTitle(playlistIndex)
			else
				trackName.Text = sound.Name
			end
			trackName.TextColor3 = COLOR_TEXT_SUB
			trackName.TextSize = 14
			trackName.TextTruncate = Enum.TextTruncate.AtEnd
		end

		if sound.IsPlaying then
			playPause.Text = "pause"
			playPause.BackgroundColor3 = COLOR_ACTIVE
			playStroke.Color = COLOR_ACTIVE
		else
			playPause.Text = "play"
			playPause.BackgroundColor3 = COLOR_ICON_BG
			playStroke.Color = COLOR_ICON_STROKE
		end
	end

	local function refreshProgress()
		local sound = chooseSound()
		if not sound or not sound.Parent or sound.TimeLength <= 0 then
			progressFill.Size = UDim2.new(0, 0, 1, 0)
			timeLabel.Text = "--:-- / --:--"
			return
		end

		local alpha = math.clamp(sound.TimePosition / sound.TimeLength, 0, 1)
		progressFill.Size = UDim2.new(alpha, 0, 1, 0)
		timeLabel.Text = ("%s / %s"):format(formatTime(sound.TimePosition), formatTime(sound.TimeLength))
	end

	local function setSliderHover(track: Frame, hovering: boolean)
		track.BackgroundColor3 = hovering and COLOR_SLIDER_HOVER or COLOR_ICON_BG
	end

	local function setCustomStatus(text: string?, color: Color3?, resetAfter: number?)
		if typeof(text) ~= "string" or text == "" then
			customStatusText = nil
			customStatusColor = COLOR_TEXT_SUB
			customStatusUntil = 0
			refreshHeader()
			return
		end

		customStatusText = text
		customStatusColor = color or COLOR_TEXT_SUB
		if typeof(resetAfter) == "number" and resetAfter > 0 then
			customStatusUntil = os.clock() + resetAfter
		else
			customStatusUntil = 0
		end
		refreshHeader()
	end

	local function setCustomInputHint(text: string, color: Color3?, resetAfter: number?)
		if not customIdBox then
			return
		end

		customIdBox.PlaceholderText = text
		if color then
			customIdBox.PlaceholderColor3 = color
		else
			customIdBox.PlaceholderColor3 = COLOR_TEXT_DIM
		end

		if resetAfter and resetAfter > 0 then
			task.delay(resetAfter, function()
				if customIdBox and customIdBox.Parent then
					customIdBox.PlaceholderText = CUSTOM_TRACK_PLACEHOLDER
					customIdBox.PlaceholderColor3 = COLOR_TEXT_DIM
				end
			end)
		end
	end

	local function updateCustomTrackControlsAppearance()
		local locked = customTrackLocked

		if customIdBox then
			customIdBox.BackgroundColor3 = locked and COLOR_LOCKED_BG or COLOR_ICON_BG
			customIdBox.TextColor3 = locked and COLOR_LOCKED_TEXT or COLOR_TEXT
			customIdBox.TextEditable = not locked
		end
		if customIdStroke then
			customIdStroke.Color = locked and COLOR_LOCKED_STROKE or COLOR_ICON_STROKE
		end

		if customAddButton then
			customAddButton.BackgroundColor3 = locked and COLOR_LOCKED_BG or COLOR_ICON_BG
			customAddButton.TextColor3 = locked and COLOR_LOCKED_TEXT or COLOR_TEXT
			customAddButton.AutoButtonColor = not locked
		end
		if customAddStroke then
			customAddStroke.Color = locked and COLOR_LOCKED_STROKE or COLOR_ICON_STROKE
		end

		if customRemoveButton then
			customRemoveButton.BackgroundColor3 = locked and COLOR_LOCKED_BG or COLOR_ICON_BG
			customRemoveButton.TextColor3 = locked and COLOR_LOCKED_TEXT or COLOR_TEXT
			customRemoveButton.AutoButtonColor = not locked
		end
		if customRemoveStroke then
			customRemoveStroke.Color = locked and COLOR_LOCKED_STROKE or COLOR_ICON_STROKE
		end
	end

	local function captureCustomIdFocus()
		if not customIdBox or not customIdBox.Parent then
			return
		end

		task.defer(function()
			if customIdBox and customIdBox.Parent and not customTrackLocked then
				customIdBox:CaptureFocus()
			end
		end)
	end

	local function unlockCustomTrackInput()
		if not customTrackLocked then
			return
		end

		customTrackLocked = false
		customTrackBuyArmedUntil = 0
		updateCustomTrackControlsAppearance()
		setCustomInputHint(CUSTOM_TRACK_PLACEHOLDER, nil, nil)
		captureCustomIdFocus()
	end

	local function tryRequestCustomTrackAccess()
		if not customTrackLocked then
			return true, true
		end

		if typeof(requestCustomTrackAccess) ~= "function" then
			return false, false
		end

		local ok, response = pcall(function()
			return requestCustomTrackAccess()
		end)
		if ok and response == true then
			unlockCustomTrackInput()
			setCustomStatus(nil, nil, nil)
			return true, true
		end

		if ok and typeof(response) == "table" then
			local handled = response.handled == true
			local message = response.message
			if typeof(message) == "string" and message ~= "" then
				setCustomStatus(message, Color3.fromRGB(255, 190, 120), 2.6)
				handled = true
			end
			return false, handled
		end

		return false, false
	end

	local function onLockedCustomTrackAttempt()
		local hasAccess, handled = tryRequestCustomTrackAccess()
		if hasAccess or handled then
			return
		end

		local now = os.clock()
		local shouldPromptBuy = customTrackGamePassId > 0 and now <= customTrackBuyArmedUntil
		setCustomStatus(CUSTOM_TRACK_LOCKED_HINT, Color3.fromRGB(255, 190, 120), 2.2)
		setCustomInputHint(CUSTOM_TRACK_PLACEHOLDER, nil, nil)

		if shouldPromptBuy then
			customTrackBuyArmedUntil = 0
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(player, customTrackGamePassId)
			end)
			return
		end

		customTrackBuyArmedUntil = now + CUSTOM_TRACK_BUY_DOUBLE_TAP_WINDOW
	end

	updateCustomTrackControlsAppearance()

	local function addCustomTrackFromText(rawText: string)
		if customTrackLocked then
			onLockedCustomTrackAttempt()
			return
		end

		local numericId = string.match(tostring(rawText), "%d+")
		if not numericId or numericId == "" then
			setCustomInputHint("invalid id", Color3.fromRGB(255, 150, 150), 1.25)
			return
		end

		for _, existingId in ipairs(songIds) do
			if tostring(existingId) == numericId then
				setCustomInputHint("already added", Color3.fromRGB(255, 200, 120), 1.25)
				return
			end
		end

		table.insert(songIds, numericId)
		local newIndex = #songIds
		customTrackCreatedCount += 1
		songNames[newIndex] = ("%s %d"):format(CUSTOM_TRACK_NAME, customTrackCreatedCount)
		if typeof(songVolumeMultipliers[newIndex]) ~= "number" or songVolumeMultipliers[newIndex] <= 0 then
			songVolumeMultipliers[newIndex] = 1
		end
		customTrackIndices[newIndex] = true

		ensurePlaylistSound()
		connectPlaylistEnded()
		loadPlaylistTrack(newIndex, true, true)
		pauseOtherMusic(playlistSound)

		if customIdBox then
			customIdBox.Text = ""
		end
		setCustomInputHint(CUSTOM_TRACK_PLACEHOLDER, nil, nil)
		emitCustomTracksChanged()
		refreshHeader()
		refreshProgress()
	end

	local function removeCurrentCustomTrack()
		if customTrackLocked then
			onLockedCustomTrackAttempt()
			return
		end

		if not playlistSound or #songIds == 0 then
			setCustomInputHint("no custom track", Color3.fromRGB(255, 200, 120), 1.25)
			return
		end

		local removeIndex = playlistIndex
		if not customTrackIndices[removeIndex] then
			setCustomInputHint("not custom", Color3.fromRGB(255, 200, 120), 1.25)
			return
		end

		table.remove(songIds, removeIndex)
		table.remove(songNames, removeIndex)
		table.remove(songVolumeMultipliers, removeIndex)

		local shiftedCustom: {[number]: boolean} = {}
		for index in pairs(customTrackIndices) do
			if index < removeIndex then
				shiftedCustom[index] = true
			elseif index > removeIndex then
				shiftedCustom[index - 1] = true
			end
		end
		customTrackIndices = shiftedCustom

		for i = #playlistHistory, 1, -1 do
			local value = playlistHistory[i]
			if value == removeIndex then
				table.remove(playlistHistory, i)
				table.remove(playlistHistoryOrdinals, i)
			elseif value > removeIndex then
				playlistHistory[i] = value - 1
			end
		end
		playlistHistoryPos = math.clamp(playlistHistoryPos, 0, #playlistHistory)

		if #songIds == 0 then
			playlistIndex = 1
			userPaused = false
			pcall(function()
				playlistSound:Stop()
			end)
			playlistSound.SoundId = ""
			emitCustomTracksChanged()
			refreshHeader()
			refreshProgress()
			return
		end

		local nextIndex = math.clamp(removeIndex, 1, #songIds)
		loadPlaylistTrack(nextIndex, true, true)
		pauseOtherMusic(playlistSound)
		emitCustomTracksChanged()
		refreshHeader()
		refreshProgress()
	end

	playPause.Activated:Connect(function()
		local sound = chooseSound()
		if not sound then
			refreshHeader()
			return
		end

		if sound.IsPlaying then
			userPaused = true
			forEachControllableMusic(function(candidate)
				pauseSound(candidate)
			end)
		else
			userPaused = false
			ensureSoundPlaying(sound)
			pauseOtherMusic(sound)
		end
		applyVolume(sound)
		refreshHeader()
	end)

	nextButton.Activated:Connect(function()
		if playlistSound and #songIds > 0 then
			loadPlaylistTrack(chooseRandomIndex(true), true, true)
			pauseOtherMusic(playlistSound)
		else
			local sound = chooseSound()
			if sound then
				userPaused = false
				sound.TimePosition = 0
				ensureSoundPlaying(sound)
				pauseOtherMusic(sound)
			end
		end
		refreshHeader()
		refreshProgress()
	end)

	backButton.Activated:Connect(function()
		local now = os.clock()
		if playlistSound and #songIds > 0 then
			if now - lastBackClick <= 0.35 then
				if playlistHistoryPos > 1 then
					playlistHistoryPos -= 1
					loadPlaylistTrack(playlistHistory[playlistHistoryPos], true, false)
					pauseOtherMusic(playlistSound)
				else
					userPaused = false
					playlistSound.TimePosition = 0
					ensureSoundPlaying(playlistSound)
					pauseOtherMusic(playlistSound)
				end
			else
				userPaused = false
				playlistSound.TimePosition = 0
				ensureSoundPlaying(playlistSound)
				pauseOtherMusic(playlistSound)
			end
		else
			local sound = chooseSound()
			if sound then
				userPaused = false
				sound.TimePosition = 0
				ensureSoundPlaying(sound)
				pauseOtherMusic(sound)
			end
		end
		lastBackClick = now
		refreshHeader()
		refreshProgress()
	end)

	progressTrack.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			playUiSound(clickSound)
			dragProgress = true
			setProgressFromX(input.Position.X)
		end
	end)
	progressTrack.MouseEnter:Connect(function()
		playUiSound(hoverSound)
		setSliderHover(progressTrack, true)
	end)
	progressTrack.MouseLeave:Connect(function()
		if not dragProgress then
			setSliderHover(progressTrack, false)
		end
	end)

	volumeTrack.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			playUiSound(clickSound)
			dragVolume = true
			setVolumeFromX(input.Position.X)
		end
	end)
	volumeTrack.MouseEnter:Connect(function()
		playUiSound(hoverSound)
		setSliderHover(volumeTrack, true)
	end)
	volumeTrack.MouseLeave:Connect(function()
		if not dragVolume then
			setSliderHover(volumeTrack, false)
		end
	end)

	if customIdBox and customAddButton then
		customIdBox.FocusLost:Connect(function(enterPressed)
			if customTrackLocked then
				return
			end
			if enterPressed then
				addCustomTrackFromText(customIdBox.Text)
			end
		end)

		customIdBox.InputBegan:Connect(function(input)
			if not customTrackLocked then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				onLockedCustomTrackAttempt()
			end
		end)

		customAddButton.Activated:Connect(function()
			addCustomTrackFromText(customIdBox.Text)
		end)

		if customRemoveButton then
			customRemoveButton.Activated:Connect(function()
				removeCurrentCustomTrack()
			end)
		end
	end

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if dragProgress then
			setProgressFromX(input.Position.X)
		end
		if dragVolume then
			setVolumeFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragProgress = false
			dragVolume = false
			setSliderHover(progressTrack, false)
			setSliderHover(volumeTrack, false)
		end
	end)

	updateVolumeUI()
	refreshHeader()
	refreshProgress()

	task.spawn(function()
		while screenGui.Parent do
			refreshHeader()
			task.wait(scanInterval)
		end
	end)

	task.spawn(function()
		while screenGui.Parent do
			local sound = chooseSound()
			if sound and sound.Parent and not userPaused and os.clock() >= suppressAutoResumeUntil and not sound.IsPlaying then
				local nearEnd = false
				if sound.TimeLength > 0 then
					nearEnd = sound.TimePosition >= math.max(0, sound.TimeLength - AUTO_RESUME_END_EPSILON)
				end

				if not nearEnd then
					local now = os.clock()
					if now - lastAutoResumeAttempt >= AUTO_RESUME_RETRY_COOLDOWN then
						lastAutoResumeAttempt = now
						ensureSoundPlaying(sound)
						applyVolume(sound)
					end
				end
			end
			task.wait(AUTO_RESUME_CHECK_INTERVAL)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if screenGui.Parent then
			refreshProgress()
		end
	end)
end

return MusicMenu
