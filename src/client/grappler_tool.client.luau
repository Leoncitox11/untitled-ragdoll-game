local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer

local DEFAULT_MOUSE_ICON = "rbxasset://textures/GunCursor.png"
local DEFAULT_RELOADING_ICON = "rbxasset://textures/GunWaitCursor.png"

local DEFAULTS = {
	range = 420,
	hookSpeed = 460,
	launchSpeed = 140,
	holdDelay = 0.1,
	cooldown = 0.5,
	ropeThickness = 0.22,
	originUpOffset = 0.75,
	originBackOffset = -0.65,
	holdToGrapple = true,
}

local HOOK_TEMPLATE_NAME = "gancho"
local START_NODE_NAME = "inicio"
local END_NODE_NAME = "fin"
local GRIP_NODE_NAME = "agarre"
local HOOK_LATCH_SOUND_ID = "rbxassetid://112036955584027"

local trackedTools = setmetatable({}, { __mode = "k" })
local stateByTool = setmetatable({}, { __mode = "k" })

local function normalizeName(raw)
	local value = string.lower(raw or "")
	value = value:gsub("[%s_%-]+", " ")
	value = value:gsub("^%s+", ""):gsub("%s+$", "")
	return value
end

local function isGrapplerTool(tool)
	if tool:GetAttribute("is_grappler") == true then
		return true
	end
	local name = normalizeName(tool.Name)
	return string.find(name, "grappler", 1, true) ~= nil or string.find(name, "grapple", 1, true) ~= nil
end

local function getNumberAttribute(tool, name, fallback)
	local value = tool:GetAttribute(name)
	if typeof(value) == "number" then
		return value
	end
	return fallback
end

local function getBoolAttribute(tool, name, fallback)
	local value = tool:GetAttribute(name)
	if typeof(value) == "boolean" then
		return value
	end
	return fallback
end

local function getStringAttribute(tool, name, fallback)
	local value = tool:GetAttribute(name)
	if typeof(value) == "string" and value ~= "" then
		return value
	end
	return fallback
end

local function forEachPart(instance, callback)
	if not instance then
		return
	end

	if instance:IsA("BasePart") then
		callback(instance)
		return
	end

	for _, descendant in ipairs(instance:GetDescendants()) do
		if descendant:IsA("BasePart") then
			callback(descendant)
		end
	end
end

local function getPrimaryBasePart(instance)
	if not instance then
		return nil
	end

	if instance:IsA("BasePart") then
		return instance
	end

	if instance:IsA("Model") then
		if instance.PrimaryPart then
			return instance.PrimaryPart
		end
		return instance:FindFirstChildWhichIsA("BasePart", true)
	end

	return instance:FindFirstChildWhichIsA("BasePart", true)
end

local function findNamedDescendant(root, wantedName)
	if not root then
		return nil
	end

	local wanted = string.lower(wantedName)
	if string.lower(root.Name) == wanted then
		return root
	end

	for _, descendant in ipairs(root:GetDescendants()) do
		if string.lower(descendant.Name) == wanted then
			return descendant
		end
	end

	return nil
end

local function getNodeWorldPosition(node)
	if not node then
		return nil
	end
	if node:IsA("Attachment") then
		return node.WorldPosition
	end
	if node:IsA("BasePart") then
		return node.Position
	end
	local basePart = getPrimaryBasePart(node)
	return basePart and basePart.Position or nil
end

local function setInstancePivot(instance, newCFrame)
	if not instance or not newCFrame then
		return
	end
	if instance:IsA("Model") then
		instance:PivotTo(newCFrame)
	elseif instance:IsA("BasePart") then
		instance.CFrame = newCFrame
	end
end

local function cframeWithYAxis(position, direction, fallbackRight)
	local up = direction.Magnitude > 0.0001 and direction.Unit or Vector3.new(0, 1, 0)
	local right = up:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.0001 then
		if fallbackRight and fallbackRight.Magnitude > 0.0001 then
			right = fallbackRight.Unit
		else
			right = Vector3.new(1, 0, 0)
		end
	else
		right = right.Unit
	end

	local back = right:Cross(up)
	if back.Magnitude < 0.0001 then
		back = Vector3.new(0, 0, 1)
	else
		back = back.Unit
	end

	return CFrame.fromMatrix(position, right, up, back)
