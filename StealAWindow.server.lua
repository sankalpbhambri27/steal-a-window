--[[
	STEAL A WINDOW 🪟
	Put this ONE Script in: ServerScriptService  (start from the Baseplate template)

	How the game works:
	  * Windows appear in 6 rarity areas in the middle of the map, in WINDOW TOWN
	  * Grab one (the Normal Window is free, rarer ones cost coins)
	  * Carry it back to YOUR base - every window earns coins every second
	  * Sneak into other players' bases and STEAL their windows!
	  * Hit a thief with your bat and the stolen window goes back to its owner
	  * Step on your base's LOCK pad to stop stealing for a while
	  * If you die while carrying a window, you drop it
	    (a stolen one goes back to its owner)
	  * Game pass windows are bought in the shop and can't be stolen

	Want to change the game? Edit SETTINGS, AREAS, WINDOW_TYPES and GAME_PASSES below!
]]

local Players = game:GetService("Players")

-----------------------------------------------------------------------------
-- SETTINGS (change these numbers to change the game)
-----------------------------------------------------------------------------

local SETTINGS = {
	NumBases = 6, -- how many bases (= how many players per server). Set Max Players to the same number!
	BaseDistance = 110, -- how far bases are from Window Town
	WildLifetime = 40, -- seconds before an unclaimed window disappears
	NormalSpeed = 16, -- normal walking speed
	CarrySpeed = 12, -- walking speed while carrying a window (heavy!)
	StartCoins = 0,
	LockTime = 40, -- seconds your base stays locked after you press LOCK
	LockCooldown = 15, -- seconds before you can lock again (your base is open!)
	BatRange = 7, -- how far the bat reaches
	BatCooldown = 0.6, -- seconds between bat swings
	BatKnockback = 60, -- how hard the bat pushes people
}

-- The 6 AREAS of Window Town. Each area only spawns its own windows.
-- SpawnEvery = seconds between new windows in that area (rare areas are slower!)
local AREAS = {
	{ Name = "COMMON", Color = Color3.fromRGB(200, 200, 200), SpawnEvery = 3, Pads = 4 },
	{ Name = "RARE", Color = Color3.fromRGB(60, 140, 255), SpawnEvery = 6, Pads = 3 },
	{ Name = "EPIC", Color = Color3.fromRGB(170, 70, 255), SpawnEvery = 10, Pads = 3 },
	{ Name = "LEGENDARY", Color = Color3.fromRGB(255, 190, 30), SpawnEvery = 18, Pads = 2 },
	{ Name = "MYTHICAL", Color = Color3.fromRGB(255, 50, 80), SpawnEvery = 30, Pads = 2 },
	{ Name = "ETERNAL", Color = Color3.fromRGB(255, 255, 255), SpawnEvery = 60, Pads = 1, Rainbow = true },
}

