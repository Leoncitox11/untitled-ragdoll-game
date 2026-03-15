local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local RAGDOLL_REMOTE_FOLDER_NAME = "RagdollRemotes"
local RAGDOLL_REMOTE_EVENT_NAME = "ToggleRagdoll"
local TELEPORT_REMOTE_FOLDER_NAME = "TeleportRemotes"
local TELEPORT_REMOTE_EVENT_NAME = "RequestTeleport"
local TELEPORT_SPAWN_NAME = "SpawnLocation"
local TELEPORT_MAX_PLACE_NAME_LENGTH = 80

local function getOrCreateRagdollRemote()
	local folder = ReplicatedStorage:FindFirstChild(RAGDOLL_REMOTE_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RAGDOLL_REMOTE_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local remote = folder:FindFirstChild(RAGDOLL_REMOTE_EVENT_NAME)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	if remote then
		remote:Destroy()
	end

	local created = Instance.new("RemoteEvent")
	created.Name = RAGDOLL_REMOTE_EVENT_NAME
	created.Parent = folder
	return created
end

local function getOrCreateTeleportRemote()
	local folder = ReplicatedStorage:FindFirstChild(TELEPORT_REMOTE_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = TELEPORT_REMOTE_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local remote = folder:FindFirstChild(TELEPORT_REMOTE_EVENT_NAME)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	if remote then
		remote:Destroy()
	end

	local created = Instance.new("RemoteEvent")
	created.Name = TELEPORT_REMOTE_EVENT_NAME
	created.Parent = folder
	return created
end

local ragdollRemote = getOrCreateRagdollRemote()
local teleportRemote = getOrCreateTeleportRemote()
local ragdollStates = {}
local impactRandom = Random.new()
local C = {
	k_IMPACT_BACK_PUSH = 12,
	k_IMPACT_DOWN_PUSH = 8,
	k_IMPACT_SIDE_PUSH = 3,
	k_LIMB_SPIN_MIN = 1.5,
	k_LIMB_SPIN_MAX = 6,
	k_ARM_SPREAD_PUSH = 18,
	k_ARM_SPREAD_UP_PUSH = -8,
	k_ARM_SPREAD_SPIN = 3,
	k_ROLL_ACCEL_DURATION = 2.2,
	k_ROLL_ACCEL_FORWARD_START = 3,
	k_ROLL_ACCEL_FORWARD_END = 36,
	k_ROLL_ACCEL_DOWN = 2,
	k_ROLL_SPIN_START = 2,
	k_ROLL_SPIN_END = 14,
	k_ROLL_MAX_HORIZONTAL_SPEED = 52,
	k_WIND_BASE_ACCEL_MIN = 0,
	k_WIND_BASE_ACCEL_MAX = 20,
	k_WIND_GUST_ACCEL = 16,
	k_WIND_GUST_FREQ = 1.05,
	k_WIND_TURB_FREQ_A = 0.55,
	k_WIND_TURB_FREQ_B = 0.37,
	k_WIND_MAX_HORIZONTAL_SPEED = 110,
	k_WIND_SPEED_SCALE_MIN = 0.55,
	k_WIND_SPEED_SCALE_MAX = 2.8,
	k_WIND_SPEED_REFERENCE = 52,
	k_WIND_SPATIAL_FREQ_X = 1.6,
	k_WIND_SPATIAL_FREQ_Z = 1.8,
	k_WIND_SPATIAL_DIR_STRENGTH = 0.9,
	k_WIND_SPATIAL_ACCEL_MIN = 0.35,
	k_WIND_SPATIAL_ACCEL_MAX = 1.35,
	k_RAGDOLL_MOVE_ASSIST_ACCEL = 90,
	k_RAGDOLL_MOVE_ASSIST_UP_ACCEL = 18,
	k_RAGDOLL_MOVE_ASSIST_MAX_SPEED = 22,
	k_XRAY_TEMPLATE_NAMES = { "x-ray", "xray", "X-Ray", "XRay", "Xray" },
	k_XRAY_OVERLAY_FOLDER_NAME = "RagdollXRayOverlay",
	k_XRAY_OVERLAY_PART_PREFIX = "XRayPart_",
	k_XRAY_IMPACT_SOUND_IDS = {
		"rbxassetid://138367509087203",
		"rbxassetid://135162052915939",
		"rbxassetid://127666536026481",
		"rbxassetid://117491303796543",
	},
	k_XRAY_METAL_PIPE_SOUND_ID = "rbxassetid://140400702305693",
	k_XRAY_IMPACT_SOUND_START_ALPHA_BY_ID = {
		["rbxassetid://138367509087203"] = 0.01,
		["rbxassetid://135162052915939"] = 0.01,
		["rbxassetid://127666536026481"] = 0.02,
		["rbxassetid://117491303796543"] = 0.03,
	},
	k_XRAY_IMPACT_SOUND_POOL_FOLDER_NAME = "RagdollImpactSounds",
	k_XRAY_IMPACT_SOUND_POOL_SIZE_PER_ID = 2,
	k_XRAY_IMPACT_MIN_SPEED = 36,
	k_XRAY_IMPACT_PART_COOLDOWN = 0.32,
	k_XRAY_TARGET_TRANSPARENCY = 0.65,
	k_IMPACT_TRAUMA_FULL_SPEED = 150,
	k_IMPACT_TRAUMA_DECAY_PER_SECOND = 0.38,
	k_IMPACT_TRAUMA_CONTROL_LOSS = 0.85,
	k_IMPACT_TRAUMA_SOCKET_LOOSEN = 0.75,
	k_IMPACT_TRAUMA_TORQUE_MIN_FACTOR = 0.12,
	k_IMPACT_PAIN_KICK_MIN = 10,
	k_IMPACT_PAIN_KICK_MAX = 40,
	k_IMPACT_PAIN_DOWN_KICK_MIN = 4,
	k_IMPACT_PAIN_DOWN_KICK_MAX = 18,
	k_IMPACT_PAIN_SPIN_MIN = 4,
	k_IMPACT_PAIN_SPIN_MAX = 16,
	k_IMPACT_TORSO_LIMB_KICK_MIN = 14,
	k_IMPACT_TORSO_LIMB_KICK_MAX = 52,
	k_IMPACT_TORSO_LIMB_UP_MIN = 2,
	k_IMPACT_TORSO_LIMB_UP_MAX = 16,
	k_IMPACT_TORSO_LIMB_SPIN_MIN = 6,
	k_IMPACT_TORSO_LIMB_SPIN_MAX = 22,
	k_IMPACT_TORSO_LIMB_OUTWARD = 0.38,
	k_IMPACT_CHAIN_KICK_MIN = 8,
	k_IMPACT_CHAIN_KICK_MAX = 46,
	k_IMPACT_CHAIN_UP_MIN = 1,
	k_IMPACT_CHAIN_UP_MAX = 15,
	k_IMPACT_CHAIN_SPIN_MIN = 4,
	k_IMPACT_CHAIN_SPIN_MAX = 18,
	k_IMPACT_CHAIN_LATERAL_JITTER = 0.34,
	k_IMPACT_CHAIN_RADIAL_BLEND = 0.42,
	k_IMPACT_DEBRIS_MIN_SPEED = 44,
	k_IMPACT_DEBRIS_FULL_SPEED = 170,
	k_IMPACT_DEBRIS_MIN_COUNT = 2,
	k_IMPACT_DEBRIS_MAX_COUNT = 12,
	k_IMPACT_DEBRIS_MIN_SIZE = 0.25,
	k_IMPACT_DEBRIS_MAX_SIZE = 1.9,
	k_IMPACT_DEBRIS_BURST_MIN = 9,
	k_IMPACT_DEBRIS_BURST_MAX = 58,
	k_IMPACT_DEBRIS_LIFETIME = 2.5,
	k_IMPACT_DEBRIS_CONTACT_OFFSET = 0.16,
	k_JOINT_DAMAGE_FULL_SPEED = 360,
	k_JOINT_BREAK_MIN_SPEED = 25,
	k_JOINT_BREAK_MAX_SPEED = 520,
	k_JOINT_BREAK_BASE_CHANCE = 0.00004,
	k_JOINT_BREAK_MAX_CHANCE = 0.018,
	k_JOINT_FORCE_BREAK_SPEED = 25,
	k_JOINT_DAMAGE_MAX = 0.95,
	k_FALL_WIND_SOUND_ID = "rbxassetid://119669684568685",
	k_FALL_WIND_MIN_DOWN_SPEED = 8,
	k_FALL_WIND_FULL_DOWN_SPEED = 95,
	k_FALL_WIND_VOLUME_MIN = 0.06,
	k_FALL_WIND_VOLUME_MAX = 0.95,
	k_FALL_WIND_PITCH_MIN = 0.92,
	k_FALL_WIND_PITCH_MAX = 1.14,
	k_FALL_WIND_FADE_IN_TIME = 1.2,
	k_FALL_WIND_FADE_OUT_TIME = 0.72,
	k_FALL_WIND_ACTIVE_RESPONSE = 7.5,
	k_PUSH_ATTACK_ANIMATION_ID = "rbxassetid://110742279525498",
	k_PUSH_ATTACK_COOLDOWN = 2.5,
	k_PUSH_ATTACK_RANGE = 14,
	k_PUSH_ATTACK_WIDTH = 10,
	k_PUSH_ATTACK_HEIGHT = 8,
	k_PUSH_ATTACK_MIN_DOT = 0.08,
	k_PUSH_ATTACK_IMPULSE = 42,
	k_PUSH_ATTACK_UP_IMPULSE = 11,
	k_PUSH_ATTACK_SELF_SLOW_MULTIPLIER = 0.24,
	k_PUSH_ATTACK_SELF_SLOW_MIN_SPEED = 2,
	k_PUSH_ATTACK_SELF_SLOW_DURATION = 0.85,
	k_PUSH_ATTACK_MAX_PARTS = 64,
	k_PUSH_ATTACK_MAX_TARGETS = 8,
	k_PUSH_ATTACK_ANIM_STOP_AFTER = 0.55,
	k_PUSH_ATTACK_SELF_SLOW_TOKEN_ATTR = "push_attack_slow_token",
	k_PUSH_ATTACK_HIT_SOUND_IDS = {
		"rbxassetid://94882183647776",
		"rbxassetid://109156316711688",
	},
	k_PUSH_ATTACK_HIT_SOUND_VOLUME = 1,
	k_PUSH_ATTACK_HIT_SOUND_PITCH_MIN = 0.96,
	k_PUSH_ATTACK_HIT_SOUND_PITCH_MAX = 1.04,
}
C.pushAttackLastByUserId = {}
local GLASS_EFFECTS = {
	BREAK_PART_NAME = "glass",
	BREAK_SOUND_ID = "rbxassetid://135961821298572",
	BREAK_MIN_SPEED = 48,
	BREAK_BURST_MIN = 16,
	BREAK_BURST_MAX = 74,
	BREAK_SHARD_MIN_COUNT = 8,
	BREAK_SHARD_MAX_COUNT = 10,
	STICK_SHARD_MIN_COUNT = 4,
	STICK_SHARD_MAX_COUNT = 9,
	SHARD_MIN_SIZE = 0.16,
	SHARD_MAX_SIZE = 0.85,
	SHARD_STICK_LIFETIME = 60,
	SHARD_BURST_LIFETIME = 20,
	SHARD_TEMPLATE_NAMES = { "GlassShards", "glassshards", "GlassShard", "glassshard" },
	templateRootCache = nil,
	templatesCache = nil,
	hasWarnedMissingTemplates = false,
}
local DEFAULT_CHARACTER_SPEED = 16
local DEFAULT_SPRINT_SPEED = 40
local DEFAULT_CHARACTER_GRAVITY = 196
local CHARACTER_SPEED_MIN = 0
local CHARACTER_SPEED_MAX = 500
local SPRINT_SPEED_MIN = 0
local SPRINT_SPEED_MAX = 1000
local CHARACTER_GRAVITY_MIN = 0
local CHARACTER_GRAVITY_MAX = 5000
local RAGDOLL_MOVE_INTENSITY_MIN = 0
local RAGDOLL_MOVE_INTENSITY_MAX = 300
local RAGDOLL_MOVE_INTENSITY_DEFAULT = 100
local RAGDOLL_MOVE_INTENSITY_BASE_SPEED = 16
local CUSTOM_GRAVITY_FORCE_NAME = "SettingsCharacterGravityForce"
local NO_SELF_COLLISION_GROUP = "RagdollNoSelfCollision"
local DEFAULT_PHYSICS_SETTINGS = {
	stiffness = 110,
	damping = 25,
	wind = 30,
	debrisEnabled = true,
	debrisMode = "less cubes",
	debrisAverageCubes = 8,
}
local STIFF_FREEZE_THRESHOLD = 0.999
local QUICK_CANCEL_COLLAPSE_WINDOW = 0.48
local QUICK_CANCEL_COLLAPSE_MIN_SPEED = 24
local QUICK_CANCEL_COLLAPSE_MIN_ANGULAR_SPEED = 13
local QUICK_CANCEL_COLLAPSE_DURATION = 0.85
local QUICK_CANCEL_COLLAPSE_FORWARD_KICK = 18
local QUICK_CANCEL_COLLAPSE_DOWN_KICK = 22
local QUICK_CANCEL_COLLAPSE_SPIN = 10
local AIR_TUCK_RAYCAST_HEIGHT = 1.5
local AIR_TUCK_RAYCAST_LENGTH = 7.5
local AIR_TUCK_MIN_AIR_DISTANCE = 2.2
local AIR_TUCK_ARM_PULL = 58
local AIR_TUCK_LEG_PULL = 66
local AIR_TUCK_HEAD_PULL = 30
local AIR_TUCK_ROLL_SPIN = 7
local AIR_TUCK_UPWARD_PULL_SCALE = 0.18
local AIR_TUCK_DOWN_BIAS = 14
local AIR_TUCK_MIN_SPEED = 10
local FALL_ARM_RAISE_MIN_DOWN_SPEED = 0.25
local FALL_ARM_RAISE_PULL = 285
local FALL_ARM_RAISE_SIDE_OFFSET = 1.1
local FALL_ARM_RAISE_HEIGHT = 3.8
local FALL_ARM_RAISE_UPWARD_SCALE = 2.4
local FALL_LEG_RAISE_PULL = 215
local FALL_LEG_RAISE_SIDE_OFFSET = 0.9
local FALL_LEG_RAISE_HEIGHT = 3.1
local FALL_HEAD_RAISE_PULL = 155
local FALL_HEAD_RAISE_HEIGHT = 4.2
local FALL_RAISE_EXTRA_LIFT = 145
local EDGE_FALL_SOUND_ID = "rbxassetid://136774133309136"
local EDGE_FALL_SOUND_COOLDOWN = 0.9
local EDGE_FALL_MIN_DOWN_SPEED = 10
local EDGE_FALL_RAYCAST_UP = 1.2
local EDGE_FALL_RAYCAST_DOWN = 8
local EDGE_FALL_SIDE_CHECK_RADIUS = 2.4
local ROLL_GROUND_MIN_SPEED = 6
local ROLL_LINEAR_ACCEL_SCALE = 0.14
local ROLL_SPIN_SCALE = 0.42
local WIND_MIN_AIR_SPEED = 8
local WIND_FORCE_SCALE = 0.42
local RAGDOLL_ENTRY_IMPACT_GRACE = 0.32
local RAGDOLL_ENTRY_ARM_SPEED_MIN = 38
local RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED = 14
local RAGDOLL_ENTRY_MOMENTUM_REF_SPEED = 72
local RAGDOLL_ENTRY_ACCEL_MIN = 14
local RAGDOLL_ENTRY_ACCEL_MAX = 44
local RAGDOLL_ENTRY_ACCEL_DURATION_MIN = 0.16
local RAGDOLL_ENTRY_ACCEL_DURATION_MAX = 0.42
local RAGDOLL_ENTRY_UP_KICK_MAX = 5
local RAGDOLL_ENTRY_SPIN_MIN = 5
local RAGDOLL_ENTRY_SPIN_MAX = 20
local RAGDOLL_ENTRY_SPIN_GAIN = 2.2
local RAGDOLL_ENTRY_YAW_SPIN_RATIO = 0.34
local RAGDOLL_COLLIDER_PHYSICS = PhysicalProperties.new(0.8, 1, 0.2, 100, 100)
local UNRAGDOLL_STAND_RETRY_COUNT = 8
local UNRAGDOLL_STAND_RETRY_INTERVAL = 0.06
local UNRAGDOLL_NO_COLLIDE_WINDOW = 0.10
local RAGDOLL_BODY_DENSITY_BY_NAME = {
	Head = 0.45,
	Torso = 1.4,
	["Right Arm"] = 0.28,
	["Left Arm"] = 0.28,
	["Right Leg"] = 0.9,
	["Left Leg"] = 0.9,
}
local R6_TARGET_SIZE_BY_NAME = {
	["Right Arm"] = Vector3.new(1, 2, 1),
	["Left Arm"] = Vector3.new(1, 2, 1),
	["Right Leg"] = Vector3.new(1, 2, 1),
	["Left Leg"] = Vector3.new(1, 2, 1),
}

local function ensureNoSelfCollisionGroup()
	local register = PhysicsService.RegisterCollisionGroup or PhysicsService.CreateCollisionGroup
	if register then
		pcall(function()
			register(PhysicsService, NO_SELF_COLLISION_GROUP)
		end)
	end

	if PhysicsService.CollisionGroupSetCollidable then
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable(NO_SELF_COLLISION_GROUP, NO_SELF_COLLISION_GROUP, false)
		end)
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable(NO_SELF_COLLISION_GROUP, "Default", true)
		end)
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable("Default", NO_SELF_COLLISION_GROUP, true)
		end)
	end
end

ensureNoSelfCollisionGroup()

local function clampPercent(value, fallback)
	if typeof(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, 0, 300)
end

local function parsePhysicsSettings(raw)
	local source = type(raw) == "table" and raw or {}
	local stiffnessValue = clampPercent(source.stiffness, DEFAULT_PHYSICS_SETTINGS.stiffness)
	-- migrate legacy split stiffness values
	local legacyNeck = clampPercent(source.neckStiffness, 0)
	local legacyArm = clampPercent(source.armStiffness, 0)
	stiffnessValue = math.max(stiffnessValue, legacyNeck, legacyArm)

	local function parseNatural(value, minValue, maxValue, fallback)
		if typeof(value) ~= "number" or value ~= value then
			return fallback
		end
		return math.clamp(math.floor(value + 0.5), minValue, maxValue)
	end

	local debrisMode = (typeof(source.debrisMode) == "string") and string.lower(source.debrisMode) or DEFAULT_PHYSICS_SETTINGS.debrisMode
	if debrisMode == "singular cube" or debrisMode == "single" or debrisMode == "singular" then
		debrisMode = "less cubes"
	elseif debrisMode == "multiple" or debrisMode == "many" then
		debrisMode = "multiple cubes"
	end
	if debrisMode ~= "multiple cubes" and debrisMode ~= "less cubes" then
		debrisMode = DEFAULT_PHYSICS_SETTINGS.debrisMode
	end

	return {
		stiffness = stiffnessValue,
		damping = clampPercent(source.damping, DEFAULT_PHYSICS_SETTINGS.damping),
		wind = clampPercent(source.wind, DEFAULT_PHYSICS_SETTINGS.wind),
		debrisEnabled = (typeof(source.debrisEnabled) == "boolean") and source.debrisEnabled or DEFAULT_PHYSICS_SETTINGS.debrisEnabled,
		debrisMode = debrisMode,
		debrisAverageCubes = parseNatural(source.debrisAverageCubes, 1, 12, DEFAULT_PHYSICS_SETTINGS.debrisAverageCubes),
	}