end

local function getRoot(character)
	if not character then
		return nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	local torso = character:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then
		return torso
	end
	return nil
end

local function playFirstSound(tool, tokens)
	local handle = tool:FindFirstChild("Handle")
	local searchRoot = handle or tool
	for _, child in ipairs(searchRoot:GetChildren()) do
		if child:IsA("Sound") then
			local childName = string.lower(child.Name)
			for _, token in ipairs(tokens) do
				if string.find(childName, token, 1, true) then
					child.TimePosition = 0
					child:Play()
					return
				end
			end
		end
	end
end

local function playHookLatchSound(state)
	local soundParent = nil
	if state.finNode and state.finNode.Parent then
		soundParent = getPrimaryBasePart(state.finNode)
	end
	if not soundParent and state.hookInstance and state.hookInstance.Parent then
		soundParent = getPrimaryBasePart(state.hookInstance)
	end
	if not soundParent and state.handle and state.handle.Parent then
		soundParent = state.handle
	end
	if not soundParent then
		soundParent = Workspace
	end

	local latchSound = Instance.new("Sound")
	latchSound.Name = "GrappleLatch"
	latchSound.SoundId = HOOK_LATCH_SOUND_ID
	latchSound.Volume = 1
	latchSound.RollOffMode = Enum.RollOffMode.InverseTapered
	latchSound.RollOffMinDistance = 6
	latchSound.RollOffMaxDistance = 130
	latchSound.Parent = soundParent
	latchSound:Play()
	Debris:AddItem(latchSound, 3)
end

local function getHookTemplate()
	local direct = ReplicatedStorage:FindFirstChild(HOOK_TEMPLATE_NAME)
	if direct then
		return direct
	end
	return findNamedDescendant(ReplicatedStorage, HOOK_TEMPLATE_NAME)
end

local function getAimPoint(character, tool, maxRange)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end

	local origin
	local direction

	if UserInputService.MouseEnabled then
		local mousePos = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y, 0)
		origin = ray.Origin
		direction = ray.Direction.Unit
	else
		local viewport = camera.ViewportSize
		local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5, 0)
		origin = ray.Origin
		direction = ray.Direction.Unit
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, tool }
	params.RespectCanCollide = false

	local result = Workspace:Raycast(origin, direction * maxRange, params)
	if result then
		local hitInstance = result.Instance
		local hitPart = (hitInstance and hitInstance:IsA("BasePart")) and hitInstance or nil
		if not hitPart or hitPart.CanCollide ~= true then
			return nil
		end
		return {
			position = result.Position,
			normal = result.Normal,
			hit = true,
			part = hitPart,
		}
	end

	return nil
end

local function getLaunchAimPosition(maxRange)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end

	if UserInputService.MouseEnabled then
		local mousePos = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y, 0)
		if ray.Direction.Magnitude <= 0.001 then
			return nil
		end
		return ray.Origin + (ray.Direction.Unit * maxRange)
	end

	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5, 0)
	if ray.Direction.Magnitude > 0.001 then
		return ray.Origin + (ray.Direction.Unit * maxRange)
	end
	return nil
end

local function resolveMouseIcons(tool)
	local mouseIcon = getStringAttribute(tool, "mouse_icon", DEFAULT_MOUSE_ICON)
	local reloadingIcon = getStringAttribute(tool, "reloading_icon", DEFAULT_RELOADING_ICON)
	return mouseIcon, reloadingIcon
end

