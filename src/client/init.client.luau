local CoreGui = game:GetService("CoreGui")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MODULE_NAME_PRIMARY = "TopbarPlusIconCreator"
local MODULE_NAME_FALLBACK = "Icon"

local SETTINGS_ICON_IMAGE_ID = "rbxassetid://105466965551651"
local SETTINGS_ICON_NAME = "settings_button"
local SETTINGS_CAPTION_TEXT = "settings"
local SETTINGS_ICON_API_SCALE = 0.92
local SETTINGS_ICON_RENDER_SCALE = 0.92
local TELEPORT_ICON_IMAGE_ID = "rbxassetid://6723742952"
local TELEPORT_ICON_NAME = "teleport_button"
local TELEPORT_CAPTION_TEXT = "teleport"

local SETTINGS_REMOTE_FOLDER_NAME = "SettingsRemotes"
local SETTINGS_REMOTE_FUNCTION_NAME = "SettingsSaves"
local DEFAULT_MAX_SAVE_SLOTS = 6
local RAGDOLL_REMOTE_FOLDER_NAME = "RagdollRemotes"
local RAGDOLL_REMOTE_EVENT_NAME = "ToggleRagdoll"
local TELEPORT_REMOTE_FOLDER_NAME = "TeleportRemotes"
local TELEPORT_REMOTE_EVENT_NAME = "RequestTeleport"
local DEFAULT_CHARACTER_GRAVITY = 196
local TIME_CONTROL_START_SOUND_ID = "rbxassetid://117078129580304"
local TIME_CONTROL_END_SOUND_ID = "rbxassetid://122522493141719"
local XRAY_IMPACT_SOUND_IDS = {
	"rbxassetid://138367509087203",
	"rbxassetid://135162052915939",
	"rbxassetid://127666536026481",
	"rbxassetid://117491303796543",
}

local DEFAULT_SETTINGS = {
	blood = {
		enabled = true,
		amount = 50,
	},
	player = {
		selfCollisions = false,
		moveWhileRagdolled = false,
		moveIntensity = 100,
		sprintSpeed = 40,
		ragdollPreset = "realistic",
		firstPersonMode = false,
		xray = false,
		stiff = 55,
	},
	physics = {
		stiffness = 110,
		damping = 25,
		characterSpeed = 16,
		gravity = DEFAULT_CHARACTER_GRAVITY,
		wind = 30,
		timeControlSlowPercent = 35,
		debrisEnabled = true,
		debrisMode = "less cubes",
		debrisAverageCubes = 8,
	},
	camera = {
		fov = 90,
		effects = 50,
	},
	audio = {
		master = 100,
		effects = 100,
		metalPipeMode = false,
	},
	ui = {
		speedometerEnabled = true,
		speedometerUnit = "mph",
	},
}

local SETTINGS_OPTIONS = {
	{
		id = "blood",
		label = "blood",
		description = "base blood control: toggle visibility and intensity.",
		controls = {
			{ type = "toggle", path = { "blood", "enabled" }, label = "enabled" },
			{ type = "number", path = { "blood", "amount" }, label = "amount", min = 0, max = 500, step = 5, unit = "%" },
		},
	},
	{
		id = "player",
		label = "player",
		description = "base player settings for ragdoll behavior.",
		controls = {
			{ type = "toggle", path = { "player", "selfCollisions" }, label = "player collisions" },
			{ type = "toggle", path = { "player", "moveWhileRagdolled" }, label = "move while ragdolled", rerenderOnChange = true },
			{
				type = "number",
				path = { "player", "moveIntensity" },
				label = "move intensity",
				min = 0,
				max = 300,
				step = 5,
				unit = "%",
				showIf = { path = { "player", "moveWhileRagdolled" }, equals = true },
			},
			{ type = "number", path = { "player", "sprintSpeed" }, label = "sprint speed", min = 0, max = 1000, step = 1, unit = " sps" },
			{ type = "choice", path = { "player", "ragdollPreset" }, label = "ragdoll preset", choices = { "arcade", "realistic" } },
			{ type = "toggle", path = { "player", "firstPersonMode" }, label = "better first person mode" },
			{ type = "toggle", path = { "player", "xray" }, label = "x-ray" },
			{ type = "number", path = { "player", "stiff" }, label = "stiff", min = 0, max = 100, step = 5, unit = "%" },
		},
	},
	{
		id = "physics",
		label = "physics",
		description = "base ragdoll physics tuning values.",
		controls = {
			{ type = "number", path = { "physics", "stiffness" }, label = "stiffness", min = 0, max = 300, step = 5, unit = "" },
			{ type = "number", path = { "physics", "damping" }, label = "damping", min = 0, max = 300, step = 5, unit = "" },
			{ type = "number", path = { "physics", "characterSpeed" }, label = "character speed", min = 0, max = 500, step = 1, unit = " sps" },
			{ type = "number", path = { "physics", "gravity" }, label = "gravity", min = 0, max = 5000, step = 1, unit = "" },
			{ type = "number", path = { "physics", "wind" }, label = "wind", min = 0, max = 300, step = 5, unit = "%" },
			{ type = "number", path = { "physics", "timeControlSlowPercent" }, label = "time control slow", min = 5, max = 100, step = 1, unit = "%" },
			{ type = "toggle", path = { "physics", "debrisEnabled" }, label = "debris" },
			{ type = "choice", path = { "physics", "debrisMode" }, label = "debris mode", choices = { "less cubes", "multiple cubes" }, rerenderOnChange = true },
			{
				type = "number",
				path = { "physics", "debrisAverageCubes" },
				label = "average cubes",
				min = 1,
				max = 12,
				step = 1,
				unit = " cubes",
				showIf = { path = { "physics", "debrisMode" }, equals = "multiple cubes" },
			},
		},
	},
	{
		id = "camera",
		label = "camera",
		description = "camera settings used by the test scene.",
		controls = {
			{ type = "number", path = { "camera", "fov" }, label = "fov", min = 20, max = 240, step = 1, unit = "" },
			{ type = "number", path = { "camera", "effects" }, label = "effects", min = 0, max = 300, step = 5, unit = "%" },
		},
	},
	{
		id = "audio",
		label = "audio",
		description = "master and effects volume controls.",
		controls = {
			{ type = "number", path = { "audio", "master" }, label = "master", min = 0, max = 300, step = 5, unit = "%" },
			{ type = "number", path = { "audio", "effects" }, label = "effects", min = 0, max = 300, step = 5, unit = "%" },
			{ type = "toggle", path = { "audio", "metalPipeMode" }, label = "funny mode" },
		},
	},
	{
		id = "ui",
		label = "ui",
		description = "interface display controls.",
		controls = {
			{ type = "toggle", path = { "ui", "speedometerEnabled" }, label = "speedometer" },
			{ type = "choice", path = { "ui", "speedometerUnit" }, label = "speed unit", choices = { "mph", "kph" } },
		},
	},
	{
		id = "saves",
		label = "saves",
		description = "save and load multiple settings slots.",
		controls = {},
	},
}

local hasPreloadedImpactSounds = false

local function preloadImpactSounds()
	if hasPreloadedImpactSounds then
		return
	end
	hasPreloadedImpactSounds = true

	task.spawn(function()
		local preloadObjects = {}
		for _, soundId in ipairs(XRAY_IMPACT_SOUND_IDS) do
			local sound = Instance.new("Sound")
			sound.SoundId = soundId
			table.insert(preloadObjects, sound)
		end

		pcall(function()
			ContentProvider:PreloadAsync(preloadObjects)
		end)

		for _, sound in ipairs(preloadObjects) do
			sound:Destroy()
		end
	end)
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end

	local result = {}
	for key, child in pairs(value) do
		result[key] = deepCopy(child)
	end
	return result
end

local function clampNumber(value, minValue, maxValue, fallback)
	if typeof(value) ~= "number" then
		return fallback
	end
	if value ~= value then
		return fallback
	end
	if value < minValue then
		return minValue
	end
	if value > maxValue then
		return maxValue
	end
	return math.floor(value + 0.5)
end

local function sanitizeSettings(raw)
	local source = type(raw) == "table" and raw or {}
	local blood = type(source.blood) == "table" and source.blood or {}
	local player = type(source.player) == "table" and source.player or {}
	local physics = type(source.physics) == "table" and source.physics or {}
	local camera = type(source.camera) == "table" and source.camera or {}
	local audio = type(source.audio) == "table" and source.audio or {}
	local ui = type(source.ui) == "table" and source.ui or {}

	local speedometerUnit = (type(ui.speedometerUnit) == "string") and string.lower(ui.speedometerUnit) or DEFAULT_SETTINGS.ui.speedometerUnit
	if speedometerUnit == "kilometers" or speedometerUnit == "km/h" then
		speedometerUnit = "kph"
	end
	if speedometerUnit ~= "mph" and speedometerUnit ~= "kph" then
		speedometerUnit = DEFAULT_SETTINGS.ui.speedometerUnit
	end

	local ragdollPreset = (type(player.ragdollPreset) == "string") and string.lower(player.ragdollPreset) or DEFAULT_SETTINGS.player.ragdollPreset
	if ragdollPreset ~= "arcade" and ragdollPreset ~= "realistic" then
		ragdollPreset = DEFAULT_SETTINGS.player.ragdollPreset
	end

	local debrisMode = (type(physics.debrisMode) == "string") and string.lower(physics.debrisMode) or DEFAULT_SETTINGS.physics.debrisMode
	if debrisMode == "singular cube" or debrisMode == "single" or debrisMode == "singular" then
		debrisMode = "less cubes"
	elseif debrisMode == "multiple" or debrisMode == "many" then
		debrisMode = "multiple cubes"
	end
	if debrisMode ~= "multiple cubes" and debrisMode ~= "less cubes" then
		debrisMode = DEFAULT_SETTINGS.physics.debrisMode
	end

	local stiffnessValue = clampNumber(physics.stiffness, 0, 300, DEFAULT_SETTINGS.physics.stiffness)
	-- migrate old split settings into the unified stiffness value
	local legacyNeck = clampNumber(physics.neckStiffness, 0, 300, 0)
	local legacyArm = clampNumber(physics.armStiffness, 0, 300, 0)
	stiffnessValue = math.max(stiffnessValue, legacyNeck, legacyArm)

	return {
		blood = {
			enabled = blood.enabled ~= false,
			amount = clampNumber(blood.amount, 0, 500, DEFAULT_SETTINGS.blood.amount),
		},
		player = {
			selfCollisions = (typeof(player.selfCollisions) == "boolean") and player.selfCollisions or DEFAULT_SETTINGS.player.selfCollisions,
			moveWhileRagdolled = (typeof(player.moveWhileRagdolled) == "boolean") and player.moveWhileRagdolled or DEFAULT_SETTINGS.player.moveWhileRagdolled,
			moveIntensity = clampNumber(player.moveIntensity, 0, 300, DEFAULT_SETTINGS.player.moveIntensity),
			sprintSpeed = clampNumber(player.sprintSpeed, 0, 1000, DEFAULT_SETTINGS.player.sprintSpeed),
			ragdollPreset = ragdollPreset,
			firstPersonMode = (typeof(player.firstPersonMode) == "boolean") and player.firstPersonMode or DEFAULT_SETTINGS.player.firstPersonMode,
			xray = (typeof(player.xray) == "boolean") and player.xray or DEFAULT_SETTINGS.player.xray,
			stiff = clampNumber(player.stiff, 0, 100, DEFAULT_SETTINGS.player.stiff),
		},
		physics = {
			stiffness = stiffnessValue,
			damping = clampNumber(physics.damping, 0, 300, DEFAULT_SETTINGS.physics.damping),
			characterSpeed = clampNumber(physics.characterSpeed, 0, 500, DEFAULT_SETTINGS.physics.characterSpeed),
			gravity = clampNumber(physics.gravity, 0, 5000, DEFAULT_SETTINGS.physics.gravity),
			wind = clampNumber(physics.wind, 0, 300, DEFAULT_SETTINGS.physics.wind),
			timeControlSlowPercent = clampNumber(physics.timeControlSlowPercent, 5, 100, DEFAULT_SETTINGS.physics.timeControlSlowPercent),
			debrisEnabled = (typeof(physics.debrisEnabled) == "boolean") and physics.debrisEnabled or DEFAULT_SETTINGS.physics.debrisEnabled,
			debrisMode = debrisMode,
			debrisAverageCubes = clampNumber(physics.debrisAverageCubes, 1, 12, DEFAULT_SETTINGS.physics.debrisAverageCubes),
		},
		camera = {
			fov = clampNumber(camera.fov, 20, 240, DEFAULT_SETTINGS.camera.fov),
			effects = clampNumber(camera.effects, 0, 300, DEFAULT_SETTINGS.camera.effects),
		},
		audio = {
			master = clampNumber(audio.master, 0, 300, DEFAULT_SETTINGS.audio.master),
			effects = clampNumber(audio.effects, 0, 300, DEFAULT_SETTINGS.audio.effects),
			metalPipeMode = (typeof(audio.metalPipeMode) == "boolean") and audio.metalPipeMode or DEFAULT_SETTINGS.audio.metalPipeMode,
		},
		ui = {
			speedometerEnabled = (typeof(ui.speedometerEnabled) == "boolean") and ui.speedometerEnabled or DEFAULT_SETTINGS.ui.speedometerEnabled,
			speedometerUnit = speedometerUnit,
		},
	}
end

