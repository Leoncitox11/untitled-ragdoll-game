local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local SLOT_SIZE = Vector2.new(72, 92)
local SLOT_PADDING = 8
local SLOT_CORNER_RADIUS = 8
local BAR_PADDING = 10

local COLOR_BG = Color3.fromRGB(40, 40, 40)
local COLOR_BG_TRANSPARENCY = 0.2
local COLOR_STROKE = Color3.fromRGB(80, 80, 80)
local COLOR_TEXT = Color3.fromRGB(230, 230, 230)
local COLOR_TEXT_SUB = Color3.fromRGB(200, 200, 200)
local COLOR_TEXT_DIM = Color3.fromRGB(160, 160, 160)
local COLOR_ACTIVE = Color3.fromRGB(80, 120, 160)
local COLOR_ACTIVE_BG = Color3.fromRGB(60, 90, 120)
local COLOR_ICON_BG = Color3.fromRGB(70, 70, 70)
local COLOR_ICON_STROKE = Color3.fromRGB(130, 130, 130)

local RARITY_COLORS = {
	common = Color3.fromRGB(120, 180, 120),
	rare = Color3.fromRGB(80, 120, 160),
	gear = Color3.fromRGB(130, 130, 130),
	admin_only = Color3.fromRGB(255, 255, 255),
}

local RARITY_BY_TOOL = {
	["linked sword"] = "gear",
	["slap hand"] = "rare",
	["cardboard sword"] = "common",
	["wooden sword"] = "rare",
	["claymore"] = "common",
	["rocket launcher"] = "gear",
	bazooka = "rare",
	["slingshot"] = "common",
	["hyperlaser gun"] = "rare",
	["time bomb"] = "gear",
	["timebomb"] = "gear",
	["slateskin potion"] = "rare",
	["subspace tripmine"] = "rare",
	["move tool"] = "rare",
	["bodyswap potion"] = "rare",
	["trowel"] = "common",
	["banana peel"] = "common",
	chezburger = "common",
	cheezburger = "common",
	["ghost burger"] = "rare",
	ghostburger = "rare",
	superball = "rare",
	bat = "common",
	["baseball bat"] = "common",
	medkit = "common",
	["med kit"] = "common",
	["paintball gun"] = "common",
	paintball = "common",
	["pro paintball gun"] = "rare",
	["pro paintball"] = "rare",
	["propaintball gun"] = "rare",
	["regeneration coil"] = "rare",
	["regen coil"] = "rare",
	["fusion coil"] = "rare",
	["speed coil"] = "common",
	["gravity coil"] = "common",
	["rainbow periastron omega"] = "admin_only",
}

local HIDDEN_FROM_HOTBAR = {
	["rainbow periastron omega"] = true,
}

local function normalizeToolName(raw: string): string
	local value = string.lower(raw)
	value = value:gsub("[%s_%-]+", " ")
	value = value:gsub("^%s+", ""):gsub("%s+$", "")
	return value
end

local function shouldShowInHotbar(tool: Tool): boolean
	if tool:GetAttribute("hide_from_hotbar") == true then
		return false
	end

	local normalizedName = normalizeToolName(tool.Name)
	if HIDDEN_FROM_HOTBAR[normalizedName] then
		return false
	end

	return true
end

local function normalizeRarityName(raw: any): string
	if typeof(raw) ~= "string" then
		return "common"
	end

	local value = string.lower(raw)
	value = value:gsub("[%s%-]+", "_")
	if value == "adminonly" or value == "admin" then
		value = "admin_only"
	end

	if RARITY_COLORS[value] then
		return value
	end
	return "common"
end

local KEYBINDS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7,
	[Enum.KeyCode.Eight] = 8,
	[Enum.KeyCode.Nine] = 9,
}

local CATEGORY_ORDER = {
	melee = 1,
	ranged = 2,
	misc = 3,
}

local Player = Players.LocalPlayer
local currentTools: {Tool} = {}

local function getRarity(tool: Tool): string
	local rarity = tool:GetAttribute("rarity")
	if typeof(rarity) == "string" then
		return normalizeRarityName(rarity)
	end

	if tool:GetAttribute("admin_only") == true or tool:GetAttribute("adminOnly") == true then
		return "admin_only"
	end

	if typeof(rarity) ~= "string" then
		local toolName = normalizeToolName(tool.Name)
		return RARITY_BY_TOOL[toolName] or "common"
	end

	return "common"
end

local function getToolImage(tool: Tool): string?
	if tool.TextureId and tool.TextureId ~= "" then
		return tool.TextureId
	end

	return nil
end

local function getCategoryOrder(tool: Tool): number
	local category = tool:GetAttribute("loadout_category") or tool:GetAttribute("category")
	if typeof(category) == "string" then
		local order = CATEGORY_ORDER[string.lower(category)]
		if order then
			return order
		end
	end

	return 99
end

local function getCharacter(): Model?
	return Player.Character
end

local function getBackpack(): Backpack?
	return Player:FindFirstChildOfClass("Backpack")
end

local function equipTool(tool: Tool)
	local character = getCharacter()
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = getBackpack()
	if not humanoid or humanoid.Health <= 0 or not backpack then
		return
	end

	if tool.Parent == character then
		tool.Parent = backpack
		return
	end

	humanoid:EquipTool(tool)
end