local function ensureState(tool)
	local current = stateByTool[tool]
	if current then
		return current
	end

	local newState = {
		tool = tool,
		character = nil,
		humanoid = nil,
		root = nil,
		handle = nil,
		startNode = nil,
		mouse = nil,
		active = false,
		lastStartAt = 0,
		heartbeatConn = nil,
		enabledConn = nil,
		ropePart = nil,
		ropeThickness = DEFAULTS.ropeThickness,
		hookInstance = nil,
		finNode = nil,
		targetPos = nil,
		targetNormal = nil,
		hookPos = nil,
		hookLatched = false,
		holdStartedAt = 0,
		lastHookDir = Vector3.new(0, 0, -1),
		lastFallbackRight = Vector3.new(1, 0, 0),
		agarreNode = nil,
		launchUsed = false,
	}

	stateByTool[tool] = newState
	return newState
end

local function refreshCharacterRefs(state)
	local tool = state.tool
	local character = tool.Parent
	if character and character:IsA("Model") then
		state.character = character
		state.humanoid = character:FindFirstChildOfClass("Humanoid")
		state.root = getRoot(character)
	else
		state.character = nil
		state.humanoid = nil
		state.root = nil
	end

	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		state.handle = handle
	else
		state.handle = nil
	end

	local startNode = nil
	if state.handle then
		local inHandle = findNamedDescendant(state.handle, START_NODE_NAME)
		if inHandle and (inHandle:IsA("BasePart") or inHandle:IsA("Attachment")) then
			startNode = inHandle
		end
	end
	if not startNode then
		local inTool = findNamedDescendant(tool, START_NODE_NAME)
		if inTool and (inTool:IsA("BasePart") or inTool:IsA("Attachment")) then
			startNode = inTool
		end
	end
	state.startNode = startNode
end

local function computeOrigin(state)
	local startPos = getNodeWorldPosition(state.startNode)
	if startPos then
		local handle = state.handle
		if handle and handle.Parent then
			return startPos, handle.CFrame.RightVector
		end
		return startPos, state.lastFallbackRight
	end

	local handle = state.handle
	if handle and handle.Parent then
		local upOffset = getNumberAttribute(state.tool, "grapple_origin_up_offset", DEFAULTS.originUpOffset)
		local backOffset = getNumberAttribute(state.tool, "grapple_origin_back_offset", DEFAULTS.originBackOffset)
		return handle.Position + (handle.CFrame.UpVector * upOffset) + (handle.CFrame.LookVector * backOffset), handle.CFrame.RightVector
	end

	local root = state.root
	if root and root.Parent then
		return root.Position + Vector3.new(0, 1.2, 0), root.CFrame.RightVector
	end

	return nil, state.lastFallbackRight
end

local function updateMouseIcon(state)
	local mouse = state.mouse
	if not mouse then
		return
	end
	local mouseIcon, reloadingIcon = resolveMouseIcons(state.tool)
	mouse.Icon = state.tool.Enabled and mouseIcon or reloadingIcon
end

local function clearMouseIcon(state)
	if state.mouse then
		state.mouse.Icon = ""
	end
end

local function setCooldownAndRefreshIcon(state, duration)
	local tool = state.tool
	if not tool or not tool.Parent then
		return
	end

	tool.Enabled = false
	updateMouseIcon(state)

	task.delay(duration, function()
		if tool and tool.Parent then
			tool.Enabled = true
			updateMouseIcon(state)
		end
	end)
end

local function destroyRopeAndHook(state)
	if state.ropePart and state.ropePart.Parent then
		state.ropePart:Destroy()
	end
	state.ropePart = nil

	if state.hookInstance and state.hookInstance.Parent then
		state.hookInstance:Destroy()
	end
	state.hookInstance = nil
	state.finNode = nil
end

local function stopGrapple(state)
	state.active = false
	state.targetPos = nil
	state.targetNormal = nil
	state.hookPos = nil
	state.hookLatched = false
	state.holdStartedAt = 0
	state.launchUsed = false

	if state.heartbeatConn then
		state.heartbeatConn:Disconnect()
		state.heartbeatConn = nil
	end

	destroyRopeAndHook(state)
end