local function sanitizeSlots(rawSlots)
	local slots = {}
	if type(rawSlots) ~= "table" then
		return slots
	end

	for key, slot in pairs(rawSlots) do
		if type(slot) == "table" then
			local index = tonumber(key)
			if index then
				local name = type(slot.name) == "string" and slot.name or ("slot %d"):format(index)
				local updatedAt = (typeof(slot.updatedAt) == "number" and slot.updatedAt > 0) and math.floor(slot.updatedAt) or 0
				slots[tostring(index)] = {
					name = name,
					updatedAt = updatedAt,
					settings = sanitizeSettings(slot.settings),
				}
			end
		end
	end

	return slots
end

local function getPathValue(root, path)
	local node = root
	for _, key in ipairs(path) do
		if type(node) ~= "table" then
			return nil
		end
		node = node[key]
	end
	return node
end

local function setPathValue(root, path, value)
	local node = root
	for i = 1, #path - 1 do
		local key = path[i]
		if type(node[key]) ~= "table" then
			node[key] = {}
		end
		node = node[key]
	end
	node[path[#path]] = value
end

local RAGDOLL_PRESET_VALUES = {
	arcade = {
		stiffness = 60,
		damping = 18,
		wind = 55,
	},
	realistic = {
		stiffness = 125,
		damping = 100,
		wind = 20,
	},
}

local function applyRagdollPresetToSettings(targetSettings, presetName)
	if type(targetSettings) ~= "table" or type(targetSettings.physics) ~= "table" then
		return
	end

	local preset = RAGDOLL_PRESET_VALUES[presetName]
	if type(preset) ~= "table" then
		return
	end

	targetSettings.physics.stiffness = preset.stiffness
	targetSettings.physics.damping = preset.damping
	targetSettings.physics.wind = preset.wind
end

local function getCallableMethod(target, methodName)
	if type(target) ~= "table" then
		return nil
	end
	local value = target[methodName]
	if type(value) == "function" then
		return value
	end
	return nil
end

local function tryCall(target, methodName, ...)
	local method = getCallableMethod(target, methodName)
	if not method then
		return false
	end
	return pcall(method, target, ...)
end

local function resolveTopbarModule()
	local function pickModule(candidate)
		if not candidate then
			return nil
		end
		if candidate:IsA("ModuleScript") then
			return candidate
		end
		if candidate:IsA("Folder") or candidate:IsA("Model") then
			local directIcon = candidate:FindFirstChild("Icon")
			if directIcon and directIcon:IsA("ModuleScript") then
				return directIcon
			end
			local nestedIcon = candidate:FindFirstChild(MODULE_NAME_FALLBACK, true)
			if nestedIcon and nestedIcon:IsA("ModuleScript") then
				return nestedIcon
			end
			local nestedPrimary = candidate:FindFirstChild(MODULE_NAME_PRIMARY, true)
			if nestedPrimary and nestedPrimary:IsA("ModuleScript") then
				return nestedPrimary
			end
		end
		return nil
	end

	local roots = { ReplicatedStorage, Workspace }
	for _, root in ipairs(roots) do
		local primary = pickModule(root:FindFirstChild(MODULE_NAME_PRIMARY))
		if primary then
			return primary
		end
		local fallback = pickModule(root:FindFirstChild(MODULE_NAME_FALLBACK))
		if fallback then
			return fallback
		end
	end

	for _, root in ipairs(roots) do
		local deepPrimary = pickModule(root:FindFirstChild(MODULE_NAME_PRIMARY, true))
		if deepPrimary then
			return deepPrimary
		end
		local deepFallback = pickModule(root:FindFirstChild(MODULE_NAME_FALLBACK, true))
		if deepFallback then
			return deepFallback
		end
	end

	return nil
end

local function resolveSettingsRemote()
	local folder = ReplicatedStorage:FindFirstChild(SETTINGS_REMOTE_FOLDER_NAME)
	if not folder then
		folder = ReplicatedStorage:WaitForChild(SETTINGS_REMOTE_FOLDER_NAME, 8)
	end
	if not folder then
		return nil
	end

	local remote = folder:FindFirstChild(SETTINGS_REMOTE_FUNCTION_NAME)
	if not remote then
		remote = folder:WaitForChild(SETTINGS_REMOTE_FUNCTION_NAME, 8)
	end
	if remote and remote:IsA("RemoteFunction") then
		return remote
	end
	return nil
end

local function resolveRagdollRemote()
	local folder = ReplicatedStorage:FindFirstChild(RAGDOLL_REMOTE_FOLDER_NAME)
	if not folder then
		folder = ReplicatedStorage:WaitForChild(RAGDOLL_REMOTE_FOLDER_NAME, 8)
	end
	if not folder then
		return nil
	end

	local remote = folder:FindFirstChild(RAGDOLL_REMOTE_EVENT_NAME)
	if not remote then
		remote = folder:WaitForChild(RAGDOLL_REMOTE_EVENT_NAME, 8)
	end
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local function resolveTeleportRemote()
	local folder = ReplicatedStorage:FindFirstChild(TELEPORT_REMOTE_FOLDER_NAME)
	if not folder then
		folder = ReplicatedStorage:WaitForChild(TELEPORT_REMOTE_FOLDER_NAME, 8)
	end
	if not folder then
		return nil
	end

	local remote = folder:FindFirstChild(TELEPORT_REMOTE_EVENT_NAME)
	if not remote then
		remote = folder:WaitForChild(TELEPORT_REMOTE_EVENT_NAME, 8)
	end
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	return nil
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local settingsRemote = resolveSettingsRemote()
local ragdollRemote = resolveRagdollRemote()
local teleportRemote = resolveTeleportRemote()

local XRAY_CONTAINER_NAME = "XRayOverlay"
local XRAY_TEMPLATE_NAMES = { "x-ray", "xray", "X-Ray", "XRay", "Xray" }
local XRAY_TEMPLATE_PART_NAMES = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local XRAY_SERVER_OVERLAY_NAME = "RagdollXRayOverlay"
local XRAY_BODY_LOCAL_TRANSPARENCY = 0.78

local XRAY_TEMPLATE_KEY_ALIASES = {
	Head = { "head" },
	Torso = { "torso", "uppertorso", "lowertorso" },
	["Right Arm"] = { "rightarm", "rightupperarm", "rightlowerarm", "righthand" },
	["Left Arm"] = { "leftarm", "leftupperarm", "leftlowerarm", "lefthand" },
	["Right Leg"] = { "rightleg", "rightupperleg", "rightlowerleg", "rightfoot" },
	["Left Leg"] = { "leftleg", "leftupperleg", "leftlowerleg", "leftfoot" },
}

local settingsValues = sanitizeSettings(DEFAULT_SETTINGS)
local settingsSlots = {}
local maxSaveSlots = DEFAULT_MAX_SAVE_SLOTS
local ragdollEnabled = false
local stiffenHeld = false
local sprintHeld = false
local timeControlFrozen = false
local timeControlSlowHeld = false
local timeControlFreezeSnapshots = {}
local timeControlFrozenCharacter = nil
local timeControlSlowConnection = nil
local updateSpeedometerVisual = function()
end
local hasWarnedMissingXRayTemplate = false
local xrayOriginalLocalTransparency = {}

local timeControlStartSound = Instance.new("Sound")
timeControlStartSound.Name = "TimeControlStart"
timeControlStartSound.SoundId = TIME_CONTROL_START_SOUND_ID
timeControlStartSound.Volume = 1
timeControlStartSound.Parent = SoundService

local timeControlEndSound = Instance.new("Sound")
timeControlEndSound.Name = "TimeControlEnd"
timeControlEndSound.SoundId = TIME_CONTROL_END_SOUND_ID
timeControlEndSound.Volume = 1
timeControlEndSound.Parent = SoundService

local function findXRayTemplate()
	for _, name in ipairs(XRAY_TEMPLATE_NAMES) do
		local direct = ReplicatedStorage:FindFirstChild(name)
		if direct and (direct:IsA("Model") or direct:IsA("Folder")) then
			return direct
		end
	end
	for _, name in ipairs(XRAY_TEMPLATE_NAMES) do
		local deep = ReplicatedStorage:FindFirstChild(name, true)
		if deep and (deep:IsA("Model") or deep:IsA("Folder")) then
			return deep
		end
	end
	return nil
end

local function resolveCharacterXRayTargetPart(character, templatePartName)
	if templatePartName == "Torso" then
		return character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	end
	if templatePartName == "Right Arm" then
		return character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm")
	end
	if templatePartName == "Left Arm" then
		return character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm")
	end
	if templatePartName == "Right Leg" then
		return character:FindFirstChild("Right Leg") or character:FindFirstChild("RightUpperLeg")
	end
	if templatePartName == "Left Leg" then
		return character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftUpperLeg")
	end
	return character:FindFirstChild(templatePartName)
end

local function normalizeTemplatePartKey(name)
	if typeof(name) ~= "string" then
		return ""
	end
	local key = string.lower(name)
	key = string.gsub(key, "[%s_%-%p]", "")
	return key
end

local function findTemplateXRayPart(template, templatePartName)
	if not template then
		return nil
	end
	local aliasKeys = XRAY_TEMPLATE_KEY_ALIASES[templatePartName]
	if not aliasKeys then
		aliasKeys = { normalizeTemplatePartKey(templatePartName) }
	end
	for _, alias in ipairs(aliasKeys) do
		local direct = template:FindFirstChild(alias)
		if direct and direct:IsA("BasePart") then
			return direct
		end
	end
	for _, descendant in ipairs(template:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local normalized = normalizeTemplatePartKey(descendant.Name)
			for _, alias in ipairs(aliasKeys) do
				if normalized == alias then
					return descendant
				end
			end
		end
	end
	return nil
end

local function isCharacterVisualBodyPart(character, part)
	if not part or not part:IsA("BasePart") then
		return false
	end
	if not part:IsDescendantOf(character) then
		return false
	end
	if part:GetAttribute("ragdoll_collider") == true then
		return false
	end
	local parentFolder = part:FindFirstAncestor(XRAY_CONTAINER_NAME)
	if parentFolder then
		return false
	end
	local serverOverlay = part:FindFirstAncestor(XRAY_SERVER_OVERLAY_NAME)
	if serverOverlay then
		return false
	end
	if part:FindFirstAncestorOfClass("Accessory") then
		return false
	end
	if part:FindFirstAncestorOfClass("Tool") then
		return false
	end
	return true
end

local function applyXRayBodyTransparency(character, enabled)
	for part in pairs(xrayOriginalLocalTransparency) do
		if not part or not part.Parent then
			xrayOriginalLocalTransparency[part] = nil
		end
	end

	if not character or not character.Parent then
		return
	end

	if enabled ~= true then
		for part, original in pairs(xrayOriginalLocalTransparency) do
			if part and part.Parent and part:IsDescendantOf(character) and part:IsA("BasePart") then
				part.LocalTransparencyModifier = original
			end
			xrayOriginalLocalTransparency[part] = nil
		end
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if isCharacterVisualBodyPart(character, descendant) then
			if xrayOriginalLocalTransparency[descendant] == nil then
				xrayOriginalLocalTransparency[descendant] = descendant.LocalTransparencyModifier
			end
			descendant.LocalTransparencyModifier = math.max(descendant.LocalTransparencyModifier, XRAY_BODY_LOCAL_TRANSPARENCY)
		end
	end
end

local function clearXRayOverlay(character)
	if not character or not character.Parent then
		return
	end
	local existing = character:FindFirstChild(XRAY_CONTAINER_NAME)
	if existing then
		existing:Destroy()
	end
end

local function applyXRayOverlay(character, enabled)
	if not character or not character.Parent then
		return
	end

	clearXRayOverlay(character)
	if enabled ~= true then
		applyXRayBodyTransparency(character, false)
		return
	end

	local template = findXRayTemplate()
	if not template then
		if not hasWarnedMissingXRayTemplate then
			hasWarnedMissingXRayTemplate = true
			warn("x-ray enabled but no x-ray rig found in ReplicatedStorage")
		end
		applyXRayBodyTransparency(character, false)
		return
	end

	local overlay = Instance.new("Folder")
	overlay.Name = XRAY_CONTAINER_NAME
	overlay.Parent = character

	local createdAny = false
	for _, templatePartName in ipairs(XRAY_TEMPLATE_PART_NAMES) do
		local templatePart = findTemplateXRayPart(template, templatePartName)
		local targetPart = resolveCharacterXRayTargetPart(character, templatePartName)
		if templatePart and templatePart:IsA("BasePart") and targetPart and targetPart:IsA("BasePart") then
			local clone = templatePart:Clone()
			clone.Name = "XRay_" .. templatePartName
			clone.Anchored = false
			clone.CanCollide = false
			clone.CanTouch = false
			clone.CanQuery = false
			clone.Massless = true
			clone.CastShadow = false
			clone.Parent = overlay
			clone.CFrame = targetPart.CFrame

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = targetPart
			weld.Part1 = clone
			weld.Parent = clone
			createdAny = true
		end
	end

	if not createdAny then
		overlay:Destroy()
		applyXRayBodyTransparency(character, false)
		return
	end

	applyXRayBodyTransparency(character, true)
end

local function invokeSettings(action, payload)
	if not settingsRemote then
		return nil
	end

	local ok, result = pcall(function()
		return settingsRemote:InvokeServer(action, payload)
	end)
	if ok then
		return result
	end

	warn(("settings remote failed action=%s"):format(tostring(action)))
	return nil
end

local masterVolumeMultiplier = 1
local lastAppliedMasterMultiplier = nil
local SOUND_BASE_VOLUME_ATTRIBUTE = "settings_base_volume"

local function applyMasterVolumeToSound(sound)
	if not sound or not sound:IsA("Sound") then
		return
	end

	local baseVolume = sound:GetAttribute(SOUND_BASE_VOLUME_ATTRIBUTE)
	if typeof(baseVolume) ~= "number" then
		baseVolume = sound.Volume
		sound:SetAttribute(SOUND_BASE_VOLUME_ATTRIBUTE, baseVolume)
	end

	sound.Volume = math.clamp(baseVolume * masterVolumeMultiplier, 0, 10)
end

local function applyMasterVolumeToExistingSounds()
	for _, descendant in ipairs(game:GetDescendants()) do
		if descendant:IsA("Sound") then
			applyMasterVolumeToSound(descendant)
		end
	end
end

game.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("Sound") then
		applyMasterVolumeToSound(descendant)
	end
end)

local sendTimeControlState

local function applySettingsToRuntime()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = settingsValues.camera.fov
	end

	local function getTargetWalkSpeed()
		local normalSpeed = settingsValues.physics.characterSpeed
		local sprintSpeed = settingsValues.player.sprintSpeed
		if sprintHeld then
			return sprintSpeed
		end
		return normalSpeed
	end

	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Parent then
		humanoid.WalkSpeed = getTargetWalkSpeed()
	end
	applyXRayOverlay(character, settingsValues.player.xray == true)

	masterVolumeMultiplier = math.clamp(settingsValues.audio.master / 100, 0, 1)
	if masterVolumeMultiplier ~= lastAppliedMasterMultiplier then
		lastAppliedMasterMultiplier = masterVolumeMultiplier
		applyMasterVolumeToExistingSounds()
	end

	localPlayer:SetAttribute("settings_blood_enabled", settingsValues.blood.enabled)
	localPlayer:SetAttribute("settings_blood_amount", settingsValues.blood.amount)
	localPlayer:SetAttribute("settings_player_self_collisions", settingsValues.player.selfCollisions)
	localPlayer:SetAttribute("settings_player_move_while_ragdolled", settingsValues.player.moveWhileRagdolled)
	localPlayer:SetAttribute("settings_player_move_intensity", settingsValues.player.moveIntensity)
	localPlayer:SetAttribute("settings_player_sprint_speed", settingsValues.player.sprintSpeed)
	localPlayer:SetAttribute("settings_player_ragdoll_preset", settingsValues.player.ragdollPreset)
	localPlayer:SetAttribute("settings_player_first_person_mode", settingsValues.player.firstPersonMode == true)
	localPlayer:SetAttribute("settings_player_xray", settingsValues.player.xray == true)
	localPlayer:SetAttribute("settings_player_stiff", settingsValues.player.stiff)
	localPlayer:SetAttribute("settings_physics_stiffness", settingsValues.physics.stiffness)
	localPlayer:SetAttribute("settings_physics_damping", settingsValues.physics.damping)
	localPlayer:SetAttribute("settings_physics_character_speed", settingsValues.physics.characterSpeed)
	localPlayer:SetAttribute("settings_physics_gravity", settingsValues.physics.gravity)
	localPlayer:SetAttribute("settings_physics_wind", settingsValues.physics.wind)
	localPlayer:SetAttribute("settings_physics_time_control_slow_percent", settingsValues.physics.timeControlSlowPercent)
	localPlayer:SetAttribute("settings_physics_debris_enabled", settingsValues.physics.debrisEnabled == true)
	localPlayer:SetAttribute("settings_physics_debris_mode", settingsValues.physics.debrisMode)
	localPlayer:SetAttribute("settings_physics_debris_average_cubes", settingsValues.physics.debrisAverageCubes)
	localPlayer:SetAttribute("settings_camera_effects", settingsValues.camera.effects)
	localPlayer:SetAttribute("settings_audio_effects", settingsValues.audio.effects)
	localPlayer:SetAttribute("settings_audio_metal_pipe_mode", settingsValues.audio.metalPipeMode == true)
	localPlayer:SetAttribute("settings_ui_speedometer_enabled", settingsValues.ui.speedometerEnabled)
	localPlayer:SetAttribute("settings_ui_speedometer_unit", settingsValues.ui.speedometerUnit)

	if timeControlSlowHeld and sendTimeControlState then
		sendTimeControlState("set_slow_hold", true)
	end

	if not ragdollRemote then
		ragdollRemote = resolveRagdollRemote()
	end
	if ragdollRemote then
		ragdollRemote:FireServer({
			enabled = ragdollEnabled == true,
			selfCollisions = settingsValues.player.selfCollisions ~= false,
			moveWhileRagdolled = settingsValues.player.moveWhileRagdolled == true,
			ragdollPreset = settingsValues.player.ragdollPreset,
			moveIntensity = settingsValues.player.moveIntensity,
			sprintSpeed = settingsValues.player.sprintSpeed,
			sprintHeld = sprintHeld == true,
			physicsStiffness = settingsValues.physics.stiffness,
			physicsDamping = settingsValues.physics.damping,
			physicsWind = settingsValues.physics.wind,
			physicsDebrisEnabled = settingsValues.physics.debrisEnabled == true,
			physicsDebrisMode = settingsValues.physics.debrisMode,
			physicsDebrisAverageCubes = settingsValues.physics.debrisAverageCubes,
			characterSpeed = settingsValues.physics.characterSpeed,
			characterGravity = settingsValues.physics.gravity,
			xrayEnabled = settingsValues.player.xray == true,
			stiffPercent = settingsValues.player.stiff,
			stiffenHeld = stiffenHeld == true,
			metalPipeMode = settingsValues.audio.metalPipeMode == true,
		})
	end

	updateSpeedometerVisual()
end

local function loadInitialState()
	local result = invokeSettings("get_state", nil)
	if type(result) ~= "table" or result.ok ~= true then
		return
	end

	settingsValues = sanitizeSettings(result.current)
	settingsSlots = sanitizeSlots(result.slots)

	if typeof(result.maxSaveSlots) == "number" then
		local parsed = math.floor(result.maxSaveSlots)
		if parsed >= 1 and parsed <= 12 then
			maxSaveSlots = parsed
		end
	end

	applySettingsToRuntime()
end

preloadImpactSounds()
loadInitialState()
applySettingsToRuntime()

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	applySettingsToRuntime()
end)

local function requestAutosave(flushNow)
	invokeSettings("autosave", {
		settings = settingsValues,
	})

	if flushNow then
		invokeSettings("flush", nil)
	end
end

local settingsGui = Instance.new("ScreenGui")
settingsGui.Name = "settings_panel_ui"
settingsGui.ResetOnSpawn = false
settingsGui.IgnoreGuiInset = true
settingsGui.DisplayOrder = 120
settingsGui.Parent = playerGui

local KEYBINDS_EXPANDED_WIDTH = 560
local KEYBINDS_COLLAPSED_WIDTH = 162
local KEYBINDS_COLLAPSED_HEIGHT = 38
local KEYBINDS_HOVER_OPEN_DELAY = 0.12
local KEYBINDS_HOVER_CLOSE_DELAY = 0.08

local keybindsPanel = Instance.new("Frame")
keybindsPanel.Name = "keybinds_panel"
keybindsPanel.AnchorPoint = Vector2.new(1, 1)
keybindsPanel.Position = UDim2.new(1, -16, 1, -16)
keybindsPanel.Size = UDim2.fromOffset(KEYBINDS_COLLAPSED_WIDTH, KEYBINDS_COLLAPSED_HEIGHT)
keybindsPanel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
keybindsPanel.BackgroundTransparency = 0.2
keybindsPanel.BorderSizePixel = 0
keybindsPanel.ZIndex = 0
keybindsPanel.Active = true
keybindsPanel.ClipsDescendants = true
keybindsPanel.Parent = settingsGui

local keybindsCorner = Instance.new("UICorner")
keybindsCorner.CornerRadius = UDim.new(0, 12)
keybindsCorner.Parent = keybindsPanel

local keybindsStroke = Instance.new("UIStroke")
keybindsStroke.Thickness = 1
keybindsStroke.Color = Color3.fromRGB(80, 80, 80)
keybindsStroke.Transparency = 0
keybindsStroke.Parent = keybindsPanel

local keybindsTitle = Instance.new("TextLabel")
keybindsTitle.Name = "title"
keybindsTitle.BackgroundTransparency = 1
keybindsTitle.AnchorPoint = Vector2.new(0, 0)
keybindsTitle.Position = UDim2.fromOffset(14, 10)
keybindsTitle.Size = UDim2.fromOffset(112, 24)
keybindsTitle.Font = Enum.Font.GothamBold
keybindsTitle.TextSize = 18
keybindsTitle.TextXAlignment = Enum.TextXAlignment.Left
keybindsTitle.TextColor3 = Color3.fromRGB(235, 238, 244)
keybindsTitle.Text = "keybinds"
keybindsTitle.Parent = keybindsPanel

local keybindsHint = Instance.new("TextLabel")
keybindsHint.Name = "hint"
keybindsHint.BackgroundTransparency = 1
keybindsHint.AnchorPoint = Vector2.new(0, 0)
keybindsHint.Position = UDim2.fromOffset(14, 32)
keybindsHint.Size = UDim2.fromOffset(120, 18)
keybindsHint.Font = Enum.Font.Gotham
keybindsHint.TextSize = 12
keybindsHint.TextXAlignment = Enum.TextXAlignment.Left
keybindsHint.TextColor3 = Color3.fromRGB(173, 179, 193)
keybindsHint.Text = "press or click"
keybindsHint.Parent = keybindsPanel

local keycapEntries = {}

local function createKeycap(name: string, keyText: string, labelText: string, textSize: number)
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(1, 0)
	button.Size = UDim2.fromOffset(68, 68)
	button.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
	button.BackgroundTransparency = 0
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBlack
	button.TextSize = textSize
	button.TextColor3 = Color3.fromRGB(245, 248, 255)
	button.Text = keyText
	button.Parent = keybindsPanel

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(130, 130, 130)
	stroke.Transparency = 0
	stroke.Parent = button

	local label = Instance.new("TextLabel")
	label.Name = name .. "_label"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(1, 0)
	label.Size = UDim2.fromOffset(68, 24)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(228, 228, 228)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Text = labelText
	label.Parent = keybindsPanel

	table.insert(keycapEntries, {
		button = button,
		label = label,
	})

	return button, stroke, label
end

local keycapButton, keycapStroke, keybindLabel = createKeycap("ragdoll_keycap", "r", "ragdoll", 38)
local stiffKeycapButton, stiffKeycapStroke, stiffKeybindLabel = createKeycap("stiffen_keycap", "f", "stiffen", 38)
local sprintKeycapButton, sprintKeycapStroke, sprintKeybindLabel = createKeycap("sprint_keycap", "ctrl", "sprint", 24)
local timeControlKeycapButton, timeControlKeycapStroke, timeControlKeybindLabel = createKeycap("time_control_keycap", "q", "time control", 36)
local pushKeycapButton, pushKeycapStroke = createKeycap("push_keycap", "g", "push", 36)

local speedometerTitle = Instance.new("TextLabel")
speedometerTitle.Name = "speedometer_title"
speedometerTitle.BackgroundTransparency = 1
speedometerTitle.Position = UDim2.fromOffset(14, 116)
speedometerTitle.Size = UDim2.fromOffset(128, 18)
speedometerTitle.Font = Enum.Font.GothamSemibold
speedometerTitle.TextSize = 13
speedometerTitle.TextColor3 = Color3.fromRGB(200, 206, 218)
speedometerTitle.TextXAlignment = Enum.TextXAlignment.Left
speedometerTitle.Text = "speedometer"
speedometerTitle.Parent = keybindsPanel

local speedometerValue = Instance.new("TextLabel")
speedometerValue.Name = "speedometer_value"
speedometerValue.BackgroundTransparency = 1
speedometerValue.Position = UDim2.fromOffset(14, 132)
speedometerValue.Size = UDim2.fromOffset(128, 26)
speedometerValue.Font = Enum.Font.GothamBold
speedometerValue.TextSize = 18
speedometerValue.TextColor3 = Color3.fromRGB(240, 243, 248)
speedometerValue.TextXAlignment = Enum.TextXAlignment.Left
speedometerValue.Text = "0 mph"
speedometerValue.Parent = keybindsPanel

local STUDS_PER_SECOND_TO_MPH = 0.681818
local STUDS_PER_SECOND_TO_KMH = 1.09728

local keycapBackgroundDefault = Color3.fromRGB(80, 80, 80)
local keycapBackgroundPressed = Color3.fromRGB(44, 44, 44)
local keycapTextDefault = Color3.fromRGB(242, 242, 242)
local keycapTextPressed = Color3.fromRGB(221, 221, 221)
local keycapStrokeDefault = Color3.fromRGB(130, 130, 130)
local keycapStrokePressed = Color3.fromRGB(92, 92, 92)

local KEYCAP_RIGHT_MARGIN = 16
local KEYCAP_TOP = 16
local KEYCAP_STEP_X = 76
local KEYCAP_ROW_HEIGHT = 92
local KEYCAP_LABEL_Y_OFFSET = 74

local keycapPositionDefault = UDim2.new(1, -16, 0, 16)
local keycapPositionPressed = UDim2.new(1, -16, 0, 18)
local stiffKeycapPositionDefault = UDim2.new(1, -92, 0, 16)
local stiffKeycapPositionPressed = UDim2.new(1, -92, 0, 18)
local sprintKeycapPositionDefault = UDim2.new(1, -168, 0, 16)
local sprintKeycapPositionPressed = UDim2.new(1, -168, 0, 18)
local timeControlKeycapPositionDefault = UDim2.new(1, -244, 0, 16)
local timeControlKeycapPositionPressed = UDim2.new(1, -244, 0, 18)
local pushKeycapState = {
	keyDown = false,
	pointerDown = false,
	tween = nil,
	positionDefault = UDim2.new(1, -320, 0, 16),
	positionPressed = UDim2.new(1, -320, 0, 18),
}
local keybindsPanelState = {
	expanded = false,
	hovering = false,
	hoverToken = 0,
	tween = nil,
	expandedSize = UDim2.fromOffset(KEYBINDS_EXPANDED_WIDTH, 170),
	collapsedSize = UDim2.fromOffset(KEYBINDS_COLLAPSED_WIDTH, KEYBINDS_COLLAPSED_HEIGHT),
}

local function refreshKeybindPanelVisual(immediate: boolean)
	local expanded = keybindsPanelState.expanded == true
	if expanded then
		keybindsTitle.Position = UDim2.fromOffset(14, 10)
		keybindsTitle.Size = UDim2.fromOffset(148, 24)
		keybindsTitle.TextXAlignment = Enum.TextXAlignment.Left
		keybindsHint.Visible = true
	else
		keybindsTitle.Position = UDim2.fromOffset(12, 6)
		keybindsTitle.Size = UDim2.new(1, -24, 0, 24)
		keybindsTitle.TextXAlignment = Enum.TextXAlignment.Left
		keybindsHint.Visible = false
	end

	for _, entry in ipairs(keycapEntries) do
		entry.button.Visible = expanded
		entry.label.Visible = expanded
	end

	local targetSize = expanded and keybindsPanelState.expandedSize or keybindsPanelState.collapsedSize
	if immediate then
		keybindsPanel.Size = targetSize
		return
	end

	if keybindsPanelState.tween then
		keybindsPanelState.tween:Cancel()
	end
	keybindsPanelState.tween = TweenService:Create(keybindsPanel, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
	})
	keybindsPanelState.tween:Play()