end

local function parseRagdollPreset(value)
	if typeof(value) ~= "string" then
		return "realistic"
	end
	local normalized = string.lower(value)
	if normalized == "arcade" then
		return "arcade"
	end
	return "realistic"
end

local function getRagdollAssistScale(state)
	if state and state.ragdollPreset == "arcade" then
		return 1
	end
	return 0
end

local function lerp(a, b, t)
	if typeof(a) ~= "number" then
		a = typeof(b) == "number" and b or 0
	end
	if typeof(b) ~= "number" then
		b = a
	end
	if typeof(t) ~= "number" or t ~= t then
		t = 0
	end
	return a + ((b - a) * t)
end

local function clampNumber(value, minValue, maxValue, fallback)
	if typeof(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, minValue, maxValue)
end

local function destroyInstances(list)
	if type(list) ~= "table" then
		return
	end

	for _, item in ipairs(list) do
		if item and item.Parent then
			item:Destroy()
		end
	end
	table.clear(list)
end

local function flattenDirection(vector)
	local horizontal = Vector3.new(vector.X, 0, vector.Z)
	if horizontal.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return horizontal.Unit
end

local function getFeetAnchor(character, rootPart)
	local feetPartNames = {
		"LeftFoot",
		"RightFoot",
		"LeftLowerLeg",
		"RightLowerLeg",
		"Left Leg",
		"Right Leg",
	}

	local count = 0
	local sum = Vector3.zero
	local lowestBottomY = math.huge

	for _, partName in ipairs(feetPartNames) do
		local part = character:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			count += 1
			sum += part.Position
			local bottomY = part.Position.Y - (part.ExtentsSize.Y * 0.5)
			if bottomY < lowestBottomY then
				lowestBottomY = bottomY
			end
		end
	end

	if count == 0 then
		return rootPart.Position, rootPart.Position.Y - (rootPart.ExtentsSize.Y * 0.5)
	end

	return (sum / count), lowestBottomY
end