local function createHookAtOrigin(state, originPos, targetPos)
	local template = getHookTemplate()
	if not template then
		warn("grappler: no se encontro replicatedstorage.gancho")
		return false
	end

	local hookClone = template:Clone()
	local lookDir = targetPos - originPos
	if lookDir.Magnitude < 0.001 then
		lookDir = Vector3.new(0, 0, -1)
	else
		lookDir = lookDir.Unit
	end

	forEachPart(hookClone, function(part)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end)

	if hookClone:IsA("Model") and not hookClone.PrimaryPart then
		local primary = getPrimaryBasePart(hookClone)
		if primary then
			hookClone.PrimaryPart = primary
		end
	end

	hookClone.Parent = Workspace
	setInstancePivot(hookClone, CFrame.lookAt(originPos, originPos + lookDir, Vector3.new(0, 1, 0)))

	state.hookInstance = hookClone
	state.finNode = findNamedDescendant(hookClone, END_NODE_NAME) or getPrimaryBasePart(hookClone)
	state.agarreNode = findNamedDescendant(hookClone, GRIP_NODE_NAME)
	return state.finNode ~= nil
end

local function createRopePart(state)
	local ropePart = Instance.new("Part")
	ropePart.Name = "grappler_rope"
	ropePart.Size = Vector3.new(state.ropeThickness, 1, state.ropeThickness)
	ropePart.Material = Enum.Material.SmoothPlastic
	ropePart.Color = Color3.fromRGB(215, 215, 225)
	ropePart.Anchored = true
	ropePart.CanCollide = false
	ropePart.CanTouch = false
	ropePart.CanQuery = false
	ropePart.Parent = Workspace
	state.ropePart = ropePart
end

local function updateRopeVisual(state)
	if not state.ropePart or not state.ropePart.Parent then
		return false
	end
	if not state.hookInstance or not state.hookInstance.Parent then
		return false
	end

	local originPos, fallbackRight = computeOrigin(state)
	local finPos = getNodeWorldPosition(state.finNode)
	if not originPos or not finPos then
		return false
	end

	state.lastFallbackRight = fallbackRight or state.lastFallbackRight

	local ropeVector = finPos - originPos
	local ropeLength = ropeVector.Magnitude
	if ropeLength < 0.05 then
		ropeLength = 0.05
		ropeVector = Vector3.new(0, 1, 0) * ropeLength
	end

	local mid = originPos + (ropeVector * 0.5)
	state.ropePart.CFrame = cframeWithYAxis(mid, ropeVector, state.lastFallbackRight)
	state.ropePart.Size = Vector3.new(state.ropeThickness, ropeLength, state.ropeThickness)
	return true
end

local function updateHookVisual(state)
	if not state.hookInstance or not state.hookInstance.Parent then
		return false
	end
	if not state.targetPos or not state.hookPos then
		return false
	end

	local lookDelta = state.targetPos - state.hookPos
	if lookDelta.Magnitude > 0.01 then
		state.lastHookDir = lookDelta.Unit
	end

	local hookCFrame = CFrame.lookAt(state.hookPos, state.hookPos + state.lastHookDir, Vector3.new(0, 1, 0))
	setInstancePivot(state.hookInstance, hookCFrame)
	return true
end

local function chooseAgarreThicknessAxis(agarrePart)
	local size = agarrePart.Size
	if size.X <= size.Y and size.X <= size.Z then
		return "x", size.X
	end
	if size.Y <= size.X and size.Y <= size.Z then
		return "y", size.Y
	end
	return "z", size.Z
end

local function makePerpendicular(reference, normal)
	local projected = reference - (normal * reference:Dot(normal))
	if projected.Magnitude > 0.001 then
		return projected.Unit
	end

	local alt = Vector3.new(0, 1, 0)
	if math.abs(normal:Dot(alt)) > 0.98 then
		alt = Vector3.new(1, 0, 0)
	end
	projected = alt - (normal * alt:Dot(normal))
	if projected.Magnitude <= 0.001 then
		return Vector3.new(1, 0, 0)
	end
	return projected.Unit
end