end

local function setKeybindPanelExpanded(expanded: boolean, immediate: boolean)
	local nextExpanded = expanded == true
	if keybindsPanelState.expanded == nextExpanded and immediate ~= true then
		return
	end
	keybindsPanelState.expanded = nextExpanded
	refreshKeybindPanelVisual(immediate == true)
	updateSpeedometerVisual()
end

local function setKeybindPanelHover(hovering: boolean)
	keybindsPanelState.hovering = hovering == true
	keybindsPanelState.hoverToken += 1
	local token = keybindsPanelState.hoverToken
	local delaySeconds = keybindsPanelState.hovering and KEYBINDS_HOVER_OPEN_DELAY or KEYBINDS_HOVER_CLOSE_DELAY
	task.delay(delaySeconds, function()
		if keybindsPanelState.hoverToken ~= token then
			return
		end
		setKeybindPanelExpanded(keybindsPanelState.hovering, false)
	end)
end

local function applyKeybindLayout()
	for index, entry in ipairs(keycapEntries) do
		local zeroIndex = index - 1
		local row = 0
		local col = zeroIndex
		local rightOffset = KEYCAP_RIGHT_MARGIN + (col * KEYCAP_STEP_X)
		local topOffset = KEYCAP_TOP + (row * KEYCAP_ROW_HEIGHT)
		local defaultPos = UDim2.new(1, -rightOffset, 0, topOffset)
		local pressedPos = UDim2.new(1, -rightOffset, 0, topOffset + 2)

		entry.button.Position = defaultPos
		entry.label.Position = UDim2.new(1, -rightOffset, 0, topOffset + KEYCAP_LABEL_Y_OFFSET)

		if entry.button == keycapButton then
			keycapPositionDefault = defaultPos
			keycapPositionPressed = pressedPos
		elseif entry.button == stiffKeycapButton then
			stiffKeycapPositionDefault = defaultPos
			stiffKeycapPositionPressed = pressedPos
		elseif entry.button == sprintKeycapButton then
			sprintKeycapPositionDefault = defaultPos
			sprintKeycapPositionPressed = pressedPos
		elseif entry.button == timeControlKeycapButton then
			timeControlKeycapPositionDefault = defaultPos
			timeControlKeycapPositionPressed = pressedPos
		elseif entry.button == pushKeycapButton then
			pushKeycapState.positionDefault = defaultPos
			pushKeycapState.positionPressed = pressedPos
		end
	end

	local rowCount = 1
	local speedometerTitleY = KEYCAP_TOP + (rowCount * KEYCAP_ROW_HEIGHT) + 8
	local speedometerValueY = speedometerTitleY + 16
	speedometerTitle.Position = UDim2.fromOffset(14, speedometerTitleY)
	speedometerValue.Position = UDim2.fromOffset(14, speedometerValueY)

	local panelHeight = math.max(170, speedometerValueY + 26 + 12)
	keybindsPanelState.expandedSize = UDim2.fromOffset(KEYBINDS_EXPANDED_WIDTH, panelHeight)
