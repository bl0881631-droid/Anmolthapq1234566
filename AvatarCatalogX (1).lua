-- AVATAR CATALOG X (LocalScript / Delta). Preview only: your real avatar is not changed.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Market = game:GetService("MarketplaceService")
local Editor = game:GetService("AvatarEditorService")
local AssetService = game:GetService("AssetService")
local Http = game:GetService("HttpService")
local player = Players.LocalPlayer

local env = getgenv and getgenv() or _G
if env.CatalogCleanup then env.CatalogCleanup() end

local rgb = Color3.fromRGB
local WHITE, GREY, LINE, TEXT, BLUE = rgb(255, 255, 255), rgb(242, 244, 245), rgb(222, 225, 227), rgb(35, 37, 39), rgb(0, 122, 255)

-- ===== saved lists =====
local FILE = "avatar_catalog_x.json"
local saved = { favorites = {}, recent = {}, history = {} }
pcall(function()
	if isfile and isfile(FILE) then saved = Http:JSONDecode(readfile(FILE)) end
end)
local function save()
	pcall(function() if writefile then writefile(FILE, Http:JSONEncode(saved)) end end)
end
local function remember(list, value, limit)
	for i = #list, 1, -1 do
		local old = list[i]
		if old == value or (type(value) == "table" and old.id == value.id and old.kind == value.kind) then table.remove(list, i) end
	end
	table.insert(list, 1, value)
	while #list > limit do table.remove(list) end
	save()
end

-- ===== UI helpers =====
local function make(class, parent, props, radius)
	local item = Instance.new(class)
	for key, value in pairs(props) do item[key] = value end
	if radius then Instance.new("UICorner", item).CornerRadius = UDim.new(0, radius) end
	item.Parent = parent
	return item
end
local function button(parent, text, props, click)
	props.Text, props.Font, props.AutoButtonColor = text, Enum.Font.GothamBold, true
	props.TextSize = props.TextSize or 13
	props.BackgroundColor3 = props.BackgroundColor3 or GREY
	props.TextColor3 = props.TextColor3 or TEXT
	local b = make("TextButton", parent, props, 8)
	if click then b.Activated:Connect(click) end
	return b
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "AvatarCatalogX", ResetOnSpawn = false, DisplayOrder = 30 })
local W, H = 660, 350
local win = make("Frame", gui, { Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.53), BackgroundColor3 = WHITE, Active = true }, 14)
make("UIStroke", win, { Color = LINE, Thickness = 1.5 })
local view = workspace.CurrentCamera.ViewportSize
local fit = math.min(1, view.X * 0.96 / W, view.Y * 0.82 / H)
local scale = make("UIScale", win, { Scale = fit * 0.85 })
TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit }):Play()