local function snapAgarreToSurface(state)
	if not state.hookInstance or not state.hookInstance.Parent then
		return false
	end
	if not state.targetPos or not state.targetNormal then
		return false
	end

	local agarrePart = getPrimaryBasePart(state.agarreNode)
	if not agarrePart or not agarrePart.Parent then
		return false
	end

	local modelPivot = state.hookInstance:IsA("Model") and state.hookInstance:GetPivot() or agarrePart.CFrame
	local agarreLocalFromPivot = modelPivot:ToObjectSpace(agarrePart.CFrame)

	local surfaceNormal = state.targetNormal.Unit
	local axisType, axisThickness = chooseAgarreThicknessAxis(agarrePart)
	local halfThickness = axisThickness * 0.5
	local contactPos = state.targetPos + (surfaceNormal * halfThickness)

	local ropeReference = state.lastHookDir
	if ropeReference.Magnitude <= 0.001 then
		ropeReference = Vector3.new(0, -1, 0)
	end

	local rightWorld
	local upWorld
	local backWorld

	if axisType == "x" then
		rightWorld = surfaceNormal
		upWorld = makePerpendicular(-ropeReference, rightWorld)
		backWorld = rightWorld:Cross(upWorld).Unit
	elseif axisType == "y" then
		upWorld = surfaceNormal
		rightWorld = makePerpendicular(-ropeReference, upWorld)
		backWorld = rightWorld:Cross(upWorld).Unit
	else
		backWorld = surfaceNormal
		rightWorld = makePerpendicular(-ropeReference, backWorld)
		upWorld = backWorld:Cross(rightWorld).Unit
	end

	local desiredAgarreCFrame = CFrame.fromMatrix(contactPos, rightWorld, upWorld, backWorld)
	local desiredPivot = desiredAgarreCFrame * agarreLocalFromPivot:Inverse()
	setInstancePivot(state.hookInstance, desiredPivot)
	return true
end

local function applyPullTowardCurrentAim(state, maxRange, dt)
	if state.hookLatched ~= true then
		return
	end

	local root = state.root
	local character = state.character
	if not root or not root.Parent or not character or not character.Parent then
		return
	end

	local launchTarget = getLaunchAimPosition(maxRange)
	if not launchTarget then
		return
	end

	local toTarget = launchTarget - root.Position
	local distance = toTarget.Magnitude
	if distance < 1.5 then
		return
	end

	local direction = toTarget.Unit
	local pullSpeed = math.max(0, getNumberAttribute(state.tool, "grapple_launch_speed", DEFAULTS.launchSpeed))
	local verticalBoost = (direction.Y > 0.05) and 14 or 0
	root.AssemblyLinearVelocity = (direction * pullSpeed) + Vector3.new(0, verticalBoost, 0)
end