-- All the windows! Area = which area number it spawns in (1 = COMMON ... 6 = ETERNAL)
local WINDOW_TYPES = {
	{
		Name = "Normal Window",
		Area = 1,
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
		Income = 1,
		Price = 0,
	},
	{
		Name = "Rare Window",
		Area = 2,
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Income = 3,
		Price = 15,
	},
	{
		Name = "Blue Window",
		Area = 2,
		Color = Color3.fromRGB(40, 90, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Income = 3,
		Price = 15,
	},
	{
		Name = "Red Window",
		Area = 3,
		Color = Color3.fromRGB(255, 40, 40),
		Material = Enum.Material.Neon,
		Transparency = 0.1,
		Income = 8,
		Price = 60,
	},
	{
		Name = "Yellow Window",
		Area = 3,
		Color = Color3.fromRGB(255, 230, 40),
		Material = Enum.Material.Neon,
		Transparency = 0.1,
		Income = 8,
		Price = 60,
	},
	{
		Name = "Purple Window",
		Area = 4,
		Color = Color3.fromRGB(160, 50, 255),
		Material = Enum.Material.Neon,
		Transparency = 0,
		Income = 25,
		Price = 250,
	},
	{
		Name = "Boss Fight Window",
		Area = 5,
		Color = Color3.fromRGB(120, 0, 20),
		Material = Enum.Material.Neon,
		Transparency = 0,
		Income = 80,
		Price = 1000,
		Big = true, -- a giant scary window
	},
	{
		Name = "Rainbow Window",
		Area = 6,
		Color = Color3.fromRGB(255, 0, 0),
		Material = Enum.Material.Neon,
		Transparency = 0,
		Income = 300,
		Price = 5000,
		Rainbow = true, -- THE BEST WINDOW! changes colour all the time
	},

	-- 💎 GAME PASS windows: you only get these by buying the game pass.
	-- They can't be stolen.
	{
		Name = "Strawberry Elephant Window",
		Area = 6,
		Color = Color3.fromRGB(255, 90, 140),
		Material = Enum.Material.Neon,
		Transparency = 0,
		Income = 500,
		Price = 0,
		Big = true,
		PassOnly = true,
	},
	{
		Name = "Tung Tung Sahur Window",
		Area = 6,
		Color = Color3.fromRGB(165, 110, 60),
		Material = Enum.Material.Wood,
		Transparency = 0,
		Income = 500,
		Price = 0,
		Big = true,
		PassOnly = true,
	},
}

-- 💎 GAME PASSES
-- Make the passes on create.roblox.com, then paste each pass's ID number here.
-- (0 = not set up yet). The real price is set on create.roblox.com -
-- "Robux" here is only the number shown in the shop, so keep them the same!
local GAME_PASSES = {
	{ Id = 0, Robux = 500, Window = "Strawberry Elephant Window" },
	{ Id = 0, Robux = 700, Window = "Tung Tung Sahur Window" },
}

local BASE_COLORS = {
	Color3.fromRGB(230, 70, 70),
	Color3.fromRGB(70, 140, 230),
	Color3.fromRGB(70, 200, 100),
	Color3.fromRGB(240, 200, 50),
	Color3.fromRGB(170, 80, 220),
	Color3.fromRGB(240, 130, 40),
}

-----------------------------------------------------------------------------
-- Building helpers
-----------------------------------------------------------------------------

local world = Instance.new("Folder")
world.Name = "StealAWindowWorld"
world.Parent = workspace

local function newPart(parent, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function addLabel(part, text, color, offsetY, width, height, small)
	local gui = Instance.new("BillboardGui")
	if small then
		-- Small labels (on windows) stay the same size on screen and only show up close,
		-- so they never get giant when your camera is right next to them
		gui.Size = UDim2.new(0, width or 200, 0, height or 50)
		gui.MaxDistance = 45
	else
		-- Big signs are sized in studs, so they get smaller when you're far away
		gui.Size = UDim2.new((width or 200) / 20, 0, (height or 50) / 20, 0)
		gui.MaxDistance = 120
	end
	gui.StudsOffset = Vector3.new(0, offsetY or 3, 0)
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	return label
end

local function invisibleAnchor(parent, cframe)
	local p = newPart(parent, Vector3.new(1, 1, 1), cframe, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

-- Pops up a big message on one player's screen
local function showMessage(player, text, seconds)
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end
	local old = playerGui:FindFirstChild("WindowMessage")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "WindowMessage"
	gui.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0.1, 0)
	label.Position = UDim2.new(0.2, 0, 0.15, 0)
	label.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(255, 230, 90)
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = label

	gui.Parent = playerGui
	task.delay(seconds or 3, function()
		gui:Destroy()
	end)
end

local function showMessageToAll(text, seconds)
	for _, player in ipairs(Players:GetPlayers()) do
		showMessage(player, text, seconds)
	end
end

-----------------------------------------------------------------------------
-- Build WINDOW TOWN (the middle of the map)
-----------------------------------------------------------------------------

local town = Instance.new("Folder")
town.Name = "WindowTown"
town.Parent = world

newPart(town, Vector3.new(130, 0.2, 130), CFrame.new(0, 0.1, 0), Color3.fromRGB(90, 90, 105), Enum.Material.Concrete)
addLabel(invisibleAnchor(town, CFrame.new(0, 22, 0)), "🪟 WINDOW TOWN 🪟", Color3.fromRGB(255, 230, 90), 0, 420, 70)

local rainbowParts = {} -- parts that cycle through rainbow colours

-- The 6 areas, in a circle. Each one has glowing pads where its windows appear.
for areaIndex, area in ipairs(AREAS) do
	local angle = (areaIndex - 1) / #AREAS * math.pi * 2
	local center = Vector3.new(math.cos(angle) * 45, 0.3, math.sin(angle) * 45)
	local cf = CFrame.lookAt(center, Vector3.new(0, 0.3, 0))

	local floor = newPart(town, Vector3.new(30, 0.4, 30), cf, area.Color:Lerp(Color3.new(0, 0, 0), 0.4))
	local border = newPart(town, Vector3.new(32, 0.2, 32), cf * CFrame.new(0, -0.05, 0), area.Color, Enum.Material.Neon)
	if area.Rainbow then
		table.insert(rainbowParts, border)
	end

	local label = addLabel(invisibleAnchor(town, cf * CFrame.new(0, 14, 0)), area.Name .. " AREA", area.Color, 0, 300, 60)
	area.label = label

	area.pads = {}
	for p = 1, area.Pads do
		local x = (p - (area.Pads + 1) / 2) * 8
		local padCf = cf * CFrame.new(x, 0.25, 0)
		local pad = newPart(town, Vector3.new(6, 0.2, 6), padCf, Color3.new(1, 1, 1), Enum.Material.Neon)
		pad.Transparency = 0.5
		table.insert(area.pads, { position = padCf.Position, window = nil })
	end
end

-----------------------------------------------------------------------------
-- Build the player BASES (in a circle around Window Town)
-----------------------------------------------------------------------------

local bases = {}

for i = 1, SETTINGS.NumBases do
	local angle = (i - 1) / SETTINGS.NumBases * math.pi * 2 + math.pi / SETTINGS.NumBases
	local center = Vector3.new(math.cos(angle) * SETTINGS.BaseDistance, 0.5, math.sin(angle) * SETTINGS.BaseDistance)
	local cf = CFrame.lookAt(center, Vector3.new(0, 0.5, 0)) -- the front faces Window Town

	local color = BASE_COLORS[(i - 1) % #BASE_COLORS + 1]
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)

	local folder = Instance.new("Folder")
	folder.Name = "Base" .. i
	folder.Parent = world

	newPart(folder, Vector3.new(44, 1, 44), cf, color) -- floor
	newPart(folder, Vector3.new(44, 12, 1), cf * CFrame.new(0, 6.5, 22.5), dark) -- back wall
	newPart(folder, Vector3.new(1, 4, 44), cf * CFrame.new(22.5, 2.5, 0), dark) -- side wall
	newPart(folder, Vector3.new(1, 4, 44), cf * CFrame.new(-22.5, 2.5, 0), dark) -- side wall

	-- 8 spots where windows go
	local slots = {}
	for _, z in ipairs({ 8, 16 }) do
		for _, x in ipairs({ -15, -5, 5, 15 }) do
			newPart(folder, Vector3.new(7, 0.2, 3), cf * CFrame.new(x, 0.6, z), dark)
			table.insert(slots, { cframe = cf * CFrame.new(x, 4.1, z), window = nil })
		end
	end

	local sign = addLabel(invisibleAnchor(folder, cf * CFrame.new(0, 16, 22)), "Empty Base", Color3.new(1, 1, 1), 0, 320, 80)

	-- LOCK button (owner steps on it to lock the base)
	local lockButton = newPart(folder, Vector3.new(6, 0.4, 6), cf * CFrame.new(16, 0.7, -15), Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
	lockButton.Name = "LockButton"
	local lockLabel = addLabel(lockButton, "🔒 STEP TO LOCK", Color3.fromRGB(255, 120, 120), 3, 200, 45)

	-- Red force field across the front, only shown while locked
	local barrier = newPart(folder, Vector3.new(44, 14, 0.5), cf * CFrame.new(0, 7.5, -22.5), Color3.fromRGB(255, 40, 40), Enum.Material.ForceField)
	barrier.Transparency = 1
	barrier.CanCollide = false

	bases[i] = {
		cframe = cf,
		owner = nil,
		slots = slots,
		sign = sign,
		folder = folder,
		lockButton = lockButton,
		lockLabel = lockLabel,
		barrier = barrier,
		lockedUntil = 0,
		cooldownUntil = 0,
	}
end

-----------------------------------------------------------------------------
-- Game state
-----------------------------------------------------------------------------

local windows = {} -- [model] = info about that window
local carrying = {} -- [player] = info of the window they are carrying
local playerBase = {} -- [player] = their base

local onPromptTriggered -- defined further down

local function setSpeed(player, speed)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.WalkSpeed = speed
	end
end

local function freeSlot(base)
	for index, slot in ipairs(base.slots) do
		if not slot.window then
			return index
		end
	end
	return nil
end

local function updateWindowCount(player)
	local base = playerBase[player]
	local stats = player:FindFirstChild("leaderstats")
	if not base or not stats then
		return
	end
	local count = 0
	for _, slot in ipairs(base.slots) do
		if slot.window then
			count += 1
		end
	end
	stats.Windows.Value = count
end

local function updatePrompt(info)
	local prompt = info.prompt
	if info.state == "wild" then
		prompt.Enabled = true
		prompt.HoldDuration = 0.3
		if info.kind.Price > 0 then
			prompt.ActionText = "Buy for " .. info.kind.Price .. " coins"
		else
			prompt.ActionText = "Grab (FREE!)"
		end
	elseif info.state == "placed" then
		-- Can't steal from a locked base, and game pass windows can't be stolen
		local locked = info.base and os.clock() < info.base.lockedUntil
		prompt.Enabled = not locked and not info.kind.PassOnly
		prompt.HoldDuration = 1.5 -- stealing takes a bit longer!
		prompt.ActionText = "STEAL!"
	else
		prompt.Enabled = false
	end
end

-----------------------------------------------------------------------------
-- Windows
-----------------------------------------------------------------------------

local function makeWindow(kind)
	local model = Instance.new("Model")
	model.Name = kind.Name

	local s = kind.Big and 1.4 or 1 -- Boss Fight Window is bigger!
	local white = kind.Big and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(245, 245, 245)
	local frame = newPart(model, Vector3.new(5 * s, 6 * s, 0.4), CFrame.new(), white)
	frame.Name = "Frame"
	frame.CanCollide = false

	local glass = newPart(model, Vector3.new(4.2 * s, 5.2 * s, 0.5), CFrame.new(), kind.Color, kind.Material)
	glass.Transparency = kind.Transparency
	if kind.Rainbow then
		table.insert(rainbowParts, glass)
	end
	local barUp = newPart(model, Vector3.new(0.3, 5.2 * s, 0.6), CFrame.new(), white)
	local barAcross = newPart(model, Vector3.new(4.2 * s, 0.3, 0.6), CFrame.new(), white)

	for _, part in ipairs({ glass, barUp, barAcross }) do
		part.Anchored = false
		part.CanCollide = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = frame
		weld.Part1 = part
		weld.Parent = frame
	end
	model.PrimaryPart = frame

	local area = AREAS[kind.Area]
	addLabel(
		frame,
		string.format("%s\n%s  •  +%d/s", kind.Name, kind.PassOnly and "💎 GAME PASS" or area.Name, kind.Income),
		kind.PassOnly and Color3.fromRGB(120, 255, 255) or area.Color,
		4.5 * s,
		170,
		50,
		true -- small label
	)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = kind.Name
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 10
	prompt.Parent = frame

	local info = { model = model, kind = kind, prompt = prompt, state = "wild" }
	windows[model] = info

	prompt.Triggered:Connect(function(player)
		onPromptTriggered(player, info)
	end)

	return info
end

local function removeFromSlot(info)
	if info.base and info.slotIndex then
		info.base.slots[info.slotIndex].window = nil
	end
	info.base = nil
	info.slotIndex = nil
end

local function destroyWindow(info)
	removeFromSlot(info)
	if info.pad then
		info.pad.window = nil
		info.pad = nil
	end
	if info.diedConnection then
		info.diedConnection:Disconnect()
	end
	if info.carrier and carrying[info.carrier] == info then
		carrying[info.carrier] = nil
		setSpeed(info.carrier, SETTINGS.NormalSpeed)
	end
	windows[info.model] = nil
	info.model:Destroy()
end

local function placeInSlot(info, base, slotIndex)
	if info.carryWeld then
		info.carryWeld:Destroy()
		info.carryWeld = nil
	end
	if info.diedConnection then
		info.diedConnection:Disconnect()
		info.diedConnection = nil
	end

	local frame = info.model.PrimaryPart
	frame.Anchored = true
	info.model:PivotTo(base.slots[slotIndex].cframe)
	info.model.Parent = base.folder

	base.slots[slotIndex].window = info
	info.base = base
	info.slotIndex = slotIndex
	info.owner = base.owner
	info.state = "placed"
	info.carrier = nil
	info.stolenFrom = nil
	updatePrompt(info)
end

-- Called when a carrier dies, leaves, or gets caught
local function dropCarried(player)
	local info = carrying[player]
	if not info then
		return
	end
	carrying[player] = nil
	setSpeed(player, SETTINGS.NormalSpeed)
	if info.diedConnection then
		info.diedConnection:Disconnect()
		info.diedConnection = nil
	end
	info.carrier = nil

	-- A stolen window goes back to its owner
	local owner = info.stolenFrom
	local ownerBase = owner and owner.Parent and playerBase[owner]
	if ownerBase then
		local index = info.returnSlot
		if not (info.returnBase == ownerBase and index and not ownerBase.slots[index].window) then
			index = freeSlot(ownerBase)
		end
		if index then
			placeInSlot(info, ownerBase, index)
			updateWindowCount(owner)
			return
		end
	end

	destroyWindow(info)
end

local function startCarrying(player, info, stolenFrom)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false
	end

	if info.pad then
		info.pad.window = nil
		info.pad = nil
	end
	info.returnBase = info.base
	info.returnSlot = info.slotIndex
	removeFromSlot(info)

	info.state = "carried"
	info.carrier = player
	info.stolenFrom = stolenFrom
	carrying[player] = info
	updatePrompt(info)

	-- Stick the window on the player's back
	local frame = info.model.PrimaryPart
	frame.Anchored = true
	info.model.Parent = world
	info.model:PivotTo(root.CFrame * CFrame.new(0, 1, 1.4))
	for _, part in ipairs(info.model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Massless = true
		end
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = frame
	weld.Parent = frame
	frame.Anchored = false
	info.carryWeld = weld

	humanoid.WalkSpeed = SETTINGS.CarrySpeed
	info.diedConnection = humanoid.Died:Connect(function()
		dropCarried(player)
	end)
	return true
end

local function deposit(player, info)
	local base = playerBase[player]
	local index = freeSlot(base)
	if not index then
		if not info.warnedFull then
			info.warnedFull = true
			showMessage(player, "Your base is FULL! (8 windows max)", 3)
		end
		return
	end

	carrying[player] = nil
	setSpeed(player, SETTINGS.NormalSpeed)
	local victim = info.stolenFrom
	info.warnedFull = nil

	placeInSlot(info, base, index)
	updateWindowCount(player)

	if victim and victim.Parent then
		updateWindowCount(victim)
		showMessage(victim, "😱 " .. player.DisplayName .. " stole your " .. info.kind.Name .. "!", 3)
		showMessage(player, "😎 You stole a " .. info.kind.Name .. "!", 3)
	else
		showMessage(player, "✅ " .. info.kind.Name .. " added to your base! +" .. info.kind.Income .. "/s", 3)
	end
end

onPromptTriggered = function(player, info)
	if not windows[info.model] then
		return
	end
	if carrying[player] then
		showMessage(player, "You're already carrying a window!", 2)
		return
	end
	if not playerBase[player] then
		showMessage(player, "No free base for you right now, sorry!", 3)
		return
	end

	if info.state == "wild" then
		local coins = player.leaderstats.Coins
		local price = info.kind.Price
		if coins.Value < price then
			showMessage(player, "You need " .. price .. " coins for this one!", 2)
			return
		end
		if startCarrying(player, info, nil) then
			coins.Value -= price
			showMessage(player, "Take it back to your base!", 2)
		end
	elseif info.state == "placed" then
		local victim = info.owner
		if victim == player then
			showMessage(player, "That's already YOUR window!", 2)
			return
		end
		if info.kind.PassOnly then
			showMessage(player, "💎 Game pass windows can't be stolen!", 2)
			return
		end
		if info.base and os.clock() < info.base.lockedUntil then
			showMessage(player, "🔒 This base is LOCKED!", 2)
			return
		end
		if startCarrying(player, info, victim) then
			if victim and victim.Parent then
				updateWindowCount(victim)
				showMessage(victim, "🚨 " .. player.DisplayName .. " is stealing your " .. info.kind.Name .. "! CATCH THEM!", 3)
			end
			showMessage(player, "RUN back to your base before they catch you!", 3)
		end
	end
end

-----------------------------------------------------------------------------
-- SAVING (coins + windows are saved when you leave, and come back when you join)
-- Only works in the published game (or in Studio with API access turned on)
-----------------------------------------------------------------------------

local DataStoreService = game:GetService("DataStoreService")
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("StealAWindow_v1")
end)

local dataLoaded = {} -- [player] = true once their save loaded OK (so we never overwrite a save with nothing)

local function kindByName(name)
	for _, kind in ipairs(WINDOW_TYPES) do
		if kind.Name == name then
			return kind
		end
	end
	return nil
end

-- Takes a "photo" of what the player has right now
local function snapshot(player)
	local stats = player:FindFirstChild("leaderstats")
	local base = playerBase[player]
	if not stats then
		return nil
	end
	local list = {}
	if base then
		for _, slot in ipairs(base.slots) do
			if slot.window and not slot.window.kind.PassOnly then
				table.insert(list, slot.window.kind.Name)
			end
		end
	end
	return { Coins = stats.Coins.Value, Windows = list }
end

local function saveSnapshot(player, data)
	if not store or not data or not dataLoaded[player] then
		return false
	end
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
	end)
	if not ok then
		warn("Could not save " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

local function loadData(player)
	if not store then
		return nil, false
	end
	local ok, data = pcall(function()
		return store:GetAsync("player_" .. player.UserId)
	end)
	if not ok then
		warn("Saving is OFF here (normal in Studio). It works in the published game. " .. tostring(data))
		return nil, false
	end
	return data, true
end

-----------------------------------------------------------------------------
-- Players joining and leaving
-----------------------------------------------------------------------------

local function onCharacterAdded(player, character)
	local base = playerBase[player]
	if not base then
		return
	end
	character:WaitForChild("HumanoidRootPart")
	task.wait() -- let the character finish spawning
	character:PivotTo(base.cframe * CFrame.new(0, 4, 0)) -- spawn at your base
end

local function onPlayerAdded(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats" -- this exact name shows it on the leaderboard

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = SETTINGS.StartCoins
	coins.Parent = stats

	local count = Instance.new("IntValue")
	count.Name = "Windows"
	count.Parent = stats

	stats.Parent = player

	for _, base in ipairs(bases) do
		if not base.owner then
			base.owner = player
			playerBase[player] = base
			base.sign.Text = player.DisplayName .. "'s Base"
			break
		end
	end

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- If your character disappears (reset, fell off the map...), drop what you carry
	player.CharacterRemoving:Connect(function()
		dropCarried(player)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end

	-- Load saved coins + windows
	local data, ok = loadData(player)
	if not player.Parent then
		return -- left while loading
	end
	dataLoaded[player] = ok
	if type(data) == "table" then
		coins.Value = tonumber(data.Coins) or SETTINGS.StartCoins
		local base = playerBase[player]
		if base and type(data.Windows) == "table" then
			for _, name in ipairs(data.Windows) do
				local kind = kindByName(name)
				local index = freeSlot(base)
				if kind and not kind.PassOnly and index then
					placeInSlot(makeWindow(kind), base, index)
				end
			end
			updateWindowCount(player)
		end
		showMessage(player, "👋 Welcome back! Your windows are in your base.", 3)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	dropCarried(player)

	-- Save first (take the "photo" before the base gets cleared)
	local data = snapshot(player)
	task.spawn(function()
		saveSnapshot(player, data)
		dataLoaded[player] = nil
	end)

	local base = playerBase[player]
	if base then
		for _, slot in ipairs(base.slots) do
			if slot.window then
				destroyWindow(slot.window)
			end
		end
		base.owner = nil
		base.sign.Text = "Empty Base"
		-- reset the lock so the next owner starts fresh
		base.lockedUntil = 0
		base.cooldownUntil = 0
		base.barrier.Transparency = 1
	end
	playerBase[player] = nil

	-- If someone was stealing from this player, they get to keep it
	for _, info in pairs(windows) do
		if info.stolenFrom == player then
			info.stolenFrom = nil
		end
	end
end)

-----------------------------------------------------------------------------
-- Game loops
-----------------------------------------------------------------------------

-- Spawns one window in an area (if it has a free pad)
local function spawnInArea(areaIndex)
	local area = AREAS[areaIndex]

	local freePads = {}
	for _, pad in ipairs(area.pads) do
		if not pad.window then
			table.insert(freePads, pad)
		end
	end
	if #freePads == 0 then
		return
	end

	local choices = {}
	for _, kind in ipairs(WINDOW_TYPES) do
		if kind.Area == areaIndex and not kind.PassOnly then
			table.insert(choices, kind)
		end
	end
	if #choices == 0 then
		return
	end

	local pad = freePads[math.random(1, #freePads)]
	local kind = choices[math.random(1, #choices)]
	local info = makeWindow(kind)
	info.pad = pad
	pad.window = info

	local height = Vector3.new(0, kind.Big and 4.8 or 3.6, 0)
	info.model:PivotTo(CFrame.lookAt(pad.position + height, height))
	info.model.Parent = world
	updatePrompt(info)

	if areaIndex >= 4 then
		showMessageToAll("✨ A " .. kind.Name .. " appeared in the " .. area.Name .. " AREA! ✨", 3)
	end

	task.delay(SETTINGS.WildLifetime, function()
		if windows[info.model] and info.state == "wild" then
			destroyWindow(info)
		end
	end)
end

-- Each area spawns windows on its own timer
for areaIndex, area in ipairs(AREAS) do
	task.spawn(function()
		while true do
			task.wait(area.SpawnEvery)
			spawnInArea(areaIndex)
		end
	end)
end

-- Rainbow parts (Rainbow Window + ETERNAL area) keep changing colour
task.spawn(function()
	while true do
		local hue = (os.clock() * 0.25) % 1
		local color = Color3.fromHSV(hue, 1, 1)
		for i = #rainbowParts, 1, -1 do
			local part = rainbowParts[i]
			if part.Parent then
				part.Color = color
			else
				table.remove(rainbowParts, i) -- that window was destroyed
			end
		end
		AREAS[6].label.TextColor3 = color
		task.wait(0.05)
	end
end)

-- Every second: windows earn coins for their owners
task.spawn(function()
	while true do
		task.wait(1)
		for _, base in ipairs(bases) do
			local owner = base.owner
			if owner and owner.Parent then
				local income = 0
				for _, slot in ipairs(base.slots) do
					if slot.window then
						income += slot.window.kind.Income
					end
				end
				local stats = owner:FindFirstChild("leaderstats")
				if stats then
					stats.Coins.Value += income
				end
				base.sign.Text = owner.DisplayName .. "'s Base\n💰 " .. income .. " coins/sec"
			end
		end
	end
end)

-- Check carriers: did they make it home? did the owner catch them?
task.spawn(function()
	while true do
		task.wait(0.15)
		for player, info in pairs(carrying) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				continue
			end

			-- Made it home?
			local base = playerBase[player]
			if base then
				local rel = base.cframe:PointToObjectSpace(root.Position)
				if math.abs(rel.X) <= 22 and math.abs(rel.Z) <= 22 and rel.Y < 20 then
					deposit(player, info)
				end
			end
		end
	end
end)

-----------------------------------------------------------------------------
-- BASE LOCK 🔒
-----------------------------------------------------------------------------

local function refreshBasePrompts(base)
	for _, slot in ipairs(base.slots) do
		if slot.window then
			updatePrompt(slot.window)
		end
	end
end

-- Returns true if the base got locked
local function lockBase(base, player)
	if not player or player ~= base.owner then
		return false -- only the owner can lock their base
	end
	local now = os.clock()
	if now < base.lockedUntil or now < base.cooldownUntil then
		return false
	end
	base.lockedUntil = now + SETTINGS.LockTime
	base.cooldownUntil = base.lockedUntil + SETTINGS.LockCooldown
	base.barrier.Transparency = 0.4
	refreshBasePrompts(base)
	showMessage(player, "🔒 Base LOCKED for " .. SETTINGS.LockTime .. " seconds!", 2)
	return true
end

for _, base in ipairs(bases) do
	base.lockButton.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		lockBase(base, character and Players:GetPlayerFromCharacter(character))
	end)
end

-- Updates the lock countdowns
task.spawn(function()
	while true do
		task.wait(0.5)
		local now = os.clock()
		for _, base in ipairs(bases) do
			if now < base.lockedUntil then
				base.lockLabel.Text = "🔒 LOCKED " .. math.ceil(base.lockedUntil - now) .. "s"
			else
				if base.barrier.Transparency < 1 then
					-- the lock just ran out
					base.barrier.Transparency = 1
					refreshBasePrompts(base)
					if base.owner then
						showMessage(base.owner, "🔓 Your base is UNLOCKED! Watch out!", 2)
					end
				end
				if now < base.cooldownUntil then
					base.lockLabel.Text = "⏳ Lock ready in " .. math.ceil(base.cooldownUntil - now) .. "s"
				else
					base.lockLabel.Text = "🔒 STEP TO LOCK"
				end
			end
		end
	end
end)

-----------------------------------------------------------------------------
-- THE BAT 🏏  (hit a thief and they drop your window!)
-----------------------------------------------------------------------------

local bat = Instance.new("Tool")
bat.Name = "Bat"
bat.CanBeDropped = false
bat.ToolTip = "Hit thieves to make them drop your window!"

local batHandle = Instance.new("Part")
batHandle.Name = "Handle"
batHandle.Size = Vector3.new(0.7, 0.7, 4.5)
batHandle.Color = Color3.fromRGB(150, 95, 50)
batHandle.Material = Enum.Material.Wood
batHandle.CanCollide = false
batHandle.Parent = bat

local NORMAL_GRIP = CFrame.new(0, 0, -1.6)
local SWING_GRIP = NORMAL_GRIP * CFrame.Angles(math.rad(-70), 0, 0)
bat.Grip = NORMAL_GRIP

local lastSwing = {}

local function knockBack(targetRoot, direction)
	local attachment = targetRoot:FindFirstChild("RootAttachment") or Instance.new("Attachment", targetRoot)
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.MaxForce = math.huge
	push.VectorVelocity = direction * SETTINGS.BatKnockback + Vector3.new(0, 30, 0)
	push.Parent = targetRoot
	task.delay(0.2, function()
		push:Destroy()
	end)
end

local function onSwing(tool)
	local character = tool.Parent
	local player = Players:GetPlayerFromCharacter(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not player or not root then
		return
	end
	if lastSwing[player] and os.clock() - lastSwing[player] < SETTINGS.BatCooldown then
		return
	end
	lastSwing[player] = os.clock()

	-- swing animation
	tool.Grip = SWING_GRIP
	task.delay(0.2, function()
		tool.Grip = NORMAL_GRIP
	end)

	-- hit everyone close in front of you
	for _, other in ipairs(Players:GetPlayers()) do
		if other == player then
			continue
		end
		local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local otherHumanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
		if not otherRoot or not otherHumanoid or otherHumanoid.Health <= 0 then
			continue
		end
		local offset = otherRoot.Position - root.Position
		local inFront = offset.Unit:Dot(root.CFrame.LookVector) > 0.3
		if offset.Magnitude <= SETTINGS.BatRange and inFront then
			local direction = Vector3.new(offset.X, 0, offset.Z).Unit
			knockBack(otherRoot, direction)

			local info = carrying[other]
			if info and info.stolenFrom then
				local owner = info.stolenFrom
				dropCarried(other) -- the stolen window goes back to its owner
				showMessage(other, "💥 BONK! You dropped the " .. info.kind.Name .. "!", 2)
				showMessage(player, "💥 BONK! The " .. info.kind.Name .. " went back to " .. owner.DisplayName .. "!", 2)
			else
				showMessage(other, "💥 BONK!", 1)
			end
		end
	end
end

-- Everyone gets a bat every time they spawn
local function giveBat(player, character)
	local backpack = player:WaitForChild("Backpack")
	task.wait(0.1) -- the backpack gets emptied on respawn, so wait a moment
	if backpack:FindFirstChild("Bat") or character:FindFirstChild("Bat") then
		return
	end
	local tool = bat:Clone()
	tool.Activated:Connect(function()
		onSwing(tool)
	end)
	tool.Parent = backpack
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(function(character)
		giveBat(player, character)
	end)
	if player.Character then
		task.spawn(giveBat, player, player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end

-----------------------------------------------------------------------------
-- 💎 GAME PASS SHOP (in the middle of Window Town)
-----------------------------------------------------------------------------

local MarketplaceService = game:GetService("MarketplaceService")

local function findKind(name)
	for _, kind in ipairs(WINDOW_TYPES) do
		if kind.Name == name then
			return kind
		end
	end
	return nil
end

-- Puts a game pass window in the player's base (if they don't have it already)
local function givePassWindow(player, kind)
	local base = playerBase[player]
	if not base then
		return
	end
	for _, slot in ipairs(base.slots) do
		if slot.window and slot.window.kind == kind then
			return -- already has it
		end
	end
	local index = freeSlot(base)
	if not index then
		showMessage(player, "Make room in your base for your " .. kind.Name .. "!", 4)
		return
	end
	local info = makeWindow(kind)
	placeInSlot(info, base, index)
	updateWindowCount(player)
	showMessage(player, "💎 Your " .. kind.Name .. " is in your base!", 3)
end

local function checkPasses(player)
	for _, pass in ipairs(GAME_PASSES) do
		local kind = findKind(pass.Window)
		if pass.Id ~= 0 and kind then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			if ok and owns then
				givePassWindow(player, kind)
			end
		end
	end
end

-- Shop stands with a big display window for each pass
for i, pass in ipairs(GAME_PASSES) do
	local kind = findKind(pass.Window)
	if kind then
		local x = (i == 1) and -14 or 14
		local stand = newPart(town, Vector3.new(8, 2, 8), CFrame.new(x, 1, 0), Color3.fromRGB(40, 220, 230), Enum.Material.Neon)
		stand.Name = "ShopStand"

		local display = makeWindow(kind)
		windows[display.model] = nil -- just for show, not a real window
		display.prompt:Destroy()
		display.model:PivotTo(CFrame.new(x, 7, 0) * CFrame.Angles(0, math.rad(90), 0))
		display.model.Parent = town

		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "💎 " .. kind.Name
		prompt.ActionText = "Buy for " .. pass.Robux .. " Robux"
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 12
		prompt.Parent = stand
		prompt.Triggered:Connect(function(player)
			if pass.Id == 0 then
				showMessage(player, "This game pass isn't set up yet!", 3)
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	for _, pass in ipairs(GAME_PASSES) do
		if pass.Id == passId then
			local kind = findKind(pass.Window)
			if kind then
				givePassWindow(player, kind)
			end
		end
	end
end)

-- Players who already own a pass get their window when they join
Players.PlayerAdded:Connect(function(player)
	-- wait until they have a base
	for _ = 1, 20 do
		if playerBase[player] then
			break
		end
		task.wait(0.25)
	end
	checkPasses(player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(checkPasses, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastSwing[player] = nil
end)

-----------------------------------------------------------------------------
-- Autosave every 2 minutes, and save everyone when the server shuts down
-----------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(120)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(saveSnapshot, player, snapshot(player))
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		dropCarried(player)
		saveSnapshot(player, snapshot(player))
	end
end)

-----------------------------------------------------------------------------
-- TEST HOOK: only in Roblox Studio, so the TestRunner script can check the game.
-- It does nothing in the real published game.
-----------------------------------------------------------------------------

if game:GetService("RunService"):IsStudio() then
	_G.StealAWindowTest = {
		SETTINGS = SETTINGS,
		AREAS = AREAS,
		WINDOW_TYPES = WINDOW_TYPES,
		GAME_PASSES = GAME_PASSES,
		bases = bases,
		windows = windows,
		carrying = carrying,
		playerBase = playerBase,
		rainbowParts = rainbowParts,
		kindByName = kindByName,
		makeWindow = makeWindow,
		placeInSlot = placeInSlot,
		freeSlot = freeSlot,
		spawnInArea = spawnInArea,
		onPromptTriggered = onPromptTriggered,
		dropCarried = dropCarried,
		deposit = deposit,
		lockBase = lockBase,
		onSwing = onSwing,
		givePassWindow = givePassWindow,
		snapshot = snapshot,
		destroyWindow = destroyWindow,
	}
end

print("🪟 Steal a Window is running! Grab windows in Window Town and bring them home.")