local bar = make("Frame", win, { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Active = true })
make("TextLabel", bar, { Size = UDim2.fromOffset(150, 42), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
	Text = "Avatar Catalog X", TextColor3 = TEXT, Font = Enum.Font.GothamBlack, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
local search = make("TextBox", bar, { Size = UDim2.fromOffset(270, 30), Position = UDim2.fromOffset(170, 6), BackgroundColor3 = GREY,
	PlaceholderText = "Search name or asset ID", Text = "", ClearTextOnFocus = false, TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 13 }, 8)

local status = make("TextLabel", win, { Size = UDim2.fromOffset(440, 20), Position = UDim2.new(0, 10, 1, -24), BackgroundTransparency = 1,
	Text = "", TextColor3 = rgb(110, 114, 118), Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left })

local tabs = make("ScrollingFrame", win, { Size = UDim2.fromOffset(440, 34), Position = UDim2.fromOffset(10, 46), BackgroundTransparency = 1,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X })
make("UIListLayout", tabs, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

local grid = make("ScrollingFrame", win, { Size = UDim2.fromOffset(440, 238), Position = UDim2.fromOffset(10, 84), BackgroundColor3 = GREY,
	ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, 10)
make("UIGridLayout", grid, { CellSize = UDim2.fromOffset(102, 150), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", grid, { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6) })

local side = make("Frame", win, { Size = UDim2.fromOffset(194, 296), Position = UDim2.fromOffset(456, 46), BackgroundColor3 = GREY }, 10)
local viewport = make("ViewportFrame", side, { Size = UDim2.new(1, -8, 0, 172), Position = UDim2.fromOffset(4, 4),
	BackgroundColor3 = WHITE, Ambient = rgb(190, 190, 190), LightColor = WHITE }, 8)
local world = make("WorldModel", viewport, {})
local camera = make("Camera", viewport, {})
viewport.CurrentCamera = camera

-- ===== preview =====
local original, current, worn = nil, nil, {}
local model, building, again, angle = nil, false, false, 0

local ACCESSORY = { [8] = "Hat", [41] = "Hair", [42] = "Face", [43] = "Neck", [44] = "Shoulder", [45] = "Front", [46] = "Back",
	[47] = "Waist", [64] = "TShirt", [65] = "Shirt", [66] = "Pants", [67] = "Jacket", [68] = "Sweater", [69] = "Shorts",
	[70] = "LeftShoe", [71] = "RightShoe", [72] = "DressSkirt" }
local PROPERTY = { [2] = "GraphicTShirt", [11] = "Shirt", [12] = "Pants", [18] = "Face", [17] = "Head", [27] = "Torso",
	[28] = "RightArm", [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg" }

local function humanoid()
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

local function loadOriginal()
	if original then return true end
	local hum = humanoid()
	if not hum then return false end
	local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
	if not ok then
		ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
	end
	if ok then original, current = desc, desc:Clone() end
	return ok
end

-- ===== show the preview on your own character (your screen only) =====
local onScreen, added, hidden = false, {}, {}

local function undress()
	for _, item in ipairs(added) do item:Destroy() end
	for item, old in pairs(hidden) do
		if typeof(old) == "Instance" then item.Parent = old else item.Transparency = old end
	end
	table.clear(added)
	table.clear(hidden)
end

local function weld(handle, char)
	local mine = handle:FindFirstChildOfClass("Attachment")
	local target, limb
	for _, d in ipairs(char:GetDescendants()) do
		if mine and d:IsA("Attachment") and d.Name == mine.Name and d.Parent.Parent == char then
			target, limb = d, d.Parent
			break
		end
	end
	limb = limb or char:FindFirstChild("Head")
	if not limb then return end
	handle.Anchored, handle.CanCollide, handle.Massless = false, false, true
	for _, d in ipairs(handle:GetChildren()) do
		if d:IsA("Weld") or d:IsA("WeldConstraint") then d:Destroy() end
	end
	handle.CFrame = limb.CFrame * (target and target.CFrame or CFrame.new()) * (mine and mine.CFrame:Inverse() or CFrame.new())
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = limb, handle, handle
end

local function dress()
	undress()
	local char = player.Character
	if not onScreen or not char or not model then return end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			if handle then hidden[handle], handle.Transparency = handle.Transparency, 1 end
		elseif item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then
			hidden[item], item.Parent = char, nil
		end
	end
	for _, item in ipairs(model:GetChildren()) do
		if item:IsA("Accessory") or item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then
			local copy = item:Clone()
			copy.Parent = char
			table.insert(added, copy)
			local handle = copy:FindFirstChild("Handle")
			if handle then weld(handle, char) end
		end
	end
end

local function render()
	if building then again = true return end
	building = true
	repeat
		again = false
		local hum = humanoid()
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescription(current, hum and hum.RigType or Enum.HumanoidRigType.R15)
		end)
		if ok and gui.Parent then
			if model then model:Destroy() end
			model = result
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("LuaSourceContainer") then d:Destroy() end
			end
			model:PivotTo(CFrame.new())
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then root.Anchored = true end
			model.Parent = world
		elseif not ok then
			status.Text = "Preview failed: this game or item blocks it"
			warn(result)
		end
	until not again
	building = false
	if onScreen then pcall(dress) end
end

local function addToDescription(desc, id, assetType)
	if PROPERTY[assetType] then
		desc[PROPERTY[assetType]] = id
		return true
	end
	local kind = ACCESSORY[assetType]
	if not kind then return false end
	local list = desc:GetAccessories(true)
	local layered = assetType >= 64
	if kind == "Hair" or layered then
		for i = #list, 1, -1 do
			if list[i].AccessoryType == Enum.AccessoryType[kind] then table.remove(list, i) end
		end
	end
	local entry = { AssetId = id, AccessoryType = Enum.AccessoryType[kind], IsLayered = layered }
	if layered then entry.Order = assetType end
	table.insert(list, entry)
	desc:SetAccessories(list, true)
	return true
end

-- rebuild from the original plus every item being tried on
local function rebuild()
	if not loadOriginal() then status.Text = "Waiting for your avatar" return end
	current = original:Clone()
	for _, item in ipairs(worn) do
		local ok = pcall(function()
			if item.kind == "Bundle" then
				local details = AssetService:GetBundleDetailsAsync(item.id)
				for _, part in ipairs(details.Items) do
					if part.Type == "Asset" then
						local info = Market:GetProductInfo(part.Id)
						addToDescription(current, part.Id, info.AssetTypeId)
					end
				end
			elseif not addToDescription(current, item.id, item.assetType) then
				status.Text = "That item type can't be previewed"
			end
		end)
		if not ok then status.Text = "Couldn't load " .. item.name end
	end
	render()
end

local function findWorn(item)
	for i, other in ipairs(worn) do
		if other.id == item.id and other.kind == item.kind then return i end
	end
end

-- fill in the asset type when it is missing
local function details(item)
	if item.kind == "Bundle" or item.assetType then return true end
	local ok, info = pcall(function() return Market:GetProductInfo(item.id) end)
	if ok then item.assetType, item.name, item.creator = info.AssetTypeId, info.Name, info.Creator and info.Creator.Name end
	return ok
end

local function toggleWear(item)
	task.spawn(function()
		local at = findWorn(item)
		if at then
			table.remove(worn, at)
			status.Text = "Removed " .. item.name
		elseif details(item) then
			table.insert(worn, item)
			status.Text = "Trying on " .. item.name
		else
			status.Text = "Couldn't load that item"
			return
		end
		rebuild()
	end)
end

-- ===== cards =====
local shown = 0
local function clearGrid()
	shown = 0
	for _, child in ipairs(grid:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	grid.CanvasPosition = Vector2.zero
end

local function card(item)
	shown += 1
	local frame = make("Frame", grid, { BackgroundColor3 = WHITE, LayoutOrder = shown }, 10)
	local image = make("ImageButton", frame, { Size = UDim2.fromOffset(94, 76), Position = UDim2.fromOffset(4, 3), BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = "rbxthumb://type=" .. (item.kind == "Bundle" and "BundleThumbnail" or "Asset") .. "&id=" .. item.id .. "&w=150&h=150" })
	make("TextLabel", frame, { Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 80), BackgroundTransparency = 1,
		Text = item.name, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 11 })
	image.Activated:Connect(function()
		remember(saved.recent, item, 30)
		status.Text = string.format("%s | ID %d | %s | %s", item.name:sub(1, 26), item.id, item.creator or "?",
			item.price and ("R$ " .. item.price) or "price not shown")
	end)
	local wear
	wear = button(frame, findWorn(item) and "Remove" or "Try on", { Size = UDim2.fromOffset(62, 32), Position = UDim2.fromOffset(4, 113),
		BackgroundColor3 = BLUE, TextColor3 = WHITE, TextSize = 12 }, function()
		remember(saved.recent, item, 30)
		wear.Text = findWorn(item) and "Try on" or "Remove"
		toggleWear(item)
	end)
	local function isFavorite()
		for _, f in ipairs(saved.favorites) do
			if f.id == item.id and f.kind == item.kind then return true end
		end
		return false
	end
	local star
	star = button(frame, isFavorite() and "★" or "☆", { Size = UDim2.fromOffset(28, 32), Position = UDim2.fromOffset(70, 113), TextSize = 17 }, function()
		if isFavorite() then
			for i = #saved.favorites, 1, -1 do
				if saved.favorites[i].id == item.id and saved.favorites[i].kind == item.kind then table.remove(saved.favorites, i) end
			end
			save()
		else
			remember(saved.favorites, item, 60)
		end
		star.Text = isFavorite() and "★" or "☆"
	end)
end

-- ===== search =====
local A, B = Enum.AvatarAssetType, Enum.BundleType
local CATEGORIES = {
	{ "Hair", assets = { A.HairAccessory } },
	{ "Hats", assets = { A.Hat } },
	{ "Faces", assets = { A.Face } },
	{ "Accessories", assets = { A.FaceAccessory, A.NeckAccessory, A.ShoulderAccessory, A.FrontAccessory, A.BackAccessory, A.WaistAccessory } },
	{ "Shirts", assets = { A.Shirt } },
	{ "Pants", assets = { A.Pants } },
	{ "Shoes", bundles = { B.Shoes } },
	{ "Bundles", bundles = { B.BodyParts } },
}
local category, request, pages = CATEGORIES[1], 0, nil

local function showPage()
	for _, result in ipairs(pages:GetCurrentPage()) do
		card({ id = result.Id, name = result.Name, kind = result.ItemType == "Bundle" and "Bundle" or "Asset",
			creator = result.CreatorName, price = result.Price })
	end
	status.Text = shown == 0 and "No results" or shown .. " items" .. (pages.IsFinished and "" or " (tap More)")
end

local function runSearch()
	request += 1
	local mine, text = request, search.Text:match("^%s*(.-)%s*$")
	pages = nil
	clearGrid()
	status.Text = "Loading..."
	if text ~= "" then remember(saved.history, text, 12) end

	task.spawn(function()
		if text:match("^%d+$") then
			local item = { id = tonumber(text), kind = "Asset", name = "" }
			local ok = details(item)
			if mine ~= request then return end
			if ok then card(item) status.Text = "Found by ID" else status.Text = "No item with that asset ID" end
			return
		end
		local ok, result = pcall(function()
			local params = CatalogSearchParams.new()
			params.SearchKeyword = text
			if category.assets then params.AssetTypes = category.assets else params.BundleTypes = category.bundles end
			return Editor:SearchCatalog(params)
		end)
		if mine ~= request then return end
		if not ok then
			status.Text = "Catalog search failed here. Try an asset ID."
			warn(result)
			return
		end
		pages = result
		showPage()
	end)
	task.delay(12, function()
		if mine == request and status.Text == "Loading..." then
			request += 1
			status.Text = "Timed out. Tap the category to retry."
		end
	end)
end

local function showList(list, label)
	request += 1
	pages = nil
	clearGrid()
	for _, item in ipairs(list) do card(item) end
	status.Text = #list == 0 and "Nothing in " .. label .. " yet" or label
end

local tabButtons = {}
local function select(b)
	for _, other in ipairs(tabButtons) do
		other.BackgroundColor3, other.TextColor3 = GREY, TEXT
	end
	b.BackgroundColor3, b.TextColor3 = TEXT, WHITE
end
local function tab(text, order, click)
	local b
	b = button(tabs, text, { Size = UDim2.fromOffset(#text * 7 + 24, 32), LayoutOrder = order }, function()
		select(b)
		click()
	end)
	table.insert(tabButtons, b)
	return b
end
for i, info in ipairs(CATEGORIES) do
	local b = tab(info[1], i, function() category = info runSearch() end)
	if i == 1 then select(b) end
end
tab("★ Favorites", 20, function() showList(saved.favorites, "Favorites") end)
tab("Recent", 21, function() showList(saved.recent, "Recently viewed") end)
tab("Wearing", 22, function() showList(worn, "Trying on") end)
tab("History", 23, function()
	request += 1
	clearGrid()
	for i, term in ipairs(saved.history) do
		button(grid, term, { LayoutOrder = i, BackgroundColor3 = WHITE, TextWrapped = true }, function()
			search.Text = term
			runSearch()
		end)
	end
	status.Text = #saved.history == 0 and "No searches yet" or "Tap a past search"
end)

search.FocusLost:Connect(function(enter)
	if enter then runSearch() end
end)
button(bar, "Search", { Size = UDim2.fromOffset(64, 30), Position = UDim2.fromOffset(446, 6), BackgroundColor3 = BLUE, TextColor3 = WHITE }, runSearch)
button(bar, "More", { Size = UDim2.fromOffset(52, 30), Position = UDim2.fromOffset(516, 6) }, function()
	if not pages or pages.IsFinished then status.Text = "No more results" return end
	local mine = request
	task.spawn(function()
		local ok = pcall(function() pages:AdvanceToNextPageAsync() end)
		if mine == request and ok then showPage() elseif not ok then status.Text = "Couldn't load more" end
	end)
end)

-- ===== preview controls =====
local turning = true
button(side, "Turn: on", { Size = UDim2.new(0.5, -6, 0, 34), Position = UDim2.fromOffset(4, 218), BackgroundColor3 = WHITE }, function()
	turning = not turning
end)
button(side, "Reset", { Size = UDim2.new(0.5, -6, 0, 34), Position = UDim2.new(0.5, 2, 0, 218), BackgroundColor3 = rgb(255, 226, 226) }, function()
	table.clear(worn)
	task.spawn(rebuild)
	status.Text = "Preview reset to your avatar"
end)
local show
show = button(side, "Show on me: off", { Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 180), BackgroundColor3 = BLUE,
	TextColor3 = WHITE }, function()
	onScreen = not onScreen
	show.Text = onScreen and "Show on me: on" or "Show on me: off"
	local ok = pcall(dress)
	status.Text = not ok and "Couldn't show it on your character" or onScreen and "Only you can see this look" or "Back to your avatar"
end)
local respawn = player.CharacterAdded:Connect(function()
	table.clear(added)
	table.clear(hidden)
	original = nil
	task.delay(2, rebuild)
end)

local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CatalogWear")
button(side, remote and "Confirm and wear" or "Preview only here", { Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 256),
	BackgroundColor3 = remote and rgb(0, 176, 111) or LINE, TextColor3 = remote and WHITE or TEXT }, function()
	if not remote then status.Text = "Wearing needs CatalogServer in your own game" return end
	local ids = {}
	for _, item in ipairs(worn) do table.insert(ids, { id = item.id, kind = item.kind }) end
	local ok, message = pcall(function() return remote:InvokeServer(ids) end)
	status.Text = ok and message or "Server didn't respond"
end)

-- ===== window =====
local open = button(gui, "🛍️", { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.4, 0), Visible = false,
	BackgroundColor3 = WHITE, TextSize = 22 })
open.Activated:Connect(function() win.Visible, open.Visible = true, false end)
button(bar, "–", { Size = UDim2.fromOffset(32, 30), Position = UDim2.new(1, -72, 0, 6), TextSize = 18 }, function()
	win.Visible, open.Visible = false, true
end)
button(bar, "✕", { Size = UDim2.fromOffset(32, 30), Position = UDim2.new(1, -36, 0, 6), BackgroundColor3 = rgb(255, 226, 226) }, function()
	env.CatalogCleanup()
end)

local drag, from, start
bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		drag, from, start = input, input.Position, win.Position
	end
end)
local moved = UIS.InputChanged:Connect(function(input)
	if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - from
		win.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
	end
end)
local ended = UIS.InputEnded:Connect(function(input)
	if input == drag or input.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
end)

local spin = RunService.RenderStepped:Connect(function(dt)
	if not model then return end
	if turning then angle += dt * 0.6 end
	local centre = model:GetBoundingBox().Position
	camera.CFrame = CFrame.lookAt(centre + Vector3.new(math.sin(angle) * 9, 0.5, -math.cos(angle) * 9), centre)
	camera.FieldOfView = 40
end)

env.CatalogCleanup = function()
	moved:Disconnect()
	ended:Disconnect()
	spin:Disconnect()
	respawn:Disconnect()
	pcall(undress)
	gui:Destroy()
end

task.spawn(rebuild)
runSearch()
