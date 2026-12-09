--[[
	TestRunner: automatic tests for Steal a Window
	Put this Script in: ServerScriptService (next to StealAWindow)

	It ONLY runs inside Roblox Studio. In the real game it does nothing.

	How to run:
	  Test tab -> Clients and Servers -> 2 Players -> Start
	  Then look at the Output window on the SERVER. You'll see PASS / FAIL lines
	  and a summary at the end.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

if not RunService:IsStudio() then
	return
end

-- Wait for the game script's test hook
local T
for _ = 1, 100 do
	T = _G.StealAWindowTest
	if T then
		break
	end
	task.wait(0.1)
end
if not T then
	warn("[TEST] Could not find the game. Is the StealAWindow script in ServerScriptService?")
	return
end

local passed, failed, skipped = 0, 0, 0
local failures = {}

local function check(name, ok, detail)
	if ok then
		passed += 1
		print("[TEST] PASS  " .. name)
	else
		failed += 1
		table.insert(failures, name)
		warn("[TEST] FAIL  " .. name .. (detail and ("  (" .. tostring(detail) .. ")") or ""))
	end
end

local function skip(name, why)
	skipped += 1
	print("[TEST] SKIP  " .. name .. "  (" .. why .. ")")
end

-- Helpers ---------------------------------------------------------------------

local function root(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

local function humanoid(player)
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

local function waitForCharacter(player, timeout)
	local t = 0
	while t < (timeout or 15) do
		local h = humanoid(player)
		if root(player) and h and h.Health > 0 then
			return true
		end
		t += task.wait(0.2)
	end
	return false
end

local function coins(player)
	return player.leaderstats.Coins
end

local function windowCount(player)
	return player.leaderstats.Windows.Value
end

local function clearBase(player)
	local base = T.playerBase[player]
	if not base then
		return
	end
	for _, slot in ipairs(base.slots) do
		if slot.window then
			T.destroyWindow(slot.window)
		end
	end
end

-- Makes a "wild" window (like one in Window Town) somewhere neutral
local function wildWindow(name)
	local info = T.makeWindow(T.kindByName(name))
	info.model:PivotTo(CFrame.new(0, 4, 20))
	info.model.Parent = workspace
	return info
end

-- A neutral place outside every base
local NEUTRAL = Vector3.new(0, 4, 8)

local function moveTo(player, position)
	player.Character:PivotTo(CFrame.new(position))
end

local function moveHome(player)
	player.Character:PivotTo(T.playerBase[player].cframe * CFrame.new(0, 4, 0))
end

local function getBat(player)
	local bat = player.Character:FindFirstChild("Bat") or player.Backpack:FindFirstChild("Bat")
	if bat and bat.Parent ~= player.Character then
		humanoid(player):EquipTool(bat)
		task.wait(0.1)
	end
	return bat
end

local function countBats(player)
	local n = 0
	for _, container in ipairs({ player.Backpack, player.Character }) do
		for _, item in ipairs(container:GetChildren()) do
			if item.Name == "Bat" then
				n += 1
			end
		end
	end
	return n
end

local function killAndRespawn(player)
	local respawned = false
	local conn = player.CharacterAdded:Connect(function()
		respawned = true
	end)
	humanoid(player).Health = 0
	task.wait(0.3)
	return function()
		local t = 0
		while not respawned and t < 15 do
			t += task.wait(0.2)
		end
		conn:Disconnect()
		waitForCharacter(player)
		task.wait(0.5) -- let the base teleport + bat happen
	end
end

-- Wait for players ---------------------------------------------------------------

print("[TEST] Waiting for players... (use Test -> Clients and Servers -> 2 Players)")
local waited = 0
while #Players:GetPlayers() < 2 and waited < 20 do
	waited += task.wait(0.5)
end
local list = Players:GetPlayers()
if #list == 0 then
	warn("[TEST] No players joined, stopping.")
	return
end
local P1, P2 = list[1], list[2]
for _, p in ipairs(list) do
	waitForCharacter(p, 20)
end
task.wait(1.5)
print("[TEST] Starting tests with " .. #list .. " player(s)")

-- Make sure nothing from normal play gets in the way
for _, p in ipairs(list) do
	T.dropCarried(p)
	clearBase(p)
	T.playerBase[p].lockedUntil = 0
	T.playerBase[p].cooldownUntil = 0
end

---------------------------------------------------------------------------------
-- 1. The map
---------------------------------------------------------------------------------

check("6 areas exist", #T.AREAS == 6)
check("6 bases exist", #T.bases == 6)
local allPads = true
for _, area in ipairs(T.AREAS) do
	if not area.pads or #area.pads < 1 then
		allPads = false
	end
end
check("every area has window pads", allPads)
check("player 1 has a base", T.playerBase[P1] ~= nil)
if P2 then
	check("player 2 has a different base", T.playerBase[P2] ~= nil and T.playerBase[P2] ~= T.playerBase[P1])
end
local home = T.playerBase[P1].cframe:PointToObjectSpace(root(P1).Position)
check("player spawns inside their base", math.abs(home.X) <= 22 and math.abs(home.Z) <= 22)
check("player has exactly 1 bat", countBats(P1) == 1, countBats(P1))

---------------------------------------------------------------------------------
-- 2. Window spawning
---------------------------------------------------------------------------------

local spawnOk = true
for areaIndex, area in ipairs(T.AREAS) do
	-- clear the area's pads, then spawn one
	for _, pad in ipairs(area.pads) do
		if pad.window then
			T.destroyWindow(pad.window)
		end
	end
	T.spawnInArea(areaIndex)
	local found = nil
	for _, pad in ipairs(area.pads) do
		if pad.window then
			found = pad.window
		end
	end
	if not found or found.kind.Area ~= areaIndex or found.kind.PassOnly then
		spawnOk = false
		warn("[TEST] area " .. area.Name .. " spawned: " .. (found and found.kind.Name or "nothing"))
	end
end
check("each area spawns its own windows", spawnOk)

local onlyRainbow = true
for _ = 1, 15 do
	local pad = T.AREAS[6].pads[1]
	if pad.window then
		T.destroyWindow(pad.window)
	end
	T.spawnInArea(6)
	if not pad.window or pad.window.kind.Name ~= "Rainbow Window" then
		onlyRainbow = false
	end
end
check("ETERNAL area only spawns Rainbow Windows (never game pass ones)", onlyRainbow)

local full = true
local area1 = T.AREAS[1]
for _ = 1, #area1.pads + 3 do
	T.spawnInArea(1)
end
local count = 0
for _, pad in ipairs(area1.pads) do
	if pad.window then
		count += 1
	end
end
check("areas don't overfill their pads", count == #area1.pads, count)

do
	local old = T.SETTINGS.WildLifetime
	T.SETTINGS.WildLifetime = 1
	local pad = T.AREAS[2].pads[1]
	for _, p in ipairs(T.AREAS[2].pads) do
		if p.window then
			T.destroyWindow(p.window)
		end
	end
	T.spawnInArea(2)
	local spawned = nil
	for _, p in ipairs(T.AREAS[2].pads) do
		spawned = spawned or p.window
	end
	T.SETTINGS.WildLifetime = old
	task.wait(1.5)
	check("unclaimed windows disappear after a while", spawned and T.windows[spawned.model] == nil)
	local _ = pad
end

do
	local info = wildWindow("Rainbow Window")
	local glass = nil
	for _, part in ipairs(T.rainbowParts) do
		if part:IsDescendantOf(info.model) then
			glass = part
		end
	end
	local c1 = glass and glass.Color
	task.wait(0.6)
	check("Rainbow Window changes colour", glass and glass.Color ~= c1)
	T.destroyWindow(info)
end

---------------------------------------------------------------------------------
-- 3. Grabbing, buying and bringing windows home
---------------------------------------------------------------------------------

moveTo(P1, NEUTRAL)
task.wait(0.2)
coins(P1).Value = 0

do
	local info = wildWindow("Normal Window")
	T.onPromptTriggered(P1, info)
	check("grab a FREE Normal Window", T.carrying[P1] == info and info.state == "carried")
	check("carrying makes you slower", humanoid(P1).WalkSpeed == T.SETTINGS.CarrySpeed, humanoid(P1).WalkSpeed)

	local other = wildWindow("Normal Window")
	T.onPromptTriggered(P1, other)
	check("can't carry 2 windows at once", T.carrying[P1] == info and other.state == "wild")
	T.destroyWindow(other)

	moveHome(P1)
	task.wait(0.6)
	check("walking into your base puts the window in it", info.state == "placed" and info.base == T.playerBase[P1])
	check("Windows counter goes up", windowCount(P1) == 1, windowCount(P1))
	check("speed goes back to normal", humanoid(P1).WalkSpeed == T.SETTINGS.NormalSpeed, humanoid(P1).WalkSpeed)
end

do
	local before = coins(P1).Value
	task.wait(2.2)
	local gained = coins(P1).Value - before
	check("windows earn coins every second", gained >= 2 and gained <= 3, gained)
end

do
	moveTo(P1, NEUTRAL)
	task.wait(0.2)
	coins(P1).Value = 10
	local rare = wildWindow("Rare Window") -- costs 15
	T.onPromptTriggered(P1, rare)
	check("can't buy without enough coins", T.carrying[P1] == nil and rare.state == "wild" and coins(P1).Value == 10)
	coins(P1).Value = 20
	T.onPromptTriggered(P1, rare)
	check("buying takes the right number of coins", T.carrying[P1] == rare and coins(P1).Value == 5, coins(P1).Value)
	moveHome(P1)
	task.wait(0.6)
	check("bought window goes in your base", rare.state == "placed" and windowCount(P1) == 2)
end

do
	local mine = T.playerBase[P1].slots[1].window
	T.onPromptTriggered(P1, mine)
	check("you can't steal your own window", mine.state == "placed" and T.carrying[P1] == nil)
end

---------------------------------------------------------------------------------
-- 4. Dying
---------------------------------------------------------------------------------

do
	moveTo(P1, NEUTRAL)
	task.wait(0.2)
	local info = wildWindow("Normal Window")
	T.onPromptTriggered(P1, info)
	local waitRespawn = killAndRespawn(P1)
	check("dying drops the window you were carrying", T.carrying[P1] == nil and T.windows[info.model] == nil)
	waitRespawn()
	local rel = T.playerBase[P1].cframe:PointToObjectSpace(root(P1).Position)
	check("you respawn at your base", math.abs(rel.X) <= 22 and math.abs(rel.Z) <= 22)
	check("you get your bat back (only 1)", countBats(P1) == 1, countBats(P1))
	check("speed is normal after respawn", humanoid(P1).WalkSpeed == T.SETTINGS.NormalSpeed)
end

---------------------------------------------------------------------------------
-- 5. Base full
---------------------------------------------------------------------------------

do
	local base = T.playerBase[P1]
	while T.freeSlot(base) do
		T.placeInSlot(T.makeWindow(T.kindByName("Normal Window")), base, T.freeSlot(base))
	end
	moveTo(P1, NEUTRAL)
	task.wait(0.2)
	local extra = wildWindow("Normal Window")
	T.onPromptTriggered(P1, extra)
	moveHome(P1)
	task.wait(0.6)
	check("a FULL base doesn't take a 9th window", T.carrying[P1] == extra and extra.state == "carried")
	T.dropCarried(P1)
	clearBase(P1)
end

---------------------------------------------------------------------------------
-- 6. Game pass windows
---------------------------------------------------------------------------------

do
	local strawberry = T.kindByName("Strawberry Elephant Window")
	T.givePassWindow(P1, strawberry)
	T.givePassWindow(P1, strawberry) -- second time should NOT add another one
	local n = 0
	local passInfo = nil
	for _, slot in ipairs(T.playerBase[P1].slots) do
		if slot.window and slot.window.kind == strawberry then
			n += 1
			passInfo = slot.window
		end
	end
	check("game pass window goes in your base (only once)", n == 1, n)
	check("game pass window can't be stolen (no STEAL button)", passInfo and passInfo.prompt.Enabled == false)
	if P2 then
		moveTo(P2, NEUTRAL)
		task.wait(0.2)
		T.onPromptTriggered(P2, passInfo)
		check("someone else can't steal a game pass window", passInfo.state == "placed" and T.carrying[P2] == nil)
	end
	local snap = T.snapshot(P1)
	local hasPass = false
	for _, name in ipairs(snap.Windows) do
		if name == strawberry.Name then
			hasPass = true
		end
	end
	check("save data doesn't store game pass windows (they come from the pass)", not hasPass)
	check("save data stores coins", snap.Coins == coins(P1).Value)
	clearBase(P1)
end

---------------------------------------------------------------------------------
-- 7. Stealing, the bat, and the lock (needs 2 players)
---------------------------------------------------------------------------------

if not P2 then
	skip("stealing / bat / lock tests", "only 1 player. Use Test -> Clients and Servers -> 2 Players")
else
	local base1 = T.playerBase[P1]
	local base2 = T.playerBase[P2]
	clearBase(P2)
	T.dropCarried(P2)

	local function putWindow(player, name)
		local base = T.playerBase[player]
		local info = T.makeWindow(T.kindByName(name))
		T.placeInSlot(info, base, T.freeSlot(base))
		return info
	end

	-- Steal
	do
		local golden = putWindow(P1, "Purple Window")
		moveTo(P2, NEUTRAL)
		task.wait(0.2)
		T.onPromptTriggered(P2, golden)
		check("player 2 can steal player 1's window", T.carrying[P2] == golden and golden.stolenFrom == P1)
		check("the owner's Windows counter goes down", windowCount(P1) == 0, windowCount(P1))
		moveHome(P2)
		task.wait(0.6)
		check("bringing it home makes it yours", golden.state == "placed" and golden.base == base2 and golden.owner == P2)
		check("thief's Windows counter goes up", windowCount(P2) == 1, windowCount(P2))
		clearBase(P2)
	end

	-- Bat makes the thief drop it, and it goes back
	do
		local win = putWindow(P1, "Red Window")
		local slotBefore = win.slotIndex
		moveTo(P2, NEUTRAL)
		task.wait(0.2)
		T.onPromptTriggered(P2, win)
		check("(bat test) thief is carrying the window", T.carrying[P2] == win)

		local thiefPos = root(P2).Position
		P1.Character:PivotTo(CFrame.lookAt(thiefPos + Vector3.new(0, 0, 4), thiefPos))
		task.wait(0.2)
		local bat = getBat(P1)
		check("(bat test) player 1 is holding the bat", bat and bat.Parent == P1.Character)
		T.onSwing(bat)
		task.wait(0.3)
		check("BONK! hitting the thief makes them drop it", T.carrying[P2] == nil)
		check("the window goes back to the owner's base, same spot", win.state == "placed" and win.base == base1 and win.slotIndex == slotBefore)
		check("thief speed is normal again", humanoid(P2).WalkSpeed == T.SETTINGS.NormalSpeed)
		humanoid(P1):UnequipTools()
	end

	-- Thief dies -> window goes back
	do
		local win = base1.slots[1].window or putWindow(P1, "Yellow Window")
		moveTo(P2, NEUTRAL)
		task.wait(0.2)
		T.onPromptTriggered(P2, win)
		local waitRespawn = killAndRespawn(P2)
		check("if the thief dies, the window goes back to the owner", win.state == "placed" and win.base == base1)
		waitRespawn()
	end

	-- Lock
	do
		local win = base1.slots[1].window or putWindow(P1, "Blue Window")
		check("player 2 can't lock player 1's base", T.lockBase(base1, P2) == false)
		check("owner can lock their base", T.lockBase(base1, P1) == true)
		check("locked base hides the STEAL button", win.prompt.Enabled == false)
		check("force field shows while locked", base1.barrier.Transparency < 1)
		moveTo(P2, NEUTRAL)
		task.wait(0.2)
		T.onPromptTriggered(P2, win)
		check("can't steal from a locked base", T.carrying[P2] == nil and win.state == "placed")
		check("can't lock again while locked", T.lockBase(base1, P1) == false)

		-- fast-forward time to the end of the lock
		base1.lockedUntil = os.clock() - 0.1
		task.wait(1.1)
		check("after the lock ends, STEAL works again", win.prompt.Enabled == true)
		check("force field goes away", base1.barrier.Transparency == 1)
		check("lock has a cooldown before you can use it again", T.lockBase(base1, P1) == false)
		base1.cooldownUntil = 0
	end

	-- Thief leaves while stealing? (owner leaving) -> can't simulate a real leave here
	skip("player leaving the game", "can't fake a player leaving in a test. Try it for real")

	clearBase(P1)
	clearBase(P2)
end

---------------------------------------------------------------------------------
-- Summary
---------------------------------------------------------------------------------

print("[TEST] ==============================================")
print(string.format("[TEST] DONE: %d passed, %d failed, %d skipped", passed, failed, skipped))
for _, name in ipairs(failures) do
	warn("[TEST]   failed: " .. name)
end
if failed == 0 then
	print("[TEST] ALL TESTS PASSED!")
end
print("[TEST] ==============================================")