end

applyKeybindLayout()
setKeybindPanelExpanded(false, true)

keybindsPanel.MouseEnter:Connect(function()
	setKeybindPanelHover(true)
end)

keybindsPanel.MouseLeave:Connect(function()
	setKeybindPanelHover(false)
end)

local STIFFEN_KEY_CODE = Enum.KeyCode.F
local TIME_CONTROL_KEY_CODE = Enum.KeyCode.Q
local TIME_CONTROL_HOLD_THRESHOLD = 0.2
local SPRINT_KEY_CODES = {
	[Enum.KeyCode.LeftControl] = true,
	[Enum.KeyCode.RightControl] = true,
}

local isRKeyDown = false
local isKeycapPointerDown = false
local keycapTween = nil
local isFKeyDown = false
local isStiffenPointerDown = false
local stiffKeycapTween = nil
local isSprintKeyDown = false
local isSprintPointerDown = false
local sprintKeycapTween = nil
local isQKeyDown = false
local isTimeControlPointerDown = false
local timeControlKeycapTween = nil
local timeControlHoldToken = 0
local lastRagdollToggleAt = 0
local cameraSettleToken = 0
local UNRAGDOLL_CAMERA_DELAY = 0.16
local FIRST_PERSON_HEAD_SUBJECT_DISTANCE = 0.65
local firstPersonForwardLockActive = false
local firstPersonForwardUnlockUntil = 0
local userGameSettings = nil
local savedRotationType = nil

do
	local ok, service = pcall(function()
		return UserSettings():GetService("UserGameSettings")
	end)
	if ok and service then
		userGameSettings = service
	end
end

local function setFirstPersonMovementRelative(active)
	if not userGameSettings then
		return
	end

	if active then
		if savedRotationType == nil then
			local okRead, current = pcall(function()
				return userGameSettings.RotationType
			end)
			if okRead then
				savedRotationType = current
			end
		end
		pcall(function()
			userGameSettings.RotationType = Enum.RotationType.MovementRelative
		end)
		return
	end

	if savedRotationType ~= nil then
		pcall(function()
			userGameSettings.RotationType = savedRotationType
		end)
	end
end

local function getSpeedometerRootPart()
	local character = localPlayer.Character
	if not character then
		return nil
	end

	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

updateSpeedometerVisual = function()
	local uiSettings = settingsValues.ui
	local enabled = uiSettings and uiSettings.speedometerEnabled == true
	local canShow = enabled and keybindsPanelState.expanded == true

	speedometerTitle.Visible = canShow
	speedometerValue.Visible = canShow
	if not canShow then
		return
	end

	local root = getSpeedometerRootPart()
	local studsPerSecond = 0
	if root then
		local velocity = root.AssemblyLinearVelocity
		studsPerSecond = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	end

	local unit = uiSettings.speedometerUnit
	if unit == "kph" then
		local kmh = studsPerSecond * STUDS_PER_SECOND_TO_KMH
		speedometerValue.Text = ("%d kph"):format(math.floor(kmh + 0.5))
	else
		local mph = studsPerSecond * STUDS_PER_SECOND_TO_MPH
		speedometerValue.Text = ("%d mph"):format(math.floor(mph + 0.5))
	end
end

local function setCameraSubjectToRagdollBody(camera, character)
	if not camera or not character then
		return false
	end

	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		camera.CameraSubject = head
		return true
	end

	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if torso and torso:IsA("BasePart") then
		camera.CameraSubject = torso
		return true
	end

	return false
end

local function shouldUseHeadCameraSubject(camera, character)
	if not camera or not character then
		return false
	end
	if localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
		return true
	end

	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end

	local distance = (camera.CFrame.Position - head.Position).Magnitude
	return distance <= FIRST_PERSON_HEAD_SUBJECT_DISTANCE
end

local function ensureCameraForRagdollState()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local character = localPlayer.Character
	if not character then
		return
	end

	local firstPersonModeEnabled = settingsValues.player.firstPersonMode == true
	local now = os.clock()
	if firstPersonModeEnabled and shouldUseHeadCameraSubject(camera, character) and now >= firstPersonForwardUnlockUntil then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			setFirstPersonMovementRelative(true)
			firstPersonForwardLockActive = true
			camera.CameraType = Enum.CameraType.Scriptable

			if ragdollEnabled then
				-- ragdoll: follow head look direction (pitch/yaw), but keep stable roll.
				local forward = head.CFrame.LookVector
				if forward.Magnitude <= 0.001 then
					forward = Vector3.new(0, 0, -1)
				else
					forward = forward.Unit
				end
				local desiredPos = head.Position + (forward * 0.08) + Vector3.new(0, 0.03, 0)
				local desired = CFrame.lookAt(desiredPos, desiredPos + forward, Vector3.new(0, 1, 0))
				camera.CFrame = camera.CFrame:Lerp(desired, 0.25)
			else
				-- normal: avoid camera/head feedback loops by using body forward.
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Parent and humanoid.AutoRotate ~= true then
					humanoid.AutoRotate = true
				end

				local facingPart = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or head
				local forward = facingPart.CFrame.LookVector
				local horizontalForward = Vector3.new(forward.X, 0, forward.Z)
				if horizontalForward.Magnitude > 0.001 then
					forward = horizontalForward.Unit
				elseif forward.Magnitude > 0.001 then
					forward = forward.Unit
				else
					forward = Vector3.new(0, 0, -1)
				end

				local cameraPos = head.Position + Vector3.new(0, 0.03, 0) - (forward * 0.06)
				camera.CFrame = CFrame.lookAt(cameraPos, cameraPos + forward, Vector3.new(0, 1, 0))
			end
			return
		end
	end

	firstPersonForwardLockActive = false
	setFirstPersonMovementRelative(false)
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end

	if ragdollEnabled then
		if setCameraSubjectToRagdollBody(camera, character) then
			return
		end
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Parent then
		camera.CameraSubject = humanoid
	end
end

local function sendRagdollState(enabled: boolean)
	if not ragdollRemote then
		ragdollRemote = resolveRagdollRemote()
		if not ragdollRemote then
			return
		end
	end

	ragdollRemote:FireServer({
		enabled = enabled == true,
		selfCollisions = settingsValues.player.selfCollisions ~= false,
		moveWhileRagdolled = settingsValues.player.moveWhileRagdolled == true,
		ragdollPreset = settingsValues.player.ragdollPreset,
		moveIntensity = settingsValues.player.moveIntensity,
		sprintSpeed = settingsValues.player.sprintSpeed,
		sprintHeld = sprintHeld == true,
		physicsStiffness = settingsValues.physics.stiffness,
		physicsDamping = settingsValues.physics.damping,
		physicsWind = settingsValues.physics.wind,
		physicsDebrisEnabled = settingsValues.physics.debrisEnabled == true,
		physicsDebrisMode = settingsValues.physics.debrisMode,
		physicsDebrisAverageCubes = settingsValues.physics.debrisAverageCubes,
		characterSpeed = settingsValues.physics.characterSpeed,
		characterGravity = settingsValues.physics.gravity,
		xrayEnabled = settingsValues.player.xray == true,
		stiffPercent = settingsValues.player.stiff,
		stiffenHeld = stiffenHeld == true,
		metalPipeMode = settingsValues.audio.metalPipeMode == true,
	})
end

local function playTimeControlStartSound()
	timeControlStartSound.TimePosition = 0
	timeControlStartSound:Play()
end

local function playTimeControlEndSound()
	timeControlEndSound.TimePosition = 0
	timeControlEndSound:Play()
end