local function startGrapple(state, fromHoldMode)
	local tool = state.tool
	if not tool.Enabled then
		return
	end

	local now = os.clock()
	local cooldown = 0.5
	if now - state.lastStartAt < cooldown then
		return
	end
	state.lastStartAt = now

	refreshCharacterRefs(state)
	local character = state.character
	local humanoid = state.humanoid
	local root = state.root
	if not character or not humanoid or humanoid.Health <= 0 or not root then
		return
	end

	local maxRange = getNumberAttribute(tool, "grapple_range", DEFAULTS.range)
	local aimData = getAimPoint(character, tool, maxRange)
	if not aimData then
		return
	end
	local targetPos = aimData.position
	local targetNormal = aimData.normal

	local originPos, fallbackRight = computeOrigin(state)
	if not originPos then
		return
	end
	state.lastFallbackRight = fallbackRight or state.lastFallbackRight

	local initialDistance = (targetPos - originPos).Magnitude
	if initialDistance <= 1 then
		return
	end

	stopGrapple(state)

	state.ropeThickness = getNumberAttribute(tool, "grapple_rope_thickness", DEFAULTS.ropeThickness)
	state.targetPos = targetPos
	state.targetNormal = targetNormal
	state.hookPos = originPos
	state.lastHookDir = (targetPos - originPos).Unit
	state.hookLatched = false
	state.holdStartedAt = os.clock()
	state.launchUsed = false

	if not createHookAtOrigin(state, originPos, targetPos) then
		stopGrapple(state)
		return
	end

	createRopePart(state)
	if not updateHookVisual(state) or not updateRopeVisual(state) then
		stopGrapple(state)
		return
	end

	state.active = true
	playFirstSound(tool, { "fire", "shoot", "hook", "launch" })
	if not fromHoldMode then
		setCooldownAndRefreshIcon(state, cooldown)
	end

	local holdDelay = getNumberAttribute(tool, "grapple_hold_delay", DEFAULTS.holdDelay)
	local hookSpeed = getNumberAttribute(tool, "grapple_hook_speed", DEFAULTS.hookSpeed)
	state.heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		if not state.active then
			return
		end

		refreshCharacterRefs(state)
		local currentHumanoid = state.humanoid
		local currentCharacter = state.character
		local currentTarget = state.targetPos
		if not currentHumanoid or currentHumanoid.Health <= 0 or not currentCharacter or not currentTarget then
			stopGrapple(state)
			return
		end

		local hookPos = state.hookPos or currentTarget
		if not state.hookLatched then
			local toTarget = currentTarget - hookPos
			local dist = toTarget.Magnitude
			if dist > 0.001 then
				local step = hookSpeed * math.max(dt, 1 / 240)
				if dist <= step then
					hookPos = currentTarget
					state.hookLatched = true
					playHookLatchSound(state)
				else
					hookPos = hookPos + (toTarget.Unit * step)
				end
				state.hookPos = hookPos
			end
		end

		if state.hookLatched then
			if not snapAgarreToSurface(state) then
				updateHookVisual(state)
			end
		elseif not updateHookVisual(state) then
			stopGrapple(state)
			return
		end

		if not updateRopeVisual(state) then
			stopGrapple(state)
			return
		end

		local holdElapsed = os.clock() - (state.holdStartedAt or 0)
		if holdElapsed >= math.max(0, holdDelay) then
			applyPullTowardCurrentAim(state, maxRange, dt)
		end
	end)
end

local function bindTool(tool)
	if trackedTools[tool] then
		return
	end
	trackedTools[tool] = true

	local state = ensureState(tool)

	state.enabledConn = tool:GetPropertyChangedSignal("Enabled"):Connect(function()
		updateMouseIcon(state)
	end)

	tool.Equipped:Connect(function(mouse)
		refreshCharacterRefs(state)
		state.mouse = mouse
		updateMouseIcon(state)
	end)

	tool.Unequipped:Connect(function()
		stopGrapple(state)
		clearMouseIcon(state)
		state.mouse = nil
	end)

	tool.AncestryChanged:Connect(function(_, parent)
		if parent ~= nil then
			return
		end
		stopGrapple(state)
		clearMouseIcon(state)
		if state.enabledConn then
			state.enabledConn:Disconnect()
			state.enabledConn = nil
		end
		stateByTool[tool] = nil
		trackedTools[tool] = nil
	end)

	tool.Activated:Connect(function()
		if getBoolAttribute(tool, "hold_to_grapple", DEFAULTS.holdToGrapple) then
			if not state.active then
				startGrapple(state, true)
			end
			return
		end

		if state.active then
			stopGrapple(state)
		else
			startGrapple(state, false)
		end
	end)

	tool.Deactivated:Connect(function()
		if getBoolAttribute(tool, "hold_to_grapple", DEFAULTS.holdToGrapple) then
			stopGrapple(state)
			local cooldown = 0.5
			setCooldownAndRefreshIcon(state, cooldown)
		end
	end)
end

local function scanContainer(container)
	if not container then
		return
	end

	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Tool") and isGrapplerTool(child) then
			bindTool(child)
		end
	end

	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and isGrapplerTool(child) then
			bindTool(child)
		end
	end)
end

scanContainer(localPlayer:FindFirstChildOfClass("Backpack"))
scanContainer(localPlayer.Character)

localPlayer.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		scanContainer(child)
	end
end)

localPlayer.CharacterAdded:Connect(function(character)
	scanContainer(character)
end)