local function getStandGroundY(character, humanoid, rootPart)
	local feetCenter, feetBottomY = getFeetAnchor(character, rootPart)
	local from = Vector3.new(feetCenter.X, math.max(feetBottomY + 5, rootPart.Position.Y + 4), feetCenter.Z)
	local direction = Vector3.new(0, -32, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true

	local ray = workspace:Raycast(from, direction, params)
	local rootHalfHeight = rootPart.Size.Y * 0.5
	local hipHeight = humanoid.HipHeight
	if not ray then
		return (feetBottomY + rootHalfHeight + hipHeight + 0.06), feetCenter
	end

	return (ray.Position.Y + rootHalfHeight + hipHeight + 0.06), feetCenter
end

local function standCharacterUpright(character, humanoid, rootPart)
	if not character or not character.Parent then
		return
	end
	if not humanoid or not humanoid.Parent then
		return
	end
	if not rootPart or not rootPart.Parent then
		return
	end

	for _, descendant in ipairs(C.collectRagdollBodyParts(character, humanoid.RigType)) do
		descendant.AssemblyLinearVelocity = Vector3.zero
		descendant.AssemblyAngularVelocity = Vector3.zero
	end

	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	local forwardSource = (torso and torso:IsA("BasePart") and torso.CFrame.LookVector) or rootPart.CFrame.LookVector
	local forward = flattenDirection(forwardSource)

	local standY, feetCenter = getStandGroundY(character, humanoid, rootPart)
	local position = Vector3.new(feetCenter.X, standY, feetCenter.Z)

	character:PivotTo(CFrame.lookAt(position, position + forward, Vector3.new(0, 1, 0)))
	humanoid.PlatformStand = false
	humanoid.AutoRotate = true
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function shouldReapplyStand(rootPart)
	if not rootPart or not rootPart.Parent then
		return false
	end
	return rootPart.CFrame.UpVector.Y < 0.95
end

local function isCharacterBodyPart(character, part)
	if not part or not part:IsA("BasePart") then
		return false
	end
	if not part:IsDescendantOf(character) then
		return false
	end
	if part:GetAttribute("ragdoll_collider") == true then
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

C.collectRagdollBodyParts = function(character, rigType)
	local bodyParts = {}
	if not character or not character.Parent then
		return bodyParts
	end

	if rigType == Enum.HumanoidRigType.R6 then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = head
		end
		local torso = character:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = torso
		end
		local rightArm = character:FindFirstChild("Right Arm")
		if rightArm and rightArm:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = rightArm
		end
		local leftArm = character:FindFirstChild("Left Arm")
		if leftArm and leftArm:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = leftArm
		end
		local rightLeg = character:FindFirstChild("Right Leg")
		if rightLeg and rightLeg:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = rightLeg
		end
		local leftLeg = character:FindFirstChild("Left Leg")
		if leftLeg and leftLeg:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = leftLeg
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			bodyParts[#bodyParts + 1] = root
		end
		return bodyParts
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") and isCharacterBodyPart(character, descendant) then
			bodyParts[#bodyParts + 1] = descendant
		end
	end
	return bodyParts
end

local function applyTemporaryCharacterNoCollide(character, duration)
	if not character or not character.Parent then
		return
	end

	local originalCanCollideByPart = {}
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local bodyParts = C.collectRagdollBodyParts(character, humanoid and humanoid.RigType or nil)
	for _, descendant in ipairs(bodyParts) do
		originalCanCollideByPart[descendant] = descendant.CanCollide
		descendant.CanCollide = false
	end

	task.delay(duration, function()
		-- do not restore during active ragdoll
		if ragdollStates[character] ~= nil then
			return
		end
		for part, originalValue in pairs(originalCanCollideByPart) do
			if part and part.Parent then
				part.CanCollide = originalValue
			end
		end
	end)
end

local playerMotionSettings = {}

local function getPlayerMotionSettings(player)
	local settings = playerMotionSettings[player]
	if settings then
		return settings
	end

	settings = {
		characterSpeed = DEFAULT_CHARACTER_SPEED,
		sprintSpeed = DEFAULT_SPRINT_SPEED,
		sprintHeld = false,
		characterGravity = DEFAULT_CHARACTER_GRAVITY,
	}
	playerMotionSettings[player] = settings
	return settings
end

local function clearCharacterGravityForces(character)
	if not character or not character.Parent then
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local force = descendant:FindFirstChild(CUSTOM_GRAVITY_FORCE_NAME)
			if force and force:IsA("BodyForce") then
				force:Destroy()
			end
		end
	end
end

local function applyCharacterGravity(character, targetGravity)
	if not character or not character.Parent then
		return
	end

	local clampedGravity = clampNumber(
		targetGravity,
		CHARACTER_GRAVITY_MIN,
		CHARACTER_GRAVITY_MAX,
		DEFAULT_CHARACTER_GRAVITY
	)
	local gravityDelta = workspace.Gravity - clampedGravity
	if math.abs(gravityDelta) < 0.001 then
		clearCharacterGravityForces(character)
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") and isCharacterBodyPart(character, descendant) then
			local force = descendant:FindFirstChild(CUSTOM_GRAVITY_FORCE_NAME)
			if not force or not force:IsA("BodyForce") then
				if force then
					force:Destroy()
				end
				force = Instance.new("BodyForce")
				force.Name = CUSTOM_GRAVITY_FORCE_NAME
				force.Parent = descendant
			end
			force.Force = Vector3.new(0, descendant:GetMass() * gravityDelta, 0)
		end
	end
end

local function applyCharacterSpeed(character, targetSpeed)
	if not character or not character.Parent then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	humanoid.WalkSpeed = clampNumber(
		targetSpeed,
		CHARACTER_SPEED_MIN,
		CHARACTER_SPEED_MAX,
		DEFAULT_CHARACTER_SPEED
	)
end

local function getEffectiveCharacterSpeed(settings)
	if settings and settings.sprintHeld == true then
		return settings.sprintSpeed
	end
	return settings and settings.characterSpeed or DEFAULT_CHARACTER_SPEED
end

local function applyPlayerMotionSettings(player, character, requestedSpeed, requestedGravity, requestedSprintSpeed, sprintHeld)
	local settings = getPlayerMotionSettings(player)
	local previousEffectiveSpeed = getEffectiveCharacterSpeed(settings)
	local previousGravity = settings.characterGravity

	settings.characterSpeed = clampNumber(
		requestedSpeed,
		CHARACTER_SPEED_MIN,
		CHARACTER_SPEED_MAX,
		settings.characterSpeed
	)
	settings.sprintSpeed = clampNumber(
		requestedSprintSpeed,
		SPRINT_SPEED_MIN,
		SPRINT_SPEED_MAX,
		settings.sprintSpeed
	)
	settings.sprintHeld = sprintHeld == true
	settings.characterGravity = clampNumber(
		requestedGravity,
		CHARACTER_GRAVITY_MIN,
		CHARACTER_GRAVITY_MAX,
		settings.characterGravity
	)

	if character and character.Parent then
		local nextEffectiveSpeed = getEffectiveCharacterSpeed(settings)
		if math.abs(nextEffectiveSpeed - previousEffectiveSpeed) > 0.001 then
			applyCharacterSpeed(character, nextEffectiveSpeed)
		end
		if math.abs(settings.characterGravity - previousGravity) > 0.001 then
			applyCharacterGravity(character, settings.characterGravity)
		end
	end
end

local function disconnectConnections(list)
	if type(list) ~= "table" then
		return
	end
	for i = #list, 1, -1 do
		local connection = list[i]
		if connection then
			connection:Disconnect()
		end
		list[i] = nil
	end
end

local xrayTemplateCache = nil
local hasWarnedMissingXRayTemplate = false

local function findXRayTemplate()
	if xrayTemplateCache and xrayTemplateCache.Parent then
		return xrayTemplateCache
	end

	for _, name in ipairs(C.k_XRAY_TEMPLATE_NAMES) do
		local direct = ReplicatedStorage:FindFirstChild(name)
		if direct and (direct:IsA("Model") or direct:IsA("Folder")) then
			xrayTemplateCache = direct
			return direct
		end
	end

	for _, name in ipairs(C.k_XRAY_TEMPLATE_NAMES) do
		local deep = ReplicatedStorage:FindFirstChild(name, true)
		if deep and (deep:IsA("Model") or deep:IsA("Folder")) then
			xrayTemplateCache = deep
			return deep
		end
	end

	return nil
end

local function findGlassShardTemplateRoot()
	if GLASS_EFFECTS.templateRootCache and GLASS_EFFECTS.templateRootCache.Parent then
		return GLASS_EFFECTS.templateRootCache
	end

	for _, name in ipairs(GLASS_EFFECTS.SHARD_TEMPLATE_NAMES) do
		local direct = ReplicatedStorage:FindFirstChild(name)
		if direct and (direct:IsA("Model") or direct:IsA("Folder")) then
			GLASS_EFFECTS.templateRootCache = direct
			return direct
		end
	end

	for _, name in ipairs(GLASS_EFFECTS.SHARD_TEMPLATE_NAMES) do
		local deep = ReplicatedStorage:FindFirstChild(name, true)
		if deep and (deep:IsA("Model") or deep:IsA("Folder")) then
			GLASS_EFFECTS.templateRootCache = deep
			return deep
		end
	end

	return nil
end

local function getGlassShardTemplates()
	if GLASS_EFFECTS.templatesCache then
		local hasAlive = false
		for _, candidate in ipairs(GLASS_EFFECTS.templatesCache) do
			if candidate and candidate.Parent then
				hasAlive = true
				break
			end
		end
		if hasAlive then
			return GLASS_EFFECTS.templatesCache
		end
	end

	local templates = {}
	local root = findGlassShardTemplateRoot()
	if root then
		if root:IsA("BasePart") then
			table.insert(templates, root)
		end
		for _, descendant in ipairs(root:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(templates, descendant)
			end
		end
	end

	if #templates == 0 and not GLASS_EFFECTS.hasWarnedMissingTemplates then
		GLASS_EFFECTS.hasWarnedMissingTemplates = true
		warn("glassshards template missing in ReplicatedStorage; using generated wedges")
	end

	GLASS_EFFECTS.templatesCache = templates
	return templates
end

local function normalizeBodyPartName(partName)
	if partName == "UpperTorso" or partName == "LowerTorso" then
		return "Torso"
	end
	if partName == "RightUpperArm" or partName == "RightLowerArm" or partName == "RightHand" then
		return "Right Arm"
	end
	if partName == "LeftUpperArm" or partName == "LeftLowerArm" or partName == "LeftHand" then
		return "Left Arm"
	end
	if partName == "RightUpperLeg" or partName == "RightLowerLeg" or partName == "RightFoot" then
		return "Right Leg"
	end
	if partName == "LeftUpperLeg" or partName == "LeftLowerLeg" or partName == "LeftFoot" then
		return "Left Leg"
	end
	return partName
end

local function getBodyPartWeightProfile(part, state)
	if not part or not part:IsA("BasePart") then
		return nil, nil
	end
	local normalized = normalizeBodyPartName(part.Name)
	local density = RAGDOLL_BODY_DENSITY_BY_NAME[normalized]
	local targetSize = nil
	if state and state.rigType == Enum.HumanoidRigType.R6 then
		targetSize = R6_TARGET_SIZE_BY_NAME[normalized]
	end
	return density, targetSize
end

local function applyBodyPartWeightProfile(part, state)
	if not part or not part.Parent or not part:IsA("BasePart") then
		return
	end
	if part.Name == "HumanoidRootPart" then
		return
	end

	local density, targetSize = getBodyPartWeightProfile(part, state)
	if targetSize and (part.Size - targetSize).Magnitude > 0.001 then
		part.Size = targetSize
	end

	if density then
		part.CustomPhysicalProperties = PhysicalProperties.new(density, 1, 0.2, 100, 100)
	end
end

local function normalizeTemplatePartKey(name)
	if typeof(name) ~= "string" then
		return ""
	end
	local key = string.lower(name)
	key = string.gsub(key, "[%s_%-%p]", "")
	return key
end

local XRAY_TEMPLATE_KEY_ALIASES = {
	Head = { "head" },
	Torso = { "torso", "uppertorso", "lowertorso" },
	["Right Arm"] = { "rightarm", "rightupperarm", "rightlowerarm", "righthand" },
	["Left Arm"] = { "leftarm", "leftupperarm", "leftlowerarm", "lefthand" },
	["Right Leg"] = { "rightleg", "rightupperleg", "rightlowerleg", "rightfoot" },
	["Left Leg"] = { "leftleg", "leftupperleg", "leftlowerleg", "leftfoot" },
}

local function findTemplateXRayPart(template, normalizedPartName)
	if not template then
		return nil
	end

	local aliasKeys = XRAY_TEMPLATE_KEY_ALIASES[normalizedPartName]
	if not aliasKeys then
		aliasKeys = { normalizeTemplatePartKey(normalizedPartName) }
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

local function ensureXRayOverlayFolder(character, state)
	if state.xrayOverlayFolder and state.xrayOverlayFolder.Parent == character then
		return state.xrayOverlayFolder
	end

	local existing = character:FindFirstChild(C.k_XRAY_OVERLAY_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		state.xrayOverlayFolder = existing
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = C.k_XRAY_OVERLAY_FOLDER_NAME
	folder.Parent = character
	state.xrayOverlayFolder = folder
	return folder
end

local function clearXRayOverlay(character, state)
	if not character then
		return
	end

	if state then
		state.xrayImpactAtByPart = {}
		if state.xrayOverlayFolder and state.xrayOverlayFolder.Parent then
			state.xrayOverlayFolder:Destroy()
		else
			local folder = character:FindFirstChild(C.k_XRAY_OVERLAY_FOLDER_NAME)
			if folder then
				folder:Destroy()
			end
		end
		state.xrayOverlayFolder = nil
		return
	end

	local folder = character:FindFirstChild(C.k_XRAY_OVERLAY_FOLDER_NAME)
	if folder then
		folder:Destroy()
	end
end

local function configureXRayPartVisuals(root)
	if root:IsA("BasePart") then
		root.Anchored = false
		root.CanCollide = false
		root.CanTouch = false
		root.CanQuery = false
		root.Massless = true
		root.Transparency = C.k_XRAY_TARGET_TRANSPARENCY
	end

	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.Massless = true
			descendant.Transparency = C.k_XRAY_TARGET_TRANSPARENCY
		elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
			descendant.Transparency = C.k_XRAY_TARGET_TRANSPARENCY
		end
	end
end

local function applyXRayImpactOverlay(character, state, bodyPart)
	if not bodyPart or not bodyPart:IsA("BasePart") then
		return false
	end

	local template = findXRayTemplate()
	if not template then
		if not hasWarnedMissingXRayTemplate then
			hasWarnedMissingXRayTemplate = true
			warn("x-ray enabled but no x-ray rig found in ReplicatedStorage")
		end
		return false
	end

	local normalizedPartName = normalizeBodyPartName(bodyPart.Name)
	local templatePart = findTemplateXRayPart(template, normalizedPartName)
	if not templatePart or not templatePart:IsA("BasePart") then
		return false
	end

	local overlayFolder = ensureXRayOverlayFolder(character, state)
	local overlayName = C.k_XRAY_OVERLAY_PART_PREFIX .. normalizedPartName
	local previous = overlayFolder:FindFirstChild(overlayName)
	if previous then
		previous:Destroy()
	end

	local clone = templatePart:Clone()
	clone.Name = overlayName
	clone.CFrame = bodyPart.CFrame
	configureXRayPartVisuals(clone)
	clone.Parent = overlayFolder

	local weld = Instance.new("WeldConstraint")
	weld.Name = "XRayWeld_" .. normalizedPartName
	weld.Part0 = bodyPart
	weld.Part1 = clone
	weld.Parent = clone
	return true
end

local function ensureXRayImpactSoundPool(character, state)
	if not state then
		return nil
	end
	if state.xrayImpactSoundPool and #state.xrayImpactSoundPool > 0 and state.xrayImpactSoundFolder and state.xrayImpactSoundFolder.Parent then
		return state.xrayImpactSoundPool
	end

	state.xrayImpactSoundPool = {}
	state.xrayImpactSoundCursor = 0

	if state.xrayImpactSoundFolder and state.xrayImpactSoundFolder.Parent then
		state.xrayImpactSoundFolder:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = C.k_XRAY_IMPACT_SOUND_POOL_FOLDER_NAME
	folder.Parent = character
	state.xrayImpactSoundFolder = folder

	for _, soundId in ipairs(C.k_XRAY_IMPACT_SOUND_IDS) do
		for _ = 1, C.k_XRAY_IMPACT_SOUND_POOL_SIZE_PER_ID do
			local sound = Instance.new("Sound")
			sound.Name = "XRayImpactPooled"
			sound.SoundId = soundId
			sound:SetAttribute("xray_base_sound_id", soundId)
			sound.Volume = 1.2
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = 6
			sound.RollOffMaxDistance = 120
			sound.Parent = folder
			table.insert(state.xrayImpactSoundPool, sound)
		end
	end

	return state.xrayImpactSoundPool
end

local function playXRayImpactSound(character, state, targetPart)
	if not character or not state then
		return
	end
	if not targetPart or not targetPart.Parent then
		return
	end

	local pool = ensureXRayImpactSoundPool(character, state)
	if not pool or #pool == 0 then
		return
	end

	local cursor = (state.xrayImpactSoundCursor or 0) + 1
	if cursor > #pool then
		cursor = 1
	end
	state.xrayImpactSoundCursor = cursor

	local sound = pool[cursor]
	if not sound or not sound.Parent then
		return
	end

	if sound.Parent ~= targetPart then
		sound.Parent = targetPart
	end
	if sound.IsPlaying then
		sound:Stop()
	end

	local desiredSoundId = nil
	if state.metalPipeMode == true then
		desiredSoundId = C.k_XRAY_METAL_PIPE_SOUND_ID
	else
		desiredSoundId = sound:GetAttribute("xray_base_sound_id")
		if typeof(desiredSoundId) ~= "string" or desiredSoundId == "" then
			desiredSoundId = C.k_XRAY_IMPACT_SOUND_IDS[1]
		end
	end
	if sound.SoundId ~= desiredSoundId then
		sound.SoundId = desiredSoundId
	end

	local startAlpha = C.k_XRAY_IMPACT_SOUND_START_ALPHA_BY_ID[desiredSoundId] or 0
	local timeLength = sound.TimeLength
	if type(timeLength) == "number" and timeLength > 0 and startAlpha > 0 then
		sound.TimePosition = math.clamp(timeLength * startAlpha, 0, math.max(0, timeLength - 0.02))
	else
		sound.TimePosition = 0
	end
	sound.PlaybackSpeed = impactRandom:NextNumber(0.95, 1.05)
	sound:Play()
end

local function getImpactSpeed(bodyPart, hitPart)
	if not bodyPart or not bodyPart:IsA("BasePart") then
		return 0
	end
	local ownVelocity = bodyPart.AssemblyLinearVelocity
	if hitPart and hitPart:IsA("BasePart") then
		return math.max(ownVelocity.Magnitude, (ownVelocity - hitPart.AssemblyLinearVelocity).Magnitude)
	end
	return ownVelocity.Magnitude
end

local function isArmNormalizedPart(normalizedPartName)
	return normalizedPartName == "Left Arm" or normalizedPartName == "Right Arm"
end

local function isLegNormalizedPart(normalizedPartName)
	return normalizedPartName == "Left Leg" or normalizedPartName == "Right Leg"
end

local function findLimbPart(character, r6Name, r15Names)
	local direct = character:FindFirstChild(r6Name)
	if direct and direct:IsA("BasePart") then
		return direct
	end

	for _, candidateName in ipairs(r15Names) do
		local part = character:FindFirstChild(candidateName)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

local function getPrimaryImpactParts(character)
	return {
		Head = findLimbPart(character, "Head", {}),
		Torso = findLimbPart(character, "Torso", { "UpperTorso", "LowerTorso" }),
		["Left Arm"] = findLimbPart(character, "Left Arm", { "LeftUpperArm", "LeftLowerArm", "LeftHand" }),
		["Right Arm"] = findLimbPart(character, "Right Arm", { "RightUpperArm", "RightLowerArm", "RightHand" }),
		["Left Leg"] = findLimbPart(character, "Left Leg", { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }),
		["Right Leg"] = findLimbPart(character, "Right Leg", { "RightUpperLeg", "RightLowerLeg", "RightFoot" }),
	}
end

local function getImpactTransferWeight(sourceNormalized, targetNormalized)
	if sourceNormalized == targetNormalized then
		return 0
	end
	if sourceNormalized == "Torso" then
		if targetNormalized == "Head" then
			return 0.78
		end
		return 1
	end
	if targetNormalized == "Torso" then
		if sourceNormalized == "Head" then
			return 0.95
		end
		if isArmNormalizedPart(sourceNormalized) then
			return 0.82
		end
		if isLegNormalizedPart(sourceNormalized) then
			return 0.88
		end
		return 0.7
	end
	if sourceNormalized == "Head" then
		if isArmNormalizedPart(targetNormalized) then
			return 0.56
		end
		if isLegNormalizedPart(targetNormalized) then
			return 0.38
		end
	end
	if isArmNormalizedPart(sourceNormalized) and isArmNormalizedPart(targetNormalized) then
		return 0.58
	end
	if isLegNormalizedPart(sourceNormalized) and isLegNormalizedPart(targetNormalized) then
		return 0.62
	end
	if (isArmNormalizedPart(sourceNormalized) and isLegNormalizedPart(targetNormalized))
		or (isLegNormalizedPart(sourceNormalized) and isArmNormalizedPart(targetNormalized))
	then
		return 0.42
	end
	return 0.46
end

local function applyCrossBodyImpactReaction(character, sourceBodyPart, sourceNormalized, kickDirection, impactAlpha)
	if not character then
		return
	end
	if impactAlpha <= 0 then
		return
	end
	if not sourceBodyPart or not sourceBodyPart:IsA("BasePart") then
		return
	end

	local opposite = -kickDirection
	if opposite.Magnitude < 0.001 then
		opposite = Vector3.new(0, 0, -1)
	else
		opposite = opposite.Unit
	end

	local side = Vector3.new(-opposite.Z, 0, opposite.X)
	if side.Magnitude < 0.001 then
		side = Vector3.new(1, 0, 0)
	else
		side = side.Unit
	end

	local primaryParts = getPrimaryImpactParts(character)
	local sourcePart = primaryParts[sourceNormalized] or sourceBodyPart
	local baseKick = lerp(C.k_IMPACT_CHAIN_KICK_MIN, C.k_IMPACT_CHAIN_KICK_MAX, impactAlpha)
	local baseUp = lerp(C.k_IMPACT_CHAIN_UP_MIN, C.k_IMPACT_CHAIN_UP_MAX, impactAlpha)
	local baseSpin = lerp(C.k_IMPACT_CHAIN_SPIN_MIN, C.k_IMPACT_CHAIN_SPIN_MAX, impactAlpha)

	for targetNormalized, targetPart in pairs(primaryParts) do
		if targetPart and targetPart:IsA("BasePart") and targetPart ~= sourcePart then
			local transfer = getImpactTransferWeight(sourceNormalized, targetNormalized)
			if transfer > 0 then
				local toTarget = targetPart.Position - sourcePart.Position
				local radial = Vector3.new(toTarget.X, 0, toTarget.Z)
				local radialDir = radial.Magnitude > 0.001 and radial.Unit or side
				local jitterSign = impactRandom:NextNumber(-1, 1)
				local lateral = side * (jitterSign * C.k_IMPACT_CHAIN_LATERAL_JITTER)
				local pushDirection = (opposite * (1 - C.k_IMPACT_CHAIN_RADIAL_BLEND)) + (radialDir * C.k_IMPACT_CHAIN_RADIAL_BLEND) + lateral
				if pushDirection.Magnitude < 0.001 then
					pushDirection = opposite
				else
					pushDirection = pushDirection.Unit
				end

				local kickMagnitude = baseKick * transfer * impactRandom:NextNumber(0.88, 1.18)
				local upKick = baseUp * transfer * impactRandom:NextNumber(0.85, 1.15)
				local kickVelocity = (pushDirection * kickMagnitude) + Vector3.new(0, upKick, 0)
				if targetPart.ApplyImpulse then
					targetPart:ApplyImpulse(kickVelocity * targetPart.AssemblyMass)
				else
					targetPart.AssemblyLinearVelocity = targetPart.AssemblyLinearVelocity + kickVelocity
				end

				local spinAxis = (radialDir * 0.5) + side + (opposite * 0.2)
				if spinAxis.Magnitude < 0.001 then
					spinAxis = Vector3.new(0, 1, 0)
				else
					spinAxis = spinAxis.Unit
				end
				local spinMagnitude = baseSpin * transfer * impactRandom:NextNumber(0.9, 1.2)
				targetPart.AssemblyAngularVelocity = targetPart.AssemblyAngularVelocity + (spinAxis * spinMagnitude)
			end
		end
	end
end

local function getClosestPointOnPart(part, worldPoint)
	local localPoint = part.CFrame:PointToObjectSpace(worldPoint)
	local half = part.Size * 0.5
	local clamped = Vector3.new(
		math.clamp(localPoint.X, -half.X, half.X),
		math.clamp(localPoint.Y, -half.Y, half.Y),
		math.clamp(localPoint.Z, -half.Z, half.Z)
	)
	return part.CFrame:PointToWorldSpace(clamped)
end

local function isImpactAgainstEnvironment(character, hitPart)
	if not hitPart or not hitPart:IsA("BasePart") then
		return false
	end
	if not hitPart.Parent then
		return false
	end
	if hitPart:IsDescendantOf(character) then
		return false
	end
	if hitPart:GetAttribute("ragdoll_collider") == true then
		return false
	end
	local hitModel = hitPart:FindFirstAncestorOfClass("Model")
	if hitModel and hitModel:FindFirstChildOfClass("Humanoid") then
		return false
	end
	return true
end

local function isBreakableGlassPart(hitPart)
	if not hitPart or not hitPart:IsA("BasePart") then
		return false
	end
	if string.lower(hitPart.Name) ~= GLASS_EFFECTS.BREAK_PART_NAME then
		return false
	end
	if hitPart:GetAttribute("glass_breaking") == true then
		return false
	end
	return true
end

local function getRandomSurfacePoint(part)
	local half = part.Size * 0.5
	local axis = impactRandom:NextInteger(1, 3)
	local sign = impactRandom:NextInteger(0, 1) == 0 and -1 or 1

	local localPoint = Vector3.new(
		axis == 1 and (half.X * sign) or impactRandom:NextNumber(-half.X, half.X),
		axis == 2 and (half.Y * sign) or impactRandom:NextNumber(-half.Y, half.Y),
		axis == 3 and (half.Z * sign) or impactRandom:NextNumber(-half.Z, half.Z)
	)
	local localNormal = Vector3.new(
		axis == 1 and sign or 0,
		axis == 2 and sign or 0,
		axis == 3 and sign or 0
	)
	return part.CFrame:PointToWorldSpace(localPoint), part.CFrame:VectorToWorldSpace(localNormal).Unit
end

local function isPointInsidePart(part, worldPoint)
	if not part or not part:IsA("BasePart") then
		return false
	end
	local localPoint = part.CFrame:PointToObjectSpace(worldPoint)
	local half = part.Size * 0.5
	return math.abs(localPoint.X) <= half.X
		and math.abs(localPoint.Y) <= half.Y
		and math.abs(localPoint.Z) <= half.Z
end

local function makeGlassShardPart(color, material, impactAlpha)
	local shard = nil
	local fromTemplate = false
	local templates = getGlassShardTemplates()
	if #templates > 0 then
		local template = templates[impactRandom:NextInteger(1, #templates)]
		local clone = template and template:Clone()
		if clone and clone:IsA("BasePart") then
			shard = clone
			fromTemplate = true
		elseif clone then
			clone:Destroy()
		end
	end

	if not shard then
		local wedge = Instance.new("WedgePart")
		wedge.Name = "GlassShard"
		wedge.Material = Enum.Material.Glass
		shard = wedge
	end

	if not fromTemplate then
		local baseSize = lerp(GLASS_EFFECTS.SHARD_MIN_SIZE, GLASS_EFFECTS.SHARD_MAX_SIZE, impactAlpha)
		shard.Size = Vector3.new(
			math.max(0.08, baseSize * impactRandom:NextNumber(0.7, 1.5)),
			math.max(0.06, baseSize * impactRandom:NextNumber(0.45, 1.1)),
			math.max(0.08, baseSize * impactRandom:NextNumber(0.7, 1.5))
		)
	end
	shard.Name = "GlassShard"
	shard.Color = color
	shard.Material = material
	shard.TopSurface = Enum.SurfaceType.Smooth
	shard.BottomSurface = Enum.SurfaceType.Smooth
	shard.CastShadow = false
	return shard
end

local function placeShardWithNormal(shard, position, normal)
	local safeNormal = normal
	if safeNormal.Magnitude < 0.001 then
		safeNormal = Vector3.new(0, 1, 0)
	else
		safeNormal = safeNormal.Unit
	end
	shard.CFrame = CFrame.lookAt(position, position + safeNormal)
	shard.CFrame = shard.CFrame * CFrame.fromAxisAngle(safeNormal, impactRandom:NextNumber(0, math.pi * 2))
end

local function attachGlassShardsToBody(character, bodyPart, hitPart, impactSpeed)
	if not character or not bodyPart or not bodyPart:IsA("BasePart") then
		return
	end

	local impactAlpha = math.clamp(
		(impactSpeed - GLASS_EFFECTS.BREAK_MIN_SPEED) / math.max(1, C.k_IMPACT_DEBRIS_FULL_SPEED - GLASS_EFFECTS.BREAK_MIN_SPEED),
		0,
		1
	)
	if impactAlpha <= 0 then
		return
	end

	local count = math.floor(lerp(GLASS_EFFECTS.STICK_SHARD_MIN_COUNT, GLASS_EFFECTS.STICK_SHARD_MAX_COUNT, impactAlpha) + 0.5)
	for _ = 1, count do
		local shard = makeGlassShardPart(hitPart.Color, hitPart.Material, impactAlpha)
		shard.Anchored = false
		shard.Massless = true
		shard.CanCollide = false
		shard.CanTouch = false
		shard.CanQuery = false
		shard.Transparency = impactRandom:NextNumber(0.2, 0.45)

		local point, normal = getRandomSurfacePoint(bodyPart)
		local position = point - (normal * impactRandom:NextNumber(0.02, 0.09))
		placeShardWithNormal(shard, position, normal)
		shard.Parent = character

		local weld = Instance.new("WeldConstraint")
		weld.Name = "GlassShardWeld"
		weld.Part0 = bodyPart
		weld.Part1 = shard
		weld.Parent = shard
		Debris:AddItem(shard, GLASS_EFFECTS.SHARD_STICK_LIFETIME)
	end
end

local function spawnGlassBreakBurst(character, bodyPart, hitPart, impactSpeed)
	if not character or not bodyPart or not bodyPart:IsA("BasePart") then
		return
	end
	if not hitPart or not hitPart:IsA("BasePart") then
		return
	end

	local impactAlpha = math.clamp(
		(impactSpeed - GLASS_EFFECTS.BREAK_MIN_SPEED)
			/ math.max(1, C.k_IMPACT_DEBRIS_FULL_SPEED - GLASS_EFFECTS.BREAK_MIN_SPEED),
		0,
		1
	)
	if impactAlpha <= 0 then
		return
	end

	local count = math.floor(lerp(GLASS_EFFECTS.BREAK_SHARD_MIN_COUNT, GLASS_EFFECTS.BREAK_SHARD_MAX_COUNT, impactAlpha) + 0.5)
	local burstSpeed = lerp(GLASS_EFFECTS.BREAK_BURST_MIN, GLASS_EFFECTS.BREAK_BURST_MAX, impactAlpha)
	local contactPoint = getClosestPointOnPart(hitPart, bodyPart.Position)
	local surfaceNormal = bodyPart.Position - contactPoint
	if surfaceNormal.Magnitude < 0.001 then
		surfaceNormal = Vector3.new(0, 1, 0)
	else
		surfaceNormal = surfaceNormal.Unit
	end

	for _ = 1, count do
		local shard = makeGlassShardPart(hitPart.Color, hitPart.Material, impactAlpha)
		shard.Anchored = false
		shard.Massless = false
		shard.CanCollide = true
		shard.CanTouch = false
		shard.CanQuery = false
		shard.Transparency = impactRandom:NextNumber(0.08, 0.32)

		local spawnJitter = Vector3.new(
			impactRandom:NextNumber(-0.45, 0.45),
			impactRandom:NextNumber(-0.3, 0.35),
			impactRandom:NextNumber(-0.45, 0.45)
		)
		local spawnPosition = contactPoint + (surfaceNormal * impactRandom:NextNumber(0.16, 0.32)) + spawnJitter
		if isPointInsidePart(hitPart, spawnPosition) then
			local extraPush = math.max(hitPart.Size.X, hitPart.Size.Y, hitPart.Size.Z) * 0.12
			spawnPosition += surfaceNormal * (0.18 + extraPush)
		end
		placeShardWithNormal(shard, spawnPosition, surfaceNormal)
		shard.Parent = workspace

		local spread = Vector3.new(
			impactRandom:NextNumber(-1, 1),
			impactRandom:NextNumber(0.2, 1.2),
			impactRandom:NextNumber(-1, 1)
		)
		if spread.Magnitude < 0.001 then
			spread = Vector3.new(0, 1, 0)
		else
			spread = spread.Unit
		end

		local launchDirection = (spread + (surfaceNormal * 0.65)).Unit
		shard.AssemblyLinearVelocity = (launchDirection * burstSpeed * impactRandom:NextNumber(0.82, 1.24))
			+ (bodyPart.AssemblyLinearVelocity * 0.2)
			+ (hitPart.AssemblyLinearVelocity * 0.28)
		shard.AssemblyAngularVelocity = Vector3.new(
			impactRandom:NextNumber(-44, 44),
			impactRandom:NextNumber(-44, 44),
			impactRandom:NextNumber(-44, 44)
		)
		pcall(function()
			shard:SetNetworkOwner(nil)
		end)
		Debris:AddItem(shard, GLASS_EFFECTS.SHARD_BURST_LIFETIME)
	end
end

local function playGlassBreakSound(sourcePart)
	if not sourcePart or not sourcePart:IsA("BasePart") or not sourcePart.Parent then
		return
	end

	local sound = Instance.new("Sound")
	sound.Name = "GlassBreakSFX"
	sound.SoundId = GLASS_EFFECTS.BREAK_SOUND_ID
	sound.Volume = 1.2
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 120
	sound.Parent = sourcePart
	sound:Play()
	Debris:AddItem(sound, 4)
end

local function breakGlassOnImpact(character, bodyPart, hitPart, impactSpeed)
	if impactSpeed < GLASS_EFFECTS.BREAK_MIN_SPEED then
		return false
	end
	if not isImpactAgainstEnvironment(character, hitPart) then
		return false
	end
	if not isBreakableGlassPart(hitPart) then
		return false
	end

	hitPart:SetAttribute("glass_breaking", true)
	playGlassBreakSound(hitPart)
	spawnGlassBreakBurst(character, bodyPart, hitPart, impactSpeed)
	attachGlassShardsToBody(character, bodyPart, hitPart, impactSpeed)

	if hitPart and hitPart.Parent then
		hitPart.Transparency = 1
		hitPart.CanCollide = false
		hitPart.CanTouch = false
		hitPart.CanQuery = false
		task.defer(function()
			if hitPart and hitPart.Parent then
				hitPart:Destroy()
			end
		end)
	end
	return true
end

local function shouldSpawnImpactDebris(character, hitPart)
	return isImpactAgainstEnvironment(character, hitPart)
end

local function getImpactDebrisConfig(state)
	local settings = (state and state.physicsSettings) or DEFAULT_PHYSICS_SETTINGS
	local enabled = settings.debrisEnabled ~= false
	local mode = (typeof(settings.debrisMode) == "string") and string.lower(settings.debrisMode) or DEFAULT_PHYSICS_SETTINGS.debrisMode
	if mode == "singular cube" or mode == "single" or mode == "singular" then
		mode = "less cubes"
	end
	if mode ~= "multiple cubes" and mode ~= "less cubes" then
		mode = DEFAULT_PHYSICS_SETTINGS.debrisMode
	end

	local average = clampNumber(settings.debrisAverageCubes, 1, 12, DEFAULT_PHYSICS_SETTINGS.debrisAverageCubes)
	average = math.clamp(math.floor(average + 0.5), 1, 12)
	return enabled, mode, average
end

local function animateImpactDebrisDecay(part, lifetime)
	if not part or not part.Parent then
		return
	end
	local targetSize = Vector3.new(0.05, 0.05, 0.05)
	local tweenInfo = TweenInfo.new(lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tween = TweenService:Create(part, tweenInfo, {
		Size = targetSize,
		Transparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		if part and part.Parent then
			part:Destroy()
		end
	end)
end

local function spawnImpactDebrisBurst(state, character, bodyPart, hitPart, impactSpeed)
	if impactSpeed < C.k_IMPACT_DEBRIS_MIN_SPEED then
		return
	end
	if not bodyPart or not bodyPart:IsA("BasePart") then
		return
	end
	if not shouldSpawnImpactDebris(character, hitPart) then
		return
	end

	local debrisEnabled, debrisMode, averageCubes = getImpactDebrisConfig(state)
	if not debrisEnabled then
		return
	end

	local impactAlpha = math.clamp(
		(impactSpeed - C.k_IMPACT_DEBRIS_MIN_SPEED) / math.max(1, C.k_IMPACT_DEBRIS_FULL_SPEED - C.k_IMPACT_DEBRIS_MIN_SPEED),
		0,
		1
	)
	if impactAlpha <= 0 then
		return
	end

	local count = 0
	if debrisMode == "multiple cubes" then
		local minCount = math.max(1, averageCubes - math.max(1, math.floor(averageCubes * 0.35)))
		local maxCount = averageCubes + math.max(2, math.floor(averageCubes * 0.5))
		count = math.floor(lerp(minCount, maxCount, impactAlpha) + 0.5)
	else
		if impactAlpha < 0.58 then
			return
		end
		local strongAlpha = math.clamp((impactAlpha - 0.58) / 0.42, 0, 1)
		count = math.floor(lerp(1, 3, strongAlpha) + 0.5)
	end
	count = math.clamp(count, 1, 60)

	local minSizeStuds = 1
	local maxSizeStuds = 2
	if debrisMode == "multiple cubes" then
		maxSizeStuds = math.max(2, math.floor(lerp(2, 4, impactAlpha) + 0.5))
	else
		local strongAlpha = math.clamp((impactAlpha - 0.58) / 0.42, 0, 1)
		minSizeStuds = math.max(3, math.floor(lerp(3, 5, strongAlpha) + 0.5))
		maxSizeStuds = math.max(minSizeStuds, math.floor(lerp(5, 8, strongAlpha) + 0.5))
	end

	local contactPoint = getClosestPointOnPart(hitPart, bodyPart.Position)
	local surfaceNormal = (bodyPart.Position - contactPoint)
	if surfaceNormal.Magnitude < 0.001 then
		surfaceNormal = Vector3.new(0, 1, 0)
	else
		surfaceNormal = surfaceNormal.Unit
	end

	for _ = 1, count do
		local sizeStuds = math.floor(impactRandom:NextNumber(minSizeStuds, maxSizeStuds) + 0.5)
		sizeStuds = math.clamp(sizeStuds, 1, 10)
		local size = Vector3.new(sizeStuds, sizeStuds, sizeStuds)

		local debrisPart = Instance.new("Part")
		debrisPart.Name = "RagdollImpactDebris"
		debrisPart.Shape = Enum.PartType.Block
		debrisPart.Size = size
		if hitPart and hitPart:IsA("BasePart") then
			debrisPart.Material = hitPart.Material
			debrisPart.Color = hitPart.Color
		else
			debrisPart.Material = Enum.Material.SmoothPlastic
			debrisPart.Color = Color3.fromRGB(150, 150, 150)
		end
		debrisPart.TopSurface = Enum.SurfaceType.Smooth
		debrisPart.BottomSurface = Enum.SurfaceType.Smooth
		debrisPart.CastShadow = true
		debrisPart.CanCollide = false
		debrisPart.CanTouch = false
		debrisPart.CanQuery = false
		debrisPart.Anchored = true

		local spawnOffset = surfaceNormal * C.k_IMPACT_DEBRIS_CONTACT_OFFSET
		local jitter = Vector3.new(
			impactRandom:NextNumber(-0.35, 0.35),
			impactRandom:NextNumber(-0.2, 0.25),
			impactRandom:NextNumber(-0.35, 0.35)
		)
		local spawnPosition = contactPoint + spawnOffset + jitter
		debrisPart.CFrame = CFrame.new(spawnPosition)
		debrisPart.Parent = workspace

		animateImpactDebrisDecay(debrisPart, C.k_IMPACT_DEBRIS_LIFETIME)
	end
end

local function applyImpactPainKick(state, character, bodyPart, hitPart, impactSpeed)
	if not state or not character or not bodyPart then
		return
	end

	local impactAlpha = math.clamp(
		(impactSpeed - C.k_XRAY_IMPACT_MIN_SPEED) / math.max(1, C.k_IMPACT_TRAUMA_FULL_SPEED - C.k_XRAY_IMPACT_MIN_SPEED),
		0,
		1
	)
	if impactAlpha <= 0 then
		return
	end

	local traumaBefore = state.impactTrauma or 0
	state.impactTrauma = math.clamp(math.max(traumaBefore, impactAlpha) + (impactAlpha * 0.12), 0, 1)
	state.lastImpactAt = os.clock()

	local hitVelocity = Vector3.zero
	if hitPart and hitPart:IsA("BasePart") then
		hitVelocity = hitPart.AssemblyLinearVelocity
	end

	local relativeVelocity = bodyPart.AssemblyLinearVelocity - hitVelocity
	local kickDirection = relativeVelocity.Magnitude > 0.001 and relativeVelocity.Unit or flattenDirection(bodyPart.CFrame.LookVector)
	local normalizedHitPart = normalizeBodyPartName(bodyPart.Name)

	local painKick = lerp(C.k_IMPACT_PAIN_KICK_MIN, C.k_IMPACT_PAIN_KICK_MAX, impactAlpha)
	local downKick = lerp(C.k_IMPACT_PAIN_DOWN_KICK_MIN, C.k_IMPACT_PAIN_DOWN_KICK_MAX, impactAlpha)
	local kickVelocity = (-kickDirection * painKick) + Vector3.new(0, -downKick, 0)
	if bodyPart.ApplyImpulse then
		bodyPart:ApplyImpulse(kickVelocity * bodyPart.AssemblyMass)
	else
		bodyPart.AssemblyLinearVelocity = bodyPart.AssemblyLinearVelocity + kickVelocity
	end

	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if torso and torso:IsA("BasePart") and torso ~= bodyPart then
		local torsoKick = (-kickDirection * (painKick * 0.45)) + Vector3.new(0, -(downKick * 0.35), 0)
		if torso.ApplyImpulse then
			torso:ApplyImpulse(torsoKick * torso.AssemblyMass)
		else
			torso.AssemblyLinearVelocity = torso.AssemblyLinearVelocity + torsoKick
		end
	end

	local source = (torso and torso:IsA("BasePart")) and torso or state.rootPart
	if source and source:IsA("BasePart") then
		local side = Vector3.new(-kickDirection.Z, 0, kickDirection.X)
		if side.Magnitude < 0.001 then
			side = Vector3.new(1, 0, 0)
		end
		side = side.Unit

		local painSpin = lerp(C.k_IMPACT_PAIN_SPIN_MIN, C.k_IMPACT_PAIN_SPIN_MAX, impactAlpha)
		source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (side * painSpin)
	end

	local forcedTuckDuration = lerp(0.08, 0.34, impactAlpha)
	state.forceAirTuckUntil = math.max(state.forceAirTuckUntil or 0, os.clock() + forcedTuckDuration)

	applyCrossBodyImpactReaction(character, bodyPart, normalizedHitPart, kickDirection, impactAlpha)

	if normalizedHitPart == "Torso" then
		-- torso-only heavy hits should feel more punishing for limbs.
		state.impactTrauma = math.clamp((state.impactTrauma or 0) + (impactAlpha * 0.15), 0, 1)
	end
end

local configureSocket

local function getSocketJointName(socket)
	if not socket then
		return ""
	end
	local jointName = socket:GetAttribute("JointName")
	if typeof(jointName) == "string" and jointName ~= "" then
		return jointName
	end
	local fromName = string.match(socket.Name or "", "^RagdollSocket_(.+)$")
	if typeof(fromName) == "string" then
		return fromName
	end
	return ""
end

local function getJointTokensForBodyPart(normalizedPartName)
	if normalizedPartName == "Head" then
		return { "Neck" }
	end
	if normalizedPartName == "Torso" then
		return { "Neck", "Shoulder", "Hip" }
	end
	if normalizedPartName == "Right Arm" then
		return { "Right Shoulder", "RightShoulder" }
	end
	if normalizedPartName == "Left Arm" then
		return { "Left Shoulder", "LeftShoulder" }
	end
	if normalizedPartName == "Right Leg" then
		return { "Right Hip", "RightHip" }
	end
	if normalizedPartName == "Left Leg" then
		return { "Left Hip", "LeftHip" }
	end
	return {}
end

local function socketTouchesBodyPart(socket, bodyPart)
	if not socket or not bodyPart then
		return false
	end
	local attachment0 = socket.Attachment0
	local attachment1 = socket.Attachment1
	return (attachment0 and attachment0.Parent == bodyPart) or (attachment1 and attachment1.Parent == bodyPart)
end

local function getImpactSocketsForPart(state, bodyPart)
	local results = {}
	if not state or type(state.constraints) ~= "table" then
		return results
	end
	local normalizedPartName = normalizeBodyPartName(bodyPart.Name)
	local tokens = getJointTokensForBodyPart(normalizedPartName)

	for _, constraint in ipairs(state.constraints) do
		if constraint and constraint.Parent and constraint:IsA("BallSocketConstraint") then
			local matched = socketTouchesBodyPart(constraint, bodyPart)
			if not matched and #tokens > 0 then
				local jointName = getSocketJointName(constraint)
				for _, token in ipairs(tokens) do
					if string.find(jointName, token, 1, true) then
						matched = true
						break
					end
				end
			end
			if matched then
				table.insert(results, constraint)
			end
		end
	end

	return results
end

local function applyImpactJointDamage(state, bodyPart, impactSpeed)
	if not state or not bodyPart then
		return
	end
	if type(state.jointDamageBySocket) ~= "table" then
		state.jointDamageBySocket = {}
	end
	if type(state.jointBrokenSockets) ~= "table" then
		state.jointBrokenSockets = {}
	end
	if impactSpeed < C.k_JOINT_BREAK_MIN_SPEED then
		return
	end

	local sockets = getImpactSocketsForPart(state, bodyPart)
	if #sockets == 0 then
		return
	end

	local damageAlpha = math.clamp(
		(impactSpeed - C.k_JOINT_BREAK_MIN_SPEED) / math.max(1, C.k_JOINT_DAMAGE_FULL_SPEED - C.k_JOINT_BREAK_MIN_SPEED),
		0,
		1
	)
	if damageAlpha <= 0 then
		return
	end

	local breakAlpha = math.clamp(
		(impactSpeed - C.k_JOINT_BREAK_MIN_SPEED) / math.max(1, C.k_JOINT_BREAK_MAX_SPEED - C.k_JOINT_BREAK_MIN_SPEED),
		0,
		1
	)

	for _, socket in ipairs(sockets) do
		local currentDamage = (state.jointDamageBySocket and state.jointDamageBySocket[socket]) or 0
		local speedWeightedIncrement = (damageAlpha ^ 1.8) * 0.22
		local nextDamage = math.clamp(currentDamage + speedWeightedIncrement, 0, C.k_JOINT_DAMAGE_MAX)
		state.jointDamageBySocket[socket] = nextDamage

		if state.jointBrokenSockets[socket] ~= true then
			local structuralAlpha = math.clamp((nextDamage - 0.58) / 0.42, 0, 1)
			if breakAlpha > 0 and structuralAlpha > 0 then
				local chanceAlpha = breakAlpha * structuralAlpha
				local breakChance = lerp(C.k_JOINT_BREAK_BASE_CHANCE, C.k_JOINT_BREAK_MAX_CHANCE, chanceAlpha)
				if impactRandom:NextNumber() <= breakChance then
					state.jointBrokenSockets[socket] = true
					state.jointDamageBySocket[socket] = C.k_JOINT_DAMAGE_MAX
				end
			end
		end

		configureSocket(socket, getSocketJointName(socket), state)
	end
end

local function getCachedRagdollBodyParts(character, state)
	if not state then
		return nil
	end

	if type(state.bodyParts) ~= "table" then
		state.bodyParts = {}
	end

	local bodyParts = state.bodyParts
	local writeIndex = 1
	for readIndex = 1, #bodyParts do
		local part = bodyParts[readIndex]
		if part and part.Parent and part:IsA("BasePart") and isCharacterBodyPart(character, part) then
			bodyParts[writeIndex] = part
			writeIndex += 1
		end
	end

	for trimIndex = #bodyParts, writeIndex, -1 do
		bodyParts[trimIndex] = nil
	end

	return bodyParts
end

local function bindXRayImpactConnections(character, state)
	disconnectConnections(state.xrayImpactConnections)

	state.xrayImpactConnections = {}
	state.xrayImpactAtByPart = {}

	local bodyParts = getCachedRagdollBodyParts(character, state)
	if not bodyParts then
		return
	end

	for _, bodyPart in ipairs(bodyParts) do
		if bodyPart.Name ~= "HumanoidRootPart" then
			local connection = bodyPart.Touched:Connect(function(hit)
				if ragdollStates[character] ~= state then
					return
				end
				if not hit or not hit.Parent then
					return
				end
				if hit:IsDescendantOf(character) then
					return
				end
				if hit:GetAttribute("ragdoll_collider") == true then
					return
				end

				local speed = getImpactSpeed(bodyPart, hit)
				local now = os.clock()
				if state.impactArmed ~= true then
					local armAfter = state.impactArmedAfter or 0
					if now < armAfter then
						return
					end
					local armSpeed = state.impactArmSpeed or RAGDOLL_ENTRY_ARM_SPEED_MIN
					if speed < armSpeed then
						return
					end
					state.impactArmed = true
				end

				if speed < C.k_JOINT_BREAK_MIN_SPEED then
					return
				end

				local last = state.xrayImpactAtByPart[bodyPart] or 0
				if (now - last) < C.k_XRAY_IMPACT_PART_COOLDOWN then
					return
				end
				state.xrayImpactAtByPart[bodyPart] = now

				local canRunImpactEffects = speed >= C.k_XRAY_IMPACT_MIN_SPEED

				if canRunImpactEffects then
					local glassBroken = breakGlassOnImpact(character, bodyPart, hit, speed)
					if not glassBroken then
						spawnImpactDebrisBurst(state, character, bodyPart, hit, speed)
					end
					playXRayImpactSound(character, state, bodyPart)
					applyImpactPainKick(state, character, bodyPart, hit, speed)
					if state.xrayEnabled == true then
						applyXRayImpactOverlay(character, state, bodyPart)
					end
				end
				applyImpactJointDamage(state, bodyPart, speed)
			end)
			table.insert(state.xrayImpactConnections, connection)
		end
	end
end

local JOINT_LIMITS_BY_NAME = {
	Neck = { upper = 55, twistLower = -55, twistUpper = 55 },
	["Left Shoulder"] = { upper = 130, twistLower = -120, twistUpper = 120 },
	["Right Shoulder"] = { upper = 130, twistLower = -120, twistUpper = 120 },
	LeftShoulder = { upper = 130, twistLower = -120, twistUpper = 120 },
	RightShoulder = { upper = 130, twistLower = -120, twistUpper = 120 },
	["Left Hip"] = { upper = 115, twistLower = -95, twistUpper = 95 },
	["Right Hip"] = { upper = 115, twistLower = -95, twistUpper = 95 },
	LeftHip = { upper = 115, twistLower = -95, twistUpper = 95 },
	RightHip = { upper = 115, twistLower = -95, twistUpper = 95 },
}

local function isShoulderOrHipJoint(jointName)
	if typeof(jointName) ~= "string" then
		return false
	end
	return string.find(jointName, "Shoulder", 1, true) ~= nil
		or string.find(jointName, "Hip", 1, true) ~= nil
end

local function isShoulderJoint(jointName)
	return typeof(jointName) == "string" and string.find(jointName, "Shoulder", 1, true) ~= nil
end

local function isHipJoint(jointName)
	return typeof(jointName) == "string" and string.find(jointName, "Hip", 1, true) ~= nil
end

local function getJointAttachmentOffsets(jointName)
	local offset0 = CFrame.identity
	local offset1 = CFrame.identity

	-- keep default motor offsets; aggressive offset edits can lift torso unnaturally.
	if jointName == "Left Shoulder" or jointName == "LeftShoulder" then
		offset0 = CFrame.identity
		offset1 = CFrame.identity
	elseif jointName == "Right Shoulder" or jointName == "RightShoulder" then
		offset0 = CFrame.identity
		offset1 = CFrame.identity
	elseif jointName == "Left Hip" or jointName == "LeftHip" then
		offset0 = CFrame.identity
		offset1 = CFrame.identity
	elseif jointName == "Right Hip" or jointName == "RightHip" then
		offset0 = CFrame.identity
		offset1 = CFrame.identity
	end

	return offset0, offset1
end

local function getJointStrength(jointName, settings)
	local baseStrength = settings.stiffness / 100

	if jointName == "Neck" then
		-- stronger neck response so the head does not flop too easily
		return math.clamp(baseStrength * 1.25, 0, 1)
	end
	if isShoulderJoint(jointName) then
		return math.clamp(baseStrength * 1.06, 0, 1)
	end
	if isHipJoint(jointName) then
		return math.clamp(baseStrength * 1.08, 0, 1)
	end
	return math.clamp(baseStrength, 0, 1)
end

local function getStiffenAlpha(state)
	if not state or state.stiffenHeld ~= true then
		return 0
	end
	local percent = state.stiffPercent
	if typeof(percent) ~= "number" or percent ~= percent then
		return 0
	end
	return math.clamp(percent / 100, 0, 1)
end

local function getSocketLimits(jointName, state)
	local settings = state.physicsSettings or DEFAULT_PHYSICS_SETTINGS
	local strength = getJointStrength(jointName, settings)
	-- no-self-collision mode should stay looser.
	if state.selfCollisions == false then
		strength = math.max(0, strength - 0.15)
	end
	local stiffAlpha = getStiffenAlpha(state)
	if stiffAlpha > 0 then
		strength = lerp(strength, 1, stiffAlpha)
	end
	local trauma = state.impactTrauma or 0
	if trauma > 0 then
		strength = math.max(0, strength * (1 - (trauma * 0.6)))
	end

	local looseUpper = 130
	local tightUpper = 45
	local looseTwist = 120
	local tightTwist = 35

	if jointName == "Neck" then
		looseUpper = 105
		tightUpper = 22
		looseTwist = 110
		tightTwist = 25
	elseif isShoulderJoint(jointName) then
		looseUpper = 178
		tightUpper = 95
		looseTwist = 175
		tightTwist = 70
	elseif isHipJoint(jointName) then
		looseUpper = 135
		tightUpper = 50
		looseTwist = 120
		tightTwist = 45
	end

	local upper = lerp(looseUpper, tightUpper, strength)
	local twistAbs = lerp(looseTwist, tightTwist, strength)
	local hardLockAlpha = math.clamp((stiffAlpha - 0.6) / 0.4, 0, 1)
	if hardLockAlpha > 0 then
		local hardUpper = 0.35
		local hardTwist = 0.35
		if jointName == "Neck" then
			hardUpper = 0.22
			hardTwist = 0.22
		end
		upper = lerp(upper, hardUpper, hardLockAlpha)
		twistAbs = lerp(twistAbs, hardTwist, hardLockAlpha)
	end
	if stiffAlpha >= STIFF_FREEZE_THRESHOLD then
		upper = 0.05
		twistAbs = 0.05
	end
	return upper, -twistAbs, twistAbs, strength
end

configureSocket = function(socket, jointName, state)
	local shoulderJoint = isShoulderJoint(jointName)
	local hipJoint = isHipJoint(jointName)
	local neckJoint = jointName == "Neck"
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true

	local upper, twistLower, twistUpper, strength = getSocketLimits(jointName, state)

	local settings = state.physicsSettings or DEFAULT_PHYSICS_SETTINGS
	local damping = settings.damping / 100
	local torqueMin = 2
	local torqueMax = 140

	if neckJoint then
		torqueMin = 4
		torqueMax = 220
	elseif shoulderJoint then
		torqueMin = 1
		torqueMax = 130
	elseif hipJoint then
		torqueMin = 3
		torqueMax = 190
	end

	local response = math.clamp(strength, 0, 1) ^ 1.8
	local dampingScale = lerp(0.4, 2.2, damping)
	local torque = lerp(torqueMin, torqueMax, response) * dampingScale
	local stiffAlpha = getStiffenAlpha(state)
	if stiffAlpha > 0 then
		local stiffTorqueBoost = lerp(1, neckJoint and 32 or 28, stiffAlpha ^ 1.1)
		torque *= stiffTorqueBoost
	end

	if state.selfCollisions == false then
		torque *= 0.86
	end

	local jointDamage = 0
	if state.jointDamageBySocket then
		jointDamage = state.jointDamageBySocket[socket] or 0
	end
	local broken = state.jointBrokenSockets and state.jointBrokenSockets[socket] == true
	if jointDamage > 0 then
		local loosen = math.clamp(jointDamage, 0, 1)
		local looseUpperTarget = neckJoint and 175 or 179
		local looseTwistTarget = neckJoint and 170 or 179
		if broken then
			-- broken bones: still loose, but keep realistic limits so limbs/head don't clip deep into geometry.
			if neckJoint then
				looseUpperTarget = 122
				looseTwistTarget = 108
			elseif hipJoint then
				looseUpperTarget = 148
				looseTwistTarget = 126
			else
				looseUpperTarget = 166
				looseTwistTarget = 152
			end
		end

		upper = lerp(upper, looseUpperTarget, loosen)
		local twistAbs = math.max(math.abs(twistLower), math.abs(twistUpper))
		twistAbs = lerp(twistAbs, looseTwistTarget, loosen)
		twistLower = -twistAbs
		twistUpper = twistAbs

		local torqueFactor = lerp(1, broken and 0.06 or 0.02, loosen)
		torque *= torqueFactor
		socket.Restitution = lerp(0, 0.24, loosen)
	else
		socket.Restitution = 0
	end

	if broken then
		socket.LimitsEnabled = true
		socket.TwistLimitsEnabled = true
		socket.Restitution = math.max(socket.Restitution, 0.22)
	end

	local trauma = state.impactTrauma or 0
	if trauma > 0 then
		local loosenAlpha = math.clamp(trauma * C.k_IMPACT_TRAUMA_SOCKET_LOOSEN, 0, 1)
		local traumaUpperTarget = neckJoint and 165 or 179
		local traumaTwistTarget = neckJoint and 155 or 179
		upper = lerp(upper, traumaUpperTarget, loosenAlpha)
		local twistAbs = math.max(math.abs(twistLower), math.abs(twistUpper))
		twistAbs = lerp(twistAbs, traumaTwistTarget, loosenAlpha)
		twistLower = -twistAbs
		twistUpper = twistAbs

		local traumaTorqueFactor = lerp(1, C.k_IMPACT_TRAUMA_TORQUE_MIN_FACTOR, trauma)
		torque *= traumaTorqueFactor
		socket.Restitution = math.max(socket.Restitution, lerp(0, 0.18, trauma))
	end

	if socket.LimitsEnabled then
		socket.UpperAngle = upper
		socket.TwistLowerAngle = twistLower
		socket.TwistUpperAngle = twistUpper
	end

	socket.MaxFrictionTorque = torque
end

local function isRootMotor(motor, rootPart)
	if not motor or not motor:IsA("Motor6D") then
		return false
	end
	if motor.Name == "RootJoint" or motor.Name == "Root Joint" then
		return true
	end
	if rootPart and (motor.Part0 == rootPart or motor.Part1 == rootPart) then
		return true
	end
	return (motor.Part0 and motor.Part0.Name == "HumanoidRootPart")
		or (motor.Part1 and motor.Part1.Name == "HumanoidRootPart")
end

local function setHumanoidRagdollState(humanoid, enabled, allowMoveWhileRagdolled)
	if not humanoid or not humanoid.Parent then
		return
	end

	if enabled then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		-- always keep true ragdoll state; move assist is handled via impulses.
		humanoid.AutoRotate = false
		humanoid.PlatformStand = true
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	else
		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
		humanoid.PlatformStand = false
		humanoid.AutoRotate = true
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function getTorsoPart(character)
	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if torso and torso:IsA("BasePart") then
		return torso
	end
	return nil
end

local function updateRagdollMoveConstraint(state, character)
	if not state then
		return
	end

	if state.moveConstraint and state.moveConstraint.Parent then
		state.moveConstraint:Destroy()
	end
	state.moveConstraint = nil
end

local function applyRagdollMoveAssist(state, character, dt)
	if state.moveWhileRagdolled ~= true then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale <= 0.001 then
		return
	end
	local intensityPercent = clampNumber(
		state.moveIntensity,
		RAGDOLL_MOVE_INTENSITY_MIN,
		RAGDOLL_MOVE_INTENSITY_MAX,
		RAGDOLL_MOVE_INTENSITY_DEFAULT
	)
	local intensityScale = math.max(0, (intensityPercent / 100) * presetScale)
	if intensityScale <= 0.001 then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)
	local trauma = state.impactTrauma or 0
	local assistScale = (1 - (stiffAlpha * 0.95)) * (1 - (trauma * C.k_IMPACT_TRAUMA_CONTROL_LOSS))
	if assistScale <= 0.001 then
		return
	end

	local humanoid = state.humanoid
	if not humanoid or not humanoid.Parent or humanoid.Health <= 0 then
		return
	end

	local moveDir = humanoid.MoveDirection
	if moveDir.Magnitude < 0.05 then
		return
	end

	local torso = getTorsoPart(character)
	local rootPart = state.rootPart
	local targetPart = torso or rootPart
	if not targetPart or not targetPart.Parent or not targetPart:IsA("BasePart") then
		return
	end

	local horizontalDir = Vector3.new(moveDir.X, 0, moveDir.Z)
	if horizontalDir.Magnitude < 0.01 then
		return
	end
	horizontalDir = horizontalDir.Unit

	local targetAssistSpeed = math.max(0, RAGDOLL_MOVE_INTENSITY_BASE_SPEED * intensityScale)
	if targetAssistSpeed <= 0.01 then
		return
	end

	local horizontalVel = Vector3.new(targetPart.AssemblyLinearVelocity.X, 0, targetPart.AssemblyLinearVelocity.Z)
	if horizontalVel.Magnitude >= targetAssistSpeed then
		return
	end

	local speedAlpha = math.clamp(targetAssistSpeed / math.max(1, C.k_RAGDOLL_MOVE_ASSIST_MAX_SPEED), 0, 1)
	local accelMagnitude = lerp(C.k_RAGDOLL_MOVE_ASSIST_ACCEL * 0.25, C.k_RAGDOLL_MOVE_ASSIST_ACCEL, speedAlpha)
	local upAssistScale = math.max(0, 1 - (stiffAlpha * 2.2))
	local upAccel = lerp(C.k_RAGDOLL_MOVE_ASSIST_UP_ACCEL * 0.25, C.k_RAGDOLL_MOVE_ASSIST_UP_ACCEL, speedAlpha) * upAssistScale
	local accel = (horizontalDir * (accelMagnitude * assistScale))
		+ Vector3.new(0, upAccel * assistScale, 0)
	local impulse = accel * targetPart.AssemblyMass * math.max(dt, 1 / 240)
	if targetPart.ApplyImpulse then
		targetPart:ApplyImpulse(impulse)
	else
		targetPart.AssemblyLinearVelocity = targetPart.AssemblyLinearVelocity + (accel * math.max(dt, 1 / 240))
	end
end

local function addLinearKick(part, velocity)
	if not part or not part:IsA("BasePart") then
		return
	end
	if part.ApplyImpulse then
		part:ApplyImpulse(velocity * part.AssemblyMass)
	else
		part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + velocity
	end
end

local function getRagdollSourcePart(state, character)
	local torso = getTorsoPart(character)
	if torso and torso.Parent then
		return torso
	end
	local root = state and state.rootPart
	if root and root.Parent and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function isRagdollAirborne(state, character, sourcePart)
	local humanoid = state and state.humanoid
	if humanoid and humanoid.Parent and humanoid.FloorMaterial ~= Enum.Material.Air then
		return false
	end

	local source = sourcePart or getRagdollSourcePart(state, character)
	if not source then
		return false
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true

	local origin = source.Position + Vector3.new(0, AIR_TUCK_RAYCAST_HEIGHT, 0)
	local ray = workspace:Raycast(origin, Vector3.new(0, -AIR_TUCK_RAYCAST_LENGTH, 0), params)
	if not ray then
		return true
	end
	local distance = (origin - ray.Position).Magnitude
	return distance >= AIR_TUCK_MIN_AIR_DISTANCE
end

local function updateEdgeFallSoundState(state, character, sourcePart)
	local source = sourcePart or getRagdollSourcePart(state, character)
	if not source then
		return
	end

	local airborneNow = isRagdollAirborne(state, character, source)
	local airbornePrev = state.wasAirborne == true
	if not airborneNow then
		state.edgeFallStartY = source.Position.Y
		state.edgeFallPlayed = false
		state.wasAirborne = false
		return
	end

	if not airbornePrev then
		state.edgeFallStartY = source.Position.Y
		state.edgeFallPlayed = false
	end

	-- "2do sonido" del funny mode: solo cuando funny mode esta activo.
	if state.metalPipeMode ~= true then
		state.wasAirborne = airborneNow
		return
	end

	-- solo una vez por caida.
	if state.edgeFallPlayed == true then
		state.wasAirborne = airborneNow
		return
	end

	-- debe ser una caida real (mas de 5 studs).
	local startY = state.edgeFallStartY or source.Position.Y
	local dropHeight = startY - source.Position.Y
	if dropHeight < 5 then
		state.wasAirborne = airborneNow
		return
	end

	if source.AssemblyLinearVelocity.Y <= -EDGE_FALL_MIN_DOWN_SPEED then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		params.RespectCanCollide = true

		local origin = source.Position + Vector3.new(0, EDGE_FALL_RAYCAST_UP, 0)
		local hasGroundAt = function(testOrigin)
			return workspace:Raycast(testOrigin, Vector3.new(0, -EDGE_FALL_RAYCAST_DOWN, 0), params) ~= nil
		end

		local nearEdge = false
		if not hasGroundAt(origin) then
			local r = EDGE_FALL_SIDE_CHECK_RADIUS
			nearEdge = hasGroundAt(origin + Vector3.new(r, 0, 0))
				or hasGroundAt(origin + Vector3.new(-r, 0, 0))
				or hasGroundAt(origin + Vector3.new(0, 0, r))
				or hasGroundAt(origin + Vector3.new(0, 0, -r))
		end

		if nearEdge then
			local now = os.clock()
			local lastAt = state.lastEdgeFallSoundAt or 0
			if (now - lastAt) >= EDGE_FALL_SOUND_COOLDOWN then
				state.lastEdgeFallSoundAt = now
				state.edgeFallPlayed = true

				local sound = Instance.new("Sound")
				sound.Name = "EdgeFall"
				sound.SoundId = EDGE_FALL_SOUND_ID
				sound.Volume = 1
				sound.RollOffMode = Enum.RollOffMode.InverseTapered
				sound.RollOffMinDistance = 8
				sound.RollOffMaxDistance = 140
				sound.Parent = source
				sound:Play()
				Debris:AddItem(sound, 4)
			end
		end
	end

	state.wasAirborne = airborneNow
end

local function updateFallingWindSound(state, character, sourcePart, dt)
	local clearWind = function()
		if state.fallWindTween then
			state.fallWindTween:Cancel()
			state.fallWindTween = nil
		end
		if state.fallWindSound and state.fallWindSound.Parent then
			state.fallWindSound:Destroy()
		end
		state.fallWindSound = nil
		state.fallWindActive = false
	end

	local source = sourcePart or getRagdollSourcePart(state, character)
	if not source or not source.Parent then
		clearWind()
		return
	end

	local falling = isRagdollAirborne(state, character, source)
		and source.AssemblyLinearVelocity.Y <= -C.k_FALL_WIND_MIN_DOWN_SPEED

	local sound = state.fallWindSound
	if not (sound and sound.Parent) then
		sound = Instance.new("Sound")
		sound.Name = "RagdollFallWind"
		sound.SoundId = C.k_FALL_WIND_SOUND_ID
		sound.Looped = true
		sound.Volume = 0
		sound.PlaybackSpeed = C.k_FALL_WIND_PITCH_MIN
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 8
		sound.RollOffMaxDistance = 220
		sound.Parent = source
		state.fallWindSound = sound
		state.fallWindActive = false
	elseif sound.Parent ~= source then
		sound.Parent = source
	end

	if not sound then
		return
	end

	if not falling then
		if state.fallWindActive == true then
			state.fallWindActive = false
			if state.fallWindTween then
				state.fallWindTween:Cancel()
				state.fallWindTween = nil
			end
			sound.Volume = 0
			sound.PlaybackSpeed = C.k_FALL_WIND_PITCH_MIN
			sound:Stop()
			sound.TimePosition = 0
		end
		return
	end

	local downSpeed = -source.AssemblyLinearVelocity.Y
	local speedAlpha = math.clamp(
		(downSpeed - C.k_FALL_WIND_MIN_DOWN_SPEED) / math.max(1, C.k_FALL_WIND_FULL_DOWN_SPEED - C.k_FALL_WIND_MIN_DOWN_SPEED),
		0,
		1
	)
	local targetVolume = lerp(C.k_FALL_WIND_VOLUME_MIN, C.k_FALL_WIND_VOLUME_MAX, speedAlpha)
	local targetPitch = lerp(C.k_FALL_WIND_PITCH_MIN, C.k_FALL_WIND_PITCH_MAX, speedAlpha)

	if not sound.IsPlaying then
		sound:Play()
	end

	if state.fallWindActive ~= true then
		state.fallWindActive = true
		if state.fallWindTween then
			state.fallWindTween:Cancel()
			state.fallWindTween = nil
		end

		local fadeIn = TweenService:Create(sound, TweenInfo.new(C.k_FALL_WIND_FADE_IN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Volume = targetVolume,
			PlaybackSpeed = targetPitch,
		})
		state.fallWindTween = fadeIn
		fadeIn:Play()
		fadeIn.Completed:Connect(function(playbackState)
			if state.fallWindTween ~= fadeIn then
				return
			end
			if playbackState ~= Enum.PlaybackState.Cancelled then
				state.fallWindTween = nil
			end
		end)
		return
	end

	local step = math.max(dt, 1 / 240)
	local alpha = 1 - math.exp(-C.k_FALL_WIND_ACTIVE_RESPONSE * step)
	sound.Volume = sound.Volume + ((targetVolume - sound.Volume) * alpha)
	sound.PlaybackSpeed = sound.PlaybackSpeed + ((targetPitch - sound.PlaybackSpeed) * alpha)
end

local function pullPartToward(part, targetPosition, pullStrength, step, upwardPullScale)
	if not part or not part.Parent or not part:IsA("BasePart") then
		return
	end
	local delta = targetPosition - part.Position
	if delta.Y > 0 then
		local clampedScale = math.clamp(upwardPullScale or 1, 0, 3)
		delta = Vector3.new(delta.X, delta.Y * clampedScale, delta.Z)
	end
	local distance = delta.Magnitude
	if distance < 0.01 then
		return
	end
	addLinearKick(part, delta.Unit * pullStrength * step)
end

local function applyFallingArmRaiseMotion(state, character, dt)
	if not state then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale < 0.9 then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)
	if stiffAlpha >= STIFF_FREEZE_THRESHOLD then
		return
	end

	local source = getRagdollSourcePart(state, character)
	if not source then
		return
	end
	if not isRagdollAirborne(state, character, source) then
		return
	end
	if source.AssemblyLinearVelocity.Y > -FALL_ARM_RAISE_MIN_DOWN_SPEED then
		return
	end

	local leftArm = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm")
	local rightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm")
	local leftLeg = character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftUpperLeg")
	local rightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightUpperLeg")
	local head = character:FindFirstChild("Head")
	if not leftArm and not rightArm and not leftLeg and not rightLeg and not head then
		return
	end

	local step = math.max(dt, 1 / 240)
	local right = source.CFrame.RightVector
	if right.Magnitude < 0.001 then
		right = Vector3.new(1, 0, 0)
	end
	right = right.Unit

	local baseTarget = source.Position + Vector3.new(0, FALL_ARM_RAISE_HEIGHT, 0)
	local armPull = FALL_ARM_RAISE_PULL * math.clamp(1 - (stiffAlpha * 0.55), 0.25, 1)
	local legTarget = source.Position + Vector3.new(0, FALL_LEG_RAISE_HEIGHT, 0)
	local legPull = FALL_LEG_RAISE_PULL * math.clamp(1 - (stiffAlpha * 0.5), 0.22, 1)
	local headTarget = source.Position + Vector3.new(0, FALL_HEAD_RAISE_HEIGHT, 0)
	local headPull = FALL_HEAD_RAISE_PULL * math.clamp(1 - (stiffAlpha * 0.45), 0.28, 1)

	pullPartToward(leftArm, baseTarget - (right * FALL_ARM_RAISE_SIDE_OFFSET), armPull, step, FALL_ARM_RAISE_UPWARD_SCALE)
	pullPartToward(rightArm, baseTarget + (right * FALL_ARM_RAISE_SIDE_OFFSET), armPull, step, FALL_ARM_RAISE_UPWARD_SCALE)
	pullPartToward(leftLeg, legTarget - (right * FALL_LEG_RAISE_SIDE_OFFSET), legPull, step, FALL_ARM_RAISE_UPWARD_SCALE)
	pullPartToward(rightLeg, legTarget + (right * FALL_LEG_RAISE_SIDE_OFFSET), legPull, step, FALL_ARM_RAISE_UPWARD_SCALE)
	pullPartToward(head, headTarget, headPull, step, FALL_ARM_RAISE_UPWARD_SCALE)

	local extraLift = FALL_RAISE_EXTRA_LIFT * step
	addLinearKick(leftArm, Vector3.new(0, extraLift, 0))
	addLinearKick(rightArm, Vector3.new(0, extraLift, 0))
	addLinearKick(leftLeg, Vector3.new(0, extraLift * 0.72, 0))
	addLinearKick(rightLeg, Vector3.new(0, extraLift * 0.72, 0))
	addLinearKick(head, Vector3.new(0, extraLift * 0.58, 0))
end

local function applyAirTuckMotion(state, character, dt)
	if not state then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale < 0.9 then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)
	if stiffAlpha >= STIFF_FREEZE_THRESHOLD then
		return
	end
	-- while stiffening, skip air-tuck pulls to avoid accidental lift/float.
	if stiffAlpha > 0.05 then
		return
	end

	local source = getRagdollSourcePart(state, character)
	if not source then
		return
	end

	local now = os.clock()
	local forcedTuck = now < (state.forceAirTuckUntil or 0)
	local airborne = isRagdollAirborne(state, character, source)
	if not airborne and not forcedTuck then
		return
	end
	local speed = source.AssemblyLinearVelocity.Magnitude
	if not forcedTuck and speed < AIR_TUCK_MIN_SPEED then
		return
	end

	local step = math.max(dt, 1 / 240)
	local forward = flattenDirection(source.CFrame.LookVector)
	local right = Vector3.new(-forward.Z, 0, forward.X)
	if right.Magnitude < 0.001 then
		right = Vector3.new(1, 0, 0)
	end
	right = right.Unit

	local tuckScale = forcedTuck and 1.15 or math.clamp(speed / 28, 0.55, 1)
	local torsoCenter = source.Position + (forward * 0.2) + Vector3.new(0, 0.25, 0)
	local headCenter = source.Position + (forward * 0.32) + Vector3.new(0, 0.85, 0)
	local legCenter = source.Position + (forward * 0.46) + Vector3.new(0, -0.36, 0)

	local leftArm = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm")
	local rightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm")
	local leftLeg = character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftUpperLeg")
	local rightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightUpperLeg")
	local head = character:FindFirstChild("Head")

	pullPartToward(leftArm, headCenter - (right * 0.28), AIR_TUCK_ARM_PULL * tuckScale, step, AIR_TUCK_UPWARD_PULL_SCALE)
	pullPartToward(rightArm, headCenter + (right * 0.28), AIR_TUCK_ARM_PULL * tuckScale, step, AIR_TUCK_UPWARD_PULL_SCALE)
	pullPartToward(leftLeg, legCenter - (right * 0.24), AIR_TUCK_LEG_PULL * tuckScale, step, AIR_TUCK_UPWARD_PULL_SCALE)
	pullPartToward(rightLeg, legCenter + (right * 0.24), AIR_TUCK_LEG_PULL * tuckScale, step, AIR_TUCK_UPWARD_PULL_SCALE)
	pullPartToward(head, torsoCenter + Vector3.new(0, 0.18, 0), AIR_TUCK_HEAD_PULL * tuckScale, step, AIR_TUCK_UPWARD_PULL_SCALE)

	local rollSpin = AIR_TUCK_ROLL_SPIN * tuckScale
	source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (right * rollSpin * step * 8)
	addLinearKick(source, Vector3.new(0, -(AIR_TUCK_DOWN_BIAS * tuckScale * step), 0))
end

local function shouldCollapseOnQuickCancel(state, character)
	if not state then
		return false
	end
	local source = getRagdollSourcePart(state, character)
	if not source then
		return false
	end

	local linearSpeed = source.AssemblyLinearVelocity.Magnitude
	local angularSpeed = source.AssemblyAngularVelocity.Magnitude
	local elapsed = os.clock() - (state.ragdollEnabledAt or state.rollStartedAt or os.clock())
	local quickCancel = elapsed <= QUICK_CANCEL_COLLAPSE_WINDOW

	if quickCancel and (linearSpeed >= QUICK_CANCEL_COLLAPSE_MIN_SPEED or angularSpeed >= QUICK_CANCEL_COLLAPSE_MIN_ANGULAR_SPEED) then
		return true
	end
	if isRagdollAirborne(state, character, source) and linearSpeed >= (QUICK_CANCEL_COLLAPSE_MIN_SPEED * 1.75) then
		return true
	end
	return false
end

local function applyQuickCancelCollapseKick(state, character)
	local source = getRagdollSourcePart(state, character)
	if not source then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale <= 0.001 then
		return
	end

	local now = os.clock()
	local horizontalVel = Vector3.new(source.AssemblyLinearVelocity.X, 0, source.AssemblyLinearVelocity.Z)
	local forward = horizontalVel.Magnitude > 1 and horizontalVel.Unit or flattenDirection(source.CFrame.LookVector)
	local side = Vector3.new(-forward.Z, 0, forward.X)
	if side.Magnitude < 0.001 then
		side = Vector3.new(1, 0, 0)
	end
	side = side.Unit

	addLinearKick(source, ((forward * QUICK_CANCEL_COLLAPSE_FORWARD_KICK) + Vector3.new(0, -QUICK_CANCEL_COLLAPSE_DOWN_KICK, 0)) * presetScale)
	source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (side * QUICK_CANCEL_COLLAPSE_SPIN * presetScale)
	state.forceAirTuckUntil = now + QUICK_CANCEL_COLLAPSE_DURATION
	state.rollStartedAt = now
end

local function applyRagdollStiffenMotion(state, character, dt)
	if not state or not character or not character.Parent then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)
	if stiffAlpha <= 0.001 then
		return
	end

	local step = math.max(dt, 1 / 240)
	local linearDamp = math.clamp(1 - (0.1 * stiffAlpha * step * 60), 0.84, 1)
	local angularDamp = math.clamp(1 - (0.58 * stiffAlpha * step * 60), 0.18, 1)
	local rootAngularDamp = math.clamp(1 - (0.22 * stiffAlpha * step * 60), 0.55, 1)
	local source = getRagdollSourcePart(state, character)
	local airborne = source and isRagdollAirborne(state, character, source) or false

	local bodyParts = getCachedRagdollBodyParts(character, state)
	if not bodyParts then
		return
	end

	for _, descendant in ipairs(bodyParts) do
		if descendant.Anchored == false then
			if descendant.Name == "HumanoidRootPart" then
				local rootVelocity = descendant.AssemblyLinearVelocity
				if rootVelocity.Y > 0 then
					local yDamp = math.clamp(1 - (0.35 * stiffAlpha), 0.35, 1)
					descendant.AssemblyLinearVelocity = Vector3.new(rootVelocity.X, rootVelocity.Y * yDamp, rootVelocity.Z)
				end
				if airborne then
					addLinearKick(descendant, Vector3.new(0, -(12 * stiffAlpha * step), 0))
				end
				descendant.AssemblyAngularVelocity = descendant.AssemblyAngularVelocity * rootAngularDamp
			else
				descendant.AssemblyLinearVelocity = descendant.AssemblyLinearVelocity * linearDamp
				descendant.AssemblyAngularVelocity = descendant.AssemblyAngularVelocity * angularDamp
			end
		end
	end
end

local function applyRagdollRollingMotion(state, character, dt)
	if not state then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale <= 0.001 then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)
	local rollScale = (1 - (stiffAlpha * 0.45)) * presetScale
	if rollScale <= 0.001 then
		return
	end

	local startedAt = state.rollStartedAt
	if typeof(startedAt) ~= "number" then
		return
	end

	local elapsed = os.clock() - startedAt
	if elapsed < 0 then
		elapsed = 0
	end
	if elapsed > C.k_ROLL_ACCEL_DURATION then
		return
	end

	local source = getTorsoPart(character) or state.rootPart
	if not source or not source.Parent or not source:IsA("BasePart") then
		return
	end
	if isRagdollAirborne(state, character, source) then
		return
	end

	local horizontalVel = Vector3.new(source.AssemblyLinearVelocity.X, 0, source.AssemblyLinearVelocity.Z)
	if horizontalVel.Magnitude < ROLL_GROUND_MIN_SPEED then
		return
	end
	local forward = horizontalVel.Magnitude > 0.5 and horizontalVel.Unit or flattenDirection(source.CFrame.LookVector)
	local side = Vector3.new(-forward.Z, 0, forward.X)
	local alpha = math.clamp(elapsed / C.k_ROLL_ACCEL_DURATION, 0, 1)

	if horizontalVel.Magnitude < C.k_ROLL_MAX_HORIZONTAL_SPEED then
		local accelForward = lerp(C.k_ROLL_ACCEL_FORWARD_START, C.k_ROLL_ACCEL_FORWARD_END, alpha) * ROLL_LINEAR_ACCEL_SCALE
		local deltaV = ((forward * accelForward) + Vector3.new(0, -C.k_ROLL_ACCEL_DOWN * 0.25, 0))
			* math.max(dt, 1 / 240) * rollScale
		addLinearKick(source, deltaV)
	end

	local spin = lerp(C.k_ROLL_SPIN_START, C.k_ROLL_SPIN_END, alpha) * rollScale * ROLL_SPIN_SCALE
	source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (side * spin * math.max(dt, 1 / 240) * 8)
end

local function applyRagdollWindMotion(state, character, dt)
	if not state then
		return
	end

	local settings = state.physicsSettings or DEFAULT_PHYSICS_SETTINGS
	local windScalar = math.clamp((settings.wind or 0) / 100, 0, 3)
	if windScalar <= 0.001 then
		return
	end
	local stiffAlpha = getStiffenAlpha(state)

	local source = getTorsoPart(character) or state.rootPart
	if not source or not source.Parent or not source:IsA("BasePart") then
		return
	end
	if not isRagdollAirborne(state, character, source) then
		return
	end
	if source.AssemblyLinearVelocity.Magnitude < WIND_MIN_AIR_SPEED then
		return
	end

	local elapsed = os.clock() - (state.rollStartedAt or os.clock())
	if elapsed < 0 then
		elapsed = 0
	end

	local seedA = state.windSeedA or 0
	local seedB = state.windSeedB or 0
	local seedC = state.windSeedC or 0

	local pos = source.Position
	local dirX = math.sin((elapsed * C.k_WIND_TURB_FREQ_A) + seedA) + (0.45 * math.sin((elapsed * 1.7) + seedB))
	local dirZ = math.cos((elapsed * C.k_WIND_TURB_FREQ_B) + seedB) + (0.45 * math.cos((elapsed * 1.3) + seedC))
	local baseDir = Vector3.new(dirX, 0, dirZ)
	if baseDir.Magnitude < 0.001 then
		baseDir = Vector3.new(1, 0, 0)
	end
	baseDir = baseDir.Unit

	local spatialA = math.noise(
		(pos.X * C.k_WIND_SPATIAL_FREQ_X) + seedA,
		(pos.Z * C.k_WIND_SPATIAL_FREQ_Z) + seedB,
		elapsed * 0.33
	)
	local spatialB = math.noise(
		(pos.X * C.k_WIND_SPATIAL_FREQ_X * 1.6) + seedC,
		(pos.Z * C.k_WIND_SPATIAL_FREQ_Z * 1.45) - seedA,
		elapsed * 0.41
	)
	local spatialDir = Vector3.new(spatialA, 0, spatialB)
	if spatialDir.Magnitude < 0.001 then
		spatialDir = baseDir
	else
		spatialDir = spatialDir.Unit
	end

	local direction = (baseDir + (spatialDir * C.k_WIND_SPATIAL_DIR_STRENGTH))
	if direction.Magnitude < 0.001 then
		direction = baseDir
	else
		direction = direction.Unit
	end

	local gust = 0.35 + (0.65 * (0.5 + (0.5 * math.sin((elapsed * C.k_WIND_GUST_FREQ) + seedC))))
	local spatialStrengthNoise = math.noise(
		(pos.X * (C.k_WIND_SPATIAL_FREQ_X * 2.1)) - seedB,
		(pos.Z * (C.k_WIND_SPATIAL_FREQ_Z * 2.0)) + seedC,
		elapsed * 0.57
	)
	local spatialStrengthAlpha = math.clamp((spatialStrengthNoise + 1) * 0.5, 0, 1)
	local spatialStrength = lerp(C.k_WIND_SPATIAL_ACCEL_MIN, C.k_WIND_SPATIAL_ACCEL_MAX, spatialStrengthAlpha)

	local horizontalVel = Vector3.new(source.AssemblyLinearVelocity.X, 0, source.AssemblyLinearVelocity.Z)
	local speedAlpha = math.clamp(horizontalVel.Magnitude / C.k_WIND_SPEED_REFERENCE, 0, 1)
	local speedScale = lerp(C.k_WIND_SPEED_SCALE_MIN, C.k_WIND_SPEED_SCALE_MAX, speedAlpha)
	local baseWindAlpha = math.clamp(windScalar / 3, 0, 1)
	local baseAccel = lerp(C.k_WIND_BASE_ACCEL_MIN, C.k_WIND_BASE_ACCEL_MAX, baseWindAlpha)
	local accel = (baseAccel + (C.k_WIND_GUST_ACCEL * gust)) * speedScale * spatialStrength * windScalar
	accel *= (1 - (stiffAlpha * 0.75))
	accel *= WIND_FORCE_SCALE
	if accel <= 0.001 then
		return
	end

	local step = math.max(dt, 1 / 240)
	local drag = horizontalVel * (0.012 + (0.015 * windScalar))
	local push = (direction * accel) - drag
	horizontalVel = Vector3.new(source.AssemblyLinearVelocity.X, 0, source.AssemblyLinearVelocity.Z)
	local dynamicMaxHorizontalSpeed = C.k_WIND_MAX_HORIZONTAL_SPEED * lerp(0.75, 1.45, baseWindAlpha)
	if horizontalVel.Magnitude <= dynamicMaxHorizontalSpeed then
		local downwardBias = -math.min(accel * 0.02, 3.4)
		addLinearKick(source, (push + Vector3.new(0, downwardBias, 0)) * step)
	else
		local slow = math.min(horizontalVel.Magnitude - dynamicMaxHorizontalSpeed, 26)
		addLinearKick(source, (-horizontalVel.Unit * slow) * step)
	end

	local yawSpin = (math.sin((elapsed * 1.1) + seedA) * 2.6) * windScalar * (1 - stiffAlpha)
	source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + Vector3.new(0, yawSpin, 0) * step * 8
end

local function clearCharacterRagdoll(character, restoreHumanoid)
	local state = ragdollStates[character]
	if not state then
		return
	end

	if state.enforceConnection then
		state.enforceConnection:Disconnect()
		state.enforceConnection = nil
	end

	if state.moveConstraint and state.moveConstraint.Parent then
		state.moveConstraint:Destroy()
		state.moveConstraint = nil
	end

	disconnectConnections(state.xrayImpactConnections)
	clearXRayOverlay(character, state)
	if state.xrayImpactSoundFolder and state.xrayImpactSoundFolder.Parent then
		state.xrayImpactSoundFolder:Destroy()
	end
	state.xrayImpactSoundFolder = nil
	state.xrayImpactSoundPool = {}
	state.xrayImpactSoundCursor = 0
	state.jointDamageBySocket = {}
	state.jointBrokenSockets = {}
	state.impactTrauma = 0
	state.lastImpactAt = 0
	if state.fallWindTween then
		state.fallWindTween:Cancel()
		state.fallWindTween = nil
	end
	if state.fallWindSound and state.fallWindSound.Parent then
		state.fallWindSound:Destroy()
	end
	state.fallWindSound = nil
	state.fallWindActive = false

	destroyInstances(state.constraints)
	destroyInstances(state.attachments)
	destroyInstances(state.colliders)
	destroyInstances(state.selfNoCollisionConstraints)

	if state.rootPart and state.rootPart.Parent then
		local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
		if torso and torso:IsA("BasePart") then
			state.rootPart.CFrame = torso.CFrame
		end
	end

	for _, motor in ipairs(state.motors) do
		if motor and motor.Parent then
			motor.Enabled = true
		end
	end

	for part, originalCanCollide in pairs(state.originalCanCollide) do
		if part and part.Parent then
			part.CanCollide = originalCanCollide
		end
	end

	for part, originalMassless in pairs(state.originalMassless) do
		if part and part.Parent then
			part.Massless = originalMassless
		end
	end

	for part, originalCustomPhysicalProperties in pairs(state.originalCustomPhysicalProperties or {}) do
		if part and part.Parent then
			part.CustomPhysicalProperties = originalCustomPhysicalProperties
		end
	end

	for part, originalSize in pairs(state.originalSizes or {}) do
		if part and part.Parent and typeof(originalSize) == "Vector3" then
			part.Size = originalSize
		end
	end

	for part, originalAnchored in pairs(state.originalAnchored or {}) do
		if part and part.Parent then
			part.Anchored = originalAnchored
		end
	end

	for part, originalCanTouch in pairs(state.originalCanTouch) do
		if part and part.Parent then
			part.CanTouch = originalCanTouch
		end
	end

	for part, originalCanQuery in pairs(state.originalCanQuery) do
		if part and part.Parent then
			part.CanQuery = originalCanQuery
		end
	end

	for part, originalGroup in pairs(state.originalCollisionGroups) do
		if part and part.Parent and type(originalGroup) == "string" then
			part.CollisionGroup = originalGroup
		end
	end

	for noCollisionConstraint, wasEnabled in pairs(state.originalNoCollisionEnabled) do
		if noCollisionConstraint and noCollisionConstraint.Parent then
			noCollisionConstraint.Enabled = wasEnabled
		end
	end

	if state.humanoid and state.humanoid.Parent and state.originalRequiresNeck ~= nil then
		state.humanoid.RequiresNeck = state.originalRequiresNeck
	end

	if restoreHumanoid then
		setHumanoidRagdollState(state.humanoid, false, false)
		applyTemporaryCharacterNoCollide(character, UNRAGDOLL_NO_COLLIDE_WINDOW)
		for index = 0, UNRAGDOLL_STAND_RETRY_COUNT do
			task.delay(index * UNRAGDOLL_STAND_RETRY_INTERVAL, function()
				if ragdollStates[character] ~= nil then
					return
				end
				if not character.Parent then
					return
				end
				if not state.humanoid or not state.humanoid.Parent then
					return
				end
				if not state.rootPart or not state.rootPart.Parent then
					return
				end

				if index == 0 or shouldReapplyStand(state.rootPart) then
					standCharacterUpright(character, state.humanoid, state.rootPart)
				end
			end)
		end
	end

	ragdollStates[character] = nil
end

local function createSocketForMotor(motor, state)
	local offset0, offset1 = getJointAttachmentOffsets(motor.Name)

	local attachment0 = Instance.new("Attachment")
	attachment0.Name = "RagdollAttachment0_" .. motor.Name
	attachment0.CFrame = motor.C0 * offset0
	attachment0.Parent = motor.Part0

	local attachment1 = Instance.new("Attachment")
	attachment1.Name = "RagdollAttachment1_" .. motor.Name
	attachment1.CFrame = motor.C1 * offset1
	attachment1.Parent = motor.Part1

	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket_" .. motor.Name
	socket.Attachment0 = attachment0
	socket.Attachment1 = attachment1
	socket:SetAttribute("JointName", motor.Name)
	configureSocket(socket, motor.Name, state)

	socket.Parent = motor.Part0

	table.insert(state.attachments, attachment0)
	table.insert(state.attachments, attachment1)
	table.insert(state.constraints, socket)
end

local function applySocketProfile(state)
	if not state then
		return
	end

	for _, constraint in ipairs(state.constraints) do
		if constraint and constraint.Parent and constraint:IsA("BallSocketConstraint") then
			local jointName = constraint:GetAttribute("JointName")
			if typeof(jointName) ~= "string" or jointName == "" then
				jointName = string.match(constraint.Name, "^RagdollSocket_(.+)$") or ""
			end
			configureSocket(constraint, jointName, state)
		end
	end
end

local function applyRagdollImpact(character, state)
	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	local root = character:FindFirstChild("HumanoidRootPart")
	local source = torso or root
	if not source or not source:IsA("BasePart") then
		return
	end
	if state and (state.entrySpeed or 0) >= RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED then
		return
	end
	local presetScale = getRagdollAssistScale(state)
	if presetScale <= 0.001 then
		return
	end

	local forward = flattenDirection(source.CFrame.LookVector)
	local side = Vector3.new(-forward.Z, 0, forward.X)
	local baseKick = (Vector3.new(0, -C.k_IMPACT_DOWN_PUSH * 0.45, 0)
		+ (side * impactRandom:NextNumber(-C.k_IMPACT_SIDE_PUSH, C.k_IMPACT_SIDE_PUSH))) * presetScale

	addLinearKick(source, baseKick)
	source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (Vector3.new(
		impactRandom:NextNumber(-7, 7),
		impactRandom:NextNumber(-5, 5),
		impactRandom:NextNumber(-7, 7)
	) * presetScale)

	local leftArm = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftUpperArm")
	if leftArm and leftArm:IsA("BasePart") then
		addLinearKick(leftArm, ((-side * C.k_ARM_SPREAD_PUSH) + Vector3.new(0, C.k_ARM_SPREAD_UP_PUSH, 0)) * presetScale)
		leftArm.AssemblyAngularVelocity = leftArm.AssemblyAngularVelocity + (forward * C.k_ARM_SPREAD_SPIN * presetScale)
	end

	local rightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightUpperArm")
	if rightArm and rightArm:IsA("BasePart") then
		addLinearKick(rightArm, ((side * C.k_ARM_SPREAD_PUSH) + Vector3.new(0, C.k_ARM_SPREAD_UP_PUSH, 0)) * presetScale)
		rightArm.AssemblyAngularVelocity = rightArm.AssemblyAngularVelocity - (forward * C.k_ARM_SPREAD_SPIN * presetScale)
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") and isCharacterBodyPart(character, descendant) and descendant.Name ~= "HumanoidRootPart" then
			local spin = Vector3.new(
				impactRandom:NextNumber(-C.k_LIMB_SPIN_MAX, C.k_LIMB_SPIN_MAX),
				impactRandom:NextNumber(-C.k_LIMB_SPIN_MAX, C.k_LIMB_SPIN_MAX),
				impactRandom:NextNumber(-C.k_LIMB_SPIN_MAX, C.k_LIMB_SPIN_MAX)
			)
			if spin.Magnitude < C.k_LIMB_SPIN_MIN then
				local unit = (spin.Magnitude > 0.001) and spin.Unit or Vector3.new(1, 0, 0)
				spin = unit * C.k_LIMB_SPIN_MIN
			end
			descendant.AssemblyAngularVelocity = descendant.AssemblyAngularVelocity + (spin * presetScale)
		end
	end
end

local function applyRagdollEntryMomentum(state, character, dt)
	if not state or not character or not character.Parent then
		return
	end

	local entrySpeed = state.entrySpeed or 0
	if entrySpeed < RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED then
		return
	end

	local now = os.clock()
	local accelUntil = state.entryMomentumAccelUntil or 0
	if now > accelUntil then
		return
	end

	local source = getRagdollSourcePart(state, character)
	if not source then
		return
	end

	local direction = state.entryDirection
	if not direction or direction.Magnitude < 0.001 then
		local horizontal = Vector3.new(source.AssemblyLinearVelocity.X, 0, source.AssemblyLinearVelocity.Z)
		if horizontal.Magnitude < 0.001 then
			return
		end
		direction = horizontal.Unit
	end

	local speedAlpha = math.clamp(
		(entrySpeed - RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED) / math.max(1, RAGDOLL_ENTRY_MOMENTUM_REF_SPEED - RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED),
		0,
		1
	)
	local presetScale = getRagdollAssistScale(state)
	if presetScale <= 0.001 then
		return
	end
	local accel = lerp(RAGDOLL_ENTRY_ACCEL_MIN, RAGDOLL_ENTRY_ACCEL_MAX, speedAlpha)
	local upKick = lerp(0, RAGDOLL_ENTRY_UP_KICK_MAX, speedAlpha)
	local step = math.max(dt, 1 / 240)
	addLinearKick(source, ((direction * accel) + Vector3.new(0, upKick, 0)) * step * presetScale)

	local side = Vector3.new(-direction.Z, 0, direction.X)
	if side.Magnitude < 0.001 then
		side = Vector3.new(1, 0, 0)
	else
		side = side.Unit
	end

	local spinBase = lerp(RAGDOLL_ENTRY_SPIN_MIN, RAGDOLL_ENTRY_SPIN_MAX, speedAlpha)
	local spinSign = (state.entrySpinSign == -1) and -1 or 1
	local yawSign = (state.entryYawSpinSign == -1) and -1 or 1
	local spinKick = (side * (spinBase * spinSign))
		+ Vector3.new(0, spinBase * RAGDOLL_ENTRY_YAW_SPIN_RATIO * yawSign, 0)

	if source.ApplyImpulseAtPosition then
		local impulseVelocity = spinKick * step * RAGDOLL_ENTRY_SPIN_GAIN * presetScale
		local impulse = impulseVelocity * source.AssemblyMass
		local offset = Vector3.new(
			source.Size.X * 0.45 * spinSign,
			source.Size.Y * 0.35,
			0
		)
		local applicationPoint = source.Position + (source.CFrame:VectorToWorldSpace(offset))
		source:ApplyImpulseAtPosition(impulse, applicationPoint)
	else
		source.AssemblyAngularVelocity = source.AssemblyAngularVelocity + (spinKick * step * RAGDOLL_ENTRY_SPIN_GAIN * presetScale)
	end
end

local function createPartCollider(character, part, state)
	if not part or not part:IsA("BasePart") then
		return
	end
	if part.Name == "HumanoidRootPart" then
		return
	end

	local collider = Instance.new("Part")
	collider.Name = "RagdollCollider_" .. part.Name
	collider:SetAttribute("ragdoll_collider", true)
	collider.Size = part.Size
	collider.CFrame = part.CFrame
	collider.Transparency = 1
	collider.CanCollide = true
	collider.CanTouch = true
	collider.CanQuery = true
	collider.Massless = true
	collider.CollisionGroup = "Default"
	collider.Material = Enum.Material.SmoothPlastic
	collider.CustomPhysicalProperties = RAGDOLL_COLLIDER_PHYSICS
	collider.TopSurface = Enum.SurfaceType.Smooth
	collider.BottomSurface = Enum.SurfaceType.Smooth
	collider.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Name = "RagdollColliderWeld_" .. part.Name
	weld.Part0 = part
	weld.Part1 = collider
	weld.Parent = collider

	table.insert(state.colliders, collider)
	table.insert(state.constraints, weld)
end

local function rebuildSelfNoCollisionConstraints(state)
	if not state then
		return
	end

	destroyInstances(state.selfNoCollisionConstraints)
end

local function enforceBodyPartPhysics(character, state)
	local bodyParts = getCachedRagdollBodyParts(character, state)
	if not bodyParts then
		return
	end

	local selfCollisions = state and state.selfCollisions == true
	local targetCollisionGroup = selfCollisions and "Default" or NO_SELF_COLLISION_GROUP

	for _, descendant in ipairs(bodyParts) do
		if descendant.Name == "HumanoidRootPart" then
			if descendant.CanCollide ~= false then
				descendant.CanCollide = false
			end
			if descendant.Massless ~= true then
				descendant.Massless = true
			end
			if descendant.CanTouch ~= false then
				descendant.CanTouch = false
			end
			if descendant.CanQuery ~= false then
				descendant.CanQuery = false
			end
		else
			-- body parts stay non-collidable; ragdoll collisions are handled by collider parts.
			if descendant.CanCollide ~= false then
				descendant.CanCollide = false
			end
			if descendant.Massless ~= false then
				descendant.Massless = false
			end
			if descendant.CanTouch ~= true then
				descendant.CanTouch = true
			end
			if descendant.CanQuery ~= true then
				descendant.CanQuery = true
			end
		end
		if descendant.CollisionGroup ~= targetCollisionGroup then
			descendant.CollisionGroup = targetCollisionGroup
		end
	end
end

C.updateExistingRagdollState = function(character, existing, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode)
	existing.selfCollisions = selfCollisions ~= false
	existing.moveWhileRagdolled = moveWhileRagdolled == true
	existing.moveIntensity = clampNumber(moveIntensity, RAGDOLL_MOVE_INTENSITY_MIN, RAGDOLL_MOVE_INTENSITY_MAX, existing.moveIntensity or RAGDOLL_MOVE_INTENSITY_DEFAULT)
	existing.physicsSettings = parsePhysicsSettings(physicsSettings)
	existing.ragdollPreset = parseRagdollPreset(ragdollPreset)
	existing.xrayEnabled = xrayEnabled == true
	existing.stiffPercent = clampNumber(stiffPercent, 0, 100, existing.stiffPercent or 0)
	existing.stiffenHeld = stiffenHeld == true
	existing.metalPipeMode = metalPipeMode == true
	rebuildSelfNoCollisionConstraints(existing)
	applySocketProfile(existing)
	enforceBodyPartPhysics(character, existing)
	updateRagdollMoveConstraint(existing, character)
	if existing.xrayEnabled ~= true then
		clearXRayOverlay(character, existing)
	end
	setHumanoidRagdollState(existing.humanoid, true, existing.moveWhileRagdolled)
end

C.getEntryMotionData = function(character, rootPart)
	local entryVelocity = Vector3.zero
	local entrySourcePart = rootPart
	if not entrySourcePart then
		local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
		if torso and torso:IsA("BasePart") then
			entrySourcePart = torso
		end
	end
	if entrySourcePart and entrySourcePart:IsA("BasePart") then
		entryVelocity = entrySourcePart.AssemblyLinearVelocity
	end

	local entryHorizontal = Vector3.new(entryVelocity.X, 0, entryVelocity.Z)
	local entrySpeed = entryHorizontal.Magnitude
	local entryAlpha = math.clamp(
		(entrySpeed - RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED) / math.max(1, RAGDOLL_ENTRY_MOMENTUM_REF_SPEED - RAGDOLL_ENTRY_MOMENTUM_MIN_SPEED),
		0,
		1
	)
	local entryAccelDuration = lerp(RAGDOLL_ENTRY_ACCEL_DURATION_MIN, RAGDOLL_ENTRY_ACCEL_DURATION_MAX, entryAlpha)
	local entryDirection = nil
	if entryHorizontal.Magnitude > 0.001 then
		entryDirection = entryHorizontal.Unit
	end
	return entryVelocity, entrySpeed, entryDirection, entryAccelDuration
end

C.collectRigDataForRagdoll = function(character, humanoid)
	local bodyParts = C.collectRagdollBodyParts(character, humanoid.RigType)
	local motors = {}
	local noCollisionConstraints = {}
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			if descendant.Part0 and descendant.Part1 then
				table.insert(motors, descendant)
			end
		elseif descendant:IsA("NoCollisionConstraint") then
			table.insert(noCollisionConstraints, descendant)
		end
	end
	return bodyParts, motors, noCollisionConstraints
end

C.createRagdollState = function(humanoid, rootPart, bodyParts, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode, entryVelocity, entrySpeed, entryDirection, entryAccelDuration)
	return {
		humanoid = humanoid,
		rootPart = rootPart,
		bodyParts = bodyParts,
		originalRequiresNeck = humanoid.RequiresNeck,
		motors = {},
		attachments = {},
		constraints = {},
		colliders = {},
		originalCanCollide = {},
		originalMassless = {},
		originalSizes = {},
		originalCustomPhysicalProperties = {},
		originalAnchored = {},
		originalCanTouch = {},
		originalCanQuery = {},
		originalCollisionGroups = {},
		originalNoCollisionEnabled = {},
		selfCollisions = selfCollisions ~= false,
		moveWhileRagdolled = moveWhileRagdolled == true,
		moveIntensity = clampNumber(moveIntensity, RAGDOLL_MOVE_INTENSITY_MIN, RAGDOLL_MOVE_INTENSITY_MAX, RAGDOLL_MOVE_INTENSITY_DEFAULT),
		physicsSettings = parsePhysicsSettings(physicsSettings),
		ragdollPreset = parseRagdollPreset(ragdollPreset),
		xrayEnabled = xrayEnabled == true,
		selfNoCollisionConstraints = {},
		moveConstraint = nil,
		enforceConnection = nil,
		rollStartedAt = os.clock(),
		ragdollEnabledAt = os.clock(),
		forceAirTuckUntil = 0,
		windSeedA = impactRandom:NextNumber(0, math.pi * 2),
		windSeedB = impactRandom:NextNumber(0, math.pi * 2),
		windSeedC = impactRandom:NextNumber(0, math.pi * 2),
		xrayImpactConnections = {},
		xrayImpactAtByPart = {},
		xrayOverlayFolder = nil,
		xrayImpactSoundFolder = nil,
		xrayImpactSoundPool = {},
		xrayImpactSoundCursor = 0,
		jointDamageBySocket = {},
		jointBrokenSockets = {},
		impactTrauma = 0,
		lastImpactAt = 0,
		stiffPercent = clampNumber(stiffPercent, 0, 100, 0),
		stiffenHeld = stiffenHeld == true,
		metalPipeMode = metalPipeMode == true,
		rigType = humanoid.RigType,
		entryVelocity = entryVelocity,
		entrySpeed = entrySpeed,
		entryDirection = entryDirection,
		entryMomentumAccelUntil = os.clock() + entryAccelDuration,
		entrySpinSign = impactRandom:NextNumber() < 0.5 and -1 or 1,
		entryYawSpinSign = impactRandom:NextNumber() < 0.5 and -1 or 1,
		impactArmed = false,
		impactArmedAfter = os.clock() + RAGDOLL_ENTRY_IMPACT_GRACE,
		impactArmSpeed = math.max(RAGDOLL_ENTRY_ARM_SPEED_MIN, entrySpeed * 0.95),
		wasAirborne = false,
		lastEdgeFallSoundAt = 0,
		fallWindSound = nil,
		fallWindTween = nil,
		fallWindActive = false,
	}
end

C.applyRagdollSetupToCharacter = function(character, state, bodyParts, noCollisionConstraints, motors, rootPart)
	local humanoid = state.humanoid
	humanoid.RequiresNeck = false

	local targetCollisionGroup = state.selfCollisions and "Default" or NO_SELF_COLLISION_GROUP
	for _, descendant in ipairs(bodyParts) do
		if descendant then
			state.originalCanCollide[descendant] = descendant.CanCollide
			state.originalMassless[descendant] = descendant.Massless
			state.originalSizes[descendant] = descendant.Size
			state.originalCustomPhysicalProperties[descendant] = descendant.CustomPhysicalProperties
			state.originalAnchored[descendant] = descendant.Anchored
			state.originalCanTouch[descendant] = descendant.CanTouch
			state.originalCanQuery[descendant] = descendant.CanQuery
			state.originalCollisionGroups[descendant] = descendant.CollisionGroup

			if descendant.Name == "HumanoidRootPart" then
				descendant.CanCollide = false
				descendant.Massless = true
				descendant.Anchored = false
				descendant.CanTouch = false
				descendant.CanQuery = false
			else
				descendant.CanCollide = false
				descendant.Massless = false
				descendant.Anchored = false
				descendant.CanTouch = true
				descendant.CanQuery = true
				applyBodyPartWeightProfile(descendant, state)
			end
			descendant.CollisionGroup = targetCollisionGroup
		end
	end

	for _, descendant in ipairs(noCollisionConstraints) do
		state.originalNoCollisionEnabled[descendant] = descendant.Enabled
		descendant.Enabled = false
	end

	for _, descendant in ipairs(bodyParts) do
		if descendant.Name ~= "HumanoidRootPart" then
			createPartCollider(character, descendant, state)
		end
	end

	rebuildSelfNoCollisionConstraints(state)
	enforceBodyPartPhysics(character, state)

	for _, descendant in ipairs(motors) do
		table.insert(state.motors, descendant)
		if not isRootMotor(descendant, rootPart) then
			createSocketForMotor(descendant, state)
		end
		descendant.Enabled = false
	end

	applySocketProfile(state)
	updateRagdollMoveConstraint(state, character)
	bindXRayImpactConnections(character, state)
end

C.startRagdollRuntime = function(character, state)
	ragdollStates[character] = state
	state.wasAirborne = isRagdollAirborne(state, character, state.rootPart)
	state.enforceConnection = RunService.Heartbeat:Connect(function(dt)
		if not character.Parent then
			return
		end
		enforceBodyPartPhysics(character, state)
		for _, collider in ipairs(state.colliders) do
			if collider and collider.Parent then
				local collidersEnabled = true
				if collider.CanCollide ~= collidersEnabled then
					collider.CanCollide = collidersEnabled
				end
				if collider.CanTouch ~= collidersEnabled then
					collider.CanTouch = collidersEnabled
				end
				if collider.CanQuery ~= collidersEnabled then
					collider.CanQuery = collidersEnabled
				end
				if collider.Massless ~= true then
					collider.Massless = true
				end
				local targetCollisionGroup = state.selfCollisions and "Default" or NO_SELF_COLLISION_GROUP
				if collider.CollisionGroup ~= targetCollisionGroup then
					collider.CollisionGroup = targetCollisionGroup
				end
			end
		end
		if (state.impactTrauma or 0) > 0 then
			state.impactTrauma = math.max(0, state.impactTrauma - (math.max(dt, 1 / 240) * C.k_IMPACT_TRAUMA_DECAY_PER_SECOND))
		end
		applyRagdollEntryMomentum(state, character, dt)
		applyRagdollStiffenMotion(state, character, dt)
		applyFallingArmRaiseMotion(state, character, dt)
		updateEdgeFallSoundState(state, character, state.rootPart)
		updateFallingWindSound(state, character, state.rootPart, dt)
		applyRagdollRollingMotion(state, character, dt)
		applyRagdollMoveAssist(state, character, dt)
	end)
	setHumanoidRagdollState(state.humanoid, true, state.moveWhileRagdolled)
	task.defer(function()
		applyRagdollImpact(character, state)
	end)
end

C.enableNewRagdollState = function(character, humanoid, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode)
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local entryVelocity, entrySpeed, entryDirection, entryAccelDuration = C.getEntryMotionData(character, rootPart)
	local bodyParts, motors, noCollisionConstraints = C.collectRigDataForRagdoll(character, humanoid)
	local state = C.createRagdollState(
		humanoid,
		rootPart,
		bodyParts,
		selfCollisions,
		moveWhileRagdolled,
		moveIntensity,
		physicsSettings,
		ragdollPreset,
		xrayEnabled,
		stiffPercent,
		stiffenHeld,
		metalPipeMode,
		entryVelocity,
		entrySpeed,
		entryDirection,
		entryAccelDuration
	)
	C.applyRagdollSetupToCharacter(character, state, bodyParts, noCollisionConstraints, motors, rootPart)
	C.startRagdollRuntime(character, state)
end

C.setCharacterRagdoll = function(character, enabled, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode)
	if not character or not character.Parent then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	if not enabled then
		local existing = ragdollStates[character]
		if existing then
			existing.stiffenHeld = false
		end
		clearCharacterRagdoll(character, true)
		return
	end

	local existing = ragdollStates[character]
	if existing then
		C.updateExistingRagdollState(character, existing, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode)
		return
	end

	C.enableNewRagdollState(character, humanoid, selfCollisions, moveWhileRagdolled, moveIntensity, physicsSettings, ragdollPreset, xrayEnabled, stiffPercent, stiffenHeld, metalPipeMode)
end

C.playPushAttackAnimation = function(humanoid)
	if not humanoid or not humanoid.Parent or humanoid.Health <= 0 then
		return
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local animation = track.Animation
		if animation and animation.AnimationId == C.k_PUSH_ATTACK_ANIMATION_ID then
			track:Stop(0.04)
			track:Destroy()
		end
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = C.k_PUSH_ATTACK_ANIMATION_ID

	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok or not track then
		animation:Destroy()
		return
	end

	track.Priority = Enum.AnimationPriority.Action
	track.Looped = false
	track:Play(0.05, 1, 1)
	Debris:AddItem(animation, 2)

	task.delay(C.k_PUSH_ATTACK_ANIM_STOP_AFTER, function()
		if track and track.IsPlaying then
			track:Stop(0.08)
		end
		if track then
			pcall(function()
				track:Destroy()
			end)
		end
	end)
end

C.getPushAttackRagdollConfig = function(targetPlayer)
	local config = {
		selfCollisions = true,
		moveWhileRagdolled = false,
		moveIntensity = RAGDOLL_MOVE_INTENSITY_DEFAULT,
		ragdollPreset = "realistic",
		xrayEnabled = false,
		stiffPercent = 55,
		metalPipeMode = false,
		physicsSettings = {
			stiffness = DEFAULT_PHYSICS_SETTINGS.stiffness,
			damping = DEFAULT_PHYSICS_SETTINGS.damping,
			wind = DEFAULT_PHYSICS_SETTINGS.wind,
			debrisEnabled = DEFAULT_PHYSICS_SETTINGS.debrisEnabled,
			debrisMode = DEFAULT_PHYSICS_SETTINGS.debrisMode,
			debrisAverageCubes = DEFAULT_PHYSICS_SETTINGS.debrisAverageCubes,
		},
	}

	if not targetPlayer then
		return config
	end

	local selfCollisions = targetPlayer:GetAttribute("settings_player_self_collisions")
	if typeof(selfCollisions) == "boolean" then
		config.selfCollisions = selfCollisions
	end

	local moveWhileRagdolled = targetPlayer:GetAttribute("settings_player_move_while_ragdolled")
	if typeof(moveWhileRagdolled) == "boolean" then
		config.moveWhileRagdolled = moveWhileRagdolled
	end

	config.moveIntensity = targetPlayer:GetAttribute("settings_player_move_intensity")
	config.ragdollPreset = targetPlayer:GetAttribute("settings_player_ragdoll_preset")

	local xrayEnabled = targetPlayer:GetAttribute("settings_player_xray")
	if typeof(xrayEnabled) == "boolean" then
		config.xrayEnabled = xrayEnabled
	end

	config.stiffPercent = targetPlayer:GetAttribute("settings_player_stiff")

	local metalPipeMode = targetPlayer:GetAttribute("settings_audio_metal_pipe_mode")
	if typeof(metalPipeMode) == "boolean" then
		config.metalPipeMode = metalPipeMode
	end

	config.physicsSettings = {
		stiffness = targetPlayer:GetAttribute("settings_physics_stiffness"),
		damping = targetPlayer:GetAttribute("settings_physics_damping"),
		wind = targetPlayer:GetAttribute("settings_physics_wind"),
		debrisEnabled = targetPlayer:GetAttribute("settings_physics_debris_enabled"),
		debrisMode = targetPlayer:GetAttribute("settings_physics_debris_mode"),
		debrisAverageCubes = targetPlayer:GetAttribute("settings_physics_debris_average_cubes"),
	}

	return config
end

C.handlePushAttack = function(player)
	if not player then
		return
	end

	local now = os.clock()
	local last = C.pushAttackLastByUserId[player.UserId] or 0
	if (now - last) < C.k_PUSH_ATTACK_COOLDOWN then
		return
	end
	C.pushAttackLastByUserId[player.UserId] = now

	local character = player.Character
	if not character or not character.Parent then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")
	if not rootPart or not rootPart:IsA("BasePart") then
		return
	end

	local slowToken = now
	local originalWalkSpeed = humanoid.WalkSpeed
	local slowedWalkSpeed = math.max(
		C.k_PUSH_ATTACK_SELF_SLOW_MIN_SPEED,
		originalWalkSpeed * C.k_PUSH_ATTACK_SELF_SLOW_MULTIPLIER
	)
	if humanoid.WalkSpeed > slowedWalkSpeed then
		humanoid.WalkSpeed = slowedWalkSpeed
	end
	humanoid:SetAttribute(C.k_PUSH_ATTACK_SELF_SLOW_TOKEN_ATTR, slowToken)
	task.delay(C.k_PUSH_ATTACK_SELF_SLOW_DURATION, function()
		if not humanoid or not humanoid.Parent then
			return
		end
		local currentToken = humanoid:GetAttribute(C.k_PUSH_ATTACK_SELF_SLOW_TOKEN_ATTR)
		if typeof(currentToken) ~= "number" or currentToken ~= slowToken then
			return
		end
		if humanoid.Health <= 0 then
			return
		end
		if humanoid.WalkSpeed < originalWalkSpeed then
			humanoid.WalkSpeed = originalWalkSpeed
		end
	end)

	C.playPushAttackAnimation(humanoid)

	local forward = flattenDirection(rootPart.CFrame.LookVector)
	local range = C.k_PUSH_ATTACK_RANGE
	local queryCenter = rootPart.Position + (forward * ((range * 0.5) + 1.5))
	local queryCFrame = CFrame.lookAt(queryCenter, queryCenter + forward)
	local querySize = Vector3.new(C.k_PUSH_ATTACK_WIDTH, C.k_PUSH_ATTACK_HEIGHT, range)

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.MaxParts = C.k_PUSH_ATTACK_MAX_PARTS

	local hitParts = workspace:GetPartBoundsInBox(queryCFrame, querySize, overlap)
	local seenModels = {}
	local hitCount = 0
	local didHit = false

	for _, hitPart in ipairs(hitParts) do
		if hitCount >= C.k_PUSH_ATTACK_MAX_TARGETS then
			break
		end

		local targetModel = hitPart and hitPart:FindFirstAncestorOfClass("Model")
		if targetModel and targetModel ~= character and not seenModels[targetModel] then
			seenModels[targetModel] = true

			local targetHumanoid = targetModel:FindFirstChildOfClass("Humanoid")
			local targetRoot = targetModel:FindFirstChild("HumanoidRootPart")
				or targetModel:FindFirstChild("Torso")
				or targetModel:FindFirstChild("UpperTorso")
			if targetHumanoid and targetHumanoid.Health > 0 and targetRoot and targetRoot:IsA("BasePart") then
				local toTarget = targetRoot.Position - rootPart.Position
				local horizontal = Vector3.new(toTarget.X, 0, toTarget.Z)
				local attackDirection = forward
				local frontDot = 1
				if horizontal.Magnitude > 0.001 then
					attackDirection = horizontal.Unit
					frontDot = forward:Dot(attackDirection)
				end

				if frontDot >= C.k_PUSH_ATTACK_MIN_DOT then
					local impulseVelocity = (attackDirection * C.k_PUSH_ATTACK_IMPULSE) + Vector3.new(0, C.k_PUSH_ATTACK_UP_IMPULSE, 0)
					if targetRoot.ApplyImpulse then
						targetRoot:ApplyImpulse(impulseVelocity * targetRoot.AssemblyMass)
					else
						targetRoot.AssemblyLinearVelocity = targetRoot.AssemblyLinearVelocity + impulseVelocity
					end

					local targetPlayer = Players:GetPlayerFromCharacter(targetModel)
					local config = C.getPushAttackRagdollConfig(targetPlayer)
					C.setCharacterRagdoll(
						targetModel,
						true,
						config.selfCollisions,
						config.moveWhileRagdolled,
						config.moveIntensity,
						config.physicsSettings,
						config.ragdollPreset,
						config.xrayEnabled,
						config.stiffPercent,
						false,
						config.metalPipeMode
					)
					hitCount += 1
					didHit = true
				end
			end
		end
	end

	if didHit then
		local soundIds = C.k_PUSH_ATTACK_HIT_SOUND_IDS
		if type(soundIds) == "table" and #soundIds > 0 then
			local sound = Instance.new("Sound")
			sound.Name = "PushAttackHit"
			sound.SoundId = soundIds[impactRandom:NextInteger(1, #soundIds)]
			sound.Volume = C.k_PUSH_ATTACK_HIT_SOUND_VOLUME
			sound.PlaybackSpeed = impactRandom:NextNumber(
				C.k_PUSH_ATTACK_HIT_SOUND_PITCH_MIN,
				C.k_PUSH_ATTACK_HIT_SOUND_PITCH_MAX
			)
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = 8
			sound.RollOffMaxDistance = 90
			sound.Parent = rootPart
			sound:Play()
			Debris:AddItem(sound, 3)
		end
	end
end

ragdollRemote.OnServerEvent:Connect(function(player, payload)
	if typeof(payload) ~= "table" then
		return
	end
	local action = payload.action
	if typeof(action) == "string" and string.lower(action) == "push_attack" then
		C.handlePushAttack(player)
		return
	end

	local enabled = payload.enabled == true
	local selfCollisions = payload.selfCollisions ~= false
	local moveWhileRagdolled = payload.moveWhileRagdolled == true
	local ragdollPreset = payload.ragdollPreset
	local xrayEnabled = payload.xrayEnabled == true
	local stiffPercent = payload.stiffPercent
	local stiffenHeld = payload.stiffenHeld == true
	local metalPipeMode = payload.metalPipeMode == true
	local characterSpeed = payload.characterSpeed
	local sprintSpeed = payload.sprintSpeed
	local sprintHeld = payload.sprintHeld == true
	local characterGravity = payload.characterGravity
	local moveIntensity = payload.moveIntensity
	local physicsSettings = {
		stiffness = payload.physicsStiffness,
		damping = payload.physicsDamping,
		wind = payload.physicsWind,
		debrisEnabled = payload.physicsDebrisEnabled,
		debrisMode = payload.physicsDebrisMode,
		debrisAverageCubes = payload.physicsDebrisAverageCubes,
	}
	local character = player.Character
	if not character or not character.Parent then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	applyPlayerMotionSettings(player, character, characterSpeed, characterGravity, sprintSpeed, sprintHeld)
	C.setCharacterRagdoll(
		character,
		enabled,
		selfCollisions,
		moveWhileRagdolled,
		moveIntensity,
		physicsSettings,
		ragdollPreset,
		xrayEnabled,
		stiffPercent,
		stiffenHeld,
		metalPipeMode
	)
end)

C.normalizeTeleportName = function(value)
	if typeof(value) ~= "string" then
		return ""
	end
	local trimmed = string.gsub(value, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	if #trimmed > TELEPORT_MAX_PLACE_NAME_LENGTH then
		trimmed = string.sub(trimmed, 1, TELEPORT_MAX_PLACE_NAME_LENGTH)
	end
	return trimmed
end

C.findSpawnInContainer = function(container)
	if not container then
		return nil
	end
	if container:IsA("BasePart") and string.lower(container.Name) == string.lower(TELEPORT_SPAWN_NAME) then
		return container
	end
	for _, descendant in ipairs(container:GetDescendants()) do
		if descendant:IsA("BasePart") and string.lower(descendant.Name) == string.lower(TELEPORT_SPAWN_NAME) then
			return descendant
		end
	end
	return nil
end

C.k_TELEPORT_ROOT_CANDIDATES = { "mapas", "Mapas", "MAPAS" }

C.getTeleportPlacesRoot = function()
	for _, name in ipairs(C.k_TELEPORT_ROOT_CANDIDATES) do
		local candidate = workspace:FindFirstChild(name)
		if candidate and (candidate:IsA("Folder") or candidate:IsA("Model")) then
			return candidate
		end
	end
	return workspace
end

C.resolveTeleportSpawn = function(placeName)
	if placeName == "" then
		return nil
	end

	local root = C.getTeleportPlacesRoot()
	local direct = root:FindFirstChild(placeName)
	if direct then
		local spawnPart = C.findSpawnInContainer(direct)
		if spawnPart then
			return spawnPart
		end
	end

	local lowerName = string.lower(placeName)
	for _, child in ipairs(root:GetChildren()) do
		if string.lower(child.Name) == lowerName then
			local spawnPart = C.findSpawnInContainer(child)
			if spawnPart then
				return spawnPart
			end
		end
	end

	for _, descendant in ipairs(root:GetDescendants()) do
		if (descendant:IsA("Model") or descendant:IsA("Folder")) and string.lower(descendant.Name) == lowerName then
			local spawnPart = C.findSpawnInContainer(descendant)
			if spawnPart then
				return spawnPart
			end
		end
	end

	return nil
end

C.teleportCharacterToSpawn = function(character, spawnPart)
	if not character or not character.Parent then
		return
	end
	if not spawnPart or not spawnPart.Parent or not spawnPart:IsA("BasePart") then
		return
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")
	if not rootPart or not rootPart:IsA("BasePart") then
		return
	end

	local offsetY = (spawnPart.Size.Y * 0.5) + (rootPart.Size.Y * 0.5) + 0.15
	local destination = spawnPart.CFrame + Vector3.new(0, offsetY, 0)
	character:PivotTo(destination)

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.AssemblyLinearVelocity = Vector3.zero
			descendant.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

teleportRemote.OnServerEvent:Connect(function(player, payload)
	if typeof(payload) ~= "table" then
		return
	end

	local placeName = C.normalizeTeleportName(payload.placeName)
	if placeName == "" then
		return
	end

	local character = player.Character
	if not character or not character.Parent then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local spawnPart = C.resolveTeleportSpawn(placeName)
	if not spawnPart then
		return
	end

	C.teleportCharacterToSpawn(character, spawnPart)
end)

C.bindPlayer = function(player)
	getPlayerMotionSettings(player)

	player.CharacterAdded:Connect(function(character)
		local settings = getPlayerMotionSettings(player)
		task.defer(function()
			if not character or not character.Parent then
				return
			end
			applyCharacterSpeed(character, getEffectiveCharacterSpeed(settings))
			applyCharacterGravity(character, settings.characterGravity)
		end)
	end)

	player.CharacterRemoving:Connect(function(character)
		clearCharacterGravityForces(character)
		clearCharacterRagdoll(character, false)
	end)

	if player.Character then
		local settings = getPlayerMotionSettings(player)
		applyCharacterSpeed(player.Character, getEffectiveCharacterSpeed(settings))
		applyCharacterGravity(player.Character, settings.characterGravity)
	end
end

Players.PlayerAdded:Connect(C.bindPlayer)

table.foreach(Players:GetPlayers(), function(_, existingPlayer)
	C.bindPlayer(existingPlayer)
end)

Players.PlayerRemoving:Connect(function(player)
	if player.Character then
		clearCharacterGravityForces(player.Character)
		clearCharacterRagdoll(player.Character, false)
	end
	C.pushAttackLastByUserId[player.UserId] = nil
	playerMotionSettings[player] = nil
end)

workspace:GetPropertyChangedSignal("Gravity"):Connect(function()
	for player, settings in pairs(playerMotionSettings) do
		if player and player.Character and player.Character.Parent then
			applyCharacterGravity(player.Character, settings.characterGravity)
		end
	end
end)