local function getCharacterPartsForTimeControl(character: Model): {BasePart}
	local parts = {}
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			parts[#parts + 1] = descendant
		end
	end
	return parts
end

local function clearTimeControlSlowConnection()
	if timeControlSlowConnection then
		timeControlSlowConnection:Disconnect()
		timeControlSlowConnection = nil
	end
end

local function getTimeControlSlowTargetFov()
	local baseFov = settingsValues.camera.fov
	local slowPercent = math.clamp(settingsValues.physics.timeControlSlowPercent / 100, 0.05, 1)
	local slowAlpha = 1 - slowPercent
	-- visual-only slowdown: keep physics untouched and only compress fov a bit.
	local fovScale = 1 - (0.2 * slowAlpha)
	return math.clamp(baseFov * fovScale, 20, 240)
end

local function applyLocalTimeFreeze(enabled: boolean)
	local character = localPlayer.Character
	if not character or not character.Parent then
		timeControlFrozenCharacter = nil
		table.clear(timeControlFreezeSnapshots)
		return
	end

	if enabled then
		timeControlFrozenCharacter = character
		table.clear(timeControlFreezeSnapshots)
		for _, part in ipairs(getCharacterPartsForTimeControl(character)) do
			timeControlFreezeSnapshots[#timeControlFreezeSnapshots + 1] = {
				part = part,
				anchored = part.Anchored,
				linearVelocity = part.AssemblyLinearVelocity,
				angularVelocity = part.AssemblyAngularVelocity,
			}

			part.Anchored = true
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
		return
	end

	local frozenCharacter = timeControlFrozenCharacter
	if not frozenCharacter or not frozenCharacter.Parent then
		timeControlFrozenCharacter = nil
		table.clear(timeControlFreezeSnapshots)
		return
	end

	for _, snapshot in ipairs(timeControlFreezeSnapshots) do
		local part = snapshot.part
		if part and part.Parent and part:IsDescendantOf(frozenCharacter) then
			part.Anchored = snapshot.anchored
		end
	end

	for _, snapshot in ipairs(timeControlFreezeSnapshots) do
		local part = snapshot.part
		if part and part.Parent and part:IsDescendantOf(frozenCharacter) then
			part.AssemblyLinearVelocity = snapshot.linearVelocity
			part.AssemblyAngularVelocity = snapshot.angularVelocity
		end
	end

	timeControlFrozenCharacter = nil
	table.clear(timeControlFreezeSnapshots)
end

local function setTimeControlSlowRuntime(enabled: boolean)
	clearTimeControlSlowConnection()
	if not enabled then
		local camera = Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = settingsValues.camera.fov
		end
		return
	end

	timeControlSlowConnection = RunService.RenderStepped:Connect(function(dt)
		if not timeControlSlowHeld or timeControlFrozen then
			return
		end

		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		local targetFov = getTimeControlSlowTargetFov()
		local alpha = math.clamp(math.max(dt, 1 / 240) * 10, 0, 1)
		camera.FieldOfView = camera.FieldOfView + ((targetFov - camera.FieldOfView) * alpha)
	end)
end

sendTimeControlState = function(action: string, enabled: boolean)
	local nextValue = enabled == true
	if action == "set_freeze" then
		applyLocalTimeFreeze(nextValue)
	elseif action == "set_slow_hold" then
		setTimeControlSlowRuntime(nextValue)
	end
end

local function setTimeControlFrozen(active: boolean)
	local nextValue = active == true
	if timeControlFrozen == nextValue then
		return
	end
	timeControlFrozen = nextValue

	if nextValue then
		playTimeControlStartSound()
	else
		playTimeControlEndSound()
	end

	sendTimeControlState("set_freeze", nextValue)
end

local function setTimeControlSlowHold(active: boolean)
	local nextValue = active == true
	if timeControlSlowHeld == nextValue then
		return
	end
	if nextValue and timeControlFrozen then
		return
	end

	timeControlSlowHeld = nextValue
	if nextValue then
		playTimeControlStartSound()
	else
		playTimeControlEndSound()
	end
	sendTimeControlState("set_slow_hold", nextValue)
end

local function toggleTimeControlFreeze()
	if timeControlSlowHeld then
		setTimeControlSlowHold(false)
	end
	setTimeControlFrozen(not timeControlFrozen)
end

local function setStiffenHeld(active: boolean)
	local nextValue = (active == true) and (ragdollEnabled == true)
	if stiffenHeld == nextValue then
		return
	end
	stiffenHeld = nextValue
	sendRagdollState(ragdollEnabled)
end

local function toggleRagdoll()
	local now = os.clock()
	if (now - lastRagdollToggleAt) < 0.15 then
		return
	end
	lastRagdollToggleAt = now

	ragdollEnabled = not ragdollEnabled
	if not ragdollEnabled then
		stiffenHeld = false
	end
	cameraSettleToken += 1
	local settleToken = cameraSettleToken
	sendRagdollState(ragdollEnabled)
	if ragdollEnabled and (isFKeyDown or isStiffenPointerDown) then
		setStiffenHeld(true)
	end

	if ragdollEnabled then
		ensureCameraForRagdollState()
		return
	end

	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	if camera and character then
		setCameraSubjectToRagdollBody(camera, character)
	end

	task.delay(UNRAGDOLL_CAMERA_DELAY, function()
		if settleToken ~= cameraSettleToken then
			return
		end
		if ragdollEnabled then
			return
		end
		ensureCameraForRagdollState()
	end)
end

local function updateKeycapPressedVisual()
	local pressed = isRKeyDown or isKeycapPointerDown
	local targetPosition = pressed and keycapPositionPressed or keycapPositionDefault
	local targetBackground = pressed and keycapBackgroundPressed or keycapBackgroundDefault
	local targetText = pressed and keycapTextPressed or keycapTextDefault
	local targetStroke = pressed and keycapStrokePressed or keycapStrokeDefault

	if keycapTween then
		keycapTween:Cancel()
	end
	keycapTween = TweenService:Create(keycapButton, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = targetPosition,
		BackgroundColor3 = targetBackground,
		TextColor3 = targetText,
	})
	keycapTween:Play()

	keycapStroke.Color = targetStroke
end

local function updateStiffenKeyVisual()
	local pressed = isFKeyDown or isStiffenPointerDown
	local targetPosition = pressed and stiffKeycapPositionPressed or stiffKeycapPositionDefault
	local targetBackground = pressed and keycapBackgroundPressed or keycapBackgroundDefault
	local targetText = pressed and keycapTextPressed or keycapTextDefault
	local targetStroke = pressed and keycapStrokePressed or keycapStrokeDefault

	if stiffKeycapTween then
		stiffKeycapTween:Cancel()
	end
	stiffKeycapTween = TweenService:Create(stiffKeycapButton, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = targetPosition,
		BackgroundColor3 = targetBackground,
		TextColor3 = targetText,
	})
	stiffKeycapTween:Play()

	stiffKeycapStroke.Color = targetStroke
end

local function updateSprintKeyVisual()
	local pressed = isSprintKeyDown or isSprintPointerDown
	local targetPosition = pressed and sprintKeycapPositionPressed or sprintKeycapPositionDefault
	local targetBackground = pressed and keycapBackgroundPressed or keycapBackgroundDefault
	local targetText = pressed and keycapTextPressed or keycapTextDefault
	local targetStroke = pressed and keycapStrokePressed or keycapStrokeDefault

	if sprintKeycapTween then
		sprintKeycapTween:Cancel()
	end
	sprintKeycapTween = TweenService:Create(sprintKeycapButton, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = targetPosition,
		BackgroundColor3 = targetBackground,
		TextColor3 = targetText,
	})
	sprintKeycapTween:Play()

	sprintKeycapStroke.Color = targetStroke
end

local function updateTimeControlKeyVisual()
	local pressed = isQKeyDown or isTimeControlPointerDown
	local targetPosition = pressed and timeControlKeycapPositionPressed or timeControlKeycapPositionDefault
	local targetBackground = pressed and keycapBackgroundPressed or keycapBackgroundDefault
	local targetText = pressed and keycapTextPressed or keycapTextDefault
	local targetStroke = pressed and keycapStrokePressed or keycapStrokeDefault

	if timeControlKeycapTween then
		timeControlKeycapTween:Cancel()
	end
	timeControlKeycapTween = TweenService:Create(timeControlKeycapButton, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = targetPosition,
		BackgroundColor3 = targetBackground,
		TextColor3 = targetText,
	})
	timeControlKeycapTween:Play()

	timeControlKeycapStroke.Color = targetStroke
end

local function updatePushKeyVisual()
	local pressed = pushKeycapState.keyDown or pushKeycapState.pointerDown
	local targetPosition = pressed and pushKeycapState.positionPressed or pushKeycapState.positionDefault
	local targetBackground = pressed and keycapBackgroundPressed or keycapBackgroundDefault
	local targetText = pressed and keycapTextPressed or keycapTextDefault
	local targetStroke = pressed and keycapStrokePressed or keycapStrokeDefault

	if pushKeycapState.tween then
		pushKeycapState.tween:Cancel()
	end
	pushKeycapState.tween = TweenService:Create(pushKeycapButton, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Position = targetPosition,
		BackgroundColor3 = targetBackground,
		TextColor3 = targetText,
	})
	pushKeycapState.tween:Play()

	pushKeycapStroke.Color = targetStroke
end

local function setSprintHeld(active: boolean)
	local nextValue = active == true
	if sprintHeld == nextValue then
		return
	end
	sprintHeld = nextValue
	applySettingsToRuntime()
end

keycapButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isKeycapPointerDown = true
		updateKeycapPressedVisual()
	end
end)

keycapButton.Activated:Connect(function()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	toggleRagdoll()
end)

keycapButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isKeycapPointerDown = false
		updateKeycapPressedVisual()
	end
end)

keycapButton.MouseLeave:Connect(function()
	isKeycapPointerDown = false
	updateKeycapPressedVisual()
end)

stiffKeycapButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isStiffenPointerDown = true
		updateStiffenKeyVisual()
		if ragdollEnabled then
			setStiffenHeld(true)
		end
	end
end)

stiffKeycapButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isStiffenPointerDown = false
		updateStiffenKeyVisual()
		setStiffenHeld(false)
	end
end)

stiffKeycapButton.MouseLeave:Connect(function()
	isStiffenPointerDown = false
	updateStiffenKeyVisual()
	setStiffenHeld(false)
end)

sprintKeycapButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isSprintPointerDown = true
		updateSprintKeyVisual()
		setSprintHeld(true)
	end
end)

sprintKeycapButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isSprintPointerDown = false
		updateSprintKeyVisual()
		setSprintHeld(false)
	end
end)

sprintKeycapButton.MouseLeave:Connect(function()
	isSprintPointerDown = false
	updateSprintKeyVisual()
	setSprintHeld(false)
end)

timeControlKeycapButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isTimeControlPointerDown = true
		updateTimeControlKeyVisual()
	end
end)

timeControlKeycapButton.Activated:Connect(function()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	toggleTimeControlFreeze()
end)

timeControlKeycapButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isTimeControlPointerDown = false
		updateTimeControlKeyVisual()
	end
end)

timeControlKeycapButton.MouseLeave:Connect(function()
	isTimeControlPointerDown = false
	updateTimeControlKeyVisual()
end)

pushKeycapButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pushKeycapState.pointerDown = true
		updatePushKeyVisual()
	end
end)

pushKeycapButton.Activated:Connect(function()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if not ragdollRemote then
		ragdollRemote = resolveRagdollRemote()
	end
	if ragdollRemote then
		ragdollRemote:FireServer({
			action = "push_attack",
		})
	end
end)

pushKeycapButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pushKeycapState.pointerDown = false
		updatePushKeyVisual()
	end
end)

pushKeycapButton.MouseLeave:Connect(function()
	pushKeycapState.pointerDown = false
	updatePushKeyVisual()
end)

updateKeycapPressedVisual()
updateStiffenKeyVisual()
updateSprintKeyVisual()
updateTimeControlKeyVisual()
updatePushKeyVisual()
updateSpeedometerVisual()

RunService.RenderStepped:Connect(function()
	updateSpeedometerVisual()
	ensureCameraForRagdollState()
end)

local closeSettingsPanel

local function createSettingsPanel()
local panel = Instance.new("Frame")
panel.Name = "panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(820, 620)
panel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
panel.BackgroundTransparency = 0.2
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = settingsGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 8)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Thickness = 1
panelStroke.Color = Color3.fromRGB(80, 80, 80)
panelStroke.Transparency = 0
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "title"
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 8)
title.Size = UDim2.fromOffset(460, 60)
title.Font = Enum.Font.GothamBold
title.TextSize = 55
title.TextColor3 = Color3.fromRGB(230, 230, 230)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "settings"
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Name = "close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 8)
closeButton.Size = UDim2.fromOffset(92, 30)
closeButton.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
closeButton.BackgroundTransparency = 0
closeButton.BorderSizePixel = 0
closeButton.Text = "close"
closeButton.TextColor3 = Color3.fromRGB(230, 230, 230)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 15
closeButton.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeButton

closeButton.Activated:Connect(function()
	if closeSettingsPanel then
		closeSettingsPanel()
	else
		panel.Visible = false
	end
end)

local sidebar = Instance.new("Frame")
sidebar.Name = "options_sidebar"
sidebar.Position = UDim2.fromOffset(10, 78)
sidebar.Size = UDim2.new(0, 170, 1, -88)
sidebar.BackgroundColor3 = Color3.fromRGB(46, 46, 46)
sidebar.BackgroundTransparency = 0.15
sidebar.BorderSizePixel = 0
sidebar.Parent = panel

local sidebarCorner = Instance.new("UICorner")
sidebarCorner.CornerRadius = UDim.new(0, 8)
sidebarCorner.Parent = sidebar

local sidebarStroke = Instance.new("UIStroke")
sidebarStroke.Thickness = 1
sidebarStroke.Color = Color3.fromRGB(110, 110, 110)
sidebarStroke.Transparency = 0
sidebarStroke.Parent = sidebar