local function createSlot(tool: Tool, index: number, parent: Instance)
	local slot = Instance.new("Frame")
	slot.Name = "Slot"
	slot.Size = UDim2.new(0, SLOT_SIZE.X, 0, SLOT_SIZE.Y)
	slot.BackgroundColor3 = COLOR_BG
	slot.BackgroundTransparency = COLOR_BG_TRANSPARENCY
	slot.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, SLOT_CORNER_RADIUS)
	corner.Parent = slot

	local stroke = Instance.new("UIStroke")
	stroke.Color = COLOR_STROKE
	stroke.Thickness = 1
	stroke.Parent = slot

	local activeBar = Instance.new("Frame")
	activeBar.Name = "ActiveBar"
	activeBar.Size = UDim2.new(1, -8, 0, 4)
	activeBar.Position = UDim2.new(0, 4, 0, 4)
	activeBar.BackgroundColor3 = COLOR_ACTIVE
	activeBar.BorderSizePixel = 0
	activeBar.Visible = false
	activeBar.Parent = slot

	local activeCorner = Instance.new("UICorner")
	activeCorner.CornerRadius = UDim.new(0, 4)
	activeCorner.Parent = activeBar

	local iconFrame = Instance.new("Frame")
	iconFrame.Name = "Icon"
	iconFrame.Size = UDim2.new(0, 56, 0, 56)
	iconFrame.Position = UDim2.new(0.5, -28, 0, 6)
	iconFrame.BackgroundColor3 = COLOR_ICON_BG
	iconFrame.Parent = slot

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconFrame

	local iconStroke = Instance.new("UIStroke")
	iconStroke.Color = COLOR_ICON_STROKE
	iconStroke.Thickness = 2
	iconStroke.Parent = iconFrame

	local imageId = getToolImage(tool)
	if imageId then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.new(1, -8, 1, -8)
		image.Position = UDim2.new(0, 4, 0, 4)
		image.Image = imageId
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = iconFrame
	else
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.new(1, -8, 1, -8)
		text.Position = UDim2.new(0, 4, 0, 4)
		text.Font = Enum.Font.GothamBold
		text.TextSize = 18
		text.TextColor3 = COLOR_TEXT
		text.TextScaled = true
		text.Text = string.upper(string.sub(tool.Name, 1, 2))
		text.Parent = iconFrame
	end

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, -10, 0, 18)
	nameLabel.Position = UDim2.new(0, 5, 1, -22)
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextSize = 14
	nameLabel.TextColor3 = COLOR_TEXT_DIM
	nameLabel.Text = tool.Name
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = slot

	local indexLabel = Instance.new("TextLabel")
	indexLabel.BackgroundTransparency = 1
	indexLabel.Size = UDim2.new(0, 20, 0, 18)
	indexLabel.Position = UDim2.new(0, 6, 0, 4)
	indexLabel.Font = Enum.Font.GothamBold
	indexLabel.TextSize = 16
	indexLabel.TextColor3 = COLOR_TEXT_SUB
	indexLabel.Text = tostring(index)
	indexLabel.Parent = slot

	local button = Instance.new("TextButton")
	button.BackgroundTransparency = 1
	button.Size = UDim2.new(1, 0, 1, 0)
	button.Text = ""
	button.Parent = slot
	button.Activated:Connect(function()
		equipTool(tool)
	end)

	if tool.Parent == getCharacter() then
		stroke.Color = COLOR_ACTIVE
		stroke.Thickness = 2
		slot.BackgroundColor3 = COLOR_ACTIVE_BG
		slot.BackgroundTransparency = 0.4
		activeBar.Visible = true
	else
		stroke.Color = COLOR_STROKE
		stroke.Thickness = 1
		slot.BackgroundColor3 = COLOR_BG
		slot.BackgroundTransparency = COLOR_BG_TRANSPARENCY
		activeBar.Visible = false
	end
end

local function createGui()
	local playerGui = Player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GearHotbar"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -24)
	bar.BackgroundTransparency = 1
	bar.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, SLOT_PADDING)
	layout.Parent = bar

	return bar
end

local barFrame = createGui()

local function collectTools(): {Tool}
	local tools = {}
	local backpack = getBackpack()
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") and shouldShowInHotbar(child) then
				table.insert(tools, child)
			end
		end
	end

	local character = getCharacter()
	if character then
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") and shouldShowInHotbar(child) then
				table.insert(tools, child)
			end
		end
	end

	table.sort(tools, function(a, b)
		local orderA = getCategoryOrder(a)
		local orderB = getCategoryOrder(b)
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.Name < b.Name
	end)

	return tools
end

local function rebuild()
	for _, child in ipairs(barFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local tools = collectTools()
	currentTools = tools

	for index, tool in ipairs(tools) do
		createSlot(tool, index, barFrame)
	end

	local width = (#tools * SLOT_SIZE.X) + (math.max(0, #tools - 1) * SLOT_PADDING)
	width = math.max(width, SLOT_SIZE.X)
	barFrame.Size = UDim2.new(0, width, 0, SLOT_SIZE.Y)
end

local function hookContainer(container: Instance?)
	if not container then
		return
	end

	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			rebuild()
		end
	end)

	container.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			rebuild()
		end
	end)
end

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local function OnCharacterAdded(character: Model)
	local backpack = getBackpack() or Player:WaitForChild("Backpack")
	hookContainer(character)
	hookContainer(backpack)
	rebuild()
end

if Player.Character then
	OnCharacterAdded(Player.Character)
end

Player.CharacterAdded:Connect(OnCharacterAdded)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end

	local index = KEYBINDS[input.KeyCode]
	if index and currentTools[index] then
		equipTool(currentTools[index])
	end
end)
