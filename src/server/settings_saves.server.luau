local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SETTINGS_REMOTE_FOLDER_NAME = "SettingsRemotes"
local SETTINGS_REMOTE_FUNCTION_NAME = "SettingsSaves"
local SETTINGS_DATASTORE_NAME = "untitled_ragdoll_settings_v1"
local MAX_SAVE_SLOTS = 6
local DATA_VERSION = 1
local PERIODIC_FLUSH_SECONDS = 30

local DEFAULT_SETTINGS = {
	blood = {
		enabled = true,
		amount = 50,
	},
	player = {
		selfCollisions = false,
		moveWhileRagdolled = false,
		ragdollPreset = "realistic",
		xray = false,
		stiff = 55,
	},
	physics = {
		stiffness = 110,
		damping = 25,
		characterSpeed = 16,
		gravity = 196,
		wind = 30,
		timeControlSlowPercent = 35,
	},
	camera = {
		fov = 70,
		effects = 50,
	},
	audio = {
		master = 100,
		effects = 100,
	},
	ui = {
		speedometerEnabled = true,
		speedometerUnit = "mph",
	},
}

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

	local stiffnessValue = clampNumber(physics.stiffness, 0, 300, DEFAULT_SETTINGS.physics.stiffness)
	-- migrate old split stiffness fields into the single stiffness setting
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
			ragdollPreset = ragdollPreset,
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
		},
		camera = {
			fov = clampNumber(camera.fov, 20, 240, DEFAULT_SETTINGS.camera.fov),
			effects = clampNumber(camera.effects, 0, 300, DEFAULT_SETTINGS.camera.effects),
		},
		audio = {
			master = clampNumber(audio.master, 0, 300, DEFAULT_SETTINGS.audio.master),
			effects = clampNumber(audio.effects, 0, 300, DEFAULT_SETTINGS.audio.effects),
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

	for rawKey, slot in pairs(rawSlots) do
		if type(slot) == "table" then
			local index = math.floor(tonumber(rawKey) or -1)
			if index >= 1 and index <= MAX_SAVE_SLOTS then
				local name = type(slot.name) == "string" and slot.name or ("slot %d"):format(index)
				if #name > 28 then
					name = string.sub(name, 1, 28)
				end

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

local function makeDefaultData()
	return {
		version = DATA_VERSION,
		current = deepCopy(DEFAULT_SETTINGS),
		slots = {},
	}
end

local function sanitizeData(raw)
	local data = makeDefaultData()
	if type(raw) ~= "table" then
		return data
	end

	data.current = sanitizeSettings(raw.current)
	data.slots = sanitizeSlots(raw.slots)
	return data
end

local function normalizeSlotIndex(value)
	if typeof(value) ~= "number" then
		return nil
	end
	local slot = math.floor(value)
	if slot < 1 or slot > MAX_SAVE_SLOTS then
		return nil
	end
	return slot
end

local settingsStore = DataStoreService:GetDataStore(SETTINGS_DATASTORE_NAME)

local function getOrCreateSettingsRemote()
	local folder = ReplicatedStorage:FindFirstChild(SETTINGS_REMOTE_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = SETTINGS_REMOTE_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local remote = folder:FindFirstChild(SETTINGS_REMOTE_FUNCTION_NAME)
	if remote and remote:IsA("RemoteFunction") then
		return remote
	end
	if remote then
		remote:Destroy()
	end

	local created = Instance.new("RemoteFunction")
	created.Name = SETTINGS_REMOTE_FUNCTION_NAME
	created.Parent = folder
	return created
end

local settingsRemote = getOrCreateSettingsRemote()

local recordsByUserId = {}

local function makeRecord(data)
	return {
		data = data,
		dirty = false,
		lastSaveAt = 0,
	}
end

local function getRecord(userId)
	local record = recordsByUserId[userId]
	if record then
		return record
	end

	record = makeRecord(makeDefaultData())
	recordsByUserId[userId] = record
	return record
end

local function persistRecord(userId, reason)
	local record = recordsByUserId[userId]
	if not record then
		return true
	end
	if not record.dirty and reason ~= "shutdown" and reason ~= "manual" then
		return true
	end

	local payload = {
		version = DATA_VERSION,
		current = sanitizeSettings(record.data.current),
		slots = sanitizeSlots(record.data.slots),
	}

	local key = tostring(userId)
	local ok, err = pcall(function()
		settingsStore:SetAsync(key, payload)
	end)

	if ok then
		record.dirty = false
		record.lastSaveAt = os.clock()
		return true
	end

	warn(("settings_saves: failed SetAsync for %d (%s): %s"):format(userId, tostring(reason), tostring(err)))
	return false
end

local function loadRecordForPlayer(player)
	local key = tostring(player.UserId)
	local data = makeDefaultData()

	local ok, result = pcall(function()
		return settingsStore:GetAsync(key)
	end)

	if ok then
		data = sanitizeData(result)
	else
		warn(("settings_saves: failed GetAsync for %s: %s"):format(player.Name, tostring(result)))
	end

	recordsByUserId[player.UserId] = makeRecord(data)
end

settingsRemote.OnServerInvoke = function(player, action, payload)
	local record = getRecord(player.UserId)
	payload = type(payload) == "table" and payload or {}

	if action == "get_state" then
		return {
			ok = true,
			current = deepCopy(record.data.current),
			slots = deepCopy(record.data.slots),
			maxSaveSlots = MAX_SAVE_SLOTS,
		}
	end

	if action == "autosave" then
		record.data.current = sanitizeSettings(payload.settings)
		record.dirty = true
		return { ok = true }
	end

	if action == "reset_current" then
		record.data.current = deepCopy(DEFAULT_SETTINGS)
		record.data.current = sanitizeSettings(record.data.current)
		record.dirty = true
		persistRecord(player.UserId, "manual")
		return {
			ok = true,
			current = deepCopy(record.data.current),
			slots = deepCopy(record.data.slots),
		}
	end

	if action == "save_slot" then
		local slot = normalizeSlotIndex(payload.slot)
		if not slot then
			return { ok = false, error = "invalid_slot" }
		end

		local name = type(payload.name) == "string" and payload.name or ("slot %d"):format(slot)
		name = string.sub(name, 1, 28)
		if #name < 1 then
			name = ("slot %d"):format(slot)
		end

		local settingsToSave = sanitizeSettings(payload.settings or record.data.current)
		record.data.current = settingsToSave
		record.data.slots[tostring(slot)] = {
			name = name,
			updatedAt = os.time(),
			settings = deepCopy(settingsToSave),
		}
		record.dirty = true
		persistRecord(player.UserId, "manual")

		return {
			ok = true,
			current = deepCopy(record.data.current),
			slots = deepCopy(record.data.slots),
		}
	end

	if action == "load_slot" then
		local slot = normalizeSlotIndex(payload.slot)
		if not slot then
			return { ok = false, error = "invalid_slot" }
		end

		local slotData = record.data.slots[tostring(slot)]
		if type(slotData) ~= "table" then
			return { ok = false, error = "empty_slot" }
		end

		record.data.current = sanitizeSettings(slotData.settings)
		record.dirty = true
		return {
			ok = true,
			settings = deepCopy(record.data.current),
			slots = deepCopy(record.data.slots),
		}
	end

	if action == "delete_slot" then
		local slot = normalizeSlotIndex(payload.slot)
		if not slot then
			return { ok = false, error = "invalid_slot" }
		end

		record.data.slots[tostring(slot)] = nil
		record.dirty = true
		persistRecord(player.UserId, "manual")
		return {
			ok = true,
			slots = deepCopy(record.data.slots),
		}
	end

	if action == "flush" then
		local okFlush = persistRecord(player.UserId, "manual")
		return { ok = okFlush }
	end

	return { ok = false, error = "unknown_action" }
end

Players.PlayerAdded:Connect(function(player)
	loadRecordForPlayer(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
	loadRecordForPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	persistRecord(player.UserId, "manual")
	recordsByUserId[player.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(PERIODIC_FLUSH_SECONDS)
		for userId, record in pairs(recordsByUserId) do
			if record.dirty and (os.clock() - record.lastSaveAt) >= PERIODIC_FLUSH_SECONDS then
				persistRecord(userId, "periodic")
			end
		end
	end
end)

game:BindToClose(function()
	for userId in pairs(recordsByUserId) do
		persistRecord(userId, "shutdown")
	end
end)