local sidebarTitle = Instance.new("TextLabel")
sidebarTitle.Name = "options_title"
sidebarTitle.BackgroundTransparency = 1
sidebarTitle.Position = UDim2.fromOffset(14, 10)
sidebarTitle.Size = UDim2.new(1, -28, 0, 22)
sidebarTitle.Font = Enum.Font.GothamBold
sidebarTitle.Text = "options"
sidebarTitle.TextColor3 = Color3.fromRGB(210, 230, 240)
sidebarTitle.TextSize = 15
sidebarTitle.TextXAlignment = Enum.TextXAlignment.Left
sidebarTitle.Parent = sidebar

local sidebarButtons = Instance.new("ScrollingFrame")
sidebarButtons.Name = "buttons_holder"
sidebarButtons.Position = UDim2.fromOffset(10, 38)
sidebarButtons.Size = UDim2.new(1, -20, 1, -48)
sidebarButtons.BackgroundTransparency = 1
sidebarButtons.BorderSizePixel = 0
sidebarButtons.CanvasSize = UDim2.fromOffset(0, 0)
sidebarButtons.ScrollBarThickness = 4
sidebarButtons.ScrollBarImageColor3 = Color3.fromRGB(170, 170, 170)
sidebarButtons.Parent = sidebar

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 8)
sidebarLayout.FillDirection = Enum.FillDirection.Vertical
sidebarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
sidebarLayout.VerticalAlignment = Enum.VerticalAlignment.Top
sidebarLayout.Parent = sidebarButtons

sidebarLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	sidebarButtons.CanvasSize = UDim2.fromOffset(0, sidebarLayout.AbsoluteContentSize.Y + 4)
end)

local detailArea = Instance.new("Frame")
detailArea.Name = "content_area"
detailArea.Position = UDim2.fromOffset(190, 78)
detailArea.Size = UDim2.new(1, -200, 1, -88)
detailArea.BackgroundColor3 = Color3.fromRGB(46, 46, 46)
detailArea.BackgroundTransparency = 0.15
detailArea.BorderSizePixel = 0
detailArea.Parent = panel

local detailCorner = Instance.new("UICorner")
detailCorner.CornerRadius = UDim.new(0, 8)
detailCorner.Parent = detailArea

local detailStroke = Instance.new("UIStroke")
detailStroke.Thickness = 1
detailStroke.Color = Color3.fromRGB(110, 110, 110)
detailStroke.Transparency = 0
detailStroke.Parent = detailArea

local detailTitle = Instance.new("TextLabel")
detailTitle.Name = "detail_title"
detailTitle.BackgroundTransparency = 1
detailTitle.Position = UDim2.fromOffset(16, 12)
detailTitle.Size = UDim2.new(1, -32, 0, 34)
detailTitle.Font = Enum.Font.GothamBold
detailTitle.Text = "settings"
detailTitle.TextColor3 = Color3.fromRGB(235, 235, 235)
detailTitle.TextSize = 28
detailTitle.TextXAlignment = Enum.TextXAlignment.Left
detailTitle.Parent = detailArea

local detailDescription = Instance.new("TextLabel")
detailDescription.Name = "detail_description"
detailDescription.BackgroundTransparency = 1
detailDescription.Position = UDim2.fromOffset(16, 48)
detailDescription.Size = UDim2.new(1, -32, 0, 36)
detailDescription.Font = Enum.Font.Gotham
detailDescription.TextSize = 15
detailDescription.TextColor3 = Color3.fromRGB(205, 205, 205)
detailDescription.TextWrapped = true
detailDescription.TextXAlignment = Enum.TextXAlignment.Left
detailDescription.TextYAlignment = Enum.TextYAlignment.Top
detailDescription.Text = ""
detailDescription.Parent = detailArea

local controlsScroll = Instance.new("ScrollingFrame")
controlsScroll.Name = "controls_scroll"
controlsScroll.Position = UDim2.fromOffset(12, 90)
controlsScroll.Size = UDim2.new(1, -24, 1, -102)
controlsScroll.BackgroundTransparency = 1
controlsScroll.BorderSizePixel = 0
controlsScroll.CanvasSize = UDim2.fromOffset(0, 0)
controlsScroll.ScrollBarThickness = 5
controlsScroll.ScrollBarImageColor3 = Color3.fromRGB(165, 165, 165)
controlsScroll.Parent = detailArea

local controlsLayout = Instance.new("UIListLayout")
controlsLayout.Padding = UDim.new(0, 8)
controlsLayout.FillDirection = Enum.FillDirection.Vertical
controlsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
controlsLayout.VerticalAlignment = Enum.VerticalAlignment.Top
controlsLayout.Parent = controlsScroll

controlsLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	controlsScroll.CanvasSize = UDim2.fromOffset(0, controlsLayout.AbsoluteContentSize.Y + 4)
end)

local optionButtons = {}
local selectedOptionId = nil
local rerenderSavesRows
local rerenderSelectedOption

local function clearControls()
	for _, child in ipairs(controlsScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function formatSlotUpdatedAt(updatedAt)
	if typeof(updatedAt) ~= "number" or updatedAt <= 0 then
		return "never"
	end
	local utcNow = os.time()
	local delta = math.max(0, utcNow - updatedAt)
	if delta < 60 then
		return ("%ds ago"):format(delta)
	end
	if delta < 3600 then
		return ("%dm ago"):format(math.floor(delta / 60))
	end
	if delta < 86400 then
		return ("%dh ago"):format(math.floor(delta / 3600))
	end
	return ("%dd ago"):format(math.floor(delta / 86400))
end

local function createRow(height)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	row.BackgroundTransparency = 0.2
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -2, 0, height)
	row.Parent = controlsScroll

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = row

	return row
end

local function createFlatButton(parent, text, size, position, bgColor)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = bgColor
	button.BackgroundTransparency = 0
	button.BorderSizePixel = 0
	button.Size = size
	button.Position = position
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.Text = text
	button.TextColor3 = Color3.fromRGB(235, 235, 235)
	button.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = button

	return button
end

local function buildNumberControl(control)
	local row = createRow(46)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(12, 10)
	label.Size = UDim2.new(0, 220, 0, 26)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(235, 235, 235)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = control.label
	label.Parent = row

	local minus = createFlatButton(row, "-", UDim2.fromOffset(34, 30), UDim2.new(1, -160, 0, 8), Color3.fromRGB(92, 60, 60))
	local plus = createFlatButton(row, "+", UDim2.fromOffset(34, 30), UDim2.new(1, -40, 0, 8), Color3.fromRGB(60, 92, 60))

	local valueBox = Instance.new("TextBox")
	valueBox.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	valueBox.BackgroundTransparency = 0
	valueBox.BorderSizePixel = 0
	valueBox.Position = UDim2.new(1, -120, 0, 8)
	valueBox.Size = UDim2.fromOffset(76, 30)
	valueBox.Font = Enum.Font.GothamBold
	valueBox.TextSize = 16
	valueBox.TextColor3 = Color3.fromRGB(220, 220, 220)
	valueBox.PlaceholderText = "0"
	valueBox.ClearTextOnFocus = true
	valueBox.TextXAlignment = Enum.TextXAlignment.Center
	valueBox.Parent = row

	local valueBoxCorner = Instance.new("UICorner")
	valueBoxCorner.CornerRadius = UDim.new(0, 6)
	valueBoxCorner.Parent = valueBox

	local function updateValueLabel()
		local current = getPathValue(settingsValues, control.path)
		local suffix = control.unit or ""
		if suffix ~= "" then
			valueBox.Text = ("%d%s"):format(current, suffix)
		else
			valueBox.Text = tostring(current)
		end
	end

	local function parseTypedValue(text)
		local numeric = tonumber(string.match(text or "", "-?%d+"))
		if not numeric then
			return nil
		end
		return clampNumber(numeric, control.min, control.max, control.min)
	end

	local function applyTypedValue()
		local parsed = parseTypedValue(valueBox.Text)
		if parsed == nil then
			updateValueLabel()
			return
		end

		setPathValue(settingsValues, control.path, parsed)
		updateValueLabel()
		applySettingsToRuntime()
		requestAutosave(false)
		if control.rerenderOnChange and rerenderSelectedOption then
			task.defer(rerenderSelectedOption)
		end
	end

	valueBox.Focused:Connect(function()
		local current = getPathValue(settingsValues, control.path)
		if typeof(current) == "number" then
			valueBox.PlaceholderText = tostring(current)
		else
			valueBox.PlaceholderText = "0"
		end
		valueBox.Text = ""
	end)

	minus.Activated:Connect(function()
		local current = getPathValue(settingsValues, control.path) or control.min
		local nextValue = clampNumber(current - control.step, control.min, control.max, control.min)
		setPathValue(settingsValues, control.path, nextValue)
		updateValueLabel()
		applySettingsToRuntime()
		requestAutosave(false)
		if control.rerenderOnChange and rerenderSelectedOption then
			task.defer(rerenderSelectedOption)
		end
	end)

	plus.Activated:Connect(function()
		local current = getPathValue(settingsValues, control.path) or control.min
		local nextValue = clampNumber(current + control.step, control.min, control.max, control.min)
		setPathValue(settingsValues, control.path, nextValue)
		updateValueLabel()
		applySettingsToRuntime()
		requestAutosave(false)
		if control.rerenderOnChange and rerenderSelectedOption then
			task.defer(rerenderSelectedOption)
		end
	end)

	valueBox.FocusLost:Connect(function(enterPressed)
		applyTypedValue()
		if enterPressed then
			valueBox:ReleaseFocus()
		end
	end)

	updateValueLabel()
end

local function buildToggleControl(control)
	local row = createRow(46)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(12, 10)
	label.Size = UDim2.new(0, 230, 0, 26)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(235, 235, 235)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = control.label
	label.Parent = row

	local toggle = createFlatButton(row, "", UDim2.fromOffset(92, 30), UDim2.new(1, -102, 0, 8), Color3.fromRGB(75, 75, 75))

	local function updateToggleVisual()
		local enabled = getPathValue(settingsValues, control.path) == true
		toggle.Text = enabled and "on" or "off"
		toggle.BackgroundColor3 = enabled and Color3.fromRGB(64, 110, 72) or Color3.fromRGB(92, 60, 60)
	end

	toggle.Activated:Connect(function()
		local enabled = getPathValue(settingsValues, control.path) == true
		setPathValue(settingsValues, control.path, not enabled)
		updateToggleVisual()
		applySettingsToRuntime()
		requestAutosave(false)
		if control.rerenderOnChange and rerenderSelectedOption then
			task.defer(rerenderSelectedOption)
		end
	end)

	updateToggleVisual()
end

local function buildChoiceControl(control)
	local row = createRow(46)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(12, 10)
	label.Size = UDim2.new(0, 230, 0, 26)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(235, 235, 235)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = control.label
	label.Parent = row

	local choices = type(control.choices) == "table" and control.choices or {}
	if #choices < 1 then
		return
	end

	local choiceButton = createFlatButton(row, "", UDim2.fromOffset(150, 30), UDim2.new(1, -160, 0, 8), Color3.fromRGB(60, 78, 105))

	local function getChoiceIndex(currentValue)
		for i, choice in ipairs(choices) do
			if tostring(choice) == tostring(currentValue) then
				return i
			end
		end
		return 1
	end

	local function updateChoiceVisual()
		local current = getPathValue(settingsValues, control.path)
		local index = getChoiceIndex(current)
		local choice = choices[index]
		choiceButton.Text = tostring(choice)
	end

	choiceButton.Activated:Connect(function()
		local current = getPathValue(settingsValues, control.path)
		local index = getChoiceIndex(current)
		local nextIndex = index + 1
		if nextIndex > #choices then
			nextIndex = 1
		end
		local nextChoice = choices[nextIndex]
		setPathValue(settingsValues, control.path, nextChoice)
		if #control.path == 2 and control.path[1] == "player" and control.path[2] == "ragdollPreset" then
			applyRagdollPresetToSettings(settingsValues, nextChoice)
		end
		updateChoiceVisual()
		applySettingsToRuntime()
		requestAutosave(false)
		if control.rerenderOnChange and rerenderSelectedOption then
			task.defer(rerenderSelectedOption)
		end
	end)

	updateChoiceVisual()
end

local function createResetCurrentSettingsRow()
	local row = createRow(50)

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(10, 7)
	titleLabel.Size = UDim2.new(0, 300, 0, 18)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 15
	titleLabel.TextColor3 = Color3.fromRGB(236, 236, 236)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Text = "current settings"
	titleLabel.Parent = row

	local subtitleLabel = Instance.new("TextLabel")
	subtitleLabel.BackgroundTransparency = 1
	subtitleLabel.Position = UDim2.fromOffset(10, 24)
	subtitleLabel.Size = UDim2.new(0, 300, 0, 18)
	subtitleLabel.Font = Enum.Font.Gotham
	subtitleLabel.TextSize = 13
	subtitleLabel.TextColor3 = Color3.fromRGB(185, 185, 185)
	subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	subtitleLabel.Text = "restore to default values"
	subtitleLabel.Parent = row

	local resetButton = createFlatButton(row, "reset", UDim2.fromOffset(84, 30), UDim2.new(1, -94, 0, 10), Color3.fromRGB(92, 60, 60))
	resetButton.Activated:Connect(function()
		local result = invokeSettings("reset_current", nil)
		if type(result) == "table" and result.ok == true then
			settingsValues = sanitizeSettings(result.current)
			settingsSlots = sanitizeSlots(result.slots)
			applySettingsToRuntime()
			requestAutosave(true)
			if selectedOptionId == "saves" and rerenderSavesRows then
				rerenderSavesRows()
			end
		end
	end)
end

local function createSaveSlotRow(slotIndex)
	local row = createRow(58)

	local slotKey = tostring(slotIndex)
	local slotData = settingsSlots[slotKey]
	local slotName = slotData and slotData.name or ("slot %d (empty)"):format(slotIndex)
	local slotTime = slotData and formatSlotUpdatedAt(slotData.updatedAt) or "never"

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.fromOffset(10, 6)
	titleLabel.Size = UDim2.new(0, 300, 0, 22)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 15
	titleLabel.TextColor3 = Color3.fromRGB(236, 236, 236)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Text = slotName
	titleLabel.Parent = row

	local timeLabel = Instance.new("TextLabel")
	timeLabel.BackgroundTransparency = 1
	timeLabel.Position = UDim2.fromOffset(10, 30)
	timeLabel.Size = UDim2.new(0, 300, 0, 20)
	timeLabel.Font = Enum.Font.Gotham
	timeLabel.TextSize = 13
	timeLabel.TextColor3 = Color3.fromRGB(185, 185, 185)
	timeLabel.TextXAlignment = Enum.TextXAlignment.Left
	timeLabel.Text = ("updated: %s"):format(slotTime)
	timeLabel.Parent = row

	local saveButton = createFlatButton(row, "save", UDim2.fromOffset(64, 28), UDim2.new(1, -212, 0, 15), Color3.fromRGB(60, 92, 60))
	local loadButton = createFlatButton(row, "load", UDim2.fromOffset(64, 28), UDim2.new(1, -140, 0, 15), Color3.fromRGB(60, 78, 105))
	local deleteButton = createFlatButton(row, "delete", UDim2.fromOffset(64, 28), UDim2.new(1, -68, 0, 15), Color3.fromRGB(92, 60, 60))

	saveButton.Activated:Connect(function()
		local result = invokeSettings("save_slot", {
			slot = slotIndex,
			name = ("slot %d"):format(slotIndex),
			settings = settingsValues,
		})
		if type(result) == "table" and result.ok == true then
			settingsSlots = sanitizeSlots(result.slots)
			settingsValues = sanitizeSettings(result.current)
			requestAutosave(true)
			if selectedOptionId == "saves" and rerenderSavesRows then
				rerenderSavesRows()
			end
		end
	end)

	loadButton.Activated:Connect(function()
		local result = invokeSettings("load_slot", {
			slot = slotIndex,
		})
		if type(result) == "table" and result.ok == true then
			settingsValues = sanitizeSettings(result.settings)
			settingsSlots = sanitizeSlots(result.slots)
			applySettingsToRuntime()
			requestAutosave(false)
			if selectedOptionId == "saves" and rerenderSavesRows then
				rerenderSavesRows()
			end
		end
	end)

	deleteButton.Activated:Connect(function()
		local result = invokeSettings("delete_slot", {
			slot = slotIndex,
		})
		if type(result) == "table" and result.ok == true then
			settingsSlots = sanitizeSlots(result.slots)
			requestAutosave(true)
			if selectedOptionId == "saves" and rerenderSavesRows then
				rerenderSavesRows()
			end
		end
	end)
end

rerenderSavesRows = function()
	for _, child in ipairs(controlsScroll:GetChildren()) do
		if child:IsA("UIListLayout") then
			continue
		end
		child:Destroy()
	end

	createResetCurrentSettingsRow()
	for index = 1, maxSaveSlots do
		createSaveSlotRow(index)
	end
end

local function styleOptionButton(button, selected)
	if selected then
		button.BackgroundColor3 = Color3.fromRGB(90, 120, 170)
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		button.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
		button.TextColor3 = Color3.fromRGB(230, 230, 230)
	end
end

local function shouldRenderControl(control)
	if type(control) ~= "table" then
		return false
	end

	local showIf = control.showIf
	if type(showIf) ~= "table" then
		return true
	end

	local path = showIf.path
	if type(path) ~= "table" or #path < 1 then
		return true
	end

	local current = getPathValue(settingsValues, path)
	if showIf.equals ~= nil then
		return tostring(current) == tostring(showIf.equals)
	end
	if showIf.notEquals ~= nil then
		return tostring(current) ~= tostring(showIf.notEquals)
	end
	return true
end

local function renderOptionDetails(option)
	clearControls()

	detailTitle.Text = option.label
	detailDescription.Text = option.description

	if option.id == "saves" then
		rerenderSavesRows()
		return
	end

	for _, control in ipairs(option.controls) do
		if not shouldRenderControl(control) then
			continue
		end
		if control.type == "number" then
			buildNumberControl(control)
		elseif control.type == "toggle" then
			buildToggleControl(control)
		elseif control.type == "choice" then
			buildChoiceControl(control)
		end
	end
end

local function selectOption(optionId)
	selectedOptionId = optionId

	for id, button in pairs(optionButtons) do
		styleOptionButton(button, id == optionId)
	end

	for _, option in ipairs(SETTINGS_OPTIONS) do
		if option.id == optionId then
			renderOptionDetails(option)
			return
		end
	end
end

rerenderSelectedOption = function()
	if not selectedOptionId then
		return
	end
	selectOption(selectedOptionId)
end

for _, option in ipairs(SETTINGS_OPTIONS) do
	local button = Instance.new("TextButton")
	button.Name = ("option_%s"):format(option.id)
	button.Size = UDim2.new(1, 0, 0, 38)
	button.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
	button.BackgroundTransparency = 0
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 20
	button.Text = option.label
	button.TextColor3 = Color3.fromRGB(230, 230, 230)
	button.Parent = sidebarButtons

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 7)
	buttonCorner.Parent = button

	optionButtons[option.id] = button
	button.Activated:Connect(function()
		selectOption(option.id)
	end)
end

selectOption(SETTINGS_OPTIONS[1].id)

return panel
end

local panel = createSettingsPanel()

local function setupTeleportAndTopbarUi()
local teleportPanel = Instance.new("Frame")
teleportPanel.Name = "teleport_panel"
teleportPanel.AnchorPoint = Vector2.new(0.5, 0.5)
teleportPanel.Position = UDim2.fromScale(0.5, 0.5)
teleportPanel.Size = UDim2.fromOffset(540, 580)
teleportPanel.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
teleportPanel.BackgroundTransparency = 0.2
teleportPanel.BorderSizePixel = 0
teleportPanel.Visible = false
teleportPanel.Parent = settingsGui

local teleportPanelCorner = Instance.new("UICorner")
teleportPanelCorner.CornerRadius = UDim.new(0, 8)
teleportPanelCorner.Parent = teleportPanel

local teleportPanelStroke = Instance.new("UIStroke")
teleportPanelStroke.Thickness = 1
teleportPanelStroke.Color = Color3.fromRGB(80, 80, 80)
teleportPanelStroke.Transparency = 0
teleportPanelStroke.Parent = teleportPanel

local teleportHeader = Instance.new("Frame")
teleportHeader.Name = "header"
teleportHeader.Position = UDim2.fromOffset(10, 10)
teleportHeader.Size = UDim2.new(1, -20, 0, 88)
teleportHeader.BackgroundColor3 = Color3.fromRGB(46, 46, 46)
teleportHeader.BackgroundTransparency = 0.15
teleportHeader.BorderSizePixel = 0
teleportHeader.Parent = teleportPanel

local teleportHeaderCorner = Instance.new("UICorner")
teleportHeaderCorner.CornerRadius = UDim.new(0, 8)
teleportHeaderCorner.Parent = teleportHeader

local teleportHeaderStroke = Instance.new("UIStroke")
teleportHeaderStroke.Thickness = 1
teleportHeaderStroke.Color = Color3.fromRGB(110, 110, 110)
teleportHeaderStroke.Transparency = 0
teleportHeaderStroke.Parent = teleportHeader

local teleportTitle = Instance.new("TextLabel")
teleportTitle.Name = "title"
teleportTitle.BackgroundTransparency = 1
teleportTitle.Position = UDim2.fromOffset(14, 6)
teleportTitle.Size = UDim2.fromOffset(320, 52)
teleportTitle.Font = Enum.Font.GothamBold
teleportTitle.TextSize = 44
teleportTitle.TextColor3 = Color3.fromRGB(230, 230, 230)
teleportTitle.TextXAlignment = Enum.TextXAlignment.Left
teleportTitle.Text = "teleport"
teleportTitle.Parent = teleportHeader

local teleportSubtitle = Instance.new("TextLabel")
teleportSubtitle.Name = "subtitle"
teleportSubtitle.BackgroundTransparency = 1
teleportSubtitle.Position = UDim2.fromOffset(14, 54)
teleportSubtitle.Size = UDim2.new(1, -120, 0, 20)
teleportSubtitle.Font = Enum.Font.Gotham
teleportSubtitle.TextSize = 14
teleportSubtitle.TextColor3 = Color3.fromRGB(170, 170, 170)
teleportSubtitle.TextXAlignment = Enum.TextXAlignment.Left
teleportSubtitle.Text = ""
teleportSubtitle.Parent = teleportHeader

local teleportCountLabel = Instance.new("TextLabel")
teleportCountLabel.Name = "count"
teleportCountLabel.AnchorPoint = Vector2.new(1, 1)
teleportCountLabel.Position = UDim2.new(1, -12, 1, -8)
teleportCountLabel.Size = UDim2.fromOffset(140, 20)
teleportCountLabel.BackgroundTransparency = 1
teleportCountLabel.Font = Enum.Font.GothamSemibold
teleportCountLabel.TextSize = 13
teleportCountLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
teleportCountLabel.TextXAlignment = Enum.TextXAlignment.Right
teleportCountLabel.Text = "0 places"
teleportCountLabel.Parent = teleportHeader

local teleportCloseButton = Instance.new("TextButton")
teleportCloseButton.Name = "close"
teleportCloseButton.AnchorPoint = Vector2.new(1, 0)
teleportCloseButton.Position = UDim2.new(1, -10, 0, 10)
teleportCloseButton.Size = UDim2.fromOffset(84, 28)
teleportCloseButton.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
teleportCloseButton.BackgroundTransparency = 0
teleportCloseButton.BorderSizePixel = 0
teleportCloseButton.Text = "close"
teleportCloseButton.TextColor3 = Color3.fromRGB(230, 230, 230)
teleportCloseButton.Font = Enum.Font.GothamBold
teleportCloseButton.TextSize = 14
teleportCloseButton.Parent = teleportHeader

local teleportCloseCorner = Instance.new("UICorner")
teleportCloseCorner.CornerRadius = UDim.new(0, 8)
teleportCloseCorner.Parent = teleportCloseButton

local teleportList = Instance.new("ScrollingFrame")
teleportList.Name = "list"
teleportList.Position = UDim2.fromOffset(10, 108)
teleportList.Size = UDim2.new(1, -20, 1, -118)
teleportList.BackgroundColor3 = Color3.fromRGB(46, 46, 46)
teleportList.BackgroundTransparency = 0.15
teleportList.BorderSizePixel = 0
teleportList.CanvasSize = UDim2.fromOffset(0, 0)
teleportList.ScrollBarThickness = 6
teleportList.ScrollBarImageColor3 = Color3.fromRGB(165, 165, 165)
teleportList.Parent = teleportPanel

local teleportListCorner = Instance.new("UICorner")
teleportListCorner.CornerRadius = UDim.new(0, 8)
teleportListCorner.Parent = teleportList

local teleportListStroke = Instance.new("UIStroke")
teleportListStroke.Thickness = 1
teleportListStroke.Color = Color3.fromRGB(110, 110, 110)
teleportListStroke.Transparency = 0
teleportListStroke.Parent = teleportList

local teleportListPadding = Instance.new("UIPadding")
teleportListPadding.PaddingTop = UDim.new(0, 10)
teleportListPadding.PaddingBottom = UDim.new(0, 10)
teleportListPadding.PaddingLeft = UDim.new(0, 10)
teleportListPadding.PaddingRight = UDim.new(0, 10)
teleportListPadding.Parent = teleportList

local teleportListLayout = Instance.new("UIListLayout")
teleportListLayout.Padding = UDim.new(0, 8)
teleportListLayout.FillDirection = Enum.FillDirection.Vertical
teleportListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
teleportListLayout.VerticalAlignment = Enum.VerticalAlignment.Top
teleportListLayout.Parent = teleportList

teleportListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	teleportList.CanvasSize = UDim2.fromOffset(0, teleportListLayout.AbsoluteContentSize.Y + 20)
end)

local function findSpawnLocationPart(container)
	if not container then
		return nil
	end

	if container:IsA("BasePart") and string.lower(container.Name) == "spawnlocation" then
		return container
	end

	for _, descendant in ipairs(container:GetDescendants()) do
		if descendant:IsA("BasePart") and string.lower(descendant.Name) == "spawnlocation" then
			return descendant
		end
	end

	return nil
end

local TELEPORT_ROOT_CANDIDATES = { "mapas", "Mapas", "MAPAS" }

local function getTeleportPlacesRoot()
	for _, name in ipairs(TELEPORT_ROOT_CANDIDATES) do
		local candidate = Workspace:FindFirstChild(name)
		if candidate and (candidate:IsA("Folder") or candidate:IsA("Model")) then
			return candidate
		end
	end
	return Workspace
end

local function collectTeleportPlaces()
	local places = {}
	local root = getTeleportPlacesRoot()
	for _, child in ipairs(root:GetChildren()) do
		if child ~= localPlayer.Character then
			local spawnPart = findSpawnLocationPart(child)
			if spawnPart then
				table.insert(places, {
					name = child.Name,
				})
			end
		end
	end

	table.sort(places, function(a, b)
		return string.lower(a.name) < string.lower(b.name)
	end)
	return places
end

local function clearTeleportRows()
	for _, child in ipairs(teleportList:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local settingsIcon = nil
local teleportIcon = nil
local boundToggleItem = nil
local boundTeleportToggleItem = nil

closeSettingsPanel = function()
	if boundToggleItem and settingsIcon then
		if not tryCall(settingsIcon, "deselect") then
			panel.Visible = false
		end
	else
		panel.Visible = false
	end
end

local function closeTeleportPanel()
	if boundTeleportToggleItem and teleportIcon then
		if not tryCall(teleportIcon, "deselect") then
			teleportPanel.Visible = false
		end
	else
		teleportPanel.Visible = false
	end
end

local function requestTeleport(placeName)
	if type(placeName) ~= "string" or placeName == "" then
		return
	end

	if not teleportRemote then
		teleportRemote = resolveTeleportRemote()
	end
	if not teleportRemote then
		return
	end

	teleportRemote:FireServer({
		placeName = placeName,
	})
end

local function rerenderTeleportRows()
	clearTeleportRows()

	local places = collectTeleportPlaces()
	teleportCountLabel.Text = ("%d places"):format(#places)

	if #places < 1 then
		local emptyLabel = Instance.new("TextLabel")
		emptyLabel.BackgroundTransparency = 1
		emptyLabel.Size = UDim2.new(1, 0, 0, 32)
		emptyLabel.Font = Enum.Font.Gotham
		emptyLabel.TextSize = 15
		emptyLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
		emptyLabel.Text = "no places found"
		emptyLabel.Parent = teleportList
		return
	end

	for _, place in ipairs(places) do
		local rowDefaultColor = Color3.fromRGB(70, 70, 70)
		local rowHoverColor = Color3.fromRGB(86, 86, 86)
		local rowPressedColor = Color3.fromRGB(58, 58, 58)

		local row = Instance.new("TextButton")
		row.Name = "place_" .. place.name
		row.BackgroundColor3 = rowDefaultColor
		row.BackgroundTransparency = 0
		row.BorderSizePixel = 0
		row.Size = UDim2.new(1, -12, 0, 44)
		row.Font = Enum.Font.GothamBold
		row.TextSize = 17
		row.TextColor3 = Color3.fromRGB(235, 235, 235)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = "   " .. place.name
		row.Parent = teleportList

		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 7)
		rowCorner.Parent = row

		local rowStroke = Instance.new("UIStroke")
		rowStroke.Thickness = 1
		rowStroke.Color = Color3.fromRGB(110, 110, 110)
		rowStroke.Transparency = 0
		rowStroke.Parent = row

		local arrow = Instance.new("TextLabel")
		arrow.BackgroundTransparency = 1
		arrow.AnchorPoint = Vector2.new(1, 0.5)
		arrow.Position = UDim2.new(1, -14, 0.5, 0)
		arrow.Size = UDim2.fromOffset(16, 16)
		arrow.Font = Enum.Font.GothamBold
		arrow.TextSize = 19
		arrow.TextColor3 = Color3.fromRGB(210, 210, 210)
		arrow.Text = ">"
		arrow.Parent = row

		row.MouseEnter:Connect(function()
			row.BackgroundColor3 = rowHoverColor
		end)

		row.MouseLeave:Connect(function()
			row.BackgroundColor3 = rowDefaultColor
		end)

		row.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				row.BackgroundColor3 = rowPressedColor
			end
		end)

		row.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				row.BackgroundColor3 = rowHoverColor
			end
		end)

		row.Activated:Connect(function()
			requestTeleport(place.name)
			closeTeleportPanel()
		end)
	end
end

Workspace.ChildAdded:Connect(function()
	task.defer(rerenderTeleportRows)
end)

Workspace.ChildRemoved:Connect(function()
	task.defer(rerenderTeleportRows)
end)

teleportPanel:GetPropertyChangedSignal("Visible"):Connect(function()
	if teleportPanel.Visible then
		rerenderTeleportRows()
		if panel.Visible then
			closeSettingsPanel()
		end
	end
end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible and teleportPanel.Visible then
		closeTeleportPanel()
	end
end)

local moduleScript = resolveTopbarModule()
if not moduleScript then
	warn("settings button: no se encontro topbarplus module (Icon)")
	return
end

local ok, Icon = pcall(require, moduleScript)
if not ok then
	warn(("settings button: fallo require de %s"):format(moduleScript:GetFullName()))
	return
end
if type(Icon) ~= "table" or type(Icon.new) ~= "function" then
	warn("settings button: modulo icon invalido")
	return
end

settingsIcon = Icon.new()
tryCall(settingsIcon, "setName", SETTINGS_ICON_NAME)
tryCall(settingsIcon, "setLabel", "")
tryCall(settingsIcon, "setCaption", SETTINGS_CAPTION_TEXT)
tryCall(settingsIcon, "setImage", SETTINGS_ICON_IMAGE_ID)
tryCall(settingsIcon, "setOrder", 30)
tryCall(settingsIcon, "setImageScale", SETTINGS_ICON_API_SCALE)

teleportIcon = Icon.new()
tryCall(teleportIcon, "setName", TELEPORT_ICON_NAME)
tryCall(teleportIcon, "setLabel", "")
tryCall(teleportIcon, "setCaption", TELEPORT_CAPTION_TEXT)
tryCall(teleportIcon, "setImage", TELEPORT_ICON_IMAGE_ID)
tryCall(teleportIcon, "setOrder", 31)
tryCall(teleportIcon, "setImageScale", SETTINGS_ICON_API_SCALE)

local settingsIconNumericId = tonumber(string.match(SETTINGS_ICON_IMAGE_ID, "%d+")) or 0

local function isSettingsImage(imageValue)
	if type(imageValue) ~= "string" then
		return false
	end
	if settingsIconNumericId <= 0 then
		return false
	end
	return string.find(imageValue, tostring(settingsIconNumericId), 1, true) ~= nil
end

local function patchIfSettingsImage(imageObject)
	if not (imageObject:IsA("ImageLabel") or imageObject:IsA("ImageButton")) then
		return
	end
	if not isSettingsImage(imageObject.Image) then
		return
	end
	imageObject.AnchorPoint = Vector2.new(0.5, 0.5)
	imageObject.Position = UDim2.fromScale(0.5, 0.5)
	imageObject.Size = UDim2.fromScale(SETTINGS_ICON_RENDER_SCALE, SETTINGS_ICON_RENDER_SCALE)
end

for _, root in ipairs({ CoreGui, playerGui }) do
	if root and root.Parent then
		for _, descendant in ipairs(root:GetDescendants()) do
			if descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
				patchIfSettingsImage(descendant)
			end
		end
		root.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
				patchIfSettingsImage(descendant)
			end
		end)
	end
end

boundToggleItem = tryCall(settingsIcon, "bindToggleItem", panel)

if not boundToggleItem then
	local function togglePanel()
		panel.Visible = not panel.Visible
	end

	local selectedSignal = settingsIcon.Selected
	if type(selectedSignal) == "table" and type(selectedSignal.Connect) == "function" then
		selectedSignal:Connect(togglePanel)
	else
		local bindSelected = getCallableMethod(settingsIcon, "selected")
		if bindSelected then
			pcall(bindSelected, settingsIcon, togglePanel)
		else
			warn("settings button: no se pudo bindear click de icon")
		end
	end
end

boundTeleportToggleItem = tryCall(teleportIcon, "bindToggleItem", teleportPanel)

if not boundTeleportToggleItem then
	local function toggleTeleportPanel()
		teleportPanel.Visible = not teleportPanel.Visible
	end

	local selectedSignal = teleportIcon.Selected
	if type(selectedSignal) == "table" and type(selectedSignal.Connect) == "function" then
		selectedSignal:Connect(toggleTeleportPanel)
	else
		local bindSelected = getCallableMethod(teleportIcon, "selected")
		if bindSelected then
			pcall(bindSelected, teleportIcon, toggleTeleportPanel)
		else
			warn("teleport button: no se pudo bindear click de icon")
		end
	end
end

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then
		requestAutosave(true)
	end
end)

teleportCloseButton.Activated:Connect(function()
	closeTeleportPanel()
end)

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	if SPRINT_KEY_CODES[input.KeyCode] then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		isSprintKeyDown = true
		updateSprintKeyVisual()
		setSprintHeld(true)
		return
	end

	if input.KeyCode == STIFFEN_KEY_CODE then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		isFKeyDown = true
		updateStiffenKeyVisual()
		if ragdollEnabled then
			setStiffenHeld(true)
		end
		return
	end

	if input.KeyCode == Enum.KeyCode.R then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		isRKeyDown = true
		updateKeycapPressedVisual()
		toggleRagdoll()
		return
	end

	if input.KeyCode == TIME_CONTROL_KEY_CODE then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if isQKeyDown then
			return
		end

		isQKeyDown = true
		updateTimeControlKeyVisual()

		timeControlHoldToken += 1
		local holdToken = timeControlHoldToken
		task.delay(TIME_CONTROL_HOLD_THRESHOLD, function()
			if holdToken ~= timeControlHoldToken then
				return
			end
			if not isQKeyDown then
				return
			end
			setTimeControlSlowHold(true)
		end)
		return
	end

	if input.KeyCode == Enum.KeyCode.G then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if pushKeycapState.keyDown then
			return
		end

		pushKeycapState.keyDown = true
		updatePushKeyVisual()
		if not ragdollRemote then
			ragdollRemote = resolveRagdollRemote()
		end
		if ragdollRemote then
			ragdollRemote:FireServer({
				action = "push_attack",
			})
		end
		return
	end

	if input.KeyCode ~= Enum.KeyCode.Tab then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end

	if boundToggleItem then
		if panel.Visible then
			if not tryCall(settingsIcon, "deselect") then
				panel.Visible = false
			end
		else
			if not tryCall(settingsIcon, "select") then
				panel.Visible = true
			end
		end
	else
		panel.Visible = not panel.Visible
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if SPRINT_KEY_CODES[input.KeyCode] then
		isSprintKeyDown = false
		updateSprintKeyVisual()
		setSprintHeld(false)
		return
	end
	if input.KeyCode == STIFFEN_KEY_CODE then
		isFKeyDown = false
		updateStiffenKeyVisual()
		setStiffenHeld(false)
		return
	end
	if input.KeyCode == TIME_CONTROL_KEY_CODE then
		local wasDown = isQKeyDown
		isQKeyDown = false
		updateTimeControlKeyVisual()
		timeControlHoldToken += 1

		if timeControlSlowHeld then
			setTimeControlSlowHold(false)
		elseif wasDown then
			toggleTimeControlFreeze()
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		pushKeycapState.keyDown = false
		updatePushKeyVisual()
		return
	end
	if input.KeyCode ~= Enum.KeyCode.R then
		return
	end

	isRKeyDown = false
	updateKeycapPressedVisual()
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseWheel then
		return
	end
	if firstPersonForwardLockActive ~= true then
		return
	end

	firstPersonForwardUnlockUntil = os.clock() + 0.38
	firstPersonForwardLockActive = false
	local camera = Workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
end)

localPlayer.CharacterAdded:Connect(function()
	ragdollEnabled = false
	stiffenHeld = false
	sprintHeld = false
	timeControlFrozen = false
	timeControlSlowHeld = false
	isFKeyDown = false
	isSprintKeyDown = false
	isQKeyDown = false
	pushKeycapState.keyDown = false
	isStiffenPointerDown = false
	isSprintPointerDown = false
	isTimeControlPointerDown = false
	pushKeycapState.pointerDown = false
	updateStiffenKeyVisual()
	updateSprintKeyVisual()
	updateTimeControlKeyVisual()
	updatePushKeyVisual()
	task.defer(function()
		sendRagdollState(false)
		sendTimeControlState("set_slow_hold", false)
		sendTimeControlState("set_freeze", false)
		ensureCameraForRagdollState()
	end)
	task.defer(applySettingsToRuntime)
	task.defer(ensureCameraForRagdollState)
	task.delay(0.2, function()
		local character = localPlayer.Character
		if character and character.Parent then
			applyXRayOverlay(character, settingsValues.player.xray == true)
		end
	end)
end)

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	task.defer(ensureCameraForRagdollState)
end)

if localPlayer.Character then
	ragdollEnabled = false
	stiffenHeld = false
	sprintHeld = false
	timeControlFrozen = false
	timeControlSlowHeld = false
	isSprintKeyDown = false
	isSprintPointerDown = false
	isQKeyDown = false
	isTimeControlPointerDown = false
	pushKeycapState.keyDown = false
	pushKeycapState.pointerDown = false
	updateSprintKeyVisual()
	updateTimeControlKeyVisual()
	updatePushKeyVisual()
	task.defer(function()
		sendRagdollState(false)
		sendTimeControlState("set_slow_hold", false)
		sendTimeControlState("set_freeze", false)
		ensureCameraForRagdollState()
	end)
	task.defer(function()
		local character = localPlayer.Character
		if character and character.Parent then
			applyXRayOverlay(character, settingsValues.player.xray == true)
		end
	end)
end

end

setupTeleportAndTopbarUi()
