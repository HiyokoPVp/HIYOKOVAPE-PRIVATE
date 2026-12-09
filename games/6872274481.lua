print("maybe fixed nametag ig")
print("saku loVe yuzu")
-- hiyokovape on top

print("9tz and yuzu dating")

local _runWarnAt = 0
local run = function(func)
	task.wait()
	xpcall(func, function(err)
		if tick() > _runWarnAt then
			_runWarnAt = tick() + 5
			warn('[hiyokovape] module failed: ' .. tostring(err))
		end
	end)
end
local vapeEvents = setmetatable({}, {
	__index = function(self, index)
		self[index] = Instance.new('BindableEvent')
		return self[index]
	end
})
getgenv().vapeEvents = vapeEvents

local cloneref = cloneref or function(obj)
	return obj
end

local function safeGetProto(func, index)
	if not func then return nil end
	-- debug.getconstant が存在しない環境でのクラッシュを防止
	if not debug or type(debug.getconstant) ~= 'function' then return nil end
	local success, proto = pcall(debug.getconstant, func, index)
	if success then
		return proto
	end
end

local inventoryDebounce = false
local function fireInventoryChanged()
    if inventoryDebounce then return end
    inventoryDebounce = true
    task.spawn(function()
        task.wait() 
        vapeEvents.InventoryChanged:Fire()
        inventoryDebounce = false
    end)
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local httpService = cloneref(game:GetService('HttpService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local collectionService = cloneref(game:GetService('CollectionService'))
local contextActionService = cloneref(game:GetService('ContextActionService'))
local guiService = cloneref(game:GetService('GuiService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local starterGui = cloneref(game:GetService('StarterGui'))
local VirtualInputManager = game:GetService("VirtualInputManager")
local lightingService = cloneref(game:GetService('Lighting'))


local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer
local assetfunction = getcustomasset or function(p) return p end

local vape = shared.vape

-- ==== [FIX] category resolver ====
local function resolveCategory(...)
	for _, name in {...} do
		local ok, cat = pcall(function() return vape.Categories[name] end)
		if ok and type(cat) == 'table' and type(cat.CreateModule) == 'function' then return cat end
	end
	for _, cat in vape.Categories do
		if type(cat) == 'table' and type(cat.CreateModule) == 'function' then return cat end
	end
	local o = {Enabled=false, Value=0, Object={Visible=false}, ListEnabled={}, List={}, Hue=0, Sat=0, Opacity=1,
		ValueMin=0, ValueMax=0, GetRandomValue=function() return 0 end, Toggle=function() end, SetValue=function() end, Change=function() end}
	local m = {Enabled=false, Options={}, Children=Instance.new('Frame'), Clean=function() end, Toggle=function() end,
		SetBind=function() end, SetHighlight=function() end, AddHUD=function() end, Share=function() end,
		CreateToggle=function() return o end, CreateSlider=function() return o end, CreateDropdown=function() return o end,
		CreateTextList=function() return o end, CreateTextBox=function() return o end, CreateColorSlider=function() return o end,
		CreateTwoSlider=function() return o end, CreateTargets=function() return o end, CreateFont=function() return o end,
		CreateButton=function() return o end, CreateHotbarList=function() return o end}
	return {CreateModule=function() return m end, Modules={}, Options={}}
end
getgenv().resolveCategory = resolveCategory
-- ==== [FIX END] ====

local entitylib = vape.Libraries.entity
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo
local uipallet = vape.Libraries.uipallet
local tween = vape.Libraries.tween
local color = vape.Libraries.color
local whitelist = vape.Libraries.whitelist
if type(whitelist) ~= 'table' or type(whitelist.tag) ~= 'function' then
	whitelist = {get = function() return nil, true end, tag = function() return '' end, customtags = {}}
end
whitelist.customtags = whitelist.customtags or {}
-- [patch] library aliases aligned with CATVAPE (getfontbounds / getvapeasset)
-- ==== prediction bootstrap ====
-- CATVAPE の prediction.lua は _G.vape / used_init が無いと {} を返す。
-- 自分で満たしてからロードし直す。ローダー経路に依存しない。
local function loadPrediction()
	local existing = vape.Libraries and vape.Libraries.prediction
	if type(existing) == 'table' and type(existing.SolveTrajectory) == 'function' then
		return existing
	end

	-- ガードを満たす（既に立ってても害はない）
	_G.vape = vape
	getgenv().used_init = true

	local dir = vape.Directory or (shared.VapeDeveloper and 'catprivate') or 'catsix'
	local path = dir .. '/libraries/prediction.lua'

	local src
	if type(isfile) == 'function' and type(readfile) == 'function' and isfile(path) then
		src = readfile(path)
	else
		local ok, res = pcall(function()
			return game:HttpGet('https://api.catvape.dev/download/src/libraries/prediction.lua', true)
		end)
		if ok and type(res) == 'string' and res ~= '' and res ~= '404: Not Found' then
			src = res
			if type(writefile) == 'function' then
				pcall(writefile, path, res)
			end
		end
	end

	if not src then
		warn('[hiyokovape] prediction.lua unavailable')
		return nil
	end

	local chunk, err = loadstring(src, 'prediction')
	if not chunk then
		warn('[hiyokovape] prediction compile failed: ' .. tostring(err))
		return nil
	end

	local ok, lib = pcall(chunk)
	if not ok or type(lib) ~= 'table' or type(lib.SolveTrajectory) ~= 'function' then
		warn('[hiyokovape] prediction returned no solver')
		return nil
	end

	vape.Libraries.prediction = lib
	return lib
end

local prediction = loadPrediction()
-- ==== bootstrap end ====
local getfontsize = vape.Libraries.getfontbounds or vape.Libraries.getfontsize
local getcustomasset = vape.Libraries.getvapeasset or vape.Libraries.getcustomasset
if type(getfontsize) ~= 'function' then
	getfontsize = function(text, size)
		local ok, res = pcall(function()
			return game:GetService('TextService'):GetTextSize(tostring(text), size or 14,
				Enum.Font.SourceSans, Vector2.new(100000, 100000))
		end)
		return ok and res or Vector2.new(0, size or 14)
	end
end
if type(getcustomasset) ~= 'function' then
	getcustomasset = function(path) return path end
end
do
	local base = getfontsize
	getfontsize = function(text, size, font, bounds)
		local ok, res = pcall(base, text, size, font, bounds)
		if ok and typeof(res) == 'Vector2' then return res end
		ok, res = pcall(base, text, size, font)
		if ok and typeof(res) == 'Vector2' then return res end
		return Vector2.new(0, size or 14)
	end
end
do
	local base = getcustomasset
	getcustomasset = function(path)
		local ok, res = pcall(base, path)
		if ok and type(res) == 'string' and res ~= '' then return res end
		return path
	end
end

for _, v in {'markKnockback', 'reportHit', 'trackShot', 'expectKnockback'} do
	if prediction then prediction[v] = prediction[v] or function() end end
end
if prediction and type(prediction.IsTrajectoryClear) ~= 'function' then
	prediction.IsTrajectoryClear = function() return true end
end
local airStart

runService.Heartbeat:Connect(function()
	local character = entitylib.character
	if not character or not character.Humanoid then
		airStart = nil
		return
	end

	local humanoid = character.Humanoid
	local airborne = humanoid.FloorMaterial == Enum.Material.Air

	if airborne then
		airStart = airStart or time()
	else
		airStart = nil
	end
end)

local function GetAirTime()
	if not airStart then
		return 0
	end

	return time() - airStart
end

-- repeat task.wait() until entitylib.isAlive

local store = {
    attackReach = 0,
    attackReachUpdate = tick(),
    damageBlockFail = tick(),
    hand = {},
    inventory = {
        inventory = {
            items = {},
            armor = {}
        },
        hotbar = {}
    },
    inventories = {},
    matchState = 0,
    queueType = 'bedwars_test',
    tools = {},
    lastToolUpdate = 0,
	lastKrystalUpdateCheck = 0,
	BedAlarmNotifyTick = 0,
	BedAlarmIsTrigged = false,
	BedAlarmHighlightedEnimes = {},
	BedAlarm = {},
	BedAlarmSoundTick = 0,
	silasAbilityTime = 0,
	terraStompTime = 0,
	terraKickTime = 0,
}
store.equippedKits = store.equippedKits or {}
store.ping = store.ping or {}
store.hitchance = store.hitchance or {}
store.swordSpeeds = store.swordSpeeds or {}
store.selfProjectiles = store.selfProjectiles or {}
function store.hasKit(id) return table.find(store.equippedKits or {}, id) ~= nil end
getgenv().store = store
local Reach = {}
local HitBoxes = {}
local TrapDisabler
local AntiFallPart
local bedwars, remotes, sides, oldinvrender, oldSwing = {}, {}, {}
local originalKnit
local function getAccountTier(player)
	if getgenv().getAccountTier then
		return getgenv().getAccountTier(player)
	end
	return 0
end  

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getcustomasset('newvape/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function collection(tags, module, customadd, customremove)
	tags = typeof(tags) ~= 'table' and {tags} or tags
	local objs, connections = {}, {}

	for _, tag in tags do
		table.insert(connections, collectionService:GetInstanceAddedSignal(tag):Connect(function(v)
			if customadd then
				customadd(objs, v, tag)
				return
			end
			table.insert(objs, v)
		end))
		table.insert(connections, collectionService:GetInstanceRemovedSignal(tag):Connect(function(v)
			if customremove then
				customremove(objs, v, tag)
				return
			end
			v = table.find(objs, v)
			if v then
				table.remove(objs, v)
			end
		end))

		for _, v in collectionService:GetTagged(tag) do
			if customadd then
				customadd(objs, v, tag)
				continue
			end
			table.insert(objs, v)
		end
	end

	local cleanFunc = function(self)
		for _, v in connections do
			v:Disconnect()
		end
		table.clear(connections)
		table.clear(objs)
		table.clear(self)
	end
	if module then
		module:Clean(cleanFunc)
	end
	return objs, cleanFunc
end

local function getBestArmor(slot)
	local closest, mag = nil, 0

	for _, item in store.inventory.inventory.items do
		local meta = item and itemMeta(item.itemType) or {}

		if meta.armor and meta.armor.slot == slot then
			local newmag = (meta.armor.damageReductionMultiplier or 0)

			if newmag > mag then
				closest, mag = item, newmag
			end
		end
	end

	return closest
end

local function getBow()
	local bestBow, bestBowSlot, bestBowDamage = nil, nil, 0
	for slot, item in store.inventory.inventory.items do
		local _bowItemMeta = itemMeta(item.itemType)
        local bowMeta = _bowItemMeta and _bowItemMeta.projectileSource
		if bowMeta and table.find(bowMeta.ammoItemTypes, 'arrow') then
			local pm = bedwars.ProjectileMeta and bedwars.ProjectileMeta[bowMeta.projectileType('arrow')]
			local bowDamage = pm and pm.combat and pm.combat.damage or 0
			if bowDamage > bestBowDamage then
				bestBow, bestBowSlot, bestBowDamage = item, slot, bowDamage
			end
		end
	end
	return bestBow, bestBowSlot
end

local function getItem(itemName, inv, find)
	if not itemName then return nil end
	for slot, item in (inv or store.inventory.inventory.items) do
		if item and item.itemType and (item.itemType == itemName or (find and item.itemType:find(itemName, 1, true))) then
			return item, slot
		end
	end
	return nil
end

local function GetItems(item: string): table
	local Items: table = {};
	for _, v in next, Enum[item]:GetEnumItems() do 
		table.insert(Items, v["Name"]) ;
	end;
	return Items;
end;

-- [patch] forward-declared debug helpers (must exist before getRoactRender)
local function safeUpvalue(func, index)
	if type(func) ~= 'function' then return nil end
	if type(debug) ~= 'table' or type(debug.getupvalue) ~= 'function' then return nil end
	local ok, val = pcall(debug.getupvalue, func, index)
	return ok and val or nil
end
local function findUpvalueTable(func, validator, maxIndex)
	if type(func) ~= 'function' then return nil end
	for i = 1, (maxIndex or 64) do
		local ok, name, val = pcall(debug.getupvalue, func, i)
		if not ok or name == nil then break end
		if type(val) == 'table' and (not validator or validator(val)) then return val end
	end
	return nil
end

local function getRoactRender(func)
	if type(func) ~= 'function' then return nil end
	local function chain(f, i, j)
		local a = safeUpvalue(f, i)
		if type(a) ~= 'table' or type(a.render) ~= 'function' then return nil end
		local b = safeUpvalue(a.render, j)
		if type(b) ~= 'table' or type(b.render) ~= 'function' then return nil end
		return safeUpvalue(b.render, 1)
	end
	local r = chain(func, 3, 2)
	if r ~= nil then return r end
	for i = 1, 48 do
		local ok, name, v = pcall(debug.getupvalue, func, i)
		if not ok or name == nil then break end
		if type(v) == 'table' and rawget(v, '__componentName') and type(v.render) == 'function' then
			for j = 1, 48 do
				r = chain(func, i, j)
				if r ~= nil then return r end
			end
		end
	end
	for i = 1, 32 do
		for j = 1, 32 do
			r = chain(func, i, j)
			if r ~= nil then return r end
		end
	end
	return nil
end

local function getSword()
	local bestSword, bestSwordSlot, bestSwordDamage, bestSwordRange = nil, nil, -1, -1
	for slot, item in store.inventory.inventory.items do
		local swordMeta = itemMeta(item.itemType).sword
		if swordMeta then
			local swordDamage = swordMeta.damage or 0
			local swordRange = swordMeta.attackRange or 0
			if swordDamage > bestSwordDamage or (swordDamage == bestSwordDamage and swordRange > bestSwordRange) then
				bestSword, bestSwordSlot, bestSwordDamage, bestSwordRange = item, slot, swordDamage, swordRange
			end
		end
	end
	return bestSword, bestSwordSlot
end

local function getTool(breakType)
	local bestTool, bestToolSlot, bestToolDamage = nil, nil, 0
	for slot, item in store.inventory.inventory.items do
		local _toolItemMeta = itemMeta(item.itemType)
        local toolMeta = _toolItemMeta and _toolItemMeta.breakBlock
		if toolMeta then
			local toolDamage = toolMeta[breakType] or 0
			if toolDamage > bestToolDamage then
				bestTool, bestToolSlot, bestToolDamage = item, slot, toolDamage
			end
		end
	end
	return bestTool, bestToolSlot
end

local function getWool()
	for _, wool in store.inventory.inventory.items do
		if wool.itemType:find('wool') then
			return wool and wool.itemType, wool and wool.amount
		end
	end
end

local function getStrength(plr)
	if not plr or not plr.Player then
		return 0
	end

	local strength = 0
	for _, v in (store.inventories[plr.Player] or {items = {}}).items do
		local itemmeta = itemMeta(v.itemType)
		if itemmeta and itemmeta.sword and itemmeta.sword.damage > strength then
			strength = itemmeta.sword.damage
		end
	end

	return strength
end

local function getPlacedBlock(pos)
	if not pos then
		return
	end
	local roundedPosition = bedwars.BlockController:getBlockPosition(pos)
	return bedwars.BlockController:getStore():getBlockAt(roundedPosition), roundedPosition
end

local function getBlocksInPoints(s, e)
	local blocks, list = bedwars.BlockController:getStore(), {}
	for x = s.X, e.X do
		for y = s.Y, e.Y do
			for z = s.Z, e.Z do
				local vec = Vector3.new(x, y, z)
				if blocks:getBlockAt(vec) then
					table.insert(list, vec * 3)
				end
			end
		end
	end
	return list
end

local function getNearGround(range)
	range = Vector3.new(3, 3, 3) * (range or 10)
	local localPosition, mag, closest = entitylib.character.RootPart.Position, 60
	local blocks = getBlocksInPoints(bedwars.BlockController:getBlockPosition(localPosition - range), bedwars.BlockController:getBlockPosition(localPosition + range))

	for _, v in blocks do
		if not getPlacedBlock(v + Vector3.new(0, 3, 0)) then
			local newmag = (localPosition - v).Magnitude
			if newmag < mag then
				mag, closest = newmag, v + Vector3.new(0, 3, 0)
			end
		end
	end

	table.clear(blocks)
	return closest
end

-- ==== [FIX] safe wrappers & missing globals ====
-- [patch] A1b drop duplicated helper defs : dangling legacy block removed (15 lines)
local lagConnections = {}
local lastUpdate = setmetatable({}, {__mode = 'k'})
local kitImageIds = {none = ''}
local AntiVoidPart = nil
local ViewMode = {Value = 'Third Person'}
local canDebug = (function()
	local ok, name = pcall(function() return (identifyexecutor()) end)
	if ok and type(name) == 'string' and table.find({'Solara', 'Xeno'}, name) then return false end
	return type(debug) == 'table'
		and type(debug.getupvalue) == 'function'
		and type(debug.getconstants) == 'function'
end)()
local function itemMeta(itemType)
	local m = bedwars and bedwars.ItemMeta
	return (m and itemType and m[itemType]) or {}
end
local function getHotbar(tool)
	if not tool then return nil end
	for i, v in store.inventory.hotbar do
		if v.item and (v.item.tool == tool or v.item.itemType == (tool.Name or tool)) then
			return i - 1
		end
	end
	return nil
end
getgenv().getHotbar = getHotbar
getgenv().itemMeta = itemMeta

-- ==== CATVAPE AutoTool parity helpers ====
local function getReach(tool)
	local meta = tool and itemMeta(tool.Name)
	return (meta and meta.sword and meta.sword.attackRange)
		or (bedwars.CombatConstant and bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE)
		or store.swordDistance or 14.4
end
getgenv().getReach = getReach

local function isMining()
	local mining = store.breakTool
	return mining ~= nil and mining.expires > tick() and not (mining.session and mining.session.Cancelled)
end
getgenv().isMining = isMining
-- ==== [FIX END] ====

local function getShieldAttribute(char)
	if not char then return 0 end
	local total = char:GetAttribute('TotalShield')
	if type(total) == 'number' and total > 0 then return total end
	local returned = 0
	for name, val in char:GetAttributes() do
		if type(name) == 'string' and name:find('Shield') and type(val) == 'number' and val > 0 then
			returned += val
		end
	end
	return returned
end

local function getSpeed()
	local multi, increase, modifiers = 0, true, bedwars.SprintController:getMovementStatusModifier():getModifiers()

	local modifiers2 = bedwars.SprintController:getMovementStatusModifier():getModifiers()
	for v in modifiers do
		local val = v.constantSpeedMultiplier and v.constantSpeedMultiplier or 0
		if val and val > math.max(multi, 1) then
			increase = false
			multi = val - (0.06 * math.round(val))
		end
	end

	for v in modifiers2 do
		multi += math.max((v.moveSpeedMultiplier or 0) - 1, 0)
	end

	if multi > 0 and increase then
		multi += 0.16 + (0.02 * math.round(multi))
	end

	return (20 + ((store.knockbackBoostUntil or 0) > tick() and (store.knockbackBoostSpeed or 0) or 0)) * (multi + 1)
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do
		ind += 1
	end
	return ind
end

local function hotbarSwitch(slot)
	if slot and store.inventory.hotbarSlot ~= slot then
		bedwars.Store:dispatch({
			type = 'InventorySelectHotbarSlot',
			slot = slot
		})
		local deadline = os.clock() + 0.3
		repeat task.wait() until store.inventory.hotbarSlot == slot or os.clock() > deadline
		return true
	end
	return false
end

local function isFriend(plr, recolor)
	local friends = vape.Categories and vape.Categories.Friends
	if not (friends and friends.Options and friends.Options['Use friends']) then return nil end
	if friends.Options['Use friends'].Enabled then
				local friend = table.find(friends.ListEnabled or {}, plr.Name) and true
		if recolor then
			friend = friend and friends.Options['Recolor visuals'] and friends.Options['Recolor visuals'].Enabled
		end
		return friend
	end
	return nil
end

local function isTarget(plr)
	local targets = vape.Categories and vape.Categories.Targets
	if not (targets and targets.ListEnabled) then return nil end
	return table.find(targets.ListEnabled, plr.Name) and true
end

local function notif(...) return
	vape:CreateNotification(...)
end

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end

local function roundPos(vec)
    return Vector3.new(
        math.round(vec.X / 3) * 3,
        math.round(vec.Y / 3) * 3,
        math.round(vec.Z / 3) * 3
    )
end

local function switchItem(tool, delayTime)
	delayTime = delayTime or 0.05
	local check = lplr.Character and lplr.Character:FindFirstChild('HandInvItem') or nil
	if check and check.Value ~= tool and tool.Parent ~= nil then
		task.spawn(function()
			bedwars.Client:Get(remotes.EquipItem):CallServerAsync({hand = tool})
		end)
		check.Value = tool
		if delayTime > 0 then
			task.wait(delayTime)
		end
		return true
	end
end

local function waitForChildOfType(obj, name, timeout, prop)
	local check, returned = tick() + timeout
	repeat
		returned = prop and obj[name] or obj:FindFirstChildOfClass(name)
		if (returned and returned.Name ~= 'UpperTorso') or check < tick() then
			break
		end
		task.wait()
	until false
	return returned
end

local frictionTable, oldfrict = {}, {}
local frictionConnection
local frictionState

local function modifyVelocity(v)
	if v:IsA('BasePart') and v.Name ~= 'HumanoidRootPart' and not oldfrict[v] then
		oldfrict[v] = v.CustomPhysicalProperties or 'none'
		v.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
	end
end

local function updateVelocity(force)
	local newState = getTableSize(frictionTable) > 0
	if frictionState ~= newState or force then
		if frictionConnection then
			frictionConnection:Disconnect()
		end
		if newState then
			if entitylib.isAlive then
				for _, v in entitylib.character.Character:GetDescendants() do
					modifyVelocity(v)
				end
				frictionConnection = entitylib.character.Character.DescendantAdded:Connect(modifyVelocity)
			end
		else
			for i, v in oldfrict do
				i.CustomPhysicalProperties = v ~= 'none' and v or nil
			end
			table.clear(oldfrict)
		end
	end
	frictionState = newState
end

-- [patch] shared knockback hook chain so Velocity / VelocityPlus / KnockBackBoost coexist
local knockbackChain = {original = nil, hooks = {}}
local function installKnockback()
	if knockbackChain.original then return end
	knockbackChain.original = bedwars.KnockbackUtil.applyKnockback
	bedwars.KnockbackUtil.applyKnockback = function(root, mass, dir, knockback, ...)
		local original = knockbackChain.original
		local index = 0
		local function step(r, m, d, kb, ...)
			index += 1
			local h = knockbackChain.hooks[index]
			if h then return h(step, r, m, d, kb, ...) end
			return original(r, m, d, kb, ...)
		end
		return step(root, mass, dir, knockback, ...)
	end
end
local function pushKnockback(fn)
	installKnockback()
	table.insert(knockbackChain.hooks, fn)
	return function()
		local i = table.find(knockbackChain.hooks, fn)
		if i then table.remove(knockbackChain.hooks, i) end
		if #knockbackChain.hooks == 0 and knockbackChain.original then
			bedwars.KnockbackUtil.applyKnockback = knockbackChain.original
			knockbackChain.original = nil
		end
	end
end

local function isEveryoneDead()
	return #bedwars.Store:getState().Party.members <= 0
end
	
local function joinQueue()
	if not bedwars.Store:getState().Game.customMatch and bedwars.Store:getState().Party.leader.userId == lplr.UserId and bedwars.Store:getState().Party.queueState == 0 then
		bedwars.QueueController:joinQueue(store.queueType)
	end
end

local function lobby()
    bedwars.Client:Get(remotes.TeleportToLobby):FireServer()
end

local kitorder = {
	hannah = 5,
	spirit_assassin = 4,
	dasher = 3,
	jade = 2,
	regent = 1
}

local function HasSeed(character)
    if not character then return false end
    return character:FindFirstChild("Seed", true) ~= nil
end

local sortmethods = {
	Damage = function(a, b)
		if not a.Entity or not a.Entity.Character then return false end
		if not b.Entity or not b.Entity.Character then return true end
		return a.Entity.Character:GetAttribute('LastDamageTakenTime') < b.Entity.Character:GetAttribute('LastDamageTakenTime')
	end,
	Threat = function(a, b)
		if not a.Entity then return false end
		if not b.Entity then return true end
		return getStrength(a.Entity) > getStrength(b.Entity)
	end,
	Kit = function(a, b)
		return (a.Entity.Player and kitorder[a.Entity.Player:GetAttribute('PlayingAsKits')] or 0) > (b.Entity.Player and kitorder[b.Entity.Player:GetAttribute('PlayingAsKits')] or 0)
	end,
	Health = function(a, b)
		return a.Entity.Health < b.Entity.Health
	end,
	Angle = function(a, b)
		if not a.Entity or not a.Entity.RootPart then return false end
		if not b.Entity or not b.Entity.RootPart then return true end
		local selfrootpos = entitylib.character.RootPart.Position
		local localFacing = (ViewMode.Value == 'Third Person' and gameCamera.CFrame.LookVector or entitylib.character.RootPart.CFrame.LookVector) * Vector3.new(1, 0, 1)
		local angle = math.acos(localfacing:Dot(((a.Entity.RootPart.Position - selfrootpos) * Vector3.new(1, 0, 1)).Unit))
		local angle2 = math.acos(localfacing:Dot(((b.Entity.RootPart.Position - selfrootpos) * Vector3.new(1, 0, 1)).Unit))
		return angle < angle2
	end,
	Distance = function(a, b)
		if not a.Entity or not a.Entity.RootPart then return false end
		if not b.Entity or not b.Entity.RootPart then return true end
		local selfpos = entitylib.character.RootPart.Position
		local distA = (a.Entity.RootPart.Position - selfpos).Magnitude
		local distB = (b.Entity.RootPart.Position - selfpos).Magnitude
		return distA < distB
	end,
	Cursor = function(a, b)
		if not a.Entity or not a.Entity.RootPart then return false end
		if not b.Entity or not b.Entity.RootPart then return true end
		local camera = gameCamera
		local mousePos = inputService:GetMouseLocation()
		local function screenDist(ent)
			local screenPos, onScreen = camera:WorldToScreenPoint(ent.RootPart.Position)
			if not onScreen then return math.huge end
			return (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
		end
		return screenDist(a.Entity) < screenDist(b.Entity)
	end,
	Forest = function(a, b)
		if not a.Entity then return false end
		if not b.Entity then return true end
		local aHasSeed = HasSeed(a.Entity.Character)
		local bHasSeed = HasSeed(b.Entity.Character)
		if aHasSeed and not bHasSeed then return true end
		if not aHasSeed and bHasSeed then return false end
		if not a.Entity.RootPart then return false end
		if not b.Entity.RootPart then return true end
		local selfpos = entitylib.character.RootPart.Position
		local distA = (a.Entity.RootPart.Position - selfpos).Magnitude
		local distB = (b.Entity.RootPart.Position - selfpos).Magnitude
		return distA < distB
	end
}

run(function()
	local oldstart = entitylib.start
	local function customEntity(ent)
		if ent:HasTag('inventory-entity') and not ent:HasTag('Monster') then
			return
		end

		entitylib.addEntity(ent, nil, ent:HasTag('Drone') and function(self)
			local droneplr = playersService:GetPlayerByUserId(self.Character:GetAttribute('PlayerUserId'))
			return not droneplr or lplr:GetAttribute('Team') ~= droneplr:GetAttribute('Team')
		end or function(self)
			return lplr:GetAttribute('Team') ~= self.Character:GetAttribute('Team')
		end)
	end

	entitylib.start = function()
		if entitylib.Running then entitylib.stop() end

		local function customEntity(ent)
			if playersService:GetPlayerFromCharacter(ent) then return end
			if collectionService:HasTag(ent.Parent, 'entity') then return end
			local teamFunc = function(self)
				local npcTeam = self.Character:GetAttribute('Team')
				return lplr:GetAttribute('Team') ~= npcTeam
			end
			entitylib.addEntity(ent, nil, teamFunc)
		end

		table.insert(entitylib.Connections, playersService.PlayerAdded:Connect(function(v)
			entitylib.addPlayer(v)
		end))
		table.insert(entitylib.Connections, playersService.PlayerRemoving:Connect(function(v)
			entitylib.removePlayer(v)
		end))

		for _, v in playersService:GetPlayers() do
			entitylib.addPlayer(v)
		end

		for _, ent in collectionService:GetTagged('entity') do
			customEntity(ent)
		end

		table.insert(entitylib.Connections, collectionService:GetInstanceAddedSignal('entity'):Connect(customEntity))
		table.insert(entitylib.Connections, collectionService:GetInstanceRemovedSignal('entity'):Connect(function(ent)
			entitylib.removeEntity(ent)
		end))

		local function addDesertPot(pot)
			if not pot:IsA('Model') then return end
			entitylib.addEntity(pot, nil, function() return true end)
		end
		for _, v in collectionService:GetTagged('desert_pot') do
			addDesertPot(v)
		end
		table.insert(entitylib.Connections, collectionService:GetInstanceAddedSignal('desert_pot'):Connect(addDesertPot))
		table.insert(entitylib.Connections, collectionService:GetInstanceRemovedSignal('desert_pot'):Connect(function(v)
			entitylib.removeEntity(v)
		end))

		table.insert(entitylib.Connections, workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
			gameCamera = workspace.CurrentCamera or workspace:FindFirstChildWhichIsA('Camera')
		end))

		entitylib.Running = true
	end

	entitylib.addPlayer = function(plr)
		if entitylib.PlayerConnections[plr] then
			for _, conn in ipairs(entitylib.PlayerConnections[plr]) do
				if conn and typeof(conn) == "RBXScriptConnection" then
					conn:Disconnect()
				end
			end
		end

		if plr.Character then
			entitylib.refreshEntity(plr.Character, plr)
		end
		entitylib.PlayerConnections[plr] = {
			plr.CharacterAdded:Connect(function(char)
				entitylib.refreshEntity(char, plr)
			end),
			plr.CharacterRemoving:Connect(function(char)
				entitylib.removeEntity(char, plr == lplr)
			end),
			plr:GetAttributeChangedSignal('Team'):Connect(function()
				if plr == lplr then
					for _, v in entitylib.List do
						local newTargetable = entitylib.targetCheck(v)
						if v.Targetable ~= newTargetable then
							v.Targetable = newTargetable
							entitylib.Events.EntityUpdated:Fire(v)
						end
					end
				else
					entitylib.refreshEntity(plr.Character, plr)
					for _, v in entitylib.List do
						if v.Player ~= plr and v.Targetable ~= entitylib.targetCheck(v) then
							local newTargetable = entitylib.targetCheck(v)
							v.Targetable = newTargetable
							entitylib.Events.EntityUpdated:Fire(v)
						end
					end
				end
			end)
		}
	end

	entitylib.addEntity = function(char, plr, teamfunc)
		if not char then return end
		entitylib.EntityThreads[char] = task.spawn(function()
			local hum, humrootpart, head
			if plr then
				hum = waitForChildOfType(char, 'Humanoid', 10)
				humrootpart = hum and waitForChildOfType(hum, 'RootPart', workspace.StreamingEnabled and 9e9 or 10, true)
				head = char:WaitForChild('Head', 10) or humrootpart
			else
				hum = {HipHeight = 0.5}
				humrootpart = waitForChildOfType(char, 'PrimaryPart', 10, true)
				head = humrootpart
			end
			local updateobjects = {}
			if plr and plr ~= lplr then
				local names = {'ArmorInvItem_0', 'ArmorInvItem_1', 'ArmorInvItem_2', 'HandInvItem'}
				for _, name in names do
					local found = char:FindFirstChild(name)
					if found then
						table.insert(updateobjects, found)
					end
				end
			end

			if hum and humrootpart then
				local entity = {
					Connections = {},
					Character = char,
					Health = (function()
						local hp = char:GetAttribute('Health') or 100
						local shield = 0
						for k, v in pairs(char:GetAttributes()) do
							if type(k) == 'string' and k:sub(1, 7) == 'Shield_' and type(v) == 'number' and v > 0 then
								shield = shield + v
							end
						end
						return hp + shield
					end)(),
					Head = head,
					Humanoid = hum,
					HumanoidRootPart = humrootpart,
					HipHeight = hum.HipHeight + (humrootpart.Size.Y / 2) + (hum.RigType == Enum.HumanoidRigType.R6 and 2 or 0),
					Jumps = 0,
					JumpTick = tick(),
					Jumping = false,
					LandTick = tick(),
					MaxHealth = char:GetAttribute('MaxHealth') or 100,
					NPC = plr == nil,
					Player = plr,
					RootPart = humrootpart,
					TeamCheck = teamfunc
				}

				if plr == lplr then
					entity.AirTime = tick()
					entitylib.character = entity
					entitylib.isAlive = true
					entitylib.Events.LocalAdded:Fire(entity)
					table.insert(entity.Connections, char.AttributeChanged:Connect(function(attr)
						vapeEvents.AttributeChanged:Fire(attr)
					end))
				else
					entity.Targetable = entitylib.targetCheck(entity)

					if not plr then
						table.insert(entity.Connections, char.AttributeChanged:Connect(function(attr)
							if attr == 'Team' then
								entity.Targetable = entitylib.targetCheck(entity)
								entitylib.Events.EntityUpdated:Fire(entity)
							end
						end))
					end

					for _, v in entitylib.getUpdateConnections(entity) do
						table.insert(entity.Connections, v:Connect(function()
							entity.Health = (char:GetAttribute('Health') or 100) + getShieldAttribute(char)
							entity.MaxHealth = char:GetAttribute('MaxHealth') or 100
							entitylib.Events.EntityUpdated:Fire(entity)
						end))
					end

-- Tinko Vape (entitylib.addEntity内)
for _, v in updateobjects do
    table.insert(entity.Connections, v:GetPropertyChangedSignal('Value'):Connect(function()
        task.delay(0.1, function()
            if bedwars.getInventory then
                store.inventories[plr] = bedwars.getInventory(plr)
                entitylib.Events.EntityUpdated:Fire(entity)
            end
        end)
    end))
end

					if plr then
						local anim = char:FindFirstChild('Animate')
						if anim then
							pcall(function()
								local jumpAnimId = anim.jump:FindFirstChildWhichIsA('Animation').AnimationId
								table.insert(entity.Connections, hum.StateChanged:Connect(function(old, new)
									if new == Enum.HumanoidStateType.Jumping then
										entity.JumpTick = tick()
										entity.Jumps += 1
										entity.LandTick = tick() + 1
										entity.Jumping = entity.Jumps > 1
									elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running or new == Enum.HumanoidStateType.Freefall then
										entity.Jumping = false
									end
								end))
							end)
						end

						task.delay(0.1, function()
							if bedwars.getInventory then
								store.inventories[plr] = bedwars.getInventory(plr)
							end
						end)
					end
					table.insert(entitylib.List, entity)
					entitylib.Events.EntityAdded:Fire(entity)
				end

				table.insert(entity.Connections, char.ChildRemoved:Connect(function(part)
					if part == humrootpart or part == hum or part == head then
						if part == humrootpart and hum.RootPart then
							humrootpart = hum.RootPart
							entity.RootPart = hum.RootPart
							entity.HumanoidRootPart = hum.RootPart
							return
						end
						entitylib.removeEntity(char, plr == lplr)
					end
				end))
			end
			entitylib.EntityThreads[char] = nil
		end)
	end

	entitylib.getUpdateConnections = function(ent)
		local char = ent.Character
		local tab = {
			char:GetAttributeChangedSignal('Health'),
			char:GetAttributeChangedSignal('MaxHealth'),
			{
				Connect = function()
					ent.Friend = ent.Player and isFriend(ent.Player) or nil
					ent.Target = ent.Player and isTarget(ent.Player) or nil
					return {Disconnect = function() end}
				end
			}
		}

		if ent.Player then
			table.insert(tab, ent.Player:GetAttributeChangedSignal('PlayingAsKit'))
			table.insert(tab, ent.Player:GetAttributeChangedSignal('PlayingAsKits'))

			local vkSignal = {
				Connect = function(_, func)
					local conn = ent.Player:GetAttributeChangedSignal('VoidKnightTier'):Connect(function()
						lastUpdate[ent] = 0
						func()
					end)
					return conn
				end
			}
			table.insert(tab, vkSignal)
		end

		local blockKickerSignal = {
			Connect = function(_, func)
				local conn = char.AttributeChanged:Connect(function(attr)
					if attr == 'BlockKickerKit_BlockCount' then
						lastUpdate[ent] = 0
						func()
					end
				end)
				return conn
			end
		}
		table.insert(tab, blockKickerSignal)

		local shieldSignal = {
			Connect = function(_, func)
				local conn = char.AttributeChanged:Connect(function(attr)
					if attr:find('Shield') then
						func()
					end
				end)
				return conn
			end
		}
		table.insert(tab, shieldSignal)

		return tab
	end

	entitylib.targetCheck = function(ent)
		if ent.Character and ent.Character:HasTag('petrified-player') then return false end
		if ent.TeamCheck then
			return ent:TeamCheck()
		end
		if ent.NPC then
			local npcTeam = ent.Character and ent.Character:GetAttribute('Team')
			return lplr:GetAttribute('Team') ~= npcTeam
		end
		if isFriend(ent.Player) then return false end
		return lplr:GetAttribute('Team') ~= ent.Player:GetAttribute('Team')
	end
	vape:Clean(entitylib.Events.LocalAdded:Connect(updateVelocity))
end)
if not entitylib.getEntity then
	entitylib.getEntity = function(obj)
		if typeof(obj) ~= 'Instance' then return nil end
		for _, v in entitylib.List do
			if v.Character == obj or v.Player == obj then return v end
		end
		return nil
	end
end
if not entitylib.isVulnerable then
	entitylib.isVulnerable = function(ent) return (ent and ent.Health and ent.Health > 0) and true or false end
end
if not entitylib.AllPosition then
	entitylib.AllPosition = function(opt)
		local res = {}
		local origin = opt.Origin or (entitylib.character and entitylib.character.RootPart.Position)
		if not origin then return res end
		for _, v in entitylib.List do
			if v.RootPart and v.Targetable and ((v.Player and opt.Players) or ((not v.Player) and opt.NPCs)) then
				if (v.RootPart.Position - origin).Magnitude <= (opt.Range or 20) then table.insert(res, v) end
			end
		end
				if opt.Wallcheck and entitylib.Wallcheck then
			for i = #res, 1, -1 do
				local ok, blocked = pcall(entitylib.Wallcheck, origin, res[i].RootPart.Position, true, res[i])
				if ok and blocked then table.remove(res, i) end
			end
		end
		local sorter = opt.Sort
		if type(sorter) == 'function' then
			pcall(function()
				table.sort(res, function(a, b)
					local ok, r = pcall(sorter, {Entity = a}, {Entity = b})
					if ok then return r and true or false end
					return (a.RootPart.Position - origin).Magnitude < (b.RootPart.Position - origin).Magnitude
				end)
			end)
		else
			table.sort(res, function(a, b)
				return (a.RootPart.Position - origin).Magnitude < (b.RootPart.Position - origin).Magnitude
			end)
		end
		if opt.Limit then while #res > opt.Limit do table.remove(res) end end
		return res
	end
end
-- [patch] entity query fallbacks (only when the core library lacks them)
if not entitylib.EntityPosition then
	entitylib.EntityPosition = function(opt)
		local list = entitylib.AllPosition(opt or {})
		return list and list[1] or nil
	end
end
if not entitylib.EntityMouse then
	entitylib.EntityMouse = function(opt)
		opt = opt or {}
		local origin = opt.MouseOrigin
			or (inputService.TouchEnabled and gameCamera.ViewportSize / 2 or inputService:GetMouseLocation())
		local best, bestMag = nil, opt.Range or 1000
		for _, v in entitylib.AllPosition(opt) do
			if v.RootPart then
				local sp, vis = gameCamera:WorldToViewportPoint(v.RootPart.Position)
				if vis then
					local mag = (Vector2.new(sp.X, sp.Y) - origin).Magnitude
					if mag <= bestMag then best, bestMag = v, mag end
				end
			end
		end
		return best
	end
end
if not entitylib.Wallcheck then
	entitylib.Wallcheck = function(origin, position, ignore)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = {lplr.Character, gameCamera}
		if typeof(ignore) == 'Instance' then
			table.insert(filter, ignore)
		elseif type(ignore) == 'table' then
			for _, v in ignore do table.insert(filter, v) end
		end
		params.FilterDescendantsInstances = filter
		return workspace:Raycast(origin, position - origin, params)
	end
end

entitylib.start()

run(function()
	-- [FIX] Knit: canDebug + KnitClient fallback + upvalue scan
	getgenv().canDebug = (function()
		local ok, name = pcall(identifyexecutor)
		if ok and type(name) == 'string' and table.find({'Solara', 'Xeno'}, name) then return false end
		return type(debug) == 'table' and type(debug.getupvalue) == 'function' and type(debug.getconstants) == 'function'
	end)()

	local KnitInit, Knit, knitModule
	local _knitStart = os.clock()
	repeat
		KnitInit, Knit = pcall(function()
			if not canDebug then
				return require(replicatedStorage.rbxts_include.node_modules['@easy-games'].knit.src).KnitClient
			end
			knitModule = knitModule or require(lplr.PlayerScripts.TS.knit)
			local setup = knitModule and knitModule.setup
			local k = safeUpvalue(setup, 9)
			if type(k) == 'table' and type(k.Controllers) == 'table' then return k end
			for i = 1, 48 do
				local v = safeUpvalue(setup, i)
				if type(v) == 'table' and type(v.Controllers) == 'table' then return v end
			end
			local ok, KC = pcall(function()
				return require(replicatedStorage.rbxts_include.node_modules['@easy-games'].knit.src).KnitClient
			end)
			if ok and type(KC) == 'table' and type(KC.Controllers) == 'table' then return KC end
			return nil
		end)
		if KnitInit and type(Knit) == 'table' and type(Knit.Controllers) == 'table' then break end
				KnitInit, Knit = false, nil
		task.wait(0.25)
		if os.clock() - _knitStart > 60 then
			warn('[patch] Knit init timed out')
			return
		end
	until Knit
	getgenv().Knit = Knit

	if canDebug and type(Knit.Start) == 'function' and not safeUpvalue(Knit.Start, 1) then
		local t0 = tick()
		repeat task.wait() until safeUpvalue(Knit.Start, 1) or tick() - t0 > 30
	end

	local function tryRequire(fn, fallback)
		local ok, res = pcall(fn)
		if ok and res ~= nil then return res end
		return fallback
	end
	local Flamework = tryRequire(function()
		return require(replicatedStorage['rbxts_include']['node_modules']['@flamework'].core.out).Flamework
	end, {resolveDependency = function() return nil end})
	local InventoryUtil = tryRequire(function()
		return require(replicatedStorage.TS.inventory['inventory-util']).InventoryUtil
	end, nil)
	local Remotes = tryRequire(function() return require(replicatedStorage.TS.remotes).default end, nil)
	local Client = Remotes and Remotes.Client
	if not Client then warn('[fix] remotes Client missing') return end
		local failedRequires = {}
	local function safeRequire(name, fn)
		local ok, res = pcall(fn)
		if ok and res ~= nil then return res end
		table.insert(failedRequires, name)
		return nil
	end

	local OldGet, OldBreak = Client.Get

	local failedRequires = {}
	local function safeRequire(name, fn)
		local ok, res = pcall(fn)
		if ok and res ~= nil then return res end
		table.insert(failedRequires, name)
		return nil
	end
-- [patch] A6e drop old safeRequire def : dangling legacy block removed (2 lines)
local RemoteHandler = {CachedRemotes = {}}
	RemoteHandler.__index = RemoteHandler
	local function GetRemote(id)
		local ok, r = pcall(Client.GetOrThrow, Client, id)
		if ok and r then return r end
		local ok2, r2 = pcall(function() return Client:Get(id) end)
		return ok2 and r2 or nil
	end
	function RemoteHandler.Get(self, id)
		if RemoteHandler.CachedRemotes[id] then return RemoteHandler.CachedRemotes[id] end
		local remote = setmetatable({ID = id, RequestsInLastMinute = 0, MaxRequestsPerMinute = 300, LastRateLimitReset = 0}, RemoteHandler)
		local ok, r = pcall(GetRemote, id)
		remote.Success, remote.Remote = ok, (ok and r or nil)
		RemoteHandler.CachedRemotes[id] = remote
		return remote
	end
	function RemoteHandler:ResetRateLimit()
		self.RequestsInLastMinute = 0
		self.LastRateLimitReset = os.clock()
	end
	function RemoteHandler:GetCurrentRequests() return self.RequestsInLastMinute end
	function RemoteHandler:IncrementRequests() self.RequestsInLastMinute += 1 end
	function RemoteHandler:GetRateLimit() return self.MaxRequestsPerMinute end
	function RemoteHandler:Fire(method, ...)
		local r = self.Remote
		local noop
		noop = {andThen = function() return noop end, catch = function() return noop end, await = function() return nil end}
		if not self.Success or not r then return noop end
		if (os.clock() - self.LastRateLimitReset) >= 60 then self:ResetRateLimit() end
		if self:GetCurrentRequests() >= self:GetRateLimit() then return noop end
		self:IncrementRequests()
		local call = (method and r[method]) or r.CallServer or r.CallServerAsync or r.SendToServer
		if call then
			local ok, res = pcall(call, r, ...)
			if ok and res ~= nil then return res end
		end
		return noop
	end

	local rakNet = false
	run(function()
		rakNet = typeof(raknet) == 'table'
	end)

	bedwars = setmetatable({
		RankMeta = safeRequire('RankMeta', function() return require(replicatedStorage.TS.rank['rank-meta']).RankMeta end),
		BalanceFile = safeRequire('BalanceFile', function() return require(replicatedStorage.TS.balance["balance-file"]).BalanceFile end),
		ClientSyncEvents = safeRequire('ClientSyncEvents', function() return require(lplr.PlayerScripts.TS['client-sync-events']).ClientSyncEvents end),
		SyncEventPriority = safeRequire('SyncEventPriority', function() return require(replicatedStorage.rbxts_include.node_modules['@easy-games']['sync-event'].out) end),
		AbilityId = safeRequire('AbilityId', function() return require(replicatedStorage.TS.ability['ability-id']).AbilityId end),
		IdUtil = safeRequire('IdUtil', function() return require(replicatedStorage.TS.util['id-util']).IdUtil end),
		BlockSelector = safeRequire('BlockSelector', function() return require(game:GetService("ReplicatedStorage").rbxts_include.node_modules["@easy-games"]["block-engine"].out.client.select["block-selector"]).BlockSelector end),
		KnockbackUtilInstance = replicatedStorage.TS.damage['knockback-util'],
		BedwarsKitSkin = safeRequire('BedwarsKitSkin', function() return require(replicatedStorage.TS.games.bedwars['kit-skin']['bedwars-kit-skin-meta']).BedwarsKitSkinMeta end),
		KitController = Knit and Knit.Controllers and Knit.Controllers.KitController,
		FishermanUtil = safeRequire('FishermanUtil', function() return require(replicatedStorage.TS.games.bedwars.kit.kits.fisherman['fisherman-util']).FishermanUtil end),
		FishMeta = safeRequire('FishMeta', function() return require(replicatedStorage.TS.games.bedwars.kit.kits.fisherman['fish-meta']) end),
		MatchHistroyApp = safeRequire('MatchHistroyApp', function() return require(lplr.PlayerScripts.TS.controllers.global["match-history"].ui["match-history-moderation-app"]).MatchHistoryModerationApp end),
		MatchHistroyController = Knit and Knit.Controllers and Knit.Controllers.MatchHistoryController,
		BlockEngine = safeRequire('BlockEngine', function() return require(lplr.PlayerScripts.TS.lib['block-engine']['client-block-engine']).ClientBlockEngine end),
		BlockSelectorMode = safeRequire('BlockSelectorMode', function() return require(game:GetService("ReplicatedStorage").rbxts_include.node_modules["@easy-games"]["block-engine"].out.client.select["block-selector"]).BlockSelectorMode end),
		EntityUtil = safeRequire('EntityUtil', function() return require(game:GetService("ReplicatedStorage").TS.entity["entity-util"]).EntityUtil end),
		GamePlayer = safeRequire('GamePlayer', function() return require(replicatedStorage.TS.player['game-player']) end),
		OfflinePlayerUtil = safeRequire('OfflinePlayerUtil', function() return require(replicatedStorage.TS.player['offline-player-util']) end),
		PlayerUtil = safeRequire('PlayerUtil', function() return require(replicatedStorage.TS.player['player-util']) end),
		KKKnitController = safeRequire('KKKnitController', function() return require(lplr.PlayerScripts.TS.lib.knit['knit-controller']) end),
		AbilityController = safeRequire('AbilityController', function() return Flamework.resolveDependency('@easy-games/game-core:client/controllers/ability/ability-controller@AbilityController') end),
		CooldownController = safeRequire('CooldownController', function() return Flamework.resolveDependency("@easy-games/game-core:client/controllers/cooldown/cooldown-controller@CooldownController") end),
		CooldownIDS = safeRequire('CooldownIDS', function() return require(replicatedStorage.TS.cooldown["cooldown-id"]).CooldownId end),
		AnimationType = safeRequire('AnimationType', function() return require(replicatedStorage.TS.animation['animation-type']).AnimationType end),
		AnimationUtil = safeRequire('AnimationUtil', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out['shared'].util['animation-util']).AnimationUtil end),
		AppController = safeRequire('AppController', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out.client.controllers['app-controller']).AppController end),
		BedBreakEffectMeta = safeRequire('BedBreakEffectMeta', function() return require(replicatedStorage.TS.locker['bed-break-effect']['bed-break-effect-meta']).BedBreakEffectMeta end),
		BedwarsKitMeta = safeRequire('BedwarsKitMeta', function() return require(replicatedStorage.TS.games.bedwars.kit['bedwars-kit-meta']).BedwarsKitMeta end),
		BlockBreaker = Knit and Knit.Controllers and Knit.Controllers.BlockBreakController and Knit.Controllers.BlockBreakController.blockBreaker,
		BlockController = safeRequire('BlockController', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out).BlockEngine end),
		BlockPlacer = safeRequire('BlockPlacer', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out.client.placement['block-placer']).BlockPlacer end),
		BowConstantsTable = (function()
			local pc = Knit and Knit.Controllers and Knit.Controllers.ProjectileController
			if not (pc and type(pc.enableBeam) == 'function') then return {} end
			local ok, ups = pcall(debug.getupvalues, pc.enableBeam)
			if ok and type(ups) == 'table' then
				for _, v in ups do
					if type(v) == 'table' and rawget(v, 'RelX') and rawget(v, 'RelY') and rawget(v, 'RelZ') then return v end
				end
			end
			return findUpvalueTable(pc.enableBeam, function(t) return rawget(t, 'RelX') ~= nil and rawget(t, 'RelY') ~= nil end, 64) or {}
		end)(),
		ClickHold = safeRequire('ClickHold', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out.client.ui.lib.util['click-hold']).ClickHold end),
		Client = safeRequire('Client', function() return Client end),
		ClientConstructor = safeRequire('ClientConstructor', function() return require(replicatedStorage['rbxts_include']['node_modules']['@rbxts'].net.out.client) end),
		ClientDamageBlock = safeRequire('ClientDamageBlock', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['block-engine'].out.shared.remotes).BlockEngineRemotes.Client end),
		CombatConstant = safeRequire('CombatConstant', function() return require(replicatedStorage.TS.combat['combat-constant']).CombatConstant end),
		SharedConstants = (function()
			local ok, mod = pcall(function() return require(replicatedStorage.TS['shared-constants']) end)
			if not ok or not mod then return {BLOCK_PLACE_CPS = 12} end
			if type(mod.CpsConstants) == 'table' then return mod.CpsConstants end
			return mod
		end)(),
		DamageIndicator = Knit and Knit.Controllers and Knit.Controllers.DamageIndicatorController and Knit.Controllers.DamageIndicatorController.spawnDamageIndicator,
		DefaultKillEffect = safeRequire('DefaultKillEffect', function() return require(lplr.PlayerScripts.TS.controllers.global.locker['kill-effect'].effects['default-kill-effect']) end),
		EmoteType = safeRequire('EmoteType', function() return require(replicatedStorage.TS.locker.emote['emote-type']).EmoteType end),
		GameAnimationUtil = safeRequire('GameAnimationUtil', function() return require(replicatedStorage.TS.animation['animation-util']).GameAnimationUtil end),
		NotificationController = safeRequire('NotificationController', function() return Flamework.resolveDependency('@easy-games/game-core:client/controllers/notification-controller@NotificationController') end),
				getIcon = function(item, showinv)
			local meta = bedwars and bedwars.ItemMeta
			local im = meta and item and item.itemType and meta[item.itemType]
			return (im and showinv and im.image) or ''
		end,
		getInventory = safeRequire('getInventory', function() return function(plr)
			local suc, res = pcall(function()
				return InventoryUtil.getInventory(plr)
			end)
			return suc and res or {
				items = {},
				armor = {}
			}
		end end),
		MatchHistoryController = safeRequire('MatchHistoryController', function() return require(lplr.PlayerScripts.TS.controllers.global['match-history']['match-history-controller']) end),
		PlayerProfileUIController = safeRequire('PlayerProfileUIController', function() return require(lplr.PlayerScripts.TS.controllers.global['player-profile']['player-profile-ui-controller']) end),
		HudAliveCount = safeRequire('HudAliveCount', function() return require(lplr.PlayerScripts.TS.controllers.global['top-bar'].ui.game['hud-alive-player-counts']).HudAlivePlayerCounts end),
		ItemMeta = (function()
			local ok, mod = pcall(function() return require(replicatedStorage.TS.item['item-meta']) end)
			if not ok or not mod then return {} end
			local v = safeUpvalue(mod.getItemMeta, 1)
			if type(v) == 'table' and next(v) then return v end
			if type(mod.items) == 'table' and next(mod.items) then return mod.items end
			return findUpvalueTable(mod.getItemMeta, function(t)
				local kk, vv = next(t)
				return type(kk) == 'string' and type(vv) == 'table'
			end, 64) or {}
		end)(),
		KillEffectMeta = safeRequire('KillEffectMeta', function() return require(replicatedStorage.TS.locker['kill-effect']['kill-effect-meta']).KillEffectMeta end),
		KillFeedController = safeRequire('KillFeedController', function() return Flamework.resolveDependency('client/controllers/game/kill-feed/kill-feed-controller@KillFeedController') end),
		SoundList = safeRequire('SoundList', function() return require(replicatedStorage.TS.sound['game-sound']).GameSound end),
		AudioManager = safeRequire('AudioManager', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).AudioManager end),
		Knit = safeRequire('Knit', function() return Knit end),
		KnockbackUtil = safeRequire('KnockbackUtil', function() return require(replicatedStorage.TS.damage['knockback-util']).KnockbackUtil end),
		MageKitUtil = safeRequire('MageKitUtil', function() return require(replicatedStorage.TS.games.bedwars.kit.kits.mage['mage-kit-util']).MageKitUtil end),
		NametagController = Knit and Knit.Controllers and Knit.Controllers.NametagController,
		PartyController = safeRequire('PartyController', function() return Flamework.resolveDependency("@easy-games/lobby:client/controllers/party-controller@PartyController") end),
		ProjectileMeta = safeRequire('ProjectileMeta', function() return require(replicatedStorage.TS.projectile['projectile-meta']).ProjectileMeta end),
		QueryUtil = safeRequire('QueryUtil', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).GameQueryUtil end),
		QueueCard = safeRequire('QueueCard', function() return require(lplr.PlayerScripts.TS.controllers.global.queue.ui['queue-card']).QueueCard end),
		QueueMeta = safeRequire('QueueMeta', function() return require(replicatedStorage.TS.game['queue-meta']).QueueMeta end),
		Roact = safeRequire('Roact', function() return require(replicatedStorage['rbxts_include']['node_modules']['@rbxts']['roact'].src) end),
		RuntimeLib = safeRequire('RuntimeLib', function() return require(replicatedStorage['rbxts_include'].RuntimeLib) end),
		Store = safeRequire('Store', function() return require(lplr.PlayerScripts.TS.ui.store).ClientStore end),
		TeamUpgradeMeta = (function()
			local ok, mod = pcall(function() return require(replicatedStorage.TS.games.bedwars['team-upgrade']['team-upgrade-meta']) end)
			if not ok or not mod then return {} end
			for _, idx in {2, 6} do
				local v = safeUpvalue(mod.getTeamUpgradeMetaForQueue, idx)
				if type(v) == 'table' and next(v) then return v end
			end
			return findUpvalueTable(mod.getTeamUpgradeMetaForQueue, function(t)
				local kk, vv = next(t)
				return type(kk) == 'string' and type(vv) == 'table' and vv.tiers ~= nil
			end, 64) or {}
		end)(),
		UILayers = safeRequire('UILayers', function() return require(replicatedStorage['rbxts_include']['node_modules']['@easy-games']['game-core'].out).UILayers end),
		VisualizerUtils = safeRequire('VisualizerUtils', function() return require(lplr.PlayerScripts.TS.lib.visualizer['visualizer-utils']).VisualizerUtils end),
		WeldTable = safeRequire('WeldTable', function() return require(replicatedStorage.TS.util['weld-util']).WeldUtil end),
		WinEffectMeta = safeRequire('WinEffectMeta', function() return require(replicatedStorage.TS.locker['win-effect']['win-effect-meta']).WinEffectMeta end),
		ZapNetworking = safeRequire('ZapNetworking', function() return require(lplr.PlayerScripts.TS.lib.network) end),
		Handler = RemoteHandler,
		Flamework = Flamework,
		Remotes = Remotes,
	}, {
		__index = function(self, ind)
			local ctrl = Knit and Knit.Controllers
			local val = ctrl and rawget(ctrl, ind) or nil
			if val ~= nil then rawset(self, ind, val) end
			return val
		end
	})

	getgenv().bedwars = bedwars

	local CTRL = setmetatable({}, {__index = function(_, k)
		local c = Knit and Knit.Controllers and rawget(Knit.Controllers, k)
		if c ~= nil then return c end
		return setmetatable({}, {__index = function() return function() end end})
	end})
	local remoteNames = {
		AfkStatus = safeGetProto(CTRL.AfkController.KnitStart, 1),
		AttackEntity = CTRL.SwordController.sendServerRequest,
		BeePickup = CTRL.BeeNetController.trigger,
		CannonAim = safeGetProto(CTRL.CannonController.startAiming, 5),
		CannonLaunch = CTRL.CannonHandController.launchSelf,
		ConsumeBattery = safeGetProto(CTRL.BatteryController.onKitLocalActivated, 1),
		ConsumeItem = safeGetProto(CTRL.ConsumeController.onEnable, 1),
		ConsumeSoul = CTRL.GrimReaperController.consumeSoul,
		ConsumeTreeOrb = safeGetProto(CTRL.EldertreeController.createTreeOrbInteraction, 1),
		DepositPinata = safeGetProto(safeGetProto(CTRL.PiggyBankController.KnitStart, 2), 5),
		DragonBreath = safeGetProto(CTRL.VoidDragonController.onKitLocalActivated, 5),
		DragonEndFly = safeGetProto(CTRL.VoidDragonController.flapWings, 1),
		DragonFly = CTRL.VoidDragonController.flapWings,
		DropItem = CTRL.ItemDropController.dropItemInHand,
		EquipItem = safeRequire('EquipItemProto', function() return safeGetProto(require(replicatedStorage.TS.entity.entities['inventory-entity']).InventoryEntity.equipItem, 3) end),
		FireProjectile = safeUpvalue(CTRL.ProjectileController.launchProjectileWithValues, 2) or 'ProjectileFire',
		GroundHit = CTRL.FallDamageController.KnitStart,
		GuitarHeal = CTRL.GuitarController.performHeal,
		HannahKill = safeGetProto(CTRL.HannahController.registerExecuteInteractions, 1),
		HarvestCrop = safeGetProto(safeGetProto(CTRL.CropController.KnitStart, 4), 1),
		KaliyahPunch = safeGetProto(CTRL.DragonSlayerController.onKitLocalActivated, 1),
		MageSelect = safeGetProto(CTRL.MageController.registerTomeInteraction, 1),
		MinerDig = safeGetProto(CTRL.MinerController.setupMinerPrompts, 1),
		PickupItem = CTRL.ItemDropController.checkForPickup,
		PickupMetal = safeGetProto(CTRL.HiddenMetalController.onKitLocalActivated, 4),
		ReportPlayer = safeRequire('ReportPlayer', function() return require(lplr.PlayerScripts.TS.controllers.global.report['report-controller']).default.reportPlayer end),
		ResetCharacter = safeGetProto(CTRL.ResetController.createBindable, 1),
		SummonerClawAttack = CTRL.SummonerClawHandController.attack,
		WarlockTarget = safeGetProto(CTRL.WarlockStaffController.KnitStart, 2)
	}

	local function dumpRemote(tab)
		local ind
		for i, v in tab do
			if v == 'Client' then
				ind = i
				break
			end
		end
		return ind and tab[ind + 1] or ''
	end

	local preDumped = {
		EquipItem = 'SetInvItem',
		ActivateGravestone = 'ActivateGravestone',
		CollectCollectableEntity = 'CollectCollectableEntity',
		DefenderRequestPlaceBlock = 'DefenderRequestPlaceBlock',
		RequestDragonPunch = 'RequestDragonPunch',
		Harvest = 'CropHarvest',
		DepositCoins = 'DepositCoins',
		BedwarsPurchaseItem = 'BedwarsPurchaseItem',
		BedBreakEffectTriggered = 'BedBreakEffectTriggered',
		BloodAssassinSelectContract = 'BloodAssassinSelectContract',
		Mimic = 'MimicBlock',
		StyxPortal = 'UseStyxPortalFromClient',
		StyxExitPortal = 'StyxOpenExitPortalFromServer',
		StyxSpawnExitPortal = 'StyxSpawnExitPortalFromServer',
		StyxSpawnEntrancePortal = 'StyxSpawnEntrancePortalFromServer',
		TryOpenStyxPortalExit = 'StyxTryOpenExitPortalFromClient',
		TeleportToLobby = 'TeletoLobby',
		FishCaught = 'FishCaught',
		SpawnRaven = 'SpawnRaven',
		PaladinAbilityRequest = 'PaladinAbilityRequest',
		OwlActionAbilities = 'OwlActionAbilities',
		DrillAttack = 'DrillAttack',
		UpgradeFrostyHammer = 'UpgradeFrostyHammer',
		UpgradeFlamethrower = 'UpgradeFlamethrower',
		TryBlockKick = 'TryBlockKick',   
		Ranks = 'FetchRanks',
		ResearchEnchant = 'EnchantTableResearch',
		DropDroneItem = 'DropDroneItem',
		AttemptFireOasisProjectiles = 'AttemptFireOasisProjectiles',
		WinEffectTriggered = 'WinEffectTriggered',
		ExtractFromDrill = 'ExtractFromDrill',
		HannahPromptTrigger = 'HannahPromptTrigger',
		DragonFlap = 'DragonFlap',
		DragonBreath = 'DragonBreath',
		AttemptCardThrow = 'AttemptCardThrow',
		LearnElementTome = 'LearnElementTome',
		RequestMoveSlime = 'RequestMoveSlime',
		SummonOwl = 'SummonOwl',
		RemoveOwl = 'RemoveOwl',
		OwlFireProjectile = 'OwlFireProjectile',
		OwlAiming = 'OwlAiming',
		MimicBlockPickPocketPlayer = 'MimicBlockPickPocketPlayer',
		DestroyPetrifiedPlayer = 'DestroyPetrifiedPlayer',
		UseAbility = 'useAbility',
		FishFound = 'FishFound',
	}

	for k, v in pairs(preDumped) do
		if not remotes[k] then
			remotes[k] = v
		end
	end

	for i, v in remoteNames do
		local remote
		if type(v) == "string" then
			remote = v
		elseif type(v) == "function" then
			local okc, consts = pcall(debug.getconstants, v)
			remote = (okc and type(consts) == 'table') and dumpRemote(consts) or ''
		else
			remote = ""
		end

		if remote == '' or remote == nil then
			if not preDumped[i] then
				notif('Vape', 'Failed to grab remote ('..tostring(i)..')', 10, 'alert')
			end
			remote = preDumped[i] or ''
		end
		remotes[i] = remote
	end

	local remoteAlias = {
		AttackEntity = 'SwordHit', EquipItem = 'SetInvItem', FireProjectile = 'ProjectileFire',
		PickupItem = 'PickupItemDrop', AfkStatus = 'AfkInfo', CannonAim = 'AimCannon',
		CannonLaunch = 'LaunchSelfFromCannon', ConsumeSoul = 'ConsumeGrimReaperSoul',
		GuitarHeal = 'PlayGuitar', BeePickup = 'PickUpBee',
		SummonerClawAttack = 'SummonerClawAttackRequest', WarlockTarget = 'WarlockLinkTarget',
		HarvestCrop = 'CropHarvest', MinerDig = 'DestroyPetrifiedPlayer',
		PickupMetal = 'CollectCollectableEntity', DepositPinata = 'DepositCoins',
	}
	for k, v in remoteAlias do
		if not remotes[k] or remotes[k] == '' then remotes[k] = v end
	end
	getgenv().remotes = remotes

	OldBreak = bedwars.BlockController and bedwars.BlockController.isBlockBreakable

	Client.Get = function(self, remoteName)
		local call = OldGet(self, remoteName)

		if remoteName == remotes.AttackEntity then
			return {
				instance = call.instance,
				SendToServer = function(_, attackTable, ...)
					local suc, plr = pcall(function()
						return playersService:GetPlayerFromCharacter(attackTable.entityInstance)
					end)

					local selfpos = attackTable.validate.selfPosition.value
					local targetpos = attackTable.validate.targetPosition.value
					store.attackReach = ((selfpos - targetpos).Magnitude * 100) // 1 / 100
					store.attackReachUpdate = tick() + 1

										if Reach.Enabled or HitBoxes.Enabled then
						attackTable.validate.raycast = attackTable.validate.raycast or {}
						local weaponMeta = attackTable.weapon and itemMeta(attackTable.weapon.Name)
						local reach = (weaponMeta and weaponMeta.sword and weaponMeta.sword.attackRange)
							or (bedwars.CombatConstant and bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE)
							or 14.4
						local delta = targetpos - selfpos
						if delta.Magnitude > 0.001 then
							attackTable.validate.selfPosition.value += delta.Unit * math.max(delta.Magnitude - (reach - 0.001), 0)
						end
					end

					-- if suc and plr then 
						-- if getAccountTier(lplr) == 0 and getAccountTier(plr) <= 4 then
							-- return
						-- end
						-- if getAccountTier(plr) >= 99 and getAccountTier(lplr) >= 4 then
							-- return
						-- end
					-- end

					return call:SendToServer(attackTable, ...)
				end
			}
		elseif remoteName == 'StepOnSnapTrap' and TrapDisabler.Enabled then
			return {SendToServer = function() end}
		end

		return call
	end

	local bedtms = {}

	if not (bedwars.BlockController and bedwars.Store and bedwars.ZapNetworking and bedwars.BlockPlacer and bedwars.BlockEngine) then
		warn('[fix] missing modules: '..table.concat(failedRequires, ', '))
		return
	end
	bedwars.DefaultPlaceCPS = bedwars.SharedConstants and bedwars.SharedConstants.BLOCK_PLACE_CPS or 12
	if not bedwars.SoundManager then
		bedwars.SoundManager = {playSound = function(_, id, opts)
			if not id or not bedwars.AudioManager then return end
			return (pcall(function()
				if type(opts) == 'table' then
					bedwars.AudioManager:playAudio(id, {position = opts.position, volumeMultiplier = opts.volumeMultiplier, playbackSpeedMultiplier = opts.playbackSpeedMultiplier})
				else
					bedwars.AudioManager:playAudio(id)
				end
			end))
		end}
	end
	bedwars.BlockController.isBlockBreakable = function(self, breakTable, plr)
		local obj = bedwars.BlockController:getStore():getBlockAt(breakTable.blockPosition)

		if obj and (obj.Name == 'bed') then
			local lplrtiers = getAccountTier(plr or lplr) or 0
			local teambed = obj:GetAttribute('TeamId') or obj:GetAttribute('Team') or 0
			for _, plrs in playersService:GetPlayers() do
				local char = plrs.Character
				if char then
					local team = char:GetAttribute('Team') or char:GetAttribute('TeamId') or 0
					if team == teambed then
						table.insert(bedtms,{plr=plrs,tier=getAccountTier(plrs) or 0})
					end
				end
			end
			for _, v in bedtms do
				if v.tier then
					if v.tier >= 2 and v.tier < 5 and lplrtiers == 0 then
						return false
					elseif v.tier >= 99 and lplrtiers <= 4 then
						return false
					elseif v.tier >= 99 and lplrtiers >= 99 then
						return OldBreak(self, breakTable, plr)
					else
						return OldBreak(self, breakTable, plr)
					end
				end
			end
			table.clear(bedtms)
		end

		return OldBreak(self, breakTable, plr)
	end

	local cache, blockhealthbar = {}, {blockHealth = -1, breakingBlockPosition = Vector3.zero}
	
	local cacheCleanThread = task.spawn(function()
		while vape.Loaded do
			task.wait(60)
			if vape.Loaded then
				table.clear(cache)
				table.clear(bedtms)
			end
		end
	end)
	vape:Clean(function() task.cancel(cacheCleanThread) end)

		-- [patch] always feed the CLIENT block engine to BlockPlacer (last-definition wins)
	local clientEngine = bedwars.BlockEngine
	if not clientEngine then
		clientEngine = safeRequire('ClientBlockEngineFallback', function()
			return require(lplr.PlayerScripts.TS.lib['block-engine']['client-block-engine']).ClientBlockEngine
		end)
		bedwars.BlockEngine = clientEngine
	end
	if not clientEngine then
		warn('[patch] ClientBlockEngine unavailable, block placement disabled')
		return
	end
	store.blockPlacer = bedwars.BlockPlacer.new(clientEngine, 'wool_white')

	local function getBlockHealth(block, blockpos)
		local blockdata = bedwars.BlockController:getStore():getBlockData(blockpos)
		return (blockdata and (blockdata:GetAttribute('1') or blockdata:GetAttribute('Health')) or block:GetAttribute('Health'))
	end

	local function getBlockHits(block, blockpos)
		if not block then return 0 end
		local breaktype = (itemMeta(block.Name).block or {}).breakType
		local tool = store.tools[breaktype]
		tool = tool and (itemMeta(tool.itemType).breakBlock or {})[breaktype] or 2
		return getBlockHealth(block, bedwars.BlockController:getBlockPosition(blockpos)) / tool
	end

	local function calculatePath(target, blockpos)
		if cache[blockpos] then
						if tick() - (cache[blockpos].timestamp or 0) < 2 then
				local c = cache[blockpos]
				return c[1], c[2], c[3]
			else
				cache[blockpos] = nil
			end
		end
		local visited = {}
		local unvisited = {{0, blockpos}}
		local distances = {[blockpos] = 0}
		local air = {}
		local path = {}
		local unvisitedCount = 1

		for _ = 1, 600 do
			if unvisitedCount == 0 then break end
			local node = unvisited[1]
			unvisited[1] = unvisited[unvisitedCount]
			unvisited[unvisitedCount] = nil
			unvisitedCount = unvisitedCount - 1
			visited[node[2]] = true

			for _, side in sides do
				local neighbor = node[2] + side
				if visited[neighbor] then continue end

				local block = getPlacedBlock(neighbor)
				if not block or block:GetAttribute('NoBreak') or block == target then
					if not block then
						air[node[2]] = true
					end
					continue
				end

				local curdist = getBlockHits(block, neighbor) + node[1]
				if curdist < (distances[neighbor] or math.huge) then
					unvisitedCount = unvisitedCount + 1
					unvisited[unvisitedCount] = {curdist, neighbor}
					distances[neighbor] = curdist
					path[neighbor] = node[2]
				end
			end
		end

		local pos, cost = nil, math.huge
		for node in air do
			local d = distances[node]
			if d and d < cost then
				pos, cost = node, d
			end
		end

		if pos then
			local cacheEntry = {pos, cost, path, timestamp = tick()}
			cache[blockpos] = cacheEntry
			return pos, cost, path
		end
	end

	bedwars.placeBlock = function(pos, item)
		if getItem(item) then
			store.blockPlacer.blockType = item
			local ok, result = pcall(function()
				return store.blockPlacer:placeBlock(bedwars.BlockController:getBlockPosition(pos))
			end)
			if ok then return result end
		end
	end

	local BlockBreakCallbacks = {}
bedwars.BlockBreakCallbacks = BlockBreakCallbacks
do
	local oldHit = bedwars.BlockBreaker.hitBlock
	bedwars.BlockBreaker.hitBlock = function(self, ...)
		if vape.Loaded ~= nil then
			store.lastHit = tick()
			for _, callback in BlockBreakCallbacks do
				callback(self, ...)
			end
		end
		return oldHit(self, ...)
	end
	vape:Clean(function()
		table.clear(BlockBreakCallbacks)
	end)
end

-- ==== CATVAPE AutoTool parity helpers ====
local function isMining()
	local mining = store.breakTool
	return mining ~= nil and mining.expires > tick() and not (mining.session and mining.session.Cancelled)
end
getgenv().isMining = isMining

bedwars.breakBlock = function(block, effects, anim, customHealthbar, autotool, wallcheck, method, directOnly, sequential, session, switchDelay, onTarget)
	if not block or not block.Parent then return end
	if lplr:GetAttribute('DenyBlockBreak') or not entitylib.isAlive then return end
	if session and session.Cancelled then return end
	local okReg, registry = pcall(function() return bedwars.BlockController:getHandlerRegistry() end)
	local handler = (okReg and registry) and registry:getHandler(block.Name) or nil
	local cost, pos, target, path = math.huge
	local mag = 9e9
	local positions = (handler and handler:getContainedPositions(block) or {block.Position / 3})
	for _, v in positions do
		local dpos, dcost, dpath = calculatePath(block, v * 3)
		local dmag = dpos and (entitylib.character.RootPart.Position - dpos).Magnitude
		if dpos and (bedwars.breakClosestMode and (dmag < mag or (dmag == mag and dcost < cost)) or not bedwars.breakClosestMode and (dcost < cost or (dcost == cost and dmag < mag))) then
			cost, pos, target, path, mag = dcost, dpos, v * 3, dpath, dmag
		end
	end
	if not pos then return end
	if (entitylib.character.RootPart.Position - pos).Magnitude > 30 then return end
	local dblock, dpos = getPlacedBlock(pos)
	if not dblock then return end
	if onTarget then pcall(onTarget, pos, path, target) end
	local timeout = math.max(1, lplr:GetNetworkPing() * 4 + 0.5)
	if (workspace:GetServerTimeNow() - bedwars.SwordController.lastAttack) > 0.4 then
		local breaktype = (itemMeta(dblock.Name).block or {}).breakType
		local tool = store.tools[breaktype] or store.tools.stone
		if tool then
			local handValue = lplr.Character and lplr.Character:FindFirstChild('HandInvItem')
			local changed = not store.breakTool or store.breakTool.tool ~= tool.tool or not handValue or handValue.Value ~= tool.tool
			if changed and switchDelay and switchDelay > 0 then
				task.wait(switchDelay)
				if not entitylib.isAlive or (session and session.Cancelled) or getPlacedBlock(pos) ~= dblock or (workspace:GetServerTimeNow() - bedwars.SwordController.lastAttack) <= 0.4 then
					return pos, path, target, false
				end
			end
			local mining = {tool = tool.tool, expires = tick() + timeout, session = session}
			store.breakTool = mining
			if autotool then
				local slot = getHotbar(tool.tool)
				if slot then hotbarSwitch(slot) end
			end
			if changed then
				local success, equipped
				if bedwars.Handler then
					success, equipped = bedwars.Handler:Get('SetInvItem'):Fire('CallServerAsync', {hand = tool.tool}):await()
				else
					success, equipped = pcall(function()
						return bedwars.Client:Get(remotes.EquipItem):CallServerAsync({hand = tool.tool}):await()
					end)
				end
				if not success or equipped == false or not entitylib.isAlive or (session and session.Cancelled) or not handValue or not handValue.Parent then
					return pos, path, target, false
				end
				handValue.Value = tool.tool
			end
			mining.expires = tick() + 0.5
		end
	end
	if blockhealthbar.blockHealth == -1 or dpos ~= blockhealthbar.breakingBlockPosition then
		blockhealthbar.blockHealth = getBlockHealth(dblock, dpos)
		blockhealthbar.breakingBlockPosition = dpos
	end
	if not entitylib.isAlive or (session and session.Cancelled) or getPlacedBlock(pos) ~= dblock then
		table.clear(cache)
		return nil, nil, nil, false
	end
	bedwars.ClientDamageBlock:Get('DamageBlock'):CallServerAsync({
		blockRef = {blockPosition = dpos},
		hitPosition = pos,
		hitNormal = Vector3.FromNormalId(Enum.NormalId.Top)
	}):andThen(function(result)
		if result then
			if result == 'cancelled' then
				store.damageBlockFail = tick() + 0.1
				table.clear(cache)
				return
			end
			if result == 'destroyed' then
				table.clear(cache)
			end
			if effects then
				local blockdmg = (blockhealthbar.blockHealth - (result == 'destroyed' and 0 or getBlockHealth(dblock, dpos)))
				customHealthbar = customHealthbar or bedwars.BlockBreaker.updateHealthbar
				customHealthbar(bedwars.BlockBreaker, {blockPosition = dpos}, blockhealthbar.blockHealth, dblock:GetAttribute('MaxHealth'), blockdmg, dblock)
				blockhealthbar.blockHealth = math.max(blockhealthbar.blockHealth - blockdmg, 0)
				pcall(function()
					if blockhealthbar.blockHealth <= 0 then
						bedwars.BlockBreaker.breakEffect:playBreak(dblock.Name, dpos, lplr)
						bedwars.BlockBreaker.healthbarMaid:DoCleaning()
						blockhealthbar.breakingBlockPosition = Vector3.zero
					else
						bedwars.BlockBreaker.breakEffect:playHit(dblock.Name, dpos, lplr)
					end
				end)
			end
			if anim then
				local animation = bedwars.AnimationUtil:playAnimation(lplr, bedwars.BlockController:getAnimationController():getAssetId(1))
				bedwars.ViewmodelController:playAnimation(15)
				task.wait(anim == 'Minimal' and 0.01 or 0.3)
				animation:Stop()
				animation:Destroy()
			end
		end
	end)
	return pos, path, target, true
end

	for _, v in Enum.NormalId:GetEnumItems() do
		table.insert(sides, Vector3.FromNormalId(v) * 3)
	end

		local function updateKits(storeKit)
		local primary = string.split(storeKit or '', ',')[1]
		store.equippedKit = (primary ~= 'none' and primary) or ''
		local kits = {}
		local attr = lplr:GetAttribute('PlayingAsKits')
		for _, v in string.split(store.equippedKit .. ',' .. (type(attr) == 'string' and attr or ''), ',') do
			if v ~= '' and v ~= 'none' and not table.find(kits, v) then
				table.insert(kits, v)
			end
		end
		store.equippedKits = kits
	end

	local function updateStore(new, old)
		if new.Bedwars ~= old.Bedwars then
			updateKits(new.Bedwars.kit)
		end

		if new.Game ~= old.Game then
			store.matchState = new.Game.matchState
			store.queueType = new.Game.queueType or 'bedwars_test'
		end

		if new.Inventory ~= old.Inventory then
			local newinv = (new.Inventory and new.Inventory.observedInventory or {inventory = {}})
			local oldinv = (old.Inventory and old.Inventory.observedInventory or {inventory = {}})
			store.inventory = newinv

			if newinv ~= oldinv then
				fireInventoryChanged()
			end

			if newinv.inventory.items ~= oldinv.inventory.items then
				vapeEvents.InventoryAmountChanged:Fire()
				local now = tick()
				if not store.lastToolUpdate or now - store.lastToolUpdate > 0.5 then
					store.lastToolUpdate = now
					store.tools.sword = getSword()
					for _, v in {'stone', 'wood', 'wool'} do
						store.tools[v] = getTool(v)
					end
				end
			end

			if newinv.inventory.hand ~= oldinv.inventory.hand then
				local currentHand, toolType = new.Inventory.observedInventory.inventory.hand, ''
				if currentHand then
					local handData = itemMeta(currentHand.itemType)
					toolType = handData.sword and 'sword' or handData.block and 'block' or currentHand.itemType:find('bow') and 'bow'
				end

				store.hand = {
					tool = currentHand and currentHand.tool,
					amount = currentHand and currentHand.amount or 0,
					toolType = toolType
				}
			end
		end
	end

		vape:Clean(lplr:GetAttributeChangedSignal('PlayingAsKits'):Connect(function()
		local ok, state = pcall(function() return bedwars.Store:getState() end)
		if ok and state and state.Bedwars then updateKits(state.Bedwars.kit) end
	end))

	local storeChanged = bedwars.Store.changed:connect(updateStore)
	vape:Clean(function() storeChanged:disconnect() end)
	updateStore(bedwars.Store:getState(), {})

	for _, event in {'MatchEndEvent', 'EntityDeathEvent', 'BedwarsBedBreak', 'BalloonPopped', 'AngelProgress', 'GrapplingHookFunctions'} do
		if not vape.Connections then return end
		bedwars.Client:WaitFor(event):andThen(function(connection)
			vape:Clean(connection:Connect(function(...)
				vapeEvents[event]:Fire(...)
			end))
		end)
	end

	local _dmgEventData = {entityInstance=nil,damage=nil,damageType=nil,fromPosition=nil,fromEntity=nil,knockbackMultiplier=nil,knockbackId=nil,disableDamageHighlight=nil}
if vape then
    vape:Clean(bedwars.ZapNetworking.EntityDamageEventZap.On(function(...)
		print("HI!!!!!!!")
        _dmgEventData.entityInstance = ...
        _dmgEventData.damage = select(2, ...)
        _dmgEventData.damageType = select(3, ...)
        _dmgEventData.fromPosition = select(4, ...)
        _dmgEventData.fromEntity = select(5, ...)
        _dmgEventData.knockbackMultiplier = select(6, ...)
        _dmgEventData.knockbackId = select(7, ...)
        _dmgEventData.disableDamageHighlight = select(13, ...)
        vapeEvents.EntityDamageEvent:Fire(_dmgEventData)
    end))
end

		vape:Clean(playersService.PlayerRemoving:Connect(function(plr)
		store.inventories[plr] = nil
	end))

	-- [patch] CATVAPE parity: sword speed cache + own projectile tracking
	if bedwars.ClientSyncEvents and bedwars.ClientSyncEvents.SwordSwing then
		local ok, conn = pcall(function()
			return bedwars.ClientSyncEvents.SwordSwing:connect(function(event)
				if store.swordSpeeds and event and event.swordType and type(event.attackSpeed) == 'number' then
					store.swordSpeeds[event.swordType] = event.attackSpeed
				end
			end)
		end)
		if ok and conn then
			vape:Clean(function() pcall(function() conn:Destroy() end) end)
		end
	end

	vape:Clean(workspace.ChildAdded:Connect(function(projectile)
		task.defer(function()
			if projectile and projectile.Parent and projectile:GetAttribute('ProjectileShooter') == lplr.UserId then
				table.insert(store.selfProjectiles, projectile)
				projectile.Destroying:Once(function()
					local index = table.find(store.selfProjectiles, projectile)
					if index then table.remove(store.selfProjectiles, index) end
				end)
			end
		end)
	end))

	local _blockEventData = {blockRef = {blockPosition = nil}, player = nil}
	for _, event in {'PlaceBlockEvent', 'BreakBlockEvent'} do
		vape:Clean(bedwars.ZapNetworking[event..'Zap'].On(function(...)
			_blockEventData.blockRef.blockPosition = ...
			_blockEventData.player = select(5, ...)
			vapeEvents[event]:Fire(_blockEventData)
		end))
	end

	store.blocks = collection('block', vape)
	store.shop = collection({'BedwarsItemShop', 'TeamUpgradeShopkeeper'}, vape, function(tab, obj)
		table.insert(tab, {
			Id = obj.Name,
			RootPart = obj,
			Shop = obj:HasTag('BedwarsItemShop'),
			Upgrades = obj:HasTag('TeamUpgradeShopkeeper')
		})
	end)
	store.enchant = collection({'enchant-table', 'broken-enchant-table'}, vape, nil, function(tab, obj, tag)
		if obj:HasTag('enchant-table') and tag == 'broken-enchant-table' then return end
		obj = table.find(tab, obj)
		if obj then
			table.remove(tab, obj)
		end
	end)

	local kills = sessioninfo:AddItem('Kills')
	local beds = sessioninfo:AddItem('Beds')
	local wins = sessioninfo:AddItem('Wins')
	local games = sessioninfo:AddItem('Games')

	local mapname = 'Unknown'
	sessioninfo:AddItem('Map', 0, function()
		return mapname
	end, false)

	task.delay(1, function()
		games:Increment()
	end)

	task.spawn(function()
		pcall(function()
			repeat task.wait() until store.matchState ~= 0 or vape.Loaded == nil
			if vape.Loaded == nil then return end
			mapname = workspace:WaitForChild('Map', 5):WaitForChild('Worlds', 5):GetChildren()[1].Name
			mapname = string.gsub(string.split(mapname, '_')[2] or mapname, '-', '') or 'Blank'
		end)
	end)

	vape:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(bedTable)
		if bedTable.player and bedTable.player.UserId == lplr.UserId then
			beds:Increment()
		end
	end))

	vape:Clean(vapeEvents.MatchEndEvent.Event:Connect(function(winTable)
		if (bedwars.Store:getState().Game.myTeam or {}).id == winTable.winningTeamId or lplr.Neutral then
			wins:Increment()
		end
	end))

	vape:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
		local killer = playersService:GetPlayerFromCharacter(deathTable.fromEntity)
		local killed = playersService:GetPlayerFromCharacter(deathTable.entityInstance)
		if not killed or not killer then return end

		if killed ~= lplr and killer == lplr then
			kills:Increment()
		end
	end))

	pcall(function()
		bedwars.Shop = require(replicatedStorage.TS.games.bedwars.shop['bedwars-shop']).BedwarsShop
		bedwars.ShopItems = bedwars.Shop.ShopItems
		bedwars.Shop.getShopItem('iron_sword', lplr)
		store.shopLoaded = true
	end)

	vape:Clean(function()
		Client.Get = OldGet
		if bedwars.BlockController and OldBreak then bedwars.BlockController.isBlockBreakable = OldBreak end
		if store.blockPlacer then pcall(function() store.blockPlacer:disable() end) end
		for _, v in vapeEvents do
			v:Destroy()
		end
		for _, v in cache do
			table.clear(v[3])
			table.clear(v)
		end
		table.clear(store.blockPlacer)
		table.clear(vapeEvents)
		table.clear(bedwars)
		table.clear(store)
		table.clear(cache)
		table.clear(sides)
		table.clear(remotes)
		storeChanged:disconnect()
		storeChanged = nil

		if entitylib.Connections then
			for _, conn in ipairs(entitylib.Connections) do
				if conn and type(conn) == "userdata" and conn.Connected then
					conn:Disconnect()
				end
			end
			table.clear(entitylib.Connections)
		end

		if entitylib.PlayerConnections then
			for _, plrConns in pairs(entitylib.PlayerConnections) do
				if type(plrConns) == "table" then
					for _, conn in ipairs(plrConns) do
						if conn and type(conn) == "userdata" and conn.Connected then
							conn:Disconnect()
						end
					end
				end
			end
			table.clear(entitylib.PlayerConnections)
		end

		if entitylib.EntityThreads then
			for char, thread in pairs(entitylib.EntityThreads) do
				if thread and task.cancel then
					task.cancel(thread)
				end
			end
			table.clear(entitylib.EntityThreads)
		end

		if entitylib.List then
			for _, ent in ipairs(entitylib.List) do
				if ent.Connections then
					for _, conn in ipairs(ent.Connections) do
						if conn and type(conn) == "userdata" and conn.Connected then
							conn:Disconnect()
						end
					end
					table.clear(ent.Connections)
				end
			end
			table.clear(entitylib.List)
		end
		if entitylib.stop then
			entitylib.stop()
		end
		for playerId, data in pairs(lagConnections) do
			if data and data.connection then
				pcall(function() data.connection:Disconnect() end)
			end
		end
		table.clear(lagConnections)
	end)
end)

-- [patch] CATVAPE parity: latency sampling into store.ping
task.spawn(function()
	local stats = game:GetService('Stats')
	repeat
		local ok, ping = pcall(function()
			return stats.Network.ServerStatsItem['Data Ping']:GetValue()
		end)
		local latency
		if ok and type(ping) == 'number' and ping > 0 then
			latency = ping / 1000
		else
			local ok2, p2 = pcall(function() return lplr:GetNetworkPing() end)
			latency = (ok2 and type(p2) == 'number') and (p2 * 2) or 0
		end
		store.ping.incoming = latency
		store.ping.total = latency
		task.wait(1)
	until vape.Loaded == nil
end)

-- hiyokovape function

local function LocalGenCFrame(teamId)
	
	local id = teamId or lplr:GetAttribute("Team")
	if not id then return nil end
	
	local valueName = string.format("cframe-%d_generator", id)
	local cframeValue = workspace:FindFirstChild(valueName)
	
	if cframeValue and cframeValue:IsA("CFrameValue") then
		return cframeValue.Value
	end
	
	return nil
end

for _, v in {'AntiRagdoll', 'TriggerBot', 'SilentAim', 'AutoRejoin', 'Rejoin', 'Disabler', 'Timer', 'ServerHop', 'MouseTP', 'MurderMystery', 'NameTags'} do
	vape:Remove(v)
end


print("25PAN clan")

run(function()
    local AimAssist
    local Mode
    local Targets
    local Sort
    local AimPart
    local AimSpeed
    local Shake
    local Distance
    local AngleSlider
    local StrafeIncrease
    local BlockBreak
    local KillauraTarget
    local PriorityKillauraTarget
    local ClickAim
    local Mouse
    local Limit
    
    -- 追加されたオプションの変数
    local OnlyEnableFirstPerson
    local AlwaysAimAssist
    local GuiCheck -- ★ 新規追加

    local RandomCCRadius
    local RandomCCSpeed
    local RandomCCHitChance

    local function ease(t)
        return t < 0.5 and 4 * t * t * t or 1 - math.pow(-2 * t + 2, 3) / 2
    end

    local cache = {}
    local function getMousePosition()
        if inputService.TouchEnabled then
            return gameCamera.ViewportSize / 2
        end
        return inputService.GetMouseLocation(inputService)
    end
    
    -- 1人称視点かどうかを判定する関数
    local function isFirstPerson()
        return (gameCamera.Focus.p - gameCamera.CFrame.p).Magnitude < 0.6
    end

    -- ★ GUIチェック用フラグ（PostSimulation内で毎フレーム更新）
    local isGuiOpen = false

    local function getAim(ent)
        if AimPart.Value == 'Closest' then
            if not cache[ent.Character] then
                cache[ent.Character] = ent.Character:GetChildren()
            end
            local localPosition, magnitude, part = getMousePosition(), 9e9, nil
            for _, v in cache[ent.Character] do
                if v and v:IsA('BasePart') then
                    local position, vis = gameCamera.WorldToViewportPoint(gameCamera, v.Position)

                    if vis then
                        local mag = (localPosition - Vector2.new(position.x, position.y)).Magnitude

                        if mag < magnitude then
                            magnitude = mag
                            part = v
                        end
                    end
                end
            end
            if part then
                return part.Position
            end
        end
        return ent.RootPart.Position
    end

    local started, lasttarget = 0, nil
    local randomOffset = Vector3.new(0, 0, 0)
    local lastOffsetUpdate = 0
    local hitTimer = 0
    
    local aimfuncs = {
        Simple = function(localcframe, ent, fps)
            local rng = Random.new()
            return localcframe:Lerp(CFrame.lookAt(localcframe.p, getAim(ent) + Vector3.new(
                (rng:NextNumber() - 0.5) * Shake.Value * fps,
                (rng:NextNumber() - 0.5) * Shake.Value * fps,
                (rng:NextNumber() - 0.5) * Shake.Value * fps
            )), (AimSpeed.Value + (StrafeIncrease.Enabled and (inputService:IsKeyDown(Enum.KeyCode.A) or inputService:IsKeyDown(Enum.KeyCode.D)) and 10 or 0)) * fps) 
        end,
        Adaptive = function(localcframe, ent, fps)
            local prog, rng = ease(math.min(tick() - started, 1)), Random.new()
            local speed = (AimSpeed.Value * 0.1 * prog) + (1 - prog) + (StrafeIncrease.Enabled and (inputService:IsKeyDown(Enum.KeyCode.A) or inputService:IsKeyDown(Enum.KeyCode.D)) and 10 or 5)
            return localcframe:Lerp(CFrame.lookAt(localcframe.p, getAim(ent) + Vector3.new(
                (rng:NextNumber() - 0.5) * Shake.Value * fps,
                (rng:NextNumber() - 0.5) * Shake.Value * fps,
                (rng:NextNumber() - 0.5) * Shake.Value * fps
            )), speed * fps) 
        end,
        RandomCC = function(localcframe, ent, fps)
            local rng = Random.new()
            local currentTime = tick()
            
            if currentTime - lastOffsetUpdate > (0.3 + rng:NextNumber() * 0.5) then
                local radius = RandomCCRadius.Value / 10
                randomOffset = Vector3.new(
                    (rng:NextNumber() - 0.5) * radius * 2,
                    (rng:NextNumber() - 0.5) * radius * 2,
                    (rng:NextNumber() - 0.5) * radius * 2
                )
                lastOffsetUpdate = currentTime
                hitTimer = currentTime + (2 + rng:NextNumber() * 3) 
            end
            
            local targetPos = getAim(ent)
            local finalOffset = randomOffset
            
            if currentTime >= hitTimer and rng:NextNumber() * 100 < RandomCCHitChance.Value then
                finalOffset = Vector3.new(
                    (rng:NextNumber() - 0.5) * 0.1,
                    (rng:NextNumber() - 0.5) * 0.1,
                    (rng:NextNumber() - 0.5) * 0.1
                )
                hitTimer = currentTime + (1.5 + rng:NextNumber() * 2.5)
            end
            
            local speed = (RandomCCSpeed.Value * 0.1) + (StrafeIncrease.Enabled and (inputService:IsKeyDown(Enum.KeyCode.A) or inputService:IsKeyDown(Enum.KeyCode.D)) and 0.5 or 0)
            
            return localcframe:Lerp(CFrame.lookAt(localcframe.p, targetPos + finalOffset + Vector3.new(
                (rng:NextNumber() - 0.5) * Shake.Value * fps * 0.5,
                (rng:NextNumber() - 0.5) * Shake.Value * fps * 0.5,
                (rng:NextNumber() - 0.5) * Shake.Value * fps * 0.5
            )), speed * fps)
        end
    }

    local function GetTarget()
        if lasttarget then
            local localPosition = entitylib.character.RootPart.Position
            if not lasttarget or not lasttarget.RootPart or not lasttarget.Humanoid or not lasttarget.Humanoid.Health or lasttarget.Humanoid.Health <= 0 then
                return false
            end
            if (localPosition - lasttarget.RootPart.Position).Magnitude > Distance.Value then
                return false
            end
            if Targets.Walls.Enabled and entitylib.Wallcheck(localPosition, lasttarget.RootPart.Position, Targets.Walls.Enabled) then
                return false
            end
            return lasttarget
        end

        return false
    end

    local function getAttackData()
        if not entitylib.isAlive then return false end
        -- ★ GuiCheckの判定（UILayerとgameProcessedEventのフラグを確認）
        if GuiCheck.Enabled and isGuiOpen then return false end
        if Mouse.Enabled and not inputService:IsMouseButtonPressed(0) and (tick() - bedwars.SwordController.lastSwing) > 0.15 then return false end
        if ClickAim.Enabled and (tick() - bedwars.SwordController.lastSwing) > 0.3 then return false end
        if BlockBreak.Enabled and (tick() - store.lastHit) < 0.3 then return false end
        if Limit.Enabled and store.hand.toolType ~= 'sword' then return false end

        if PriorityKillauraTarget.Enabled and store.KillauraTarget then
            local ent = store.KillauraTarget
            if ent and ent.RootPart and ent.Humanoid and ent.Humanoid.Health > 0 then
                started = tick()
                lasttarget = ent
                return ent
            end
        end

        if (tick() - started) > 1 or not lasttarget or not lasttarget.Parent or not lasttarget.Humanoid or lasttarget.Humanoid.Health <= 0 then
            local ent = GetTarget() or KillauraTarget.Enabled and store.KillauraTarget or entitylib.EntityPosition({
                Range = Distance.Value,
                Part = 'RootPart',
                Wallcheck = Targets.Walls.Enabled,
                Players = Targets.Players.Enabled,
                NPCs = Targets.NPCs.Enabled,
                Sort = sortmethods[Sort.Value]
            })
            if ent then
                started = tick()
            end
            lasttarget = ent
        end
        return lasttarget
    end
    
    AimAssist = vape.Categories.Combat:CreateModule({
        Name = 'AimAssist',
        Function = function(callback)
            if callback then
                -- ★ gameProcessedEvent を捕捉するためのUserInputServiceのイベント接続
                local inputBeganConnection
                inputBeganConnection = inputService.InputBegan:Connect(function(input, gameProcessed)
                    if GuiCheck.Enabled then
                        isGuiOpen = gameProcessed
                    else
                        isGuiOpen = false
                    end
                end)

                AimAssist:Clean(runService.PostSimulation:Connect(function(dt)
                    -- ★ 毎フレーム、インベントリやショップUIが開いているかをチェック
                    if GuiCheck.Enabled then
                        if bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) or isGuiOpen then
                            return
                        end
                    end

                    local isFirst = isFirstPerson()
                    
                    -- OnlyEnableFirstPersonチェック
                    if OnlyEnableFirstPerson.Enabled and not isFirst then 
                        return 
                    end

                    local ent = getAttackData()
                    local rng = Random.new()

                    if ent then
                        -- ターゲットが存在する場合のエイム処理
                        local delta = (ent.RootPart.Position - entitylib.character.RootPart.Position)
                        local localfacing = entitylib.character.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
                        local angle = math.acos(localfacing:Dot((delta * Vector3.new(1, 0, 1)).Unit))
                        if angle >= (math.rad(AngleSlider.Value) / 2) then return end
                        targetinfo.Targets[ent] = tick() + 1
                        
                        if isFirst then
                            -- 1人称時は従来のCamera CFrame書き換え
                            gameCamera.CFrame = aimfuncs[Mode.Value](gameCamera.CFrame, ent, dt)
                        else
                            -- 3人称時はmousemoverelを使用
                            local targetPos = getAim(ent)
                            local screenPos, vis = gameCamera:WorldToViewportPoint(targetPos)
                            if vis then
                                local mousePos = getMousePosition()
                                local moveX = (screenPos.X - mousePos.X) * (AimSpeed.Value / 20)
                                local moveY = (screenPos.Y - mousePos.Y) * (AimSpeed.Value / 20)
                                
                                -- Shake値の適用
                                if Shake.Value > 0 then
                                    moveX = moveX + (rng:NextNumber() - 0.5) * Shake.Value
                                    moveY = moveY + (rng:NextNumber() - 0.5) * Shake.Value
                                end
                                
                                if typeof(mousemoverel) == "function" then
                                    mousemoverel(moveX, moveY)
                                end
                            end
                        end
                    elseif AlwaysAimAssist.Enabled and Shake.Value > 0 then
                        -- ターゲットがおらず、AlwaysAimAssistがオンの場合のカメラ微揺れ処理
                        local shakeX = (rng:NextNumber() - 0.5) * Shake.Value * dt * 10
                        local shakeY = (rng:NextNumber() - 0.5) * Shake.Value * dt * 10
                        
                        if isFirst then
                            gameCamera.CFrame = gameCamera.CFrame * CFrame.Angles(math.rad(shakeY), math.rad(shakeX), 0)
                        else
                            if typeof(mousemoverel) == "function" then
                                mousemoverel(shakeX * 5, shakeY * 5)
                            end
                        end
                    end
                end))

                -- クリーンアップ時にイベント接続を解除
                AimAssist:Clean(function()
                    if inputBeganConnection then inputBeganConnection:Disconnect() end
                    isGuiOpen = false
                end)
            end
        end,
        Tooltip = 'Smoothly aims to closest valid target with sword'
    })
    local modes = {}
    for i in aimfuncs do
        table.insert(modes, i)
    end
    Mode = AimAssist:CreateDropdown({
        Name = 'Mode',
        List = modes,
        Tooltip = 'Simple - Smooth aiming\nAdaptive - Advanced tracking\nRandomCC - Random aim around target (anti-detection)',
        Default = modes[1]
    })
    Targets = AimAssist:CreateTargets({
        Players = true,
        Walls = true
    })
    local methods = {'Damage', 'Distance'}
    for i in sortmethods do
        if not table.find(methods, i) then
            table.insert(methods, i)
        end
    end
    ClickAim = AimAssist:CreateToggle({
        Name = 'Click aim',
        Default = true
    })
    Mouse = AimAssist:CreateToggle({Name = 'Require mouse down'})
    StrafeIncrease = AimAssist:CreateToggle({Name = 'Strafe increase'})
    BlockBreak = AimAssist:CreateToggle({Name = 'Check block break'})
    KillauraTarget = AimAssist:CreateToggle({Name = 'Use killaura target'})
    PriorityKillauraTarget = AimAssist:CreateToggle({
        Name = 'Priority killaura target',
        Tooltip = 'Always aims at killaura target when available, ignoring all other targets'
    })
    
    -- 新しいトグルボタンの追加
    OnlyEnableFirstPerson = AimAssist:CreateToggle({
        Name = 'Only enable first person',
        Tooltip = 'Only activates AimAssist when in first person view',
        Default = false
    })
    AlwaysAimAssist = AimAssist:CreateToggle({
        Name = 'Always AimAssist',
        Tooltip = 'Simulates a constant idle hand shake even without targets',
        Default = false
    })
    -- ★ GuiCheckトグルのGUI要素を追加
    GuiCheck = AimAssist:CreateToggle({
        Name = 'GuiCheck',
        Tooltip = 'Disables AimAssist when Bedwars main UI or chat/menus are open',
        Default = false
    })

    AimSpeed = AimAssist:CreateSlider({
        Name = 'Aim speed',
        Min = 1,
        Max = 20,
        Default = 6
    })
    Distance = AimAssist:CreateSlider({
        Name = 'Distance',
        Min = 1,
        Max = 30,
        Default = 30,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })
    Shake = AimAssist:CreateSlider({
        Name = 'Shake',
        Min = 0,
        Max = 100,
        Default = 0,
        Tooltip = 'Adds random jitter to simulate human aim'
    })
    AngleSlider = AimAssist:CreateSlider({
        Name = 'Max angle',
        Min = 1,
        Max = 360,
        Default = 70
    })
   
    RandomCCRadius = AimAssist:CreateSlider({
        Name = 'RandomCC radius',
        Min = 1,
        Max = 50,
        Default = 15,
        Tooltip = 'How far to aim around the target (RandomCC mode only)'
    })
    RandomCCSpeed = AimAssist:CreateSlider({
        Name = 'RandomCC speed',
        Min = 1,
        Max = 30,
        Default = 8,
        Tooltip = 'Aim speed for RandomCC mode'
    })
    RandomCCHitChance = AimAssist:CreateSlider({
        Name = 'RandomCC hit %',
        Min = 5,
        Max = 95,
        Default = 35,
        Suffix = '%',
        Tooltip = 'Chance to actually aim at target (lower = more legit)'
    })
    Limit = AimAssist:CreateToggle({
        Name = 'Limit to items',
        Tooltip = 'Only attacks when sword is held'
    })
    Sort = AimAssist:CreateDropdown({
        Name = 'Target mode',
        List = methods,
        Default = 'Angle'
    })
    AimPart = AimAssist:CreateDropdown({
        Name = 'Target area',
        List = {'Center', 'Closest'},
        Default = 'Center'
    })
end)
	
	
run(function()
	local AutoClicker
	local CPS
	local BlockCPS = {}
	local Thread
	
	local function AutoClick()
		if Thread then
			task.cancel(Thread)
		end
	
		Thread = task.delay(1 / 7, function()
			repeat
				if not bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then
					local blockPlacer = bedwars.BlockPlacementController.blockPlacer
					if store.hand.toolType == 'block' and blockPlacer then
						if (workspace:GetServerTimeNow() - bedwars.BlockCpsController.lastPlaceTimestamp) >= ((1 / 12) * 0.5) then
							local mouseinfo = blockPlacer.clientManager:getBlockSelector():getMouseInfo(0)
							if mouseinfo and mouseinfo.placementPosition == mouseinfo.placementPosition then
								task.spawn(blockPlacer.placeBlock, blockPlacer, mouseinfo.placementPosition)
							end
						end
					elseif store.hand.toolType == 'sword' then
						bedwars.SwordController:swingSwordAtMouse()
					end
				end
	
				task.wait(1 / (store.hand.toolType == 'block' and BlockCPS or CPS).GetRandomValue())
			until not AutoClicker.Enabled
		end)
	end
	
	AutoClicker = vape.Categories.Combat:CreateModule({
		Name = 'AutoClicker',
		Function = function(callback)
			if callback then
				AutoClicker:Clean(inputService.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						AutoClick()
					end
				end))
	
				AutoClicker:Clean(inputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 and Thread then
						task.cancel(Thread)
						Thread = nil
					end
				end))
	
				if inputService.TouchEnabled then
					pcall(function()
						AutoClicker:Clean(lplr.PlayerGui.MobileUI['2'].MouseButton1Down:Connect(AutoClick))
						AutoClicker:Clean(lplr.PlayerGui.MobileUI['2'].MouseButton1Up:Connect(function()
							if Thread then
								task.cancel(Thread)
								Thread = nil
							end
						end))
					end)
				end
			else
				if Thread then
					task.cancel(Thread)
					Thread = nil
				end
			end
		end,
		Tooltip = 'Hold attack button to automatically click'
	})
	CPS = AutoClicker:CreateTwoSlider({
		Name = 'CPS',
		Min = 1,
		Max = 9,
		DefaultMin = 7,
		DefaultMax = 7
	})
	AutoClicker:CreateToggle({
		Name = 'Place Blocks',
		Default = true,
		Function = function(callback)
			if BlockCPS.Object then
				BlockCPS.Object.Visible = callback
			end
		end
	})
	BlockCPS = AutoClicker:CreateTwoSlider({
		Name = 'Block CPS',
		Min = 1,
		Max = 12,
		DefaultMin = 12,
		DefaultMax = 12,
		Darker = true
	})
end)
	
run(function()
	local Reach
	local SwordReach, SwordRange
	local BlockReach, BlockRange
	local BreakReach, BreakRange
	local AirHits
	local RandomGenerator, OldSend, OldGetMouseInfo = Random.new()
	local SwingConnection
	
	-- CATVAPE Logic Ported & canDebug Ignored
	Reach = vape.Categories.Combat:CreateModule({
		Name = "Reach",
		Function = function(callback)
			if callback then
				-- 1. Sword Reach Setup
				if SwordReach.Enabled then
					bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = SwordRange.Value + 2
				end

				-- 2. Block/Break Reach Setup (Always Active Hook)
				OldGetMouseInfo = bedwars.BlockSelector.getMouseInfo
				bedwars.BlockSelector.getMouseInfo = function(self, mode, args)
					args = args or {}
					if mode == 0 then -- Placement
						if BlockReach.Enabled then
							args.range = BlockRange.Value
						end
					elseif mode == 1 then -- Breaking
						if BreakReach.Enabled then
							args.range = BreakRange.Value
						end
					end
					return OldGetMouseInfo(self, mode, args)
				end

				-- 3. Extended Sword Hit Logic (Packet Manipulation)
				OldSend = bedwars.SwordController.sendServerRequest
				bedwars.SwordController.sendServerRequest = function(self, ent, ...)
					local char = ent and ent:getInstance()
					local hum = char and char:FindFirstChildWhichIsA("Humanoid")
					
					-- Check if target is out of normal reach but within extended reach
					if char and char.PrimaryPart and entitylib.isAlive then
						local dist = (char.PrimaryPart.Position - entitylib.character.RootPart.Position).Magnitude
						local currentReach = SwordReach.Enabled and (SwordRange.Value + 2) or 14.4
						
						-- If distance > vanilla reach (approx 8-10) AND (Target is in air OR AirHit chance passes)
						local isAir = (hum and hum.FloorMaterial == Enum.Material.Air) or math.abs(char.PrimaryPart.AssemblyLinearVelocity.Y) > 0.01
						local shouldExtend = dist > 10 and dist <= currentReach
						
						if shouldExtend and (not isAir or RandomGenerator:NextNumber(0, 100) <= AirHits:GetRandomValue()) then
							-- We let the original function handle it, but we might need to spoof validation if strict
							-- For this port, we rely on the CombatConstant change + ClientSide validation bypass
						end
					end
					return OldSend(self, ent, ...)
				end

				-- 4. Input Listener for Extended Swings (Visual/Packet sync)
				SwingConnection = UserInputService.InputBegan:Connect(function(input, processed)
					if processed then return end
					if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
					
					if not entitylib.isAlive or not SwordReach.Enabled then return end
					
					local sword = store.tools.sword
					if not sword then return end
					
					-- Simple cooldown check based on sword speed
					local speed = store.swordSpeeds and store.swordSpeeds[sword.itemType] or 0.3
					if (tick() - bedwars.SwordController.lastAttack) < speed then return end

					local localPos = entitylib.character.RootPart.Position
					local target = entitylib.EntityPosition({
						Origin = localPos,
						Range = SwordRange.Value + 2,
						Part = "RootPart",
						Players = true,
						NPCs = true,
						Wallcheck = true
					})

					if target then
						local delta = target.RootPart.Position - localPos
						local reach = SwordRange.Value + 2
						
						-- Only extend if actually needed (beyond normal server check)
						if delta.Magnitude > 10 and delta.Magnitude <= reach then
							local isAir = (target.Humanoid and target.Humanoid.FloorMaterial == Enum.Material.Air) or math.abs(target.RootPart.AssemblyLinearVelocity.Y) > 0.01
							if not isAir or RandomGenerator:NextNumber(0, 100) <= AirHits:GetRandomValue() then
								local dir = CFrame.lookAt(localPos, target.RootPart.Position).LookVector
								bedwars.SwordController.lastAttack = workspace:GetServerTimeNow()
								
								-- Send extended attack packet manually
								bedwars.Client:Get(remotes.AttackEntity):SendToServer({
									weapon = sword.tool,
									chargedAttack = {chargeRatio = 0},
									entityInstance = target.Character,
									validate = {
										raycast = {
											cameraPosition = {value = gameCamera.CFrame.Position},
											cursorDirection = {value = dir}
										},
										targetPosition = {value = target.Character:GetPivot().Position},
										selfPosition = {value = localPos + dir * math.max(delta.Magnitude - (reach - 0.001), 0)}
									}
								})
							end
						end
					end
				end)

			else
				-- Cleanup / Restore
				bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = 14.4
				
				if OldGetMouseInfo then
					bedwars.BlockSelector.getMouseInfo = OldGetMouseInfo
					OldGetMouseInfo = nil
				end
				
				if OldSend then
					bedwars.SwordController.sendServerRequest = OldSend
					OldSend = nil
				end

				if SwingConnection then
					SwingConnection:Disconnect()
					SwingConnection = nil
				end
			end
		end,
		Tooltip = "Extends reach for attacking, mining, and placing blocks"
	})

	-- UI Options
	SwordReach = Reach:CreateToggle({
		Name = "Sword Reach",
		Default = true,
		Function = function(v)
			if SwordRange then SwordRange.Object.Visible = v end
			if AirHits then AirHits.Object.Visible = v end
			if Reach.Enabled then
				bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = v and (SwordRange.Value + 2) or 14.4
			end
		end
	})

	SwordRange = Reach:CreateSlider({
		Name = "Sword Range",
		Min = 1,
		Max = 18,
		Default = 18,
		Decimal = 5,
		Darker = true,
		Suffix = function(val) return val == 1 and "stud" or "studs" end,
		Function = function(val)
			if Reach.Enabled and SwordReach.Enabled then
				bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE = val + 2
			end
		end
	})

	AirHits = Reach:CreateTwoSlider({
		Name = "Air hit chance",
		Min = 0,
		Max = 100,
		DefaultMin = 100,
		DefaultMax = 100,
		Darker = true,
		Tooltip = "Chance for a hit past normal reach to land while the target is off the ground"
	})

	BlockReach = Reach:CreateToggle({
		Name = "Placement Reach",
		Function = function(v)
			if BlockRange then BlockRange.Object.Visible = v end
		end
	})

	BlockRange = Reach:CreateSlider({
		Name = "Placement Range",
		Min = 1,
		Max = 60,
		Default = 24, -- Bedwars default is often higher for placement
		Darker = true,
		Visible = false,
		Suffix = function(val) return val == 1 and "stud" or "studs" end
	})

	BreakReach = Reach:CreateToggle({
		Name = "Break Reach",
		Function = function(v)
			if BreakRange then BreakRange.Object.Visible = v end
		end
	})

	BreakRange = Reach:CreateSlider({
		Name = "Break Range",
		Min = 1,
		Max = 30,
		Default = 18,
		Decimal = 5,
		Darker = true,
		Visible = false,
		Suffix = function(val) return val == 1 and "stud" or "studs" end
	})

	Reach:CreateButton({
		Name = "Reset to default reach",
		Function = function()
			BreakRange:SetValue(18)
			BlockRange:SetValue(24)
			SwordRange:SetValue(8) -- Vanilla is roughly 8-10 studs depending on weapon
		end,
		Tooltip = "Resets every range back to default"
	})
end)
	
run(function()
	local Sprint
	local old
	
	Sprint = vape.Categories.Combat:CreateModule({
		Name = 'Sprint',
		Function = function(callback)
			if callback then
				if inputService.TouchEnabled then 
					pcall(function() 
						lplr.PlayerGui.MobileUI['4'].Visible = false 
					end) 
				end
				old = bedwars.SprintController.stopSprinting
				bedwars.SprintController.stopSprinting = function(...)
					local call = old(...)
					bedwars.SprintController:startSprinting()
					return call
				end
				Sprint:Clean(entitylib.Events.LocalAdded:Connect(function() 
					task.delay(0.1, function() 
						bedwars.SprintController:stopSprinting() 
					end) 
				end))
				bedwars.SprintController:stopSprinting()
			else
				if inputService.TouchEnabled then 
					pcall(function() 
						lplr.PlayerGui.MobileUI['4'].Visible = true 
					end) 
				end
				bedwars.SprintController.stopSprinting = old
				bedwars.SprintController:stopSprinting()
			end
		end,
		Tooltip = 'Sets your sprinting to true.'
	})
end)
run(function()
	local TriggerBot
	local CPS
	local rayParams = RaycastParams.new()
	local BowCheck
	TriggerBot = vape.Categories.Combat:CreateModule({
		Name = 'TriggerBot',
		Function = function(callback)
			if callback then
				repeat
					local doAttack
					if not bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then
						if entitylib.isAlive and store.hand.toolType == 'sword' and bedwars.DaoController.chargingMaid == nil then
							local attackRange = (itemMeta(store.hand.tool.Name).sword or {}).attackRange
							rayParams.FilterDescendantsInstances = {lplr.Character}
	
							local unit = lplr:GetMouse().UnitRay
							local localPos = entitylib.character.RootPart.Position
							local rayRange = (attackRange or 14.4)
							local ray = bedwars.QueryUtil:raycast(unit.Origin, unit.Direction * 200, rayParams)
							if ray and (localPos - ray.Instance.Position).Magnitude <= rayRange then
								local limit = (attackRange)
								for _, ent in entitylib.List do
									doAttack = ent.Targetable and ray.Instance:IsDescendantOf(ent.Character) and (localPos - ent.RootPart.Position).Magnitude <= rayRange
									if doAttack then
										break
									end
								end
							end
	
							doAttack = doAttack or bedwars.SwordController:getTargetInRegion(attackRange or 3.8 * 3, 0)
							if doAttack then
								bedwars.SwordController:swingSwordAtMouse()
							end
						end
						if BowCheck.Enabled then
							if store.hand.toolType == 'bow'  then
								local attackRange = 23
								rayParams.FilterDescendantsInstances = {lplr.Character}
		
								local unit = lplr:GetMouse().UnitRay
								local localPos = entitylib.character.RootPart.Position
								local rayRange = (attackRange)
								local ray = bedwars.QueryUtil:raycast(unit.Origin, unit.Direction * 200, rayParams)
								if ray and (localPos - ray.Instance.Position).Magnitude <= rayRange then
									local limit = (attackRange)
									for _, ent in entitylib.List do
										doAttack = ent.Targetable and ray.Instance:IsDescendantOf(ent.Character) and (localPos - ent.RootPart.Position).Magnitude <= rayRange
										if doAttack then
											break
										end
									end
								end
		
								doAttack = doAttack or bedwars.SwordController:getTargetInRegion(attackRange or 3.8 * 3, 0)
								if doAttack then
									mouse1click()
								end
							end
						end
					end
	
					task.wait(doAttack and 1 / CPS.GetRandomValue() or 0.016)
				until not TriggerBot.Enabled
			end
		end,
		Tooltip = 'Automatically swings when hovering over a entity'
	})
	CPS = TriggerBot:CreateTwoSlider({
		Name = 'CPS',
		Min = 1,
		Max = 9,
		DefaultMin = 7,
		DefaultMax = 7
	})
	BowCheck = TriggerBot:CreateToggle({Name='Bow Check'})
end)
	
run(function()
	local Velocity
	local Horizontal
	local Vertical
	local Chance
	local TargetCheck
	local rand, old = Random.new()
	
	Velocity = vape.Categories.Combat:CreateModule({
		Name = 'Velocity',
		Function = function(callback)
			if callback then
							local release
			release = pushKnockback(function(nextKnock, root, mass, dir, knockback, ...)
				if rand:NextNumber(0, 100) > Chance.Value then
					return nextKnock(root, mass, dir, knockback, ...)
				end
				local check = (not TargetCheck.Enabled) or entitylib.EntityPosition({
					Range = 50,
					Part = 'RootPart',
					Players = true
				})
				if check then
					knockback = knockback or {}
					if Horizontal.Value == 0 and Vertical.Value == 0 then return end
					knockback.horizontal = (knockback.horizontal or 1) * (Horizontal.Value / 100)
					knockback.vertical = (knockback.vertical or 1) * (Vertical.Value / 100)
				end
				return nextKnock(root, mass, dir, knockback, ...)
			end)
			Velocity:Clean(function() if release then release() end end)
		else
			-- released via Clean
		end
		end,
		Tooltip = 'Reduces knockback taken'
	})
	Horizontal = Velocity:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = '%'
	})
	Vertical = Velocity:CreateSlider({
		Name = 'Vertical',
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = '%'
	})
	Chance = Velocity:CreateSlider({
		Name = 'Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	TargetCheck = Velocity:CreateToggle({Name = 'Only when targeting'})
end)
	
local AntiFallDirection
run(function()
	local AntiFall
	local Mode
	local Material
	local Color
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true

	local function getLowGround()
		local mag = math.huge
		for _, pos in bedwars.BlockController:getStore():getAllBlockPositions() do
			pos = pos * 3
			if pos.Y < mag and not getPlacedBlock(pos + Vector3.new(0, 3, 0)) then
				mag = pos.Y
			end
		end
		return mag
	end

	AntiFall = vape.Categories.Blatant:CreateModule({
		Name = 'AntiFall',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AntiFall.Enabled)
				if not AntiFall.Enabled then return end

				local pos, debounce = getLowGround(), tick()
				if pos ~= math.huge then
					AntiFallPart = Instance.new('Part')
					AntiFallPart.Size = Vector3.new(10000, 1, 10000)
					AntiFallPart.Transparency = 1 - Color.Opacity
					AntiFallPart.Material = Enum.Material[Material.Value]
					AntiFallPart.Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
					AntiFallPart.Position = Vector3.new(0, pos - 2, 0)
					AntiFallPart.CanCollide = Mode.Value == 'Collide'
					AntiFallPart.Anchored = true
					AntiFallPart.CanQuery = false
					AntiFallPart.Parent = workspace
					AntiFall:Clean(AntiFallPart)
					AntiFall:Clean(AntiFallPart.Touched:Connect(function(touched)
						if touched.Parent == lplr.Character and entitylib.isAlive and debounce < tick() then
							debounce = tick() + 0.1
							if Mode.Value == 'Normal' then
								local top = getNearGround()
								if top then
									local lastTeleport = lplr:GetAttribute('LastTeleported')
									local connection
									connection = runService.PreSimulation:Connect(function()
										if (vape.Modules.Fly and vape.Modules.Fly.Enabled) or (vape.Modules.InfiniteFly and vape.Modules.InfiniteFly.Enabled) or (vape.Modules.LongJump and vape.Modules.LongJump.Enabled) then
											connection:Disconnect()
											AntiFallDirection = nil
											return
										end

										if entitylib.isAlive and lplr:GetAttribute('LastTeleported') == lastTeleport then
											local delta = ((top - entitylib.character.RootPart.Position) * Vector3.new(1, 0, 1))
											local root = entitylib.character.RootPart
											AntiFallDirection = delta.Unit == delta.Unit and delta.Unit or Vector3.zero
											root.Velocity *= Vector3.new(1, 0, 1)
											rayCheck.FilterDescendantsInstances = {gameCamera, lplr.Character}
											rayCheck.CollisionGroup = root.CollisionGroup

											local ray = workspace:Raycast(root.Position, AntiFallDirection, rayCheck)
											if ray then
												for _ = 1, 10 do
													local dpos = roundPos(ray.Position + ray.Normal * 1.5) + Vector3.new(0, 3, 0)
													if not getPlacedBlock(dpos) then
														top = Vector3.new(top.X, pos.Y, top.Z)
														break
													end
												end
											end

											root.CFrame += Vector3.new(0, top.Y - root.Position.Y, 0)
											if not frictionTable.Speed then
												root.AssemblyLinearVelocity = (AntiFallDirection * getSpeed()) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
											end

											if delta.Magnitude < 1 then
												connection:Disconnect()
												AntiFallDirection = nil
											end
										else
											connection:Disconnect()
											AntiFallDirection = nil
										end
									end)
									AntiFall:Clean(connection)
								end
							elseif Mode.Value == 'Velocity' then
								entitylib.character.RootPart.Velocity = Vector3.new(entitylib.character.RootPart.Velocity.X, 100, entitylib.character.RootPart.Velocity.Z)
							end
						end
					end))
				end
			else
				AntiFallDirection = nil
			end
		end,
		Tooltip = 'Help\'s you with your Parkinson\'s\nPrevents you from falling into the void.'
	})
	Mode = AntiFall:CreateDropdown({
		Name = 'Move Mode',
		List = {'Normal', 'Collide', 'Velocity'},
		Function = function(val)
			if AntiFallPart then
				AntiFallPart.CanCollide = val == 'Collide'
			end
		end,
	Tooltip = 'Normal - Smoothly moves you towards the nearest safe point\nVelocity - Launches you upward after touching\nCollide - Allows you to walk on the part'
	})
	local materials = {'ForceField'}
	for _, v in Enum.Material:GetEnumItems() do
		if v.Name ~= 'ForceField' then
			table.insert(materials, v.Name)
		end
	end
	Material = AntiFall:CreateDropdown({
		Name = 'Material',
		List = materials,
		Function = function(val)
			if AntiFallPart then
				AntiFallPart.Material = Enum.Material[val]
			end
		end
	})
	Color = AntiFall:CreateColorSlider({
		Name = 'Color',
		DefaultOpacity = 0.5,
		Function = function(h, s, v, o)
			if AntiFallPart then
				AntiFallPart.Color = Color3.fromHSV(h, s, v)
				AntiFallPart.Transparency = 1 - o
			end
		end
	})
end)
	
run(function()
	local FastBreak
	local Time
	
	FastBreak = vape.Categories.Blatant:CreateModule({
		Name = 'FastBreak',
		Function = function(callback)
			if callback then
				repeat
					bedwars.BlockBreakController.blockBreaker:setCooldown(Time.Value)
					task.wait(0.1)
				until not FastBreak.Enabled
			else
				bedwars.BlockBreakController.blockBreaker:setCooldown(0.3)
			end
		end,
		Tooltip = 'Decreases block hit cooldown'
	})
	Time = FastBreak:CreateSlider({
		Name = 'Break speed',
		Min = 0,
		Max = 0.3,
		Default = 0.25,
		Decimal = 100,
		Suffix = 'seconds'
	})
end)
	
local Fly
local LongJump
run(function()
    local Value
    local VerticalValue
    local WallCheck
    local PopBalloons
    local TP
    local lastonground = false
    local MobileButtons
    local FlyAnywayProgressBar = {Enabled = false}
    local FlyAnywayProgressBarFrame
    local rayCheck = RaycastParams.new()
    rayCheck.RespectCanCollide = true
    local up, down, old = 0, 0
    local mobileControls = {}
    local groundtime = nil
    local onground = false
    local flyCooldownActive = false
    local lastGroundTouchTime = 0
    local MAX_FLY_TIME = 2
    local tick = tick
    local task_wait = task.wait
    local math_max = math.max
    local math_floor = math.floor
    local string_format = string.format
    local vector3new = Vector3.new
    local vector3zero = Vector3.zero
    local udim2new = UDim2.new
    local cframeLookAlong = CFrame.lookAlong
    local cachedBalloonCount = 0
    local lastBalloonCheck = 0
    local balloonCheckInterval = 0.2 
    local cachedMatchState = 0
    local lastMatchStateCheck = 0
    local lastGroundTime = tick()
    local airTime = 0

    local progressBarHeight = 30
    local progressBarWidthScale = 0.25
    local progressBarYOffset = -200
    local progressBarColor = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
    local progressBarR = math_floor(progressBarColor.R * 255)
    local progressBarG = math_floor(progressBarColor.G * 255)
    local progressBarB = math_floor(progressBarColor.B * 255)
    
    local function createMobileButton(name, position, icon)
        local button = Instance.new("TextButton")
        button.Name = name
        button.Size = udim2new(0, 60, 0, 60)
        button.Position = position
        button.BackgroundTransparency = 0.2
        button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        button.BorderSizePixel = 0
        button.Text = icon
        button.TextScaled = true
        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.Font = Enum.Font.SourceSansBold
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = button
        return button
    end

    local function cleanupMobileControls()
        for _, control in pairs(mobileControls) do
            if control then
                control:Destroy()
            end
        end
        mobileControls = {}
    end

    local progressBarFrameCounter = 0
    local function updateProgressBar()
        if not FlyAnywayProgressBarFrame then return end
        
        if not entitylib.isAlive then
            FlyAnywayProgressBarFrame.Visible = false
            return
        end
        
        local now = tick()
        if now - lastBalloonCheck > balloonCheckInterval then
            lastBalloonCheck = now
            cachedBalloonCount = lplr.Character:GetAttribute('InflatedBalloons') or 0
            cachedMatchState = store.matchState
        end
        
        local flyAllowed = cachedBalloonCount > 0 or cachedMatchState == 2
        
        if flyAllowed then
            FlyAnywayProgressBarFrame.Frame.Size = udim2new(1, 0, 0, progressBarHeight)
            FlyAnywayProgressBarFrame.TextLabel.Text = "∞"
            FlyAnywayProgressBarFrame.Visible = FlyAnywayProgressBar.Enabled
            return
        end
        
        progressBarFrameCounter = progressBarFrameCounter + 1
        if progressBarFrameCounter % 3 == 0 then
            local hipHeight = entitylib.character.Humanoid.HipHeight
            local checkPos = entitylib.character.HumanoidRootPart.Position + vector3new(0, (hipHeight * -2) - 1, 0)
            local newray = getPlacedBlock(checkPos)
            onground = newray ~= nil
        end
        
        if onground then
            groundtime = nil
            flyCooldownActive = false
            lastGroundTouchTime = now
            
            FlyAnywayProgressBarFrame.Frame.Size = udim2new(1, 0, 0, progressBarHeight)
            FlyAnywayProgressBarFrame.TextLabel.Text = string_format("%.1fs", MAX_FLY_TIME)
            FlyAnywayProgressBarFrame.Visible = FlyAnywayProgressBar.Enabled and Fly.Enabled
            
            local tween = FlyAnywayProgressBarFrame.Frame:FindFirstChild("Tween")
            if tween then
                tween:Destroy()
            end
        else
            if not groundtime then
                groundtime = now + MAX_FLY_TIME
                flyCooldownActive = false
            end
            
            local timeLeft = math_max(0, groundtime - now)
            local progress = timeLeft / MAX_FLY_TIME
            
            FlyAnywayProgressBarFrame.Frame.Size = udim2new(progress, 0, 0, progressBarHeight)
            FlyAnywayProgressBarFrame.TextLabel.Text = string_format("%.1fs", timeLeft)
            FlyAnywayProgressBarFrame.Visible = FlyAnywayProgressBar.Enabled and Fly.Enabled
            
            if timeLeft <= 0 and not flyCooldownActive then
                flyCooldownActive = true
            end
        end
        
        lastonground = onground
    end

    Fly = vape.Categories.Blatant:CreateModule({
        Name = 'Fly',
        Function = function(callback)
            frictionTable.Fly = callback or nil
            updateVelocity()
            if callback then
                up, down, old = 0, 0, bedwars.BalloonController.deflateBalloon
                bedwars.BalloonController.deflateBalloon = function() end
                local tpTick, tpToggle, oldy = tick(), true

                if lplr.Character and (lplr.Character:GetAttribute('InflatedBalloons') or 0) == 0 and getItem('balloon') then
                    bedwars.BalloonController:inflateBalloon()
                end

                Fly:Clean(vapeEvents.AttributeChanged.Event:Connect(function(changed)
                    if changed == 'InflatedBalloons' then
                        cachedBalloonCount = lplr.Character:GetAttribute('InflatedBalloons') or 0
                        if cachedBalloonCount == 0 and getItem('balloon') then
                            bedwars.BalloonController:inflateBalloon()
                        end
                    end
                end))

                local renderFrameCounter = 0
                Fly:Clean(runService.RenderStepped:Connect(function(delta)
                    if FlyAnywayProgressBar.Enabled and Fly.Enabled then
                        renderFrameCounter = renderFrameCounter + 1
                        if renderFrameCounter % 2 == 0 then
                            updateProgressBar()
                        end
                    end
                end))

                local preSimFrameCounter = 0
                local lastWallRaycast = 0
                local wallRaycastInterval = 0.05
                
                Fly:Clean(runService.PreSimulation:Connect(function(dt)
                    if entitylib.isAlive and (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then
                        preSimFrameCounter = preSimFrameCounter + 1
                        local now = tick()
                        
                        if preSimFrameCounter % 12 == 0 then
                            cachedBalloonCount = lplr.Character:GetAttribute('InflatedBalloons') or 0
                            cachedMatchState = store.matchState
                        end

                        local humanoid = entitylib.character.Humanoid
                        if humanoid.FloorMaterial ~= Enum.Material.Air then
                            lastGroundTime = now
                        end
                        airTime = now - lastGroundTime
                        
                        local flyAllowed = cachedBalloonCount > 0 or cachedMatchState == 2
                        
                        local oscillation = (now % 0.4 < 0.2) and -1 or 1
                        local mass = (1.95 + (flyAllowed and 6 or 0) * oscillation) + ((up + down) * VerticalValue.Value)
                        
                        local root = entitylib.character.RootPart
                        local moveDirection = entitylib.character.Humanoid.MoveDirection
                        local velo = getSpeed()
                        local destination = (moveDirection * math_max(Value.Value - velo, 0) * dt)
                        
                        if WallCheck.Enabled and (now - lastWallRaycast) > wallRaycastInterval then
                            lastWallRaycast = now
                            rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera, AntiVoidPart}
                            rayCheck.CollisionGroup = root.CollisionGroup
                            
                            local ray = workspace:Raycast(root.Position, destination, rayCheck)
                            if ray then
                                destination = ((ray.Position + ray.Normal) - root.Position)
                            end
                        end

                        if not flyAllowed then
                            if tpToggle then
                                if airTime > 2 then  
                                    if not oldy then
                                        rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera, AntiVoidPart}
                                        rayCheck.CollisionGroup = root.CollisionGroup
                                        local ray = workspace:Raycast(root.Position, vector3new(0, -1000, 0), rayCheck)
                                        if ray and TP.Enabled then
                                            tpToggle = false
                                            oldy = root.Position.Y
                                            tpTick = now + 0.11
                                            root.CFrame = cframeLookAlong(vector3new(root.Position.X, ray.Position.Y + entitylib.character.HipHeight, root.Position.Z), root.CFrame.LookVector)
                                        end
                                    end
                                end
                            else
                                if oldy then
                                    if tpTick < now then
                                        local newpos = vector3new(root.Position.X, oldy, root.Position.Z)
                                        root.CFrame = cframeLookAlong(newpos, root.CFrame.LookVector)
                                        tpToggle = true
                                        oldy = nil
                                    else
                                        mass = 0
                                    end
                                end
                            end
                        end

                        root.CFrame += destination
                        root.AssemblyLinearVelocity = (moveDirection * velo) + vector3new(0, mass, 0)
                    end
                end))

                local isMobile = inputService.TouchEnabled and not inputService.KeyboardEnabled and not inputService.MouseEnabled
                local MobileEnabled = MobileButtons.Enabled or isMobile
                if MobileEnabled then
                    local gui = Instance.new("ScreenGui")
                    gui.Name = "FlyControls"
                    gui.ResetOnSpawn = false
                    gui.Parent = lplr.PlayerGui

                    local upButton = createMobileButton("UpButton", udim2new(0.9, -70, 0.7, -140), "↑")
                    local downButton = createMobileButton("DownButton", udim2new(0.9, -70, 0.7, -70), "↓")

                    mobileControls.UpButton = upButton
                    mobileControls.DownButton = downButton
                    mobileControls.ScreenGui = gui

                    upButton.Parent = gui
                    downButton.Parent = gui

                    Fly:Clean(upButton.MouseButton1Down:Connect(function()
                        up = 1
                    end))
                    Fly:Clean(upButton.MouseButton1Up:Connect(function()
                        up = 0
                    end))
                    Fly:Clean(downButton.MouseButton1Down:Connect(function()
                        down = -1
                    end))
                    Fly:Clean(downButton.MouseButton1Up:Connect(function()
                        down = 0
                    end))
                end

                Fly:Clean(inputService.InputBegan:Connect(function(input)
                    if not inputService:GetFocusedTextBox() then
                        if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
                            up = 1
                        elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
                            down = -1
                        end
                    end
                end))
                Fly:Clean(inputService.InputEnded:Connect(function(input)
                    if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
                        up = 0
                    elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
                        down = 0
                    end
                end))
                if inputService.TouchEnabled then
                    pcall(function()
                        local jumpButton = lplr.PlayerGui.TouchGui.TouchControlFrame.JumpButton
                        Fly:Clean(jumpButton:GetPropertyChangedSignal('ImageRectOffset'):Connect(function()
                            if not mobileControls.UpButton then
                                up = jumpButton.ImageRectOffset.X == 146 and 1 or 0
                            end
                        end))
                    end)
                end
            else
                if FlyAnywayProgressBarFrame then
                    FlyAnywayProgressBarFrame.Visible = false
                end
                lastonground = nil
                groundtime = nil
                flyCooldownActive = false
                bedwars.BalloonController.deflateBalloon = old
                if PopBalloons.Enabled and entitylib.isAlive and (lplr.Character:GetAttribute('InflatedBalloons') or 0) > 0 then
                    for _ = 1, 3 do
                        bedwars.BalloonController:deflateBalloon()
                    end
                end
                cleanupMobileControls()
                cachedBalloonCount = 0
                lastBalloonCheck = 0
                cachedMatchState = 0
            end
        end,
        ExtraText = function()
            return 'Heatseeker'
        end,
        Tooltip = 'Makes you go zoom.'
    })
    Value = Fly:CreateSlider({
        Name = 'Speed',
        Min = 1,
        Max = 23,
        Default = 23,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })
    VerticalValue = Fly:CreateSlider({
        Name = 'Vertical Speed',
        Min = 1,
        Max = 150,
        Default = 50,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })
    WallCheck = Fly:CreateToggle({
        Name = 'Wall Check',
        Default = true
    })
    PopBalloons = Fly:CreateToggle({
        Name = 'Pop Balloons',
        Default = true
    })

    local function applyProgressBarColor()
        if not FlyAnywayProgressBarFrame then return end

        local bar = FlyAnywayProgressBarFrame:FindFirstChild("Frame")
        if bar then
            bar.BackgroundColor3 = progressBarColor
        end
    end

    local function applyProgressBarPosition()
        if not FlyAnywayProgressBarFrame then return end

        FlyAnywayProgressBarFrame.Position = udim2new(0.5, 0, 1, progressBarYOffset)
    end

    local function applyProgressBarSize()
        if not FlyAnywayProgressBarFrame then return end

        FlyAnywayProgressBarFrame.Size = udim2new(progressBarWidthScale, 0, 0, progressBarHeight)

        local bar = FlyAnywayProgressBarFrame:FindFirstChild("Frame")
        if bar then
            bar.Size = udim2new(bar.Size.X.Scale, 0, 0, progressBarHeight)
            bar.BackgroundColor3 = progressBarColor
        end

        local label = FlyAnywayProgressBarFrame:FindFirstChild("TextLabel")
        if label then
            label.TextSize = math_max(10, progressBarHeight - 4)
        end
    end

    local function applyProgressBarAppearance()
        applyProgressBarSize()
        applyProgressBarPosition()
        applyProgressBarColor()
    end

    local ProgressBarWidth = Fly:CreateSlider({
        Name = 'Progress Bar Width',
        Min = 5,
        Max = 80,
        Default = 25,
        Suffix = function(val)
            return '%'
        end,
        Function = function(val)
            if not val then return end
            progressBarWidthScale = val / 100
            applyProgressBarSize()
        end
    })

    local ProgressBarHeight = Fly:CreateSlider({
        Name = 'Progress Bar Height',
        Min = 10,
        Max = 80,
        Default = 30,
        Suffix = function(val)
            return 'px'
        end,
        Function = function(val)
            if not val then return end
            progressBarHeight = math_floor(val)
            applyProgressBarSize()
        end
    })

    local ProgressBarYOffsetSlider = Fly:CreateSlider({
        Name = 'Progress Bar Y Offset',
        Min = -1000,
        Max = 0,
        Default = -200,
        Suffix = function(val)
            return 'px'
        end,
        Function = function(val)
            if not val then return end
            progressBarYOffset = math_floor(val)
            applyProgressBarPosition()
        end
    })

    local ProgressBarRed = Fly:CreateSlider({
        Name = 'Progress Bar Red',
        Min = 0,
        Max = 255,
        Default = progressBarR,
        Function = function(val)
            if not val then return end
            progressBarR = math_floor(val)
            progressBarColor = Color3.fromRGB(progressBarR, progressBarG, progressBarB)
            applyProgressBarColor()
        end
    })

    local ProgressBarGreen = Fly:CreateSlider({
        Name = 'Progress Bar Green',
        Min = 0,
        Max = 255,
        Default = progressBarG,
        Function = function(val)
            if not val then return end
            progressBarG = math_floor(val)
            progressBarColor = Color3.fromRGB(progressBarR, progressBarG, progressBarB)
            applyProgressBarColor()
        end
    })

    local ProgressBarBlue = Fly:CreateSlider({
        Name = 'Progress Bar Blue',
        Min = 0,
        Max = 255,
        Default = progressBarB,
        Function = function(val)
            if not val then return end
            progressBarB = math_floor(val)
            progressBarColor = Color3.fromRGB(progressBarR, progressBarG, progressBarB)
            applyProgressBarColor()
        end
    })

    FlyAnywayProgressBar = Fly:CreateToggle({
        Name = "Progress Bar",
        Function = function(callback)
            if callback then
                progressBarWidthScale = ((ProgressBarWidth and ProgressBarWidth.Value) or 25) / 100
                progressBarHeight = (ProgressBarHeight and ProgressBarHeight.Value) or 30
                progressBarYOffset = (ProgressBarYOffsetSlider and ProgressBarYOffsetSlider.Value) or -200
                progressBarR = (ProgressBarRed and ProgressBarRed.Value) or progressBarR
                progressBarG = (ProgressBarGreen and ProgressBarGreen.Value) or progressBarG
                progressBarB = (ProgressBarBlue and ProgressBarBlue.Value) or progressBarB
                progressBarColor = Color3.fromRGB(progressBarR, progressBarG, progressBarB)

                FlyAnywayProgressBarFrame = Instance.new("Frame")
                FlyAnywayProgressBarFrame.AnchorPoint = Vector2.new(0.5, 0)
                FlyAnywayProgressBarFrame.Position = udim2new(0.5, 0, 1, progressBarYOffset)
                FlyAnywayProgressBarFrame.Size = udim2new(progressBarWidthScale, 0, 0, progressBarHeight)
                FlyAnywayProgressBarFrame.BackgroundTransparency = 0.5
                FlyAnywayProgressBarFrame.BorderSizePixel = 0
                FlyAnywayProgressBarFrame.BackgroundColor3 = Color3.new(0, 0, 0)
                FlyAnywayProgressBarFrame.Visible = false
                FlyAnywayProgressBarFrame.Parent = vape.gui
                
                local FlyAnywayProgressBarFrame2 = Instance.new("Frame")
                FlyAnywayProgressBarFrame2.Name = "Frame"
                FlyAnywayProgressBarFrame2.AnchorPoint = Vector2.new(0, 0)
                FlyAnywayProgressBarFrame2.Position = udim2new(0, 0, 0, 0)
                FlyAnywayProgressBarFrame2.Size = udim2new(1, 0, 0, progressBarHeight)
                FlyAnywayProgressBarFrame2.BackgroundTransparency = 0
                FlyAnywayProgressBarFrame2.BorderSizePixel = 0
                FlyAnywayProgressBarFrame2.BackgroundColor3 = progressBarColor
                FlyAnywayProgressBarFrame2.Visible = true
                FlyAnywayProgressBarFrame2.Parent = FlyAnywayProgressBarFrame
                
                local FlyAnywayProgressBartext = Instance.new("TextLabel")
                FlyAnywayProgressBartext.Name = "TextLabel"
                FlyAnywayProgressBartext.Text = "2.0s"
                FlyAnywayProgressBartext.Font = Enum.Font.Gotham
                FlyAnywayProgressBartext.TextStrokeTransparency = 0
                FlyAnywayProgressBartext.TextColor3 = Color3.new(0.9, 0.9, 0.9)
                FlyAnywayProgressBartext.TextSize = math_max(10, progressBarHeight - 4)
                FlyAnywayProgressBartext.Size = udim2new(1, 0, 1, 0)
                FlyAnywayProgressBartext.BackgroundTransparency = 1
                FlyAnywayProgressBartext.Position = udim2new(0, 0, 0, 0)
                FlyAnywayProgressBartext.Parent = FlyAnywayProgressBarFrame

                applyProgressBarAppearance()
            else
                if FlyAnywayProgressBarFrame then 
                    FlyAnywayProgressBarFrame:Destroy() 
                    FlyAnywayProgressBarFrame = nil 
                end
            end
        end,
        Tooltip = "show amount of Fly time",
        Default = true
    })
    TP = Fly:CreateToggle({
        Name = 'TP Down',
        Default = true
    })
    MobileButtons = Fly:CreateToggle({
        Name = "Mobile Buttons",
        Function = function() 
            if Fly.Enabled then
                Fly:Toggle()
                Fly:Toggle()
            end
        end
    })
end)
	
run(function()
    -- [FIX] AutoToggle用のisSword判定をローカルに再定義して依存関係を解決
    local function isSword()
        local hand = store.hand and store.hand.tool
        if not hand then return false end
        local meta = itemMeta(hand.Name)
        return meta and meta.sword ~= nil
    end

    local Mode
    local Expand
    local AutoToggle
    local Visible
    local VisibleColor
    local Targets
    local objects = {}
    local set = false
    local hitboxesActive = false
    local autoToggleConnection = nil
    local autoToggleFrameCounter = 0
    
    -- AEROV4と同じカラーリスト
    local colorList = {
        Red = Color3.fromRGB(255, 0, 0),
        Blue = Color3.fromRGB(0, 100, 255),
        Green = Color3.fromRGB(0, 255, 0),
        Yellow = Color3.fromRGB(255, 255, 0),
        Orange = Color3.fromRGB(255, 140, 0),
        Purple = Color3.fromRGB(180, 0, 255),
        White = Color3.fromRGB(255, 255, 255),
        Cyan = Color3.fromRGB(0, 255, 255),
        Pink = Color3.fromRGB(255, 50, 150),
        Black = Color3.fromRGB(0, 0, 0)
    }

    local vector3new = Vector3.new
    local vector3one = Vector3.one

    local function shouldCreateHitbox(ent)
        if not ent.Targetable then return false end
        if ent.Player and Targets and Targets.Players and Targets.Players.Enabled then return true end
        if not ent.Player and Targets and Targets.NPCs and Targets.NPCs.Enabled then return true end
        return false
    end

    local _wallRayParams = RaycastParams.new()
    _wallRayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function isTargetBehindWall(ent)
        if not Targets or not Targets.Walls or not Targets.Walls.Enabled then return false end
        if not ent.RootPart then return false end
        if not entitylib.isAlive or not entitylib.character or not entitylib.character.RootPart then return false end
        
        local origin = entitylib.character.RootPart.Position
        local target = ent.RootPart.Position
        local direction = target - origin
        
        _wallRayParams.FilterDescendantsInstances = {entitylib.character, ent.Character}
        local result = workspace:Raycast(origin, direction, _wallRayParams)
        
        if result then
            local hitDist = (result.Position - origin).Magnitude
            local targetDist = direction.Magnitude
            if hitDist < targetDist - 0.5 then return true end
        end
        return false
    end

    local cachedExpandSize = vector3new(3, 6, 3)
    local lastExpandValue = 0

    local function updateExpandSize(val)
        if val ~= lastExpandValue then
            lastExpandValue = val
            cachedExpandSize = vector3new(3, 6, 3) + vector3one * (val / 5)
        end
    end

    local function createHitbox(ent)
        if not shouldCreateHitbox(ent) then return end
        if isTargetBehindWall(ent) then return end
        if objects[ent] then return end

        for _, old in ent.Character:GetChildren() do
            if old.Name == 'AeroHitbox' then old:Destroy() end
        end

        local hitbox = Instance.new('Part')
        hitbox.Name = 'AeroHitbox'
        hitbox.Archivable = false
        hitbox.Size = cachedExpandSize
        hitbox.Position = ent.RootPart.Position
        hitbox.CanCollide = false
        hitbox.Massless = true
        hitbox.Transparency = Visible and Visible.Enabled and 0.5 or 1
        hitbox.LocalTransparencyModifier = Visible and Visible.Enabled and 0 or 1
        
        if Visible and Visible.Enabled and VisibleColor then
            hitbox.Color = colorList[VisibleColor.Value] or colorList.Red
        end
        
        hitbox.Parent = ent.Character
        
        local weld = Instance.new('Motor6D')
        weld.Part0 = hitbox
        weld.Part1 = ent.RootPart
        weld.Parent = hitbox
        
        local ev = Instance.new('ObjectValue')
        ev.Name = 'EntityValue'
        ev.Value = ent.Character
        ev.Parent = hitbox
        
        game:GetService('CollectionService'):AddTag(hitbox, 'Hitbox')
        
        hitbox:GetPropertyChangedSignal('Transparency'):Connect(function()
            local want = Visible and Visible.Enabled and 0.5 or 1
            if hitbox.Transparency ~= want then
                hitbox.Transparency = want
            end
        end)
        
        hitbox:GetPropertyChangedSignal('LocalTransparencyModifier'):Connect(function()
            local want = Visible and Visible.Enabled and 0 or 1
            if hitbox.LocalTransparencyModifier ~= want then
                hitbox.LocalTransparencyModifier = want
            end
        end)
        
        objects[ent] = hitbox
    end

    local function clearHitboxes()
        for _, part in pairs(objects) do part:Destroy() end
        table.clear(objects)
        
        for _, plr in playersService:GetPlayers() do
            local char = plr.Character
            if char then
                for _, old in char:GetChildren() do
                    if old.Name == 'AeroHitbox' then old:Destroy() end
                end
            end
        end
        
        for _, ent in entitylib.List do
            local char = ent.Character
            if char then
                for _, old in char:GetChildren() do
                    if old.Name == 'AeroHitbox' then old:Destroy() end
                end
            end
        end
    end

    local function refreshAllHitboxes()
        clearHitboxes()
        local entityList = entitylib.List
        for i = 1, #entityList do
            createHitbox(entityList[i])
        end
    end

    local function handleAutoToggle()
        if not AutoToggle or not AutoToggle.Enabled then return end
        if not HitBoxes.Enabled or Mode.Value ~= 'Player' then return end
        
        -- [FIX] ローカル定義したisSwordを使用
        local holdingSword = isSword()
        
        if holdingSword and not hitboxesActive then
            hitboxesActive = true
            refreshAllHitboxes()
        elseif not holdingSword and hitboxesActive then
            hitboxesActive = false
            clearHitboxes()
        end
    end

    -- [MODIFIED] カテゴリを Combat -> Blatant に変更
    HitBoxes = vape.Categories.Blatant:CreateModule({
        Name = 'HitBoxes',
        Function = function(callback)
            if callback then
                updateExpandSize(Expand.Value)
                
                if Mode.Value == 'Sword' then
                    debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, (Expand.Value / 3))
                    set = true
                else
                    HitBoxes:Clean(entitylib.Events.EntityAdded:Connect(function(ent)
                        if AutoToggle and AutoToggle.Enabled then
                            if hitboxesActive then createHitbox(ent) end
                        else
                            createHitbox(ent)
                        end
                    end))
                    
                    HitBoxes:Clean(entitylib.Events.EntityRemoving:Connect(function(ent)
                        local obj = objects[ent]
                        if obj then obj:Destroy() objects[ent] = nil end
                    end))
                    
                    if AutoToggle and AutoToggle.Enabled then
                        handleAutoToggle()
                        if not autoToggleConnection or not autoToggleConnection.Connected then
                            autoToggleFrameCounter = 0
                            autoToggleConnection = runService.Heartbeat:Connect(function()
                                autoToggleFrameCounter = autoToggleFrameCounter + 1
                                if autoToggleFrameCounter % 5 == 0 then
                                    handleAutoToggle()
                                end
                            end)
                            HitBoxes:Clean(autoToggleConnection)
                        end
                    else
                        refreshAllHitboxes()
                    end
                    
                    local hitboxThrottleCounter = 0
                    HitBoxes:Clean(runService.Heartbeat:Connect(function()
                        if not Targets or not Targets.Walls or not Targets.Walls.Enabled then return end
                        hitboxThrottleCounter = hitboxThrottleCounter + 1
                        if hitboxThrottleCounter % 20 ~= 0 then return end
                        
                        for ent, part in pairs(objects) do
                            if isTargetBehindWall(ent) then
                                part:Destroy()
                                objects[ent] = nil
                            end
                        end
                        
                        local entityList = entitylib.List
                        for i = 1, #entityList do
                            local ent = entityList[i]
                            if not objects[ent] then
                                if AutoToggle and AutoToggle.Enabled then
                                    if hitboxesActive then createHitbox(ent) end
                                else
                                    createHitbox(ent)
                                end
                            end
                        end
                    end))
                end
            else
                hitboxesActive = false
                if set then
                    debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, 3.8)
                    set = false
                end
                clearHitboxes()
            end
        end,
        Tooltip = 'increases attack hitbox'
    })

    HitBoxes.ExtraText = function()
        return Expand and tostring(Expand.Value) or ''
    end

    Targets = HitBoxes:CreateTargets({
        Players = true,
        Walls = false,
        NPCs = false,
        Function = function()
            if HitBoxes.Enabled and Mode.Value == 'Player' then
                if AutoToggle and AutoToggle.Enabled then
                    if hitboxesActive then refreshAllHitboxes() end
                else
                    refreshAllHitboxes()
                end
            end
        end
    })

    Mode = HitBoxes:CreateDropdown({
        Name = 'Mode',
        List = {'Sword', 'Player'},
        Function = function(val)
            local isPlayer = val == 'Player'
            if AutoToggle then AutoToggle.Object.Visible = isPlayer end
            if Visible then Visible.Object.Visible = isPlayer end
            if VisibleColor then VisibleColor.Object.Visible = isPlayer and Visible.Enabled end
            if HitBoxes.Enabled then HitBoxes:Toggle() HitBoxes:Toggle() end
        end,
    })

    Expand = HitBoxes:CreateSlider({
        Name = 'Expand amount',
        Min = 0,
        Max = 50,
        Default = 14.4,
        Decimal = 10,
        Function = function(val)
            updateExpandSize(val)
            pcall(function() vape:UpdateTextGUI() end)
            if HitBoxes.Enabled then
                if Mode.Value == 'Sword' then
                    debug.setconstant(bedwars.SwordController.swingSwordInRegion, 6, (val / 3))
                else
                    for _, part in pairs(objects) do part.Size = cachedExpandSize end
                end
            end
        end,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })

    AutoToggle = HitBoxes:CreateToggle({
        Name = 'Auto Toggle',
        Default = false,
        Tooltip = 'enables hitbox when holding sword, disable when not',
        Function = function(callback)
            if callback then
                if autoToggleConnection then autoToggleConnection:Disconnect() end
                hitboxesActive = false
                autoToggleFrameCounter = 0
                autoToggleConnection = runService.Heartbeat:Connect(function()
                    autoToggleFrameCounter = autoToggleFrameCounter + 1
                    if autoToggleFrameCounter % 5 == 0 then
                        handleAutoToggle()
                    end
                end)
                HitBoxes:Clean(autoToggleConnection)
                handleAutoToggle()
            else
                if autoToggleConnection then
                    autoToggleConnection:Disconnect()
                    autoToggleConnection = nil
                end
                hitboxesActive = false
                if HitBoxes.Enabled and Mode.Value == 'Player' then
                    refreshAllHitboxes()
                end
            end
        end
    })

    Visible = HitBoxes:CreateToggle({
        Name = 'Visible',
        Default = false,
        Function = function(callback)
            if VisibleColor then VisibleColor.Object.Visible = callback end
            if HitBoxes.Enabled and Mode.Value == 'Player' then
                local transparency = callback and 0.5 or 1
                local col = callback and VisibleColor and (colorList[VisibleColor.Value] or colorList.Red) or nil
                for _, part in pairs(objects) do
                    part.LocalTransparencyModifier = callback and 0 or 1
                    part.Transparency = transparency
                    if col then part.Color = col end
                end
            end
        end
    })

    VisibleColor = HitBoxes:CreateDropdown({
        Name = 'Hitbox Color',
        List = {'Red', 'Blue', 'Green', 'Yellow', 'Orange', 'Purple', 'White', 'Cyan', 'Pink', 'Black'},
        Default = 'Red',
        Visible = false,
        Function = function(val)
            if HitBoxes.Enabled and Mode.Value == 'Player' and Visible.Enabled then
                local col = colorList[val] or colorList.Red
                for _, part in pairs(objects) do part.Color = col end
            end
        end
    })

    task.spawn(function()
        repeat task.wait() until Mode and Mode.Value
        local isPlayer = Mode.Value == 'Player'
        AutoToggle.Object.Visible = isPlayer
        Visible.Object.Visible = isPlayer
    end)

    task.defer(function()
        if VisibleColor and VisibleColor.Object then
            VisibleColor.Object.Visible = false
        end
    end)
end)
	
run(function()
	vape.Categories.Blatant:CreateModule({
		Name = 'KeepSprint',
		Function = function(callback)
			pcall(debug.setconstant, bedwars.SprintController.startSprinting, 5, callback and 'blockSprinting' or 'blockSprint')
			bedwars.SprintController:stopSprinting()
		end,
		Tooltip = 'Lets you sprint with a speed potion.'
	})
end)
	
local Attacking
run(function()
	-- ============================================================
	-- Killaura : AEROV4 parity port for HIYOKOVAPE
	-- 必要変数込み / 既存Killauraブロックと丸ごと置換
	-- ============================================================

	local Killaura
	local Targets
	local Sort
	local SwingRange
	local AttackRange
	local AngleSlider
	local Swing
	local ContinueSwinging
	local ContinueSwingTime
	local GUI
	local Limit
	local LegitAura
	local FaceTarget
	local AttackCheck
	local MouseOnly

	local AttackRemote
	local lastTargetTime = 0
	local AnimDelay = tick()

	local FROZEN_THRESHOLD = 10
	local SERVER_REACH = 14.399
	local HIT_PERIOD = 0.296

	local preciseRemainder = 0
	local preciseTimestamp = tick()

	local kaPeriod = HIT_PERIOD
	local kaLastSrv = 0
	local kaLastRealSend = 0
	local kaFuryActive = false
	local kaLastSwing = 0
	local kaLastAutoSwing = 0
	local oldSwingBuffer

	local killauraFireLoop
	local kitChecks = {}

	store.silasAbilityTime = store.silasAbilityTime or 0
	store.terraStompTime = store.terraStompTime or 0
	store.terraKickTime = store.terraKickTime or 0
	store.kaAutoSwingSerial = store.kaAutoSwingSerial or 0
	store.kaAutoSwingAt = store.kaAutoSwingAt or 0
	store.kaTargetAt = store.kaTargetAt or 0

	local SwordTiming = {
		SafeSpacing = 0.295,
		HighSpacing = 0.2855,
		HitFloor = 0.292,
		GapFloor = 0.2945,
		CooldownCorrection = (0.017999999225139618 / 10) + 0.013412,
	}

	local WeaponSpacing = {
		[0.21] = 0.229,
		[0.25] = 0.249,
		[0.35] = 0.345,
		[0.4] = 0.341,
		[0.6] = 0.63,
	}

	local function quantize240(value)
		return math.ceil(value / (1 / 240)) * (1 / 240)
	end

	local function updatePreciseClock()
		local now = tick()
		if now - preciseTimestamp >= 0.25 then
			preciseRemainder = 0
			preciseTimestamp = now
		end

		local elapsed = now - preciseTimestamp
		local steps = math.floor(elapsed / (1 / 240))
		preciseRemainder = math.max(preciseRemainder, steps * (1 / 240))
		return preciseRemainder
	end

	function SwordTiming.Calculate(Speed, HighMode, DynamicDelay, Budget, Hits)
		local Stock = Speed == 0.3
		local Normal = (HighMode == 'Advanced Mode' or HighMode == 'Dynamic') and SwordTiming.HighSpacing or SwordTiming.SafeSpacing
		local Spacing = Stock and Normal or WeaponSpacing[Speed] or Speed + 0.03

		if HighMode == 'Dynamic' and DynamicDelay then
			Spacing = math.max(Spacing * (DynamicDelay / 100), Budget or 0)
		end

		if Hits and Hits ~= 35 then
			Spacing = math.max(Spacing, 10 / math.max(Hits - 1, 1))
		end

		Spacing = math.max(Spacing, Budget or 0)

		local Scale = Spacing / (Stock and Normal or SwordTiming.SafeSpacing)
		local Gap = (Scale < 1 and SwordTiming.GapFloor or SwordTiming.HitFloor) * Scale

		if Stock and (HighMode == 'Advanced Mode' or HighMode == 'Dynamic') then
			Gap = math.max(Gap, SwordTiming.GapFloor, Budget or 0)
		end

		return Spacing, Scale, Gap, math.max(Speed - SwordTiming.CooldownCorrection, 0), Stock
	end

	task.spawn(function()
		task.wait()
		pcall(function()
			local remoteName = remotes.AttackEntity or 'SwordHit'
			local r = bedwars.Client:Get(remoteName)
			AttackRemote = r.instance or r
		end)
	end)

	local furyUtil = {}
	task.spawn(function()
		pcall(function()
			local ts = replicatedStorage.TS
			furyUtil.status = require(ts['status-effect']['status-effect-util']).StatusEffectUtil
			furyUtil.kind = require(ts['status-effect']['status-effect-type']).StatusEffectType
			furyUtil.mult = require(ts.balance['black-marketeer-balance']).BlackMarketeerBalance.FURY_POTION_ATTACK_SPEED_MULTIPLIER
		end)
	end)

	local function furyMultiplier()
		local character = lplr.Character
		if not character then return 1 end

		local active

		if furyUtil.status and furyUtil.kind then
			local ok, result = pcall(function()
				return furyUtil.status:isActive(character, furyUtil.kind.FURY_POTION)
			end)
			if ok then
				active = result == true
			end
		end

		if active == nil then
			local expiry = character:GetAttribute('StatusEffect_fury_potion')
			if type(expiry) == 'number' then
				active = expiry > workspace:GetServerTimeNow()
			else
				active = expiry == true
			end
		end

		if not active then return 1 end

		if type(furyUtil.mult) == 'number' and furyUtil.mult > 1 and furyUtil.mult < 2 then
			return 2 - furyUtil.mult
		end

		return 0.8
	end

	local function getAttackDelay(meta)
		local speed = meta.sword and meta.sword.attackSpeed or 0.3
		local fury = furyMultiplier()

		if fury < 1 and math.abs(speed - 0.3) < 0.0001 then
			return 13.5 / 60, true
		end

		local spacing = SwordTiming.Calculate(speed, 'Dynamic', 49.55, 0, 35)

		if fury < 1 then
			return math.max(0.2, quantize240(spacing * fury)), true
		end

		return quantize240(spacing), false
	end

	local function playSwingEffect(info)
		if LegitAura and LegitAura.Enabled then return end
		if not info or not info.sword then return end

		local fury = furyMultiplier()
		local effectSpeed = (info.sword.respectAttackSpeedForEffects and info.sword.attackSpeed or 0.11) * fury
		local minDelay = fury < 1 and 0.25 or 0.1111111111111111

		AnimDelay = tick() + math.max(effectSpeed, minDelay)

		pcall(function()
			bedwars.SwordController:playSwordEffect(info, false)
			if info.displayName and info.displayName:find(' Scythe') then
				bedwars.ScytheController:playLocalAnimation()
			end
		end)
	end

	local function shouldContinueSwinging()
		if not ContinueSwinging or not ContinueSwinging.Enabled then return false end
		if not ContinueSwingTime or lastTargetTime <= 0 then return false end
		return tick() - lastTargetTime <= ContinueSwingTime.Value
	end

	local function FireAttackRemote(weapon, entityInstance, selfPos, targetPos)
		if not AttackRemote then return false end
		if typeof(weapon) ~= 'Instance' then return false end
		if typeof(entityInstance) ~= 'Instance' then return false end

		local delta = (targetPos - selfPos).Magnitude
		if delta < 0.01 then return false end

		local dir = CFrame.lookAt(selfPos, targetPos).LookVector
		local pos = selfPos + dir * math.max(delta - SERVER_REACH, 0)

		local payload = {
			weapon = weapon,
			chargedAttack = {chargeRatio = 0},
			entityInstance = entityInstance,
			validate = {
				raycast = {
					cameraPosition = {value = pos},
					cursorDirection = {value = dir}
				},
				targetPosition = {value = targetPos},
				selfPosition = {value = pos}
			}
		}

		local ok = false

		if type(AttackRemote.FireServer) == 'function' then
			ok = pcall(function()
				AttackRemote:FireServer(payload)
			end)
		elseif type(AttackRemote.SendToServer) == 'function' then
			ok = pcall(function()
				AttackRemote:SendToServer(payload)
			end)
		end

		return ok
	end

	local _adCacheSword = nil
	local _adCacheMeta = nil
	local _adCacheTime = 0

	local function isMeleeWeapon(toolName)
		if not toolName then return false end

		local lower = toolName:lower()
		if lower:find('hammer')
			or lower:find('tinker')
			or lower:find('chainsaw')
			or lower:find('sword')
			or lower:find('blade')
			or lower:find('scythe')
			or lower:find('dagger')
			or lower:find('axe') then
			return true
		end

		local meta = itemMeta(toolName)
		return meta and meta.sword ~= nil
	end

	local function computeAttackData()
		if not entitylib.isAlive then return false end

		if MouseOnly and MouseOnly.Enabled and not inputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			return false
		end

		local casting = lplr:GetAttribute('IsCasting')
		if casting ~= nil and casting ~= false and casting ~= 0 and casting ~= '' then
			if casting == true then return false end
			if type(casting) == 'number' and casting > workspace:GetServerTimeNow() then
				return false
			end
		end

		if bedwars.SwordController and bedwars.SwordController.disableSwingState then
			return false
		end

		local stunned = lplr.Character and lplr.Character:GetAttribute('StunnedUntilTime')
		if stunned and stunned > workspace:GetServerTimeNow() then
			return false
		end

		if AttackCheck and AttackCheck.Enabled then
			for _, check in pairs(kitChecks) do
				local ok, res = pcall(check)
				if ok and res then return false end
			end

			if tick() - (store.silasAbilityTime or 0) < 2.2 then return false end
			if tick() - (store.terraStompTime or 0) < 0.7 then return false end
			if tick() - (store.terraKickTime or 0) < 0.5 then return false end
		end

		if GUI and GUI.Enabled then
			local okGui, open = pcall(function()
				return bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN)
			end)
			if okGui and open then return false end

			if vape.IsGuiOpen then
				local okVapeGui, vapeOpen = pcall(function()
					return vape:IsGuiOpen()
				end)
				if okVapeGui and vapeOpen then return false end
			end
		end

		local sword = store.hand

		if not sword or not sword.tool or not isMeleeWeapon(sword.tool.Name) then
			if not (Limit and Limit.Enabled) then
				sword = store.tools.sword
			else
				sword = nil
			end
		end

		if not sword or not sword.tool then return false end

		local meta = itemMeta(sword.tool.Name)
		if not meta then return false end

		if Limit and Limit.Enabled then
			if not isMeleeWeapon(sword.tool.Name) or (bedwars.DaoController and bedwars.DaoController.chargingMaid) then
				return false
			end
		end

		if LegitAura and LegitAura.Enabled then
			local now = tick()
			local lastSwing = bedwars.SwordController and bedwars.SwordController.lastSwing
			local recentManual = type(lastSwing) == 'number' and now - lastSwing <= 0.25
			local recentAuto = (store.kaAutoSwingSerial or 0) > kaLastAutoSwing and now - (store.kaAutoSwingAt or 0) <= 0.25

			if not recentManual and not recentAuto then
				return false
			end
		end

		return sword, meta
	end

	local function getAttackData()
		local now = os.clock()
		if now - _adCacheTime < 0.02 and _adCacheSword then
			return _adCacheSword, _adCacheMeta
		end

		_adCacheTime = now

		local sword, meta = computeAttackData()
		_adCacheSword = sword
		_adCacheMeta = meta

		return sword, meta
	end

	local function resetSwordCooldown()
		if bedwars.SwordController then
			bedwars.SwordController.lastAttack = 0
			bedwars.SwordController.lastSwing = 0

			if bedwars.SwordController.lastChargedAttackTimeMap then
				for weaponName in pairs(bedwars.SwordController.lastChargedAttackTimeMap) do
					bedwars.SwordController.lastChargedAttackTimeMap[weaponName] = 0
				end
			end
		end
	end

	local function setSwingBuffer(on)
		pcall(function()
			local consts = require(replicatedStorage.TS.combat['combat-constant']).SwordsConstants

			if table.isfrozen(consts) and setreadonly then
				setreadonly(consts, false)
			end

			if on then
				if oldSwingBuffer == nil then
					oldSwingBuffer = consts.swordSwingBufferMultiplier
				end
				consts.swordSwingBufferMultiplier = 0
			elseif oldSwingBuffer ~= nil then
				consts.swordSwingBufferMultiplier = oldSwingBuffer
				oldSwingBuffer = nil
			end
		end)
	end

	local _graceTarget = nil
	local _graceUntil = 0
	local _fastAcqTime = 0
	local _fastAcqRes = nil

	local function withinAngle(v)
		if not AngleSlider or AngleSlider.Value >= 360 then return true end
		if not v or not v.RootPart then return false end

		local root = entitylib.character and entitylib.character.RootPart
		if not root then return true end

		local flatLV = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local facing = flatLV.Magnitude > 0.001 and flatLV.Unit or root.CFrame.RightVector
		local flat = (v.RootPart.Position - root.Position) * Vector3.new(1, 0, 1)

		if flat.Magnitude <= 1 then return true end

		return math.acos(math.clamp(facing:Dot(flat.Unit), -1, 1)) <= math.rad(AngleSlider.Value) / 2
	end

	local function inReach(v)
		local root = entitylib.character and entitylib.character.RootPart
		if not root or not v or not v.RootPart then return false end
		return (v.RootPart.Position - root.Position).Magnitude <= AttackRange.Value
	end

	local function aliveTarget(v)
		if not v or not v.RootPart then return false end

		local char = v.Character
		if not char or not char.Parent then return false end
		if v.Health ~= nil and v.Health <= 0 then return false end

		return true
	end

	local function resolveTarget()
		local v = store.KillauraTarget

		if aliveTarget(v) and withinAngle(v) and inReach(v) then
			_graceTarget = v
			_graceUntil = tick() + 0.4
			return v
		end

		if _graceTarget and tick() < _graceUntil then
			local g = _graceTarget
			if aliveTarget(g) and inReach(g) then
				return g
			end
		end

		local now = tick()
		if (now - _fastAcqTime) < 0.03 and _fastAcqRes then
			if not (aliveTarget(_fastAcqRes) and withinAngle(_fastAcqRes) and inReach(_fastAcqRes)) then
				return nil
			end
			return _fastAcqRes
		end

		_fastAcqTime = now
		_fastAcqRes = nil

		local list = entitylib.AllPosition({
			Range = AttackRange.Value,
			Wallcheck = Targets.Walls.Enabled or nil,
			Part = 'RootPart',
			Players = Targets.Players.Enabled,
			NPCs = Targets.NPCs.Enabled,
			Limit = 5,
			Sort = sortmethods[Sort.Value] or sortmethods.Distance
		})

		for _, ent in list do
			if withinAngle(ent) then
				_fastAcqRes = ent
				break
			end
		end

		return _fastAcqRes
	end

	local function hasNewSwing()
		if not LegitAura or not LegitAura.Enabled then return true end

		local controller = bedwars.SwordController
		local swing = controller and controller.lastSwing or 0
		local serial = store.kaAutoSwingSerial or 0

		local manual = type(swing) == 'number' and swing > kaLastSwing and tick() - swing < 0.25
		local automatic = serial > kaLastAutoSwing and tick() - (store.kaAutoSwingAt or 0) < 0.25

		return manual or automatic
	end

	local function attemptFire()
		if not hasNewSwing() then return false end

		local v = resolveTarget()
		if not v then return false end

		local sword, meta = getAttackData()
		if not sword or not meta then return false end

		local weaponInst = sword.tool

		pcall(function()
			local inv = replicatedStorage:FindFirstChild('Inventories')
			local mine = inv and inv:FindFirstChild(lplr.Name)
			local w = mine and mine:FindFirstChild(sword.tool.Name)
			if w then
				weaponInst = w
			end
		end)

		local char = lplr.Character
		if not char or not char.PrimaryPart then return false end

		local tchar = v.Character
		if not tchar or not tchar.PrimaryPart then return false end

		local selfPos = entitylib.character.RootPart.Position
		local targetPos = tchar.PrimaryPart.Position
		local dist = (targetPos - selfPos).Magnitude

		if dist > AttackRange.Value then return false end

		if sword.tool.Name:find('summoner_claw') then
			pcall(function()
				if KaidaController then
					KaidaController:request(tchar)
				end
			end)
			return false
		end

		if not FireAttackRemote(weaponInst, tchar, selfPos, targetPos) then
			return false
		end

		local srvNow = workspace:GetServerTimeNow()

		store.attackReach = (dist * 100) // 1 / 100
		store.attackReachUpdate = tick() + 1

		kaLastRealSend = srvNow

		if kaFuryActive then
			kaLastSrv = srvNow
		elseif kaLastSrv > 0 then
			kaLastSrv = math.max(kaLastSrv + kaPeriod, srvNow)
		else
			kaLastSrv = srvNow
		end

		if LegitAura and LegitAura.Enabled then
			kaLastSwing = bedwars.SwordController and bedwars.SwordController.lastSwing or kaLastSwing
			kaLastAutoSwing = store.kaAutoSwingSerial or kaLastAutoSwing
		elseif bedwars.SwordController then
			bedwars.SwordController.lastAttack = srvNow
		end

		return true
	end

	local function startKillauraFireLoop()
		if killauraFireLoop then return end

		kaPeriod = HIT_PERIOD
		kaLastSrv = workspace:GetServerTimeNow() - kaPeriod
		kaLastRealSend = 0
		kaFuryActive = false
		kaLastSwing = bedwars.SwordController and bedwars.SwordController.lastSwing or 0
		kaLastAutoSwing = store.kaAutoSwingSerial or 0

		killauraFireLoop = task.spawn(function()
			while Killaura and Killaura.Enabled do
				runService.Heartbeat:Wait()

				local sword, meta = getAttackData()
				local fury = furyMultiplier() < 1

				if sword and meta then
					kaPeriod = getAttackDelay(meta)
				else
					kaPeriod = fury and (13.5 / 60) or HIT_PERIOD
				end

				if fury ~= kaFuryActive then
					kaFuryActive = fury
					if kaLastRealSend > 0 then
						kaLastSrv = kaLastRealSend
					end
				end

				updatePreciseClock()

				local heartbeatDt = 1 / 60
				local target = fury and kaPeriod or kaPeriod - math.min(heartbeatDt * 0.5, kaPeriod * 0.06)

				if (workspace:GetServerTimeNow() - kaLastSrv) >= target then
					pcall(attemptFire)
				end
			end
		end)
	end

	local function stopKillauraFireLoop()
		if killauraFireLoop then
			pcall(task.cancel, killauraFireLoop)
			killauraFireLoop = nil
		end

		_graceTarget = nil
		_graceUntil = 0
		_fastAcqTime = 0
		_fastAcqRes = nil
	end

	Killaura = vape.Categories.Blatant:CreateModule({
		Name = 'Killaura',
		Function = function(callback)
			local originalMobileVisible = true

			if callback then
				if inputService.TouchEnabled then
					pcall(function()
						originalMobileVisible = lplr.PlayerGui.MobileUI['2'].Visible
					end)
				end

				if not (LegitAura and LegitAura.Enabled) then
					resetSwordCooldown()
				end

				lastTargetTime = 0
				startKillauraFireLoop()

				if inputService.TouchEnabled then
					pcall(function()
						lplr.PlayerGui.MobileUI['2'].Visible = Limit.Enabled
					end)
				end

				setSwingBuffer(not (LegitAura and LegitAura.Enabled))
				store.kaSwingOnly = LegitAura and LegitAura.Enabled or false

				local _gatherCache = nil
				local _gatherCacheTime = 0

				local function gatherTargets()
					if _gatherCache and (tick() - _gatherCacheTime) < 0.05 then
						return _gatherCache[1], _gatherCache[2]
					end

					local walls = Targets.Walls.Enabled or nil
					local players = Targets.Players.Enabled
					local npcs = Targets.NPCs.Enabled
					local sort = sortmethods[Sort.Value]

					local function buildList(range)
						return entitylib.AllPosition({
							Range = range,
							Wallcheck = walls,
							Part = 'RootPart',
							Players = players,
							NPCs = npcs,
							Limit = 1,
							Sort = sort
						})
					end

					local attackPlrs = buildList(AttackRange.Value)
					local swingPlrs = AttackRange.Value == SwingRange.Value and attackPlrs or buildList(SwingRange.Value)

					_gatherCache = {swingPlrs, attackPlrs}
					_gatherCacheTime = tick()

					return swingPlrs, attackPlrs
				end

				local _cachedSwordType

				repeat
					updatePreciseClock()

					if AttackCheck and AttackCheck.Enabled then
						local triggered = false
						local stunTime = lplr.Character and lplr.Character:GetAttribute('StunnedUntilTime')

						if stunTime and stunTime > workspace:GetServerTimeNow() then
							triggered = true
						end

						if not triggered then
							for _, check in pairs(kitChecks) do
								local ok, res = pcall(check)
								if ok and res then
									triggered = true
									break
								end
							end
						end

						if triggered then
							Attacking = false
							getgenv().Attacking = false
							store.KillauraTarget = nil
							_graceUntil = 0
							task.wait(0.3)
							continue
						end
					end

					local blade, info = getAttackData()

					if not blade then
						if Attacking then
							Attacking = false
							getgenv().Attacking = false
							store.KillauraTarget = nil
						end
						task.wait(0.05)
						continue
					end

					local marked = {}

					if blade and entitylib.isAlive then
						local swordName = blade.tool.Name

						if swordName ~= _cachedSwordType then
							_cachedSwordType = swordName
							if not (LegitAura and LegitAura.Enabled) then
								resetSwordCooldown()
							end
							AnimDelay = 0
						end

						local swingPlrs, attackPlrs = gatherTargets()

						local hasValidSwingTargets = false
						local hasValidAttackTargets = false
						local chosen = nil

						for _, v in swingPlrs do
							if withinAngle(v) then
								hasValidSwingTargets = true
								table.insert(marked, v)
							end
						end

						for _, v in attackPlrs do
							if withinAngle(v) then
								hasValidAttackTargets = true
								if not chosen then
									chosen = v
								end
								if not table.find(marked, v) then
									table.insert(marked, v)
								end
							end
						end

						if hasValidSwingTargets or hasValidAttackTargets then
							lastTargetTime = tick()
						end

						if not hasValidSwingTargets and not hasValidAttackTargets and Attacking then
							Attacking = false
							getgenv().Attacking = false
							store.KillauraTarget = nil
						end

						local shouldSwing = hasValidSwingTargets or hasValidAttackTargets
						local isLegitAura = LegitAura and LegitAura.Enabled

						if shouldSwing or isLegitAura then
							if chosen then
								if not Attacking then
									Attacking = true
									getgenv().Attacking = true
								end

								store.KillauraTarget = chosen
								store.kaTargetAt = tick()
								targetinfo.Targets[chosen] = tick() + 1
							end

							if not Swing.Enabled and AnimDelay < tick() and store.hand and store.hand.tool == blade.tool then
								playSwingEffect(info)
								if vape.ThreadFix and setthreadidentity then
									pcall(setthreadidentity, 8)
								end
							end
						end
					end

					if not Attacking and blade and info and shouldContinueSwinging() then
						Attacking = true
						getgenv().Attacking = true

						if not Swing.Enabled and AnimDelay < tick() then
							playSwingEffect(info)
						end
					end

					if FaceTarget.Enabled and marked[1] and entitylib.character and entitylib.character.RootPart then
						local look = marked[1].RootPart.Position * Vector3.new(1, 0, 1)
						local myRoot = entitylib.character.RootPart
						myRoot.CFrame = CFrame.lookAt(myRoot.Position, Vector3.new(look.X, myRoot.Position.Y + 0.001, look.Z))
					end

					runService.Heartbeat:Wait()
				until not Killaura.Enabled
			else
				stopKillauraFireLoop()
				setSwingBuffer(false)

				store.kaSwingOnly = false
				lastTargetTime = 0
				store.KillauraTarget = nil

				if inputService.TouchEnabled then
					pcall(function()
						lplr.PlayerGui.MobileUI['2'].Visible = originalMobileVisible
					end)
				end

				Attacking = false
				getgenv().Attacking = false
			end
		end,
		Tooltip = 'AEROV4 style Killaura port'
	})

	Targets = Killaura:CreateTargets({
		Players = true,
		NPCs = true,
		Walls = true
	})

	local modes = {'Cursor', 'Damage', 'Distance'}
	for name in sortmethods do
		if not table.find(modes, name) then
			table.insert(modes, name)
		end
	end

	SwingRange = Killaura:CreateSlider({
		Name = 'swing range',
		Min = 1,
		Max = 24,
		Default = 24,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})

	Killaura.ExtraText = function()
		local range = AttackRange and AttackRange.Value or 0
		local target = store.KillauraTarget
		local root = entitylib.isAlive and entitylib.character and entitylib.character.RootPart

		if root and target and target.RootPart then
			local distance = (target.RootPart.Position - root.Position).Magnitude
			return string.format('%s  %.1f studs', tostring(range), distance)
		end

		return tostring(range)
	end

	AttackRange = Killaura:CreateSlider({
		Name = 'attack range',
		Min = 1,
		Max = 22,
		Default = 14.4,
		Decimal = 10,
		Function = function()
			pcall(function()
				vape:UpdateTextGUI()
			end)
		end,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})

	AngleSlider = Killaura:CreateSlider({
		Name = 'max angle',
		Min = 1,
		Max = 360,
		Default = 125
	})

	Sort = Killaura:CreateDropdown({
		Name = 'target mode',
		List = modes
	})

	MouseOnly = Killaura:CreateToggle({
		Name = 'need mouse down',
		Tooltip = 'only hits while holding click'
	})

	Swing = Killaura:CreateToggle({
		Name = 'no swing',
		Tooltip = 'hides sword swing'
	})

	GUI = Killaura:CreateToggle({
		Name = 'gui check',
		Default = true,
		Tooltip = 'wont hit while a menu is open'
	})

	FaceTarget = Killaura:CreateToggle({
		Name = 'face target',
		Tooltip = 'turns your body to the target'
	})

	Limit = Killaura:CreateToggle({
		Name = 'limit to items',
		Default = true,
		Function = function(callback)
			if inputService.TouchEnabled and Killaura.Enabled then
				pcall(function()
					lplr.PlayerGui.MobileUI['2'].Visible = callback
				end)
			end
		end,
		Tooltip = 'only hits when holding sword'
	})

	LegitAura = Killaura:CreateToggle({
		Name = 'swing only',
		Default = true,
		Tooltip = 'only hits when you swing yourself',
		Function = function(enabled)
			kaLastSwing = bedwars.SwordController and bedwars.SwordController.lastSwing or 0
			kaLastAutoSwing = store.kaAutoSwingSerial or 0
			store.kaSwingOnly = Killaura.Enabled and enabled or false

			if Killaura.Enabled then
				setSwingBuffer(not enabled)
			end
		end
	})

	ContinueSwinging = Killaura:CreateToggle({
		Name = 'continue swinging',
		Default = true,
		Tooltip = 'keeps swinging after target leaves range',
		Function = function(callback)
			if ContinueSwingTime then
				ContinueSwingTime.Object.Visible = callback
			end
		end
	})

	ContinueSwingTime = Killaura:CreateSlider({
		Name = 'swing duration',
		Min = 0.1,
		Max = 3,
		Default = 1,
		Decimal = 10,
		Suffix = 's',
		Darker = true,
		Visible = true
	})

	kitChecks = {
		Sophia = function()
			if not entitylib.isAlive or not lplr.Character then return false end

			local char = lplr.Character
			local stacks = char:GetAttribute('ColdStacks')
				or char:GetAttribute('FrostStacks')
				or char:GetAttribute('FreezeStacks')
				or char:GetAttribute('FROZEN_STACKS')

			if type(stacks) == 'number' and stacks >= FROZEN_THRESHOLD then
				return true
			end

			if char:FindFirstChild('IceBlock') or char:FindFirstChild('FrozenBlock') or char:FindFirstChild('IceShell') then
				return true
			end

			local humanoid = char:FindFirstChildOfClass('Humanoid')
			return humanoid ~= nil and humanoid.WalkSpeed <= 2
		end,

		Sigrid = function()
			return entitylib.isAlive and lplr.Character and lplr.Character:FindFirstChild('elk') ~= nil
		end
	}

	AttackCheck = Killaura:CreateToggle({
		Name = 'attack check',
		Tooltip = 'stops KA when kit state should not attack',
		Default = true
	})

	task.spawn(function()
		local wasAvailable = false
		local availSince = 0

		while vape.Loaded do
			task.wait(0.05)

			if not (Killaura.Enabled and AttackCheck and AttackCheck.Enabled) then
				wasAvailable = false
				availSince = 0
				continue
			end

			if bedwars.AbilityController then
				local ok, nowAvailable = pcall(
					bedwars.AbilityController.canUseAbility,
					bedwars.AbilityController,
					'rebellion_shield'
				)

				if ok then
					nowAvailable = nowAvailable == true

					if nowAvailable and not wasAvailable then
						availSince = tick()
					end

					if wasAvailable and not nowAvailable and availSince > 0 and tick() - availSince > 1 then
						store.silasAbilityTime = tick()
					end

					wasAvailable = nowAvailable
				end
			end
		end
	end)

	task.spawn(function()
		local wasStomp = false
		local wasKick = false
		local stompSince = 0
		local kickSince = 0

		while vape.Loaded do
			task.wait(0.05)

			if not (Killaura.Enabled and AttackCheck and AttackCheck.Enabled) then
				wasStomp = false
				wasKick = false
				stompSince = 0
				kickSince = 0
				continue
			end

			if bedwars.AbilityController then
				local ok1, nowStomp = pcall(
					bedwars.AbilityController.canUseAbility,
					bedwars.AbilityController,
					'BLOCK_STOMP'
				)

				local ok2, nowKick = pcall(
					bedwars.AbilityController.canUseAbility,
					bedwars.AbilityController,
					'BLOCK_KICK'
				)

				if ok1 then
					nowStomp = nowStomp == true

					if nowStomp and not wasStomp then
						stompSince = tick()
					end

					if wasStomp and not nowStomp and stompSince > 0 and tick() - stompSince > 1 then
						store.terraStompTime = tick()
					end

					wasStomp = nowStomp
				end

				if ok2 then
					nowKick = nowKick == true

					if nowKick and not wasKick then
						kickSince = tick()
					end

					if wasKick and not nowKick and kickSince > 0 and tick() - kickSince > 1 then
						store.terraKickTime = tick()
					end

					wasKick = nowKick
				end
			end
		end
	end)

	Killaura:Clean(function()
		stopKillauraFireLoop()
		setSwingBuffer(false)
		store.kaSwingOnly = false
		store.KillauraTarget = nil
		Attacking = false
		getgenv().Attacking = false
	end)
end)

run(function()
	local Value
	local CameraDir
	local start
	local JumpTick, JumpSpeed, Direction = tick(), 0
	local projectileRemote = {InvokeServer = function() end}
	task.spawn(function()
		projectileRemote = bedwars.Client:Get(remotes.FireProjectile).instance
	end)
	
	local function launchProjectile(item, pos, proj, speed, dir)
		if not pos then return end
	
		pos = pos - dir * 0.1
		local shootPosition = (CFrame.lookAlong(pos, Vector3.new(0, -speed, 0)) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ)))
		switchItem(item.tool, 0)
		task.wait(0.1)
		bedwars.ProjectileController:createLocalProjectile(bedwars.ProjectileMeta[proj], proj, proj, shootPosition.Position, '', shootPosition.LookVector * speed, {drawDurationSeconds = 1})
		if projectileRemote:InvokeServer(item.tool, proj, proj, shootPosition.Position, pos, shootPosition.LookVector * speed, httpService:GenerateGUID(true), {drawDurationSeconds = 1}, workspace:GetServerTimeNow() - 0.045) then
			local shoot = (itemMeta(item.itemType).projectileSource or {}).launchSound
			shoot = shoot and shoot[math.random(1, #shoot)] or nil
			if shoot then
				bedwars.AudioManager:playAudio(shoot)
			end
		end
	end
	
	local LongJumpMethods = {
		cannon = function(_, pos, dir)
			pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
			local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
			bedwars.placeBlock(rounded, 'cannon', false)
	
			task.delay(0, function()
				local block, blockpos = getPlacedBlock(rounded)
				if block and block.Name == 'cannon' and (entitylib.character.RootPart.Position - block.Position).Magnitude < 20 then
					local breaktype = (itemMeta(block.Name).block or {}).breakType
					local tool = store.tools[breaktype]
					if tool then
						switchItem(tool.tool)
					end
	
					bedwars.Client:Get(remotes.CannonAim):SendToServer({
						cannonBlockPos = blockpos,
						lookVector = dir
					})
	
					local broken = 0.1
					if bedwars.BlockController:calculateBlockDamage(lplr, {blockPosition = blockpos}) < block:GetAttribute('Health') then
						broken = 0.4
						bedwars.breakBlock(block, true, true)
					end
	
					task.delay(broken, function()
						for _ = 1, 3 do
							local call = bedwars.Client:Get(remotes.CannonLaunch):CallServer({cannonBlockPos = blockpos})
							if call then
								bedwars.breakBlock(block, true, true)
								JumpSpeed = 5.25 * Value.Value
								JumpTick = tick() + 2.3
								Direction = Vector3.new(dir.X, 0, dir.Z).Unit
								break
							end
							task.wait(0.1)
						end
					end)
				end
			end)
		end,
		cat = function(_, _, dir)
			LongJump:Clean(vapeEvents.CatPounce.Event:Connect(function()
				JumpSpeed = 4 * Value.Value
				JumpTick = tick() + 2.5
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
				entitylib.character.RootPart.Velocity = Vector3.zero
			end))
	
			if not bedwars.AbilityController:canUseAbility('CAT_POUNCE') then
				repeat task.wait() until bedwars.AbilityController:canUseAbility('CAT_POUNCE') or not LongJump.Enabled
			end
	
			if bedwars.AbilityController:canUseAbility('CAT_POUNCE') and LongJump.Enabled then
				bedwars.AbilityController:useAbility('CAT_POUNCE')
			end
		end,
		fireball = function(item, pos, dir)
			launchProjectile(item, pos, 'fireball', 60, dir)
		end,
		grappling_hook = function(item, pos, dir)
			launchProjectile(item, pos, 'grappling_hook_projectile', 140, dir)
		end,
		jade_hammer = function(item, _, dir)
			if not bedwars.AbilityController:canUseAbility(item.itemType..'_jump') then
				repeat task.wait() until bedwars.AbilityController:canUseAbility(item.itemType..'_jump') or not LongJump.Enabled
			end
	
			if bedwars.AbilityController:canUseAbility(item.itemType..'_jump') and LongJump.Enabled then
				bedwars.AbilityController:useAbility(item.itemType..'_jump')
				JumpSpeed = 1.4 * Value.Value
				JumpTick = tick() + 2.5
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
			end
		end,
		tnt = function(item, pos, dir)
			pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
			local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
			start = Vector3.new(rounded.X, start.Y, rounded.Z) + (dir * (item.itemType == 'pirate_gunpowder_barrel' and 2.6 or 0.2))
			bedwars.placeBlock(rounded, item.itemType, false)
		end,
		wood_dao = function(item, pos, dir)
			if (lplr.Character:GetAttribute('CanDashNext') or 0) > workspace:GetServerTimeNow() or not bedwars.AbilityController:canUseAbility('dash') then
				repeat task.wait() until (lplr.Character:GetAttribute('CanDashNext') or 0) < workspace:GetServerTimeNow() and bedwars.AbilityController:canUseAbility('dash') or not LongJump.Enabled
			end
	
			if LongJump.Enabled then
				bedwars.SwordController.lastAttack = workspace:GetServerTimeNow()
				switchItem(item.tool, 0.1)
				replicatedStorage['events-@easy-games/game-core:shared/game-core-networking@getEvents.Events'].useAbility:FireServer('dash', {
					direction = dir,
					origin = pos,
					weapon = item.itemType
				})
				JumpSpeed = 4.5 * Value.Value
				JumpTick = tick() + 2.4
				Direction = Vector3.new(dir.X, 0, dir.Z).Unit
			end
		end
	}
	for _, v in {'stone_dao', 'iron_dao', 'diamond_dao', 'emerald_dao'} do
		LongJumpMethods[v] = LongJumpMethods.wood_dao
	end
	LongJumpMethods.void_axe = LongJumpMethods.jade_hammer
	LongJumpMethods.siege_tnt = LongJumpMethods.tnt
	LongJumpMethods.pirate_gunpowder_barrel = LongJumpMethods.tnt
	
	LongJump = vape.Categories.Blatant:CreateModule({
		Name = 'LongJump',
		Function = function(callback)
			frictionTable.LongJump = callback or nil
			updateVelocity()
			if callback then
				LongJump:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(damageTable)
					if damageTable.entityInstance == lplr.Character and damageTable.fromEntity == lplr.Character and (not damageTable.knockbackMultiplier or not damageTable.knockbackMultiplier.disabled) then
						local knockbackBoost = bedwars.KnockbackUtil.calculateKnockbackVelocity(Vector3.one, 1, {
							vertical = 0,
							horizontal = (damageTable.knockbackMultiplier and damageTable.knockbackMultiplier.horizontal or 1)
						}).Magnitude * 1.1
	
						if knockbackBoost >= JumpSpeed then
							local pos = damageTable.fromPosition and Vector3.new(damageTable.fromPosition.X, damageTable.fromPosition.Y, damageTable.fromPosition.Z) or damageTable.fromEntity and damageTable.fromEntity.PrimaryPart.Position
							if not pos then return end
							local vec = (entitylib.character.RootPart.Position - pos)
							JumpSpeed = knockbackBoost
							JumpTick = tick() + 2.5
							Direction = Vector3.new(vec.X, 0, vec.Z).Unit
						end
					end
				end))
				LongJump:Clean(vapeEvents.GrapplingHookFunctions.Event:Connect(function(dataTable)
					if dataTable.hookFunction == 'PLAYER_IN_TRANSIT' then
						local vec = entitylib.character.RootPart.CFrame.LookVector
						JumpSpeed = 2.5 * Value.Value
						JumpTick = tick() + 2.5
						Direction = Vector3.new(vec.X, 0, vec.Z).Unit
					end
				end))
	
				start = entitylib.isAlive and entitylib.character.RootPart.Position or nil
				LongJump:Clean(runService.PreSimulation:Connect(function(dt)
					local root = entitylib.isAlive and entitylib.character.RootPart or nil
	
					if root and isnetworkowner(root) then
						if JumpTick > tick() then
							root.AssemblyLinearVelocity = Direction * (getSpeed() + ((JumpTick - tick()) > 1.1 and JumpSpeed or 0)) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
							if entitylib.character.Humanoid.FloorMaterial == Enum.Material.Air and not start then
								root.AssemblyLinearVelocity += Vector3.new(0, dt * (workspace.Gravity - 23), 0)
							else
								root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 15, root.AssemblyLinearVelocity.Z)
							end
							start = nil
						else
							if start then
								root.CFrame = CFrame.lookAlong(start, root.CFrame.LookVector)
							end
							root.AssemblyLinearVelocity = Vector3.zero
							JumpSpeed = 0
						end
					else
						start = nil
					end
				end))
	
				if store.hand and LongJumpMethods[store.hand.tool.Name] then
					task.spawn(LongJumpMethods[store.hand.tool.Name], getItem(store.hand.tool.Name), start, (CameraDir.Enabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector)
					return
				end
	
				for i, v in LongJumpMethods do
					local item = getItem(i)
					if item or store.equippedKit == i then
						task.spawn(v, item, start, (CameraDir.Enabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector)
						break
					end
				end
			else
				JumpTick = tick()
				Direction = nil
				JumpSpeed = 0
			end
		end,
		ExtraText = function()
			return 'Heatseeker'
		end,
		Tooltip = 'Lets you jump farther'
	})
	Value = LongJump:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 37,
		Default = 37,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	CameraDir = LongJump:CreateToggle({
		Name = 'Camera Direction'
	})
end)
	
run(function()
	local NoFall
	local Damage
	local Disabled = setmetatable({}, {__mode = 'k'})
	local GroundHit

	if store.cannonFlight == nil then store.cannonFlight = false end
	if store.infinitefly == nil then store.infinitefly = false end

	task.spawn(function()
		local ok, h = pcall(function() return bedwars.Handler:Get('GroundHit') end)
		if ok and h and h.Success then
			GroundHit = h
			return
		end
		local ok2, r = pcall(function()
			return bedwars.Client:Get(remotes.GroundHit or 'GroundHit')
		end)
		if ok2 and r then GroundHit = r.instance or r end
	end)

	local function fireGround(vec)
		if not GroundHit then return end
		pcall(function()
			if type(GroundHit.Fire) == 'function' then
				GroundHit:Fire('SendToServer', nil, vec, workspace:GetServerTimeNow())
			elseif type(GroundHit.SendToServer) == 'function' then
				GroundHit:SendToServer(nil, vec, workspace:GetServerTimeNow())
			elseif type(GroundHit.FireServer) == 'function' then
				GroundHit:FireServer(nil, vec, workspace:GetServerTimeNow())
			end
		end)
	end

	local function disableStates(humanoid)
		if not canDebug or type(getconnections) ~= 'function' then return end
		if not humanoid or Disabled[humanoid] then return end
		Disabled[humanoid] = {}
		for _, v in getconnections(humanoid.StateChanged) do
			pcall(function()
				v:Disable()
				table.insert(Disabled[humanoid], v)
			end)
		end
	end

	local function restoreStates()
		for _, list in Disabled do
			for _, v in list do
				pcall(function() v:Enable() end)
			end
		end
		table.clear(Disabled)
	end

	NoFall = vape.Categories.Blatant:CreateModule({
		Name = 'NoFall',
		Function = function(callback)
			if callback then
				if entitylib.isAlive then
					disableStates(entitylib.character.Humanoid)
				end

				local tracked, lastHit = 0, 0

				NoFall:Clean(runService.PostSimulation:Connect(function()
					if entitylib.isAlive and store.matchState == 1
						and not store.cannonFlight and not store.infinitefly then
						local root = entitylib.character.RootPart
						local velocity = root.AssemblyLinearVelocity

						if tracked < -(45 + (Damage.Value * 0.75)) then
							local cushion = Vector3.new(0, 2.5, 0)
							root.AssemblyLinearVelocity = cushion
							entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
							runService.PreRender:Wait()
							if root.AssemblyLinearVelocity == cushion then
								root.AssemblyLinearVelocity = velocity
							end
							if os.clock() - lastHit >= 0.1 then
								fireGround(Vector3.new(0, tracked, 0))
								lastHit = os.clock()
							end
						end

						tracked = velocity.Y
					else
						tracked = 0
					end
				end))

				NoFall:Clean(entitylib.Events.LocalAdded:Connect(function(ent)
					task.spawn(function()
						if ent.Humanoid and ent.Humanoid:WaitForChild('Animator', 5) then
							task.wait(0.5)
							if canDebug and NoFall.Enabled and not Disabled[ent.Humanoid] then
								disableStates(ent.Humanoid)
							end
						end
					end)
				end))
			else
				restoreStates()
			end
		end,
		Tooltip = 'Prevents taking fall damage.'
	})

	Damage = NoFall:CreateSlider({
		Name = 'Damage',
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = '%',
		Tooltip = 'How much of each fall lands on you, it only starts saving you once you are dropping faster than this lets through'
	})
end)
	
run(function()
	local old
	
	vape.Categories.Blatant:CreateModule({
		Name = 'NoSlowdown',
		Function = function(callback)
			local modifier = bedwars.SprintController:getMovementStatusModifier()
			if callback then
				old = modifier.addModifier
				modifier.addModifier = function(self, tab)
					if tab.moveSpeedMultiplier then
						tab.moveSpeedMultiplier = math.max(tab.moveSpeedMultiplier, 1)
					end
					return old(self, tab)
				end
	
				for i in modifier.modifiers do
					if (i.moveSpeedMultiplier or 1) < 1 then
						modifier:removeModifier(i)
					end
				end
			else
				modifier.addModifier = old
				old = nil
			end
		end,
		Tooltip = 'Prevents slowing down when using items.'
	})
end)
	
run(function()
local TargetPart, Targets, FOV, Distance, HorizontalPrediction, VerticalPrediction, OtherProjectiles, AutoCharge, TargetMode, PingOffset
local UseUmeko, Potions, MiloCheck, AimToggle
local Blacklist, CircleObject
local old
local rayCheck = RaycastParams.new()
rayCheck.FilterType = Enum.RaycastFilterType.Include
local arcCheck = RaycastParams.new()
arcCheck.FilterType = Enum.RaycastFilterType.Exclude
local function refreshFilter()
local map = workspace:FindFirstChild('Map')
if map then
rayCheck.FilterDescendantsInstances = {map}
return true
end
rayCheck.FilterDescendantsInstances = {}
return false
end
local function bowConst()
local bc = bedwars.BowConstantsTable
if type(bc) == 'table' and bc.RelX then return bc end
return {RelX = 0.8, RelY = -0.6, RelZ = 0}
end
local function hasSolver()
return type(prediction) == 'table' and type(prediction.SolveTrajectory) == 'function'
end
local function isHeadshotProjectile(itemType)
return itemType and (itemType:find('headhunter', 1, true) or itemType:find('tactical', 1, true) or store.equippedKit == 'archer')
end
local targetLimbs = {
Torso = {'UpperTorso', 'LowerTorso'},
['Left arm'] = {'LeftUpperArm', 'LeftLowerArm', 'LeftHand'},
['Right arm'] = {'RightUpperArm', 'RightLowerArm', 'RightHand'},
['Left leg'] = {'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot'},
['Right leg'] = {'RightUpperLeg', 'RightLowerLeg', 'RightFoot'}
}
local limbOrder = {'Head', 'Torso', 'Left arm', 'Right arm', 'Left leg', 'Right leg'}
local randomLimb = setmetatable({}, {__mode = 'k'})
local function getTargetPart(ent, mode)
if mode == 'Random' and ent.Character then
local pick = randomLimb[ent.Character]
if not pick or tick() > pick.Clock then
pick = {Value = limbOrder[math.random(1, #limbOrder)], Clock = tick() + 1}
randomLimb[ent.Character] = pick
end
mode = pick.Value
end
if mode == 'Head' then
return (ent.Character and ent.Character:FindFirstChild('Head')) or ent.Head or ent.RootPart
end
local limbs = targetLimbs[mode]
if limbs and ent.Character then
for _, v in limbs do
local part = ent.Character:FindFirstChild(v)
if part then return part end
end
end
return ent.RootPart
end
local function getMouseOrigin()
return inputService.TouchEnabled and gameCamera.ViewportSize / 2 or inputService:GetMouseLocation()
end
local forestHits = {}
local forestHitCount = 0
local forestMaxHits = 5
local function resetForestTracking()
forestHits = {}
forestHitCount = 0
end
local sortmethods = {
Distance = function(a, b)
if not a.Entity or not a.Entity.RootPart then return false end
if not b.Entity or not b.Entity.RootPart then return true end
local selfpos = entitylib.character.RootPart.Position
local distA = (a.Entity.RootPart.Position - selfpos).Magnitude
local distB = (b.Entity.RootPart.Position - selfpos).Magnitude
return distA < distB
end,
Health = function(a, b)
return a.Entity.Health < b.Entity.Health
end,
Forest = function(a, b)
if not a.Entity then return false end
if not b.Entity then return true end
local aHit = forestHits[a.Entity] or false
local bHit = forestHits[b.Entity] or false
if not aHit and bHit then return true end
if aHit and not bHit then return false end
if not a.Entity.RootPart then return false end
if not b.Entity.RootPart then return true end
local selfpos = entitylib.character.RootPart.Position
local distA = (a.Entity.RootPart.Position - selfpos).Magnitude
local distB = (b.Entity.RootPart.Position - selfpos).Magnitude
return distA < distB
end
}
local ProjectileAimbot = vape.Categories.Blatant:CreateModule({
Name = 'ProjectileAimbot',
Function = function(callback)
if callback then
if not hasSolver() then
notif('ProjectileAimbot', 'prediction.SolveTrajectory missing', 8, 'alert')
ProjectileAimbot:Toggle()
return
end
resetForestTracking()
old = bedwars.ProjectileController.calculateImportantLaunchValues
bedwars.ProjectileController.calculateImportantLaunchValues = function(self, projmeta, worldmeta, origin, shootpos)
local ok, res = pcall(function()
if not projmeta then return old(self, projmeta, worldmeta, origin, shootpos) end
local pos = shootpos or self:getLaunchPosition(origin)
if not pos then return old(self, projmeta, worldmeta, origin, shootpos) end
local meta = projmeta.getProjectileMeta and projmeta:getProjectileMeta()
if not meta then return old(self, projmeta, worldmeta, origin, shootpos) end
local projName = ''
if type(projmeta.projectileType) == 'function' then
local okp, n = pcall(projmeta.projectileType, 'arrow')
projName = okp and tostring(n) or ''
elseif type(projmeta.projectile) == 'string' then
projName = projmeta.projectile
end
if projName:find('splash_potion') then
if not Potions.Enabled then return old(self, projmeta, worldmeta, origin, shootpos) end
elseif (not OtherProjectiles.Enabled) and not projName:find('arrow') and not (UseUmeko.Enabled and projName:find('^ninja_chakram')) then
return old(self, projmeta, worldmeta, origin, shootpos)
end
if table.find(Blacklist.ListEnabled or {}, ((projName == 'glue_trap' or projName == 'glue_projectile') and 'gloop' or projName)) then
return old(self, projmeta, worldmeta, origin, shootpos)
end

-- CAITLYN MODE LOGIC
local plr
if TargetMode.Value == 'Caitlyn' then
local Kit = bedwars.Store and bedwars.Store:getState().Kit
local Contract = Kit and Kit.activeContract
local contractTarget = nil

if Contract and Contract.target then
for _, v in entitylib.List do
if v.Player and v.Player.UserId == Contract.target.UserId and v.Targetable and v.RootPart and v.Health > 0 then
if (v.RootPart.Position - pos).Magnitude <= Distance.Value * 3 then
if not Targets.Walls.Enabled or not entitylib.Wallcheck(pos, v.RootPart.Position, true, v) then
contractTarget = v
break
end
end
end
end
end

if contractTarget then
plr = contractTarget
else
plr = entitylib.EntityMouse({
Part = 'RootPart',
Range = FOV.Value,
Players = Targets.Players.Enabled,
NPCs = Targets.NPCs.Enabled,
Wallcheck = Targets.Walls.Enabled,
Origin = pos,
Sort = sortmethods.Distance
})
end
else
plr = entitylib.EntityMouse({
Part = 'RootPart',
Range = FOV.Value,
Players = Targets.Players.Enabled,
NPCs = Targets.NPCs.Enabled,
Wallcheck = Targets.Walls.Enabled,
Origin = pos,
Sort = sortmethods[TargetMode.Value]
})
end

if not plr or not plr.Character or not plr.RootPart then
return old(self, projmeta, worldmeta, origin, shootpos)
end
local partName = TargetPart.Value == 'Dynamic' and (isHeadshotProjectile(store.hand and store.hand.tool and store.hand.tool.Name) and 'Head' or 'RootPart') or TargetPart.Value
local aimPart = getTargetPart(plr, partName)
if not aimPart then return old(self, projmeta, worldmeta, origin, shootpos) end
local lifetime = meta.predictionLifetimeSec or meta.lifetimeSec or 3
local gravity = (meta.gravitationalAcceleration or 196.2) * (projmeta.gravityMultiplier or 1)
local projSpeed = (meta.launchVelocity or 100) * (projmeta.velocityMultiplier or 1)
local offsetpos = pos + (projName == 'owl_projectile' and Vector3.zero or (projmeta.fromPositionOffset or Vector3.zero))
local playerGravity = workspace.Gravity
local balloons = plr.Character:GetAttribute('InflatedBalloons')
if balloons and balloons > 0 then
playerGravity = workspace.Gravity * (1 - (balloons >= 4 and 1.2 or balloons >= 3 and 1 or 0.975))
end
if plr.Character.PrimaryPart and plr.Character.PrimaryPart:FindFirstChild('rbxassetid://8200754399') then
playerGravity = 6
end
if plr.Player and plr.Player:GetAttribute('IsOwlTarget') then
for _, owl in collectionService:GetTagged('Owl') do
if owl:GetAttribute('Target') == plr.Player.UserId and owl:GetAttribute('Status') == 2 then
playerGravity = 0
end
end
end
local bc = bowConst()
local rel = projName == 'owl_projectile' and Vector3.zero or Vector3.new(bc.RelX, bc.RelY, bc.RelZ)
local newlook = CFrame.new(offsetpos, aimPart.Position) * CFrame.new(rel)
refreshFilter()
local targetVel = aimPart.AssemblyLinearVelocity
local predictedVel = Vector3.new(
targetVel.X * HorizontalPrediction.Value,
targetVel.Y * VerticalPrediction.Value,
targetVel.Z * HorizontalPrediction.Value
)
local pingSec = PingOffset.Value / 1000
local targetPos = aimPart.Position + (targetVel * pingSec)
local calc, _, travel = prediction.SolveTrajectory(
newlook.p, projSpeed * (AimToggle.Enabled and 1 or (projmeta.velocityMultiplier or 1)), gravity, targetPos,
projName == 'telepearl' and Vector3.zero or predictedVel,
playerGravity, plr.HipHeight, plr.Jumping and 42.6 or nil, rayCheck,
plr.Humanoid.FloorMaterial == Enum.Material.Air or math.abs(targetVel.Y) > 0.01,
plr.RootPart.Position, plr.RootPart, nil, true
)
if not calc or not travel or travel > lifetime then return old(self, projmeta, worldmeta, origin, shootpos) end
if Targets.Walls.Enabled and travel then
local ignore = {gameCamera, lplr.Character}
for _, e in entitylib.List do
if e.Character then table.insert(ignore, e.Character) end
end
arcCheck.FilterDescendantsInstances = ignore
if not prediction.IsTrajectoryClear(newlook.p, calc - newlook.p, gravity, travel, arcCheck) then
return old(self, projmeta, worldmeta, origin, shootpos)
end
end
store.hitchance.ProjectileAimbot = {Value = 1, Clock = tick()}
targetinfo.Targets[plr] = os.clock() + 1
return {
initialVelocity = CFrame.new(newlook.Position, calc).LookVector * projSpeed,
positionFrom = offsetpos,
deltaT = lifetime,
gravitationalAcceleration = gravity,
drawDurationSeconds = AutoCharge.Enabled and (projmeta.drawDurationSeconds or meta.maxStrengthChargeSec or 1) or (projmeta.drawDurationSeconds or 0)
}
end)
if ok then return res end
return old(self, projmeta, worldmeta, origin, shootpos)
end
ProjectileAimbot:Clean(vapeEvents.EntityDamageEvent.Event:Connect(function(dmg)
if dmg.fromEntity == lplr.Character and dmg.entityInstance then
local targetEnt = nil
for _, ent in entitylib.List do
if ent.Character == dmg.entityInstance then
targetEnt = ent
break
end
end
if targetEnt and not forestHits[targetEnt] then
forestHits[targetEnt] = true
forestHitCount += 1
if forestHitCount >= forestMaxHits then
resetForestTracking()
end
end
end
end))
else
if old then
bedwars.ProjectileController.calculateImportantLaunchValues = old
old = nil
end
resetForestTracking()
end
end,
Tooltip = 'Silently adjusts your aim towards the enemy'
})
Targets = ProjectileAimbot:CreateTargets({Players = true, Walls = true})
local methods = {'Distance', 'Health', 'Forest', 'Caitlyn'}
for i in sortmethods do
if not table.find(methods, i) then table.insert(methods, i) end
end
TargetPart = ProjectileAimbot:CreateDropdown({Name = 'Part', List = {'RootPart', 'Head', 'Torso', 'Left arm', 'Right arm', 'Left leg', 'Right leg', 'Random', 'Dynamic'}, Tooltip = 'Dynamic aims at the head with headshot-capable bows, including tactical bows and Archer, and at the body with everything else'})
FOV = ProjectileAimbot:CreateSlider({Name = 'FOV', Min = 1, Max = 1000, Default = 1000, Function = function(val) if CircleObject then CircleObject.Radius = val end end})
Distance = ProjectileAimbot:CreateSlider({Name = 'Distance', Min = 1, Max = 334, Default = 334, Suffix = function(val) return val == 1 and 'block' or 'blocks' end, Tooltip = 'Maximum enemy distance from you (in blocks)'})
ProjectileAimbot:CreateToggle({
Name = 'Range Circle',
Function = function(callback)
if callback then
CircleObject = Drawing.new('Circle')
CircleObject.Filled = CircleFilled.Enabled
CircleObject.Color = Color3.fromHSV(CircleColor.Hue, CircleColor.Sat, CircleColor.Value)
CircleObject.Position = getMouseOrigin()
CircleObject.Radius = FOV.Value
CircleObject.NumSides = 100
CircleObject.Thickness = CircleThickness.Value
CircleObject.Transparency = 1 - CircleTransparency.Value
CircleObject.Visible = ProjectileAimbot.Enabled
ProjectileAimbot:Clean(runService.RenderStepped:Connect(function()
if CircleObject and CircleObject.Visible then
CircleObject.Position = getMouseOrigin()
CircleObject.Radius = FOV.Value
end
end))
else
pcall(function() CircleObject.Visible = false; CircleObject:Remove() end)
CircleObject = nil
end
CircleColor.Object.Visible = callback
CircleTransparency.Object.Visible = callback
CircleThickness.Object.Visible = callback
CircleFilled.Object.Visible = callback
end
})
CircleColor = ProjectileAimbot:CreateColorSlider({Name = 'Circle Color', Function = function(h, s, v) if CircleObject then CircleObject.Color = Color3.fromHSV(h, s, v) end end, Darker = true, Visible = false})
CircleTransparency = ProjectileAimbot:CreateSlider({Name = 'Transparency', Min = 0, Max = 1, Decimal = 10, Function = function(val) if CircleObject then CircleObject.Transparency = 1 - val end end, Darker = true, Default = 0.5, Visible = false})
CircleThickness = ProjectileAimbot:CreateSlider({Name = 'Thickness', Min = 1, Max = 10, Decimal = 10, Function = function(val) if CircleObject then CircleObject.Thickness = val end end, Darker = true, Default = 1, Visible = false, Tooltip = 'How wide the circle outline is, has no effect while Circle Filled is on'})
CircleFilled = ProjectileAimbot:CreateToggle({Name = 'Circle Filled', Function = function(callback) if CircleObject then CircleObject.Filled = callback end end, Darker = true, Visible = false})
HorizontalPrediction = ProjectileAimbot:CreateSlider({Name = 'Horizontal Prediction', Min = 0, Max = 5, Default = 0.97, Decimal = 100})
VerticalPrediction = ProjectileAimbot:CreateSlider({Name = 'Vertical Prediction', Min = 0, Max = 5, Default = 0.97, Decimal = 100})
OtherProjectiles = ProjectileAimbot:CreateToggle({Name = 'Other Projectiles', Default = true, Tooltip = 'Aims everything that is not an arrow or a splash potion'})
UseUmeko = ProjectileAimbot:CreateToggle({Name = 'Use umeko', Tooltip = "Aims umeko's chakram even with Other Projectiles off"})
Potions = ProjectileAimbot:CreateToggle({Name = 'Shoot pots', Default = true, Tooltip = 'Aims heal, poison and sleep splash potions, separate from Other Projectiles'})
Blacklist = ProjectileAimbot:CreateTextList({Name = 'Blacklist', Default = {'telepearl'}})
MiloCheck = ProjectileAimbot:CreateToggle({Name = 'Milo check', Default = true, Tooltip = 'Skips Milo players while they are disguised as a block'})
AutoCharge = ProjectileAimbot:CreateToggle({Name = 'Auto Charge', Default = false, Tooltip = 'Fully charges your bow, allowing your projectile to deal more damage'})
AimToggle = ProjectileAimbot:CreateToggle({Name = 'Aim change', Default = true, Tooltip = 'Changes your trajectory to match charge percentage.'})
PingOffset = ProjectileAimbot:CreateSlider({Name = 'Ping Offset', Min = 0, Max = 200, Default = 0, Suffix = 'ms', Tooltip = 'Compensates for server latency by predicting target position further ahead'})
TargetMode = ProjectileAimbot:CreateDropdown({
Name = 'Target Mode', 
List = methods, 
Default = 'Distance', 
Function = function(val) 
notif('ProjectileAimbot', 'Target Mode: ' .. val, 2) 
end, 
Tooltip = 'Distance - closest target\nHealth - lowest HP target\nForest - targets players you havent hit yet, resets after 5 hits\nCaitlyn - targets contract, falls back to nearest if contract is dead'
})
end)

run(function()
local ProjectileAura
local Targets
local Range
local List
local rayCheck = RaycastParams.new()
rayCheck.FilterType = Enum.RaycastFilterType.Include
local projectileRemote = {InvokeServer = function() end}
local FireDelays = {}
task.spawn(function()
	projectileRemote = bedwars.Client:Get(remotes.FireProjectile).instance
end)

local function getAmmo(check)
	for _, item in store.inventory.inventory.items do
		if check.ammoItemTypes and table.find(check.ammoItemTypes, item.itemType) then
			return item.itemType
		end
	end
end

local function getProjectiles()
	local items = {}
	for _, item in store.inventory.inventory.items do
		local proj = itemMeta(item.itemType).projectileSource
		local ammo = proj and getAmmo(proj)
		if ammo and table.find(List.ListEnabled, ammo) then
			table.insert(items, {
				item,
				ammo,
				proj.projectileType(ammo),
				proj
			})
		end
	end
	return items
end

ProjectileAura = vape.Categories.Blatant:CreateModule({
	Name = 'ProjectileAura',
	Function = function(callback)
		if callback then
			repeat
				if (workspace:GetServerTimeNow() - bedwars.SwordController.lastAttack) > 0.5 then
					local ent = entitylib.EntityPosition({
						Part = 'RootPart',
						Range = Range.Value,
						Players = Targets.Players.Enabled,
						NPCs = Targets.NPCs.Enabled,
						Wallcheck = Targets.Walls.Enabled
					})

					if ent then
						local pos = entitylib.character.RootPart.Position
						for _, data in getProjectiles() do
							local item, ammo, projectile, itemMeta = unpack(data)
							if (FireDelays[item.itemType] or 0) < tick() then
								rayCheck.FilterDescendantsInstances = {workspace.Map}
								local meta = bedwars.ProjectileMeta and bedwars.ProjectileMeta[projectile]
					if not meta then continue end
								local projSpeed, gravity = meta.launchVelocity, meta.gravitationalAcceleration or 196.2
								local calc = prediction.SolveTrajectory(pos, projSpeed, gravity, ent.RootPart.Position, ent.RootPart.Velocity, workspace.Gravity, ent.HipHeight, ent.Jumping and 42.6 or nil, rayCheck)
								if calc then
									targetinfo.Targets[ent] = tick() + 1
									local switched = switchItem(item.tool)

									task.spawn(function()
										local dir, id = CFrame.lookAt(pos, calc).LookVector, httpService:GenerateGUID(true)
										local shootPosition = (CFrame.new(pos, calc) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX, -bedwars.BowConstantsTable.RelY, -bedwars.BowConstantsTable.RelZ))).Position
										bedwars.ProjectileController:createLocalProjectile(meta, ammo, projectile, shootPosition, id, dir * projSpeed, {drawDurationSeconds = 1})
										local res = projectileRemote:InvokeServer(item.tool, ammo, projectile, shootPosition, pos, dir * projSpeed, id, {drawDurationSeconds = 1, shotId = httpService:GenerateGUID(false)}, workspace:GetServerTimeNow() - 0.045)
										if not res then
											FireDelays[item.itemType] = tick()
										else
											local shoot = itemMeta and itemMeta.launchSound
											shoot = shoot and shoot[math.random(1, #shoot)] or nil
											if shoot then
												bedwars.AudioManager:playAudio(shoot)
											end
										end
									end)

									FireDelays[item.itemType] = tick() + itemMeta.fireDelaySec
									if switched then
										task.wait(0.05)
									end
								end
							end
						end
					end
				end
				task.wait(0.1)
			until not ProjectileAura.Enabled
		end
	end,
	Tooltip = 'Shoots people around you'
})
Targets = ProjectileAura:CreateTargets({
	Players = true,
	Walls = true
})
List = ProjectileAura:CreateTextList({
	Name = 'Projectiles',
	Default = {'arrow', 'snowball'}
})
Range = ProjectileAura:CreateSlider({
	Name = 'Range',
	Min = 1,
	Max = 50,
	Default = 50,
	Suffix = function(val)
		return val == 1 and 'stud' or 'studs'
	end
})
end)

	
run(function()
    -- Speed : CATVAPE port (Blatant / Legit)
    local Speed, Mode, Value, WallCheck, AutoJump, AlwaysJump
    local Modifier = {}
    local rayCheck = RaycastParams.new()
    rayCheck.RespectCanCollide = true
    Speed = vape.Categories.Blatant:CreateModule({
        Name = 'Speed',
        Function = function(callback)
            local blatant = callback and Mode.Value == 'Blatant'
            frictionTable.Speed = blatant or nil
            updateVelocity()
            pcall(function()
                debug.setconstant(bedwars.WindWalkerController.updateSpeed, 7, blatant and 'constantSpeedMultiplier' or 'moveSpeedMultiplier')
            end)
            pcall(function()
                bedwars.StatefulEntityKnockbackController.lastImpulseTime = blatant and math.huge or time()
            end)
            if callback then
                if not blatant then
                    Modifier.moveSpeedMultiplier = Value.Value / 20
                    local ok, handle = pcall(function()
                        return bedwars.SprintController:getMovementStatusModifier():addModifier(Modifier)
                    end)
                    if ok and handle then
                        Speed:Clean(function() pcall(function() handle:Destroy() end) end)
                    end
                end
                Speed:Clean(runService.PreSimulation:Connect(function(dt)
                    if blatant then
                        pcall(function() bedwars.StatefulEntityKnockbackController.lastImpulseTime = math.huge end)
                    end
                    if entitylib.isAlive and not (vape.Modules.Fly and vape.Modules.Fly.Enabled) and not (vape.Modules.InfiniteFly and vape.Modules.InfiniteFly.Enabled) and not (vape.Modules.LongJump and vape.Modules.LongJump.Enabled) and (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then
                        local state = entitylib.character.Humanoid:GetState()
                        if state == Enum.HumanoidStateType.Climbing then return end
                        local moveDirection = AntiFallDirection or entitylib.character.Humanoid.MoveDirection
                        if blatant then
                            local root, velo = entitylib.character.RootPart, getSpeed()
                            local destination = moveDirection * math.max(Value.Value - velo, 0) * dt
                            if WallCheck.Enabled then
                                rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
                                rayCheck.CollisionGroup = root.CollisionGroup
                                local ray = workspace:Raycast(root.Position, destination, rayCheck)
                                if ray then destination = (ray.Position + ray.Normal) - root.Position end
                            end
                            root.CFrame += destination
                            root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
                        end
                        if AutoJump.Enabled and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed) and moveDirection ~= Vector3.zero and (Attacking or AlwaysJump.Enabled) then
                            entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                        end
                    end
                end))
            end
        end,
        ExtraText = function() return Mode.Value end,
        Tooltip = 'Increases your movement with various methods.'
    })
    Mode = Speed:CreateDropdown({
        Name = 'Mode', List = {'Blatant', 'Legit'}, Default = 'Blatant',
        Function = function(val)
            if WallCheck.Object then WallCheck.Object.Visible = val == 'Blatant' end
            if Speed.Enabled then Speed:Toggle() Speed:Toggle() end
        end,
        Tooltip = 'Blatant - Heatseeker, moves your root forward every frame\nLegit - Raises your walkspeed through the games own speed system'
    })
    Value = Speed:CreateSlider({
        Name = 'Speed', Min = 1, Max = 23, Default = 22,
        Suffix = function(v) return v == 1 and 'stud' or 'studs' end,
        Function = function(val)
            if Speed.Enabled and Mode.Value == 'Legit' then
                Modifier.moveSpeedMultiplier = val / 20
                pcall(function() bedwars.SprintController:getMovementStatusModifier():updateModifiers() end)
            end
        end
    })
    WallCheck = Speed:CreateToggle({Name = 'Wall Check', Default = true})
    AutoJump = Speed:CreateToggle({Name = 'AutoJump', Function = function(call) AlwaysJump.Object.Visible = call end})
    AlwaysJump = Speed:CreateToggle({Name = 'Always Jump', Visible = false, Darker = true})
end)
-- [patch] A3b Speed legacy tail : dangling legacy block removed (62 lines)
run(function()
	local BedESP
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local function Added(bed)
		if not BedESP.Enabled then return end
		local BedFolder = Instance.new('Folder')
		BedFolder.Parent = Folder
		Reference[bed] = BedFolder
		local parts = bed:GetChildren()
		table.sort(parts, function(a, b)
			return a.Name > b.Name
		end)
	
		for _, part in parts do
			if part:IsA('BasePart') and part.Name ~= 'Blanket' then
				local handle = Instance.new('BoxHandleAdornment')
				handle.Size = part.Size + Vector3.new(.01, .01, .01)
				handle.AlwaysOnTop = true
				handle.ZIndex = 2
				handle.Visible = true
				handle.Adornee = part
				handle.Color3 = part.Color
				if part.Name == 'Legs' then
					handle.Color3 = Color3.fromRGB(167, 112, 64)
					handle.Size = part.Size + Vector3.new(.01, -1, .01)
					handle.CFrame = CFrame.new(0, -0.4, 0)
					handle.ZIndex = 0
				end
				handle.Parent = BedFolder
			end
		end
	
		table.clear(parts)
	end
	
	BedESP = vape.Categories.Render:CreateModule({
		Name = 'BedESP',
		Function = function(callback)
			if callback then
				BedESP:Clean(collectionService:GetInstanceAddedSignal('bed'):Connect(function(bed)
					task.delay(0.2, Added, bed)
				end))
							BedESP:Clean(collectionService:GetInstanceRemovedSignal('bed'):Connect(function(bed)
				if Reference[bed] then
					Reference[bed]:Destroy()
					Reference[bed] = nil
				end
			end))
			BedESP:Clean(function()
				Folder:ClearAllChildren()
				table.clear(Reference)
			end)
				for _, bed in collectionService:GetTagged('bed') do
					Added(bed)
				end
			else
				Folder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'Render Beds through walls'
	})
end)
	
run(function()
	local Health
	
	Health = vape.Categories.Render:CreateModule({
		Name = 'Health',
		Function = function(callback)
			if callback then
				local label = Instance.new('TextLabel')
				label.Size = UDim2.fromOffset(100, 20)
				label.Position = UDim2.new(0.5, 6, 0.5, 30)
				label.BackgroundTransparency = 1
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Text = entitylib.isAlive and math.round(lplr.Character:GetAttribute('Health'))..' ❤️' or ''
				label.TextColor3 = entitylib.isAlive and Color3.fromHSV((lplr.Character:GetAttribute('Health') / lplr.Character:GetAttribute('MaxHealth')) / 2.8, 0.86, 1) or Color3.new()
				label.TextSize = 18
				label.Font = Enum.Font.Arial
				label.Parent = vape.gui
				Health:Clean(label)
				Health:Clean(vapeEvents.AttributeChanged.Event:Connect(function()
					label.Text = entitylib.isAlive and math.round(lplr.Character:GetAttribute('Health'))..' ❤️' or ''
					label.TextColor3 = entitylib.isAlive and Color3.fromHSV((lplr.Character:GetAttribute('Health') / lplr.Character:GetAttribute('MaxHealth')) / 2.8, 0.86, 1) or Color3.new()
				end))
			end
		end,
		Tooltip = 'Displays your health in the center of your screen.'
	})
end)
	
run(function()
    -- =========================================================
    -- [1] 設定・定数定義
    -- =========================================================
    local RESOURCE_CONFIG = {
        { name = "Iron",    key = "iron",    color = Color3.fromRGB(200, 200, 200) },
        { name = "Gold",    key = "gold",    color = Color3.fromRGB(255, 215, 0)   },
        { name = "Diamond", key = "diamond", color = Color3.fromRGB(85, 200, 255)  },
        { name = "Emerald", key = "emerald", color = Color3.fromRGB(0, 255, 100)   }
    }

    local EQUIPMENT_SLOTS = {'Hand', 'Helmet', 'Chestplate', 'Boots', 'Kit'}
    local Strings, Sizes, Reference = {}, {}, {}
    local Folder = Instance.new('Folder')
    Folder.Parent = vape.gui
    local methodused

    -- =========================================================
    -- [2] リソース集計ロジック (ShowThemResource参考)
    -- =========================================================
    local function countPlayerResources(plr)
        local counts = { Iron = 0, Gold = 0, Diamond = 0, Emerald = 0 }
        if not plr then return counts end

        -- インベントリ参照
        local invFolder = replicatedStorage:FindFirstChild("Inventories")
        if invFolder then
            local plrFolder = invFolder:FindFirstChild(plr.Name)
            if plrFolder then
                for _, item in plrFolder:GetChildren() do
                    local lowerName = item.Name:lower()
                    local amount = item:GetAttribute("Amount") or 1
                    for _, res in RESOURCE_CONFIG do
                        if lowerName == res.key or lowerName:find(res.key, 1, true) then
                            counts[res.name] += amount
                            break
                        end
                    end
                end
            end
        end

        -- チェスト参照
        for _, chest in collectionService:GetTagged("chest") do
            if chest:GetAttribute("PlacedByUserId") == plr.UserId then
                local chestVal = chest:FindFirstChild("ChestFolderValue")
                local chestFolder = chestVal and chestVal.Value
                if chestFolder and chestFolder:IsA("Folder") then
                    for _, item in chestFolder:GetChildren() do
                        local lowerName = item.Name:lower()
                        local amount = item:GetAttribute("Amount") or 1
                        for _, res in RESOURCE_CONFIG do
                            if lowerName == res.key or lowerName:find(res.key, 1, true) then
                                counts[res.name] += amount
                                break
                            end
                        end
                    end
                end
            end
        end
        return counts
    end

    -- =========================================================
    -- [3] Normalモード用: リソースアイコンUI管理
    -- =========================================================
    local function removeResourceIcons(nametag)
        for _, child in nametag:GetChildren() do
            if child.Name:match("^ResIcon_") or child.Name:match("^ResText_") then
                child:Destroy()
            end
        end
    end

    local function updateResourceIcons(ent, nametag, baseWidth)
        if not DisplayResource or not DisplayResource.Enabled or not ent.Player then
            removeResourceIcons(nametag)
            return
        end

        local counts = countPlayerResources(ent.Player)
        local offsetX = baseWidth + 6
        local hasResource = false

        for _, res in RESOURCE_CONFIG do
            local count = counts[res.name]
            if count > 0 then
                hasResource = true
                local iconId = "ResIcon_" .. res.name
                local textId = "ResText_" .. res.name

                local icon = nametag:FindFirstChild(iconId)
                local text = nametag:FindFirstChild(textId)

                if not icon then
                    icon = Instance.new("ImageLabel")
                    icon.Name = iconId
                    icon.Size = UDim2.fromOffset(16, 16)
                    icon.BackgroundTransparency = 1
                    icon.Image = bedwars.getIcon and bedwars.getIcon({ itemType = res.key }, true) or ""
                    icon.Parent = nametag
                end
                if not text then
                    text = Instance.new("TextLabel")
                    text.Name = textId
                    text.Size = UDim2.fromOffset(30, 16)
                    text.BackgroundTransparency = 1
                    text.TextColor3 = res.color
                    text.TextSize = 12
                    text.Font = Enum.Font.GothamBold
                    text.TextXAlignment = Enum.TextXAlignment.Left
                    text.TextStrokeTransparency = 0.5
                    text.Parent = nametag
                end

                icon.Position = UDim2.fromOffset(offsetX, 2)
                text.Position = UDim2.fromOffset(offsetX + 18, 2)
                text.Text = tostring(count)
                offsetX += 46
            else
                local icon = nametag:FindFirstChild("ResIcon_" .. res.name)
                local text = nametag:FindFirstChild("ResText_" .. res.name)
                if icon then icon:Destroy() end
                if text then text:Destroy() end
            end
        end

        if not hasResource then removeResourceIcons(nametag) end
    end

    -- =========================================================
    -- [4] Drawingモード用: リソーステキスト生成
    -- =========================================================
    local function getResourceDrawingText(ent)
        if not DisplayResource or not DisplayResource.Enabled or not ent.Player then return "" end
        local counts = countPlayerResources(ent.Player)
        local parts = {}
        for _, res in RESOURCE_CONFIG do
            if counts[res.name] > 0 then
                table.insert(parts, string.format("%s:%d", res.key:sub(1, 2):upper(), counts[res.name]))
            end
        end
        return #parts > 0 and " [" .. table.concat(parts, " ") .. "]" or ""
    end

    -- =========================================================
    -- [5] 既存機能ヘルパー (Kit / Enchant / Equipment)
    -- =========================================================
    local function getKitMeta(player)
        local kit = player:GetAttribute('PlayingAsKits') or player:GetAttribute('PlayingAsKit') or 'none'
        local km = bedwars.BedwarsKitMeta or {}
        return km[kit] or km.none or {name = kit, renderImage = ''}, kit
    end

    local function getEnchantImages(player)
        local images = {}
        local ok, hud = pcall(function()
            return player.PlayerGui:WaitForChild('StatusEffectHudScreen', 0.1):WaitForChild('StatusEffectHud', 0.1)
        end)
        if not ok or not hud then return images end
        for _, child in hud:GetChildren() do
            if child:IsA('ImageLabel') and child.Image ~= '' then
                table.insert(images, child.Image)
            end
        end
        return images
    end

    local function updateKitIcon(ent, nametag)
        if not KitDisplay.Enabled or not ent.Player then return end
        local kitMeta = getKitMeta(ent.Player)
        local icon = nametag:FindFirstChild('KitDisplayIcon') or Instance.new('ImageLabel')
        icon.Name = 'KitDisplayIcon'
        icon.Size = UDim2.fromOffset(24, 24)
        icon.Position = UDim2.new(1, 4, 0, -4)
        icon.BackgroundTransparency = 1
        icon.Image = (kitMeta and kitMeta.renderImage) or ''
        icon.Parent = nametag
    end

    local function removeKitIcon(nametag)
        local icon = nametag:FindFirstChild('KitDisplayIcon')
        if icon then icon:Destroy() end
    end

    local function getKitText(ent)
        if not KitDisplay.Enabled or not ent.Player then return '' end
        local _, kit = getKitMeta(ent.Player)
        if not kit or kit == 'none' or kit == '' then return '' end
        return ' <' .. kit:gsub('_', ' ') .. '>'
    end

    local function updateEnchantIcons(ent, nametag)
        if not EnchantDisplay.Enabled or not ent.Player then return end
        for _, child in nametag:GetChildren() do
            if child.Name:sub(1, 12) == 'EnchantIcon_' then child:Destroy() end
        end
        local images = getEnchantImages(ent.Player)
        for i, img in images do
            local icon = Instance.new('ImageLabel')
            icon.Name = 'EnchantIcon_' .. i
            icon.Size = UDim2.fromOffset(20, 20)
            icon.Position = UDim2.fromOffset((i - 1) * 22, nametag.AbsoluteSize.Y + 2)
            icon.BackgroundTransparency = 1
            icon.Image = img
            icon.Parent = nametag
        end
    end

    local function removeEnchantIcons(nametag)
        for _, child in nametag:GetChildren() do
            if child.Name:sub(1, 12) == 'EnchantIcon_' then child:Destroy() end
        end
    end

    local function getEnchantText(ent)
        if not EnchantDisplay.Enabled or not ent.Player then return '' end
        local count = #getEnchantImages(ent.Player)
        return count > 0 and ' [E:' .. count .. ']' or ''
    end

    local function updateEquipmentIcons(ent, nametag)
        if not Equipment.Enabled or not ent.Player then return end
        local _, kit = getKitMeta(ent.Player)
        local inventory = store.inventories[ent.Player]
        if not inventory then return end
        nametag.Hand.Image = bedwars.getIcon(inventory.hand or {itemType = ''}, true)
                local function armorAt(slot)
            for _, v in (inventory.armor or {}) do
                if type(v) == 'table' and v.itemType then
                    local m = itemMeta(v.itemType)
                    if m.armor and m.armor.slot == slot then return v end
                end
            end
            return {itemType = ''}
        end
        nametag.Helmet.Image = bedwars.getIcon(armorAt(0), true)
        nametag.Chestplate.Image = bedwars.getIcon(armorAt(1), true)
        nametag.Boots.Image = bedwars.getIcon(armorAt(2), true)
        nametag.Kit.Image = kit and kit ~= 'none' and bedwars.BedwarsKitMeta and bedwars.BedwarsKitMeta[kit] and bedwars.BedwarsKitMeta[kit].renderImage or ''
    end

    local function getEquipmentText(ent)
        if not Equipment.Enabled or not ent.Player then return '' end
        local inventory = store.inventories[ent.Player]
        if not inventory then return '' end
        local _, kit = getKitMeta(ent.Player)
        local parts = {}
        if inventory.hand and inventory.hand.itemType ~= '' then table.insert(parts, inventory.hand.itemType) end
        if kit and kit ~= 'none' then table.insert(parts, kit) end
        return #parts > 0 and (' [' .. table.concat(parts, '|') .. ']') or ''
    end

    -- =========================================================
    -- [6] NameTags コアロジック (Added / Removed / Updated / Loop)
    -- =========================================================
    local Added = {
        Normal = function(ent)
            if not Targets.Players.Enabled and ent.Player then return end
            if not Targets.NPCs.Enabled and ent.NPC then return end
            if Teammates.Enabled and (not ent.Targetable) and (not ent.Friend) then return end

            local nametag = Instance.new('TextLabel')
            Strings[ent] = ent.Player and whitelist:tag(ent.Player, true, true) .. (DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name

            if Health.Enabled then
                local hColor = Color3.fromHSV(math.clamp(ent.Health / ent.MaxHealth, 0, 1) / 2.5, 0.89, 0.75)
                Strings[ent] = Strings[ent] .. ' <font color="rgb(' .. math.floor(hColor.R*255) .. ',' .. math.floor(hColor.G*255) .. ',' .. math.floor(hColor.B*255) .. ')">' .. math.round(ent.Health) .. '</font>'
            end
            if Distance.Enabled then
                Strings[ent] = '<font color="rgb(85,255,85)">[</font><font color="rgb(255,255,255)">%s</font><font color="rgb(85,255,85)">]</font> ' .. Strings[ent]
            end

            if Equipment.Enabled and ent.Player then
                for i, slot in EQUIPMENT_SLOTS do
                    local icon = Instance.new('ImageLabel')
                    icon.Name = slot
                    icon.Size = UDim2.fromOffset(30, 30)
                    icon.Position = UDim2.fromOffset(-60 + (i * 30), -30)
                    icon.BackgroundTransparency = 1
                    icon.Image = ''
                    icon.Parent = nametag
                end
                updateEquipmentIcons(ent, nametag)
            end

            nametag.TextSize = 14 * Scale.Value
            nametag.FontFace = FontOption.Value
            local size = getfontsize(removeTags(Strings[ent]), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
            nametag.Name = ent.Player and ent.Player.Name or ent.Character.Name
            nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
            nametag.AnchorPoint = Vector2.new(0.5, 1)
            nametag.BackgroundColor3 = Color3.new()
            nametag.BackgroundTransparency = Background.Value
            nametag.BorderSizePixel = 0
            nametag.Visible = false
            nametag.Text = Strings[ent]
            nametag.TextColor3 = entitylib.getEntityColor(ent) or Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
            nametag.RichText = true
            nametag.Parent = Folder
            Reference[ent] = nametag

            if KitDisplay.Enabled and ent.Player then updateKitIcon(ent, nametag) end
            if EnchantDisplay.Enabled and ent.Player then updateEnchantIcons(ent, nametag) end
            updateResourceIcons(ent, nametag, size.X + 8)
        end,

        Drawing = function(ent)
            if not Targets.Players.Enabled and ent.Player then return end
            if not Targets.NPCs.Enabled and ent.NPC then return end
            if Teammates.Enabled and (not ent.Targetable) and (not ent.Friend) then return end

            local nametag = {}
            nametag.BG = Drawing.new('Square')
            nametag.BG.Filled = true
            nametag.BG.Transparency = 1 - Background.Value
            nametag.BG.Color = Color3.new()
            nametag.BG.ZIndex = 1

            nametag.Text = Drawing.new('Text')
            nametag.Text.Size = 15 * Scale.Value
            nametag.Text.Font = 0
            nametag.Text.ZIndex = 2

            Strings[ent] = ent.Player and whitelist:tag(ent.Player, true) .. (DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
            if Health.Enabled then Strings[ent] = Strings[ent] .. ' ' .. math.round(ent.Health) end
            if Equipment.Enabled then Strings[ent] = Strings[ent] .. getEquipmentText(ent) end
            if KitDisplay.Enabled then Strings[ent] = Strings[ent] .. getKitText(ent) end
            if EnchantDisplay.Enabled then Strings[ent] = Strings[ent] .. getEnchantText(ent) end
            Strings[ent] = Strings[ent] .. getResourceDrawingText(ent)

            if Distance.Enabled then
                Strings[ent] = '[%s] ' .. Strings[ent]
                nametag.Text.Text = entitylib.isAlive and string.format(Strings[ent], math.floor((entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude)) or string.format(Strings[ent], 0)
            else
                nametag.Text.Text = Strings[ent]
            end

            nametag.Text.Color = entitylib.getEntityColor(ent) or Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
            nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
            Reference[ent] = nametag
        end
    }

    local Removed = {
        Normal = function(ent)
            local v = Reference[ent]
            if v then Reference[ent], Strings[ent], Sizes[ent] = nil, nil, nil; v:Destroy() end
        end,
        Drawing = function(ent)
            local v = Reference[ent]
            if v then
                Reference[ent], Strings[ent], Sizes[ent] = nil, nil, nil
                for _, obj in v do pcall(function() obj.Visible = false; obj:Remove() end) end
            end
        end
    }

    local Updated = {
        Normal = function(ent)
            local nametag = Reference[ent]
            if not nametag then return end
            Sizes[ent] = nil

            Strings[ent] = ent.Player and whitelist:tag(ent.Player, true, true) .. (DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
            if Health.Enabled then
                local hColor = Color3.fromHSV(math.clamp(ent.Health / ent.MaxHealth, 0, 1) / 2.5, 0.89, 0.75)
                Strings[ent] = Strings[ent] .. ' <font color="rgb(' .. math.floor(hColor.R*255) .. ',' .. math.floor(hColor.G*255) .. ',' .. math.floor(hColor.B*255) .. ')">' .. math.round(ent.Health) .. '</font>'
            end
            if Distance.Enabled then
                Strings[ent] = '<font color="rgb(85,255,85)">[</font><font color="rgb(255,255,255)">%s</font><font color="rgb(85,255,85)">]</font> ' .. Strings[ent]
            end

            if Equipment.Enabled and ent.Player then
                if not nametag:FindFirstChild('Hand') then
                    for i, slot in EQUIPMENT_SLOTS do
                        local icon = Instance.new('ImageLabel')
                        icon.Name = slot; icon.Size = UDim2.fromOffset(30, 30)
                        icon.Position = UDim2.fromOffset(-60 + (i * 30), -30)
                        icon.BackgroundTransparency = 1; icon.Image = ''; icon.Parent = nametag
                    end
                end
                updateEquipmentIcons(ent, nametag)
            elseif not Equipment.Enabled and ent.Player then
                for _, slot in EQUIPMENT_SLOTS do local ic = nametag:FindFirstChild(slot); if ic then ic:Destroy() end end
            end

            if KitDisplay.Enabled and ent.Player then updateKitIcon(ent, nametag) else removeKitIcon(nametag) end
            if EnchantDisplay.Enabled and ent.Player then updateEnchantIcons(ent, nametag) else removeEnchantIcons(nametag) end

            local size = getfontsize(removeTags(Strings[ent]), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
            nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
            nametag.Text = Strings[ent]
            updateResourceIcons(ent, nametag, size.X + 8)
        end,

        Drawing = function(ent)
            local nametag = Reference[ent]
            if not nametag then return end
            if vape.ThreadFix then setthreadidentity(8) end
            Sizes[ent] = nil

            Strings[ent] = ent.Player and whitelist:tag(ent.Player, true) .. (DisplayName.Enabled and ent.Player.DisplayName or ent.Player.Name) or ent.Character.Name
            if Health.Enabled then Strings[ent] = Strings[ent] .. ' ' .. math.round(ent.Health) end
            if Equipment.Enabled then Strings[ent] = Strings[ent] .. getEquipmentText(ent) end
            if KitDisplay.Enabled then Strings[ent] = Strings[ent] .. getKitText(ent) end
            if EnchantDisplay.Enabled then Strings[ent] = Strings[ent] .. getEnchantText(ent) end
            Strings[ent] = Strings[ent] .. getResourceDrawingText(ent)

            if Distance.Enabled then
                Strings[ent] = '[%s] ' .. Strings[ent]
                nametag.Text.Text = entitylib.isAlive and string.format(Strings[ent], math.floor((entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude)) or string.format(Strings[ent], 0)
            else
                nametag.Text.Text = Strings[ent]
            end
            nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
            nametag.Text.Color = entitylib.getEntityColor(ent) or Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
        end
    }

    local ColorFunc = {
        Normal = function(h, s, v) local c = Color3.fromHSV(h, s, v); for i, v in Reference do v.TextColor3 = entitylib.getEntityColor(i) or c end end,
        Drawing = function(h, s, v) local c = Color3.fromHSV(h, s, v); for i, v in Reference do v.Text.Color = entitylib.getEntityColor(i) or c end end
    }

    local Loop = {
        Normal = function()
            for ent, nametag in Reference do
                if DistanceCheck.Enabled then
                    local dist = entitylib.isAlive and (entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude or math.huge
                    if dist < DistanceLimit.ValueMin or dist > DistanceLimit.ValueMax then nametag.Visible = false; continue end
                end

                -- リソース定期更新 (1秒間隔)
                if DisplayResource.Enabled and ent.Player then
                    local now = tick()
                    if not ent.LastResUpdate or now - ent.LastResUpdate > 1 then
                        ent.LastResUpdate = now
                        local size = getfontsize(removeTags(Strings[ent]), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
                        updateResourceIcons(ent, nametag, size.X + 8)
                    end
                end

                local headPos, headVis = gameCamera:WorldToViewportPoint(ent.RootPart.Position + Vector3.new(0, ent.HipHeight + 1, 0))
                nametag.Visible = headVis
                if not headVis then continue end

                if Distance.Enabled then
                    local mag = entitylib.isAlive and math.floor((entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude) or 0
                    if Sizes[ent] ~= mag then
                        nametag.Text = string.format(Strings[ent], mag)
                        local ize = getfontsize(removeTags(nametag.Text), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
                        nametag.Size = UDim2.fromOffset(ize.X + 8, ize.Y + 7)
                        Sizes[ent] = mag
                    end
                end
                nametag.Position = UDim2.fromOffset(headPos.X, headPos.Y)
            end
        end,

        Drawing = function()
            for ent, nametag in Reference do
                if DistanceCheck.Enabled then
                    local dist = entitylib.isAlive and (entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude or math.huge
                    if dist < DistanceLimit.ValueMin or dist > DistanceLimit.ValueMax then nametag.Text.Visible = false; nametag.BG.Visible = false; continue end
                end

                if DisplayResource.Enabled and ent.Player then
                    local now = tick()
                    if not ent.LastResUpdate or now - ent.LastResUpdate > 1 then
                        ent.LastResUpdate = now
                        Updated.Drawing(ent)
                    end
                end

                local headPos, headVis = gameCamera:WorldToViewportPoint(ent.RootPart.Position + Vector3.new(0, ent.HipHeight + 1, 0))
                nametag.Text.Visible = headVis; nametag.BG.Visible = headVis
                if not headVis then continue end

                if Distance.Enabled then
                    local mag = entitylib.isAlive and math.floor((entitylib.character.RootPart.Position - ent.RootPart.Position).Magnitude) or 0
                    if Sizes[ent] ~= mag then
                        nametag.Text.Text = string.format(Strings[ent], mag)
                        nametag.BG.Size = Vector2.new(nametag.Text.TextBounds.X + 8, nametag.Text.TextBounds.Y + 7)
                        Sizes[ent] = mag
                    end
                end
                nametag.BG.Position = Vector2.new(headPos.X - (nametag.BG.Size.X / 2), headPos.Y - nametag.BG.Size.Y)
                nametag.Text.Position = nametag.BG.Position + Vector2.new(4, 3)
            end
        end
    }

    -- =========================================================
    -- [7] モジュール定義 & UIトグル
    -- =========================================================
    NameTags = vape.Categories.Render:CreateModule({
        Name = 'NameTags',
        Function = function(callback)
            if callback then
                methodused = DrawingToggle.Enabled and 'Drawing' or 'Normal'
                if Removed[methodused] then NameTags:Clean(entitylib.Events.EntityRemoved:Connect(Removed[methodused])) end
                if Added[methodused] then
                    for _, v in entitylib.List do if Reference[v] then Removed[methodused](v) end; Added[methodused](v) end
                    NameTags:Clean(entitylib.Events.EntityAdded:Connect(function(ent)
                        if Reference[ent] then Removed[methodused](ent) end; Added[methodused](ent)
                    end))
                end
                if Updated[methodused] then
                    NameTags:Clean(entitylib.Events.EntityUpdated:Connect(Updated[methodused]))
                    for _, v in entitylib.List do Updated[methodused](v) end
                end
                if ColorFunc[methodused] then NameTags:Clean(vape.Categories.Friends.ColorUpdate.Event:Connect(function() ColorFunc[methodused](Color.Hue, Color.Sat, Color.Value) end)) end
                if Loop[methodused] then NameTags:Clean(runService.RenderStepped:Connect(Loop[methodused])) end
            else
                if Removed[methodused] then for i in Reference do Removed[methodused](i) end end
            end
        end,
        Tooltip = 'Renders nametags on entities through walls.'
    })

    Targets = NameTags:CreateTargets({ Players = true, Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    FontOption = NameTags:CreateFont({ Name = 'Font', Blacklist = 'Arial', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    Color = NameTags:CreateColorSlider({ Name = 'Player Color', Function = function(h, s, v) if NameTags.Enabled and ColorFunc[methodused] then ColorFunc[methodused](h, s, v) end end })
    Scale = NameTags:CreateSlider({ Name = 'Scale', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end, Default = 1, Min = 0.1, Max = 1.5, Decimal = 10 })
    Background = NameTags:CreateSlider({ Name = 'Transparency', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end, Default = 0.5, Min = 0, Max = 1, Decimal = 10 })
    Health = NameTags:CreateToggle({ Name = 'Health', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    Distance = NameTags:CreateToggle({ Name = 'Distance', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    Equipment = NameTags:CreateToggle({ Name = 'Equipment', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    KitDisplay = NameTags:CreateToggle({ Name = 'Kit Display', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    EnchantDisplay = NameTags:CreateToggle({ Name = 'Enchant Display', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    
    DisplayResource = NameTags:CreateToggle({
        Name = 'Display Resource',
        Tooltip = 'Shows Iron, Gold, Diamond, Emerald with icons next to names',
        Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end
    })

    DisplayName = NameTags:CreateToggle({ Name = 'Use Displayname', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end, Default = true })
    Teammates = NameTags:CreateToggle({ Name = 'Priority Only', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end, Default = true })
    DrawingToggle = NameTags:CreateToggle({ Name = 'Drawing', Function = function() if NameTags.Enabled then NameTags:Toggle(); NameTags:Toggle() end end })
    DistanceCheck = NameTags:CreateToggle({ Name = 'Distance Check', Function = function(cb) DistanceLimit.Object.Visible = cb end })
    DistanceLimit = NameTags:CreateTwoSlider({ Name = 'Player Distance', Min = 0, Max = 256, DefaultMin = 0, DefaultMax = 64, Darker = true, Visible = false })
end)
	
run(function()
    local StorageESP
    local List
    local Background
    local Color = {}
    local Reference = {}
    local Folder = Instance.new('Folder')
    Folder.Parent = vape.gui
    
    local function refreshAdornee(v)
        local chest = v.Adornee:FindFirstChild('ChestFolderValue')
        chest = chest and chest.Value or nil
        if not chest then
            v.Enabled = false
            return
        end
    
        local chestitems = chest and chest:GetChildren() or {}
        for _, obj in v.Frame:GetChildren() do
            if obj:IsA('ImageLabel') and obj.Name ~= 'Blur' then
                obj:Destroy()
            end
        end
    
        local alreadygot = {}
        local hasItem = false -- 有効なアイテムが存在するか追跡
        
                local wanted = (List and List.ListEnabled) or {}
        for _, item in chestitems do
            local allowed = #wanted == 0
            if not allowed then
                for _, entry in wanted do
                    if item.Name:find(entry, 1, true) then allowed = true break end
                end
            end
            if allowed and not alreadygot[item.Name] then
                local icon = bedwars.getIcon({itemType = item.Name}, true)
                -- アイコンが存在する有効なアイテムのみ追加
                if icon and icon ~= '' then
                    alreadygot[item.Name] = true
                    hasItem = true
                    
                    local blockimage = Instance.new('ImageLabel')
                    blockimage.Size = UDim2.fromOffset(32, 32)
                    blockimage.BackgroundTransparency = 1
                    blockimage.Image = icon
                    blockimage.Parent = v.Frame
                end
            end
        end
        
        -- アイテムが1つ以上読み込めた場合のみESP枠を表示
        v.Enabled = hasItem
        table.clear(chestitems)
    end
    
    local function Added(v)
        local chest = v:WaitForChild('ChestFolderValue', 3)
        if not (chest and StorageESP.Enabled) then return end
        chest = chest.Value
        local billboard = Instance.new('BillboardGui')
        billboard.Parent = Folder
        billboard.Name = 'chest'
        billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
        billboard.Size = UDim2.fromOffset(36, 36)
        billboard.AlwaysOnTop = true
        billboard.ClipsDescendants = false
        billboard.Adornee = v
        billboard.Enabled = false -- 初期状態は非表示
        
        local blur = addBlur(billboard)
        blur.Visible = Background.Enabled
        local frame = Instance.new('Frame')
        frame.Size = UDim2.fromScale(1, 1)
        frame.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
        frame.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
        frame.Parent = billboard
        local layout = Instance.new('UIListLayout')
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 4)
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            billboard.Size = UDim2.fromOffset(math.max(layout.AbsoluteContentSize.X + 4, 36), 36)
        end)
        layout.Parent = frame
        local corner = Instance.new('UICorner')
        corner.CornerRadius = UDim.new(0, 4)
        corner.Parent = frame
        Reference[v] = billboard

        StorageESP:Clean(chest.ChildAdded:Connect(function(item)
            refreshAdornee(billboard)
        end))
        StorageESP:Clean(chest.ChildRemoved:Connect(function(item)
            refreshAdornee(billboard)
        end))
        task.spawn(refreshAdornee, billboard)
    end
    
    StorageESP = vape.Categories.Render:CreateModule({
        Name = 'StorageESP',
        Function = function(callback)
            if callback then
                StorageESP:Clean(collectionService:GetInstanceAddedSignal('chest'):Connect(function(v) task.spawn(Added, v) end))
			StorageESP:Clean(collectionService:GetInstanceRemovedSignal('chest'):Connect(function(v)
				if Reference[v] then
					Reference[v]:Destroy()
					Reference[v] = nil
				end
			end))
                for _, v in collectionService:GetTagged('chest') do
                    task.spawn(Added, v)
                end
            else
                table.clear(Reference)
                Folder:ClearAllChildren()
            end
        end,
        Tooltip = 'Displays items in chests'
    })

    List = StorageESP:CreateTextList({
        Name = 'Item',
        Function = function()
            for _, v in Reference do
                task.spawn(refreshAdornee, v)
            end
        end
    })
    Background = StorageESP:CreateToggle({
        Name = 'Background',
        Function = function(callback)
            if Color.Object then Color.Object.Visible = callback end
            for _, v in Reference do
                v.Frame.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
                v.Blur.Visible = callback
            end
        end,
        Default = true
    })
    Color = StorageESP:CreateColorSlider({
        Name = 'Background Color',
        DefaultValue = 0,
        DefaultOpacity = 0.5,
        Function = function(hue, sat, val, opacity)
            for _, v in Reference do
                v.Frame.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
                v.Frame.BackgroundTransparency = 1 - opacity
            end
        end,
        Darker = true
    })
end)
	
run(function()
	local AutoBalloon
	
	AutoBalloon = vape.Categories.Utility:CreateModule({
		Name = 'AutoBalloon',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AutoBalloon.Enabled)
				if not AutoBalloon.Enabled then return end
	
				local lowestpoint = math.huge
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then 
						lowestpoint = point 
					end
				end
	
				repeat
					if entitylib.isAlive then
						if entitylib.character.RootPart.Position.Y < lowestpoint and (lplr.Character:GetAttribute('InflatedBalloons') or 0) < 3 then
							local balloon = getItem('balloon')
							if balloon then
								for _ = 1, 3 do 
									bedwars.BalloonController:inflateBalloon() 
								end
							end
							task.wait(0.1)
						end
					end
					task.wait(0.1)
				until not AutoBalloon.Enabled
			end
		end,
		Tooltip = 'Inflates when you fall into the void'
	})
end)
	
run(function()
	local AutoKit
	local Legit
	local Toggles = {}
	
	local function kitCollection(id, func, range, specific)
		local objs = type(id) == 'table' and id or collection(id, AutoKit)
		repeat
			if entitylib.isAlive then
				local localPosition = entitylib.character.RootPart.Position
				for _, v in objs do
					if not AutoKit.Enabled then break end
					local part = not v:IsA('Model') and v or v.PrimaryPart
					if part and (part.Position - localPosition).Magnitude <= (not Legit.Enabled and specific and math.huge or range) then
						func(v)
					end
				end
			end
			task.wait(0.1)
		until not AutoKit.Enabled
	end
	
	local AutoKitFunctions = {
		battery = function()
			repeat
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for i, v in bedwars.BatteryEffectsController.liveBatteries do
						if (v.position - localPosition).Magnitude <= 10 then
							local BatteryInfo = bedwars.BatteryEffectsController:getBatteryInfo(i)
							if not BatteryInfo or BatteryInfo.activateTime >= workspace:GetServerTimeNow() or BatteryInfo.consumeTime + 0.1 >= workspace:GetServerTimeNow() then continue end
							BatteryInfo.consumeTime = workspace:GetServerTimeNow()
							bedwars.Client:Get(remotes.ConsumeBattery):SendToServer({batteryId = i})
						end
					end
				end
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		beekeeper = function()
			kitCollection('bee', function(v)
				bedwars.Client:Get(remotes.BeePickup):SendToServer({beeId = v:GetAttribute('BeeId')})
			end, 18, false)
		end,
		bigman = function()
			kitCollection('treeOrb', function(v)
				if bedwars.Client:Get(remotes.ConsumeTreeOrb):CallServer({treeOrbSecret = v:GetAttribute('TreeOrbSecret')}) then
					v:Destroy()
				end
			end, 12, false)
		end,
		block_kicker = function()
			local old = bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition
			bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition = function(...)
				local origin, dir = select(2, ...)
				local plr = entitylib.EntityMouse({
					Part = 'RootPart',
					Range = 1000,
					Origin = origin,
					Players = true,
					Wallcheck = true
				})
	
				if plr then
					local calc = prediction.SolveTrajectory(origin, 100, 20, plr.RootPart.Position, plr.RootPart.Velocity, workspace.Gravity, plr.HipHeight, plr.Jumping and 42.6 or nil)
	
					if calc then
						if type(debug.getstack) ~= 'function' then return old and old(...) end
						for i, v in debug.getstack(2) do
							if v == dir then
								debug.setstack(2, i, CFrame.lookAt(origin, calc).LookVector)
							end
						end
					end
				end
	
				return old(...)
			end
	
			AutoKit:Clean(function()
				bedwars.BlockKickerKitController.getKickBlockProjectileOriginPosition = old
			end)
		end,
		cat = function()
			local old = bedwars.CatController.leap
			bedwars.CatController.leap = function(...)
				vapeEvents.CatPounce:Fire()
				return old(...)
			end
	
			AutoKit:Clean(function()
				bedwars.CatController.leap = old
			end)
		end,
		davey = function()
			local old = bedwars.CannonHandController.launchSelf
			bedwars.CannonHandController.launchSelf = function(...)
				local res = {old(...)}
				local _, block = ...
	
				if block:GetAttribute('PlacedByUserId') == lplr.UserId and (block.Position - entitylib.character.RootPart.Position).Magnitude < 30 then
					task.spawn(bedwars.breakBlock, block, false, nil, true)
				end
	
				return unpack(res)
			end
	
			AutoKit:Clean(function()
				bedwars.CannonHandController.launchSelf = old
			end)
		end,
		dragon_slayer = function()
			kitCollection('KaliyahPunchInteraction', function(v)
				bedwars.DragonSlayerController:deleteEmblem(v)
				bedwars.DragonSlayerController:playPunchAnimation(Vector3.zero)
				bedwars.Client:Get(remotes.KaliyahPunch):SendToServer({
					target = v
				})
			end, 18, true)
		end,
		farmer_cletus = function()
			kitCollection('HarvestableCrop', function(v)
				if bedwars.Client:Get(remotes.HarvestCrop):CallServer({position = bedwars.BlockController:getBlockPosition(v.Position)}) then
					bedwars.GameAnimationUtil:playAnimation(lplr.Character, bedwars.AnimationType.PUNCH)
					bedwars.SoundManager:playSound(bedwars.SoundList.CROP_HARVEST)
				end
			end, 10, false)
		end,
		fisherman = function()
			local old = bedwars.FishingMinigameController.startMinigame
			bedwars.FishingMinigameController.startMinigame = function(_, _, result)
				result({win = true})
			end
	
			AutoKit:Clean(function()
				bedwars.FishingMinigameController.startMinigame = old
			end)
		end,
		jailor = function()
			kitCollection('jailor_soul', function(v)
				bedwars.JailorController:collectEntity(lplr, v, 'JailorSoul')
			end, 20, false)
		end,
		grim_reaper = function()
			kitCollection(bedwars.GrimReaperController.soulsByPosition, function(v)
				if entitylib.isAlive and lplr.Character:GetAttribute('Health') <= (lplr.Character:GetAttribute('MaxHealth') / 4) and (not lplr.Character:GetAttribute('GrimReaperChannel')) then
					bedwars.Client:Get(remotes.ConsumeSoul):CallServer({
						secret = v:GetAttribute('GrimReaperSoulSecret')
					})
				end
			end, 120, false)
		end,
		melody = function()
			repeat
				local mag, hp, ent = 30, math.huge, nil
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for _, v in entitylib.List do
						if v.Player and v.Player:GetAttribute('Team') == lplr:GetAttribute('Team') then
							local newmag = (localPosition - v.RootPart.Position).Magnitude
							if newmag <= mag and v.Health < hp and v.Health < v.MaxHealth then
								mag, hp, ent = newmag, v.Health, v
							end
						end
					end
				end
	
				if ent and getItem('guitar') then
					bedwars.Client:Get(remotes.GuitarHeal):SendToServer({
						healTarget = ent.Character
					})
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		metal_detector = function()
			kitCollection('hidden-metal', function(v)
				bedwars.Client:Get(remotes.PickupMetal):SendToServer({
					id = v:GetAttribute('Id')
				})
			end, 20, false)
		end,
		miner = function()
			kitCollection('petrified-player', function(v)
				bedwars.Client:Get(remotes.MinerDig):SendToServer({
					petrifyId = v:GetAttribute('PetrifyId')
				})
			end, 6, true)
		end,
		pinata = function()
			kitCollection(lplr.Name..':pinata', function(v)
				if getItem('candy') then
					bedwars.Client:Get(remotes.DepositPinata):CallServer(v)
				end
			end, 6, true)
		end,
		spirit_assassin = function()
			kitCollection('EvelynnSoul', function(v)
				bedwars.SpiritAssassinController:useSpirit(lplr, v)
			end, 120, true)
		end,
		star_collector = function()
			kitCollection('stars', function(v)
				bedwars.StarCollectorController:collectEntity(lplr, v, v.Name)
			end, 20, false)
		end,
		summoner = function()
			repeat
				local plr = entitylib.EntityPosition({
					Range = 31,
					Part = 'RootPart',
					Players = true,
					Sort = sortmethods.Health
				})
	
				if plr and (not Legit.Enabled or (lplr.Character:GetAttribute('Health') or 0) > 0) then
					local localPosition = entitylib.character.RootPart.Position
					local shootDir = CFrame.lookAt(localPosition, plr.RootPart.Position).LookVector
					localPosition += shootDir * math.max((localPosition - plr.RootPart.Position).Magnitude - 16, 0)
	
					bedwars.Client:Get(remotes.SummonerClawAttack):SendToServer({
						position = localPosition,
						direction = shootDir,
						clientTime = workspace:GetServerTimeNow()
					})
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		void_dragon = function()
			local oldflap = bedwars.VoidDragonController.flapWings
			local flapped
	
			bedwars.VoidDragonController.flapWings = function(self)
				if not flapped and bedwars.Client:Get(remotes.DragonFly):CallServer() then
					local modifier = bedwars.SprintController:getMovementStatusModifier():addModifier({
						blockSprint = true,
						constantSpeedMultiplier = 2
					})
					self.SpeedMaid:GiveTask(modifier)
					self.SpeedMaid:GiveTask(function()
						flapped = false
					end)
					flapped = true
				end
			end
	
			AutoKit:Clean(function()
				bedwars.VoidDragonController.flapWings = oldflap
			end)
	
			repeat
				if bedwars.VoidDragonController.inDragonForm then
					local plr = entitylib.EntityPosition({
						Range = 30,
						Part = 'RootPart',
						Players = true
					})
	
					if plr then
						bedwars.Client:Get(remotes.DragonBreath):SendToServer({
							player = lplr,
							targetPoint = plr.RootPart.Position
						})
					end
				end
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		warlock = function()
			local lastTarget
			repeat
				if store.hand.tool and store.hand.tool.Name == 'warlock_staff' then
					local plr = entitylib.EntityPosition({
						Range = 30,
						Part = 'RootPart',
						Players = true,
						NPCs = true
					})
	
					if plr and plr.Character ~= lastTarget then
						if not bedwars.Client:Get(remotes.WarlockTarget):CallServer({
							target = plr.Character
						}) then
							plr = nil
						end
					end
	
					lastTarget = plr and plr.Character
				else
					lastTarget = nil
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end,
		wizard = function()
			repeat
				local ability = lplr:GetAttribute('WizardAbility')
				if ability and bedwars.AbilityController:canUseAbility(ability) then
					local plr = entitylib.EntityPosition({
						Range = 50,
						Part = 'RootPart',
						Players = true,
						Sort = sortmethods.Health
					})
	
					if plr then
						bedwars.AbilityController:useAbility(ability, newproxy(true), {target = plr.RootPart.Position})
					end
				end
	
				task.wait(0.1)
			until not AutoKit.Enabled
		end
	}
	
	AutoKit = vape.Categories.Utility:CreateModule({
		Name = 'Auto Kit',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.equippedKit ~= '' and store.matchState ~= 0 or (not AutoKit.Enabled)
								if AutoKit.Enabled then
					for _, kit in (store.equippedKits or {}) do
						if AutoKitFunctions[kit] and Toggles[kit] and Toggles[kit].Enabled then
							task.spawn(AutoKitFunctions[kit])
						end
					end
				end
			end
		end,
		Tooltip = 'Automatically uses kit abilities.'
	})
	Legit = AutoKit:CreateToggle({Name = 'Legit Range'})
	local sortTable = {}
	for i in AutoKitFunctions do
		table.insert(sortTable, i)
	end
	pcall(function()
		table.sort(sortTable, function(a, b)
			local km = bedwars.BedwarsKitMeta or {}
		return ((km[a] and km[a].name) or a) < ((km[b] and km[b].name) or b)
		end)
	end)
	for _, v in sortTable do
		pcall(function()
			Toggles[v] = AutoKit:CreateToggle({
				Name = (bedwars.BedwarsKitMeta and bedwars.BedwarsKitMeta[v] and bedwars.BedwarsKitMeta[v].name) or v,
				Default = true
			})
		end)
	end
end) -- test
	
run(function()
	local AutoPearl
	local rayCheck = RaycastParams.new()
	rayCheck.RespectCanCollide = true
	local projectileRemote = {InvokeServer = function() end}
	task.spawn(function()
		projectileRemote = bedwars.Client:Get(remotes.FireProjectile).instance
	end)
	
	local function firePearl(pos, spot, item)
		switchItem(item.tool)
		local meta = bedwars.ProjectileMeta.telepearl
		local calc = prediction.SolveTrajectory(pos, meta.launchVelocity, meta.gravitationalAcceleration, spot, Vector3.zero, workspace.Gravity, 0, 0)
	
		if calc then
			local dir = CFrame.lookAt(pos, calc).LookVector * meta.launchVelocity
			bedwars.ProjectileController:createLocalProjectile(meta, 'telepearl', 'telepearl', pos, nil, dir, {drawDurationSeconds = 1})
			projectileRemote:InvokeServer(item.tool, 'telepearl', 'telepearl', pos, pos, dir, httpService:GenerateGUID(true), {drawDurationSeconds = 1, shotId = httpService:GenerateGUID(false)}, workspace:GetServerTimeNow() - 0.045)
		end
	
		if store.hand then
			switchItem(store.hand.tool)
		end
	end
	
	AutoPearl = vape.Categories.Utility:CreateModule({
		Name = 'AutoPearl',
		Function = function(callback)
			if callback then
				local check
				repeat
					if entitylib.isAlive then
						local root = entitylib.character.RootPart
						local pearl = getItem('telepearl')
						rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera, AntiFallPart}
						rayCheck.CollisionGroup = root.CollisionGroup
	
						if pearl and root.Velocity.Y < -100 and not workspace:Raycast(root.Position, Vector3.new(0, -200, 0), rayCheck) then
							if not check then
								check = true
								local ground = getNearGround(20)
	
								if ground then
									firePearl(root.Position, ground, pearl)
								end
							end
						else
							check = false
						end
					end
					task.wait(0.1)
				until not AutoPearl.Enabled
			end
		end,
		Tooltip = 'Automatically throws a pearl onto nearby ground after\nfalling a certain distance.'
	})
end)
	
run(function()
	local AutoPlay
	local Random
	
	local function isEveryoneDead()
		return #bedwars.Store:getState().Party.members <= 0
	end
	
	local function joinQueue()
		if not bedwars.Store:getState().Game.customMatch and bedwars.Store:getState().Party.leader.userId == lplr.UserId and bedwars.Store:getState().Party.queueState == 0 then
			if Random.Enabled then
				local listofmodes = {}
				for i, v in bedwars.QueueMeta do
					if not v.disabled and not v.voiceChatOnly and not v.rankCategory then 
						table.insert(listofmodes, i) 
					end
				end
				bedwars.QueueController:joinQueue(listofmodes[math.random(1, #listofmodes)])
			else
				bedwars.QueueController:joinQueue(store.queueType)
			end
		end
	end
	
	AutoPlay = vape.Categories.Utility:CreateModule({
		Name = 'AutoPlay',
		Function = function(callback)
			if callback then
				AutoPlay:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
					if deathTable.finalKill and deathTable.entityInstance == lplr.Character and isEveryoneDead() and store.matchState ~= 2 then
						joinQueue()
					end
				end))
				AutoPlay:Clean(vapeEvents.MatchEndEvent.Event:Connect(joinQueue))
			end
		end,
		Tooltip = 'Automatically queues after the match ends.'
	})
	Random = AutoPlay:CreateToggle({
		Name = 'Random',
		Tooltip = 'Chooses a random mode'
	})
end)
	
run(function()
    local AutoShoot
    local Targets
    local Check
    local Range
    local Projectiles
    local Delay
    local Next
    local Rate
    
    local function getAmmo(check)
    	for _, item in store.inventory.inventory.items do
    		if check.ammoItemTypes and table.find(check.ammoItemTypes, item.itemType) then
    			return item.itemType
    		end
    	end
    	return
    end
    
    local function getProjectiles()
    	local items = {}
    	for _, item in store.inventory.inventory.items do
    		local proj = itemMeta(item.itemType).projectileSource
    		local ammo = proj and getAmmo(proj)
    		if ammo and table.find(Projectiles.ListEnabled, ammo) then
    			table.insert(items, {
    				item,
    				ammo,
    				proj.projectileType(ammo),
    				proj,
    			})
    		end
    	end
    	return items
    end
    
    local FireRate = {}
    
    local function getAttackData()
    	local hand = store.hand
    	if not hand or not hand.tool then
    		return
    	end
    
    	local meta = itemMeta(hand.tool.Name)
    	if not meta or not meta.projectileSource then
    		return
    	end
    
    	if (FireRate[hand.tool.Name] or 0) > tick() then
    		return
    	end
    
    	local ammo = getAmmo(meta.projectileSource)
    	local frosty = hand.tool.Name:find('frost_staff')
    	if not ammo and not frosty then
    		return
    	end
    
    	if frosty then
    		ammo = hand.tool.Name:gsub('frost_staff', 'frosty_snowball')
    	end
    
    	local callback = (canDebug() and meta.projectileType) or function(res)
    		return 'arrow'
    	end
    
    	return hand, meta, ammo, callback(ammo)
    end
    
    local function shootFunc(ignore)
    	if not inputService.MouseEnabled or ignore then
    		local proj, meta, ammo, projectile = getAttackData()
    
    		if proj then
    			local projmeta = bedwars.ProjectileMeta and bedwars.ProjectileMeta[projectile]
			if not projmeta then return end
    			local projSpeed = projmeta.launchVelocity
    
    			local selfpos = entitylib.character.RootPart.Position
    			local calc = selfpos + gameCamera.CFrame.LookVector * 50
    			local ent = ignore and entitylib.EntityPosition({
                    Part = 'RootPart',
                    Range = 1000,
                    Players = true,
                    NPCs = true,
                    Wallcheck = true,
                }) or nil
    			if ent then
    				    				calc = prediction.SolveTrajectory(
    					selfpos,
    					projmeta.launchVelocity or projSpeed,
    					projmeta.gravitationalAcceleration or 196.2,
    					ent.RootPart.Position,
    					ent.RootPart.AssemblyLinearVelocity,
    					workspace.Gravity,
    					ent.HipHeight,
    					ent.Jumping and 42.6 or nil,
    					nil,
    					(ent.Humanoid and ent.Humanoid.FloorMaterial == Enum.Material.Air) or math.abs(ent.RootPart.AssemblyLinearVelocity.Y) > 0.01,
    					ent.RootPart.Position,
    					ent.RootPart,
    					nil,
    					true
    				)
    			end
    
    			local dir = CFrame.lookAt(selfpos, calc).LookVector
    			local shootPosition, id = (CFrame.new(selfpos, calc) * CFrame.new(Vector3.new(-bedwars.BowConstantsTable.RelX,-bedwars.BowConstantsTable.RelY,-bedwars.BowConstantsTable.RelZ))).Position,
    				httpService:GenerateGUID(true)
    
    			--bedwars.ProjectileController:createLocalProjectile(meta, ammo, projectile, shootPosition, id, dir * projSpeed, {drawDurationSeconds = 1})
    			bedwars.Client:Get(remotes.FireProjectile):CallServerAsync(proj.tool, ammo, projectile, shootPosition, selfpos, dir * projSpeed, id, {
                    drawDurationSeconds = 1,
                    shotId = httpService:GenerateGUID(false),
                }, workspace:GetServerTimeNow() - 0.045):andThen(function(res)
                    if res then
                        res.Parent = replicatedStorage
                    end
                end)
    			local shoot = meta.projectileSource.launchSound
    			shoot = shoot and shoot[math.random(1, #shoot)] or nil
    			if shoot then
    				bedwars.SoundManager:playSound(shoot)
    			end
    		end
    	else
    		mouse1click()
    	end
    end
    
    AutoShoot = vape.Categories.Utility:CreateModule({
    	Name = 'Auto Shoot',
    	Function = function(call)
    		if call then
    			local start = tick()
    			repeat
    				if store.hand.toolType == 'sword' then
    					if (tick() - bedwars.SwordController.lastSwing) < 0.29 and (not Check.Enabled or entitylib.EntityPosition({
    						Range = Range.Value,
                            Wallcheck = Targets.Walls.Enabled or nil,
                            Part = 'RootPart',
                            Players = Targets.Players.Enabled,
                            NPCs = Targets.NPCs.Enabled
    					})) then
    						if tick() > start then
    							for _, data in getProjectiles() do
    								if (FireRate[data[1].itemType] or 0) < tick() then
    									local hotbar, old = getHotbar(data[1].tool), store.hand.tool and getHotbar(store.hand.tool) or 0
    									if hotbar and old and hotbarSwitch(hotbar) then
    										local ignore = vape.Modules['Silent Aura'].Enabled or not inputService.MouseEnabled
    										task.wait(Delay.Value)
    										shootFunc()
    										if vape.Modules['Auto Clicker'].Enabled and not ignore then
    											task.delay(runService.PostSimulation:Wait(), mouse1press)
    										end
    										task.wait(Delay.Value)
    										FireRate[data[1].itemType] = tick() + (data[4].fireDelaySec + Rate:GetRandomValue())
    										hotbarSwitch(old)
    										task.wait(Next.Value)
    										if (tick() - bedwars.SwordController.lastSwing) > 0.29 then
    											break
    										end
    									end
    								end
    							end
    						end
    					else
    						start = tick() + 0.75
    					end
    				end
    				task.wait(0.1)
    			until not AutoShoot.Enabled
    		end
    	end,
        Tooltip = 'Automatically swaps to another projectile source while swinging ur sword'
    })
    
    Targets = AutoShoot:CreateTargets({Walls = true, Darker = true})
    Check = AutoShoot:CreateToggle({
    	Name = 'Target Check',
    	Default = true,
    	Function = function(callback)
    		Targets.Object.Visible = callback
    		pcall(function()
    			Range.Object.Visible = callback
    		end)
    	end
    })
    Range = AutoShoot:CreateSlider({
    	Name = 'Range',
    	Min = 1,
    	Max = 80,
    	Default = 65,
    	Darker = true,
    	Suffix = function(val)
    		return val <= 1 and 'stud' or 'studs'
    	end
    })
    Projectiles = AutoShoot:CreateTextList({
    	Name = 'Projectiles',
    	Default = {'arrow'},
    	Placeholder = 'projectile'
    })
    Rate = AutoShoot:CreateTwoSlider({
    	Name = 'Fire Rate',
    	Min = 0,
    	Max = 1,
    	DefaultMin = 0.05,
    	DefaultMax = 0.12,
    	Decimal = 100
    })
    Next = AutoShoot:CreateSlider({
    	Name = 'Change Delay',
    	Min = 0,
    	Max = 1,
    	Decimal = 100,
    	Suffix = 'seconds',
    	Default = 0.75
    })
    Delay = AutoShoot:CreateSlider({
    	Name = 'Delay',
    	Min = 0,
    	Max = 1,
    	Decimal = 100,
    	Suffix = 'seconds',
    	Default = 0.05
    })
end)
	
run(function()
	local AutoToxic
	local GG
	local Toggles, Lists, said, dead = {}, {}, {}
	
	local function sendMessage(name, obj, default)
		local tab = Lists[name].ListEnabled
		local custommsg = #tab > 0 and tab[math.random(1, #tab)] or default
		if not custommsg then return end
		if #tab > 1 and custommsg == said[name] then
			repeat 
				task.wait() 
				custommsg = tab[math.random(1, #tab)] 
			until custommsg ~= said[name]
		end
		said[name] = custommsg
	
		custommsg = custommsg and custommsg:gsub('<obj>', obj or '') or ''
		if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync(custommsg)
		else
			replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(custommsg, 'All')
		end
	end
	
	AutoToxic = vape.Categories.Utility:CreateModule({
		Name = 'AutoToxic',
		Function = function(callback)
			if callback then
				AutoToxic:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(bedTable)
					if Toggles.BedDestroyed.Enabled and bedTable.brokenBedTeam.id == lplr:GetAttribute('Team') then
						sendMessage('BedDestroyed', (bedTable.player.DisplayName or bedTable.player.Name), 'how dare you >:( | <obj>')
					elseif Toggles.Bed.Enabled and bedTable.player.UserId == lplr.UserId then
						local qm = bedwars.QueueMeta and bedwars.QueueMeta[store.queueType]
					local team = qm and qm.teams and qm.teams[tonumber(bedTable.brokenBedTeam.id)]
						sendMessage('Bed', team and team.displayName:lower() or 'white', 'nice bed lul | <obj>')
					end
				end))
				AutoToxic:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
					if deathTable.finalKill then
						local killer = playersService:GetPlayerFromCharacter(deathTable.fromEntity)
						local killed = playersService:GetPlayerFromCharacter(deathTable.entityInstance)
						if not killed or not killer then return end
						if killed == lplr then
							if (not dead) and killer ~= lplr and Toggles.Death.Enabled then
								dead = true
								sendMessage('Death', (killer.DisplayName or killer.Name), 'my gaming chair subscription expired :( | <obj>')
							end
						elseif killer == lplr and Toggles.Kill.Enabled then
							sendMessage('Kill', (killed.DisplayName or killed.Name), 'vxp on top | <obj>')
						end
					end
				end))
				AutoToxic:Clean(vapeEvents.MatchEndEvent.Event:Connect(function(winstuff)
					if GG.Enabled then
						if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
							textChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync('gg')
						else
							replicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer('gg', 'All')
						end
					end
					
					local myTeam = bedwars.Store:getState().Game.myTeam
					if myTeam and myTeam.id == winstuff.winningTeamId or lplr.Neutral then
						if Toggles.Win.Enabled then 
							sendMessage('Win', nil, 'yall garbage') 
						end
					end
				end))
			end
		end,
		Tooltip = 'Says a message after a certain action'
	})
	GG = AutoToxic:CreateToggle({
		Name = 'AutoGG',
		Default = true
	})
	for _, v in {'Kill', 'Death', 'Bed', 'BedDestroyed', 'Win'} do
		Toggles[v] = AutoToxic:CreateToggle({
			Name = v..' ',
			Function = function(callback)
				if Lists[v] then
					Lists[v].Object.Visible = callback
				end
			end
		})
		Lists[v] = AutoToxic:CreateTextList({
			Name = v,
			Darker = true,
			Visible = false
		})
	end
end)
	
run(function()
	local AutoVoidDrop
	local OwlCheck
	
	AutoVoidDrop = vape.Categories.Utility:CreateModule({
		Name = 'AutoVoidDrop',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.matchState ~= 0 or (not AutoVoidDrop.Enabled)
				if not AutoVoidDrop.Enabled then return end
	
				local lowestpoint = math.huge
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then
						lowestpoint = point
					end
				end
	
				repeat
					if entitylib.isAlive then
						local root = entitylib.character.RootPart
						if root.Position.Y < lowestpoint and (lplr.Character:GetAttribute('InflatedBalloons') or 0) <= 0 and not getItem('balloon') then
							if not OwlCheck.Enabled or not root:FindFirstChild('OwlLiftForce') then
								for _, item in {'iron', 'diamond', 'emerald', 'gold'} do
									item = getItem(item)
									if item then
										item = bedwars.Client:Get(remotes.DropItem):CallServer({
											item = item.tool,
											amount = item.amount
										})
	
										if item then
											item:SetAttribute('ClientDropTime', tick() + 100)
										end
									end
								end
							end
						end
					end
	
					task.wait(0.1)
				until not AutoVoidDrop.Enabled
			end
		end,
		Tooltip = 'Drops resources when you fall into the void'
	})
	OwlCheck = AutoVoidDrop:CreateToggle({
		Name = 'Owl check',
		Default = true,
		Tooltip = 'Refuses to drop items if being picked up by an owl'
	})
end)
	
run(function()
	local MissileTP
	
	MissileTP = vape.Categories.Utility:CreateModule({
		Name = 'MissileTP',
		Function = function(callback)
			if callback then
				MissileTP:Toggle()
				local plr = entitylib.EntityMouse({
					Range = 1000,
					Players = true,
					Part = 'RootPart'
				})
	
				if getItem('guided_missile') and plr then
					local projectile = bedwars.RuntimeLib.await(bedwars.GuidedProjectileController.fireGuidedProjectile:CallServerAsync('guided_missile'))
					if projectile then
						local projectilemodel = projectile.model
						if not projectilemodel.PrimaryPart then
							projectilemodel:GetPropertyChangedSignal('PrimaryPart'):Wait()
						end
	
						local bodyforce = Instance.new('BodyForce')
						bodyforce.Force = Vector3.new(0, projectilemodel.PrimaryPart.AssemblyMass * workspace.Gravity, 0)
						bodyforce.Name = 'AntiGravity'
						bodyforce.Parent = projectilemodel.PrimaryPart
	
						repeat
							projectile.model:SetPrimaryPartCFrame(CFrame.lookAlong(plr.RootPart.CFrame.p, gameCamera.CFrame.LookVector))
							task.wait(0.1)
						until not projectile.model or not projectile.model.Parent
					else
						notif('MissileTP', 'Missile on cooldown.', 3)
					end
				end
			end
		end,
		Tooltip = 'Spawns and teleports a missile to a player\nnear your mouse.'
	})
end)
	
run(function()
	local PickupRange
	local Range
	local Network
	local Lower
	
	PickupRange = vape.Categories.Utility:CreateModule({
		Name = 'PickupRange',
		Function = function(callback)
			if callback then
				local items = collection('ItemDrop', PickupRange)
				repeat
					if entitylib.isAlive then
						local localPosition = entitylib.character.RootPart.Position
						for _, v in items do
							if tick() - (v:GetAttribute('ClientDropTime') or 0) < 2 then continue end
							if isnetworkowner(v) and Network.Enabled and entitylib.character.Humanoid.Health > 0 then 
								v.CFrame = CFrame.new(localPosition - Vector3.new(0, 3, 0)) 
							end
							
							if (localPosition - v.Position).Magnitude <= Range.Value then
								if Lower.Enabled and (localPosition.Y - v.Position.Y) < (entitylib.character.HipHeight - 1) then continue end
								task.spawn(function()
									bedwars.Client:Get(remotes.PickupItem):CallServerAsync({
										itemDrop = v
									}):andThen(function(suc)
										if suc and bedwars.SoundList then
											bedwars.SoundManager:playSound(bedwars.SoundList.PICKUP_ITEM_DROP)
											local sound = itemMeta(v.Name).pickUpOverlaySound
											if sound then
												bedwars.SoundManager:playSound(sound, {
													position = v.Position,
													volumeMultiplier = 0.9
												})
											end
										end
									end)
								end)
							end
						end
					end
					task.wait(0.1)
				until not PickupRange.Enabled
			end
		end,
		Tooltip = 'Picks up items from a farther distance'
	})
	Range = PickupRange:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 10,
		Default = 10,
		Suffix = function(val) 
			return val == 1 and 'stud' or 'studs' 
		end
	})
	Network = PickupRange:CreateToggle({
		Name = 'Network TP',
		Default = true
	})
	Lower = PickupRange:CreateToggle({Name = 'Feet Check'})
end)
	
run(function()
	local RavenTP
	
	RavenTP = vape.Categories.Utility:CreateModule({
		Name = 'RavenTP',
		Function = function(callback)
			if callback then
				RavenTP:Toggle()
				local plr = entitylib.EntityMouse({
					Range = 1000,
					Players = true,
					Part = 'RootPart'
				})
	
				if getItem('raven') and plr then
					bedwars.Client:Get(remotes.SpawnRaven):CallServerAsync():andThen(function(projectile)
						if projectile then
							local bodyforce = Instance.new('BodyForce')
							bodyforce.Force = Vector3.new(0, projectile.PrimaryPart.AssemblyMass * workspace.Gravity, 0)
							bodyforce.Parent = projectile.PrimaryPart
	
							if plr then
								task.spawn(function()
									for _ = 1, 20 do
										if plr.RootPart and projectile then
											projectile:SetPrimaryPartCFrame(CFrame.lookAlong(plr.RootPart.Position, gameCamera.CFrame.LookVector))
										end
										task.wait(0.05)
									end
								end)
								task.wait(0.3)
								bedwars.RavenController:detonateRaven()
							end
						end
					end)
				end
			end
		end,
		Tooltip = 'Spawns and teleports a raven to a player\nnear your mouse.'
	})
end)
	
run(function()
	local Scaffold
	local Expand
	local Tower
	local Downwards
	local Diagonal
	local LimitItem
	local Mouse
	local adjacent, lastpos, label = {}, Vector3.zero
	
	for x = -3, 3, 3 do
		for y = -3, 3, 3 do
			for z = -3, 3, 3 do
				local vec = Vector3.new(x, y, z)
				if vec ~= Vector3.zero then
					table.insert(adjacent, vec)
				end
			end
		end
	end
	
	local function nearCorner(poscheck, pos)
		local startpos = poscheck - Vector3.new(3, 3, 3)
		local endpos = poscheck + Vector3.new(3, 3, 3)
		local check = poscheck + (pos - poscheck).Unit * 100
		return Vector3.new(math.clamp(check.X, startpos.X, endpos.X), math.clamp(check.Y, startpos.Y, endpos.Y), math.clamp(check.Z, startpos.Z, endpos.Z))
	end
	
	local function blockProximity(pos)
		local mag, returned = 60
		local tab = getBlocksInPoints(bedwars.BlockController:getBlockPosition(pos - Vector3.new(21, 21, 21)), bedwars.BlockController:getBlockPosition(pos + Vector3.new(21, 21, 21)))
		for _, v in tab do
			local blockpos = nearCorner(v, pos)
			local newmag = (pos - blockpos).Magnitude
			if newmag < mag then
				mag, returned = newmag, blockpos
			end
		end
		table.clear(tab)
		return returned
	end
	
	local function checkAdjacent(pos)
		for _, v in adjacent do
			if getPlacedBlock(pos + v) then
				return true
			end
		end
		return false
	end
	
	local function getScaffoldBlock()
		if store.hand.toolType == 'block' then
			return store.hand.tool.Name, store.hand.amount
		elseif (not LimitItem.Enabled) then
			local wool, amount = getWool()
			if wool then
				return wool, amount
			else
				for _, item in store.inventory.inventory.items do
					if itemMeta(item.itemType).block then
						return item.itemType, item.amount
					end
				end
			end
		end
	
		return nil, 0
	end
	
	Scaffold = vape.Categories.Utility:CreateModule({
		Name = 'Scaffold',
		Function = function(callback)
			if label then
				label.Visible = callback
			end
	
			if callback then
				repeat
					if entitylib.isAlive then
						local wool, amount = getScaffoldBlock()
	
						if Mouse.Enabled then
							if not inputService:IsMouseButtonPressed(0) then
								wool = nil
							end
						end
	
						if label then
							amount = amount or 0
							label.Text = amount..' <font color="rgb(170, 170, 170)">(Scaffold)</font>'
							label.TextColor3 = Color3.fromHSV((amount / 128) / 2.8, 0.86, 1)
						end
	
						if wool then
							local root = entitylib.character.RootPart
							if Tower.Enabled and inputService:IsKeyDown(Enum.KeyCode.Space) and (not inputService:GetFocusedTextBox()) then
								root.Velocity = Vector3.new(root.Velocity.X, 38, root.Velocity.Z)
							end
	
							for i = Expand.Value, 1, -1 do
								local currentpos = roundPos(root.Position - Vector3.new(0, entitylib.character.HipHeight + (Downwards.Enabled and inputService:IsKeyDown(Enum.KeyCode.LeftShift) and 4.5 or 1.5), 0) + entitylib.character.Humanoid.MoveDirection * (i * 3))
								if Diagonal.Enabled then
									if math.abs(math.round(math.deg(math.atan2(-entitylib.character.Humanoid.MoveDirection.X, -entitylib.character.Humanoid.MoveDirection.Z)) / 45) * 45) % 90 == 45 then
										local dt = (lastpos - currentpos)
										if ((dt.X == 0 and dt.Z ~= 0) or (dt.X ~= 0 and dt.Z == 0)) and ((lastpos - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 2.5 then
											currentpos = lastpos
										end
									end
								end
	
								local block, blockpos = getPlacedBlock(currentpos)
								if not block then
									blockpos = checkAdjacent(blockpos * 3) and blockpos * 3 or blockProximity(currentpos)
									if blockpos then
										task.spawn(bedwars.placeBlock, blockpos, wool, false)
									end
								end
								lastpos = currentpos
							end
						end
					end
	
					task.wait(0.03)
				until not Scaffold.Enabled
			else
				Label = nil
			end
		end,
		Tooltip = 'Helps you make bridges/scaffold walk.'
	})
	Expand = Scaffold:CreateSlider({
		Name = 'Expand',
		Min = 1,
		Max = 6
	})
	Tower = Scaffold:CreateToggle({
		Name = 'Tower',
		Default = true
	})
	Downwards = Scaffold:CreateToggle({
		Name = 'Downwards',
		Default = true
	})
	Diagonal = Scaffold:CreateToggle({
		Name = 'Diagonal',
		Default = true
	})
	LimitItem = Scaffold:CreateToggle({Name = 'Limit to items'})
	Mouse = Scaffold:CreateToggle({Name = 'Require mouse down'})
	Count = Scaffold:CreateToggle({
		Name = 'Block Count',
		Function = function(callback)
			if callback then
				label = Instance.new('TextLabel')
				label.Size = UDim2.fromOffset(100, 20)
				label.Position = UDim2.new(0.5, 6, 0.5, 60)
				label.BackgroundTransparency = 1
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Text = '0'
				label.TextColor3 = Color3.new(0, 1, 0)
				label.TextSize = 18
				label.RichText = true
				label.Font = Enum.Font.Arial
				label.Visible = Scaffold.Enabled
				label.Parent = vape.gui
			else
				label:Destroy()
				label = nil
			end
		end
	})
end)
	
run(function()
	local StaffDetector
	local Mode
	local Clans
	local Party
	local Profile
	local Users
	local blacklistedclans = {'gg', 'gg2', 'DV', 'DV2'}
	local blacklisteduserids = {1502104539, 3826146717, 4531785383, 1049767300, 4926350670, 653085195, 184655415, 2752307430, 5087196317, 5744061325, 1536265275}
	local joined = {}
	
	local function getRole(plr, id)
		local suc, res = pcall(function()
			return plr:GetRankInGroup(id)
		end)
		if not suc then
			notif('StaffDetector', res, 30, 'alert')
		end
		return suc and res or 0
	end
	
	local function staffFunction(plr, checktype)
		if not vape.Loaded then
			repeat task.wait() until vape.Loaded
		end
	
		notif('StaffDetector', 'Staff Detected ('..checktype..'): '..plr.Name..' ('..plr.UserId..')', 60, 'alert')
		whitelist.customtags[plr.Name] = {{text = 'GAME STAFF', color = Color3.new(1, 0, 0)}}
	
		if Party.Enabled and not checktype:find('clan') then
			bedwars.PartyController:leaveParty()
		end
	
		if Mode.Value == 'Uninject' then
			task.spawn(function()
				vape:Uninject()
			end)
			game:GetService('StarterGui'):SetCore('SendNotification', {
				Title = 'StaffDetector',
				Text = 'Staff Detected ('..checktype..')\n'..plr.Name..' ('..plr.UserId..')',
				Duration = 60,
			})
		elseif Mode.Value == 'Requeue' then
			bedwars.QueueController:joinQueue(store.queueType)
		elseif Mode.Value == 'Profile' then
			vape.Save = function() end
			if vape.Profile ~= Profile.Value then
				vape:Load(true, Profile.Value)
			end
		elseif Mode.Value == 'AutoConfig' then
			local safe = {'AutoClicker', 'Reach', 'Sprint', 'HitFix', 'StaffDetector'}
			vape.Save = function() end
			for i, v in vape.Modules do
				if not (table.find(safe, i) or v.Category == 'Render') then
					if v.Enabled then
						v:Toggle()
					end
					v:SetBind('')
				end
			end
		end
	end
	
	local function checkFriends(list)
		for _, v in list do
			if joined[v] then
				return joined[v]
			end
		end
		return nil
	end
	
	local function checkJoin(plr, connection)
		if not plr:GetAttribute('Team') and plr:GetAttribute('Spectator') and not bedwars.Store:getState().Game.customMatch then
			connection:Disconnect()
			local tab, pages = {}, playersService:GetFriendsAsync(plr.UserId)
			for _ = 1, 4 do
				for _, v in pages:GetCurrentPage() do
					table.insert(tab, v.Id)
				end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
	
			local friend = checkFriends(tab)
			if not friend then
				staffFunction(plr, 'impossible_join')
				return true
			else
				notif('StaffDetector', string.format('Spectator %s joined from %s', plr.Name, friend), 20, 'warning')
			end
		end
	end
	
	local function playerAdded(plr)
		joined[plr.UserId] = plr.Name
		if plr == lplr then return end
	
		if table.find(blacklisteduserids, plr.UserId) or table.find(Users.ListEnabled, tostring(plr.UserId)) then
			staffFunction(plr, 'blacklisted_user')
		elseif getRole(plr, 5774246) >= 100 then
			staffFunction(plr, 'staff_role')
		else
			local connection
			connection = plr:GetAttributeChangedSignal('Spectator'):Connect(function()
				checkJoin(plr, connection)
			end)
			StaffDetector:Clean(connection)
			if checkJoin(plr, connection) then
				return
			end
	
			if not plr:GetAttribute('ClanTag') then
				plr:GetAttributeChangedSignal('ClanTag'):Wait()
			end
	
			if table.find(blacklistedclans, plr:GetAttribute('ClanTag')) and vape.Loaded and Clans.Enabled then
				connection:Disconnect()
				staffFunction(plr, 'blacklisted_clan_'..plr:GetAttribute('ClanTag'):lower())
			end
		end
	end
	
	StaffDetector = vape.Categories.Utility:CreateModule({
		Name = 'StaffDetector',
		Function = function(callback)
			if callback then
				StaffDetector:Clean(playersService.PlayerAdded:Connect(playerAdded))
				for _, v in playersService:GetPlayers() do
					task.spawn(playerAdded, v)
				end
			else
				table.clear(joined)
			end
		end,
		Tooltip = 'Detects people with a staff rank ingame'
	})
	Mode = StaffDetector:CreateDropdown({
		Name = 'Mode',
		List = {'Uninject', 'Profile', 'Requeue', 'AutoConfig', 'Notify'},
		Function = function(val)
			if Profile.Object then
				Profile.Object.Visible = val == 'Profile'
			end
		end
	})
	Clans = StaffDetector:CreateToggle({
		Name = 'Blacklist clans',
		Default = true
	})
	Party = StaffDetector:CreateToggle({
		Name = 'Leave party'
	})
	Profile = StaffDetector:CreateTextBox({
		Name = 'Profile',
		Default = 'default',
		Darker = true,
		Visible = false
	})
	Users = StaffDetector:CreateTextList({
		Name = 'Users',
		Placeholder = 'player (userid)'
	})
	
	task.spawn(function()
		repeat task.wait(1) until vape.Loaded or vape.Loaded == nil
		if vape.Loaded and not StaffDetector.Enabled then
			StaffDetector:Toggle()
		end
	end)
end)
	
run(function()
	TrapDisabler = vape.Categories.Utility:CreateModule({
		Name = 'TrapDisabler',
		Tooltip = 'Disables Snap Traps'
	})
end)
	
run(function()
	resolveCategory('World'):CreateModule({
		Name = 'Anti-AFK',
				Function = function(callback)
			if callback then
				if not canDebug or type(getconnections) ~= 'function' then
					local virtualUser = game:GetService('VirtualUser')
					vape.Modules['Anti-AFK']:Clean(lplr.Idled:Connect(function()
						virtualUser:CaptureController()
						virtualUser:ClickButton2(Vector2.zero)
					end))
					vape.Modules['Anti-AFK']:Clean(task.spawn(function()
						repeat
							pcall(function()
								bedwars.Handler:Get('AfkInfo'):Fire('SendToServer', {afk = false})
							end)
							task.wait(30)
						until not vape.Modules['Anti-AFK'].Enabled
					end))
					return
				end
				for _, v in getconnections(lplr.Idled) do
					v:Disconnect()
				end
	
				for _, v in getconnections(runService.Heartbeat) do
					if type(v.Function) == 'function' and table.find(debug.getconstants(v.Function), remotes.AfkStatus) then
						v:Disconnect()
					end
				end
	
				bedwars.Client:Get(remotes.AfkStatus):SendToServer({
					afk = false
				})
			end
		end,
		Tooltip = 'Lets you stay ingame without getting kicked'
	})
end)
	
run(function()
	local AutoSuffocate
	local Range
	local LimitItem
	
	local function fixPosition(pos)
		return bedwars.BlockController:getBlockPosition(pos) * 3
	end
	
	AutoSuffocate = resolveCategory('World'):CreateModule({
		Name = 'AutoSuffocate',
		Function = function(callback)
			if callback then
				repeat
					local item = store.hand.toolType == 'block' and store.hand.tool.Name or not LimitItem.Enabled and getWool()
	
					if item then
						local plrs = entitylib.AllPosition({
							Part = 'RootPart',
							Range = Range.Value,
							Players = true
						})
	
						for _, ent in plrs do
							local needPlaced = {}
	
							for _, side in Enum.NormalId:GetEnumItems() do
								side = Vector3.fromNormalId(side)
								if side.Y ~= 0 then continue end
	
								side = fixPosition(ent.RootPart.Position + side * 2)
								if not getPlacedBlock(side) then
									table.insert(needPlaced, side)
								end
							end
	
							if #needPlaced < 3 then
								table.insert(needPlaced, fixPosition(ent.Head.Position))
								table.insert(needPlaced, fixPosition(ent.RootPart.Position - Vector3.new(0, 1, 0)))
	
								for _, pos in needPlaced do
									if not getPlacedBlock(pos) then
										task.spawn(bedwars.placeBlock, pos, item)
										break
									end
								end
							end
						end
					end
	
					task.wait(0.09)
				until not AutoSuffocate.Enabled
			end
		end,
		Tooltip = 'Places blocks on nearby confined entities'
	})
	Range = AutoSuffocate:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 20,
		Default = 20,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	LimitItem = AutoSuffocate:CreateToggle({
		Name = 'Limit to Items',
		Default = true
	})
end)
	
run(function()
	local AutoTool
	local Mode
	local Delay = {}
	local SwitchBack
	local BreakEvent
	local Looking, Deadline, Previous, Switching = nil, 0, nil, false
	local function IsMining()
		local Mining = store.breakTool
		return Mining ~= nil and Mining.expires > tick() and not (Mining.session and Mining.session.Cancelled)
	end
	local function GetToolSlot(Block)
		if IsMining() or not Block or Block:GetAttribute("NoBreak") or Block:GetAttribute(("Team"..(lplr:GetAttribute("Team") or 0).."NoBreak")) then
			return
		end
		local Meta = itemMeta(Block.Name)
		local Tool = Meta and Meta.block and store.tools[Meta.block.breakType]
		if not Tool or (store.hand and store.hand.tool == Tool.tool) then
			return
		end
		for i, v in store.inventory.hotbar do
			if v.item and v.item.itemType == Tool.itemType then
				return i - 1
			end
		end
		return
	end
	local function GetTargetBlock()
		if not canDebug then
			local lib = vape.Libraries.cheatengine
			local target = lib and lib.BlockTarget
			if target and type(target.GetBlock) == 'function' then
				local ok, res = pcall(target.GetBlock)
				if ok then return res end
			end
		end
		local Placer = store.blockPlacer or (bedwars.BlockPlacementController and bedwars.BlockPlacementController.blockPlacer)
		local Selector = Placer and Placer.clientManager and Placer.clientManager:getBlockSelector()
		local Info = Selector and Selector:getMouseInfo(1, {ray = not inputService.KeyboardEnabled and gameCamera:ScreenPointToRay(gameCamera.ViewportSize.X / 2, gameCamera.ViewportSize.Y / 2 - guiService:GetGuiInset().Y) or nil})
		return Info and Info.target and Info.target.blockInstance or nil
	end
	local function SwitchTo(Slot)
		if Switching then
			return
		end
		Switching = true
		task.spawn(function()
			if not IsMining() then
				hotbarSwitch(Slot)
			end
			Switching = false
		end)
	end
	AutoTool = resolveCategory('World'):CreateModule({
		Name = 'AutoTool',
		Function = function(Callback)
			if Callback then
				Looking, Deadline, Previous, Switching = nil, 0, nil, false
				local Event = Instance.new("BindableEvent")
				BreakEvent = Event
				AutoTool:Clean(Event)
				AutoTool:Clean(Event.Event:Connect(function()
					contextActionService:CallFunction("block-break", Enum.UserInputState.Begin, newproxy(true))
				end))
				AutoTool:Clean(runService.Heartbeat:Connect(function()
					if not entitylib.isAlive or IsMining() then
						return
					end
					if Mode.Value ~= "Look" and (canDebug or not inputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
						Looking = nil
						return
					end
					local HeldMeta = store.hand.tool and itemMeta(store.hand.tool.Name)
					if not (HeldMeta and HeldMeta.breakBlock) then
						Looking, Previous = nil, nil
						return
					end
					local Block = GetTargetBlock()
					if not Block then
						Looking = nil
						if Mode.Value == "Look" and SwitchBack.Enabled and Previous then
							SwitchTo(Previous)
							Previous = nil
						end
						return
					end
					if Block ~= Looking then
						Looking, Deadline = Block, tick() + (Mode.Value == "Look" and Delay:GetRandomValue() or 0)
						return
					end
					if tick() < Deadline then
						return
					end
					local Slot = GetToolSlot(Block)
					if Slot then
						Previous = Previous or (store.hand.tool and getHotbar(store.hand.tool) or nil)
						SwitchTo(Slot)
					end
				end))
				bedwars.BlockBreakCallbacks.AutoTool = function(self, Maid, MouseRay, ...)
					if Mode.Value == "Break" then
						local Info = self.clientManager:getBlockSelector():getMouseInfo(1, {ray = MouseRay})
						local Slot = GetToolSlot(Info and Info.target and Info.target.blockInstance or nil)
						if Slot then
							task.spawn(function()
								if not AutoTool.Enabled or BreakEvent ~= Event or IsMining() then return end
								if hotbarSwitch(Slot) and AutoTool.Enabled and BreakEvent == Event and inputService:IsMouseButtonPressed(0) then
									Event:Fire()
								end
							end)
						end
					end
				end
			else
				Looking, Previous = nil, nil
				bedwars.BlockBreakCallbacks.AutoTool = nil
				BreakEvent = nil
			end
		end,
		Tooltip = "Automatically selects the correct tool"
	})
	Mode = AutoTool:CreateDropdown({
		Name = "Mode",
		List = {"Look", "Break"},
		Function = function(Val)
			if Delay.Object then
				Delay.Object.Visible = Val == "Look"
				SwitchBack.Object.Visible = Val == "Look"
			end
		end,
		Default = "Break",
		Tooltip = "Look swaps while you are still aiming at the block, Break swaps on the first hit like it used to"
	})
	Delay = AutoTool:CreateTwoSlider({
		Name = "Delay",
		Min = 0,
		Max = 1,
		Decimal = 100,
		DefaultMin = 0.06,
		DefaultMax = 0.16,
		Darker = true,
		Suffix = "seconds",
		Tooltip = "How long you have to be looking at the block before it swaps"
	})
	SwitchBack = AutoTool:CreateToggle({
		Name = "Switch back",
		Darker = true,
		Tooltip = "Puts the item you were holding back once you look away"
	})
end)
	
run(function()
	local BedProtector
	
	local function getBedNear()
		local localPosition = entitylib.isAlive and entitylib.character.RootPart.Position or Vector3.zero
		for _, v in collectionService:GetTagged('bed') do
			if (localPosition - v.Position).Magnitude < 20 and v:GetAttribute('Team'..(lplr:GetAttribute('Team') or -1)..'NoBreak') then
				return v
			end
		end
	end
	
	local function getBlocks()
		local blocks = {}
		for _, item in store.inventory.inventory.items do
			local block = itemMeta(item.itemType).block
			if block then
				table.insert(blocks, {item.itemType, block.health})
			end
		end
		table.sort(blocks, function(a, b) 
			return a[2] > b[2]
		end)
		return blocks
	end
	
	local function getPyramid(size, grid)
		local positions = {}
		for h = size, 0, -1 do
			for w = h, 0, -1 do
				table.insert(positions, Vector3.new(w, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), ((h + 1) - w)) * grid)
				table.insert(positions, Vector3.new(w, (size - h), (h - w) * -1) * grid)
				table.insert(positions, Vector3.new(w * -1, (size - h), (h - w) * -1) * grid)
			end
		end
		return positions
	end
	
	BedProtector = resolveCategory('World'):CreateModule({
		Name = 'BedProtector',
		Function = function(callback)
			if callback then
				local bed = getBedNear()
				bed = bed and bed.Position or nil
				if bed then
					for i, block in getBlocks() do
						for _, pos in getPyramid(i, 3) do
							if not BedProtector.Enabled then break end
							if getPlacedBlock(bed + pos) then continue end
							bedwars.placeBlock(bed + pos, block[1], false)
						end
					end
					if BedProtector.Enabled then 
						BedProtector:Toggle() 
					end
				else
					notif('BedProtector', 'Unable to locate bed', 5)
					BedProtector:Toggle()
				end
			end
		end,
		Tooltip = 'Automatically places strong blocks around the bed.'
	})
end)
	
run(function()
	local ChestSteal
	local Range
	local Open
	local Skywars
	local Delays = {}
	
	local function lootChest(chest)
		chest = chest and chest.Value or nil
		local chestitems = chest and chest:GetChildren() or {}
		if #chestitems > 1 and (Delays[chest] or 0) < tick() then
			Delays[chest] = tick() + 0.2
			bedwars.Client:GetNamespace('Inventory'):Get('SetObservedChest'):SendToServer(chest)
	
			for _, v in chestitems do
				if v:IsA('Accessory') then
					task.spawn(function()
						pcall(function()
							bedwars.Client:GetNamespace('Inventory'):Get('ChestGetItem'):CallServer(chest, v)
						end)
					end)
				end
			end
	
			bedwars.Client:GetNamespace('Inventory'):Get('SetObservedChest'):SendToServer(nil)
		end
	end
	
	ChestSteal = resolveCategory('World'):CreateModule({
		Name = 'ChestSteal',
		Function = function(callback)
			if callback then
				local chests = collection('chest', ChestSteal)
				repeat task.wait() until store.queueType ~= 'bedwars_test'
				if (not Skywars.Enabled) or store.queueType:find('skywars') then
					repeat
						if entitylib.isAlive and store.matchState ~= 2 then
							if Open.Enabled then
								if bedwars.AppController:isAppOpen('ChestApp') then
									lootChest(lplr.Character:FindFirstChild('ObservedChestFolder'))
								end
							else
								local localPosition = entitylib.character.RootPart.Position
								for _, v in chests do
									if (localPosition - v.Position).Magnitude <= Range.Value then
										lootChest(v:FindFirstChild('ChestFolderValue'))
									end
								end
							end
						end
						task.wait(0.1)
					until not ChestSteal.Enabled
				end
			end
		end,
		Tooltip = 'Grabs items from near chests.'
	})
	Range = ChestSteal:CreateSlider({
		Name = 'Range',
		Min = 0,
		Max = 18,
		Default = 18,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	Open = ChestSteal:CreateToggle({Name = 'GUI Check'})
	Skywars = ChestSteal:CreateToggle({
		Name = 'Only Skywars',
		Function = function()
			if ChestSteal.Enabled then
				ChestSteal:Toggle()
				ChestSteal:Toggle()
			end
		end,
		Default = true
	})
end)
	
run(function()
	local Schematica
	local File
	local Mode
	local Transparency
	local parts, guidata, poschecklist = {}, {}, {}
	local point1, point2
	
	for x = -3, 3, 3 do
		for y = -3, 3, 3 do
			for z = -3, 3, 3 do
				if Vector3.new(x, y, z) ~= Vector3.zero then
					table.insert(poschecklist, Vector3.new(x, y, z))
				end
			end
		end
	end
	
	local function checkAdjacent(pos)
		for _, v in poschecklist do
			if getPlacedBlock(pos + v) then return true end
		end
		return false
	end
	
	local function getPlacedBlocksInPoints(s, e)
		local list, blocks = {}, bedwars.BlockController:getStore()
		for x = (e.X > s.X and s.X or e.X), (e.X > s.X and e.X or s.X) do
			for y = (e.Y > s.Y and s.Y or e.Y), (e.Y > s.Y and e.Y or s.Y) do
				for z = (e.Z > s.Z and s.Z or e.Z), (e.Z > s.Z and e.Z or s.Z) do
					local vec = Vector3.new(x, y, z)
					local block = blocks:getBlockAt(vec)
					if block and block:GetAttribute('PlacedByUserId') == lplr.UserId then
						list[vec] = block
					end
				end
			end
		end
		return list
	end
	
	local function loadMaterials()
		for _, v in guidata do 
			v:Destroy() 
		end
		local suc, read = pcall(function() 
			return isfile(File.Value) and httpService:JSONDecode(readfile(File.Value)) 
		end)
	
		if suc and read then
			local items = {}
			for _, v in read do 
				items[v[2]] = (items[v[2]] or 0) + 1 
			end
			
			for i, v in items do
				local holder = Instance.new('Frame')
				holder.Size = UDim2.new(1, 0, 0, 32)
				holder.BackgroundTransparency = 1
				holder.Parent = Schematica.Children
				local icon = Instance.new('ImageLabel')
				icon.Size = UDim2.fromOffset(24, 24)
				icon.Position = UDim2.fromOffset(4, 4)
				icon.BackgroundTransparency = 1
				icon.Image = bedwars.getIcon({itemType = i}, true)
				icon.Parent = holder
				local text = Instance.new('TextLabel')
				text.Size = UDim2.fromOffset(100, 32)
				text.Position = UDim2.fromOffset(32, 0)
				text.BackgroundTransparency = 1
				text.Text = (itemMeta(i).displayName or i)..': '..v
				text.TextXAlignment = Enum.TextXAlignment.Left
				text.TextColor3 = uipallet.Text
				text.TextSize = 14
				text.FontFace = uipallet.Font
				text.Parent = holder
				table.insert(guidata, holder)
			end
			table.clear(read)
			table.clear(items)
		end
	end
	
	local function save()
		if point1 and point2 then
			local tab = getPlacedBlocksInPoints(point1, point2)
			local savetab = {}
			point1 = point1 * 3
			for i, v in tab do
				i = bedwars.BlockController:getBlockPosition(CFrame.lookAlong(point1, entitylib.character.RootPart.CFrame.LookVector):PointToObjectSpace(i * 3)) * 3
				table.insert(savetab, {
					{
						x = i.X, 
						y = i.Y, 
						z = i.Z
					}, 
					v.Name
				})
			end
			point1, point2 = nil, nil
			writefile(File.Value, httpService:JSONEncode(savetab))
			notif('Schematica', 'Saved '..getTableSize(tab)..' blocks', 5)
			loadMaterials()
			table.clear(tab)
			table.clear(savetab)
		else
			local mouseinfo = bedwars.BlockBreaker.clientManager:getBlockSelector():getMouseInfo(0)
			if mouseinfo and mouseinfo.target then
				if point1 then
					point2 = mouseinfo.target.blockRef.blockPosition
					notif('Schematica', 'Selected position 2, toggle again near position 1 to save it', 3)
				else
					point1 = mouseinfo.target.blockRef.blockPosition
					notif('Schematica', 'Selected position 1', 3)
				end
			end
		end
	end
	
	local function load(read)
		local mouseinfo = bedwars.BlockBreaker.clientManager:getBlockSelector():getMouseInfo(0)
		if mouseinfo and mouseinfo.target then
			local position = CFrame.new(mouseinfo.placementPosition * 3) * CFrame.Angles(0, math.rad(math.round(math.deg(math.atan2(-entitylib.character.RootPart.CFrame.LookVector.X, -entitylib.character.RootPart.CFrame.LookVector.Z)) / 45) * 45), 0)
	
			for _, v in read do
				local blockpos = bedwars.BlockController:getBlockPosition((position * CFrame.new(v[1].x, v[1].y, v[1].z)).p) * 3
				if parts[blockpos] then continue end
				local handler = bedwars.BlockController:getHandlerRegistry():getHandler(v[2]:find('wool') and getWool() or v[2])
				if handler then
									local okp, part = pcall(function() return handler:place(blockpos / 3, 0) end)
				if not okp or not part then continue end
				part.Transparency = Transparency.Value
					part.CanCollide = false
					part.Anchored = true
					part.Parent = workspace
					parts[blockpos] = part
				end
			end
			table.clear(read)
	
			repeat
				if entitylib.isAlive then
					local localPosition = entitylib.character.RootPart.Position
					for i, v in parts do
						if (i - localPosition).Magnitude < 60 and checkAdjacent(i) then
							if not Schematica.Enabled then break end
							if not getItem(v.Name) then continue end
							bedwars.placeBlock(i, v.Name, false)
							task.delay(0.1, function()
								local block = getPlacedBlock(i)
								if block then
									v:Destroy()
									parts[i] = nil
								end
							end)
						end
					end
				end
				task.wait()
			until getTableSize(parts) <= 0
	
			if getTableSize(parts) <= 0 and Schematica.Enabled then
				notif('Schematica', 'Finished building', 5)
				Schematica:Toggle()
			end
		end
	end
	
	Schematica = resolveCategory('World'):CreateModule({
		Name = 'Schematica',
		Function = function(callback)
			if callback then
				if not File.Value:find('.json') then
					notif('Schematica', 'Invalid file', 3)
					Schematica:Toggle()
					return
				end
	
				if Mode.Value == 'Save' then
					save()
					Schematica:Toggle()
				else
					local suc, read = pcall(function() 
						return isfile(File.Value) and httpService:JSONDecode(readfile(File.Value)) 
					end)
	
					if suc and read then
						load(read)
					else
						notif('Schematica', 'Missing / corrupted file', 3)
						Schematica:Toggle()
					end
				end
			else
				for _, v in parts do 
					v:Destroy() 
				end
				table.clear(parts)
			end
		end,
		Tooltip = 'Save and load placements of buildings'
	})
	File = Schematica:CreateTextBox({
		Name = 'File',
		Function = function()
			loadMaterials()
			point1, point2 = nil, nil
		end
	})
	Mode = Schematica:CreateDropdown({
		Name = 'Mode',
		List = {'Load', 'Save'}
	})
	Transparency = Schematica:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Default = 0.7,
		Decimal = 10,
		Function = function(val)
			for _, v in parts do 
				v.Transparency = val 
			end
		end
	})
end)
	
run(function()
	local ArmorSwitch
	local Mode
	local Targets
	local Range
	
	ArmorSwitch = vape.Categories.Inventory:CreateModule({
		Name = 'ArmorSwitch',
		Function = function(callback)
			if callback then
				if Mode.Value == 'Toggle' then
					repeat
						local state = entitylib.EntityPosition({
							Part = 'RootPart',
							Range = Range.Value,
							Players = Targets.Players.Enabled,
							NPCs = Targets.NPCs.Enabled,
							Wallcheck = Targets.Walls.Enabled
						}) and true or false
	
						for i = 0, 2 do
							if (store.inventory.inventory.armor[i + 1] ~= 'empty') ~= state and ArmorSwitch.Enabled then
								bedwars.Store:dispatch({
									type = 'InventorySetArmorItem',
									item = store.inventory.inventory.armor[i + 1] == 'empty' and state and getBestArmor(i) or nil,
									armorSlot = i
								})
								vapeEvents.InventoryChanged.Event:Wait()
							end
						end
						task.wait(0.1)
					until not ArmorSwitch.Enabled
				else
					ArmorSwitch:Toggle()
					for i = 0, 2 do
						bedwars.Store:dispatch({
							type = 'InventorySetArmorItem',
							item = store.inventory.inventory.armor[i + 1] == 'empty' and getBestArmor(i) or nil,
							armorSlot = i
						})
						vapeEvents.InventoryChanged.Event:Wait()
					end
				end
			end
		end,
		Tooltip = 'Puts on / takes off armor when toggled for baiting.'
	})
	Mode = ArmorSwitch:CreateDropdown({
		Name = 'Mode',
		List = {'Toggle', 'On Key'}
	})
	Targets = ArmorSwitch:CreateTargets({
		Players = true,
		NPCs = true
	})
	Range = ArmorSwitch:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)
	
-- [v3] AutoBank removed
	
run(function()
    local AutoBuy
    local Sword
    local Armor
    local Bow
    local Wool
    local Upgrades
    local TierCheck
    local BedwarsCheck
    local GUI
    local SmartCheck
    local Custom = {}
    local CustomPost = {}
    local UpgradeToggles = {}
    local Functions, id = {}, {}
    local Callbacks = {Custom, Functions, CustomPost}
    local npctick = tick()

    -- ============================================================
    -- ティア定義テーブル
    -- ============================================================
    local swords = {
        'wood_sword',
        'stone_sword',
        'iron_sword',
        'diamond_sword',
        'emerald_sword'
    }

    local armors = {
        'none',
        'leather_chestplate',
        'iron_chestplate',
        'diamond_chestplate',
        'emerald_chestplate'
    }

    local axes = {
        'none',
        'wood_axe',
        'stone_axe',
        'iron_axe',
        'diamond_axe'
    }

    local pickaxes = {
        'none',
        'wood_pickaxe',
        'stone_pickaxe',
        'iron_pickaxe',
        'diamond_pickaxe'
    }

    -- ============================================================
    -- ヘルパー関数
    -- ============================================================

    local function getShopNPC()
        local shop, items, upgrades, newid = nil, false, false, nil
        if entitylib.isAlive then
            local localPosition = entitylib.character.RootPart.Position
            for _, v in store.shop do
                if (v.RootPart.Position - localPosition).Magnitude <= 20 then
                    shop = v.Upgrades or v.Shop or nil
                    upgrades = upgrades or v.Upgrades
                    items = items or v.Shop
                    newid = v.Shop and v.Id or newid
                end
            end
        end
        return shop, items, upgrades, newid
    end

    local function canBuy(item, currencytable, amount)
        amount = amount or 1
        if not item then return false end
        if not item.currency or not item.price then return false end
        if not currencytable[item.currency] then
            local currency = getItem(item.currency)
            currencytable[item.currency] = currency and currency.amount or 0
        end
        if item.ignoredByKit and table.find(item.ignoredByKit, store.equippedKit or '') then
            return false
        end
        if item.lockedByForge or item.disabled then
            return false
        end
        if item.require and item.require.teamUpgrade then
            if (bedwars.Store:getState().Bedwars.teamUpgrades[item.require.teamUpgrade.upgradeId] or -1)
                < item.require.teamUpgrade.lowestTierIndex then
                return false
            end
        end
        return currencytable[item.currency] >= (item.price * amount)
    end

    -- nilガード強化版 buyItem
    local function buyItem(item, currencytable)
        if not id then return end
        if not item then return end
        if not item.itemType or not item.currency or not item.price then return end

        local meta = itemMeta(item.itemType)
        notif('AutoBuy', 'Bought ' .. (meta and meta.displayName or item.itemType), 3)

        local remote = bedwars.Client:Get('BedwarsPurchaseItem')
        if not remote then
            notif('AutoBuy', 'Remote not found: BedwarsPurchaseItem', 3)
            return
        end

        if type(remote.CallServerAsync) ~= 'function' then
            if type(remote.SendToServer) == 'function' then
                remote:SendToServer({
                    shopItem = item,
                    shopId = id
                })
            end
            currencytable[item.currency] -= item.price
            return
        end

        local promise = remote:CallServerAsync({
            shopItem = item,
            shopId = id
        })

        if promise and type(promise.andThen) == 'function' then
            promise:andThen(function(suc)
                if suc then
                    bedwars.AudioManager:playAudio(bedwars.SoundList.BEDWARS_PURCHASE_ITEM)
                    bedwars.Store:dispatch({
                        type = 'BedwarsAddItemPurchased',
                        itemType = item.itemType
                    })
                    			if item.tiered and bedwars.BedwarsShopController then
				bedwars.BedwarsShopController.alreadyPurchasedMap[item.itemType] = true
			end
                end
            end)
        end

        currencytable[item.currency] -= item.price
    end

    -- getShopItem を安全に呼ぶラッパー
    local function safeGetShopItem(itemType)
        if not bedwars.Shop or type(bedwars.Shop.getShopItem) ~= 'function' then
            return nil
        end
        local ok, result = pcall(bedwars.Shop.getShopItem, itemType, lplr)
        return ok and result or nil
    end

    local function buyUpgrade(upgradeType, currencytable)
        if not Upgrades.Enabled then return end
        local upgrade = bedwars.TeamUpgradeMeta[upgradeType]
        if not upgrade then return end
        local currentUpgrades = bedwars.Store:getState().Bedwars.teamUpgrades[lplr:GetAttribute('Team')] or {}
        local currentTier = (currentUpgrades[upgradeType] or 0) + 1
        local bought = false
        for i = currentTier, #upgrade.tiers do
            local tier = upgrade.tiers[i]
            if tier.availableOnlyInQueue and not table.find(tier.availableOnlyInQueue, store.queueType) then
                continue
            end
            if canBuy({currency = 'diamond', price = tier.cost}, currencytable) then
                notif('AutoBuy', 'Bought ' .. (upgrade.name == 'Armor' and 'Protection' or upgrade.name) .. ' ' .. i, 3)
                local remote = bedwars.Client:Get('RequestPurchaseTeamUpgrade')
                if remote and type(remote.CallServerAsync) == 'function' then
                    remote:CallServerAsync(upgradeType)
                end
                currencytable.diamond -= tier.cost
                bought = true
            else
                break
            end
        end
        return bought
    end

    local function buyTool(tool, tools, currencytable)
        local bought, buyable = false
        tool = tool
            and table.find(tools, tool.itemType)
            and table.find(tools, tool.itemType) + 1
            or math.huge
        for i = tool, #tools do
            local v = safeGetShopItem(tools[i])
            if canBuy(v, currencytable) then
                if SmartCheck.Enabled and itemMeta(tools[i]).breakBlock and i > 2 then
                    if Armor.Enabled then
                        local currentarmor = store.inventory.inventory.armor[2]
                        currentarmor = currentarmor and currentarmor ~= 'empty' and currentarmor.itemType or 'none'
                        if (table.find(armors, currentarmor) or 3) < 3 then break end
                    end
                    if Sword.Enabled then
                        if store.tools.sword and (table.find(swords, store.tools.sword.itemType) or 2) < 2 then
                            break
                        end
                    end
                end
                bought = true
                buyable = v
            end
            if TierCheck.Enabled and v and v.nextTier then break end
        end
        if buyable then
            buyItem(buyable, currencytable)
        end
        return bought
    end

    -- ============================================================
    -- AutoBuy モジュール本体
    -- ============================================================
    AutoBuy = vape.Categories.Inventory:CreateModule({
        Name = 'AutoBuy',
        Function = function(callback)
            if callback then
                repeat task.wait() until store.queueType ~= 'bedwars_test'
                if BedwarsCheck.Enabled and not store.queueType:find('bedwars') then return end

                local lastupgrades
                AutoBuy:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(function()
                    if (npctick - tick()) > 1 then npctick = tick() end
                end))

                repeat
                    local npc, shop, upgrades, newid = getShopNPC()
                    id = newid

                    if GUI.Enabled then
                        if not (bedwars.AppController:isAppOpen('BedwarsItemShopApp')
                            or bedwars.AppController:isAppOpen('TeamUpgradeApp')) then
                            npc = nil
                        end
                    end

                    if npc and lastupgrades ~= upgrades then
                        if (npctick - tick()) > 1 then npctick = tick() end
                        lastupgrades = upgrades
                    end

                    if npc and npctick <= tick() and store.matchState ~= 2 and store.shopLoaded then
                        local currencytable = {}
                        local waitcheck
                        for _, tab in Callbacks do
                            for _, cb in tab do
                                if type(cb) == 'function' and cb(currencytable, shop, upgrades) then
                                    waitcheck = true
                                end
                            end
                        end
                        npctick = tick() + (waitcheck and 0.4 or math.huge)
                    end

                    task.wait(0.1)
                until not AutoBuy.Enabled
            else
                npctick = tick()
            end
        end,
        Tooltip = 'Automatically buys items when you go near the shop'
    })

    -- ============================================================
    -- [1] Armor
    -- ============================================================
    Armor = AutoBuy:CreateToggle({
        Name = 'Buy Armor',
        Function = function(callback)
            npctick = tick()
            Functions[1] = callback and function(currencytable, shop)
                if not shop then return end
                local currentarmor = store.inventory.inventory.armor[2] ~= 'empty'
                    and store.inventory.inventory.armor[2]
                    or getBestArmor(1)
                currentarmor = currentarmor and currentarmor.itemType or 'none'
                return buyTool({itemType = currentarmor}, armors, currencytable)
            end or nil
        end,
        Default = true
    })

    -- ============================================================
    -- [2] Sword
    -- ============================================================
    Sword = AutoBuy:CreateToggle({
        Name = 'Buy Sword',
        Function = function(callback)
            npctick = tick()
            Functions[2] = callback and function(currencytable, shop)
                if not shop then return end
                			local list = table.clone(swords)
			local kitSwords = {ice_queen = 'ice_sword', ember = 'infernal_saber', lumen = 'light_sword'}
			for _, kit in (store.equippedKits or {}) do
				if kit == 'dasher' then
					list = {'wood_dao', 'stone_dao', 'iron_dao', 'diamond_dao', 'emerald_dao'}
					break
				elseif kitSwords[kit] then
					list[5] = kitSwords[kit]
				end
			end
			return buyTool(store.tools.sword, list, currencytable)
            end or nil
        end
    })

    -- ============================================================
    -- [3] Axe
    -- ============================================================
    AutoBuy:CreateToggle({
        Name = 'Buy Axe',
        Function = function(callback)
            npctick = tick()
            Functions[3] = callback and function(currencytable, shop)
                if not shop then return end
                return buyTool(store.tools.wood or {itemType = 'none'}, axes, currencytable)
            end or nil
        end
    })

    -- ============================================================
    -- [4] Pickaxe
    -- ============================================================
    AutoBuy:CreateToggle({
        Name = 'Buy Pickaxe',
        Function = function(callback)
            npctick = tick()
            Functions[4] = callback and function(currencytable, shop)
                if not shop then return end
                return buyTool(store.tools.stone, pickaxes, currencytable)
            end or nil
        end
    })

    -- ============================================================
    -- [50] Bow  (Bow → Arrows(96) → Crossbow → Arrows(96))
    -- ============================================================
    Bow = AutoBuy:CreateToggle({
        Name = 'Buy Bow',
        Function = function(callback)
            npctick = tick()
            Functions[50] = callback and function(currencytable, shop)
                if not shop then return end
                local bought = false

                local hasBow = getItem('wood_bow')
                local hasCrossbow = getItem('wood_crossbow')
                    or getItem('tactical_crossbow')
                    or getItem('headhunter')

                -- 1) Bow (24 iron) — crossbow所持時はスキップ（ダウングレード防止）
                if not hasBow and not hasCrossbow then
                    local bow = safeGetShopItem('wood_bow')
                    if bow and canBuy(bow, currencytable) then
                        buyItem(bow, currencytable)
                        bought = true
                    end
                end

                -- 2) Arrows: 目標96個、鉄が足りないなら買える分だけ
                local arrow = safeGetShopItem('arrow')
                if arrow then
                    local arrowItem = getItem('arrow')
                    local currentArrows = arrowItem and arrowItem.amount or 0
                    local needed = 96 - currentArrows
                    if needed > 0 then
                        local perBuy = arrow.amount or 8
                        local buysNeeded = math.ceil(needed / perBuy)
                        -- 鉄残高を確認（currencytableにまだ無ければ取得）
                        if currencytable.iron == nil then
                            local ironItem = getItem('iron')
                            currencytable.iron = ironItem and ironItem.amount or 0
                        end
                        local affordable = math.floor(currencytable.iron / arrow.price)
                        local buys = math.min(buysNeeded, affordable)
                        for _ = 1, buys do
                            buyItem(arrow, currencytable)
                            bought = true
                        end
                    end
                end

                -- 3) Crossbow (7 emerald)
                if not hasCrossbow then
                    local cb = safeGetShopItem('wood_crossbow')
                    if cb and canBuy(cb, currencytable) then
                        buyItem(cb, currencytable)
                        bought = true
                    end
                end

                -- 4) Arrows again: 目標96個、買える分だけ
                if arrow then
                    local arrowItem = getItem('arrow')
                    local currentArrows = arrowItem and arrowItem.amount or 0
                    local needed = 96 - currentArrows
                    if needed > 0 then
                        local perBuy = arrow.amount or 8
                        local buysNeeded = math.ceil(needed / perBuy)
                        if currencytable.iron == nil then
                            local ironItem = getItem('iron')
                            currencytable.iron = ironItem and ironItem.amount or 0
                        end
                        local affordable = math.floor(currencytable.iron / arrow.price)
                        local buys = math.min(buysNeeded, affordable)
                        for _ = 1, buys do
                            buyItem(arrow, currencytable)
                            bought = true
                        end
                    end
                end

                return bought
            end or nil
        end
    })

    -- ============================================================
    -- [51] Wool  (64個以上でスキップ / チームカラー自動対応)
    -- ============================================================
    Wool = AutoBuy:CreateToggle({
        Name = 'Buy Wool',
        Function = function(callback)
            npctick = tick()
            Functions[51] = callback and function(currencytable, shop)
                if not shop then return end

                local teamWool = 'wool_white'
                if bedwars.Shop and type(bedwars.Shop.getTeamWool) == 'function' then
                    teamWool = (bedwars.Shop.getTeamWoolById and bedwars.Shop.getTeamWoolById(lplr:GetAttribute('Team')))
				or bedwars.Shop.getTeamWool(lplr:GetAttribute('Team')) or 'wool_white'
                end

                local woolItem = getItem(teamWool, nil, true)
                local currentWool = woolItem and woolItem.amount or 0

                -- 64個以上あるなら買わない
                if currentWool < 64 then
                    local wool = safeGetShopItem(teamWool)
                    if wool and canBuy(wool, currencytable) then
                        buyItem(wool, currencytable)
                        return true
                    end
                end

                return false
            end or nil
        end
    })

    -- ============================================================
    -- Upgrades
    -- ============================================================
    Upgrades = AutoBuy:CreateToggle({
        Name = 'Buy Upgrades',
        Function = function(callback)
            for _, v in UpgradeToggles do
                v.Object.Visible = callback
            end
        end,
        Default = true
    })

    local count = 0
    for i, v in (bedwars.TeamUpgradeMeta or {}) do
        local toggleCount = count
        table.insert(UpgradeToggles, AutoBuy:CreateToggle({
            Name = 'Buy ' .. (v.name == 'Armor' and 'Protection' or v.name),
            Function = function(callback)
                npctick = tick()
                Functions[5 + toggleCount + (v.name == 'Armor' and 20 or 0)] =
                    callback and function(currencytable, shop, upgrades)
                        if not upgrades then return end
                        if v.disabledInQueue and table.find(v.disabledInQueue, store.queueType) then
                            return
                        end
                        return buyUpgrade(i, currencytable)
                    end or nil
            end,
            Darker = true,
            Default = (i == 'ARMOR' or i == 'DAMAGE')
        }))
        count += 1
    end

    -- ============================================================
    -- 共通オプション
    -- ============================================================
    TierCheck = AutoBuy:CreateToggle({Name = 'Tier Check'})

    BedwarsCheck = AutoBuy:CreateToggle({
        Name = 'Only Bedwars',
        Function = function()
            if AutoBuy.Enabled then
                AutoBuy:Toggle()
                AutoBuy:Toggle()
            end
        end,
        Default = true
    })

    GUI = AutoBuy:CreateToggle({Name = 'GUI check'})

    SmartCheck = AutoBuy:CreateToggle({
        Name = 'Smart check',
        Default = true,
        Tooltip = 'Buys iron armor before iron axe'
    })

    -- ============================================================
    -- Custom TextList
    -- ============================================================
    AutoBuy:CreateTextList({
        Name = 'Item',
        Placeholder = 'priority/item/amount/after',
        Function = function(list)
            table.clear(Custom)
            table.clear(CustomPost)
            for _, entry in list do
                local tab = entry:split('/')
                local ind = tonumber(tab[1])
                if ind then
                    (tab[4] and CustomPost or Custom)[ind] = function(currencytable, shop)
                        if not shop then return end
                        local itemType = tab[2]
                        if itemType == 'wool_white'
                            and bedwars.Shop
                            and type(bedwars.Shop.getTeamWool) == 'function' then
                            itemType = (bedwars.Shop.getTeamWoolById and bedwars.Shop.getTeamWoolById(lplr:GetAttribute('Team')))
						or bedwars.Shop.getTeamWool(lplr:GetAttribute('Team')) or itemType
                        end
                        local v = safeGetShopItem(itemType)
                        if v then
                            local item = getItem(itemType)
                            item = (item and tonumber(tab[3]) - item.amount or tonumber(tab[3])) // v.amount
                            if item > 0 and canBuy(v, currencytable, item) then
                                for _ = 1, item do
                                    buyItem(v, currencytable)
                                end
                                return true
                            end
                        end
                    end
                end
            end
        end
    })
end)
	
run(function()
	local AutoHotbar
	local Mode
	local Clear
	local List
	local Active
	
	local function CreateWindow(self)
		local selectedslot = 1
		local window = Instance.new('Frame')
		window.Name = 'HotbarGUI'
		window.Size = UDim2.fromOffset(660, 465)
		window.Position = UDim2.fromScale(0.5, 0.5)
		window.BackgroundColor3 = uipallet.Main
		window.AnchorPoint = Vector2.new(0.5, 0.5)
		window.Visible = false
		window.Parent = vape.gui.ScaledGui
		local title = Instance.new('TextLabel')
		title.Name = 'Title'
		title.Size = UDim2.new(1, -10, 0, 20)
		title.Position = UDim2.fromOffset(math.abs(title.Size.X.Offset), 12)
		title.BackgroundTransparency = 1
		title.Text = 'AutoHotbar'
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = uipallet.Text
		title.TextSize = 13
		title.FontFace = uipallet.Font
		title.Parent = window
		local divider = Instance.new('Frame')
		divider.Name = 'Divider'
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.Position = UDim2.fromOffset(0, 40)
		divider.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
		divider.BorderSizePixel = 0
		divider.Parent = window
		addBlur(window)
		local modal = Instance.new('TextButton')
		modal.Text = ''
		modal.BackgroundTransparency = 1
		modal.Modal = true
		modal.Parent = window
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = window
		local close = Instance.new('ImageButton')
		close.Name = 'Close'
		close.Size = UDim2.fromOffset(24, 24)
		close.Position = UDim2.new(1, -35, 0, 9)
		close.BackgroundColor3 = Color3.new(1, 1, 1)
		close.BackgroundTransparency = 1
		close.Image = getcustomasset('newvape/assets/new/close.png')
		close.ImageColor3 = color.Light(uipallet.Text, 0.2)
		close.ImageTransparency = 0.5
		close.AutoButtonColor = false
		close.Parent = window
		close.MouseEnter:Connect(function()
			close.ImageTransparency = 0.3
			tween:Tween(close, TweenInfo.new(0.2), {
				BackgroundTransparency = 0.6
			})
		end)
		close.MouseLeave:Connect(function()
			close.ImageTransparency = 0.5
			tween:Tween(close, TweenInfo.new(0.2), {
				BackgroundTransparency = 1
			})
		end)
		close.MouseButton1Click:Connect(function()
			window.Visible = false
			vape.gui.ScaledGui.ClickGui.Visible = true
		end)
		local closecorner = Instance.new('UICorner')
		closecorner.CornerRadius = UDim.new(1, 0)
		closecorner.Parent = close
		local bigslot = Instance.new('Frame')
		bigslot.Size = UDim2.fromOffset(110, 111)
		bigslot.Position = UDim2.fromOffset(11, 71)
		bigslot.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
		bigslot.Parent = window
		local bigslotcorner = Instance.new('UICorner')
		bigslotcorner.CornerRadius = UDim.new(0, 4)
		bigslotcorner.Parent = bigslot
		local bigslotstroke = Instance.new('UIStroke')
		bigslotstroke.Color = color.Light(uipallet.Main, 0.034)
		bigslotstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bigslotstroke.Parent = bigslot
		local slotnum = Instance.new('TextLabel')
		slotnum.Size = UDim2.fromOffset(80, 20)
		slotnum.Position = UDim2.fromOffset(25, 200)
		slotnum.BackgroundTransparency = 1
		slotnum.Text = 'SLOT 1'
		slotnum.TextColor3 = color.Dark(uipallet.Text, 0.1)
		slotnum.TextSize = 12
		slotnum.FontFace = uipallet.Font
		slotnum.Parent = window
		for i = 1, 9 do
			local slotbkg = Instance.new('TextButton')
			slotbkg.Name = 'Slot'..i
			slotbkg.Size = UDim2.fromOffset(51, 52)
			slotbkg.Position = UDim2.fromOffset(89 + (i * 55), 382)
			slotbkg.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
			slotbkg.Text = ''
			slotbkg.AutoButtonColor = false
			slotbkg.Parent = window
			local slotimage = Instance.new('ImageLabel')
			slotimage.Size = UDim2.fromOffset(32, 32)
			slotimage.Position = UDim2.new(0.5, -16, 0.5, -16)
			slotimage.BackgroundTransparency = 1
			slotimage.Image = ''
			slotimage.Parent = slotbkg
			local slotcorner = Instance.new('UICorner')
			slotcorner.CornerRadius = UDim.new(0, 4)
			slotcorner.Parent = slotbkg
			local slotstroke = Instance.new('UIStroke')
			slotstroke.Color = color.Light(uipallet.Main, 0.04)
			slotstroke.Thickness = 2
			slotstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			slotstroke.Enabled = i == selectedslot
			slotstroke.Parent = slotbkg
			slotbkg.MouseEnter:Connect(function()
				slotbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.034)
			end)
			slotbkg.MouseLeave:Connect(function()
				slotbkg.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
			end)
			slotbkg.MouseButton1Click:Connect(function()
				window['Slot'..selectedslot].UIStroke.Enabled = false
				selectedslot = i
				slotstroke.Enabled = true
				slotnum.Text = 'SLOT '..selectedslot
			end)
			slotbkg.MouseButton2Click:Connect(function()
				local obj = self.Hotbars[self.Selected]
				if obj then
					window['Slot'..i].ImageLabel.Image = ''
					obj.Hotbar[tostring(i)] = nil
					obj.Object['Slot'..i].Image = '	'
				end
			end)
		end
		local searchbkg = Instance.new('Frame')
		searchbkg.Size = UDim2.fromOffset(496, 31)
		searchbkg.Position = UDim2.fromOffset(142, 80)
		searchbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.034)
		searchbkg.Parent = window
		local search = Instance.new('TextBox')
		search.Size = UDim2.new(1, -10, 0, 31)
		search.Position = UDim2.fromOffset(10, 0)
		search.BackgroundTransparency = 1
		search.Text = ''
		search.PlaceholderText = ''
		search.TextXAlignment = Enum.TextXAlignment.Left
		search.TextColor3 = uipallet.Text
		search.TextSize = 12
		search.FontFace = uipallet.Font
		search.ClearTextOnFocus = false
		search.Parent = searchbkg
		local searchcorner = Instance.new('UICorner')
		searchcorner.CornerRadius = UDim.new(0, 4)
		searchcorner.Parent = searchbkg
		local searchicon = Instance.new('ImageLabel')
		searchicon.Size = UDim2.fromOffset(14, 14)
		searchicon.Position = UDim2.new(1, -26, 0, 8)
		searchicon.BackgroundTransparency = 1
		searchicon.Image = getcustomasset('newvape/assets/new/search.png')
		searchicon.ImageColor3 = color.Light(uipallet.Main, 0.37)
		searchicon.Parent = searchbkg
		local children = Instance.new('ScrollingFrame')
		children.Name = 'Children'
		children.Size = UDim2.fromOffset(500, 240)
		children.Position = UDim2.fromOffset(144, 122)
		children.BackgroundTransparency = 1
		children.BorderSizePixel = 0
		children.ScrollBarThickness = 2
		children.ScrollBarImageTransparency = 0.75
		children.CanvasSize = UDim2.new()
		children.Parent = window
		local windowlist = Instance.new('UIGridLayout')
		windowlist.SortOrder = Enum.SortOrder.LayoutOrder
		windowlist.FillDirectionMaxCells = 9
		windowlist.CellSize = UDim2.fromOffset(51, 52)
		windowlist.CellPadding = UDim2.fromOffset(4, 3)
		windowlist.Parent = children
		windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			if vape.ThreadFix then
				setthreadidentity(8)
			end
			children.CanvasSize = UDim2.fromOffset(0, windowlist.AbsoluteContentSize.Y / vape.guiscale.Scale)
		end)
		table.insert(vape.Windows, window)
	
		local function createitem(id, image)
			local slotbkg = Instance.new('TextButton')
			slotbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.02)
			slotbkg.Text = ''
			slotbkg.AutoButtonColor = false
			slotbkg.Parent = children
			local slotimage = Instance.new('ImageLabel')
			slotimage.Size = UDim2.fromOffset(32, 32)
			slotimage.Position = UDim2.new(0.5, -16, 0.5, -16)
			slotimage.BackgroundTransparency = 1
			slotimage.Image = image
			slotimage.Parent = slotbkg
			local slotcorner = Instance.new('UICorner')
			slotcorner.CornerRadius = UDim.new(0, 4)
			slotcorner.Parent = slotbkg
			slotbkg.MouseEnter:Connect(function()
				slotbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
			end)
			slotbkg.MouseLeave:Connect(function()
				slotbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.02)
			end)
			slotbkg.MouseButton1Click:Connect(function()
				local obj = self.Hotbars[self.Selected]
				if obj then
					window['Slot'..selectedslot].ImageLabel.Image = image
					obj.Hotbar[tostring(selectedslot)] = id
					obj.Object['Slot'..selectedslot].Image = image
				end
			end)
		end
	
		local function indexSearch(text)
			for _, v in children:GetChildren() do
				if v:IsA('TextButton') then
					v:ClearAllChildren()
					v:Destroy()
				end
			end
	
			if text == '' then
				for _, v in {'diamond_sword', 'diamond_pickaxe', 'diamond_axe', 'shears', 'wood_bow', 'wool_white', 'fireball', 'apple', 'iron', 'gold', 'diamond', 'emerald'} do
					createitem(v, itemMeta(v).image or '')
				end
				return
			end
	
			for i, v in bedwars.ItemMeta do
				if text:lower() == i:lower():sub(1, text:len()) then
					if not v.image then continue end
					createitem(i, v.image)
				end
			end
		end
	
		search:GetPropertyChangedSignal('Text'):Connect(function()
			indexSearch(search.Text)
		end)
		indexSearch('')
	
		return window
	end
	
	vape.Components.HotbarList = function(optionsettings, children, api)
		if vape.ThreadFix then
			setthreadidentity(8)
		end
		local optionapi = {
			Type = 'HotbarList',
			Hotbars = {},
			Selected = 1
		}
		local hotbarlist = Instance.new('TextButton')
		hotbarlist.Name = 'HotbarList'
		hotbarlist.Size = UDim2.fromOffset(220, 40)
		hotbarlist.BackgroundColor3 = optionsettings.Darker and (children.BackgroundColor3 == color.Dark(uipallet.Main, 0.02) and color.Dark(uipallet.Main, 0.04) or color.Dark(uipallet.Main, 0.02)) or children.BackgroundColor3
		hotbarlist.Text = ''
		hotbarlist.BorderSizePixel = 0
		hotbarlist.AutoButtonColor = false
		hotbarlist.Parent = children
		local textbkg = Instance.new('Frame')
		textbkg.Name = 'BKG'
		textbkg.Size = UDim2.new(1, -20, 0, 31)
		textbkg.Position = UDim2.fromOffset(10, 4)
		textbkg.BackgroundColor3 = color.Light(uipallet.Main, 0.034)
		textbkg.Parent = hotbarlist
		local textbkgcorner = Instance.new('UICorner')
		textbkgcorner.CornerRadius = UDim.new(0, 4)
		textbkgcorner.Parent = textbkg
		local textbutton = Instance.new('TextButton')
		textbutton.Name = 'HotbarList'
		textbutton.Size = UDim2.new(1, -2, 1, -2)
		textbutton.Position = UDim2.fromOffset(1, 1)
		textbutton.BackgroundColor3 = uipallet.Main
		textbutton.Text = ''
		textbutton.AutoButtonColor = false
		textbutton.Parent = textbkg
		textbutton.MouseEnter:Connect(function()
			tween:Tween(textbkg, TweenInfo.new(0.2), {
				BackgroundColor3 = color.Light(uipallet.Main, 0.14)
			})
		end)
		textbutton.MouseLeave:Connect(function()
			tween:Tween(textbkg, TweenInfo.new(0.2), {
				BackgroundColor3 = color.Light(uipallet.Main, 0.034)
			})
		end)
		local textbuttoncorner = Instance.new('UICorner')
		textbuttoncorner.CornerRadius = UDim.new(0, 4)
		textbuttoncorner.Parent = textbutton
		local textbuttonicon = Instance.new('ImageLabel')
		textbuttonicon.Size = UDim2.fromOffset(12, 12)
		textbuttonicon.Position = UDim2.fromScale(0.5, 0.5)
		textbuttonicon.AnchorPoint = Vector2.new(0.5, 0.5)
		textbuttonicon.BackgroundTransparency = 1
		textbuttonicon.Image = getcustomasset('newvape/assets/new/add.png')
		textbuttonicon.ImageColor3 = Color3.fromHSV(0.46, 0.96, 0.52)
		textbuttonicon.Parent = textbutton
		local childrenlist = Instance.new('Frame')
		childrenlist.Size = UDim2.new(1, 0, 1, -40)
		childrenlist.Position = UDim2.fromOffset(0, 40)
		childrenlist.BackgroundTransparency = 1
		childrenlist.Parent = hotbarlist
		local windowlist = Instance.new('UIListLayout')
		windowlist.SortOrder = Enum.SortOrder.LayoutOrder
		windowlist.HorizontalAlignment = Enum.HorizontalAlignment.Center
		windowlist.Padding = UDim.new(0, 3)
		windowlist.Parent = childrenlist
		windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			if vape.ThreadFix then
				setthreadidentity(8)
			end
			hotbarlist.Size = UDim2.fromOffset(220, math.min(43 + windowlist.AbsoluteContentSize.Y / vape.guiscale.Scale, 603))
		end)
		textbutton.MouseButton1Click:Connect(function()
			optionapi:AddHotbar()
		end)
		optionapi.Window = CreateWindow(optionapi)
	
		function optionapi:Save(savetab)
			local hotbars = {}
			for _, v in self.Hotbars do
				table.insert(hotbars, v.Hotbar)
			end
			savetab.HotbarList = {
				Selected = self.Selected,
				Hotbars = hotbars
			}
		end
	
		function optionapi:Load(savetab)
			for _, v in self.Hotbars do
				v.Object:ClearAllChildren()
				v.Object:Destroy()
				table.clear(v.Hotbar)
			end
			table.clear(self.Hotbars)
			for _, v in savetab.Hotbars do
				self:AddHotbar(v)
			end
			self.Selected = savetab.Selected or 1
		end
	
		function optionapi:AddHotbar(data)
			local hotbardata = {Hotbar = data or {}}
			table.insert(self.Hotbars, hotbardata)
			local hotbar = Instance.new('TextButton')
			hotbar.Size = UDim2.fromOffset(200, 27)
			hotbar.BackgroundColor3 = table.find(self.Hotbars, hotbardata) == self.Selected and color.Light(uipallet.Main, 0.034) or uipallet.Main
			hotbar.Text = ''
			hotbar.AutoButtonColor = false
			hotbar.Parent = childrenlist
			hotbardata.Object = hotbar
			local hotbarcorner = Instance.new('UICorner')
			hotbarcorner.CornerRadius = UDim.new(0, 4)
			hotbarcorner.Parent = hotbar
			for i = 1, 9 do
				local slot = Instance.new('ImageLabel')
				slot.Name = 'Slot'..i
				slot.Size = UDim2.fromOffset(17, 18)
				slot.Position = UDim2.fromOffset(-7 + (i * 18), 5)
				slot.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
				slot.Image = hotbardata.Hotbar[tostring(i)] and bedwars.getIcon({itemType = hotbardata.Hotbar[tostring(i)]}, true) or ''
				slot.BorderSizePixel = 0
				slot.Parent = hotbar
			end
			hotbar.MouseButton1Click:Connect(function()
				local ind = table.find(optionapi.Hotbars, hotbardata)
				if ind == optionapi.Selected then
					vape.gui.ScaledGui.ClickGui.Visible = false
					optionapi.Window.Visible = true
					for i = 1, 9 do
						optionapi.Window['Slot'..i].ImageLabel.Image = hotbardata.Hotbar[tostring(i)] and bedwars.getIcon({itemType = hotbardata.Hotbar[tostring(i)]}, true) or ''
					end
				else
					if optionapi.Hotbars[optionapi.Selected] then
						optionapi.Hotbars[optionapi.Selected].Object.BackgroundColor3 = uipallet.Main
					end
					hotbar.BackgroundColor3 = color.Light(uipallet.Main, 0.034)
					optionapi.Selected = ind
				end
			end)
			local close = Instance.new('ImageButton')
			close.Name = 'Close'
			close.Size = UDim2.fromOffset(16, 16)
			close.Position = UDim2.new(1, -23, 0, 6)
			close.BackgroundColor3 = Color3.new(1, 1, 1)
			close.BackgroundTransparency = 1
			close.Image = getcustomasset('newvape/assets/new/closemini.png')
			close.ImageColor3 = color.Light(uipallet.Text, 0.2)
			close.ImageTransparency = 0.5
			close.AutoButtonColor = false
			close.Parent = hotbar
			local closecorner = Instance.new('UICorner')
			closecorner.CornerRadius = UDim.new(1, 0)
			closecorner.Parent = close
			close.MouseEnter:Connect(function()
				close.ImageTransparency = 0.3
				tween:Tween(close, TweenInfo.new(0.2), {
					BackgroundTransparency = 0.6
				})
			end)
			close.MouseLeave:Connect(function()
				close.ImageTransparency = 0.5
				tween:Tween(close, TweenInfo.new(0.2), {
					BackgroundTransparency = 1
				})
			end)
			close.MouseButton1Click:Connect(function()
				local ind = table.find(self.Hotbars, hotbardata)
				local obj = self.Hotbars[self.Selected]
				local obj2 = self.Hotbars[ind]
				if obj and obj2 then
					obj2.Object:ClearAllChildren()
					obj2.Object:Destroy()
					table.remove(self.Hotbars, ind)
					ind = table.find(self.Hotbars, obj)
					self.Selected = table.find(self.Hotbars, obj) or 1
				end
			end)
		end
	
		api.Options.HotbarList = optionapi
	
		return optionapi
	end
	
	local function getBlock()
		local clone = table.clone(store.inventory.inventory.items)
		table.sort(clone, function(a, b)
			return a.amount < b.amount
		end)
	
		for _, item in clone do
			local block = itemMeta(item.itemType).block
			if block and not block.seeThrough then
				return item
			end
		end
	end
	
	local function getCustomItem(v)
		if v == 'diamond_sword' then
			local sword = store.tools.sword
			v = sword and sword.itemType or 'wood_sword'
		elseif v == 'diamond_pickaxe' then
			local pickaxe = store.tools.stone
			v = pickaxe and pickaxe.itemType or 'wood_pickaxe'
		elseif v == 'diamond_axe' then
			local axe = store.tools.wood
			v = axe and axe.itemType or 'wood_axe'
		elseif v == 'wood_bow' then
			local bow = getBow()
			v = bow and bow.itemType or 'wood_bow'
		elseif v == 'wool_white' then
			local block = getBlock()
			v = block and block.itemType or 'wool_white'
		end
	
		return v
	end
	
	local function findItemInTable(tab, item)
		for slot, v in tab do
			if item.itemType == getCustomItem(v) then
				return tonumber(slot)
			end
		end
	end
	
	local function findInHotbar(item)
		for i, v in store.inventory.hotbar do
			if v.item and v.item.itemType == item.itemType then
				return i - 1, v.item
			end
		end
	end
	
	local function findInInventory(item)
		for _, v in store.inventory.inventory.items do
			if v.itemType == item.itemType then
				return v
			end
		end
	end
	
	local function dispatch(...)
		bedwars.Store:dispatch(...)
		vapeEvents.InventoryChanged.Event:Wait()
	end
	
	local function sortCallback()
		if Active then return end
		Active = true
		local items = (List.Hotbars[List.Selected] and List.Hotbars[List.Selected].Hotbar or {})
	
		for _, v in store.inventory.inventory.items do
			local slot = findItemInTable(items, v)
			if slot then
				local olditem = store.inventory.hotbar[slot]
				if olditem.item and olditem.item.itemType == v.itemType then continue end
				if olditem.item then
					dispatch({
						type = 'InventoryRemoveFromHotbar',
						slot = slot - 1
					})
				end
	
				local newslot = findInHotbar(v)
				if newslot then
					dispatch({
						type = 'InventoryRemoveFromHotbar',
						slot = newslot
					})
					if olditem.item then
						dispatch({
							type = 'InventoryAddToHotbar',
							item = findInInventory(olditem.item),
							slot = newslot
						})
					end
				end
	
				dispatch({
					type = 'InventoryAddToHotbar',
					item = findInInventory(v),
					slot = slot - 1
				})
			elseif Clear.Enabled then
				local newslot = findInHotbar(v)
				if newslot then
				   	dispatch({
						type = 'InventoryRemoveFromHotbar',
						slot = newslot
					})
				end
			end
		end
	
		Active = false
	end
	
	AutoHotbar = vape.Categories.Inventory:CreateModule({
		Name = 'AutoHotbar',
		Function = function(callback)
			if callback then
				task.spawn(sortCallback)
				if Mode.Value == 'On Key' then
					AutoHotbar:Toggle()
					return
				end
	
				AutoHotbar:Clean(vapeEvents.InventoryAmountChanged.Event:Connect(sortCallback))
			end
		end,
		Tooltip = 'Automatically arranges hotbar to your liking.'
	})
	Mode = AutoHotbar:CreateDropdown({
		Name = 'Activation',
		List = {'Toggle', 'On Key'},
		Function = function()
			if AutoHotbar.Enabled then
				AutoHotbar:Toggle()
				AutoHotbar:Toggle()
			end
		end
	})
	Clear = AutoHotbar:CreateToggle({Name = 'Clear Hotbar'})
	List = AutoHotbar:CreateHotbarList({})
end)
	
run(function()
	local Value
	local oldclickhold, oldshowprogress
	
	local FastConsume = vape.Categories.Inventory:CreateModule({
		Name = 'FastConsume',
		Function = function(callback)
			if callback then
				oldclickhold = bedwars.ClickHold.startClick
				oldshowprogress = bedwars.ClickHold.showProgress
				bedwars.ClickHold.startClick = function(self)
					self.startedClickTime = tick()
					local handle = self:showProgress()
					local clicktime = self.startedClickTime
					bedwars.RuntimeLib.Promise.defer(function()
						task.wait(self.durationSeconds * (Value.Value / 40))
						if handle == self.handle and clicktime == self.startedClickTime and self.closeOnComplete then
							self:hideProgress()
							if self.onComplete then self.onComplete() end
							if self.onPartialComplete then self.onPartialComplete(1) end
							self.startedClickTime = -1
						end
					end)
				end
	
				bedwars.ClickHold.showProgress = function(self)
					local roact = safeUpvalue(oldshowprogress, 1) or bedwars.Roact
					local countdown = roact.mount(roact.createElement('ScreenGui', {}, { roact.createElement('Frame', {
						[roact.Ref] = self.wrapperRef,
						Size = UDim2.new(),
						Position = UDim2.fromScale(0.5, 0.55),
						AnchorPoint = Vector2.new(0.5, 0),
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundTransparency = 0.8
					}, { roact.createElement('Frame', {
						[roact.Ref] = self.progressRef,
						Size = UDim2.fromScale(0, 1),
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 0.5
					}) }) }), lplr:FindFirstChild('PlayerGui'))
	
					self.handle = countdown
					local sizetween = tweenService:Create(self.wrapperRef:getValue(), TweenInfo.new(0.1), {
						Size = UDim2.fromScale(0.11, 0.005)
					})
					local countdowntween = tweenService:Create(self.progressRef:getValue(), TweenInfo.new(self.durationSeconds * (Value.Value / 100), Enum.EasingStyle.Linear), {
						Size = UDim2.fromScale(1, 1)
					})
	
					sizetween:Play()
					countdowntween:Play()
					table.insert(self.tweens, countdowntween)
					table.insert(self.tweens, sizetween)
					
					return countdown
				end
			else
				bedwars.ClickHold.startClick = oldclickhold
				bedwars.ClickHold.showProgress = oldshowprogress
				oldclickhold = nil
				oldshowprogress = nil
			end
		end,
		Tooltip = 'Use/Consume items quicker.'
	})
	Value = FastConsume:CreateSlider({
		Name = 'Multiplier',
		Min = 0,
		Max = 100
	})
end)
	
run(function()
	local FastDrop
	
	FastDrop = vape.Categories.Inventory:CreateModule({
		Name = 'FastDrop',
		Function = function(callback)
			if callback then
				repeat
					if entitylib.isAlive and (not store.inventory.opened) and (inputService:IsKeyDown(Enum.KeyCode.H) or inputService:IsKeyDown(Enum.KeyCode.Backspace)) and inputService:GetFocusedTextBox() == nil then
						task.spawn(bedwars.ItemDropController.dropItemInHand)
						task.wait()
					else
						task.wait(0.1)
					end
				until not FastDrop.Enabled
			end
		end,
		Tooltip = 'Drops items fast when you hold Q'
	})
end)
	
run(function()
	local BedPlates
	local Background
	local Color = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local function scanSide(self, start, tab)
		for _, side in sides do
			for i = 1, 15 do
				local block = getPlacedBlock(start + (side * i))
				if not block or block == self then break end
				if not block:GetAttribute('NoBreak') and not table.find(tab, block.Name) then
					table.insert(tab, block.Name)
				end
			end
		end
	end
	
	local function refreshAdornee(v)
		for _, obj in v.Frame:GetChildren() do
			if obj:IsA('ImageLabel') and obj.Name ~= 'Blur' then
				obj:Destroy()
			end
		end
	
		local start = v.Adornee.Position
		local alreadygot = {}
		scanSide(v.Adornee, start, alreadygot)
		scanSide(v.Adornee, start + Vector3.new(0, 0, 3), alreadygot)
		table.sort(alreadygot, function(a, b)
			local ma, mb = bedwars.ItemMeta[a], bedwars.ItemMeta[b]
		return (ma and ma.block and ma.block.health or 0) > (mb and mb.block and mb.block.health or 0)
		end)
		v.Enabled = #alreadygot > 0
	
		for _, block in alreadygot do
			local blockimage = Instance.new('ImageLabel')
			blockimage.Size = UDim2.fromOffset(32, 32)
			blockimage.BackgroundTransparency = 1
			blockimage.Image = bedwars.getIcon({itemType = block}, true)
			blockimage.Parent = v.Frame
		end
	end
	
	local function Added(v)
		local billboard = Instance.new('BillboardGui')
		billboard.Parent = Folder
		billboard.Name = 'bed'
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		billboard.Size = UDim2.fromOffset(36, 36)
		billboard.AlwaysOnTop = true
		billboard.ClipsDescendants = false
		billboard.Adornee = v
		local blur = addBlur(billboard)
		blur.Visible = Background.Enabled
		local frame = Instance.new('Frame')
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		frame.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
		frame.Parent = billboard
		local layout = Instance.new('UIListLayout')
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0, 4)
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
			billboard.Size = UDim2.fromOffset(math.max(layout.AbsoluteContentSize.X + 4, 36), 36)
		end)
		layout.Parent = frame
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = frame
		Reference[v] = billboard
		refreshAdornee(billboard)
	end
	
	local function refreshNear(data)
		data = data.blockRef.blockPosition * 3
		for i, v in Reference do
			if (data - i.Position).Magnitude <= 30 then
				refreshAdornee(v)
			end
		end
	end
	
	BedPlates = resolveCategory('World'):CreateModule({
		Name = 'BedPlates',
		Function = function(callback)
			if callback then
				for _, v in collectionService:GetTagged('bed') do 
					task.spawn(Added, v) 
				end
				BedPlates:Clean(vapeEvents.PlaceBlockEvent.Event:Connect(refreshNear))
				BedPlates:Clean(vapeEvents.BreakBlockEvent.Event:Connect(refreshNear))
				BedPlates:Clean(collectionService:GetInstanceAddedSignal('bed'):Connect(Added))
				BedPlates:Clean(collectionService:GetInstanceRemovedSignal('bed'):Connect(function(v)
					if Reference[v] then
						Reference[v]:Destroy()
						Reference[v]:ClearAllChildren()
						Reference[v] = nil
					end
				end))
			else
				table.clear(Reference)
				Folder:ClearAllChildren()
			end
		end,
		Tooltip = 'Displays blocks over the bed'
	})
	Background = BedPlates:CreateToggle({
		Name = 'Background',
		Function = function(callback)
			if Color.Object then 
				Color.Object.Visible = callback 
			end
			for _, v in Reference do
				v.Frame.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
				v.Blur.Visible = callback
			end
		end,
		Default = true
	})
	Color = BedPlates:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			for _, v in Reference do
				v.Frame.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				v.Frame.BackgroundTransparency = 1 - opacity
			end
		end,
		Darker = true
	})
end)
	
run(function()
	local Breaker
	local Range
	local BreakSpeed
	local UpdateRate
	local Custom
	local Bed
	local LuckyBlock
	local IronOre
	local Effect
	local CustomHealth = {}
	local Animation
	local SelfBreak
	local InstantBreak
	local LimitItem
	local customlist, parts = {}, {}
	
	local function customHealthbar(self, blockRef, health, maxHealth, changeHealth, block)
		if block:GetAttribute('NoHealthbar') then return end
		if not self.healthbarPart or not self.healthbarBlockRef or self.healthbarBlockRef.blockPosition ~= blockRef.blockPosition then
			self.healthbarMaid:DoCleaning()
			self.healthbarBlockRef = blockRef
			local create = bedwars.Roact.createElement
			local percent = math.clamp(health / maxHealth, 0, 1)
			local cleanCheck = true
			local part = Instance.new('Part')
			part.Size = Vector3.one
			part.CFrame = CFrame.new(bedwars.BlockController:getWorldPosition(blockRef.blockPosition))
			part.Transparency = 1
			part.Anchored = true
			part.CanCollide = false
			part.Parent = workspace
			self.healthbarPart = part
			bedwars.QueryUtil:setQueryIgnored(self.healthbarPart, true)
	
			local mounted = bedwars.Roact.mount(create('BillboardGui', {
				Size = UDim2.fromOffset(249, 102),
				StudsOffset = Vector3.new(0, 2.5, 0),
				Adornee = part,
				MaxDistance = 40,
				AlwaysOnTop = true
			}, {
				create('Frame', {
					Size = UDim2.fromOffset(160, 50),
					Position = UDim2.fromOffset(44, 32),
					BackgroundColor3 = Color3.new(),
					BackgroundTransparency = 0.5
				}, {
					create('UICorner', {CornerRadius = UDim.new(0, 5)}),
					create('ImageLabel', {
						Size = UDim2.new(1, 89, 1, 52),
						Position = UDim2.fromOffset(-48, -31),
						BackgroundTransparency = 1,
						Image = getcustomasset('newvape/assets/new/blur.png'),
						ScaleType = Enum.ScaleType.Slice,
						SliceCenter = Rect.new(52, 31, 261, 502)
					}),
					create('TextLabel', {
						Size = UDim2.fromOffset(145, 14),
						Position = UDim2.fromOffset(13, 12),
						BackgroundTransparency = 1,
						Text = itemMeta(block.Name).displayName or block.Name,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						TextColor3 = Color3.new(),
						TextScaled = true,
						Font = Enum.Font.Arial
					}),
					create('TextLabel', {
						Size = UDim2.fromOffset(145, 14),
						Position = UDim2.fromOffset(12, 11),
						BackgroundTransparency = 1,
						Text = itemMeta(block.Name).displayName or block.Name,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						TextColor3 = color.Dark(uipallet.Text, 0.16),
						TextScaled = true,
						Font = Enum.Font.Arial
					}),
					create('Frame', {
						Size = UDim2.fromOffset(138, 4),
						Position = UDim2.fromOffset(12, 32),
						BackgroundColor3 = uipallet.Main
					}, {
						create('UICorner', {CornerRadius = UDim.new(1, 0)}),
						create('Frame', {
							[bedwars.Roact.Ref] = self.healthbarProgressRef,
							Size = UDim2.fromScale(percent, 1),
							BackgroundColor3 = Color3.fromHSV(math.clamp(percent / 2.5, 0, 1), 0.89, 0.75)
						}, {create('UICorner', {CornerRadius = UDim.new(1, 0)})})
					})
				})
			}), part)
	
			self.healthbarMaid:GiveTask(function()
				cleanCheck = false
				self.healthbarBlockRef = nil
				bedwars.Roact.unmount(mounted)
				if self.healthbarPart then
					self.healthbarPart:Destroy()
				end
				self.healthbarPart = nil
			end)
	
			bedwars.RuntimeLib.Promise.delay(5):andThen(function()
				if cleanCheck then
					self.healthbarMaid:DoCleaning()
				end
			end)
		end
	
		local newpercent = math.clamp((health - changeHealth) / maxHealth, 0, 1)
		tweenService:Create(self.healthbarProgressRef:getValue(), TweenInfo.new(0.3), {
			Size = UDim2.fromScale(newpercent, 1), BackgroundColor3 = Color3.fromHSV(math.clamp(newpercent / 2.5, 0, 1), 0.89, 0.75)
		}):Play()
	end
	
	local hit = 0
	
	local function attemptBreak(tab, localPosition)
		if not tab then return end
		for _, v in tab do
			if (v.Position - localPosition).Magnitude < Range.Value and bedwars.BlockController:isBlockBreakable({blockPosition = v.Position / 3}, lplr) then
				if not SelfBreak.Enabled and v:GetAttribute('PlacedByUserId') == lplr.UserId then continue end
				if (v:GetAttribute('BedShieldEndTime') or 0) > workspace:GetServerTimeNow() then continue end
				if LimitItem.Enabled and not (store.hand.tool and itemMeta(store.hand.tool.Name).breakBlock) then continue end
	
				hit += 1
				local target, path, endpos = bedwars.breakBlock(v, Effect.Enabled, Animation.Enabled, CustomHealth.Enabled and customHealthbar or nil, InstantBreak.Enabled)
				if path then
					local currentnode = target
					for _, part in parts do
						part.Position = currentnode or Vector3.zero
						if currentnode then
							part.BoxHandleAdornment.Color3 = currentnode == endpos and Color3.new(1, 0.2, 0.2) or currentnode == target and Color3.new(0.2, 0.2, 1) or Color3.new(0.2, 1, 0.2)
						end
						currentnode = path[currentnode]
					end
				end
	
				task.wait(InstantBreak.Enabled and (store.damageBlockFail > tick() and 4.5 or 0) or BreakSpeed.Value)
	
				return true
			end
		end
	
		return false
	end
	
	Breaker = resolveCategory('World'):CreateModule({
		Name = 'Nuker',
		Function = function(callback)
			if callback then
				for _ = 1, 30 do
					local part = Instance.new('Part')
					part.Anchored = true
					part.CanQuery = false
					part.CanCollide = false
					part.Transparency = 1
					part.Parent = gameCamera
					local highlight = Instance.new('BoxHandleAdornment')
					highlight.Size = Vector3.one
					highlight.AlwaysOnTop = true
					highlight.ZIndex = 1
					highlight.Transparency = 0.5
					highlight.Adornee = part
					highlight.Parent = part
					table.insert(parts, part)
				end
	
				local beds = collection('bed', Breaker)
				local luckyblock = collection('LuckyBlock', Breaker)
				local ironores = collection('iron-ore', Breaker)
				customlist = collection('block', Breaker, function(tab, obj)
					if table.find(Custom.ListEnabled, obj.Name) then
						table.insert(tab, obj)
					end
				end)
	
				repeat
					task.wait(1 / UpdateRate.Value)
					if not Breaker.Enabled then break end
					if entitylib.isAlive then
						local localPosition = entitylib.character.RootPart.Position
	
						if attemptBreak(Bed.Enabled and beds, localPosition) then continue end
						if attemptBreak(customlist, localPosition) then continue end
						if attemptBreak(LuckyBlock.Enabled and luckyblock, localPosition) then continue end
						if attemptBreak(IronOre.Enabled and ironores, localPosition) then continue end
	
						for _, v in parts do
							v.Position = Vector3.zero
						end
					end
				until not Breaker.Enabled
			else
				for _, v in parts do
					v:ClearAllChildren()
					v:Destroy()
				end
				table.clear(parts)
			end
		end,
		Tooltip = 'Break blocks around you automatically'
	})
	Range = Breaker:CreateSlider({
		Name = 'Break range',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	BreakSpeed = Breaker:CreateSlider({
		Name = 'Break speed',
		Min = 0,
		Max = 0.3,
		Default = 0.25,
		Decimal = 100,
		Suffix = 'seconds'
	})
	UpdateRate = Breaker:CreateSlider({
		Name = 'Update rate',
		Min = 1,
		Max = 120,
		Default = 60,
		Suffix = 'hz'
	})
	Custom = Breaker:CreateTextList({
		Name = 'Custom',
		Function = function()
			if not customlist then return end
			table.clear(customlist)
			for _, obj in store.blocks do
				if table.find(Custom.ListEnabled, obj.Name) then
					table.insert(customlist, obj)
				end
			end
		end
	})
	Bed = Breaker:CreateToggle({
		Name = 'Break Bed',
		Default = true
	})
	LuckyBlock = Breaker:CreateToggle({
		Name = 'Break Lucky Block',
		Default = true
	})
	IronOre = Breaker:CreateToggle({
		Name = 'Break Iron Ore',
		Default = true
	})
	Effect = Breaker:CreateToggle({
		Name = 'Show Healthbar & Effects',
		Function = function(callback)
			if CustomHealth.Object then
				CustomHealth.Object.Visible = callback
			end
		end,
		Default = true
	})
	CustomHealth = Breaker:CreateToggle({
		Name = 'Custom Healthbar',
		Default = true,
		Darker = true
	})
	Animation = Breaker:CreateToggle({Name = 'Animation'})
	SelfBreak = Breaker:CreateToggle({Name = 'Self Break'})
	InstantBreak = Breaker:CreateToggle({Name = 'Instant Break'})
	LimitItem = Breaker:CreateToggle({
		Name = 'Limit to items',
		Tooltip = 'Only breaks when tools are held'
	})
end)
	
run(function()
	local BedBreakEffect
	local Mode
	local List
	local NameToId = {}
	
	BedBreakEffect = vape.Legit:CreateModule({
		Name = 'Bed Break Effect',
		Function = function(callback)
			if callback then
	            BedBreakEffect:Clean(vapeEvents.BedwarsBedBreak.Event:Connect(function(data)
	                if type(firesignal) ~= 'function' then return end
	                firesignal(bedwars.Client:Get('BedBreakEffectTriggered').instance.OnClientEvent, {
	                    player = data.player,
	                    position = data.bedBlockPosition * 3,
	                    effectType = NameToId[List.Value],
	                    teamId = data.brokenBedTeam.id,
	                    centerBedPosition = data.bedBlockPosition * 3
	                })
	            end))
	        end
		end,
		Tooltip = 'Custom bed break effects'
	})
	local BreakEffectName = {}
	for i, v in (bedwars.BedBreakEffectMeta or {}) do
		table.insert(BreakEffectName, v.name)
		NameToId[v.name] = i
	end
	table.sort(BreakEffectName)
	List = BedBreakEffect:CreateDropdown({
		Name = 'Effect',
		List = BreakEffectName
	})
end)
	
run(function()
	vape.Legit:CreateModule({
		Name = 'Clean Kit',
		Function = function(callback)
			if callback then
				bedwars.WindWalkerController.spawnOrb = function() end
				local zephyreffect = lplr.PlayerGui:FindFirstChild('WindWalkerEffect', true)
				if zephyreffect then 
					zephyreffect.Visible = false 
				end
			end
		end,
		Tooltip = 'Removes zephyr status indicator'
	})
end)
	
run(function()
	local old
	local Image
	
	local Crosshair = vape.Legit:CreateModule({
		Name = 'Crosshair',
		Function = function(callback)
			if callback then
								local fn = bedwars.ViewmodelController.showCrosshair
				old = {}
				if canDebug and type(fn) == 'function' then
					local okc, consts = pcall(debug.getconstants, fn)
					if okc and type(consts) == 'table' then
						for i, v in consts do
							if type(v) == 'string' and v:find('crosshair', 1, true) then
								old[i] = v
								pcall(debug.setconstant, fn, i, Image.Value)
							end
						end
					end
				end
			else
								if canDebug and type(old) == 'table' then
					for i, v in old do
						pcall(debug.setconstant, bedwars.ViewmodelController.showCrosshair, i, v)
					end
				end
				old = nil
			end
	
			if bedwars.ViewmodelController.crosshair then
				bedwars.ViewmodelController:hideCrosshair()
				bedwars.ViewmodelController:showCrosshair()
			end
		end,
		Tooltip = 'Custom first person crosshair depending on the image choosen.'
	})
	Image = Crosshair:CreateTextBox({
		Name = 'Image',
		Placeholder = 'image id (roblox)',
		Function = function(enter)
			if enter and Crosshair.Enabled then
				Crosshair:Toggle()
				Crosshair:Toggle()
			end
		end
	})
end)
	
run(function()
	local DamageIndicator
	local FontOption
	local Color
	local Size
	local Anchor
	local Stroke
	local suc, tab = pcall(function()
		return safeUpvalue(bedwars.DamageIndicator, 2)
	end)
	tab = suc and tab or {}
	local oldvalues, oldfont = {}
	
	DamageIndicator = vape.Legit:CreateModule({
		Name = 'Damage Indicator',
		Function = function(callback)
			if callback then
				oldvalues = table.clone(tab)
								local fn = bedwars.DamageIndicator
				oldfont = nil
				if canDebug and type(fn) == 'function' then
					local okc, consts = pcall(debug.getconstants, fn)
					if okc and type(consts) == 'table' then
						for i, v in consts do
							if typeof(v) == 'EnumItem' and v.EnumType == Enum.Font then
								oldfont = {i, v}
								pcall(debug.setconstant, fn, i, Enum.Font[FontOption.Value])
								break
							end
						end
					end
				end
				tab.strokeThickness = Stroke.Enabled and 1 or false
				tab.textSize = Size.Value
				tab.blowUpSize = Size.Value
				tab.blowUpDuration = 0
				tab.baseColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
				tab.blowUpCompleteDuration = 0
				tab.anchoredDuration = Anchor.Value
			else
				for i, v in oldvalues do
					tab[i] = v
				end
								if canDebug and type(oldfont) == 'table' then
					pcall(debug.setconstant, bedwars.DamageIndicator, oldfont[1], oldfont[2])
				end
			end
		end,
		Tooltip = 'Customize the damage indicator'
	})
	local fontitems = {'GothamBlack'}
	for _, v in Enum.Font:GetEnumItems() do
		if v.Name ~= 'GothamBlack' then
			table.insert(fontitems, v.Name)
		end
	end
	FontOption = DamageIndicator:CreateDropdown({
		Name = 'Font',
		List = fontitems,
		Function = function(val)
			if DamageIndicator.Enabled then
				pcall(function() if oldfont then debug.setconstant(bedwars.DamageIndicator, oldfont[1], Enum.Font[val]) end end)
			end
		end
	})
	Color = DamageIndicator:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0,
		Function = function(hue, sat, val)
			if DamageIndicator.Enabled then
				tab.baseColor = Color3.fromHSV(hue, sat, val)
			end
		end
	})
	Size = DamageIndicator:CreateSlider({
		Name = 'Size',
		Min = 1,
		Max = 32,
		Default = 32,
		Function = function(val)
			if DamageIndicator.Enabled then
				tab.textSize = val
				tab.blowUpSize = val
			end
		end
	})
	Anchor = DamageIndicator:CreateSlider({
		Name = 'Anchor',
		Min = 0,
		Max = 1,
		Decimal = 10,
		Function = function(val)
			if DamageIndicator.Enabled then
				tab.anchoredDuration = val
			end
		end
	})
	Stroke = DamageIndicator:CreateToggle({
		Name = 'Stroke',
		Function = function(callback)
			if DamageIndicator.Enabled then
				-- [patch] stroke handled via settings table only
				tab.strokeThickness = callback and 1 or false
			end
		end
	})
end)
	
run(function()
	local FOV
	local Value
	local old, old2
	
	FOV = vape.Legit:CreateModule({
		Name = 'FOV',
		Function = function(callback)
			if callback then
				old = bedwars.FovController.setFOV
				old2 = bedwars.FovController.getFOV
				bedwars.FovController.setFOV = function(self) 
					return old(self, Value.Value) 
				end
				bedwars.FovController.getFOV = function() 
					return Value.Value 
				end
			else
				bedwars.FovController.setFOV = old
				bedwars.FovController.getFOV = old2
			end
			
			bedwars.FovController:setFOV(bedwars.Store:getState().Settings.fov)
		end,
		Tooltip = 'Adjusts camera vision'
	})
	Value = FOV:CreateSlider({
		Name = 'FOV',
		Min = 30,
		Max = 120
	})
end)
	
run(function()
	local FPSBoost
	local Kill
	local Visualizer
	local effects, util = {}, {}
	
	FPSBoost = vape.Legit:CreateModule({
		Name = 'FPS Boost',
		Function = function(callback)
			if callback then
				if Kill.Enabled then
					for i, v in bedwars.KillEffectController.killEffects do
						if not i:find('Custom') then
							effects[i] = v
							bedwars.KillEffectController.killEffects[i] = {
								new = function() 
									return {
										onKill = function() end, 
										isPlayDefaultKillEffect = function() 
											return true 
										end
									} 
								end
							}
						end
					end
				end
	
				if Visualizer.Enabled then
					for i, v in bedwars.VisualizerUtils do
						util[i] = v
						bedwars.VisualizerUtils[i] = function() end
					end
				end
	
				repeat task.wait() until store.matchState ~= 0
				if not bedwars.AppController then return end
				bedwars.NametagController.addGameNametag = function() end
				for _, v in bedwars.AppController:getOpenApps() do
					if tostring(v):find('Nametag') then
						bedwars.AppController:closeApp(tostring(v))
					end
				end
			else
				for i, v in effects do 
					bedwars.KillEffectController.killEffects[i] = v 
				end
				for i, v in util do 
					bedwars.VisualizerUtils[i] = v 
				end
				table.clear(effects)
				table.clear(util)
			end
		end,
		Tooltip = 'Improves the framerate by turning off certain effects'
	})
	Kill = FPSBoost:CreateToggle({
		Name = 'Kill Effects',
		Function = function()
			if FPSBoost.Enabled then
				FPSBoost:Toggle()
				FPSBoost:Toggle()
			end
		end,
		Default = true
	})
	Visualizer = FPSBoost:CreateToggle({
		Name = 'Visualizer',
		Function = function()
			if FPSBoost.Enabled then
				FPSBoost:Toggle()
				FPSBoost:Toggle()
			end
		end,
		Default = true
	})
end)
	
run(function()
	local HitColor
	local Color
	local done = {}
	
	HitColor = vape.Legit:CreateModule({
		Name = 'Hit Color',
		Function = function(callback)
			if callback then 
				repeat
					for i, v in entitylib.List do 
						local highlight = v.Character and v.Character:FindFirstChild('_DamageHighlight_')
						if highlight then 
							if not table.find(done, highlight) then 
								table.insert(done, highlight) 
							end
							highlight.FillColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
							highlight.FillTransparency = Color.Opacity
						end
					end
					task.wait(0.1)
				until not HitColor.Enabled
			else
				for i, v in done do 
					v.FillColor = Color3.new(1, 0, 0)
					v.FillTransparency = 0.4
				end
				table.clear(done)
			end
		end,
		Tooltip = 'Customize the hit highlight options'
	})
	Color = HitColor:CreateColorSlider({
		Name = 'Color',
		DefaultOpacity = 0.4
	})
end)
	
run(function()
	vape.Legit:CreateModule({
		Name = 'HitFix',
		Function = function(callback)
			pcall(debug.setconstant, bedwars.SwordController.swingSwordAtMouse, 23, callback and 'raycast' or 'Raycast')
			pcall(debug.setupvalue, bedwars.SwordController.swingSwordAtMouse, 4, callback and bedwars.QueryUtil or workspace)
		end,
		Tooltip = 'Changes the raycast function to the correct one'
	})
end)
	
run(function()
	local Interface
	local HotbarOpenInventory = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-open-inventory']).HotbarOpenInventory
	local HotbarHealthbar = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui.healthbar['hotbar-healthbar']).HotbarHealthbar
	local HotbarApp = getRoactRender((function()
		local ok, r = pcall(function() return require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-app']).HotbarApp.render end)
		return ok and r or nil
	end)())
	if not HotbarApp then warn('[fix] Interface: HotbarApp missing') return end
	local old, new = {}, {}
	
	vape:Clean(function()
		for _, v in new do
			table.clear(v)
		end
		for _, v in old do
			table.clear(v)
		end
		table.clear(new)
		table.clear(old)
	end)
	
	local function modifyconstant(func, ind, val)
		if not func then return end
		if not old[func] then old[func] = {} end
		if not new[func] then new[func] = {} end
		if not old[func][ind] then
			local okc, cur = pcall(debug.getconstant, func, ind)
		if not okc then return end
		old[func][ind] = cur
		end
		if typeof(old[func][ind]) ~= typeof(val) then return end
		new[func][ind] = val
	
		if Interface.Enabled then
			if val then
				pcall(debug.setconstant, func, ind, val)
			else
				pcall(debug.setconstant, func, ind, old[func][ind])
				old[func][ind] = nil
			end
		end
	end
	
	Interface = vape.Legit:CreateModule({
		Name = 'Interface',
		Function = function(callback)
			for i, v in (callback and new or old) do
				for i2, v2 in v do
					pcall(debug.setconstant, i, i2, v2)
				end
			end
		end,
		Tooltip = 'Customize bedwars UI'
	})
	local fontitems = {'LuckiestGuy'}
	for _, v in Enum.Font:GetEnumItems() do
		if v.Name ~= 'LuckiestGuy' then
			table.insert(fontitems, v.Name)
		end
	end
	Interface:CreateDropdown({
		Name = 'Health Font',
		List = fontitems,
		Function = function(val)
			modifyconstant(HotbarHealthbar.render, 77, val)
		end
	})
	Interface:CreateColorSlider({
		Name = 'Health Color',
		Function = function(hue, sat, val)
			modifyconstant(HotbarHealthbar.render, 16, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			if Interface.Enabled then
				local hotbar = lplr.PlayerGui:FindFirstChild('hotbar')
				hotbar = hotbar and hotbar:FindFirstChild('HealthbarProgressWrapper', true)
				if hotbar then
					hotbar['1'].BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				end
			end
		end
	})
	Interface:CreateColorSlider({
		Name = 'Hotbar Color',
		DefaultOpacity = 0.8,
		Function = function(hue, sat, val, opacity)
			local func = oldinvrender or HotbarOpenInventory.render
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).render, 51, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).render, 58, tonumber(Color3.fromHSV(hue, sat, math.clamp(val > 0.5 and val - 0.2 or val + 0.2, 0, 1)):ToHex(), 16))
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).render, 54, 1 - opacity)
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).render, 55, math.clamp(1.2 - opacity, 0, 1))
			modifyconstant(func, 31, tonumber(Color3.fromHSV(hue, sat, val):ToHex(), 16))
			modifyconstant(func, 32, math.clamp(1.2 - opacity, 0, 1))
			modifyconstant(func, 34, tonumber(Color3.fromHSV(hue, sat, math.clamp(val > 0.5 and val - 0.2 or val + 0.2, 0, 1)):ToHex(), 16))
		end
	})
end)
	
run(function()
	local KillEffect
	local Mode
	local List
	local NameToId = {}
	
	local killeffects = {
		Gravity = function(_, _, char, _)
			char:BreakJoints()
			local highlight = char:FindFirstChildWhichIsA('Highlight')
			local nametag = char:FindFirstChild('Nametag', true)
			if highlight then
				highlight:Destroy()
			end
			if nametag then
				nametag:Destroy()
			end
	
			task.spawn(function()
				local partvelo = {}
				for _, v in char:GetDescendants() do
					if v:IsA('BasePart') then
						partvelo[v.Name] = v.Velocity
					end
				end
				char.Archivable = true
				local clone = char:Clone()
				clone.Humanoid.Health = 100
				clone.Parent = workspace
				game:GetService('Debris'):AddItem(clone, 30)
				char:Destroy()
				task.wait(0.01)
				clone.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
				clone:BreakJoints()
				task.wait(0.01)
				for _, v in clone:GetDescendants() do
					if v:IsA('BasePart') then
						local bodyforce = Instance.new('BodyForce')
						bodyforce.Force = Vector3.new(0, (workspace.Gravity - 10) * v:GetMass(), 0)
						bodyforce.Parent = v
						v.CanCollide = true
						v.Velocity = partvelo[v.Name] or Vector3.zero
					end
				end
			end)
		end,
		Lightning = function(_, _, char, _)
			char:BreakJoints()
			local highlight = char:FindFirstChildWhichIsA('Highlight')
			if highlight then
				highlight:Destroy()
			end
			local startpos = 1125
			local startcf = char.PrimaryPart.CFrame.p - Vector3.new(0, 8, 0)
			local newpos = Vector3.new((math.random(1, 10) - 5) * 2, startpos, (math.random(1, 10) - 5) * 2)
	
			for i = startpos - 75, 0, -75 do
				local newpos2 = Vector3.new((math.random(1, 10) - 5) * 2, i, (math.random(1, 10) - 5) * 2)
				if i == 0 then
					newpos2 = Vector3.zero
				end
				local part = Instance.new('Part')
				part.Size = Vector3.new(1.5, 1.5, 77)
				part.Material = Enum.Material.SmoothPlastic
				part.Anchored = true
				part.Material = Enum.Material.Neon
				part.CanCollide = false
				part.CFrame = CFrame.new(startcf + newpos + ((newpos2 - newpos) * 0.5), startcf + newpos2)
				part.Parent = workspace
				local part2 = part:Clone()
				part2.Size = Vector3.new(3, 3, 78)
				part2.Color = Color3.new(0.7, 0.7, 0.7)
				part2.Transparency = 0.7
				part2.Material = Enum.Material.SmoothPlastic
				part2.Parent = workspace
				game:GetService('Debris'):AddItem(part, 0.5)
				game:GetService('Debris'):AddItem(part2, 0.5)
				bedwars.QueryUtil:setQueryIgnored(part, true)
				bedwars.QueryUtil:setQueryIgnored(part2, true)
				if i == 0 then
					local soundpart = Instance.new('Part')
					soundpart.Transparency = 1
					soundpart.Anchored = true
					soundpart.Size = Vector3.zero
					soundpart.Position = startcf
					soundpart.Parent = workspace
					bedwars.QueryUtil:setQueryIgnored(soundpart, true)
					local sound = Instance.new('Sound')
					sound.SoundId = 'rbxassetid://6993372814'
					sound.Volume = 2
					sound.Pitch = 0.5 + (math.random(1, 3) / 10)
					sound.Parent = soundpart
					sound:Play()
					sound.Ended:Connect(function()
						soundpart:Destroy()
					end)
				end
				newpos = newpos2
			end
		end,
		Delete = function(_, _, char, _)
			char:Destroy()
		end
	}
	
	KillEffect = vape.Legit:CreateModule({
		Name = 'Kill Effect',
		Function = function(callback)
			if callback then
				for i, v in killeffects do
					bedwars.KillEffectController.killEffects['Custom'..i] = {
						new = function()
							return {
								onKill = v,
								isPlayDefaultKillEffect = function()
									return false
								end
							}
						end
					}
				end
				KillEffect:Clean(lplr:GetAttributeChangedSignal('KillEffectType'):Connect(function()
					lplr:SetAttribute('KillEffectType', Mode.Value == 'Bedwars' and NameToId[List.Value] or 'Custom'..Mode.Value)
				end))
				lplr:SetAttribute('KillEffectType', Mode.Value == 'Bedwars' and NameToId[List.Value] or 'Custom'..Mode.Value)
			else
				for i in killeffects do
					bedwars.KillEffectController.killEffects['Custom'..i] = nil
				end
				lplr:SetAttribute('KillEffectType', 'default')
			end
		end,
		Tooltip = 'Custom final kill effects'
	})
	local modes = {'Bedwars'}
	for i in killeffects do
		table.insert(modes, i)
	end
	Mode = KillEffect:CreateDropdown({
		Name = 'Mode',
		List = modes,
		Function = function(val)
			List.Object.Visible = val == 'Bedwars'
			if KillEffect.Enabled then
				lplr:SetAttribute('KillEffectType', val == 'Bedwars' and NameToId[List.Value] or 'Custom'..val)
			end
		end
	})
	local KillEffectName = {}
	for i, v in (bedwars.KillEffectMeta or {}) do
		table.insert(KillEffectName, v.name)
		NameToId[v.name] = i
	end
	table.sort(KillEffectName)
	List = KillEffect:CreateDropdown({
		Name = 'Bedwars',
		List = KillEffectName,
		Function = function(val)
			if KillEffect.Enabled then
				lplr:SetAttribute('KillEffectType', NameToId[val])
			end
		end,
		Darker = true
	})
end)
	
run(function()
	local ReachDisplay
	local label
	
	ReachDisplay = vape.Legit:CreateModule({
		Name = 'Reach Display',
		Function = function(callback)
			if callback then
				repeat
					label.Text = (store.attackReachUpdate > tick() and store.attackReach or '0.00')..' studs'
					task.wait(0.4)
				until not ReachDisplay.Enabled
			end
		end,
		Size = UDim2.fromOffset(100, 41)
	})
	ReachDisplay:CreateFont({
		Name = 'Font',
		Blacklist = 'Gotham',
		Function = function(val)
			label.FontFace = val
		end
	})
	ReachDisplay:CreateColorSlider({
		Name = 'Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			label.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
			label.BackgroundTransparency = 1 - opacity
		end
	})
	label = Instance.new('TextLabel')
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.5
	label.TextSize = 15
	label.Font = Enum.Font.Gotham
	label.Text = '0.00 studs'
	label.TextColor3 = Color3.new(1, 1, 1)
	label.BackgroundColor3 = Color3.new()
	label.Parent = ReachDisplay.Children
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = label
end)
	
run(function()
	local SongBeats
	local List
	local FOV
	local FOVValue = {}
	local Volume
	local alreadypicked = {}
	local beattick = tick()
	local oldfov, songobj, songbpm, songtween
	
	local function choosesong()
		local list = List.ListEnabled
		if #alreadypicked >= #list then 
			table.clear(alreadypicked) 
		end
	
		if #list <= 0 then
			notif('SongBeats', 'no songs', 10)
			SongBeats:Toggle()
			return
		end
	
		local chosensong = list[math.random(1, #list)]
		if #list > 1 and table.find(alreadypicked, chosensong) then
			repeat 
				task.wait() 
				chosensong = list[math.random(1, #list)] 
			until not table.find(alreadypicked, chosensong) or not SongBeats.Enabled
		end
		if not SongBeats.Enabled then return end
	
		local split = chosensong:split('/')
		if not isfile(split[1]) then
			notif('SongBeats', 'Missing song ('..split[1]..')', 10)
			SongBeats:Toggle()
			return
		end
	
		songobj.SoundId = assetfunction(split[1])
		repeat task.wait() until songobj.IsLoaded or not SongBeats.Enabled
		if SongBeats.Enabled then
			beattick = tick() + (tonumber(split[3]) or 0)
			songbpm = 60 / (tonumber(split[2]) or 50)
			songobj:Play()
		end
	end
	
	SongBeats = vape.Legit:CreateModule({
		Name = 'Song Beats',
		Function = function(callback)
			if callback then
				songobj = Instance.new('Sound')
				songobj.Volume = Volume.Value / 100
				songobj.Parent = workspace
				repeat
					if not songobj.Playing then choosesong() end
					if beattick < tick() and SongBeats.Enabled and FOV.Enabled then
						beattick = tick() + songbpm
						oldfov = math.min(bedwars.FovController:getFOV() * (bedwars.SprintController.sprinting and 1.1 or 1), 120)
						gameCamera.FieldOfView = oldfov - FOVValue.Value
						songtween = tweenService:Create(gameCamera, TweenInfo.new(math.min(songbpm, 0.2), Enum.EasingStyle.Linear), {FieldOfView = oldfov})
						songtween:Play()
					end
					task.wait()
				until not SongBeats.Enabled
			else
				if songobj then
					songobj:Destroy()
				end
				if songtween then
					songtween:Cancel()
				end
				if oldfov then
					gameCamera.FieldOfView = oldfov
				end
				table.clear(alreadypicked)
			end
		end,
		Tooltip = 'Built in mp3 player'
	})
	List = SongBeats:CreateTextList({
		Name = 'Songs',
		Placeholder = 'filepath/bpm/start'
	})
	FOV = SongBeats:CreateToggle({
		Name = 'Beat FOV',
		Function = function(callback)
			if FOVValue.Object then
				FOVValue.Object.Visible = callback
			end
			if SongBeats.Enabled then
				SongBeats:Toggle()
				SongBeats:Toggle()
			end
		end,
		Default = true
	})
	FOVValue = SongBeats:CreateSlider({
		Name = 'Adjustment',
		Min = 1,
		Max = 30,
		Default = 5,
		Darker = true
	})
	Volume = SongBeats:CreateSlider({
		Name = 'Volume',
		Function = function(val)
			if songobj then 
				songobj.Volume = val / 100 
			end
		end,
		Min = 1,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
end)
	
run(function()
	local SoundChanger
	local List
	local soundlist = {}
	local old
	
	SoundChanger = vape.Legit:CreateModule({
		Name = 'SoundChanger',
		Function = function(callback)
			if callback then
				old = bedwars.SoundManager.playSound
				bedwars.SoundManager.playSound = function(self, id, ...)
					if soundlist[id] then
						id = soundlist[id]
					end
	
					return old(self, id, ...)
				end
			else
				bedwars.SoundManager.playSound = old
				old = nil
			end
		end,
		Tooltip = 'Change ingame sounds to custom ones.'
	})
	List = SoundChanger:CreateTextList({
		Name = 'Sounds',
		Placeholder = '(DAMAGE_1/ben.mp3)',
		Function = function()
			table.clear(soundlist)
			for _, entry in List.ListEnabled do
				local split = entry:split('/')
				local id = bedwars.SoundList[split[1]]
				if id and #split > 1 then
					soundlist[id] = split[2]:find('rbxasset') and split[2] or isfile(split[2]) and assetfunction(split[2]) or ''
				end
			end
		end
	})
end)
	
run(function()
	local UICleanup
	local OpenInv
	local KillFeed
	local OldTabList
	local HotbarApp = getRoactRender((function()
		local ok, r = pcall(function() return require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-app']).HotbarApp.render end)
		return ok and r or nil
	end)())
	if not HotbarApp then warn('[fix] UICleanup: HotbarApp missing') return end
	local HotbarOpenInventory = require(lplr.PlayerScripts.TS.controllers.global.hotbar.ui['hotbar-open-inventory']).HotbarOpenInventory
	local old, new = {}, {}
	local oldkillfeed
	
	vape:Clean(function()
		for _, v in new do
			table.clear(v)
		end
		for _, v in old do
			table.clear(v)
		end
		table.clear(new)
		table.clear(old)
	end)
	
	local function modifyconstant(func, ind, val)
		if not old[func] then old[func] = {} end
		if not new[func] then new[func] = {} end
		if not old[func][ind] then
			local typing = type(old[func][ind])
			if typing == 'function' or typing == 'userdata' then return end
			local okc, cur = pcall(debug.getconstant, func, ind)
		if not okc then return end
		old[func][ind] = cur
		end
		if typeof(old[func][ind]) ~= typeof(val) and val ~= nil then return end
	
		new[func][ind] = val
		if UICleanup.Enabled then
			if val then
				pcall(debug.setconstant, func, ind, val)
			else
				pcall(debug.setconstant, func, ind, old[func][ind])
				old[func][ind] = nil
			end
		end
	end
	
	UICleanup = vape.Legit:CreateModule({
		Name = 'UI Cleanup',
		Function = function(callback)
			for i, v in (callback and new or old) do
				for i2, v2 in v do
					pcall(debug.setconstant, i, i2, v2)
				end
			end
			if callback then
				if OpenInv.Enabled then
					oldinvrender = HotbarOpenInventory.render
					HotbarOpenInventory.render = function()
						return bedwars.Roact.createElement('TextButton', {Visible = false}, {})
					end
				end
	
				if KillFeed.Enabled then
					oldkillfeed = bedwars.KillFeedController.addToKillFeed
					bedwars.KillFeedController.addToKillFeed = function() end
				end
	
				if OldTabList.Enabled then
					starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
				end
			else
				if oldinvrender then
					HotbarOpenInventory.render = oldinvrender
					oldinvrender = nil
				end
	
				if KillFeed.Enabled then
					bedwars.KillFeedController.addToKillFeed = oldkillfeed
					oldkillfeed = nil
				end
	
				if OldTabList.Enabled then
					starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
				end
			end
		end,
		Tooltip = 'Cleans up the UI for kits & main'
	})
	UICleanup:CreateToggle({
		Name = 'Resize Health',
		Function = function(callback)
			modifyconstant(HotbarApp, 60, callback and 1 or nil)
			modifyconstant((safeUpvalue(HotbarApp, 15) or {}).render, 30, callback and 1 or nil)
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).tweenPosition, 16, callback and 0 or nil)
		end,
		Default = true
	})
	UICleanup:CreateToggle({
		Name = 'No Hotbar Numbers',
		Function = function(callback)
			local func = oldinvrender or HotbarOpenInventory.render
			modifyconstant((safeUpvalue(HotbarApp, 23) or {}).render, 90, callback and 0 or nil)
			modifyconstant(func, 71, callback and 0 or nil)
		end,
		Default = true
	})
	OpenInv = UICleanup:CreateToggle({
		Name = 'No Inventory Button',
		Function = function(callback)
			modifyconstant(HotbarApp, 78, callback and 0 or nil)
			if UICleanup.Enabled then
				if callback then
					oldinvrender = HotbarOpenInventory.render
					HotbarOpenInventory.render = function()
						return bedwars.Roact.createElement('TextButton', {Visible = false}, {})
					end
				else
					HotbarOpenInventory.render = oldinvrender
					oldinvrender = nil
				end
			end
		end,
		Default = true
	})
	KillFeed = UICleanup:CreateToggle({
		Name = 'No Kill Feed',
		Function = function(callback)
			if UICleanup.Enabled then
				if callback then
					oldkillfeed = bedwars.KillFeedController.addToKillFeed
					bedwars.KillFeedController.addToKillFeed = function() end
				else
					bedwars.KillFeedController.addToKillFeed = oldkillfeed
					oldkillfeed = nil
				end
			end
		end,
		Default = true
	})
	OldTabList = UICleanup:CreateToggle({
		Name = 'Old Player List',
		Function = function(callback)
			if UICleanup.Enabled then
				starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, callback)
			end
		end,
		Default = true
	})
	UICleanup:CreateToggle({
		Name = 'Fix Queue Card',
		Function = function(callback)
			modifyconstant(bedwars.QueueCard.render, 15, callback and 0.1 or nil)
		end,
		Default = true
	})
end)
	
run(function()
	local Viewmodel
	local Depth
	local Horizontal
	local Vertical
	local NoBob
	local Rots = {}
	local old, oldc1
	
	Viewmodel = vape.Legit:CreateModule({
		Name = 'Viewmodel',
		Function = function(callback)
			local viewmodel = gameCamera:FindFirstChild('Viewmodel')
			if callback then
				old = bedwars.ViewmodelController.playAnimation
				oldc1 = viewmodel and viewmodel.RightHand.RightWrist.C1 or CFrame.identity
				if NoBob.Enabled then
					bedwars.ViewmodelController.playAnimation = function(self, animtype, ...)
						if bedwars.AnimationType and animtype == bedwars.AnimationType.FP_WALK then return end
						return old(self, animtype, ...)
					end
				end
	
				bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
				if viewmodel then
					gameCamera.Viewmodel.RightHand.RightWrist.C1 = oldc1 * CFrame.Angles(math.rad(Rots[1].Value), math.rad(Rots[2].Value), math.rad(Rots[3].Value))
				end
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', -Depth.Value)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', Horizontal.Value)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', Vertical.Value)
			else
				bedwars.ViewmodelController.playAnimation = old
				if viewmodel then
					viewmodel.RightHand.RightWrist.C1 = oldc1
				end
	
				bedwars.InventoryViewmodelController:handleStore(bedwars.Store:getState())
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', 0)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', 0)
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', 0)
				old = nil
			end
		end,
		Tooltip = 'Changes the viewmodel animations'
	})
	Depth = Viewmodel:CreateSlider({
		Name = 'Depth',
		Min = 0,
		Max = 2,
		Default = 0.8,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_DEPTH_OFFSET', -val)
			end
		end
	})
	Horizontal = Viewmodel:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 2,
		Default = 0.8,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_HORIZONTAL_OFFSET', val)
			end
		end
	})
	Vertical = Viewmodel:CreateSlider({
		Name = 'Vertical',
		Min = -0.2,
		Max = 2,
		Default = -0.2,
		Decimal = 10,
		Function = function(val)
			if Viewmodel.Enabled then
				lplr.PlayerScripts.TS.controllers.global.viewmodel['viewmodel-controller']:SetAttribute('ConstantManager_VERTICAL_OFFSET', val)
			end
		end
	})
	for _, name in {'Rotation X', 'Rotation Y', 'Rotation Z'} do
		table.insert(Rots, Viewmodel:CreateSlider({
			Name = name,
			Min = 0,
			Max = 360,
			Function = function(val)
				if Viewmodel.Enabled then
					gameCamera.Viewmodel.RightHand.RightWrist.C1 = oldc1 * CFrame.Angles(math.rad(Rots[1].Value), math.rad(Rots[2].Value), math.rad(Rots[3].Value))
				end
			end
		}))
	end
	NoBob = Viewmodel:CreateToggle({
		Name = 'No Bobbing',
		Default = true,
		Function = function()
			if Viewmodel.Enabled then
				Viewmodel:Toggle()
				Viewmodel:Toggle()
			end
		end
	})
end)
	
run(function()
	local WinEffect
	local List
	local NameToId = {}
	
	WinEffect = vape.Legit:CreateModule({
		Name = 'WinEffect',
		Function = function(callback)
			if callback then
				WinEffect:Clean(vapeEvents.MatchEndEvent.Event:Connect(function()
					if type(getconnections) ~= 'function' then return end
				for i, v in getconnections(bedwars.Client:Get('WinEffectTriggered').instance.OnClientEvent) do
						if v.Function then
							v.Function({
								winEffectType = NameToId[List.Value],
								winningPlayer = lplr
							})
						end
					end
				end))
			end
		end,
		Tooltip = 'Allows you to select any clientside win effect'
	})
	local WinEffectName = {}
	for i, v in (bedwars.WinEffectMeta or {}) do
		table.insert(WinEffectName, v.name)
		NameToId[v.name] = i
	end
	table.sort(WinEffectName)
	List = WinEffect:CreateDropdown({
		Name = 'Effects',
		List = WinEffectName
	})
end)

run(function()
	local FastPlace
	local CPS

	local old = bedwars.SharedConstants and bedwars.SharedConstants.BLOCK_PLACE_CPS or 12

	FastPlace = resolveCategory('World'):CreateModule({
		Name = 'Fast Place',
		Alias = {'CPS', 'Block'},
		Tooltip = 'Changes place delay',
		Function = function(call)
					if bedwars.SharedConstants then
			bedwars.DefaultPlaceCPS = bedwars.DefaultPlaceCPS or old
			bedwars.SharedConstants.BLOCK_PLACE_CPS = (call and CPS.Value) or bedwars.DefaultPlaceCPS
		end
		end
	})
	CPS = FastPlace:CreateSlider({
		Name = 'Cps',
		Min = 1,
		Max = 100,
		Default = 13,
		Function = function(val)
			if FastPlace.Enabled then
				if bedwars.SharedConstants then bedwars.SharedConstants.BLOCK_PLACE_CPS = val end
			end
		end
	})
	FastPlace:CreateButton({
		Name = 'Reset to bedwars cps',
		Function = function()
			CPS:SetValue(12)
		end
	})
end)
run(function()
	local Shaders
	local Lighting = lightingService
	local old = {
		Technology = nil,
		GlobalShadows = nil,
		SS = nil, -- HITLER,
		Bright = nil,
		EC = nil,
		EDS =  nil,
		CT = nil,
		ODA = nil,
		ESS = nil,
	}
	Shaders = vape.Legit:CreateModule({
		Name = "Shaders",
		Function = function(callback)
			if callback then
				pcall(function()
					local RS = replicatedStorage
					local folder = Instance.new("Folder")
					folder.Name = "LightingStuffThingys"
					folder.Parent = RS

					for _, v in ipairs(Lighting:GetChildren()) do
						v.Parent = folder
					end
				end)
				pcall(function()
					old.Technology = Lighting.Technology
					old.GlobalShadows = Lighting.GlobalShadows
					old.SS = Lighting.ShadowSoftness
					old.Bright = Lighting.Brightness
					old.EC = Lighting.ExposureCompensation
					old.EDS = Lighting.EnvironmentDiffuseScale
					old.ESS = Lighting.EnvironmentSpecularScale
					old.CT = Lighting.ClockTime
					old.ODA = Lighting.OutdoorAmbient
					Lighting.GlobalShadows = true
					Lighting.ShadowSoftness = 0.7
					Lighting.Brightness = 1.5
					Lighting.ExposureCompensation = -0.15
					Lighting.EnvironmentDiffuseScale = 0.6
					Lighting.EnvironmentSpecularScale = 0.4
					Lighting.ClockTime = 14
					Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 160)
					Lighting.Technology = Enum.Technology.Future
				end)

				local Bloom = Instance.new("BloomEffect")
				Bloom.Intensity = 0.45
				Bloom.Size = 32
				Bloom.Threshold = 0.9
				Bloom:SetAttribute('ShadersAdded', true)
			Bloom.Parent = Lighting

				local Color = Instance.new("ColorCorrectionEffect")
				Color.Brightness = 0.05
				Color.Contrast = -0.05
				Color.Saturation = 0.12
				Color.TintColor = Color3.fromRGB(255, 242, 230)
				Color:SetAttribute('ShadersAdded', true)
			Color.Parent = Lighting

				local DoF = Instance.new("DepthOfFieldEffect")
				DoF.FarIntensity = 0.15
				DoF.NearIntensity = 0
				DoF.FocusDistance = 60
				DoF.InFocusRadius = 50
				DoF:SetAttribute('ShadersAdded', true)
			DoF.Parent = Lighting

				local Blur = Instance.new("BlurEffect")
				Blur.Size = 2
				Blur:SetAttribute('ShadersAdded', true)
			Blur.Parent = Lighting

				local Atmosphere = Instance.new("Atmosphere")
				Atmosphere.Density = 0.35
				Atmosphere.Offset = 0.25
				Atmosphere.Glare = 0
				Atmosphere.Haze = 1.2
				Atmosphere.Color = Color3.fromRGB(245, 235, 225)
				Atmosphere:SetAttribute('ShadersAdded', true)
			Atmosphere.Parent = Lighting
			else
				pcall(function()
									for _, v in ipairs(lightingService:GetChildren()) do
					if v:GetAttribute('ShadersAdded') then
						v:Destroy()
					end
				end
					task.wait(0.025)
					local RS = replicatedStorage
					local folder = RS:FindFirstChild("LightingStuffThingys")
					if not folder then return end
					local children = folder:GetChildren()

					for _, v in ipairs(children) do
						v.Parent = Lighting
					end

					folder:Destroy()
				end)
				pcall(function()
					Lighting.Technology = old.Technology
					Lighting.GlobalShadows = old.GlobalShadows
					Lighting.ShadowSoftness = old.SS
					Lighting.Brightness = old.Bright
					Lighting.ExposureCompensation = old.EC
					Lighting.EnvironmentDiffuseScale = old.EDS
					Lighting.EnvironmentSpecularScale = old.ESS
					Lighting.ClockTime = old.CT
					Lighting.OutdoorAmbient = old.ODA
					task.wait(.025)
					old.Technology = nil
					old.GlobalShadows = nil
					old.SS = nil
					old.Bright = nil
					old.EC = nil
					old.EDS = nil
					old.ESS = nil
					old.CT = nil
					old.ODA = nil
				end)
			end
		end
	})
end)

run(function()
	local MouseTP
	local mode
	local pos
	local function getNearestPlayer()
		local character = lplr.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end

		local nearestPlayer = nil
		local shortestDistance = math.huge or (2^1024-1)
		local myPos = hrp.Position

		for _, player in ipairs(playersService:GetPlayers()) do
			if player ~= lplr then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if root and hum and hum.Health > 0 then
					local dist = (root.Position - myPos).Magnitude
										if dist < shortestDistance then
						nearestPlayer = player
						shortestDistance = dist
					end
				end
			end
		end

		return nearestPlayer
	end
	local function Elektra(type)
		if type == "Mouse" then
			local rayCheck = RaycastParams.new()
			rayCheck.RespectCanCollide = true
			local ray = cloneref(lplr:GetMouse()).UnitRay
			rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
			ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayCheck)
			position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
			if not position then
				notif('MouseTP', 'No position found.', 5)
				MouseTP:Toggle(false)
				return
			end
			
			if bedwars.AbilityController:canUseAbility('ELECTRIC_DASH') then
				local info = TweenInfo.new(0.72,Enum.EasingStyle.Linear,Enum.EasingDirection.Out)
				local tween = tweenService:Create(entitylib.character.RootPart,info,{CFrame = CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector)})
				tween:Play()
				task.wait(0.69)
				bedwars.AbilityController:useAbility('ELECTRIC_DASH')
				MouseTP:Toggle(false)
			end
		else
			local FoundedPLR = getNearestPlayer()
			if FoundedPLR then
				local position = FoundedPLR.Character.HumanoidRootPart.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
				if not position then
					notif('MouseTP', 'No position found.', 5)
					MouseTP:Toggle(false)
					return
				end
				
				if bedwars.AbilityController:canUseAbility('ELECTRIC_DASH') then
					local info = TweenInfo.new(0.72,Enum.EasingStyle.Linear,Enum.EasingDirection.Out)
					local tween = tweenService:Create(entitylib.character.RootPart,info,{CFrame = CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector)})
					tween:Play()
					task.wait(0.69)
					bedwars.AbilityController:useAbility('ELECTRIC_DASH')
					MouseTP:Toggle(false)
				end
			end
		end
	end
	
	local function Davey(type)
		if type == "Mouse" then
			local Cannon = getItem("cannon")
			local ray = cloneref(lplr:GetMouse()).UnitRay
			local rayCheck = RaycastParams.new()
			rayCheck.RespectCanCollide = true
			rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
			ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayCheck)
			position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)

			if not position then
				notif('MouseTP', 'No position found.', 5,"warning")
				MouseTP:Toggle(false)
				return
			end

				
			if not Cannon then
				notif('MouseTP', 'No cannon found.', 5,"warning")
				MouseTP:Toggle(false)
				return
			end

			if not entitylib.isAlive then
				notif('MouseTP', 'Cannot locate where i am at?', 5,"warning")
				MouseTP:Toggle(false)
				return
			end
			local pos = entitylib.character.RootPart.Position
			pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
			local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
			bedwars.placeBlock(rounded, 'cannon', false)
			local block, blockpos = getPlacedBlock(rounded)
			if block then
				if block.Name == "cannon" then
					if (entitylib.character.RootPart.Position - block.Position).Magnitude < 20 then
						bedwars.Client:Get(remotes.CannonAim):SendToServer({
							cannonBlockPos = blockpos,
							lookVector = position
						})
						local broken = 0.1
						if bedwars.BlockController:calculateBlockDamage(lplr, {blockPosition = blockpos}) < block:GetAttribute('Health') then
							broken = 0.4
							bedwars.breakBlock(block, true, true)
						end
			
						task.delay(broken, function()
							for _ = 1, 3 do
								local call = bedwars.Client:Get(remotes.CannonLaunch):CallServer({cannonBlockPos = blockpos})
								local hum = entitylib.isAlive and entitylib.character.Humanoid
								if hum and hum:GetState() ~= Enum.HumanoidStateType.Jumping then
									hum:ChangeState(Enum.HumanoidStateType.Jumping)
								end
								if call then
									bedwars.breakBlock(block, true, true)
									break
								end
								task.wait(0.1)
							end
						end)
						MouseTP:Toggle(false)
					end
				end
			end
		else
			local Cannon = getItem("cannon")
			local FoundedPLR = getNearestPlayer()
			if FoundedPLR then
				local position = FoundedPLR.Character.HumanoidRootPart.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
				local old = nil
				if not position then
					notif('MouseTP', 'No position found.', 5)
					MouseTP:Toggle(false)
					return
				end
				if not Cannon then
					notif('MouseTP', 'No cannon found.', 5,"warning")
					MouseTP:Toggle(false)
					return
				end

				if not entitylib.isAlive then
					notif('MouseTP', 'Cannot locate where i am at?', 5,"warning")
					MouseTP:Toggle(false)
					return
				end
				local pos = entitylib.character.RootPart.Position
				pos = pos - Vector3.new(0, (entitylib.character.HipHeight + (entitylib.character.RootPart.Size.Y / 2)) - 3, 0)
				local rounded = Vector3.new(math.round(pos.X / 3) * 3, math.round(pos.Y / 3) * 3, math.round(pos.Z / 3) * 3)
				bedwars.placeBlock(rounded, 'cannon', false)
				local block, blockpos = getPlacedBlock(rounded)
				if block then
					if block.Name == "cannon" then
						if (entitylib.character.RootPart.Position - block.Position).Magnitude < 20 then
							bedwars.Client:Get(remotes.CannonAim):SendToServer({
								cannonBlockPos = blockpos,
								lookVector = position
							})
							local broken = 0.1
							if bedwars.BlockController:calculateBlockDamage(lplr, {blockPosition = blockpos}) < block:GetAttribute('Health') then
								broken = 0.4
								bedwars.breakBlock(block, true, true)
							end
				
							task.delay(broken, function()
								for _ = 1, 3 do
									local call = bedwars.Client:Get(remotes.CannonLaunch):CallServer({cannonBlockPos = blockpos})
									local hum = entitylib.isAlive and entitylib.character.Humanoid
								if hum and hum:GetState() ~= Enum.HumanoidStateType.Jumping then
									hum:ChangeState(Enum.HumanoidStateType.Jumping)
								end
									if call then
										bedwars.breakBlock(block, true, true)
										break
									end
									task.wait(0.1)
								end
							end)
							MouseTP:Toggle(false)
						end
					end
				end
			end
		end
	end

	local function Yuzi(type)
		if type == "Mouse" then
			local old = nil
			local rayCheck = RaycastParams.new()
			rayCheck.RespectCanCollide = true
			local ray = cloneref(lplr:GetMouse()).UnitRay
			rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
			ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayCheck)
			position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
			if not position then
				notif('MouseTP', 'No position found.', 5)
				MouseTP:Toggle(false)
				return
			end
			
			if bedwars.AbilityController:canUseAbility('dash') then
				old = bedwars.DaoController.dashForward
				bedwars.DaoController.dashForward = function(v1,v2)
					local arg = nil
					if v1 then
						arg = v1
					else
						arg = v2
					end
					if entitylib.isAlive then
						entitylib.character.RootPart.CFrame = CFrame.lookAt(entitylib.character.RootPart.Position,entitylib.character.RootPart.Position + arg * Vector3.new(1, 0, 1))
						entitylib.character.Humanoid.JumpHeight = 0.5
						entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
						entitylib.character.RootPart:ApplyImpulse((position - entitylib.character.RootPart.Position).Unit * entitylib.character.RootPart.AssemblyMass * 60)
						bedwars.JumpHeightController:setJumpHeight(cloneref(game:GetService("StarterPlayer")).CharacterJumpHeight)
						bedwars.SoundManager:playSound(bedwars.SoundList.DAO_SLASH)
						local any_playAnimation_result1 = bedwars.GameAnimationUtil:playAnimation(lplr, bedwars.AnimationType.DAO_DASH)
						if any_playAnimation_result1 ~= nil then
							any_playAnimation_result1:AdjustSpeed(2.5)
						end
					end
				end
				bedwars.AbilityController:useAbility('dash',nil,{
					direction = gameCamera.CFrame.LookVector,
					origin = entitylib.character.RootPart.Position,
					weapon = store.hand.tool.Name,
				})
				task.wait(0.15)
				bedwars.DaoController.dashForward = old
				old = nil
				MouseTP:Toggle(false)
			end
		else
			local FoundedPLR = getNearestPlayer()
			if FoundedPLR then
				local position = FoundedPLR.Character.HumanoidRootPart.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
				local old = nil
				if not position then
					notif('MouseTP', 'No position found.', 5)
					MouseTP:Toggle(false)
					return
				end
				
				if bedwars.AbilityController:canUseAbility('dash') then
					old = bedwars.DaoController.dashForward
					bedwars.DaoController.dashForward = function(v1,v2)
						local arg = nil
						if v1 then
							arg = v1
						else
							arg = v2
						end
						if entitylib.isAlive then
							entitylib.character.RootPart.CFrame = CFrame.lookAt(entitylib.character.RootPart.Position,entitylib.character.RootPart.Position + arg * Vector3.new(1, 0, 1))
							entitylib.character.Humanoid.JumpHeight = 0.5
							entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
							entitylib.character.RootPart:ApplyImpulse((position - entitylib.character.RootPart.Position).Unit * entitylib.character.RootPart.AssemblyMass * 60)
							bedwars.JumpHeightController:setJumpHeight(cloneref(game:GetService("StarterPlayer")).CharacterJumpHeight)
							bedwars.SoundManager:playSound(bedwars.SoundList.DAO_SLASH)
							local any_playAnimation_result1 = bedwars.GameAnimationUtil:playAnimation(lplr, bedwars.AnimationType.DAO_DASH)
							if any_playAnimation_result1 ~= nil then
								any_playAnimation_result1:AdjustSpeed(2.5)
							end
						end
					end
					bedwars.AbilityController:useAbility('dash',nil,{
						direction = gameCamera.CFrame.LookVector,
						origin = entitylib.character.RootPart.Position,
						weapon = store.hand.tool.Name,
					})
					task.wait(0.15)
					bedwars.DaoController.dashForward = old
					old = nil
					MouseTP:Toggle(false)
				end
			end
		end
	end

	local function Zar(type)
		notif('MouseTP', 'Comming soon!', 8,'warning')
		MouseTP:Toggle(false)
		return
	end

	local function Mouse(type)
		if type == "Mouse" then
			local position
			local rayCheck = RaycastParams.new()
			rayCheck.RespectCanCollide = true
			local ray = cloneref(lplr:GetMouse()).UnitRay
			rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
			ray = workspace:Raycast(ray.Origin, ray.Direction * 10000, rayCheck)
						position = ray and ray.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
			if position then
				entitylib.character.RootPart.CFrame = CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector)
			end

			if not position then
				notif('MouseTP', 'No position found.', 5)
				MouseTP:Toggle(false)
				return
			end
		else
			local FoundedPLR = getNearestPlayer()
			if FoundedPLR then
				local position = FoundedPLR.Character.HumanoidRootPart.Position + Vector3.new(0, entitylib.character.HipHeight or 2, 0)
				entitylib.character.RootPart.CFrame = CFrame.lookAlong(position, entitylib.character.RootPart.CFrame.LookVector)
				if not position then
					notif('MouseTP', 'No player found.', 5)
					MouseTP:Toggle(false)
					return
				end
			end
		end
		MouseTP:Toggle(false)
	end

	MouseTP = vape.Categories.Utility:CreateModule({
		Name = 'MouseTP',
		Function = function(callback)
			if not callback then return end
			if callback then
				if mode.Value == "Mouse" then
					Mouse(pos.Value)
				elseif mode.Value == "Kits" then
					if store.equippedKit == "elektra" then
						Elektra(pos.Value)
					elseif store.equippedKit == "davey" then
						Davey(pos.Value)
					elseif store.equippedKit == "dasher" then
						Yuzi(pos.Value)
					elseif store.equippedKit == "gun_blade" then
						Zar(pos.Value)
					else
						vape:CreateNotification("MouseTP", "Current kit is not supported for MouseTP", 4.5, "warning")
						MouseTP:Toggle(false)
						return
					end
				else
					Mouse()
				end
			end
		end,
	})
	mode = MouseTP:CreateDropdown({
		Name = "Mode",
		List = {'Mouse','Kits'}
	})
	pos =  MouseTP:CreateDropdown({
		Name = "Position",
		List = {'Cloeset Player', 'Mouse'}
	})
end)


-- [v3] AutoWin removed
-- [patch] A3c AutoWin(EAW) legacy tail : dangling legacy block removed (291 lines)
run(function()
	local AutoHonor
	local Delay
	local honoredusers = {}
	local maxhonors = 2
	
	local function getTeammates()
		local teammates = {}
		local nonteammates = {}
		local myTeam = lplr.Team
		
		for i, plr in playersService:GetPlayers() do
			if plr ~= lplr then
				if plr.Team == myTeam then
					table.insert(teammates, plr)
				else
					table.insert(nonteammates, plr)
				end
			end
		end
		return teammates, nonteammates
	end
	
	local function honorPlayers()
		if #honoredusers >= maxhonors then return end
		
		local teammates, nonteammates = getTeammates()
		
		if #teammates > 0 and #honoredusers < maxhonors then
			local randomTeammate = teammates[math.random(1, #teammates)]
			if not honoredusers[randomTeammate.UserId] then
				task.wait(Delay.Value)
				bedwars.HonorController:honorPlayer(randomTeammate.UserId)
				honoredusers[randomTeammate.UserId] = true
			end
		end
		
		if #nonteammates > 0 and #honoredusers < maxhonors then
			local randomEnemy = nonteammates[math.random(1, #nonteammates)]
			if not honoredusers[randomEnemy.UserId] then
				task.wait(Delay.Value)
				bedwars.HonorController:honorPlayer(randomEnemy.UserId)
				honoredusers[randomEnemy.UserId] = true
			end
		end
	end
	
	AutoHonor = resolveCategory('Utility'):CreateModule({
		Name = "AutoHonor",
		Function = function(callback)
			if callback then
				AutoHonor:Clean(vapeEvents.EntityDeathEvent.Event:Connect(function(deathTable)
					if deathTable.finalKill and deathTable.entityInstance == lplr.Character and isEveryoneDead() and store.matchState ~= 2 then
						honorPlayers()
					end
				end))
				AutoHonor:Clean(vapeEvents.MatchEndEvent.Event:Connect(function(...)
					honorPlayers()
				end))
			else
				table.clear(honoredusers)
			end
		end
	})
	Delay = AutoHonor:CreateSlider({
		Name = 'Delay',
		Min = 0,
		Max = 1,
		Decimal = 100,
		Default = 0.05
	})
end)

-- [FIX] KitSkins removed (duplicate of SkinChanger)


run(function()
	local PotatoMode
	local originalProperties = {}
	local blockMonitorConnections = {}
	local processedBlocks = {}
	
	local blockColors = {
		["clay_white"] = Color3.fromRGB(255, 255, 255),
		["wool_white"] = Color3.fromRGB(255, 255, 255),
		["wool_red"] = Color3.fromRGB(255, 50, 50),
		["wool_green"] = Color3.fromRGB(50, 255, 50),
		["grass"] = Color3.fromRGB(50, 255, 50),
		["moss_block"] = Color3.fromRGB(50, 255, 50),
		["wool_blue"] = Color3.fromRGB(50, 100, 255),
		["wool_yellow"] = Color3.fromRGB(255, 255, 50),
		["wool_orange"] = Color3.fromRGB(255, 150, 50),
		["clay_orange"] = Color3.fromRGB(255, 150, 50),
		["wool_purple"] = Color3.fromRGB(180, 50, 255),
		["clay_light_brown"] = Color3.fromRGB(200, 170, 120),
		["wool_pink"] = Color3.fromRGB(255, 100, 200),
		["wool_black"] = Color3.fromRGB(50, 50, 50),
		["wool_cyan"] = Color3.fromRGB(50, 255, 255),
		["wool_magenta"] = Color3.fromRGB(255, 50, 150),
		["wool_lime"] = Color3.fromRGB(150, 255, 50),
		["wool_brown"] = Color3.fromRGB(150, 75, 0),
		["wood_plank_spruce"] = Color3.fromRGB(222, 184, 135),
		["wool_light_blue"] = Color3.fromRGB(100, 200, 255),
		["wool_gray"] = Color3.fromRGB(150, 150, 150),
		["clay"] = Color3.fromRGB(220, 180, 140),
		["wood"] = Color3.fromRGB(180, 140, 100),
		["stone"] = Color3.fromRGB(150, 150, 150),
		["andesite"] = Color3.fromRGB(150, 150, 150),
		["cobblestone"] = Color3.fromRGB(150, 150, 150),
		["obsidian"] = Color3.fromRGB(50, 30, 80),
		["bedrock"] = Color3.fromRGB(80, 80, 80),
		["tnt"] = Color3.fromRGB(255, 50, 50),
		["sandstone"] = Color3.fromRGB(220, 200, 150),
		["sand"] = Color3.fromRGB(220, 200, 150),
		["wool"] = Color3.fromRGB(200, 200, 200),
		["bed"] = Color3.fromRGB(200, 50, 50),
		["concrete"] = Color3.fromRGB(180, 180, 180),
	}
	
	local cachedColors = {}
	
	local function getBlockColor(blockName)
		if cachedColors[blockName] then
			return cachedColors[blockName]
		end
		
		if blockColors[blockName] then
			cachedColors[blockName] = blockColors[blockName]
			return blockColors[blockName]
		end
		
		local lowerName = blockName:lower()
		
		if blockColors[lowerName] then
			cachedColors[blockName] = blockColors[lowerName]
			return blockColors[lowerName]
		end
		
		if lowerName:find("wool", 1, true) then 
			for key, color in pairs(blockColors) do
				if key:find("wool", 1, true) and lowerName:find(key, 1, true) then
					cachedColors[blockName] = color
					return color
				end
			end
			cachedColors[blockName] = blockColors["wool"]
			return blockColors["wool"]
		end
		
		for name, color in pairs(blockColors) do
			if lowerName:find(name, 1, true) then
				cachedColors[blockName] = color
				return color
			end
		end
		
		local defaultColor = Color3.fromRGB(150, 150, 150)
		cachedColors[blockName] = defaultColor
		return defaultColor
	end
	
	local function cleanupDeadReferences()
		for block, _ in pairs(originalProperties) do
			if not block or not block.Parent then
				originalProperties[block] = nil
				processedBlocks[block] = nil
			end
		end
	end
	
	local function simplifyBlock(block)
		if not block or not block.Parent or processedBlocks[block] then return end
		
		if not originalProperties[block] then
			originalProperties[block] = {
				Material = block.Material,
				Color = block.Color,
				TextureID = block:IsA("MeshPart") and block.TextureID or nil,
				Textures = {}
			}
			
			for _, child in block:GetChildren() do
				if child:IsA("Texture") or child:IsA("Decal") then
					table.insert(originalProperties[block].Textures, {
						Class = child.ClassName,
						Texture = child.Texture,
						StudsPerTileU = child.StudsPerTileU,
						StudsPerTileV = child.StudsPerTileV,
						Face = child.Face,
						Transparency = child.Transparency,
						Color3 = child:IsA("Decal") and child.Color3 or nil
					})
				end
			end
		end
		
		block.Material = Enum.Material.SmoothPlastic
		block.Color = getBlockColor(block.Name)
		
		for _, child in block:GetChildren() do
			if child:IsA("Texture") or child:IsA("Decal") then
				child:Destroy()
			end
		end
		
		if block:IsA("MeshPart") and block.TextureID ~= "" then
			block.TextureID = ""
		end
		
		processedBlocks[block] = true
	end
	
	local function restoreBlock(block)
		if not block or not block.Parent then 
			originalProperties[block] = nil
			processedBlocks[block] = nil
			return 
		end
		
		local props = originalProperties[block]
		if not props then return end
		
		block.Material = props.Material or Enum.Material.Plastic
		block.Color = props.Color or Color3.fromRGB(255, 255, 255)
		
		if props.TextureID and block:IsA("MeshPart") then
			block.TextureID = props.TextureID
		end
		
		for _, textureProps in props.Textures do
			local newTexture
			if textureProps.Class == "Texture" then
				newTexture = Instance.new("Texture")
				newTexture.StudsPerTileU = textureProps.StudsPerTileU or 1
				newTexture.StudsPerTileV = textureProps.StudsPerTileV or 1
			else
				newTexture = Instance.new("Decal")
				newTexture.Color3 = textureProps.Color3 or Color3.fromRGB(255, 255, 255)
			end
			
			newTexture.Texture = textureProps.Texture or ""
			if textureProps.Class == 'Decal' then
			newTexture.Face = textureProps.Face or Enum.NormalId.Front
		end
			newTexture.Transparency = textureProps.Transparency or 0
			newTexture.Parent = block
		end
		
		originalProperties[block] = nil
		processedBlocks[block] = nil
	end
	
	local function isTargetBlock(obj)
		if not obj:IsA("BasePart") then return false end
		
		local name = obj.Name
		
		if blockColors[name] then return true end
		
		local lowerName = name:lower()
		return lowerName:find("wool", 1, true) or 
		       lowerName:find("clay", 1, true) or
		       lowerName:find("wood", 1, true) or 
		       lowerName:find("stone", 1, true) or 
		       lowerName:find("glass", 1, true) or
		       lowerName:find("plank", 1, true) or 
		       lowerName:find("bed", 1, true) or 
		       lowerName:find("obsidian", 1, true) or
		       lowerName:find("sand", 1, true) or 
		       lowerName:find("end", 1, true) or 
		       lowerName:find("tnt", 1, true) or
		       lowerName:find("barrier", 1, true) or 
		       lowerName:find("magic", 1, true) or 
		       lowerName:find("concrete", 1, true) or
		       lowerName:find("_block", 1, true) or 
		       obj:IsA("Seat")
	end
	
	local function processExistingBlocks(simplify)
		local descendants = workspace:GetDescendants()
		
		task.spawn(function()
			for i, obj in descendants do
				if isTargetBlock(obj) then
					if simplify then
						simplifyBlock(obj)
					else
						restoreBlock(obj)
					end
				end
			end
			
			if not simplify then
				cleanupDeadReferences()
			end
		end)
	end
	
	local function setupBlockMonitor(simplify)
		for _, conn in blockMonitorConnections do
			conn:Disconnect()
		end
		table.clear(blockMonitorConnections)
		
		if not simplify then return end
		
		local mainConn = workspace.DescendantAdded:Connect(function(descendant)
			if isTargetBlock(descendant) then
				task.defer(function()
					if descendant and descendant.Parent then
						simplifyBlock(descendant)
					end
				end)
			end
		end)
		
		table.insert(blockMonitorConnections, mainConn)
		
		local lastCleanup = 0
		local cleanupConn = runService.Heartbeat:Connect(function()
			local now = tick()
			if now - lastCleanup >= 5 then
				lastCleanup = now
				cleanupDeadReferences()
			end
		end)
		
		table.insert(blockMonitorConnections, cleanupConn)
	end
	
	PotatoMode = vape.Categories.Render:CreateModule({
		Name = 'PotatoMode',
		Function = function(callback)
			if callback then
				processExistingBlocks(true)
				setupBlockMonitor(true)
			else
				processExistingBlocks(false)
				for _, conn in blockMonitorConnections do
					conn:Disconnect()
				end
				table.clear(blockMonitorConnections)
				table.clear(cachedColors)
				cleanupDeadReferences()
			end
		end,
		Tooltip = 'Removes block textures but keeps colors'
	})
end)

run(function()
    local KitDisplay

    local function getKitMeta(player)
        local kit = player:GetAttribute('PlayingAsKits') or player:GetAttribute('PlayingAsKit') or 'none'
        local km = bedwars.BedwarsKitMeta or {}
		return km[kit] or km.none or {name = kit, renderImage = ''}
    end

    local function getPlayerFromDraft(render, name)
        local id = render and render:match('id=(%d+)')
        if id then
            local player = playersService:GetPlayerByUserId(tonumber(id))
            if player then
                return player
            end
        end

        for _, v in playersService:GetPlayers() do
            if render and render:find('id='..v.UserId, 1, true) then
                return v
            end

            if name and (v.Name == name or v.DisplayName == name or v:GetAttribute('DisguiseDisplayName') == name) then
                return v
            end

            local displayName
            pcall(function()
                displayName = bedwars.StreamerModeController:getDisplayName(v)
            end)
            if name and displayName == name then
                return v
            end
        end
		return nil
    end

    local waitForChild = function(start, ...)
        local parent = start
        for _, v in ({...}) do
            parent = parent and parent:WaitForChild(v, 5)
            if not parent then
                break
            end
        end
        return parent
    end

    local function getPlayerName(card)
        local textbar = card and card:FindFirstChild('TextBackgroundBar')
        local label = textbar and textbar:FindFirstChild('PlayerName') or card and card:FindFirstChild('PlayerName', true)
        return label and label.Text or ''
    end

    local function getDraftCard(container)
        if not container then return end
        return container.Name == 'MatchDraftPlayerCard' and container or container:FindFirstChild('MatchDraftPlayerCard', true)
    end

    local function callback5v5(v, plr)
        if not v then return end
        local render = v:FindFirstChild('PlayerRender', true)
        local player = plr or getPlayerFromDraft(render and render.Image or '', getPlayerName(v))

        if player then
            local kitImage = getKitMeta(player)
            local roact = v:FindFirstChild('KitImage')

            if not roact then
                roact = Instance.new('ImageLabel', v)
                roact.BackgroundTransparency = 1
                roact.AnchorPoint = Vector2.new(1, 0.5)
                roact.Position = UDim2.fromScale(1.05, 0.5)
                roact.Name = 'KitImage'
                roact.Size = UDim2.fromScale(1.5, 1.5)
                roact.ZIndex = 1
                roact.ImageTransparency = 0.4
                roact.SliceCenter = Rect.new(0, 0, 0, 0)
                roact.SliceScale = 1
                roact.ScaleType = Enum.ScaleType.Crop

                KitDisplay:Clean(roact)

                local ratio = Instance.new('UIAspectRatioConstraint', roact)
                ratio.Name = '1'
                ratio.AspectRatio = 1
                ratio.AspectType = Enum.AspectType.FitWithinMaxSize
                ratio.DominantAxis = Enum.DominantAxis.Width
            end

            roact.Image = kitImage.renderImage
            roact.Position = UDim2.fromScale(1.05, 0)
            tweenService:Create(roact, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
                Position = UDim2.fromScale(1.05, 0.4)
            }):Play()

            local function update()
                kitImage = getKitMeta(player)
                roact.Image = kitImage.renderImage
            end

            KitDisplay:Clean(player:GetAttributeChangedSignal('PlayingAsKits'):Connect(update))
            KitDisplay:Clean(player:GetAttributeChangedSignal('PlayingAsKit'):Connect(update))
        end
    end

    local function callbacksquad(v)
        if not v then return end
        local render = v:FindFirstChild('PlayerRender', true)
        local player = render and getPlayerFromDraft(render.Image, '') or nil

        if player then 
            local kitImage = getKitMeta(player)
            local Roact = v:FindFirstChild('Kitcvrender')

            if not Roact then
                local base = v:FindFirstChild('3') or v:WaitForChild('3', 5)
                if not base then return end
                Roact = base:Clone()
                Roact.Parent = v
                Roact.Name = 'Kitcvrender'
                KitDisplay:Clean(Roact)
            end

            Roact.Image = kitImage.renderImage

            KitDisplay:Clean(render:GetPropertyChangedSignal('Image'):Connect(function()
                local newplayer = getPlayerFromDraft(render.Image, '')
                if newplayer then
                    player = newplayer
                    kitImage = getKitMeta(player)
                    Roact.Image = kitImage.renderImage
                end
            end))

            local function update()
                kitImage = getKitMeta(player)
                Roact.Image = kitImage.renderImage
            end

            KitDisplay:Clean(player:GetAttributeChangedSignal('PlayingAsKits'):Connect(update))
            KitDisplay:Clean(player:GetAttributeChangedSignal('PlayingAsKit'):Connect(update))
        end
    end

    local function setup5v5(DraftApp)
        local Background = DraftApp:FindFirstChild('DraftAppBackground')
        local BodyContainer = Background and Background:FindFirstChild('1') and Background['1']:FindFirstChild('BodyContainer')
        local hooked = false

        for i = 1, 2 do
            local dtc = BodyContainer and BodyContainer:FindFirstChild('Team'..i..'Column')
            if dtc then
                hooked = true
                KitDisplay:Clean(dtc.ChildAdded:Connect(function(child)
                    task.delay(0.2, function()
                        if KitDisplay.Enabled then
                            callback5v5(getDraftCard(child))
                        end
                    end)
                end))

                for _, v: Instance in dtc:GetChildren() do
                    if v:IsA('Frame') then
                        callback5v5(getDraftCard(v))
                    end
                end
            end
        end

        if not hooked then
            for _, label in DraftApp:GetDescendants() do
                if label:IsA('TextLabel') and label.Name == 'PlayerName' then
                    local container = label.Parent
                    for _ = 1, 3 do
                        container = container and container.Parent
                    end
                    if container then
                        callback5v5(getDraftCard(container))
                    end
                end
            end

            KitDisplay:Clean(DraftApp.DescendantAdded:Connect(function(child)
                if child:IsA('TextLabel') and child.Name == 'PlayerName' then
                    task.delay(0.2, function()
                        local container = child.Parent
                        for _ = 1, 3 do
                            container = container and container.Parent
                        end
                        if KitDisplay.Enabled and container then
                            callback5v5(getDraftCard(container))
                        end
                    end)
                end
            end))
        end

        return hooked
    end

    local function setupSquad(DraftApp)
        local Background = DraftApp:FindFirstChild('DraftAppBackground')
        local BodyContainer = Background and Background:FindFirstChild('1') and Background['1']:FindFirstChild('BodyContainer')
        local TeamsColumn = BodyContainer and BodyContainer:FindFirstChild('TeamsColumn')
        if not TeamsColumn then return end

        for _, v: Instance in TeamsColumn:GetChildren() do
            if v:IsA('Frame') then
                local plrframe = waitForChild(v, '1', '2', '4')
                if plrframe then
                    for _, plr in plrframe:GetChildren() do
                        callbacksquad(plr)
                    end

                    KitDisplay:Clean(plrframe.ChildAdded:Connect(function(plr)
                        task.delay(1, callbacksquad, plr)
                    end))
                end
            end
        end
    end

    KitDisplay = vape.Categories.Render:CreateModule({
        Name = 'Kit Display',
		Tags = {'new'},
        Tooltip = 'Allows you to see the other opponent team\'s kits',
        Function = function(call)
            if call then
                local DraftApp = lplr.PlayerGui:WaitForChild('MatchDraftApp', 9e9)
                setup5v5(DraftApp)
                setupSquad(DraftApp)
            end
        end
    })
end)

run(function()
	local VelocityPlus
	local Mode
	local Chance
	local TargetCheck
	local rand = Random.new()
	local old = nil

	local function rotateY(v, deg)
		local r = math.rad(deg)
		return Vector3.new(
			v.X * math.cos(r) - v.Z * math.sin(r),
			0,
			v.X * math.sin(r) + v.Z * math.cos(r)
		)
	end

	VelocityPlus = vape.Categories.Combat:CreateModule({
		Name = 'VelocityPlus',
		Tooltip = 'Redirects knockback you receive in a chosen direction.',
		Function = function(callback)
			if callback then
								local release
				release = pushKnockback(function(nextKnock, root, mass, dir, knockback, ...)
					if rand:NextNumber(0, 100) > Chance.Value then
						return nextKnock(root, mass, dir, knockback, ...)
					end
					if TargetCheck.Enabled and not entitylib.EntityPosition({
						Range = 50, Part = 'RootPart', Players = true
					}) then
						return nextKnock(root, mass, dir, knockback, ...)
					end
					local victimPos = root.Position
					local victimFlat = Vector3.new(victimPos.X, 0, victimPos.Z)
					local awayVec = victimFlat - Vector3.new(dir.X, 0, dir.Z)
					if awayVec.Magnitude < 0.001 then
						return nextKnock(root, mass, dir, knockback, ...)
					end
					awayVec = awayVec.Unit
					local chosen = Mode.Value
					if chosen == 'Random' then
						chosen = ({'Left', 'Right', 'Pull'})[rand:NextInteger(1, 3)]
					end
					local desiredAway
					if chosen == 'Left' then
						desiredAway = rotateY(awayVec, 90)
					elseif chosen == 'Right' then
						desiredAway = rotateY(awayVec, -90)
					elseif chosen == 'Pull' then
						desiredAway = -awayVec
					else
						desiredAway = awayVec
					end
					local fakeAttacker = Vector3.new(
						victimPos.X - desiredAway.X * 100,
						dir.Y,
						victimPos.Z - desiredAway.Z * 100
					)
										return nextKnock(root, mass, fakeAttacker, knockback, ...)
				end)
				VelocityPlus:Clean(function() if release then release() end end)
			end
		end
	})

	Mode = VelocityPlus:CreateDropdown({
		Name = 'Direction',
		List = {'Left', 'Right', 'Pull', 'Random'},
		Default = 'Random',
		Tooltip = 'Left/Right: deflect sideways 90Â°\nPull: go past the attacker\nRandom: pick one each hit'
	})
	Chance = VelocityPlus:CreateSlider({
		Name = 'Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%',
		Tooltip = 'Probability the redirect applies per knockback event'
	})
	TargetCheck = VelocityPlus:CreateToggle({
		Name = 'Only when targeting',
		Tooltip = 'Only redirects knockback when an enemy is within 50 studs'
	})
end)

run(function()
	local ItemESP
	local Distance
	local Transparency
	local Scale 
	local WhitelistOnly
	local Whitelist = {ListEnabled = {}, Object = nil}

	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local Reference, Strings, Sizes = {}, {}, {}

	local function Added(ent)
		local Name = itemMeta(ent.Name).displayName or ent.Name
			if WhitelistOnly.Enabled and #Whitelist.ListEnabled > 0 then
		local allowed = false
		for _, entry in Whitelist.ListEnabled do
			local e = tostring(entry):lower()
			if e == Name:lower() or e == ent.Name:lower() then allowed = true break end
		end
		if not allowed then return end
	end

		Strings[ent] = (Name).. '%s'
		if Distance.Enabled then
			Strings[ent] = '<font color="rgb(85, 255, 85)">[</font><font color="rgb(255, 255, 255)">%s</font><font color="rgb(85, 255, 85)">]</font> '..Strings[ent]
		end

		local nametag = Instance.new('TextLabel')
		nametag.TextSize = 14 * Scale.Value
		nametag.Font = Enum.Font.Arial
		local size = getfontsize(removeTags(ent.Name), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
		nametag.Name = ent.Name
		nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
		nametag.AnchorPoint = Vector2.new(0.5, 1)
		nametag.BackgroundColor3 = Color3.new()
		nametag.BackgroundTransparency = 0.5
		nametag.BorderSizePixel = 0
		nametag.Visible = false
			nametag.Text = Distance.Enabled
		and string.format(Strings[ent], '0', (ent:GetAttribute('Amount') or 1) >= 2 and (' x' .. tostring(ent:GetAttribute('Amount'))) or '')
		or (Name .. ((ent:GetAttribute('Amount') or 1) >= 2 and (' x' .. tostring(ent:GetAttribute('Amount'))) or ''))
		nametag.TextColor3 = Color3.new(1, 1, 1)
		nametag.RichText = true
		nametag.Parent = Folder
		Reference[ent] = nametag	
	end
	local function Updated(ent)
		if Reference[ent] then
			Reference[ent].TextSize = 14 * Scale.Value
			Reference[ent].BackgroundTransparency = Transparency.Value
		end
	end
	local function Removing(ent)
		if Reference[ent] then
			Reference[ent]:Destroy()
			Reference[ent] = nil
		end
	end
	
	ItemESP = vape.Categories.Render:CreateModule({
		Name = 'Item ESP',
		Tooltip = 'Renders tags dropped items',
		Function = function(call)
			if call then
				ItemESP:Clean(collectionService:GetInstanceAddedSignal('ItemDrop'):Connect(Added))
				ItemESP:Clean(collectionService:GetInstanceRemovedSignal('ItemDrop'):Connect(Removing))
				ItemESP:Clean(runService.RenderStepped:Connect(function()
					for ent, nametag in Reference do
						local headPos, headVis = gameCamera:WorldToViewportPoint(ent.Position + Vector3.new(0, 1, 0))
						nametag.Visible = headVis
						if not headVis then
							continue
						end
			
						if Distance.Enabled then
							local mag = entitylib.isAlive and math.floor((entitylib.character.RootPart.Position - ent.Position).Magnitude) or 0
							if Sizes[ent] ~= mag then
								nametag.Text = string.format(Strings[ent], mag, ent:GetAttribute('Amount') >= 2 and ' x'..tostring(ent:GetAttribute('Amount')) or '')
								local size = getfontsize(removeTags(nametag.Text), nametag.TextSize, nametag.FontFace, Vector2.new(100000, 100000))
								nametag.Size = UDim2.fromOffset(size.X + 8, size.Y + 7)
								Sizes[ent] = mag
							end
						end
						nametag.Position = UDim2.fromOffset(headPos.X, headPos.Y)
					end
				end))

				for _, v in collectionService:GetTagged('ItemDrop') do
					Added(v)
				end
			else
				for i in Reference do
					Removing(i)
				end
			end
		end
	})
	Distance = ItemESP:CreateToggle({
		Name = 'Distance',
		Tooltip = 'Shows the distance of the item'
	})
	ItemESP:CreateToggle({
		Name = 'Group items',
		Tooltip = 'Group items into easier to read tags'
	})
	Transparency = ItemESP:CreateSlider({
		Name = 'Transparency',
		Function = function()
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end,
		Default = 0.5,
		Min = 0,
		Max = 1,
		Decimal = 100
	})
	Scale = ItemESP:CreateSlider({
		Name = 'Scale',
		Default = 1,
		Min = 0.1,
		Max = 1.5,
		Decimal = 10,
		Function = function()
			if ItemESP.Enabled then
				for ent in Reference do
					Updated(ent)
				end
			end
		end
	})
	WhitelistOnly = ItemESP:CreateToggle({
		Name = 'Whitelist Only',
		Tooltip = 'Only renders whitelisted items',
		Function = function(call)
			if Whitelist.Object then
				Whitelist.Object.Visible = call
				
				if ItemESP.Enabled then
					ItemESP:Toggle()
					ItemESP:Toggle()
				end
			end
		end
	})
	Whitelist = ItemESP:CreateTextList({
		Name = 'Allowed items',
		Visible = false,
		Darker = true,
		Function = function()
			if ItemESP.Enabled then
				ItemESP:Toggle()
				ItemESP:Toggle()
			end
		end
	})
end)

run(function()
	local SkinChanger
	local Players = playersService
	local RunService = runService
	local LocalPlayer = Players.LocalPlayer
	local RS = game.ReplicatedStorage

	local CURRENT_ITEM_SKIN = "Victorious Lyla"
	local CURRENT_SKIN_TYPE = "Nightmare"

	local ok1, ItemType = pcall(function()
		return require(RS.TS.item["item-type"]).ItemType
	end)
	if not ok1 then ItemType = {} end

	local ok2, ItemSkinType = pcall(function()
		return require(RS.TS.games.bedwars["item-skin"]["item-skin-types"]).ItemSkinType
	end)
	if not ok2 then ItemSkinType = {} end

	local KitSkinCtrl
	pcall(function()
		local KC = require(RS.rbxts_include.node_modules["@easy-games"].knit.src).KnitClient
		KitSkinCtrl = KC.Controllers.KitSkinController
	end)

	local BOW_ROT = CFrame.Angles(0, math.rad(-90), 0)
	local CROSSBOW_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(-360), 0)
	local LUNAR_CROSSBOW_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, -190, math.rad(-180))
	local VICTORIOUS_ARCHER_BOW_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, -52, math.rad(90))
	local VICTORIOUS_ARCHER_CROSSBOW_ROT = CFrame.new(0.00, 0.00, 0.00) * CFrame.Angles(math.rad(0), math.rad(80), math.rad(0.00))
	local VICTORIOUS_ARCHER_HEADHUNTER_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(180), 0)
	local HEADHUNTER_ROT = CFrame.new(0.4, 0, 0) * CFrame.Angles(0, math.rad(360), 0)
	local AXE_ROT = CFrame.new(0, 0, -0.4) * CFrame.Angles(0, math.rad(90), 0)
	local PICKAXE_ROT = CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.rad(110), 0)
	local LASSO_ROT = CFrame.Angles(0, math.rad(90), 0)
	local STAFF_ROT = CFrame.Angles(0, math.rad(90), 0)
	local PIXEL_SWORD_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(-180), 0)
	local SWORD_ROT = CFrame.new(0, -1.7, 0) * CFrame.Angles(0, math.rad(-180), 0)
	local HEARTBEAM_SWORD_ROT = CFrame.new(0, -1.2, 0) * CFrame.Angles(0, math.rad(0), 0)
	local LIFE_BOW_ROT = CFrame.Angles(0, math.rad(-20), 0)
	local DAO_ROT = CFrame.new(0, -1.7, 0) * CFrame.Angles(0, math.rad(-180), 0)
	local VIC_ROT = CFrame.new(0, -1.9, 0) * CFrame.Angles(0, math.rad(360), 0)
	local HEXED_DAO_ROT = CFrame.new(0.00, 0.00, 0.00) * CFrame.Angles(math.rad(180.00), math.rad(-4.00), math.rad(0.00))
	local SNOW_DAO_ROT = CFrame.new(-0.2, -0.9, 0) * CFrame.Angles(0, math.rad(-180), 0)
	local HARPOON_ROT = CFrame.new(0, -1.4, -0.15) * CFrame.Angles(0, math.rad(180), 0)
	local TRIDENT_ROT = CFrame.new(0, 0.5, 0.05) * CFrame.Angles(0, math.rad(180), 0)
	local LYLA_BOW_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(30, -30, 183.56)
	local LYLA_CROSSBOW_ROT = CFrame.Angles(math.rad(0), math.rad(180), math.rad(0))
	local LYLA_HEADHUNTER_ROT = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(0), 0)
	local LYLA_FROST_CROSSBOW_ROT = CFrame.new(0.00, 0.00, 0.00) * CFrame.Angles(math.rad(180.00), math.rad(178.00), math.rad(0.00))

	local CANNON_HAND_SCALE = 0.34
	local CANNON_PLACED_OFFSET = CFrame.new(0, -1.0, 0)
	local CANNON_TOOL_NAME = "cannon"

	local CANNON_SKIN_NAMES = {
		["Victorious Cannon"] = {
			Gold = "cannon_gold_victorious",
			Platinum = "cannon_platinum_victorious",
			Diamond = "cannon_diamond_victorious",
			Emerald = "cannon_emerald_victorious",
			Nightmare = "cannon_nightmare_victorious",
		},
		["Ghost Cannon"] = { Default = "cannon_ghost" },
		["Deep Sea Cannon"] = { Default = "cannon_deepsea" },
	}

	local CANNON_SOUND_NAMES = {
		Gold = "CANNON_FIRE_VICTORIOUS_NIGHTMARE",
		Platinum = "CANNON_FIRE_VICTORIOUS_NIGHTMARE",
		Diamond = "CANNON_FIRE_VICTORIOUS_DIAMOND",
		Emerald = "CANNON_FIRE_VICTORIOUS_EMERALD",
		Nightmare = "CANNON_FIRE_VICTORIOUS_NIGHTMARE",
	}

	local SKIN_OFFSETS = {
		["nightmare_victorious_flower_bow"] = LYLA_BOW_ROT,
		["emerald_victorious_flower_bow"] = LYLA_BOW_ROT,
		["diamond_victorious_flower_bow"] = LYLA_BOW_ROT,
		["platinum_victorious_flower_bow"] = LYLA_BOW_ROT,
		["gold_victorious_flower_bow"] = LYLA_BOW_ROT,
		["nightmare_victorious_flower_crossbow"] = LYLA_CROSSBOW_ROT,
		["emerald_victorious_flower_crossbow"] = LYLA_CROSSBOW_ROT,
		["diamond_victorious_flower_crossbow"] = LYLA_CROSSBOW_ROT,
		["platinum_victorious_flower_crossbow"] = LYLA_CROSSBOW_ROT,
		["gold_victorious_flower_crossbow"] = LYLA_CROSSBOW_ROT,
		["nightmare_victorious_flower_headhunter"] = LYLA_HEADHUNTER_ROT,
		["emerald_victorious_flower_headhunter"] = LYLA_HEADHUNTER_ROT,
		["diamond_victorious_flower_headhunter"] = LYLA_HEADHUNTER_ROT,
		["platinum_victorious_flower_headhunter"] = LYLA_HEADHUNTER_ROT,
		["gold_victorious_flower_headhunter"] = LYLA_HEADHUNTER_ROT,
		["tactical_headhunter_victorious_nightmare"] = VICTORIOUS_ARCHER_HEADHUNTER_ROT,
		["tactical_headhunter_victorious_emerald"] = VICTORIOUS_ARCHER_HEADHUNTER_ROT,
		["tactical_headhunter_victorious_diamond"] = VICTORIOUS_ARCHER_HEADHUNTER_ROT,
		["tactical_headhunter_victorious_platinum"] = VICTORIOUS_ARCHER_HEADHUNTER_ROT,
		["tactical_headhunter_victorious_gold"] = VICTORIOUS_ARCHER_HEADHUNTER_ROT,
		["flower_bow_frost_queen"] = BOW_ROT,
		["tactical_crossbow_lunar_dragon"] = LUNAR_CROSSBOW_ROT,
		["life_bow_mummy"] = LIFE_BOW_ROT,
		["flower_headhunter_frost_queen"] = HEADHUNTER_ROT,
		["flower_crossbow_frost_queen"] = LYLA_FROST_CROSSBOW_ROT,
		["wood_sword_darkvalentine"] = SWORD_ROT,
		["stone_sword_darkvalentine"] = SWORD_ROT,
		["iron_sword_darkvalentine"] = SWORD_ROT,
		["diamond_sword_darkvalentine"] = SWORD_ROT,
		["emerald_sword_darkvalentine"] = SWORD_ROT,
		["wood_sword_heartbeam"] = HEARTBEAM_SWORD_ROT,
		["stone_sword_heartbeam"] = HEARTBEAM_SWORD_ROT,
		["iron_sword_heartbeam"] = HEARTBEAM_SWORD_ROT,
		["diamond_sword_heartbeam"] = HEARTBEAM_SWORD_ROT,
		["emerald_sword_heartbeam"] = HEARTBEAM_SWORD_ROT,
		["wood_bow_victorious_nightmare"] = VICTORIOUS_ARCHER_BOW_ROT,
		["wood_bow_victorious_emerald"] = VICTORIOUS_ARCHER_BOW_ROT,
		["wood_bow_victorious_diamond"] = VICTORIOUS_ARCHER_BOW_ROT,
		["wood_bow_victorious_platinum"] = VICTORIOUS_ARCHER_BOW_ROT,
		["wood_bow_victorious_gold"] = VICTORIOUS_ARCHER_BOW_ROT,
		["tactical_crossbow_victorious_nightmare"] = VICTORIOUS_ARCHER_CROSSBOW_ROT,
		["tactical_crossbow_victorious_emerald"] = VICTORIOUS_ARCHER_CROSSBOW_ROT,
		["tactical_crossbow_victorious_diamond"] = VICTORIOUS_ARCHER_CROSSBOW_ROT,
		["tactical_crossbow_victorious_platinum"] = VICTORIOUS_ARCHER_CROSSBOW_ROT,
		["tactical_crossbow_victorious_gold"] = VICTORIOUS_ARCHER_CROSSBOW_ROT,
		["life_crossbow_mummy"] = CROSSBOW_ROT,
		["life_headhunter_mummy"] = HEADHUNTER_ROT,
		["victorious_gold_triton"] = TRIDENT_ROT,
		["victorious_platinum_triton"] = TRIDENT_ROT,
		["victorious_diamond_triton"] = TRIDENT_ROT,
		["victorious_emerald_triton"] = TRIDENT_ROT,
		["victorious_nightmare_triton"] = TRIDENT_ROT,
		["demon_triton"] = HARPOON_ROT,
		["lasso_mummy"] = LASSO_ROT,
		["lasso_wrangler_reindeer_lassy"] = LASSO_ROT,
		["lasso_lifeguard"] = LASSO_ROT,
		["wood_axe_darkvalentine"] = AXE_ROT,
		["stone_axe_darkvalentine"] = AXE_ROT,
		["iron_axe_darkvalentine"] = AXE_ROT,
		["diamond_axe_darkvalentine"] = AXE_ROT,
		["wood_axe_valentine"] = AXE_ROT,
		["stone_axe_valentine"] = AXE_ROT,
		["iron_axe_valentine"] = AXE_ROT,
		["diamond_axe_valentine"] = AXE_ROT,
		["wood_pickaxe_darkvalentine"] = PICKAXE_ROT,
		["stone_pickaxe_darkvalentine"] = PICKAXE_ROT,
		["iron_pickaxe_darkvalentine"] = PICKAXE_ROT,
		["diamond_pickaxe_darkvalentine"] = PICKAXE_ROT,
		["wood_pickaxe_valentine"] = PICKAXE_ROT,
		["stone_pickaxe_valentine"] = PICKAXE_ROT,
		["iron_pickaxe_valentine"] = PICKAXE_ROT,
		["diamond_pickaxe_valentine"] = PICKAXE_ROT,
		["gold_victorious_wizard_staff"] = STAFF_ROT,
		["gold_victorious_wizard_staff_2"] = STAFF_ROT,
		["gold_victorious_wizard_staff_3"] = STAFF_ROT,
		["platinum_victorious_wizard_staff"] = STAFF_ROT,
		["platinum_victorious_wizard_staff_2"] = STAFF_ROT,
		["platinum_victorious_wizard_staff_3"] = STAFF_ROT,
		["diamond_victorious_wizard_staff"] = STAFF_ROT,
		["diamond_victorious_wizard_staff_2"] = STAFF_ROT,
		["diamond_victorious_wizard_staff_3"] = STAFF_ROT,
		["emerald_victorious_wizard_staff"] = STAFF_ROT,
		["emerald_victorious_wizard_staff_2"] = STAFF_ROT,
		["emerald_victorious_wizard_staff_3"] = STAFF_ROT,
		["nightmare_victorious_wizard_staff"] = STAFF_ROT,
		["nightmare_victorious_wizard_staff_2"] = STAFF_ROT,
		["nightmare_victorious_wizard_staff_3"] = STAFF_ROT,
		["wood_dao_victorious"] = VIC_ROT,
		["stone_dao_victorious"] = VIC_ROT,
		["iron_dao_victorious"] = VIC_ROT,
		["diamond_dao_victorious"] = VIC_ROT,
		["emerald_dao_victorious"] = VIC_ROT,
		["wood_dao_cursed"] = HEXED_DAO_ROT,
		["stone_dao_cursed"] = HEXED_DAO_ROT,
		["iron_dao_cursed"] = HEXED_DAO_ROT,
		["diamond_dao_cursed"] = HEXED_DAO_ROT,
		["emerald_dao_cursed"] = HEXED_DAO_ROT,
		["wood_dao_tiger"] = DAO_ROT,
		["stone_dao_tiger"] = DAO_ROT,
		["iron_dao_tiger"] = DAO_ROT,
		["diamond_dao_tiger"] = DAO_ROT,
		["emerald_dao_tiger"] = DAO_ROT,
		["wood_dao_snow_rabbit"] = SNOW_DAO_ROT,
		["stone_dao_snow_rabbit"] = SNOW_DAO_ROT,
		["iron_dao_snow_rabbit"] = SNOW_DAO_ROT,
		["diamond_dao_snow_rabbit"] = SNOW_DAO_ROT,
		["emerald_dao_snow_rabbit"] = SNOW_DAO_ROT,
		["wood_sword_pixel"] = PIXEL_SWORD_ROT,
		["stone_sword_pixel"] = PIXEL_SWORD_ROT,
		["iron_sword_pixel"] = PIXEL_SWORD_ROT,
		["diamond_sword_pixel"] = PIXEL_SWORD_ROT,
		["emerald_sword_pixel"] = PIXEL_SWORD_ROT,
		["wood_sword_short_pixel"] = PIXEL_SWORD_ROT,
		["stone_sword_short_pixel"] = PIXEL_SWORD_ROT,
		["iron_sword_short_pixel"] = PIXEL_SWORD_ROT,
		["diamond_sword_short_pixel"] = PIXEL_SWORD_ROT,
		["emerald_sword_short_pixel"] = PIXEL_SWORD_ROT,
	}

	local KIT_SKIN_MAP = {
		["Victorious Lyla"] = { Gold = "gold_victorious_lyla", Platinum = "platinum_victorious_lyla", Diamond = "diamond_victorious_lyla", Emerald = "emerald_victorious_lyla", Nightmare = "nightmare_victorious_lyla" },
		["Frost Queen Lyla"] = { Default = "flower_bee_frost_queen" },
		["Victorious Archer"] = { Gold = "archer_victorious_gold", Platinum = "archer_victorious_platinum", Diamond = "archer_victorious_diamond", Emerald = "archer_victorious_emerald", Nightmare = "archer_victorious_nightmare" },
		["Lunar Dragon Archer"] = { Default = "archer_lunar_dragon" },
		["Victorious Yuzi"] = { Default = "yuzi_victorious" },
		["Hexed Yuzi"] = { Default = "dasher_cursed" },
		["Tiger Yuzi"] = { Default = "dasher_tiger" },
		["Snow Rabbit Yuzi"] = { Default = "dasher_snow_rabbit" },
		["Victorious Zeno"] = { Gold = "gold_victorious_wizard", Platinum = "platinum_victorious_wizard", Diamond = "diamond_victorious_wizard", Emerald = "emerald_victorious_wizard", Nightmare = "nightmare_victorious_wizard" },
		["Victorious Triton"] = { Gold = "victorious_gold_triton", Platinum = "victorious_platinum_triton", Diamond = "victorious_diamond_triton", Emerald = "victorious_emerald_triton", Nightmare = "victorious_nightmare_triton" },
		["Demon Triton"] = { Default = "demon_triton" },
		["Mummy Life Bow"] = { Default = "mummy_nazar" },
		["Mummy Lasso"] = { Default = "cowgirl_mummy" },
		["Victorious Cannon"] = { Gold = "gold_victorious_davey", Platinum = "platinum_victorious_davey", Diamond = "diamond_victorious_davey", Emerald = "emerald_victorious_davey", Nightmare = "nightmare_victorious_davey" },
		["Ghost Cannon"] = { Default = "davey_ghost" },
		["Deep Sea Cannon"] = { Default = "davey_deepsea" },
	}

	local STORE_SKIN_MAP = {
		["Balloon Swords"] = function() return { { ItemType.WOOD_SWORD, ItemSkinType.BALLOON_WOOD_SWORD }, { ItemType.STONE_SWORD, ItemSkinType.BALLOON_STONE_SWORD }, { ItemType.IRON_SWORD, ItemSkinType.BALLOON_IRON_SWORD }, { ItemType.DIAMOND_SWORD, ItemSkinType.BALLOON_DIAMOND_SWORD }, { ItemType.EMERALD_SWORD, ItemSkinType.BALLOON_EMERALD_SWORD } } end,
		["Banana Swords"] = function() return { { ItemType.WOOD_SWORD, ItemSkinType.BANANA_WOOD_SWORD }, { ItemType.STONE_SWORD, ItemSkinType.BANANA_STONE_SWORD }, { ItemType.IRON_SWORD, ItemSkinType.BANANA_IRON_SWORD }, { ItemType.DIAMOND_SWORD, ItemSkinType.BANANA_DIAMOND_SWORD }, { ItemType.EMERALD_SWORD, ItemSkinType.BANANA_EMERALD_SWORD } } end,
		["Valentine Swords"] = function() return { { ItemType.WOOD_SWORD, ItemSkinType.VALENTINE_WOOD_SWORD }, { ItemType.STONE_SWORD, ItemSkinType.VALENTINE_STONE_SWORD }, { ItemType.IRON_SWORD, ItemSkinType.VALENTINE_IRON_SWORD }, { ItemType.DIAMOND_SWORD, ItemSkinType.VALENTINE_DIAMOND_SWORD }, { ItemType.EMERALD_SWORD, ItemSkinType.VALENTINE_EMERALD_SWORD } } end,
		["Darkheart Swords"] = function() return { { ItemType.WOOD_SWORD, ItemSkinType.DARKVALENTINE_WOOD_SWORD }, { ItemType.STONE_SWORD, ItemSkinType.DARKVALENTINE_STONE_SWORD }, { ItemType.IRON_SWORD, ItemSkinType.DARKVALENTINE_IRON_SWORD }, { ItemType.DIAMOND_SWORD, ItemSkinType.DARKVALENTINE_DIAMOND_SWORD }, { ItemType.EMERALD_SWORD, ItemSkinType.DARKVALENTINE_EMERALD_SWORD } } end,
		["Heartbeam Swords"] = function() return { { ItemType.WOOD_SWORD, ItemSkinType.HEARTBEAM_WOOD_SWORD }, { ItemType.STONE_SWORD, ItemSkinType.HEARTBEAM_STONE_SWORD }, { ItemType.IRON_SWORD, ItemSkinType.HEARTBEAM_IRON_SWORD }, { ItemType.DIAMOND_SWORD, ItemSkinType.HEARTBEAM_DIAMOND_SWORD }, { ItemType.EMERALD_SWORD, ItemSkinType.HEARTBEAM_EMERALD_SWORD } } end,
		["Valentine Pickaxes"] = function() return { { ItemType.WOOD_PICKAXE, ItemSkinType.VALENTINE_WOOD_PICKAXE }, { ItemType.STONE_PICKAXE, ItemSkinType.VALENTINE_STONE_PICKAXE }, { ItemType.IRON_PICKAXE, ItemSkinType.VALENTINE_IRON_PICKAXE }, { ItemType.DIAMOND_PICKAXE, ItemSkinType.VALENTINE_DIAMOND_PICKAXE } } end,
		["Darkheart Pickaxes"] = function() return { { ItemType.WOOD_PICKAXE, ItemSkinType.DARKVALENTINE_WOOD_PICKAXE }, { ItemType.STONE_PICKAXE, ItemSkinType.DARKVALENTINE_STONE_PICKAXE }, { ItemType.IRON_PICKAXE, ItemSkinType.DARKVALENTINE_IRON_PICKAXE }, { ItemType.DIAMOND_PICKAXE, ItemSkinType.DARKVALENTINE_DIAMOND_PICKAXE } } end,
		["Valentine Axes"] = function() return { { ItemType.WOOD_AXE, ItemSkinType.VALENTINE_WOOD_AXE }, { ItemType.STONE_AXE, ItemSkinType.VALENTINE_STONE_AXE }, { ItemType.IRON_AXE, ItemSkinType.VALENTINE_IRON_AXE }, { ItemType.DIAMOND_AXE, ItemSkinType.VALENTINE_DIAMOND_AXE } } end,
		["Darkheart Axes"] = function() return { { ItemType.WOOD_AXE, ItemSkinType.DARKVALENTINE_WOOD_AXE }, { ItemType.STONE_AXE, ItemSkinType.DARKVALENTINE_STONE_AXE }, { ItemType.IRON_AXE, ItemSkinType.DARKVALENTINE_IRON_AXE }, { ItemType.DIAMOND_AXE, ItemSkinType.DARKVALENTINE_DIAMOND_AXE } } end,
		["Mummy Life Bow"] = function() return { { ItemType.LIFE_BOW, ItemSkinType.LIFE_BOW_MUMMY }, { ItemType.LIFE_CROSSBOW, ItemSkinType.LIFE_CROSSBOW_MUMMY }, { ItemType.LIFE_HEADHUNTER, ItemSkinType.LIFE_HEADHUNTER_MUMMY } } end,
		["Mummy Lasso"] = function() return { { ItemType.LASSO, ItemSkinType.LASSO_MUMMY } } end,
	}

	local function yuziDaoMap(suffix)
		return {
			wood_dao = "wood_dao_" .. suffix,
			stone_dao = "stone_dao_" .. suffix,
			iron_dao = "iron_dao_" .. suffix,
			diamond_dao = "diamond_dao_" .. suffix,
			emerald_dao = "emerald_dao_" .. suffix,
		}
	end

	local SKIN_DATA = {
		["Victorious Lyla"] = function(t)
			local lt = t:lower()
			return {
				flower_bow = lt .. "_victorious_flower_bow",
				flower_crossbow = lt .. "_victorious_flower_crossbow",
				flower_headhunter = lt .. "_victorious_flower_headhunter",
			}
		end,
		["Frost Queen Lyla"] = function()
			return {
				flower_bow = "flower_bow_frost_queen",
				flower_crossbow = "flower_crossbow_frost_queen",
				flower_headhunter = "flower_headhunter_frost_queen",
			}
		end,
		["Victorious Archer"] = function(t)
			local lt = t:lower()
			return {
				wood_bow = "wood_bow_victorious_" .. lt,
				tactical_crossbow = "tactical_crossbow_victorious_" .. lt,
				tactical_headhunter = "tactical_headhunter_victorious_" .. lt,
			}
		end,
		["Lunar Dragon Archer"] = function()
			return {
				wood_bow = "wood_bow_lunar_dragon",
				tactical_crossbow = "tactical_crossbow_lunar_dragon",
				tactical_headhunter = "tactical_headhunter_lunar_dragon",
			}
		end,
		["Victorious Triton"] = function(t)
			return { harpoon = "victorious_" .. t:lower() .. "_triton" }
		end,
		["Demon Triton"] = function() return { harpoon = "demon_triton" } end,
		["Victorious Yuzi"] = function() return yuziDaoMap("victorious") end,
		["Hexed Yuzi"] = function() return yuziDaoMap("cursed") end,
		["Tiger Yuzi"] = function() return yuziDaoMap("tiger") end,
		["Snow Rabbit Yuzi"] = function() return yuziDaoMap("snow_rabbit") end,
		["Victorious Zeno"] = function(t)
			local lt = t:lower()
			return {
				wizard_staff = lt .. "_victorious_wizard_staff",
				wizard_staff_2 = lt .. "_victorious_wizard_staff_2",
				wizard_staff_3 = lt .. "_victorious_wizard_staff_3",
			}
		end,
		["Balloon Swords"] = function() return { wood_sword = "balloon_wood_sword", stone_sword = "balloon_stone_sword", iron_sword = "balloon_iron_sword", diamond_sword = "balloon_diamond_sword", emerald_sword = "balloon_emerald_sword" } end,
		["Banana Swords"] = function() return { wood_sword = "banana_wood_sword", stone_sword = "banana_stone_sword", iron_sword = "banana_iron_sword", diamond_sword = "banana_diamond_sword", emerald_sword = "banana_emerald_sword" } end,
		["Valentine Swords"] = function() return { wood_sword = "wood_sword_valentine", stone_sword = "stone_sword_valentine", iron_sword = "iron_sword_valentine", diamond_sword = "diamond_sword_valentine", emerald_sword = "emerald_sword_valentine" } end,
		["Darkheart Swords"] = function() return { wood_sword = "wood_sword_darkvalentine", stone_sword = "stone_sword_darkvalentine", iron_sword = "iron_sword_darkvalentine", diamond_sword = "diamond_sword_darkvalentine", emerald_sword = "emerald_sword_darkvalentine" } end,
		["Heartbeam Swords"] = function() return { wood_sword = "wood_sword_heartbeam", stone_sword = "stone_sword_heartbeam", iron_sword = "iron_sword_heartbeam", diamond_sword = "diamond_sword_heartbeam", emerald_sword = "emerald_sword_heartbeam" } end,
		["Valentine Pickaxes"] = function() return { wood_pickaxe = "wood_pickaxe_valentine", stone_pickaxe = "stone_pickaxe_valentine", iron_pickaxe = "iron_pickaxe_valentine", diamond_pickaxe = "diamond_pickaxe_valentine" } end,
		["Darkheart Pickaxes"] = function() return { wood_pickaxe = "wood_pickaxe_darkvalentine", stone_pickaxe = "stone_pickaxe_darkvalentine", iron_pickaxe = "iron_pickaxe_darkvalentine", diamond_pickaxe = "diamond_pickaxe_darkvalentine" } end,
		["Valentine Axes"] = function() return { wood_axe = "wood_axe_valentine", stone_axe = "stone_axe_valentine", iron_axe = "iron_axe_valentine", diamond_axe = "diamond_axe_valentine" } end,
		["Darkheart Axes"] = function() return { wood_axe = "wood_axe_darkvalentine", stone_axe = "stone_axe_darkvalentine", iron_axe = "iron_axe_darkvalentine", diamond_axe = "diamond_axe_darkvalentine" } end,
		["Mummy Lasso"] = function() return { lasso = "lasso_mummy" } end,
		["Mummy Life Bow"] = function() return { life_bow = "life_bow_mummy", life_crossbow = "life_crossbow_mummy", life_headhunter = "life_headhunter_mummy" } end,
		["Pixel Swords"] = function() return { wood_sword = "wood_sword_pixel", stone_sword = "stone_sword_pixel", iron_sword = "iron_sword_pixel", diamond_sword = "diamond_sword_pixel", emerald_sword = "emerald_sword_pixel" } end,
		["Pixel Swords Short"] = function() return { wood_sword = "wood_sword_short_pixel", stone_sword = "stone_sword_short_pixel", iron_sword = "iron_sword_short_pixel", diamond_sword = "diamond_sword_short_pixel", emerald_sword = "emerald_sword_short_pixel" } end,
	}

	local TIERED_SKINS = {
		["Victorious Lyla"] = true,
		["Victorious Archer"] = true,
		["Victorious Zeno"] = true,
		["Victorious Triton"] = true,
		["Victorious Cannon"] = true,
	}

	local function normalizeName(s)
		return s:lower():gsub("[_%s%-]", "")
	end

	local function isCannonSkin()
		return CANNON_SKIN_NAMES[CURRENT_ITEM_SKIN] ~= nil
	end

	local function getCurrentCannonSkinName()
		local tbl = CANNON_SKIN_NAMES[CURRENT_ITEM_SKIN]
		if not tbl then return nil end
		return tbl[CURRENT_SKIN_TYPE] or tbl.Default
	end

	local function getCannonSkinSource(skinName)
		local assets = RS:FindFirstChild("Assets")
		if not assets then return nil end
		local blocks = assets:FindFirstChild("Blocks")
		if not blocks then return nil end
		return blocks:FindFirstChild(skinName)
	end

	local function getCurrentMappings()
		local fn = SKIN_DATA[CURRENT_ITEM_SKIN]
		if not fn then return {} end
		return fn(CURRENT_SKIN_TYPE) or {}
	end

	local function getKitSkinValue()
		local m = KIT_SKIN_MAP[CURRENT_ITEM_SKIN]
		if not m then return nil end
		return m[CURRENT_SKIN_TYPE] or m.Default
	end

	local function getStoreSkins()
		local fn = STORE_SKIN_MAP[CURRENT_ITEM_SKIN]
		if not fn then return {} end
		return fn() or {}
	end

	local tagged = setmetatable({}, { __mode = "k" })
	local connections = {}
	local invisConns = setmetatable({}, { __mode = "k" })
	local oldGetKitSkin = nil
	local savedStoreSkins = {}

	local cannonTagged = setmetatable({}, { __mode = "k" })
	local cannonConnections = {}
	local cannonRenderConns = {}
	local oldFireCannon, oldLaunchSelf
	local soundsHooked = false

	local function firstBasePart(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") then return d end
		end
	end

	local function makeInvisible(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
				d.Transparency = 1
			elseif d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			end
		end
	end

	local function restoreVisibility(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
				d.Transparency = 0
			elseif d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 0
			end
		end
	end

	local function setNoCollide(model)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.Massless = true
				d.Anchored = false
			end
		end
	end

	local function weldAllTo(anchor, container)
		for _, d in ipairs(container:GetDescendants()) do
			if d:IsA("BasePart") and d ~= anchor then
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = anchor
				wc.Part1 = d
				wc.Parent = anchor
			end
		end
	end

	local function startInvisibilityEnforcer(tool)
		if invisConns[tool] then
			pcall(function() invisConns[tool]:Disconnect() end)
			invisConns[tool] = nil
		end
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if not tool or not tool.Parent then
				conn:Disconnect()
				invisConns[tool] = nil
				return
			end
			local reskin = tool:FindFirstChild("LOCAL_ITEM_RESKIN")
			for _, d in ipairs(tool:GetDescendants()) do
				if reskin and d:IsDescendantOf(reskin) then continue end
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
					d.Transparency = 1
				elseif d:IsA("Decal") or d:IsA("Texture") then
					d.Transparency = 1
				end
			end
		end)
		invisConns[tool] = conn
		table.insert(connections, conn)
	end

	local function attachReskin(tool, skinName)
		if not tool or tagged[tool] then return end
		tagged[tool] = true

		local origHandle = tool:FindFirstChild("Handle")
		if not (origHandle and origHandle:IsA("BasePart")) then
			origHandle = firstBasePart(tool)
		end
		if not origHandle then tagged[tool] = nil; return end

		local itemsFolder = RS:FindFirstChild("Items")
		if not itemsFolder then tagged[tool] = nil; return end
		local source = itemsFolder:FindFirstChild(skinName)
		if not source then tagged[tool] = nil; return end
		makeInvisible(tool)

		local clone = source:Clone()
		clone.Name = "LOCAL_ITEM_RESKIN"
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
				pcall(d.Destroy, d)
			end
		end

		setNoCollide(clone)
		clone.Parent = tool

		local cloneAnchor = clone:FindFirstChild("Handle")
		if not (cloneAnchor and cloneAnchor:IsA("BasePart")) then
			if clone:IsA("Model") then
				if not clone.PrimaryPart then
					local p = firstBasePart(clone)
					if p then pcall(function() clone.PrimaryPart = p end) end
				end
				cloneAnchor = clone.PrimaryPart
			end
			cloneAnchor = cloneAnchor or firstBasePart(clone)
		end

		if not cloneAnchor then
			clone:Destroy(); restoreVisibility(tool); tagged[tool] = nil; return
		end

		pcall(function() cloneAnchor.CFrame = origHandle.CFrame end)
		weldAllTo(cloneAnchor, clone)

		local w = Instance.new("Weld")
		w.Part0 = origHandle
		w.Part1 = cloneAnchor
		w.C0 = SKIN_OFFSETS[skinName] or CFrame.identity
		w.C1 = CFrame.identity
		w.Parent = cloneAnchor
		startInvisibilityEnforcer(tool)
	end

	local function weldAllToPrimary(model)
		local primary = model.PrimaryPart
		if not primary then return end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= primary then
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = primary
				wc.Part1 = d
				wc.Parent = primary
			end
		end
	end

	local function attachCannonReskin(targetRoot, posOffset, heldScale)
		if not targetRoot or cannonTagged[targetRoot] then return end
		cannonTagged[targetRoot] = true

		local targetPart = targetRoot:FindFirstChild("Handle")
		if not (targetPart and targetPart:IsA("BasePart")) then
			targetPart = firstBasePart(targetRoot)
		end
		if not targetPart then cannonTagged[targetRoot] = nil; return end

		local skinName = getCurrentCannonSkinName()
		if not skinName then cannonTagged[targetRoot] = nil; return end
		local source = getCannonSkinSource(skinName)
		if not source then cannonTagged[targetRoot] = nil; return end

		makeInvisible(targetRoot)

		local clone = source:Clone()
		clone.Name = "LOCAL_CANNON_RESKIN"
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
				pcall(d.Destroy, d)
			end
		end

		if not clone:IsA("Model") then
			setNoCollide(clone)
			clone.Parent = targetRoot
			return
		end

		if not clone.PrimaryPart then
			local p = firstBasePart(clone)
			if p then pcall(function() clone.PrimaryPart = p end) end
		end
		if not clone.PrimaryPart then
			clone:Destroy(); cannonTagged[targetRoot] = nil; return
		end

		if heldScale and heldScale ~= 1 then
			pcall(function() clone:ScaleTo(heldScale) end)
		end

		setNoCollide(clone)
		clone.Parent = targetRoot

		local offset = posOffset or CFrame.identity
		pcall(function() clone:PivotTo(targetPart.CFrame * offset) end)

		weldAllToPrimary(clone)

		local wc = Instance.new("WeldConstraint")
		wc.Part0 = targetPart
		wc.Part1 = clone.PrimaryPart
		wc.Parent = clone.PrimaryPart
	end

	local function hookCannonThirdPerson(character)
		local function onChildAdded(child)
			if not (child:IsA("Tool") and child.Name == CANNON_TOOL_NAME) then return end
			task.wait()

			local handle = child:FindFirstChild("Handle") or firstBasePart(child)
			if not handle then return end

			local existing = child:FindFirstChild("LOCAL_CANNON_RESKIN")
			if existing then existing:Destroy(); cannonTagged[child] = nil end

			attachCannonReskin(child, CFrame.identity, CANNON_HAND_SCALE)

			local start = time()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not child.Parent then conn:Disconnect(); return end
				makeInvisible(child)
				if time() - start > 3 then conn:Disconnect() end
			end)
			table.insert(cannonRenderConns, conn)
		end

		for _, c in ipairs(character:GetChildren()) do onChildAdded(c) end
		local conn = character.ChildAdded:Connect(onChildAdded)
		table.insert(cannonConnections, conn)
	end

	local function hookCannonViewmodel()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local function hookVM(vm)
			for _, child in ipairs(vm:GetChildren()) do
				if child.Name == CANNON_TOOL_NAME then
					attachCannonReskin(child, CFrame.identity, CANNON_HAND_SCALE)
				end
			end
			local conn = vm.ChildAdded:Connect(function(child)
				if child.Name == CANNON_TOOL_NAME then
					task.wait()
					attachCannonReskin(child, CFrame.identity, CANNON_HAND_SCALE)
				end
			end)
			table.insert(cannonConnections, conn)
		end
		local vm = cam:FindFirstChild("Viewmodel")
		if vm then hookVM(vm) end
		local conn = cam.ChildAdded:Connect(function(child)
			if child.Name == "Viewmodel" then task.wait(); hookVM(child) end
		end)
		table.insert(cannonConnections, conn)
	end

	local function hookCannonContainer(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child.Name == CANNON_TOOL_NAME then
				attachCannonReskin(child, CFrame.identity, CANNON_HAND_SCALE)
			end
		end
		local conn = container.ChildAdded:Connect(function(child)
			if child.Name == CANNON_TOOL_NAME then
				task.wait()
				attachCannonReskin(child, CFrame.identity, CANNON_HAND_SCALE)
			end
		end)
		table.insert(cannonConnections, conn)
	end

	local function hookCannonBlocksFolder(blocksFolder)
		for _, child in ipairs(blocksFolder:GetChildren()) do
			if child.Name == CANNON_TOOL_NAME then
				attachCannonReskin(child, CANNON_PLACED_OFFSET, 1)
			end
		end
		local conn = blocksFolder.ChildAdded:Connect(function(child)
			if child.Name == CANNON_TOOL_NAME then
				task.wait()
				attachCannonReskin(child, CANNON_PLACED_OFFSET, 1)
			end
		end)
		table.insert(cannonConnections, conn)
	end

	local function hookAllWorldCannons()
		local map = workspace:FindFirstChild("Map")
		if not map then return end
		local worlds = map:FindFirstChild("Worlds")
		if not worlds then return end
		for _, world in ipairs(worlds:GetChildren()) do
			local blocks = world:FindFirstChild("Blocks")
			if blocks then hookCannonBlocksFolder(blocks) end
		end
		local conn = worlds.ChildAdded:Connect(function(world)
			task.wait()
			local blocks = world:FindFirstChild("Blocks")
			if blocks then hookCannonBlocksFolder(blocks) end
		end)
		table.insert(cannonConnections, conn)
	end

	local function hookCannonSounds()
		if soundsHooked then return end
		if not (bedwars and bedwars.CannonHandController) then return end
		soundsHooked = true
		oldFireCannon = bedwars.CannonHandController.fireCannon
		oldLaunchSelf = bedwars.CannonHandController.launchSelf

		local function replaceSound()
			for _, v in ipairs(workspace.SoundPool:GetChildren()) do
				if v:IsA("Sound") and v.SoundId == "rbxassetid://7121064180" then v:Destroy() end
			end
			local key = CANNON_SOUND_NAMES[CURRENT_SKIN_TYPE] or CANNON_SOUND_NAMES.Nightmare
			if bedwars.SoundManager and bedwars.SoundList and bedwars.SoundList[key] then
				bedwars.SoundManager:playSound(bedwars.SoundList[key])
			end
		end

		bedwars.CannonHandController.fireCannon = function(...) replaceSound(); return oldFireCannon(...) end
		bedwars.CannonHandController.launchSelf = function(...) replaceSound(); return oldLaunchSelf(...) end
	end

	local function unhookCannonSounds()
		if soundsHooked and bedwars and bedwars.CannonHandController then
			if oldFireCannon then bedwars.CannonHandController.fireCannon = oldFireCannon end
			if oldLaunchSelf then bedwars.CannonHandController.launchSelf = oldLaunchSelf end
		end
		oldFireCannon = nil; oldLaunchSelf = nil; soundsHooked = false
	end

	local function cleanupCannons()
		for _, c in pairs(cannonConnections) do pcall(function() c:Disconnect() end) end
		for _, c in pairs(cannonRenderConns) do pcall(function() c:Disconnect() end) end
		table.clear(cannonConnections)
		table.clear(cannonRenderConns)

		for root in pairs(cannonTagged) do
			if root and root.Parent then
				local r = root:FindFirstChild("LOCAL_CANNON_RESKIN")
				if r then r:Destroy() end
				restoreVisibility(root)
			end
		end
		table.clear(cannonTagged)

		local map = workspace:FindFirstChild("Map")
		if map then
			local worlds = map:FindFirstChild("Worlds")
			if worlds then
				for _, world in ipairs(worlds:GetChildren()) do
					local blocks = world:FindFirstChild("Blocks")
					if blocks then
						for _, child in ipairs(blocks:GetChildren()) do
							if child.Name == CANNON_TOOL_NAME then
								local r = child:FindFirstChild("LOCAL_CANNON_RESKIN")
								if r then r:Destroy() end
								restoreVisibility(child)
							end
						end
					end
				end
			end
		end

		unhookCannonSounds()
	end

	local function applyKitSkinHook()
		if not KitSkinCtrl then return end
		local val = getKitSkinValue()
		if not val then return end
		if not oldGetKitSkin then oldGetKitSkin = KitSkinCtrl.getKitSkin end
		KitSkinCtrl.getKitSkin = function(self, char)
			if char == LocalPlayer.Character then return val end
			return oldGetKitSkin(self, char)
		end
	end

	local function removeKitSkinHook()
		if KitSkinCtrl and oldGetKitSkin then
			KitSkinCtrl.getKitSkin = oldGetKitSkin
			oldGetKitSkin = nil
		end
	end

	local function applyStoreSkins()
		if not (bedwars and bedwars.Store) then return end
		local skins = getStoreSkins()
		savedStoreSkins = {}
		local state = bedwars.Store:getState()
		for _, pair in ipairs(skins) do
			if pair[1] and pair[2] then
				local prev = state.Locker and state.Locker.selectedItemSkins and state.Locker.selectedItemSkins[pair[1]]
				table.insert(savedStoreSkins, { pair[1], prev })
				pcall(function() bedwars.Store:dispatch({ type = "LockerSetItemSkin", itemType = pair[1], itemSkin = pair[2] }) end)
			end
		end
	end

	local function clearStoreSkins()
		if not (bedwars and bedwars.Store) then return end
		for _, saved in ipairs(savedStoreSkins) do
			pcall(function() bedwars.Store:dispatch({ type = "LockerSetItemSkin", itemType = saved[1], itemSkin = saved[2] }) end)
		end
		savedStoreSkins = {}
	end

	local function tryApply(child)
		if isCannonSkin() then return end
		local mappings = getCurrentMappings()

		local skinName = mappings[child.Name:lower()]

		if not skinName then
			local childNorm = normalizeName(child.Name)
			for k, v in pairs(mappings) do
				if normalizeName(k) == childNorm then skinName = v; break end
			end
		end

		if not skinName then return end
		task.wait()
		if child.Parent then attachReskin(child, skinName) end
	end

	local function hookViewmodel()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local function hookVM(vm)
			for _, child in ipairs(vm:GetChildren()) do tryApply(child) end
			table.insert(connections, vm.ChildAdded:Connect(tryApply))
		end
		local vm = cam:FindFirstChild("Viewmodel")
		if vm then hookVM(vm) end
		table.insert(connections, cam.ChildAdded:Connect(function(child)
			if child.Name == "Viewmodel" then task.wait(); hookVM(child) end
		end))
	end

	local function hookContainer(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do tryApply(child) end
		table.insert(connections, container.ChildAdded:Connect(tryApply))
	end

	local function cleanupDeadTagged()
		for root in pairs(tagged) do
			if not root or not root.Parent then
				tagged[root] = nil
			end
		end
		for tool in pairs(invisConns) do
			if not tool or not tool.Parent then
				pcall(function() invisConns[tool]:Disconnect() end)
				invisConns[tool] = nil
			end
		end
	end

	local function onCharacterAdded(character)
		task.wait(0.2)
		cleanupDeadTagged()
		applyKitSkinHook()
		if isCannonSkin() then
			hookCannonContainer(LocalPlayer.Backpack)
			hookCannonContainer(character)
			hookCannonThirdPerson(character)
		else
			hookContainer(LocalPlayer.Backpack)
			hookContainer(character)
		end
	end

	local function cleanup()
		for tool, conn in pairs(invisConns) do
			pcall(function() conn:Disconnect() end)
		end
		table.clear(invisConns)

		for _, c in pairs(connections) do pcall(function() c:Disconnect() end) end
		table.clear(connections)
		for root in pairs(tagged) do
			if root and root.Parent then
				local r = root:FindFirstChild("LOCAL_ITEM_RESKIN")
				if r then r:Destroy() end
				restoreVisibility(root)
			end
		end
		table.clear(tagged)
		removeKitSkinHook()
		clearStoreSkins()
		cleanupCannons()
	end

	local skinNames = {}
	for name in pairs(SKIN_DATA) do table.insert(skinNames, name) end
	for name in pairs(CANNON_SKIN_NAMES) do table.insert(skinNames, name) end
	table.sort(skinNames)

	local SkinTypeDropdown

	SkinChanger = vape.Categories.Render:CreateModule({
		Name = "SkinChanger",
		Function = function(enabled)
			if enabled then
				if isCannonSkin() then
					hookCannonViewmodel()
					hookAllWorldCannons()
					hookCannonSounds()
					applyKitSkinHook()
					if LocalPlayer.Character then
						hookCannonContainer(LocalPlayer.Backpack)
						hookCannonContainer(LocalPlayer.Character)
						hookCannonThirdPerson(LocalPlayer.Character)
					end
				else
					hookViewmodel()
					applyKitSkinHook()
					applyStoreSkins()
					if LocalPlayer.Character then onCharacterAdded(LocalPlayer.Character) end
				end
				table.insert(connections, LocalPlayer.CharacterAdded:Connect(onCharacterAdded))
			else
				cleanup()
			end
		end,
		Tooltip = "Client-sided item skin changer",
	})

	SkinChanger:CreateDropdown({
		Name = "Item Skin",
		List = skinNames,
		Default = CURRENT_ITEM_SKIN,
		Function = function(val)
			CURRENT_ITEM_SKIN = val
			if SkinTypeDropdown and SkinTypeDropdown.Object then
				SkinTypeDropdown.Object.Visible = TIERED_SKINS[val] == true
			end
			if SkinChanger.Enabled then SkinChanger:Toggle(); SkinChanger:Toggle() end
		end,
	})

	SkinTypeDropdown = SkinChanger:CreateDropdown({
		Name = "Skin Type",
		List = { "Gold", "Platinum", "Diamond", "Emerald", "Nightmare", "Default" },
		Default = CURRENT_SKIN_TYPE,
		Function = function(val)
			CURRENT_SKIN_TYPE = val
			if SkinChanger.Enabled then SkinChanger:Toggle(); SkinChanger:Toggle() end
		end,
	})

	task.defer(function()
		if SkinTypeDropdown and SkinTypeDropdown.Object then
			SkinTypeDropdown.Object.Visible = TIERED_SKINS[CURRENT_ITEM_SKIN] == true
		end
		if SkinTypeDropdown and SkinTypeDropdown.Set then
			SkinTypeDropdown:Set(CURRENT_SKIN_TYPE)
		end
	end)
end)

run(function()
	local ScriptRunner
	local ScriptCode

	ScriptRunner = vape.Categories.Blatant:CreateModule({
		Name = "ScriptRunner",
		Function = function(callback)
						if callback then
				local chunk, err = loadstring(ScriptCode.Value or '')
				if not chunk then
					notif('ScriptRunner', tostring(err), 8, 'alert')
					return
				end
				task.spawn(function()
					local ok, e = pcall(chunk)
					if not ok then notif('ScriptRunner', tostring(e), 8, 'alert') end
				end)
			else

			end	
		end,
		ToolTip = "whatever"	
	})

	ScriptCode = ScriptRunner:CreateTextBox({
		Name = "Script"
	})
end)

run(function()
	local SilentAura
	local Targets
	local Speed
	local Range
	local Angle
	local Mode
	local Area
	local LegitAura
	local Mouse
	local NoSwing
	local Limit
	local SilentAim
	local SwingTime
	local Perfect
	local Show
	local Targetcolor
	local Attackcolor
	-- 追加: KillauraTargetを優先するかどうかのトグル
	local UseKillauraTarget 
	-- 追加: NoHit オプション
	local NoHit

	local function getAttackData()
		if not entitylib.isAlive then
			return false
		end
		if Mouse.Enabled then
			if not inputService:IsMouseButtonPressed(0) and (tick() - bedwars.SwordController.lastSwing) > 0.3 then
				return false
			end
		end
		if LegitAura.Enabled and (tick() - bedwars.SwordController.lastSwing) > 0.3 then
			return false
		end
		if (lplr.Character:GetAttribute('StunnedUntilTime') or 0) - workspace:GetServerTimeNow() > 0 then
			return false
		end
		if bedwars.AppController:isLayerOpen(bedwars.UILayers.MAIN) then
			return false
		end
		local sword = Limit.Enabled and store.hand or store.tools.sword
		if not sword or not sword.tool then
			return false
		end
		local meta = itemMeta(sword.tool.Name)
		if Limit.Enabled then
			if store.hand.toolType ~= 'sword' or bedwars.DaoController.chargingMaid then
				return false
			end
		end

		-- 変更点: UseKillauraTargetが有効で、Killauraのターゲットが存在すればそれを優先して返す
		if UseKillauraTarget and UseKillauraTarget.Enabled and store.KillauraTarget then
			local kTarget = store.KillauraTarget
			-- ターゲットが有効か確認
			if kTarget and kTarget.RootPart and kTarget.Humanoid and kTarget.Humanoid.Health > 0 then
				return sword, meta, kTarget
			end
		end

		return sword, meta
	end

	local cache = {}
	local function getAim(ent)
		if Area.Value == 'Closest' then
			if not cache[ent.Character] then
				cache[ent.Character] = ent.Character:GetChildren()
			end
			local localPosition, magnitude, part = inputService.GetMouseLocation(inputService), 9e9, nil
			for _, v in cache[ent.Character] do
				if v and v.Parent and v:IsA('BasePart') then
					local position, vis = gameCamera.WorldToViewportPoint(gameCamera, v.Position)
					if vis then
						local mag = (localPosition - Vector2.new(position.x, position.y)).Magnitude
						if mag < magnitude then
							magnitude = mag
							part = v
						end
					end
				end
			end
			if part then
				return part.Position
			end
		end
		return ent.RootPart.Position
	end

	local function ease(t)
		return t < 0.5 and 4 * t * t * t or 1 - math.pow(-2 * t + 2, 3) / 2
	end

	local function findAim(localcframe, ent, fps, started)
		local prog, rng = ease(math.min((tick() - started) / (1 / (Speed.Value * 0.5)), 1)), Random.new()
		local speed = Speed.Value * prog
		return localcframe:Lerp(CFrame.lookAt(localcframe.p, getAim(ent) + Vector3.new((rng:NextNumber() - 0.5) * 15 * fps, (rng:NextNumber() - 0.5) * 15 * fps, (rng:NextNumber() - 0.5) * 15 * fps)), speed * fps), speed
	end

	local box = Instance.new('BoxHandleAdornment')
	box.Adornee = nil
	box.AlwaysOnTop = true
	box.Size = Vector3.new(3, 5, 3)
	box.CFrame = CFrame.new(0, -0.5, 0)
	box.ZIndex = 0
	box.Parent = vape.gui

	SilentAura = vape.Categories.Combat:CreateModule({
		Name = 'Silent Aura',
		Function = function(callback)
			if callback then
				local lastent, lastfound = nil, 0
				local foundat = tick()
				local lastattacked = tick()
				
				SilentAura:Clean(runService.PostSimulation:Connect(function(dt)
					if entitylib.isAlive and tick() - lastfound < 0.5 then
						targetinfo.Targets[lastent] = tick() + 0.5
						entitylib.character.Humanoid.AutoRotate = not SilentAim.Enabled
						local cframe, speed = findAim(gameCamera.CFrame, lastent, dt, foundat)
						if SilentAim.Enabled then
							entitylib.character.RootPart.CFrame = entitylib.character.RootPart.CFrame:Lerp(CFrame.lookAt(entitylib.character.RootPart.Position, Vector3.new(lastent.RootPart.Position.X, entitylib.character.RootPart.Position.Y, lastent.RootPart.Position.Z)), (speed + 2) * dt)
						else
							gameCamera.CFrame = cframe
						end
					elseif entitylib.isAlive then
						entitylib.character.Humanoid.AutoRotate = true
					end
				end))

				local frames = 9e9
				repeat
					task.wait()
					-- getAttackDataは now returns sword, meta, optional_priority_target
					local sword, meta, priorityTarget = getAttackData()
					
					if sword then
						local localPosition = entitylib.character.RootPart.Position
						
						-- 優先ターゲットがある場合はそれを使用、なければ通常通り索敵
						local ent = priorityTarget or entitylib.EntityPosition({
							Origin = localPosition,
							Range = bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE + Range.Value,
							Wallcheck = Targets.Walls.Enabled or nil,
							Part = 'RootPart',
							Players = Targets.Players.Enabled,
							NPCs = Targets.NPCs.Enabled,
							Limit = 1,
							Sort = sortmethods[Mode.Value or 'Distance'],
						})

						local Slider = tick() - lastattacked < 0.1 and Attackcolor or Targetcolor
						box.Adornee = Show.Enabled and ent and ent.RootPart or nil
						box.Transparency = 1 - Slider.Opacity
						box.Color3 = Color3.fromHSV(Slider.Hue, Slider.Sat, Slider.Value)

						if ent then
							if not store.hand or store.hand.tool ~= sword.tool then
								local hotbar = getHotbar(sword.tool)
								if hotbar then
									hotbarSwitch(hotbar)
								else
									continue
								end
							end
							if frames > 50 then
								frames = 0
							end
							frames += 1
							local localfacing = (inputService.KeyboardEnabled and gameCamera or entitylib.character.RootPart).CFrame.LookVector * Vector3.new(1, 0, 1)
							local delta, flat = (ent.RootPart.Position - localPosition), ((ent.RootPart.Position - localPosition) * Vector3.new(1, 0, 1))
							local facingdot = flat.Magnitude > 0 and localfacing.Magnitude > 0 and (localfacing / localfacing.Magnitude):Dot(flat / flat.Magnitude) or 0
							if facingdot < math.cos(math.rad(Angle.Value) / 2) then
								continue
							end
							if not LegitAura.Enabled and (tick() - bedwars.SwordController.lastSwing) >= (Perfect.Enabled and (meta.sword.attackSpeed or 0.11) or math.max(SwingTime.Value, 0.11)) then
								bedwars.SwordController:playSwordEffect(meta, false)
								bedwars.SwordController.lastSwing = tick()
							end
							if lastent ~= ent or facingdot < -0.5 then
								foundat = tick()
							end
							lastent, lastfound = ent, tick()
							if delta.Magnitude > bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE then
								continue
							end
							
							-- NoHit が有効でない場合のみ攻撃パケットを送信
							if not NoHit.Enabled then
								lastattacked = tick()
								local dir = CFrame.lookAt(localPosition, ent.RootPart.Position).LookVector
													local reach = (meta.sword and meta.sword.attackRange)
						or (bedwars.CombatConstant and bedwars.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE) or 14.4
					local pos = localPosition + dir * math.max(delta.Magnitude - (reach - 0.001), 0)
								bedwars.SwordController.lastAttack = workspace:GetServerTimeNow()
								bedwars.Client:Get(remotes.AttackEntity):SendToServer({
									weapon = sword.tool,
									chargedAttack = {chargeRatio = 0},
									entityInstance = ent.Character,
									validate = {
										raycast = {
											cameraPosition = {value = pos},
											cursorDirection = {value = dir},
										},
										targetPosition = {
											value = ent.RootPart.Position,
										},
										selfPosition = {value = pos},
									},
								})
							end
						else
							lastfound = 0
							frames = 0
						end
					else
						box.Adornee = nil
						lastfound = 0
						frames = 0
					end
				until not SilentAura.Enabled
			else
				if entitylib.isAlive then
					entitylib.character.Humanoid.AutoRotate = true
				end
				box.Adornee = nil
			end
		end,
		Tooltip = 'Automatically aims and attacks nearby target',
	})

	Targets = SilentAura:CreateTargets({
		Players = true,
		NPCs = true,
	})
	Speed = SilentAura:CreateSlider({
		Name = 'Aim speed',
		Min = 1,
		Max = 10,
		Default = 6,
		Decimal = 5,
		Tooltip = 'How fast the Aura is going to aim',
	})
	SwingTime = SilentAura:CreateSlider({
		Name = 'Swing time',
		Darker = true,
		Visible = false,
		Min = 0,
		Max = 0.5,
		Default = 0.42,
		Decimal = 100,
	})
	Range = SilentAura:CreateSlider({
		Name = 'Extra swing distance',
		Tooltip = 'Where you will start swinging, not attacking',
		Min = 0,
		Max = 6,
		Suffix = function(val)
			return val <= 1 and 'stud' or 'studs'
		end,
		Decimal = 5,
		Default = 3,
	})
	Angle = SilentAura:CreateSlider({
		Name = 'Max angle',
		Min = 1,
		Max = 360,
		Default = 180,
	})
	local methods = {'Damage', 'Distance'}
	for i in sortmethods do
		if not table.find(methods, i) then
			table.insert(methods, i)
		end
	end
	Mode = SilentAura:CreateDropdown({
		Name = 'Target mode',
		List = methods,
		Tooltip = 'How Aura should prioritize targets',
		Default = 'Health',
	})
	Area = SilentAura:CreateDropdown({
		Name = 'Target area',
		Tooltip = 'Where the Aura will aim towards',
		List = {'Center', 'Closest'},
		Default = 'Center',
		Visible = false,
	})
	Perfect = SilentAura:CreateToggle({
		Name = 'Perfect Swing',
		Tooltip = 'Follows tool\'s swing time',
		Function = function(callback)
			SwingTime.Object.Visible = not callback
		end,
		Default = true,
	})
	Mouse = SilentAura:CreateToggle({Name = 'Require mouse down'})
	LegitAura = SilentAura:CreateToggle({Name = 'Swing only'})
	SilentAim = SilentAura:CreateToggle({
		Name = 'Silent Aim',
		Tooltip = 'Uses catvape\'s aiming technology to silently aim while looking legit',
		Default = true,
		Function = function(callback)
			Area.Object.Visible = not callback
		end,
	})
	Show = SilentAura:CreateToggle({
		Name = 'Show target',
		Default = true,
		Function = function(callback)
			pcall(function()
				Targetcolor.Object.Visible = callback
				Attackcolor.Object.Visible = callback
			end)
		end,
	})
	Targetcolor = SilentAura:CreateColorSlider({
		Name = 'Target color',
		Darker = true,
		DefaultOpacity = 0.5,
		DefaultHue = 1,
	})
	Attackcolor = SilentAura:CreateColorSlider({
		Name = 'Attack color',
		Darker = true,
		DefaultOpacity = 0.5,
	})
	Limit = SilentAura:CreateToggle({Name = 'Limit to items'})
	
	-- 追加: Killauraのターゲットを優先するトグル
	UseKillauraTarget = SilentAura:CreateToggle({
		Name = 'Use Killaura Target',
		Tooltip = 'Prioritizes the target currently selected by Killaura module',
		Default = false
	})
	
	-- 追加: NoHit トグル
	NoHit = SilentAura:CreateToggle({
		Name = 'No Hit',
		Tooltip = 'Disables sending attack packets to server (aim only)',
		Default = false
	})
end)

run(function()
    local InfinityJump
    local Height

    InfinityJump = vape.Categories.Blatant:CreateModule({
        Name = 'Infinity Jump',
        Tooltip = '',
        Function = function(callback)
            if callback then
                InfinityJump:Clean(runService.RenderStepped:Connect(function()
                    if not entitylib.isAlive then return end
                    
                    local root = entitylib.character.RootPart
                    
                    if inputService:IsKeyDown(Enum.KeyCode.Space) then
                        root.Velocity = Vector3.new(root.Velocity.X, Height.Value, root.Velocity.Z)
                    end
                end))
            end
        end,
    })

    Height = InfinityJump:CreateSlider({
        Name = 'Jump Height',
        Min = 30,
        Max = 150,
        Default = 70,
        Suffix = ' studs',
    })
end)

run(function()
    local old

    resolveCategory("Kits", "Kit", "Utility"):CreateModule({
    	Name = 'Infinite Krystal',
    	Tooltip = 'Gives you max momentum forever',
    	Function = function(call)
    		if call then
    			old = bedwars.GlacialSkaterController.updateMomentum
    			bedwars.GlacialSkaterController.updateMomentum = function(self, ...)
    				self.momentum = 9e9
    				self.lastMomentumReport = 9e9
    				return old(self, ...)
    			end
    		else
    			bedwars.GlacialSkaterController.updateMomentum = old
    		end
    	end
    })
end)

run(function()
local NoFall
local AlwaysNofall

NoFall = vape.Categories.Blatant:CreateModule({
	Name = 'Render NoFall',
	Function = function(callback)
		if callback then
			NoFall:Clean(runService.Heartbeat:Connect(function(dt)
				if entitylib.isAlive and bedwars.Knit and bedwars.Knit.Controllers and bedwars.Knit.Controllers.MatchController and bedwars.Knit.Controllers.MatchController:getMatchState() == 1 then
					local root = entitylib.character.RootPart
					local v = root.Velocity

					-- AlwaysNofall: 常にLanded状態にする
					if AlwaysNofall.Enabled then
						entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
					end

					if root.Velocity.Y < -35 and not (vape.Modules.Fly and vape.Modules.Fly.Enabled) then
						root.Velocity = Vector3.new(0, 2.5, 0)
						entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Landed)
						runService.PreRender:Wait()
						root.Velocity = v
					end
				end
			end))

			NoFall:Clean(entitylib.Events.LocalAdded:Connect(function(char)
				local animator = char.Humanoid:WaitForChild('Animator', 1)
				if animator and NoFall.Enabled and not (vape.Modules.Fly and vape.Modules.Fly.Enabled) then
					task.wait(.5)
					NoFall:Toggle()
					NoFall:Toggle()
				end
			end))
		end
	end,
	Tooltip = 'Take no fall damage.'
})

-- 追加: AlwaysNofall オプション
AlwaysNofall = NoFall:CreateToggle({
	Name = 'Always NoFall',
	Default = false,
	Tooltip = 'Constantly sets Humanoid state to Landed every frame.'
})
end)

run(function()
    local ShopQuickBuy 
    local HoldDelay
    local CPS
    
    local holding = false
    local clickThread
    
    local function getShopId()
        if not entitylib.isAlive then return nil end
        local localPosition = entitylib.character.RootPart.Position
        local id
        for _, v in store.shop do
            if v.Shop and (v.RootPart.Position - localPosition).Magnitude <= 20 then
                id = v.Id
            end
        end
        return id
    end
    
    local function getHoveredItem()
        local mousepos = (inputService:GetMouseLocation() - guiService:GetGuiInset())
        for _, v in lplr.PlayerGui:GetGuiObjectsAtPosition(mousepos.X, mousepos.Y) do
            local obj = v
            while obj and obj ~= lplr.PlayerGui do
                local itemType = obj.Name:match('^(.+)_ShopItemCard$')
                if itemType then
                    return itemType
                end
                obj = obj.Parent
            end
        end
    end
    
    local function canBuy(item)
        if item.ignoredByKit and table.find(item.ignoredByKit, store.equippedKit or '') then return false end
        if item.lockedByForge or item.disabled then return false end
        if item.require and item.require.teamUpgrade then
            if (bedwars.Store:getState().Bedwars.teamUpgrades[item.require.teamUpgrade.upgradeId] or -1) < item.require.teamUpgrade.lowestTierIndex then
                return false
            end
        end
        local currency = getItem(item.currency)
        return (currency and currency.amount or 0) >= item.price
    end
    
    local function purchase(itemType, shopId)
        if bedwars.BedwarsShopController.alreadyPurchasedMap[itemType] ~= nil then return end
    
        local item = bedwars.Shop.getShopItem(itemType, lplr, {shopId = shopId})
        if not item or not canBuy(item) then return end
    
        bedwars.Client:Get('BedwarsPurchaseItem'):CallServerAsync({
            shopItem = item,
            shopId = shopId
        }):andThen(function(suc)
            if not suc then return end
            bedwars.SoundManager:playSound(bedwars.SoundList.BEDWARS_PURCHASE_ITEM)
            bedwars.Store:dispatch({
                type = 'BedwarsAddItemPurchased',
                itemType = itemType
            })
            if item.tiered then
                bedwars.BedwarsShopController.alreadyPurchasedMap[itemType] = true
            end
        end)
    end
    
    local function startClicking(itemType)
        if clickThread then
            task.cancel(clickThread)
        end
        clickThread = task.spawn(function()
            repeat
                local shopId = bedwars.AppController:isAppOpen('BedwarsItemShopApp') and store.shopLoaded and getShopId()
                if shopId then
                    purchase(itemType, shopId)
                end
                task.wait(1 / CPS.Value)
            until not holding
            clickThread = nil
        end)
    end
    
    ShopQuickBuy = vape.Categories.Combat:CreateModule({
        Name = 'Shop Clicker',
        Function = function(callback)
            if callback then
                ShopQuickBuy:Clean(inputService.InputBegan:Connect(function(input)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
                    if not bedwars.AppController:isAppOpen('BedwarsItemShopApp') then return end
    
                    local itemType = getHoveredItem()
                    if not itemType then return end
    
                    holding = true
                    task.delay(HoldDelay.Value, function()
                        if holding and getHoveredItem() == itemType then
                            startClicking(itemType)
                        end
                    end)
                end))
    
                ShopQuickBuy:Clean(inputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        holding = false
                    end
                end))
            else
                holding = false
                if clickThread then
                    task.cancel(clickThread)
                    clickThread = nil
                end
            end
        end,
        Tooltip = 'Hold on a shop item to rapidly buy it.'
    })
    HoldDelay = ShopQuickBuy:CreateSlider({
        Name = 'Hold Delay',
        Min = 0,
        Max = 1,
        Default = 0.15,
        Decimal = 20,
        Suffix = 'seconds'
    })
    CPS = ShopQuickBuy:CreateSlider({
        Name = 'CPS',
        Min = 1,
        Max = 20,
        Default = 20,
        Darker = true
    })
end)

run(function()
	local DisableMatchDraft
	DisableMatchDraft = vape.Categories.Render:CreateModule({
		Name = 'Disable Match Draft',
		Function = function(callback)
			-- pcallを使用して、PlayerGuiやMatchDraftAppが見つからない場合のエラーを防ぐ
			pcall(function()
				local playerGui = lplr:FindFirstChild('PlayerGui')
				if playerGui then
					local draftApp = playerGui:FindFirstChild('MatchDraftApp')
					if draftApp and draftApp:IsA('ScreenGui') then
						-- callbackがtrueなら非表示(false)、falseなら表示(true)に設定
						draftApp.Enabled = not callback
					end
				end
			end)
		end,
		Tooltip = 'Hides the Match Draft UI (Kit selection screen)'
	})
end)

run(function()
	local KnockBackBoost
	local BoostSpeed
	local Duration
	local TargetCheck
	local isBoosting = false
	local boostEndTime = 0
	local old

	KnockBackBoost = resolveCategory("Rage", "Blatant", "Combat"):CreateModule({
		Name = 'KnockBackBoost',
		Function = function(callback)
			frictionTable.KnockBackBoost = callback or nil
			updateVelocity()
			if callback then
								local release
				release = pushKnockback(function(nextKnock, root, mass, dir, knockback, ...)
					if root and lplr.Character and root:IsDescendantOf(lplr.Character) then
						-- Only when targeting が有効なら35スタッド以内にプレイヤーがいるかチェック
						local check = (not TargetCheck.Enabled) or entitylib.EntityPosition({
							Range = 35,
							Part = 'RootPart',
							Players = true
						})
												if check then
							isBoosting = true
							boostEndTime = tick() + Duration.Value
							store.knockbackBoostSpeed = math.max(BoostSpeed.Value - 20, 0)
							store.knockbackBoostUntil = boostEndTime
						end
					end
					return nextKnock(root, mass, dir, knockback, ...)
				end)
				KnockBackBoost:Clean(function()
					if release then release() end
					store.knockbackBoostUntil = 0
				end)

				KnockBackBoost:Clean(runService.PreSimulation:Connect(function(dt)
					if not isBoosting then return end
					if not entitylib.isAlive or tick() >= boostEndTime then
						isBoosting = false
						return
					end
					if not (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then return end
					local root = entitylib.character.RootPart
					local velo = getSpeed()
					local moveDirection = entitylib.character.Humanoid.MoveDirection
					if moveDirection.Magnitude > 0 then
						local destination = moveDirection * math.max(BoostSpeed.Value - velo, 0) * dt
						root.CFrame += destination
						root.AssemblyLinearVelocity = (moveDirection * math.max(BoostSpeed.Value, velo)) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
					end
				end))
						else
				isBoosting = false
				store.knockbackBoostUntil = 0
			end
		end,
		Tooltip = 'Boosts your movement speed when you take knockback.'
	})

	BoostSpeed = KnockBackBoost:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 50,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})

	Duration = KnockBackBoost:CreateSlider({
		Name = 'Duration',
		Min = 0.1,
		Max = 2,
		Default = 1,
		Decimal = 100,
		Suffix = 'seconds'
	})

	TargetCheck = KnockBackBoost:CreateToggle({
		Name = 'Only when targeting',
		Tooltip = 'Only boosts if a player is within 35 studs'
	})
end)

run(function()
    local vape = shared.vape
    if not vape or not vape.Categories or not vape.Categories.Render then return end

    local entitylib = vape.Libraries and vape.Libraries.entity

    local LagBackDetector
    local Notifications
    local Interval

    local lagging = false
    local initialized = false

    local rawIsNetworkOwner = isnetworkowner
if type(rawIsNetworkOwner) ~= 'function' then
	rawIsNetworkOwner = function() return true end
end

    local function notify(msg, alert)
        if Notifications and not Notifications.Enabled then return end

        if alert then
            vape:CreateNotification('LagBackDetector', msg, 5, 'alert')
        else
            vape:CreateNotification('LagBackDetector', msg, 5)
        end
    end

    LagBackDetector = resolveCategory("AntiCheat", "Utility", "Blatant"):CreateModule({
        Name = 'LagBackDetector',
        Function = function(callback)
            if callback then
                local active = true

                LagBackDetector:Clean(function()
                    active = false
                end)

                task.spawn(function()
                    while active and LagBackDetector.Enabled do
                        if entitylib and entitylib.isAlive and entitylib.character and entitylib.character.RootPart then
                            local ok, clientOwned = pcall(rawIsNetworkOwner, entitylib.character.RootPart)

                            if ok then
                                local isLagback = not clientOwned

                                if not initialized then
                                    initialized = true
                                    lagging = isLagback

                                    if isLagback then
                                        notify('Lagback detected! Network ownership is server-side.', true)
                                    end
                                elseif isLagback and not lagging then
                                    notify('Lagback detected! Network ownership is server-side.', true)
                                    lagging = true
                                elseif not isLagback and lagging then
                                    notify('Lagback resolved! Network ownership returned to client.', false)
                                    lagging = false
                                end
                            end
                        end

                        task.wait(Interval and Interval.Value or 0.1)
                    end
                end)
            else
                lagging = false
                initialized = false
            end
        end,
        Tooltip = 'Notifies when isnetworkowner returns false on your RootPart.',
    })

    Notifications = LagBackDetector:CreateToggle({
        Name = 'Notifications',
        Default = true,
    })

    Interval = LagBackDetector:CreateSlider({
        Name = 'Check interval',
        Min = 0.05,
        Max = 1,
        Default = 0.1,
        Decimal = 100,
        Suffix = 's',
    })
end)

run(function()
    local TPDown
    local Duration
    local AirTimeOption
    local Notify
    
    -- 状態管理用変数
    local isTeleporting = false
    local teleportEndTime = 0
    local originalPosition = nil
    local hasTeleportedThisFall = false -- 1回の落下で1回だけ発動させるフラグ
    
    -- キャラクターロック用の変数
    local oldWalkSpeed = 16
    local oldJumpPower = 50

    TPDown = resolveCategory("AntiCheat", "Utility", "Blatant"):CreateModule({
        Name = 'TPDown',
        Function = function(callback)
            if callback then
                repeat
                    if entitylib.isAlive and (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then
                        local airTime = GetAirTime()
                        local humanoid = entitylib.character.Humanoid
                        local root = entitylib.character.RootPart
                        
                        -- 着地（地上に戻った）したら「1回TP済みフラグ」をリセット
                        if airTime == 0 or (humanoid and humanoid:GetState() == Enum.HumanoidStateType.Landed) then
                            hasTeleportedThisFall = false
                        end
                        
                        -- テレポート（ロック）中の処理
                        if isTeleporting then
                            if tick() < teleportEndTime then
                                -- ロック中: 移動・速度・回転を完全に殺す
                                root.AssemblyLinearVelocity = Vector3.zero
                                root.AssemblyAngularVelocity = Vector3.zero
                                if humanoid then
                                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) -- ジャンプ入力自体を禁止
                                end
                                task.wait(0.05)
                                continue
                            else
                                -- ロック解除: 元の位置に戻す
                                if originalPosition then
                                    root.CFrame = CFrame.lookAlong(originalPosition, root.CFrame.LookVector)
                                    root.AssemblyLinearVelocity = Vector3.zero
                                    root.AssemblyAngularVelocity = Vector3.zero
                                end
                                
                                -- ロック解除（移動・ジャンプの許可）
                                if humanoid then
                                    humanoid.WalkSpeed = oldWalkSpeed
                                    if humanoid.UseJumpPower then
                                        humanoid.JumpPower = oldJumpPower
                                    else
                                        humanoid.JumpHeight = oldJumpPower
                                    end
                                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                                end
                                
                                isTeleporting = false
                                originalPosition = nil
                                -- 連打防止のために少しクールダウンを入れる
                                task.wait(0.5)
                            end
                        end
                        
                        -- 発動条件: テレポ中ではなく、1回の落下で未実行、設定した空中時間を超過
                        local targetAirTime = AirTimeOption and AirTimeOption.Value or 1.5
                        if not isTeleporting and not hasTeleportedThisFall and airTime > targetAirTime then
                            local char = entitylib.character.Character or lplr.Character
                            
                            -- 最新のキャラクターを除外対象に設定
                            local RayParams = RaycastParams.new()
                            RayParams.FilterDescendantsInstances = {char, gameCamera}
                            RayParams.FilterType = Enum.RaycastFilterType.Exclude
                            RayParams.RespectCanCollide = true
                            
                            -- 下方向にRaycast
                            local ray = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), RayParams)
                            
                            if ray then
                                originalPosition = root.Position
                                hasTeleportedThisFall = true -- 1回だけ発動させるフラグをオン
                                
                                -- 地面にピッタリ着地させるための正確な高さ計算
                                local hipHeight = (humanoid and humanoid.HipHeight > 0) and humanoid.HipHeight or 2
                                local exactGroundY = ray.Position.Y + hipHeight + (root.Size.Y / 2) - 0.2
                                
                                -- 地面にテレポート
                                root.CFrame = CFrame.lookAlong(
                                    Vector3.new(root.Position.X, exactGroundY, root.Position.Z), 
                                    root.CFrame.LookVector
                                )
                                root.AssemblyLinearVelocity = Vector3.zero
                                root.AssemblyAngularVelocity = Vector3.zero
                                
                                -- キャラクター完全ロック（移動・ジャンプ・状態禁止）
                                if humanoid then
                                    oldWalkSpeed = humanoid.WalkSpeed
                                    oldJumpPower = humanoid.UseJumpPower and humanoid.JumpPower or humanoid.JumpHeight
                                    
                                    humanoid.WalkSpeed = 0
                                    if humanoid.UseJumpPower then
                                        humanoid.JumpPower = 0
                                    else
                                        humanoid.JumpHeight = 0
                                    end
                                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) -- ジャンプ状態化をブロック
                                    humanoid:ChangeState(Enum.HumanoidStateType.Landed) -- 強制的に着地状態にする
                                end
                                
                                -- 通知（1回だけ送る）
                                if Notify and Notify.Enabled then
                                    vape:CreateNotification('TPDown', 'Teleported & Locked', 2)
                                end
                                
                                isTeleporting = true
                                teleportEndTime = tick() + Duration.Value
                            end
                        end
                    end
                    task.wait(0.05)
                until not TPDown.Enabled
            else
                -- 無効化時のクリーンアップ
                if entitylib.isAlive and entitylib.character.Humanoid then
                    local humanoid = entitylib.character.Humanoid
                    humanoid.WalkSpeed = oldWalkSpeed
                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                end
                isTeleporting = false
                hasTeleportedThisFall = false
                originalPosition = nil
            end
        end,
        Tooltip = 'Teleports and locks you to the ground once per fall.'
    })

    AirTimeOption = TPDown:CreateSlider({
        Name = 'Air Time Trigger',
        Min = 0.1,
        Max = 2.4,
        Default = 1.5,
        Decimal = 10,
        Suffix = 'seconds'
    })

    Duration = TPDown:CreateSlider({
        Name = 'Ground Duration',
        Min = 0.01,
        Max = 0.5,
        Default = 0.15,
        Decimal = 100,
        Suffix = 'seconds'
    })

    Notify = TPDown:CreateToggle({
        Name = 'Notify',
        Default = false,
        Tooltip = 'Show notification when teleported'
    })
end)

run(function()
    local AntiHit
    local Height
    local AirTime
    local GroundTime
    local OnlyTargeting
    local TargetRange

    -- 地面検出用Raycast設定
    local groundRay = RaycastParams.new()
    groundRay.RespectCanCollide = true

    -- カメラ補正が有効か（実際にテレポート中のみtrue）
    local antiHitActive = false
    -- BindToRenderStep用ユニーク名
    local camBindName = 'AntiHitCamFix'

    -------------------------------------------------------
    -- 近くに敵がいるかチェック
    -------------------------------------------------------
    local function isEnemyNearby()
        if not OnlyTargeting.Enabled then
            return true
        end
        local ent = entitylib.EntityPosition({
            Range = TargetRange.Value,
            Part = 'RootPart',
            Players = true,
            NPCs = false,
            Wallcheck = true,
        })
        return ent ~= nil
    end

    -------------------------------------------------------
    -- 頭上にブロックがないか（窒息 = SUFFOCATE 防止）
    -------------------------------------------------------
    local function isHeadClear(pos, root)
        local hip = entitylib.character.HipHeight or 2
        local params = RaycastParams.new()
        params.FilterDescendantsInstances = {lplr.Character, gameCamera}
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.RespectCanCollide = true
        params.CollisionGroup = root.CollisionGroup
        local origin = pos + Vector3.new(0, root.Size.Y / 2, 0)
        local hit = workspace:Raycast(origin, Vector3.new(0, hip * 2 + 1, 0), params)
        return hit == nil
    end

    -------------------------------------------------------
    -- 全身がブロックにめり込んでいないか（上空テレポート用）
    -------------------------------------------------------
    local function isBodyClear(pos, root)
        local hip = entitylib.character.HipHeight or 2
        local size = root.Size + Vector3.new(0.5, hip * 2, 0.5)
        local overlap = OverlapParams.new()
        overlap.FilterDescendantsInstances = {lplr.Character, gameCamera}
        overlap.FilterType = Enum.RaycastFilterType.Exclude
        overlap.RespectCanCollide = true
        return #workspace:GetPartBoundsInBox(CFrame.new(pos), size, overlap) == 0
    end

    -------------------------------------------------------
    -- カメラ補正（向きはそのまま / 位置Yだけ地面に固定）
    -- CameraSubjectは変えないのでマウス視点は壊れない
    -------------------------------------------------------
    local function bindCameraFix()
        runService:BindToRenderStep(
            camBindName,
            Enum.RenderPriority.Camera.Value + 5, -- カメラ更新の“直後”に実行
            function()
                -- 実際にテレポート中以外は補正しない（＝通常カメラのまま）
                if not antiHitActive or not entitylib.isAlive then
                    return
                end

                local root = entitylib.character.RootPart

                -- 地面のYを取得
                groundRay.FilterDescendantsInstances = {lplr.Character, gameCamera}
                groundRay.CollisionGroup = root.CollisionGroup
                local ray = workspace:Raycast(
                    root.Position + Vector3.new(0, 2, 0),
                    Vector3.new(0, -500, 0),
                    groundRay
                )
                if not ray then
                    return -- 奈落（地面なし）なら補正しない
                end

                local groundY = ray.Position.Y + (entitylib.character.HipHeight or 2)
                -- 注視点を“地面レベルの頭の高さ”に固定
                local focus = Vector3.new(root.Position.X, groundY + 1, root.Position.Z)

                -- 現在のカメラの“向き”をそのまま保持
                local cf = gameCamera.CFrame
                local look = cf.LookVector

                -- 現在のズーム距離（1人称時は小さくなるのでガード）
                local dist = (gameCamera.Focus.Position - cf.Position).Magnitude
                if not (dist == dist) or dist < 0.1 then
                    dist = 0.5
                end

                -- 向きは変えず、位置だけ「地面注視点 - 向き*距離」に移動
                local newPos = focus - look * dist
                gameCamera.CFrame = CFrame.fromMatrix(newPos, cf.RightVector, cf.UpVector)
            end
        )
    end

    -------------------------------------------------------
    -- モジュール本体
    -------------------------------------------------------
    AntiHit = resolveCategory("oldModule", "Blatant", "Combat"):CreateModule({
        Name = 'oldAntiHit',
        Function = function(callback)
            if callback then
                antiHitActive = false

                -- カメラ補正を登録（CameraSubjectは一切触らない）
                bindCameraFix()
                AntiHit:Clean(function()
                    pcall(function()
                        runService:UnbindFromRenderStep(camBindName)
                    end)
                    antiHitActive = false
                end)

                -- メインループ
                task.spawn(function()
                    while AntiHit.Enabled do
                        local root = entitylib.character and entitylib.character.RootPart
                        local alive = entitylib.isAlive
                        local owner = root and isnetworkowner(root)

                        -- 生存 / 所有チェック
                        if not alive or not owner then
                            antiHitActive = false
                            task.wait(0.1)
                            continue
                        end

                        -- OnlyTargeting: 敵が近くにいないならスキップ（カメラも通常）
                        if not isEnemyNearby() then
                            antiHitActive = false
                            task.wait(0.1)
                            continue
                        end

                        -- ここからテレポート開始 → カメラ補正ON
                        antiHitActive = true

                        local hip = entitylib.character.HipHeight or 2

                        -- ① 高く飛ぶ（天井＆めり込みチェック付き）
                        local skyY = Height.Value
                        local upParams = RaycastParams.new()
                        upParams.FilterDescendantsInstances = {lplr.Character, gameCamera}
                        upParams.FilterType = Enum.RaycastFilterType.Exclude
                        upParams.RespectCanCollide = true
                        upParams.CollisionGroup = root.CollisionGroup
                        local upRay = workspace:Raycast(
                            root.Position + Vector3.new(0, 2, 0),
                            Vector3.new(0, math.max(skyY - root.Position.Y, 1), 0),
                            upParams
                        )
                        if upRay then
                            skyY = upRay.Position.Y - (hip + 2)
                            if skyY < root.Position.Y + 3 then
                                skyY = root.Position.Y + 3
                            end
                        end
                        local skyPos = Vector3.new(root.Position.X, skyY, root.Position.Z)
                        if isBodyClear(skyPos, root) then
                            root.CFrame = CFrame.new(skyPos)
                            root.AssemblyLinearVelocity = Vector3.new(
                                root.AssemblyLinearVelocity.X, 0,
                                root.AssemblyLinearVelocity.Z
                            )
                        end

                        -- ② 上空で待機
                        task.wait(AirTime.Value)

                        -- ③ 地面に戻る（奈落＆窒息チェック付き）
                        if entitylib.isAlive and AntiHit.Enabled then
                            local ray2 = workspace:Raycast(
                                root.Position + Vector3.new(0, 2, 0),
                                Vector3.new(0, -500, 0),
                                groundRay
                            )
                            if ray2 then
                                local returnY = ray2.Position.Y + hip
                                local returnPos = Vector3.new(
                                    root.Position.X, returnY, root.Position.Z
                                )
                                if isHeadClear(returnPos, root) then
                                    root.CFrame = CFrame.new(returnPos)
                                    root.AssemblyLinearVelocity = Vector3.new(
                                        root.AssemblyLinearVelocity.X, 0,
                                        root.AssemblyLinearVelocity.Z
                                    )
                                end
                            end
                            -- 頭上にブロック/奈落なら戻らず上空に留まる
                        end

                        -- ④ 地面で少し待機 → ①に戻る
                        task.wait(GroundTime.Value)
                    end

                    antiHitActive = false
                end)
            else
                -- 無効化時
                pcall(function()
                    runService:UnbindFromRenderStep(camBindName)
                end)
                antiHitActive = false
            end
        end,
        Tooltip = 'oldModule it might not working'
    })

    -------------------------------------------------------
    -- オプション
    -------------------------------------------------------
    Height = AntiHit:CreateSlider({
        Name = 'Height',
        Min = 50,
        Max = 500,
        Default = 80,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })

    AirTime = AntiHit:CreateSlider({
        Name = 'Air Time',
        Min = 0.1,
        Max = 3,
        Default = 0.7,
        Decimal = 10,
        Suffix = 'seconds'
    })

    GroundTime = AntiHit:CreateSlider({
        Name = 'Ground Time',
        Min = 0,
        Max = 1,
        Default = 0.1,
        Decimal = 100,
        Suffix = 'seconds'
    })

    OnlyTargeting = AntiHit:CreateToggle({
        Name = 'Only Targeting',
        Default = false,
        Tooltip = 'Only activates when an enemy is nearby',
        Function = function(callback)
            if TargetRange and TargetRange.Object then
                TargetRange.Object.Visible = callback
            end
        end
    })

    TargetRange = AntiHit:CreateSlider({
        Name = 'Target Range',
        Min = 5,
        Max = 50,
        Default = 30,
        Darker = true,
        Visible = false,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })
end)

run(function()
    local TweenService = game:GetService("TweenService")
    
    local GodKill
    local Range
    local Height
    local Interval
    local GroundStayTime
    local AllowTween
    local TweenSpeed -- 追加：速度調整用
    
    local isOnGround = false
    local groundTimer = 0
    local lastDropTime = 0
    local currentTween = nil

    GodKill = resolveCategory("oldModule", "Blatant", "Combat"):CreateModule({
        Name = 'oldGodKill',
        Function = function(callback)
            if callback then
                lastDropTime = tick()
                isOnGround = false
                groundTimer = 0
                
                GodKill:Clean(runService.Heartbeat:Connect(function()
                    if not entitylib.isAlive then return end
                    
                    local target = entitylib.EntityPosition({
                        Range = Range.Value,
                        Part = 'RootPart',
                        Players = true,
                        Sort = sortmethods.Distance
                    })

                    if target and target.Humanoid and target.Humanoid.Health > 0 then
                        local root = entitylib.character.RootPart
                        local targetPos = target.RootPart.Position
                        
                        if not isOnGround then
                            -- 【修正】上空のブロック判定と絶対埋まらない安全な高さの計算
                            local desiredHeight = Height.Value
                            local safeY = targetPos.Y + desiredHeight
                            
                            local rayParams = RaycastParams.new()
                            rayParams.FilterDescendantsInstances = {lplr.Character, target.Character}
                            rayParams.FilterType = Enum.RaycastFilterType.Exclude
                            
                            -- 自分の現在の足元から、ターゲット上空の目標地点へ向けてレイを飛ばす
                            -- これにより、移動経路にある天井や障害物をすべて検知する
                            local rayOrigin = root.Position
                            local rayDirection = Vector3.new(targetPos.X - rayOrigin.X, safeY - rayOrigin.Y, targetPos.Z - rayOrigin.Z)
                            local rayResult = workspace:Raycast(rayOrigin, rayDirection, rayParams)
                            
                            if rayResult then
                                -- 天井に当たった場合、ヒットしたY座標から「頭が埋まらない安全マージン」を引く
                                -- キャラクターのHipHeight(約2) + 胴体と頭の分の余裕(約3.5)を考慮
                                local humanoid = entitylib.character.Humanoid
                                local characterHeightOffset = (humanoid.HipHeight or 2) + 3.5
                                
                                -- 当たった位置のすぐ下を限界値にする（絶対にめり込ませない）
                                safeY = rayResult.Position.Y - characterHeightOffset
                                
                                -- 万が一、ターゲットの足元より低くなってしまう場合はターゲットの少し上に固定
                                if safeY < targetPos.Y + 3 then
                                    safeY = targetPos.Y + 3
                                end
                            end

                            local targetCFrame = CFrame.new(targetPos.X, safeY, targetPos.Z)
                            
                            -- AllowTweenがオンの場合
                            if AllowTween.Value then
                                if currentTween then 
                                    currentTween:Cancel() 
                                end
                                
                                -- スライダーの値を秒数に変換 (0 = 0.01秒の超高速 / 10 = 1.0秒の低速)
                                -- 0のときに止まるのを防ぐため、0.01をベースにしています
                                local duration = math.max(0.01, TweenSpeed.Value * 0.1)
                                
                                local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
                                currentTween = TweenService:Create(root, tweenInfo, {CFrame = targetCFrame})
                                currentTween:Play()
                            else
                                -- オフの場合は瞬時にテレポート
                                root.CFrame = targetCFrame
                            end
                            
                            -- 地面に落とすタイミングかチェック
                            if tick() - lastDropTime >= Interval.Value then
                                lastDropTime = tick()
                                
                                -- Raycastで地面の高さを検出
                                local groundRayParams = RaycastParams.new()
                                groundRayParams.FilterDescendantsInstances = {lplr.Character}
                                groundRayParams.CollisionGroup = root.CollisionGroup
                                
                                local rayOriginDrop = targetPos + Vector3.new(0, 2, 0)
                                local rayDirectionDrop = Vector3.new(0, -30, 0)
                                local rayResultDrop = workspace:Raycast(rayOriginDrop, rayDirectionDrop, groundRayParams)
                                
                                local groundY = targetPos.Y + 1
                                if rayResultDrop then
                                    local hipHeight = entitylib.character.Humanoid.HipHeight or 2
                                    groundY = rayResultDrop.Position.Y + hipHeight
                                end
                                
                                -- 下降はラグをなくすため常に瞬時
                                root.CFrame = CFrame.new(targetPos.X, groundY, targetPos.Z)
                                
                                isOnGround = true
                                groundTimer = tick()
                            end
                        else
                            -- 地面滞在時間が経過したら空中に戻る状態へ
                            if tick() - groundTimer >= GroundStayTime.Value then
                                isOnGround = false
                            end
                        end
                    else
                        -- ターゲットがいない、または死亡した場合はリセット
                        isOnGround = false
                        if currentTween then 
                            currentTween:Cancel() 
                        end
                    end
                end))
            else
                -- モジュールがオフになったときにリセット
                isOnGround = false
                if currentTween then 
                    currentTween:Cancel() 
                end
            end
        end,
        Tooltip = 'oldModule might not working'
    })

    Range = GodKill:CreateSlider({
        Name = 'Range',
        Min = 1,
        Max = 30,
        Default = 14.4,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    
    Height = GodKill:CreateSlider({
        Name = 'Height',
        Min = 5,
        Max = 50,
        Default = 18,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    
    Interval = GodKill:CreateSlider({
        Name = 'Drop Interval',
        Min = 0.5,
        Max = 5,
        Default = 2,
        Decimal = 10,
        Suffix = 's'
    })

    GroundStayTime = GodKill:CreateSlider({
        Name = 'Ground Stay Time',
        Min = 0.05,
        Max = 1.0,
        Default = 0.1,
        Decimal = 100,
        Suffix = 's',
        Tooltip = 'How long you stay on the ground before returning to the sky.'
    })

    AllowTween = GodKill:CreateToggle({
        Name = 'Allow Tween',
        Default = false,
        Tooltip = 'If enabled, uses a tween to go up. If disabled, teleports instantly.'
    })

    -- 追加：Tweenの速さを調整するスライダー (0 = 最速, 10 = 遅い)
    TweenSpeed = GodKill:CreateSlider({
        Name = 'Tween Speed',
        Min = 0,
        Max = 10,
        Default = 0,
        Decimal = 10,
        Suffix = function(val) return val == 0 and '' or '' end,
        Tooltip = '0 is nearly instant, 10 is slow.'
    })
end)

local InfiniteFly
run(function()
    local HiddenPart = Instance.new('Part')
    HiddenPart.Parent = workspace
    HiddenPart.Transparency = 1
    HiddenPart.CanQuery = false
    HiddenPart.CanTouch = false
    HiddenPart.CanCollide = false
    HiddenPart.Anchored = true

    local oldTransparency = {}
    local function doCharacterThing()
        if entitylib.isAlive then
            for index, value in entitylib.character.Character:GetDescendants() do
                if value:IsA('Part') or value:IsA('BasePart') then
                    oldTransparency[value] = value.Transparency

                    value.Transparency = 1
                end
            end
        end
    end

    local function revertCharacter()
        if entitylib.isAlive then
            for index, value in entitylib.character.Character:GetDescendants() do
                if value:IsA('Part') or value:IsA('BasePart') then
                    value.Transparency = oldTransparency[value]
                end
            end
        end
    end

    InfiniteFly = resolveCategory("oldModule", "Blatant", "Combat"):CreateModule({
        Name = 'InfiniteFly',
        Function = function(callback)
            if callback and not entitylib.isAlive then
                notif('InfiniteFly', 'Cannot fly at this state.', 5, 'warning')
                InfiniteFly:Toggle()
                return
            end
            gameCamera.CameraSubject = callback and HiddenPart or (entitylib.character and entitylib.character.Character)

            if callback then
                doCharacterThing()
                HiddenPart.CFrame = entitylib.character.Character.Head.CFrame

                entitylib.character.RootPart.CFrame = CFrame.new(Vector3.new(entitylib.character.RootPart.CFrame.X, 210, entitylib.character.RootPart.CFrame.Z))

                InfiniteFly:Clean(runService.RenderStepped:Connect(function(dt: number)
                    if not entitylib.isAlive then
                        return
                    end

                    HiddenPart.CFrame = CFrame.new(Vector3.new(entitylib.character.RootPart.Position.X, HiddenPart.CFrame.Y, entitylib.character.RootPart.Position.Z))

                    if entitylib.character.RootPart.CFrame.Y < -75 then
                        entitylib.character.RootPart.CFrame = CFrame.new(Vector3.new(entitylib.character.RootPart.CFrame.X, 210, entitylib.character.RootPart.CFrame.Z))
                    end
                end))
            else
                revertCharacter()
            end
        end,
        ExtraText = function()
            return 'Heatseeker'
        end
    })
end)

run(function()
	local TweenService = game:GetService("TweenService")
	local Debris = game:GetService("Debris")

	local BulletTracers
	local Material
	local Lifetime
	local Curve
	local Opacity
	local Thickness
	local Color
	local Fade

	local rayCheck = RaycastParams.new()
	rayCheck.FilterType = Enum.RaycastFilterType.Exclude

	-- 自前の放物線トレーサー描画関数
	local function spawnArcTracer(origin, velocityUnit, velocityMagnitude, gravity, travelTime, curve, options)
		local folder = Instance.new("Folder")
		folder.Name = "ProjectileTracer"
		folder.Parent = workspace

		local initialVelocity = velocityUnit * velocityMagnitude
		local gravityVector = Vector3.new(0, -gravity, 0)
		local segments = math.clamp(math.floor(curve), 1, 100)
		local timeStep = travelTime / segments

		local prevPos = origin
		local parts = {}

		for i = 1, segments do
			local t = i * timeStep
			-- 物理位置計算: P = P0 + V0*t + 0.5*g*t^2
			local currentPos = origin + (initialVelocity * t) + (0.5 * gravityVector * (t * t))
			local distance = (currentPos - prevPos).Magnitude

			if distance > 0.001 then
				local tracerPart = Instance.new("Part")
				tracerPart.Name = "TracerSegment"
				tracerPart.Anchored = true
				tracerPart.CanCollide = false
				tracerPart.CanTouch = false
				tracerPart.CanQuery = false
				tracerPart.Material = options.Material or Enum.Material.SmoothPlastic
				tracerPart.Color = options.Color or Color3.new(1, 1, 1)
				tracerPart.Transparency = options.Transparency or 0
				tracerPart.Size = Vector3.new(options.Thick or 0.1, options.Thick or 0.1, distance)
				tracerPart.CFrame = CFrame.lookAt((prevPos + currentPos) / 2, currentPos)
				tracerPart.Parent = folder

				table.insert(parts, tracerPart)
			end
			prevPos = currentPos
		end

		local lifetime = options.Lifetime or 2
		if options.Fade then
			task.delay(lifetime, function()
				local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Linear)
				for _, part in ipairs(parts) do
					if part and part.Parent then
						TweenService:Create(part, tweenInfo, {Transparency = 1}):Play()
					end
				end
				task.wait(0.5)
				folder:Destroy()
			end)
		else
			Debris:AddItem(folder, lifetime)
		end
	end

	BulletTracers = vape.Categories.Render:CreateModule({
		Name = 'ProjectileTracers',
		Function = function(callback)
			if callback then
				BulletTracers:Clean(workspace.ChildAdded:Connect(function(projectile)
					task.delay(0, function()
						if not BulletTracers.Enabled or not projectile.Parent or projectile:GetAttribute('ProjectileShooter') ~= lplr.UserId then
							return
						end
						local filter = {projectile}
						if lplr.Character then table.insert(filter, lplr.Character) end
						rayCheck.FilterDescendantsInstances = filter
						local root = projectile:IsA('BasePart') and projectile or projectile:IsA('Model') and projectile.PrimaryPart
						local meta = bedwars.ProjectileMeta[projectile.Name]
						if not root or not meta then return end
						local origin = root.Position
						local velocity = root.AssemblyLinearVelocity
						local velocityMagnitude = velocity.Magnitude
						if velocityMagnitude <= 0 then
							return
						end
						local velocityUnit = velocity / velocityMagnitude
						local gravity = meta.gravitationalAcceleration or workspace.Gravity
						local ray = workspace:Raycast(origin, velocityUnit * 2000, rayCheck)
						local endpoint = ray and ray.Position or (origin + velocityUnit * 2000)
						local travelTime = (endpoint - origin).Magnitude / velocityMagnitude

						spawnArcTracer(origin, velocityUnit, velocityMagnitude, gravity, travelTime, Curve.Value, {
							Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value),
							Transparency = Opacity.Value,
							Thick = Thickness.Value,
							Material = Enum.Material[Material.Value],
							Lifetime = Lifetime.Value,
							Fade = Fade.Enabled
						})
					end)
				end))
			end
		end,
		Tooltip = 'Replacement tracers for projectiles'
	})

	local materials = {'SmoothPlastic'}
	for _, v in Enum.Material:GetEnumItems() do
		if v.Name ~= 'SmoothPlastic' then
			table.insert(materials, v.Name)
		end
	end
	Material = BulletTracers:CreateDropdown({
		Name = 'Material',
		List = materials
	})
	Color = BulletTracers:CreateColorSlider({
		Name = 'Tracer Color',
		DefaultOpacity = 0.5
	})
	Thickness = BulletTracers:CreateSlider({
		Name = 'Thickness',
		Min = 0.01,
		Max = 1,
		Default = 0.1,
		Decimal = 100
	})
	Curve = BulletTracers:CreateSlider({
		Name = 'Curveness',
		Min = 1,
		Max = 100,
		Default = 40,
		Tooltip = 'How curve the projectile is gonna be\n(More curve = more lag)'
	})
	Opacity = BulletTracers:CreateSlider({
		Name = 'Opacity',
		Min = 0,
		Max = 1,
		Default = 0,
		Decimal = 100
	})
	Lifetime = BulletTracers:CreateSlider({
		Name = 'Lifetime',
		Min = 0,
		Max = 5,
		Decimal = 100,
		Default = 2,
		Suffix = 'secs'
	})
	Fade = BulletTracers:CreateToggle({
		Name = 'Fade',
		Default = true
	})
end)

run(function()
	local TeamNotify = resolveCategory("Debug", "Utility", "Render"):CreateModule({
		Name = 'TeamID Notify',
		Function = function(callback)
			if callback then
				-- ローカルプレイヤーのTeamアトリビュートからチームIDを取得
				-- ※Bedwarsは標準のplayer.TeamではなくAttributeでチームを管理しています
				local teamId = lplr:GetAttribute("Team")
				
				if teamId then
					-- Vape標準の通知関数を使用して表示
					notif('TeamID Notify', 'Your Team ID: ' .. tostring(teamId), 5)
				else
					notif('TeamID Notify', 'Team ID not found (Lobby or Error)', 5, 'alert')
				end
			end
		end,
		Tooltip = 'Notifies your current Bedwars Team ID when toggled.'
	})
end)

run(function()
	local TeamGenNotify = resolveCategory("Debug", "Utility", "Render"):CreateModule({
		Name = 'Team Gen Pos',
		Function = function(callback)
			if callback then
				local teamId = lplr:GetAttribute("Team")
				if not teamId then
					notif('Team Gen Pos', 'Failed to get Team ID', 5, 'alert')
					return
				end
				
				local genCFrame = LocalGenCFrame(teamId)
				
				if genCFrame then
					local pos = genCFrame.Position
					local msg = string.format("Team %d Generator: %.0f, %.0f, %.0f", 
						teamId, pos.X, pos.Y, pos.Z)
					notif('Team Gen Pos', msg, 8)
				else
					notif('Team Gen Pos', 
						string.format('Generator not found (cframe-%d_generator)', teamId), 
						5, 'alert')
				end
			end
		end,
		Tooltip = 'Notifies your team generator position from workspace CFrameValue.'
	})
end)

run(function()
	local stateNames = {
		[0] = 'Lobby / Pre-Match',
		[1] = 'In Match',
		[2] = 'Match Ended',
		[3] = 'Post Game',
	}
	local function stateLabel(s)
		return tostring(s) .. ' (' .. (stateNames[s] or 'Unknown') .. ')'
	end

	local NotifyMatchState = resolveCategory("Debug", "Utility", "Render"):CreateModule({
		Name = 'NotifyMatchState',
		Function = function(callback)
			if callback then
				-- トグルした瞬間に現在の状態を通知
				notif('NotifyMatchState', 'MatchState: ' .. stateLabel(store.matchState), 5)

				-- 有効中に状態が変わったら都度通知
				NotifyMatchState:Clean(bedwars.Store.changed:connect(function(new, old)
					if new.Game ~= old.Game and new.Game.matchState ~= old.Game.matchState then
						notif('NotifyMatchState', 'MatchState changed: ' .. stateLabel(new.Game.matchState), 5)
					end
				end))
			end
		end,
		Tooltip = 'Notifies the current match state (1 = in match, 2 = ended, 3 = post game)'
	})
end)

run(function()
    local NotifyItem = resolveCategory("Debug", "Utility", "Render"):CreateModule({
        Name = 'NotifyItem',
        Function = function(callback)
            if callback then
                local itemList = {}
                
                -- 1. メインのインベントリアイテムを取得
                if store and store.inventory and store.inventory.inventory and store.inventory.inventory.items then
                    for _, item in pairs(store.inventory.inventory.items) do
                        if item and item.itemType then
                            local meta = bedwars.ItemMeta and itemMeta(item.itemType)
                            local displayName = (meta and meta.displayName) or item.itemType
                            local amount = item.amount or 1
                            table.insert(itemList, displayName .. " x" .. amount)
                        end
                    end
                end
                
                -- 2. 装備（アーマー）を取得
                if store and store.inventory and store.inventory.inventory and store.inventory.inventory.armor then
                    for _, item in pairs(store.inventory.inventory.armor) do
                        if item and item ~= 'empty' and item.itemType then
                            local meta = bedwars.ItemMeta and itemMeta(item.itemType)
                            local displayName = (meta and meta.displayName) or item.itemType
                            table.insert(itemList, "[Armor] " .. displayName)
                        end
                    end
                end

                -- 3. 通知を送信
                if #itemList > 0 then
                    local message = table.concat(itemList, ", ")
                    -- 通知が長くなりすぎた場合の考慮（必要に応じて調整）
                    notif('NotifyItem', message, 10)
                else
                    notif('NotifyItem', 'Inventory is empty', 5, 'alert')
                end
            end
        end,
        Tooltip = 'Notifies the items currently in your inventory when toggled.'
    })
end)

run(function()
    local AutoDrinkSpeed
    local CheckEffect
    local Delay
    local lastDrink = 0

    -- 「Speed Potion」またはそれに非常に似た名前かを判定
    local function isSpeedPotion(itemType)
        if not itemType then return false end
        local lower = itemType:lower()
        -- itemType 直接一致 / 部分一致
        if lower == 'speed_potion' or lower:find('speed_potion', 1, true) then
            return true
        end
        -- displayName ベースのファジー判定（"speed" と "potion" を両方含む）
        local meta = bedwars.ItemMeta[itemType]
        if meta and meta.displayName then
            local name = meta.displayName:lower()
            if name:find('speed', 1, true) and name:find('potion', 1, true) then
                return true
            end
        end
        return false
    end

    -- 手持ち → インベントリの順に探す
    local function findSpeedPotion()
        if store.hand and store.hand.tool and isSpeedPotion(store.hand.tool.Name) then
            return store.hand.tool
        end
        for _, item in store.inventory.inventory.items do
            if item and item.itemType and isSpeedPotion(item.itemType) then
                return item.tool
            end
        end
        return nil
    end

    local function drink(tool)
        task.spawn(function()
            local args = {
                {
                    item = tool
                }
            }
            pcall(function()
                game:GetService("ReplicatedStorage")
                    :WaitForChild("rbxts_include")
                    :WaitForChild("node_modules")
                    :WaitForChild("@rbxts")
                    :WaitForChild("net")
                    :WaitForChild("out")
                    :WaitForChild("_NetManaged")
                    :WaitForChild("ConsumeItem")
                    :InvokeServer(unpack(args))
            end)
        end)
    end

    AutoDrinkSpeed = vape.Categories.Inventory:CreateModule({
        Name = 'AutoDrinkSpeedPostion',
        Function = function(callback)
            if callback then
                repeat
                    if entitylib.isAlive and (tick() - lastDrink) >= Delay.Value then
                        local hasSpeed = lplr.Character
                            and lplr.Character:GetAttribute('StatusEffect_speed')
                        -- CheckEffect が ON のときは、既に速度効果があれば飲まない
                        if not (CheckEffect.Enabled and hasSpeed) then
                            local tool = findSpeedPotion()
                            if tool then
                                drink(tool)
                                lastDrink = tick()
                            end
                        end
                    end
                    task.wait()
                until not AutoDrinkSpeed.Enabled
            end
        end,
        Tooltip = 'Automatically drinks speed potions found in your hand or inventory.'
    })

    CheckEffect = AutoDrinkSpeed:CreateToggle({
        Name = 'Check Effect',
        Default = true,
        Tooltip = 'Only drinks when you do not already have a speed effect'
    })

    Delay = AutoDrinkSpeed:CreateSlider({
        Name = 'Delay',
        Min = 0,
        Max = 10,
        Default = 1,
        Decimal = 10,
        Suffix = 'seconds',
        Tooltip = 'Minimum time between drinks'
    })
end)

run(function()
    local AutoLobby
    local TeleportService = game:GetService("TeleportService")
    local PLACE_ID = 6872265039
    
    -- 状態管理用変数
    local conditionStartTime = nil
    local WAIT_TIME = 1
    local isTeleporting = false

    AutoLobby = vape.Categories.Utility:CreateModule({
        Name = 'AutoLobby',
        Function = function(callback)
            if callback then
                task.spawn(function()
                    while AutoLobby.Enabled do
                        task.wait(0.5)
                        
                        if isTeleporting then continue end

                        -- 1. マッチ中か確認
                        local isInMatch = (store.matchState == 1)
                        
                        -- 2. チームが「Spectator」またはそれに類する名前か確認
                        -- 小文字に変換して比較することで "Spectators", "spectator", "SPEC" などにも対応
                        local hasTeam = false
                        if lplr.Team ~= nil then
                            local teamName = string.lower(lplr.Team.Name)
                            if string.find(teamName, "spectator") or string.find(teamName, "spec") then
                                hasTeam = true
                            end
                        end
                        
                        -- 3. インベントリが空か確認
                        local items = store.inventory and store.inventory.inventory and store.inventory.inventory.items
                        local isEmpty = true
                        if items and next(items) ~= nil then
                            isEmpty = false
                        end

                        -- 全ての条件を満たしているか
                        local conditionsMet = (isInMatch and hasTeam and isEmpty)

                        if conditionsMet then
                            if conditionStartTime == nil then
                                conditionStartTime = tick()
                            end

                            local elapsed = tick() - conditionStartTime

                            if elapsed >= WAIT_TIME then
                                notif('AutoLobby', 'Spectator & Empty inventory for 1s. Teleporting...', 3)
                                isTeleporting = true
                                
                                pcall(function()
                                    TeleportService:Teleport(PLACE_ID, lplr)
                                end)
                                
                                task.wait(20) 
                                isTeleporting = false
                                conditionStartTime = nil
                            end
                        else
                            if conditionStartTime ~= nil then
                                conditionStartTime = nil
                            end
                        end
                    end
                end)
            else
                conditionStartTime = nil
                isTeleporting = false
            end
        end,
        Tooltip = 'Teleports to lobby if in Spectator team with empty inventory for 1s during a match.'
    })
end)

run(function()
    -- GeneratorESP : CATVAPE port (panel UI, slightly restyled)
    local GeneratorESP, Transparency, Scale
    local ShowIron, ShowDiamond, ShowEmerald
    local Window, InfoLabel, Accent
    local Expanded = false
    local Timers = setmetatable({}, {__mode = 'k'})
    local Order = {'iron', 'diamond', 'emerald'}
    local Names = {iron = 'Iron', diamond = 'Diamond', emerald = 'Emerald'}
    local Colors = {iron = 'rgb(255,255,255)', diamond = 'rgb(85,170,255)', emerald = 'rgb(85,255,85)'}

    local function bounds(text, size, font)
        return getfontsize(removeTags(text), size, font, Vector2.new(100000, 100000))
    end
    local function shown(res)
        if res == 'diamond' then return ShowDiamond.Enabled end
        if res == 'emerald' then return ShowEmerald.Enabled end
        return ShowIron.Enabled
    end
    local function generators()
        local list, seen = {}, {}
        for _, v in collectionService:GetTagged('Generator') do
            if not seen[v] then seen[v] = true table.insert(list, v) end
        end
        for _, v in workspace:GetDescendants() do
            if v.Name == 'GeneratorAdornee' and not seen[v] then seen[v] = true table.insert(list, v) end
        end
        return list
    end
    local function getResource(gen)
        local id = gen:GetAttribute('Id') or ''
        if type(id) ~= 'string' then return nil end
        local owner = id:match('^(.-)_generator$')
        if owner then
            return owner == tostring(lplr:GetAttribute('Team')) and 'iron' or nil
        end
        return id:match('^(diamond)_') or id:match('^(emerald)_')
    end
    local function getCountdown(gen)
        local label = Timers[gen]
        if not label or not label.Parent then
            local app = gen:FindFirstChild('RoactTree')
            app = app and app:FindFirstChild('TeamOreGeneratorApp')
            label = app and (app:FindFirstChild('Countdown', true) or app:FindFirstChild('Timer', true))
            Timers[gen] = label
        end
        local text = label and label.Text
        if type(text) ~= 'string' then return nil end
        local sec = tonumber(text:match('%[([%d%.]+)%]') or text:match('([%d%.]+)'))
        return sec and math.ceil(sec)
    end
    local function getStored(pos, res, drops)
        local total = 0
        for _, v in drops do
            if v.Name == res and v:IsA('BasePart') then
                local off = v.Position - pos
                if Vector2.new(off.X, off.Z).Magnitude <= 6 and off.Y >= -12 and off.Y <= 4 then
                    total += v:GetAttribute('Amount') or 1
                end
            end
        end
        return total
    end
    local function describe(e, dist)
        local parts = {Names[e.Resource] .. ' T' .. e.Level}
        if e.Countdown then table.insert(parts, e.Countdown .. 's') end
        table.insert(parts, e.Stored .. ' stored')
        if dist then table.insert(parts, math.floor(e.Distance) .. ' studs') end
        return '<font color="' .. Colors[e.Resource] .. '">' .. table.concat(parts, ' | ') .. '</font>'
    end
    local function Refresh()
        if not Window then return end
        local origin = entitylib.isAlive and entitylib.character.RootPart.Position or gameCamera.CFrame.Position
        local drops = collectionService:GetTagged('ItemDrop')
        local entries = {}
        for _, v in generators() do
            local ok, res = pcall(getResource, v)
            if ok and res and shown(res) and v:IsA('BasePart') then
                table.insert(entries, {
                    Resource = res,
                    Level = v:GetAttribute('GeneratorLevel') or 0,
                    Countdown = getCountdown(v),
                    Stored = getStored(v.Position, res, drops),
                    Distance = (v.Position - origin).Magnitude
                })
            end
        end
        table.sort(entries, function(a, b) return a.Distance < b.Distance end)
        local lines = {'<b>GeneratorESP</b>', '<font size="4"> </font>'}
        for _, res in Order do
            for _, e in entries do
                if e.Resource == res then table.insert(lines, describe(e, false)) break end
            end
        end
        if #entries == 0 then table.insert(lines, 'No generators') end
        local list = Expanded and #entries > 0
        if list then
            table.insert(lines, '<font size="4"> </font>')
            for i, e in entries do
                if i > 8 then break end
                table.insert(lines, describe(e, true))
            end
        end
        InfoLabel.Text = table.concat(lines, '\n')
        local size = bounds(InfoLabel.Text, InfoLabel.TextSize, InfoLabel.FontFace)
        local title = bounds('GeneratorESP', InfoLabel.TextSize, Font.new(uipallet.Font.Family, Enum.FontWeight.Bold))
        Window.Size = UDim2.fromOffset(math.max(size.X, title.X) + 20, size.Y + (list and -4 or 8))
        if Accent then
            Accent.BackgroundColor3 = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
        end
    end
    local function build()
        Window = Instance.new('TextButton')
        Window.Name = 'GeneratorViewer'
        Window.Position = UDim2.fromOffset(12, 330)
        Window.BackgroundColor3 = Color3.new()
        Window.BackgroundTransparency = Transparency.Value
        Window.Text = ''
        Window.AutoButtonColor = false
        Window.Visible = false
        Window.Parent = vape.gui.ScaledGui
        addBlur(Window)
        local corner = Instance.new('UICorner')
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = Window
        Accent = Instance.new('Frame')
        Accent.Name = 'Accent'
        Accent.BorderSizePixel = 0
        Accent.Size = UDim2.new(0, 3, 1, -12)
        Accent.Position = UDim2.fromOffset(4, 6)
        Accent.Parent = Window
        local ac = Instance.new('UICorner')
        ac.CornerRadius = UDim.new(1, 0)
        ac.Parent = Accent
        InfoLabel = Instance.new('TextLabel')
        InfoLabel.Size = UDim2.new(1, -20, 1, -16)
        InfoLabel.Position = UDim2.fromOffset(12, 8)
        InfoLabel.BackgroundTransparency = 1
        InfoLabel.TextXAlignment = Enum.TextXAlignment.Left
        InfoLabel.TextYAlignment = Enum.TextYAlignment.Top
        InfoLabel.TextSize = 16 * Scale.Value
        InfoLabel.TextColor3 = Color3.new(1, 1, 1)
        InfoLabel.TextStrokeColor3 = Color3.new()
        InfoLabel.TextStrokeTransparency = 0.8
        InfoLabel.Font = Enum.Font.Arial
        InfoLabel.RichText = true
        InfoLabel.Parent = Window
        local press
        Window.MouseButton1Down:Connect(function() press = Window.Position end)
        Window.MouseButton1Click:Connect(function()
            if press == Window.Position then Expanded = not Expanded Refresh() end
        end)
    end
    GeneratorESP = vape.Categories.Render:CreateModule({
        Name = 'GeneratorESP',
        Function = function(callback)
            if callback then
                if not Window then build() end
                Window.Visible = true
                repeat
                    Refresh()
                    task.wait(0.25)
                until not GeneratorESP.Enabled
            elseif Window then
                Window.Visible = false
            end
        end,
        Tooltip = 'Shows a panel with the nearest generator of each type: its tier, the time until its next drop and how much is waiting at it.\nClick the panel to list every generator by distance, drag it while the GUI is open to move it.\nIron only counts your own team generator'
    })
    Transparency = GeneratorESP:CreateSlider({Name = 'Transparency', Min = 0, Max = 1, Decimal = 100, Default = 0.5,
        Function = function(v) if Window then Window.BackgroundTransparency = v end end})
    Scale = GeneratorESP:CreateSlider({Name = 'Scale', Min = 0.5, Max = 1.5, Decimal = 10, Default = 1,
        Function = function(v) if InfoLabel then InfoLabel.TextSize = 16 * v Refresh() end end})
    ShowIron = GeneratorESP:CreateToggle({Name = 'Show Iron Generator', Default = true, Function = Refresh})
    ShowDiamond = GeneratorESP:CreateToggle({Name = 'Show Diamond Generator', Default = true, Function = Refresh})
    ShowEmerald = GeneratorESP:CreateToggle({Name = 'Show Emerald Generator', Default = false, Function = Refresh})
end)

run(function()
    local FastCameraChange

    -- Exploitのマウスホイールスクロール関数を安全に呼び出すラッパー
        local function simulateScroll(dir)
        local done = false
        pcall(function()
            if type(mousescroll) == 'function' then
                mousescroll(dir); done = true
            elseif type(mousewheel) == 'function' then
                mousewheel(dir); done = true
            elseif type(mouse1scroll) == 'function' then
                mouse1scroll(dir); done = true
            end
        end)
        if not done then
            pcall(function()
                lplr.CameraMode = (dir > 0) and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
            end)
        end
        return done
    end

    FastCameraChange = vape.Categories.Utility:CreateModule({
        Name = 'FastCameraChange',
        Function = function(callback)
            -- task.spawnを使って、スクロール処理が他の処理をブロックしないようにする
            task.spawn(function()
                if callback then
                    -- callbackがtrue（モジュールON）のとき -> 1人称にするためにホイールを上にスクロール
                    for i = 1, 40 do
                        simulateScroll(999999) -- 1: ホイール上（ズームイン）
                        task.wait()
                    end
                else
                    -- callbackがfalse（モジュールOFF）のとき -> 3人称にするためにホイールを下にスクロール
                    for i = 1, 40 do
                        simulateScroll(-9999999) -- -1: ホイール下（ズームアウト）
                        task.wait()
                    end
                end
            end)
        end,
        Tooltip = 'Simulates mouse wheel to toggle between 1st and 3rd person'
    })
end)

run(function()
	local KitESP
	local Background
	local Color = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.gui
	
	local ESPKits = {
		alchemist = {'alchemist_ingedients', 'wild_flower'},
		beekeeper = {'bee', 'bee'},
		bigman = {'treeOrb', 'natures_essence_1'},
		ghost_catcher = {'ghost', 'ghost_orb'},
		metal_detector = {'hidden-metal', 'iron'},
		sheep_herder = {'SheepModel', 'purple_hay_bale'},
		sorcerer = {'alchemy_crystal', 'wild_flower'},
		star_collector = {'stars', 'crit_star'}
	}
	
	local function Added(v, icon)
		if not v or not v.Parent then return end
		local billboard = Instance.new('BillboardGui')
		billboard.Parent = Folder
		billboard.Name = icon
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		billboard.Size = UDim2.fromOffset(36, 36)
		billboard.AlwaysOnTop = true
		billboard.ClipsDescendants = false
		billboard.Adornee = v
		local blur = addBlur(billboard)
		blur.Visible = Background.Enabled
		local image = Instance.new('ImageLabel')
		image.Size = UDim2.fromOffset(36, 36)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		image.BackgroundTransparency = 1 - (Background.Enabled and Color.Opacity or 0)
		image.BorderSizePixel = 0
		image.Image = bedwars.getIcon({itemType = icon}, true)
		image.Parent = billboard
		local uicorner = Instance.new('UICorner')
		uicorner.CornerRadius = UDim.new(0, 4)
		uicorner.Parent = image
		Reference[v] = billboard
	end
	
	local function addKit(tag, icon)
		KitESP:Clean(collectionService:GetInstanceAddedSignal(tag):Connect(function(v)
			Added(v:IsA('BasePart') and v or v.PrimaryPart, icon)
		end))
		KitESP:Clean(collectionService:GetInstanceRemovedSignal(tag):Connect(function(v)
			local part = v:IsA('BasePart') and v or v.PrimaryPart
			if part and Reference[part] then
				Reference[part]:Destroy()
				Reference[part] = nil
			end
		end))
		for _, v in collectionService:GetTagged(tag) do
			Added(v:IsA('BasePart') and v or v.PrimaryPart, icon)
		end
	end
	
	KitESP = vape.Categories.Render:CreateModule({
		Name = 'KitESP',
		Function = function(callback)
			if callback then
				repeat task.wait() until store.equippedKit ~= '' or (not KitESP.Enabled)
								for _, kitId in (store.equippedKits or {}) do
					local kit = KitESP.Enabled and ESPKits[kitId] or nil
					if kit then addKit(kit[1], kit[2]) end
				end
			else
				Folder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'ESP for certain kit related objects'
	})
	Background = KitESP:CreateToggle({
		Name = 'Background',
		Function = function(callback)
			if Color.Object then Color.Object.Visible = callback end
			for _, v in Reference do
				v.ImageLabel.BackgroundTransparency = 1 - (callback and Color.Opacity or 0)
				v.Blur.Visible = callback
			end
		end,
		Default = true
	})
	Color = KitESP:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			for _, v in Reference do
				v.ImageLabel.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
				v.ImageLabel.BackgroundTransparency = 1 - opacity
			end
		end,
		Darker = true
	})
end)

run(function()
    -- ClosetCheatSpeed : + CATVAPE Legit mode
    local ClosetCheatSpeed, Mode, Value
    local DontSpeedWhenPeopleSeeYou, WallCheck, IsTeamMate, MaxAngle, Notify
    local rayCheck = RaycastParams.new()
    rayCheck.RespectCanCollide = true
    local speeding = false
    local legitHandle = nil
    local Modifier = {}

    local function setSpeeding(bool)
        if speeding == bool then return end
        speeding = bool
        local blatant = bool and Mode.Value == 'Blatant'
        frictionTable.ClosetCheatSpeed = blatant or nil
        updateVelocity()
        pcall(function()
            debug.setconstant(bedwars.WindWalkerController.updateSpeed, 7, blatant and 'constantSpeedMultiplier' or 'moveSpeedMultiplier')
        end)
        pcall(function()
            bedwars.StatefulEntityKnockbackController.lastImpulseTime = blatant and math.huge or time()
        end)
        if legitHandle then
            pcall(function() legitHandle:Destroy() end)
            legitHandle = nil
        end
        if bool and Mode.Value == 'Legit' then
            Modifier.moveSpeedMultiplier = Value.Value / 20
            local ok, handle = pcall(function()
                return bedwars.SprintController:getMovementStatusModifier():addModifier(Modifier)
            end)
            if ok then legitHandle = handle end
        end
        if Notify.Enabled then
            if bool then
                notif('ClosetCheatSpeed', 'Speed resumed.', 3)
            else
                notif('ClosetCheatSpeed', 'Speed stopped (someone is watching you).', 3, 'warning')
            end
        end
    end

    local function isSeen()
        if not DontSpeedWhenPeopleSeeYou.Enabled then return false end
        if not entitylib.isAlive or not entitylib.character or not entitylib.character.RootPart then return true end
        local myPos = entitylib.character.RootPart.Position
        local myHead = entitylib.character.Head
        local myTeam = lplr:GetAttribute('Team')
        for _, ent in entitylib.List do
            local plr = ent.Player
            if not plr or plr == lplr then continue end
            if not ent.RootPart or not ent.Head then continue end
            if not IsTeamMate.Enabled and myTeam == plr:GetAttribute('Team') then continue end
            local look = ent.RootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
            local toMe = (myPos - ent.RootPart.Position) * Vector3.new(1, 0, 1)
            if look.Magnitude < 0.01 or toMe.Magnitude < 0.01 then continue end
            local angle = math.acos(math.clamp(look.Unit:Dot(toMe.Unit), -1, 1))
            if angle <= math.rad(MaxAngle.Value) then
                if WallCheck.Enabled and myHead then
                    rayCheck.FilterDescendantsInstances = {ent.Character, lplr.Character, gameCamera}
                    rayCheck.CollisionGroup = entitylib.character.RootPart.CollisionGroup
                    local origin = ent.Head.Position
                    local dir = myHead.Position - origin
                    if dir.Magnitude > 0.01 then
                        local ray = workspace:Raycast(origin, dir, rayCheck)
                        if ray and (ray.Position - origin).Magnitude < dir.Magnitude then continue end
                    end
                end
                return true
            end
        end
        return false
    end

    ClosetCheatSpeed = vape.Categories.Combat:CreateModule({
        Name = 'ClosetCheatSpeed',
        Function = function(callback)
            if callback then
                ClosetCheatSpeed:Clean(runService.PreSimulation:Connect(function(dt)
                    local shouldSpeed = not isSeen()
                    setSpeeding(shouldSpeed)
                    if shouldSpeed and Mode.Value == 'Blatant' and entitylib.isAlive and not (vape.Modules.Fly and vape.Modules.Fly.Enabled) and not (vape.Modules.InfiniteFly and vape.Modules.InfiniteFly.Enabled) and not (vape.Modules.LongJump and vape.Modules.LongJump.Enabled) and (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then
                        local state = entitylib.character.Humanoid:GetState()
                        if state == Enum.HumanoidStateType.Climbing then return end
                        local root, velo = entitylib.character.RootPart, getSpeed()
                        local moveDirection = AntiFallDirection or entitylib.character.Humanoid.MoveDirection
                        local destination = moveDirection * math.max(Value.Value - velo, 0) * dt
                        root.CFrame += destination
                        root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
                    end
                end))
                ClosetCheatSpeed:Clean(function()
                    if legitHandle then pcall(function() legitHandle:Destroy() end) legitHandle = nil end
                end)
            else
                setSpeeding(false)
            end
        end,
        ExtraText = function() return Mode.Value end,
        Tooltip = 'Increases your movement speed, but only when nobody is looking at you.'
    })
    Mode = ClosetCheatSpeed:CreateDropdown({
        Name = 'Mode', List = {'Blatant', 'Legit'}, Default = 'Blatant',
        Function = function()
            if ClosetCheatSpeed.Enabled then ClosetCheatSpeed:Toggle() ClosetCheatSpeed:Toggle() end
        end,
        Tooltip = 'Blatant - CFrame movement (heatseeker)\nLegit - Raises walkspeed through the games own speed system, much harder to spot'
    })
    Value = ClosetCheatSpeed:CreateSlider({
        Name = 'Speed', Min = 1, Max = 22, Default = 22,
        Suffix = function(v) return v == 1 and 'stud' or 'studs' end,
        Function = function(val)
            if speeding and Mode.Value == 'Legit' then
                Modifier.moveSpeedMultiplier = val / 20
                pcall(function() bedwars.SprintController:getMovementStatusModifier():updateModifiers() end)
            end
        end
    })
    DontSpeedWhenPeopleSeeYou = ClosetCheatSpeed:CreateToggle({Name = 'DontSpeedWhenPeopleSeeYou', Default = true})
    WallCheck = ClosetCheatSpeed:CreateToggle({Name = 'Wall Check', Default = true})
    IsTeamMate = ClosetCheatSpeed:CreateToggle({Name = 'IsTeamMate', Default = false})
    MaxAngle = ClosetCheatSpeed:CreateSlider({Name = 'Max Angle', Min = 1, Max = 85, Default = 70,
        Suffix = function(v) return v == 1 and 'degree' or 'degrees' end})
    Notify = ClosetCheatSpeed:CreateToggle({Name = 'Notify', Default = false})
end)

run(function()
	local AutoWhisper
	local Heal
	local Threshold
	local Fly
	
	AutoWhisper = resolveCategory("Kits", "Kit", "Utility"):CreateModule({
		Name = 'AutoWhisper',
		Function = function(callback)
			if callback then
				local lowestpoint = math.huge
	
				repeat
					task.wait()
				until store.matchState ~= 0 or not AutoWhisper.Enabled
				if not AutoWhisper.Enabled then
					return
				end
	
				for _, v in store.blocks do
					local point = (v.Position.Y - (v.Size.Y / 2)) - 50
					if point < lowestpoint then
						lowestpoint = point
					end
				end
	
				repeat
					local liftReady = Fly.Enabled and workspace:GetServerTimeNow() - (lplr:GetAttribute('OwlLiftReadyTime') or 0) > 0
					local healReady = Heal.Enabled and workspace:GetServerTimeNow() - (lplr:GetAttribute('OwlHealReadyTime') or 0) > 0
	
					if liftReady or healReady then
						for _, v in collectionService:GetTagged('Owl') do
							if v:GetAttribute('Owner') == lplr.UserId then
								local plr = playersService:GetPlayerByUserId(v:GetAttribute('Target'))
								local char = plr and plr.Character
								local root = char and char:FindFirstChild('HumanoidRootPart')
	
								if root then
									if liftReady and root.Velocity.Y < -10 and root.Position.Y < lowestpoint then
										bedwars.AbilityController:useAbility('OWL_LIFT')
									end
	
									local health = char:GetAttribute('Health')
									local maxHealth = char:GetAttribute('MaxHealth')
									if healReady and (Threshold.Value >= 100 or health and maxHealth and maxHealth > 0 and health / maxHealth <= Threshold.Value / 100) then
										bedwars.AbilityController:useAbility('OWL_HEAL')
									end
								end
								break
							end
						end
					end
					task.wait(0.1)
				until not AutoWhisper.Enabled
			end
		end,
		Tooltip = 'Automatically uses whisper abilities'
	})
	Heal = AutoWhisper:CreateToggle({
		Name = 'Heal',
		Default = true,
		Function = function(call)
			if Threshold then
				Threshold.Object.Visible = call
			end
		end
	})
	Threshold = AutoWhisper:CreateSlider({
		Name = 'Health',
		Min = 1,
		Max = 200,
		Default = 99,
		Darker = true,
		Suffix = '%'
	})
	Fly = AutoWhisper:CreateToggle({
		Name = 'Fly',
		Default = true
	})
end)

run(function()
	local AIAdvice
	local APIKey
	local req = request or (syn and syn.request) or http_request or httprequest

	-- Groqに質問して回答を返す
	local function askGroq(prompt)
		if not req then return 'request API not found in this executor.' end
		local res = req({
			Url = 'https://api.groq.com/openai/v1/chat/completions',
			Method = 'POST',
			Headers = {
				['Content-Type'] = 'application/json',
				Authorization = 'Bearer ' .. APIKey.Value
			},
			Body = httpService:JSONEncode({
				model = 'openai/gpt-oss-120b',
				messages = {
					{ role = 'system', content = 'あなたはRobloxゲームのアドバイザー。プレイヤーの現在状況を分析し、次に何をすべきか日本語で簡潔に1〜3文でアドバイスしてください。' },
					{ role = 'user', content = prompt }
				},
				max_tokens = 120,
				temperature = 0.7
			})
		})
		if res.StatusCode ~= 200 then
			return 'API error ' .. tostring(res.StatusCode) .. ': ' .. tostring(res.Body):sub(1, 120)
		end
		local data = httpService:JSONDecode(res.Body)
		local reply = data and data.choices and data.choices[1] and data.choices[1].message and data.choices[1].message.content
		if not reply then return 'No reply from API.' end
		return reply
	end

	-- 現在のゲーム状況をまとめる
	local function getContext()
		local char = lplr.Character
		local hum = char and char:FindFirstChildOfClass('Humanoid')
		local tool = char and char:FindFirstChildOfClass('Tool')
		local root = char and char.PrimaryPart
		local pings = coroutine.wrap(function()
			return 0
		end)()
		return string.format(
			'Game: %s | PlaceId: %d | Players: %d | Ping: %s | Health: %.0f/%.0f | Tool: %s | Position: %s',
			game.Name, game.PlaceId, #playersService:GetPlayers(), tostring(pings),
			hum and hum.Health or 0, hum and hum.MaxHealth or 0,
			tool and tool.Name or 'none',
			root and string.format('%.0f,%.0f,%.0f', root.Position.X, root.Position.Y, root.Position.Z) or '?'
		)
	end

	-- アドバイス取得→通知
	local function askAdvice()
		if APIKey.Value == '' then
			notif('AI Advice', 'Set your Groq API key first.', 5, 'warning')
			return
		end
		local ok, result = pcall(askGroq, getContext())
		if ok then
			notif('AI Advice', result, 10)
		else
			notif('AI Advice', 'Request failed: ' .. tostring(result), 8, 'warning')
		end
	end

	-- 定期ループ（OFFで自動終了）
		local function loop()
		while AIAdvice.Enabled do
			task.wait(25)
			if not AIAdvice.Enabled then break end
			task.spawn(askAdvice)
		end
	end

	AIAdvice = vape.Categories.Utility:CreateModule({
		Name = 'AI Advice',
		Function = function(callback)
			if callback then
				task.spawn(askAdvice)
				task.spawn(loop)
			end
		end,
		Tooltip = 'AI (Groq) advises you what to do next.'
	})
	APIKey = AIAdvice:CreateTextBox({
		Name = 'Groq API Key',
		Default = ''
	})
end)

run(function()
	local InventoryESP
	local Armor
	local Empty
	local Color = {}
	local window, headshot, nametag, grid, armorholder, armordivider
	local slots, armorslots = {}, {}
	
	local SlotCount = 24
	local SlotSize = 32
	local SlotPadding = 4
	local Columns = 6
	local HeaderHeight = 46
	
	local function createSlot(parent)
		local slot = Instance.new('Frame')
		slot.Size = UDim2.fromOffset(SlotSize, SlotSize)
		slot.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
		slot.BorderSizePixel = 0
		slot.Visible = false
		slot.Parent = parent
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = slot
		local stroke = Instance.new('UIStroke')
		stroke.Color = color.Light(uipallet.Main, 0.034)
		stroke.Parent = slot
		local icon = Instance.new('ImageLabel')
		icon.Name = 'Icon'
		icon.Size = UDim2.fromOffset(SlotSize - 8, SlotSize - 8)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.BackgroundTransparency = 1
		icon.Parent = slot
		local amount = Instance.new('TextLabel')
		amount.Name = 'Amount'
		amount.Size = UDim2.fromOffset(SlotSize - 4, 11)
		amount.Position = UDim2.fromOffset(0, SlotSize - 13)
		amount.BackgroundTransparency = 1
		amount.Text = ''
		amount.TextXAlignment = Enum.TextXAlignment.Right
		amount.TextSize = 11
		amount.TextColor3 = uipallet.Text
		amount.TextStrokeColor3 = Color3.new()
		amount.TextStrokeTransparency = 0.4
		amount.FontFace = uipallet.Font
		amount.Parent = slot
		return slot
	end
	
	local function buildWindow()
		window = Instance.new('Frame')
		window.Name = 'InventoryESP'
		window.Size = UDim2.fromOffset(240, HeaderHeight)
		window.Position = UDim2.fromOffset(12, 260)
		window.BackgroundColor3 = uipallet.Main
		window.BackgroundTransparency = 1 - (Color.Opacity or 0.5)
		window.Visible = false
		window.Parent = vape.gui.ScaledGui
		addBlur(window)
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = window
	
		headshot = Instance.new('ImageLabel')
		headshot.Name = 'Headshot'
		headshot.Size = UDim2.fromOffset(26, 26)
		headshot.Position = UDim2.fromOffset(14, 11)
		headshot.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
		headshot.Image = ''
		headshot.Parent = window
		local headcorner = Instance.new('UICorner')
		headcorner.CornerRadius = UDim.new(0, 4)
		headcorner.Parent = headshot
	
		nametag = Instance.new('TextLabel')
		nametag.Name = 'Name'
		nametag.Size = UDim2.new(1, -60, 0, 26)
		nametag.Position = UDim2.fromOffset(48, 11)
		nametag.BackgroundTransparency = 1
		nametag.Text = ''
		nametag.TextXAlignment = Enum.TextXAlignment.Left
		nametag.TextSize = 13
		nametag.TextColor3 = uipallet.Text
		nametag.TextTruncate = Enum.TextTruncate.AtEnd
		nametag.FontFace = uipallet.Font
		nametag.Parent = window
	
		local divider = Instance.new('Frame')
		divider.Name = 'Divider'
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.Position = UDim2.fromOffset(0, HeaderHeight - 1)
		divider.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
		divider.BorderSizePixel = 0
		divider.Parent = window
	
		grid = Instance.new('Frame')
		grid.Name = 'Items'
		grid.Size = UDim2.new(1, -28, 0, 0)
		grid.Position = UDim2.fromOffset(14, HeaderHeight + 10)
		grid.BackgroundTransparency = 1
		grid.Parent = window
		local layout = Instance.new('UIGridLayout')
		layout.CellSize = UDim2.fromOffset(SlotSize, SlotSize)
		layout.CellPadding = UDim2.fromOffset(SlotPadding, SlotPadding)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
	
		for i = 1, SlotCount do
			local slot = createSlot(grid)
			slot.LayoutOrder = i
			slots[i] = slot
		end
	
		armordivider = Instance.new('Frame')
		armordivider.Name = 'ArmorDivider'
		armordivider.Size = UDim2.new(1, 0, 0, 1)
		armordivider.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
		armordivider.BorderSizePixel = 0
		armordivider.Parent = window
	
		armorholder = Instance.new('Frame')
		armorholder.Name = 'Armor'
		armorholder.Size = UDim2.fromOffset(240, SlotSize)
		armorholder.BackgroundTransparency = 1
		armorholder.Parent = window
		local armorlayout = Instance.new('UIListLayout')
		armorlayout.FillDirection = Enum.FillDirection.Horizontal
		armorlayout.Padding = UDim.new(0, SlotPadding)
		armorlayout.Parent = armorholder
	
		for i = 1, 4 do
			local slot = createSlot(armorholder)
			slot.LayoutOrder = i
			armorslots[i] = slot
		end
	end
	
	local function setSlot(slot, item, highlight)
		if not item or not item.itemType then
			slot.Visible = false
			return
		end
	
		slot.Visible = true
		slot.Icon.Image = bedwars.getIcon(item, true)
		slot.Amount.Text = (item.amount or 1) > 1 and tostring(item.amount) or ''
		slot.UIStroke.Color = highlight and Color3.fromHSV(Color.Hue, Color.Sat, Color.Value) or color.Light(uipallet.Main, 0.034)
	end
	
	local function getTarget()
		local best, highest = nil, tick()
		for ent, expiry in targetinfo.Targets do
			if expiry < tick() then
				targetinfo.Targets[ent] = nil
				continue
			end
			if expiry > highest then
				best, highest = ent, expiry
			end
		end
		return best
	end
	
	local function refresh()
		local ent = getTarget()
		local player = ent and ent.Player or nil
		local inventory = player and store.inventories[player] or nil
	
		if not ent or (not inventory and not Empty.Enabled) then
			window.Visible = false
			return
		end
	
		window.Visible = true
		nametag.Text = player and player.DisplayName or (ent.Character and ent.Character.Name) or ''
		headshot.Image = 'rbxthumb://type=AvatarHeadShot&id='..(player and player.UserId or 1)..'&w=420&h=420'
	
		inventory = inventory or {items = {}, armor = {}}
		local hand = inventory.hand
		local shown = 0
	
		for i, slot in slots do
			local item = inventory.items[i]
			setSlot(slot, item, item and hand and item.tool == hand.tool)
			if slot.Visible then
				shown = i
			end
		end
	
		local rows = math.max(math.ceil(shown / Columns), 1)
		local gridheight = (rows * SlotSize) + ((rows - 1) * SlotPadding)
		grid.Size = UDim2.new(1, -28, 0, gridheight)
	
		local height = HeaderHeight + 10 + gridheight + 10
		if Armor.Enabled then
			armordivider.Visible = true
			armorholder.Visible = true
			armordivider.Position = UDim2.fromOffset(0, height - 1)
	
			local armorcount = 0
			for i = 1, 3 do
						local item = nil
		for _, v in (inventory.armor or {}) do
			if type(v) == 'table' and v.itemType then
				local m = itemMeta(v.itemType)
				if m.armor and m.armor.slot == (i - 1) then item = v break end
			end
		end
				setSlot(armorslots[i], item)
				if armorslots[i].Visible then
					armorcount += 1
				end
			end
			setSlot(armorslots[4], hand, true)
	
			armorholder.Position = UDim2.fromOffset(14, height + 9)
			height += SlotSize + 19
		else
			armordivider.Visible = false
			armorholder.Visible = false
		end
	
		window.Size = UDim2.fromOffset(240, height)
	end
	
	InventoryESP = vape.Categories.Render:CreateModule({
		Name = 'InventoryESP',
		Function = function(callback)
			if callback then
				if not window then
					buildWindow()
				end
	
				repeat
	
					refresh()
					task.wait(0.1)
				until not InventoryESP.Enabled
	
				window.Visible = false
			elseif window then
				window.Visible = false
			end
		end,
		Tooltip = 'Shows the inventory of whoever you are currently targeting'
	})
	Armor = InventoryESP:CreateToggle({
		Name = 'Show armor',
		Function = function()
			if InventoryESP.Enabled then
				refresh()
			end
		end,
		Default = true
	})
	Empty = InventoryESP:CreateToggle({
		Name = 'Show without data',
		Tooltip = 'Keeps the panel up when the server has not shared their inventory yet'
	})
	Color = InventoryESP:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			if window then
				window.BackgroundColor3 = uipallet.Main
				window.BackgroundTransparency = 1 - opacity
			end
		end
	})
end)

run(function()
    local DinoSpeed
    local SpeedValue
    local InvisDino

    DinoSpeed = resolveCategory("AntiCheat", "Utility", "Blatant"):CreateModule({
        Name = 'DinoSpeed',
        Function = function(callback)
            if callback then
                -- Dino Speed (bedwars movement method)
                DinoSpeed:Clean(runService.PreSimulation:Connect(function(dt)
                    if not entitylib.isAlive then return end
                    local char = lplr.Character
                    if not char or not char:FindFirstChild("dino") then return end

                    local root = entitylib.character.RootPart
                    if not root or not isnetworkowner(root) then return end

                    local velo = getSpeed()
                    local moveDirection = entitylib.character.Humanoid.MoveDirection
                    local destination = (moveDirection * math.max(SpeedValue.Value - velo, 0) * dt)
                    root.CFrame += destination
                    root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
                end))

                -- InvisDino (local transparency)
                if InvisDino.Enabled then
                    DinoSpeed:Clean(runService.RenderStepped:Connect(function()
                        local char = lplr.Character
                        if not char then return end
                        local dino = char:FindFirstChild("dino")
                        if not dino then return end
                        for _, obj in ipairs(dino:GetDescendants()) do
                            if obj:IsA("BasePart") then
                                obj.LocalTransparencyModifier = 1
                            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                                obj.LocalTransparencyModifier = 1
                            end
                        end
                    end))
                end
            end
        end,
        Tooltip = 'Speed hack while mounted on dino\nUses bedwars CFrame movement method'
    })

    SpeedValue = DinoSpeed:CreateSlider({
        Name = 'Speed',
        Min = 0,
        Max = 45,
        Default = 45,
        Suffix = function(val)
            return val == 1 and 'stud' or 'studs'
        end
    })

    InvisDino = DinoSpeed:CreateToggle({
        Name = 'InvisDino',
        Tooltip = 'Makes the dino model invisible locally',
        Function = function()
            if DinoSpeed.Enabled then
                DinoSpeed:Toggle()
                DinoSpeed:Toggle()
            end
        end
    })
end)

run(function()
    local ZephyrSpeed
    local Speed1, Speed2, Speed3, Speed4, Speed5
    local lastNotifyTick = 0

    local function getWindWalkerStack()
        local ok, text = pcall(function()
                        local gui = lplr:FindFirstChild('PlayerGui')
            local hud = gui and gui:FindFirstChild('StatusEffectHudScreen')
            hud = hud and hud:FindFirstChild('StatusEffectHud')
            local eff = hud and hud:FindFirstChild('WindWalkerEffect')
            local stack = eff and eff:FindFirstChild('EffectStack')
            return stack and stack.Text
        end)
        if not ok or not text then
            return nil
        end
        return tonumber(text)
    end

    ZephyrSpeed = resolveCategory("Kits", "Kit", "Utility"):CreateModule({
        Name = 'ZephyrSpeed',
        Function = function(callback)
            if callback then
                ZephyrSpeed:Clean(runService.PreSimulation:Connect(function(dt)
                    if not entitylib.isAlive or not (type(isnetworkowner) ~= 'function' or isnetworkowner(entitylib.character.RootPart)) then return end

                    local stack = getWindWalkerStack()

                    if stack == nil then
                        if tick() - lastNotifyTick > 5 then
                            lastNotifyTick = tick()
                            notif('ZephyrSpeed', 'UseZephyrKit', 5, 'alert')
                        end
                        return
                    end

                    if stack == 0 then return end

                    local speedValue
                    if stack == 1 then speedValue = Speed1.Value
                    elseif stack == 2 then speedValue = Speed2.Value
                    elseif stack == 3 then speedValue = Speed3.Value
                    elseif stack == 4 then speedValue = Speed4.Value
                    elseif stack >= 5 then speedValue = Speed5.Value
                    else return end

                    if speedValue <= 0 then return end

                    local root, velo = entitylib.character.RootPart, getSpeed()
                    local moveDirection = entitylib.character.Humanoid.MoveDirection
                    local destination = (moveDirection * math.max(speedValue - velo, 0) * dt)
                    root.CFrame += destination
                    root.AssemblyLinearVelocity = (moveDirection * velo) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
                end))
            end
        end,
        Tooltip = 'Speed based on WindWalker stack count\nRequires Zephyr kit'
    })

    Speed1 = ZephyrSpeed:CreateSlider({
        Name = 'Stack 1 Speed',
        Min = 0,
        Max = 50,
        Default = 24,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    Speed2 = ZephyrSpeed:CreateSlider({
        Name = 'Stack 2 Speed',
        Min = 0,
        Max = 50,
        Default = 24,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    Speed3 = ZephyrSpeed:CreateSlider({
        Name = 'Stack 3 Speed',
        Min = 0,
        Max = 50,
        Default = 24,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    Speed4 = ZephyrSpeed:CreateSlider({
        Name = 'Stack 4 Speed',
        Min = 0,
        Max = 50,
        Default = 24,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
    Speed5 = ZephyrSpeed:CreateSlider({
        Name = 'Stack 5 Speed',
        Min = 0,
        Max = 50,
        Default = 50,
        Suffix = function(val) return val == 1 and 'stud' or 'studs' end
    })
end)

print("is that roblox yuzu")

-- ============================================================
-- FALSEBAN v3 : client side only / サーバー送信ゼロ
-- ============================================================
run(function()
	local FalseBan
	local PlayerList, NameBox, Method, Engine
	local FlyHeight, FlySpeed, FlyBob, SpinSpeed, SpinTilt
	local AnimMode, AnimSpeed, Notify, Debug

	local attached, thread = false, nil
	local joints, tracks = {}, {}
	local targetPlr, targetChar, targetRoot, targetHum
	local baseY, phase, spin, lastAnimId, nextAnim = nil, 0, 0, nil, 0
	local selected, status = 'Nearest', 'idle'

	local ANIMS = {
		Cheer = 'rbxassetid://507770677',
		Wave = 'rbxassetid://507770239',
		Point = 'rbxassetid://507770453',
		Dance = 'rbxassetid://507771019',
		Dance2 = 'rbxassetid://507776043',
		Dance3 = 'rbxassetid://507777268',
		Laugh = 'rbxassetid://507770818',
		Zombie = 'rbxassetid://616158929',
		Ninja = 'rbxassetid://656117400',
		Robot = 'rbxassetid://616088211',
		Knight = 'rbxassetid://657595757',
		Astronaut = 'rbxassetid://891621366'
	}
	local animPool = {}
	for k in pairs(ANIMS) do animPool[#animPool + 1] = k end
	table.sort(animPool)
	local animNames = {'Random'}
	for _, k in animPool do animNames[#animNames + 1] = k end

	-- ---------- 生成時コールバック対策の安全ヘルパー ----------
	local function val(o, d)
		if type(o) ~= 'table' then return d end
		local v = o.Value
		if v == nil then return d end
		return v
	end
	local function num(o, d)
		local v = val(o, d)
		if type(v) == 'number' then return v end
		return d
	end
	local function str(o, d)
		local v = val(o, d)
		if type(v) == 'string' then return v end
		return d
	end
	local function isOn(o)
		return type(o) == 'table' and o.Enabled == true
	end
	local function show(o, v)
		if o and o.Object then
			pcall(function() o.Object.Visible = v end)
		end
	end
	local function log(msg)
		status = msg
		if isOn(Debug) then notif('FalseBan', msg, 5, 'warning') end
	end
	local function size(t)
		local n = 0
		for _ in pairs(t) do n = n + 1 end
		return n
	end

	-- ---------- ターゲット解決 ----------
	local function playerNames()
		local t = {}
		for _, v in playersService:GetPlayers() do
			if v ~= lplr then t[#t + 1] = v.Name end
		end
		table.sort(t)
		return t
	end
	local function targetList()
		local t = {'Nearest'}
		for _, v in playerNames() do t[#t + 1] = v end
		return t
	end
	local function findPlayer(name)
		if type(name) ~= 'string' then return nil end
		name = name:lower():gsub('^%s+', ''):gsub('%s+$', '')
		if name == '' then return nil end
		for _, v in playersService:GetPlayers() do
			if v ~= lplr and (v.Name:lower() == name or v.DisplayName:lower() == name) then return v end
		end
		for _, v in playersService:GetPlayers() do
			if v ~= lplr and (v.Name:lower():find(name, 1, true) == 1 or v.DisplayName:lower():find(name, 1, true) == 1) then return v end
		end
		return nil
	end
	local function nearestPlayer()
		local mine = entitylib.isAlive and entitylib.character and entitylib.character.RootPart
		local origin = mine and mine.Position or gameCamera.CFrame.Position
		local best, mag = nil, math.huge
		for _, v in playersService:GetPlayers() do
			if v ~= lplr then
				local c = v.Character
				local r = c and c:FindFirstChild('HumanoidRootPart')
				if r then
					local d = (r.Position - origin).Magnitude
					if d < mag then best, mag = v, d end
				end
			end
		end
		return best
	end
	local function resolveTarget()
		local manual = val(NameBox, '')
		if type(manual) == 'string' and manual:gsub('%s', '') ~= '' then
			local p = findPlayer(manual)
			if p then return p end
		end
		if type(selected) == 'string' and selected ~= '' and selected ~= 'Nearest' then
			local p = findPlayer(selected)
			if p then return p end
		end
		return nearestPlayer()
	end

	-- ---------- アタッチ / デタッチ ----------
	local function restore()
		for j, c0 in pairs(joints) do
			pcall(function()
				if j.Parent then j.C0 = c0 end
			end)
		end
		for _, t in pairs(tracks) do pcall(function() t:Stop(0.1) end) end
		table.clear(joints)
		table.clear(tracks)
	end
	local function detach()
		attached = false
		restore()
		targetPlr, targetChar, targetRoot, targetHum = nil, nil, nil, nil
		baseY, phase, spin, lastAnimId, nextAnim = nil, 0, 0, nil, 0
	end
	local function attach(plr, char, root, hum)
		detach()
		targetPlr, targetChar, targetRoot, targetHum = plr, char, root, hum
		local n = 0
		for _, v in char:GetDescendants() do
			if (v:IsA('Motor6D') or v:IsA('Weld')) and v.Part0 and v.Part1 then
				joints[v] = v.C0
				if v.Part0 == root then n = n + 1 end
			end
		end
		baseY = root.Position.Y
		attached = true
		log(plr.Name .. ' / ' .. str(Method, 'Fly') .. ' / root joints ' .. n)
	end
	local function apply(cf)
		if not (targetRoot and targetRoot.Parent) then return end
		if str(Engine, 'Joints') == 'Root' then
			targetRoot.CFrame = cf
			return
		end
		local delta = cf * targetRoot.CFrame:Inverse()
		local n = 0
		for j, c0 in pairs(joints) do
			if j.Parent and j.Part0 == targetRoot then
				j.C0 = delta * c0
				n = n + 1
			end
		end
		if n == 0 then targetRoot.CFrame = cf end
	end
	local function render(dt)
		if not attached or not (targetRoot and targetRoot.Parent) then return end
		local mode = str(Method, 'Fly')
		if mode == 'Fly' then
			phase = phase + dt * num(FlySpeed, 2)
			spin = spin + dt * 0.6
			local p = targetRoot.Position
			local y = (baseY or p.Y) + num(FlyHeight, 25) + math.sin(phase) * num(FlyBob, 3)
			apply(CFrame.new(p.X, y, p.Z) * CFrame.Angles(math.rad(math.sin(phase * 0.7) * 6), spin, math.rad(math.cos(phase * 0.5) * 6)))
		elseif mode == 'SpinBot' then
			spin = spin + math.rad(num(SpinSpeed, 900)) * dt
			apply(CFrame.new(targetRoot.Position) * CFrame.Angles(math.rad(num(SpinTilt, 0)), spin, 0))
		end
	end

	-- ---------- Animation ----------
	local function playAnim(id)
		if not (targetHum and targetHum.Parent) then return end
		local animator = targetHum:FindFirstChildOfClass('Animator')
		if not animator then
			local ok = pcall(function()
				animator = Instance.new('Animator')
				animator.Parent = targetHum
			end)
			if not ok then return end
		end
		for _, t in pairs(tracks) do pcall(function() t:Stop(0.1) end) end
		table.clear(tracks)
		local anim = Instance.new('Animation')
		anim.AnimationId = id
		local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
		anim:Destroy()
		if not ok or not track then
			log('anim load failed ' .. id)
			return
		end
		pcall(function()
			track.Priority = Enum.AnimationPriority.Action4
			track.Looped = true
			track:Play(0.15)
			track:AdjustSpeed(num(AnimSpeed, 1))
		end)
		tracks[#tracks + 1] = track
	end
	local function animTick()
		if str(Method, 'Fly') ~= 'Animation' then
			if #tracks > 0 then
				for _, t in pairs(tracks) do pcall(function() t:Stop(0.1) end) end
				table.clear(tracks)
				lastAnimId = nil
			end
			return
		end
		if not (attached and targetHum and targetHum.Parent) then return end
		if #tracks == 0 then lastAnimId = nil end
		local pick = str(AnimMode, 'Dance')
		local id
		if pick == 'Random' then
			if lastAnimId and tick() < nextAnim then
				id = lastAnimId
			else
				id = ANIMS[animPool[math.random(1, #animPool)]]
				nextAnim = tick() + 3
			end
		else
			id = ANIMS[pick]
		end
		if id and id ~= lastAnimId then
			lastAnimId = id
			playAnim(id)
		end
		for _, t in pairs(tracks) do pcall(function() t:AdjustSpeed(num(AnimSpeed, 1)) end) end
	end

	-- ---------- 監視ループ（キャラ未生成でもOFFにならない / 自動追従） ----------
	local function supervisor()
		while isOn(FalseBan) do
			local plr = resolveTarget()
			local char = plr and plr.Character
			local root = char and (char:FindFirstChild('HumanoidRootPart') or char.PrimaryPart)
			local hum = char and char:FindFirstChildOfClass('Humanoid')
			if root and root.Parent then
				if not attached or plr ~= targetPlr or char ~= targetChar or root ~= targetRoot then
					attach(plr, char, root, hum)
				end
			elseif attached then
				detach()
				log('target lost')
			end
			animTick()
			task.wait(0.2)
		end
		detach()
	end

	local function syncVisibility(v)
		show(FlyHeight, v == 'Fly')
		show(FlySpeed, v == 'Fly')
		show(FlyBob, v == 'Fly')
		show(SpinSpeed, v == 'SpinBot')
		show(SpinTilt, v == 'SpinBot')
		show(AnimMode, v == 'Animation')
		show(AnimSpeed, v == 'Animation')
	end

	FalseBan = resolveCategory('Blatant', 'Render', 'Utility'):CreateModule({
		Name = 'FalseBan',
		Function = function(callback)
			if callback then
				FalseBan:Clean(runService.RenderStepped:Connect(render))
				thread = task.spawn(supervisor)
				FalseBan:Clean(function()
					if thread then pcall(task.cancel, thread) thread = nil end
					detach()
				end)
			end
		end,
		Tooltip = 'Client side only. The selected player looks like they are cheating on YOUR screen. Nothing is sent to the server.'
	})

	PlayerList = FalseBan:CreateDropdown({
		Name = 'Player',
		List = targetList(),
		Default = 'Nearest',
		Function = function(v)
			selected = v
			detach()
		end
	})
	NameBox = FalseBan:CreateTextBox({
		Name = 'Player name',
		Placeholder = 'type a name (overrides list)',
		Default = '',
		Function = function() detach() end
	})
	Method = FalseBan:CreateDropdown({
		Name = 'FalseBanMethod',
		List = {'Fly', 'SpinBot', 'Animation'},
		Default = 'Fly',
		Function = function(v)
			syncVisibility(v)
			lastAnimId, nextAnim = nil, 0
			baseY = targetRoot and targetRoot.Position.Y or nil
		end
	})
	Engine = FalseBan:CreateDropdown({
		Name = 'Engine',
		List = {'Joints', 'Root'},
		Default = 'Joints',
		Function = function() detach() end,
		Tooltip = 'Joints - moves the body through Motor6D, restores cleanly. Root - moves their HumanoidRootPart, use this if Joints looks dead'
	})
	FlyHeight = FalseBan:CreateSlider({Name = 'Fly Height', Min = 0, Max = 150, Default = 25, Darker = true,
		Function = function() baseY = targetRoot and targetRoot.Position.Y or nil end})
	FlySpeed = FalseBan:CreateSlider({Name = 'Fly Bob Speed', Min = 0, Max = 10, Default = 2, Decimal = 10, Darker = true})
	FlyBob = FalseBan:CreateSlider({Name = 'Fly Bob Amount', Min = 0, Max = 20, Default = 3, Decimal = 10, Darker = true})
	SpinSpeed = FalseBan:CreateSlider({Name = 'Spin Speed', Min = 0, Max = 3000, Default = 900, Darker = true, Visible = false, Suffix = 'deg/s'})
	SpinTilt = FalseBan:CreateSlider({Name = 'Spin Tilt', Min = -90, Max = 90, Default = 0, Darker = true, Visible = false, Suffix = 'deg'})
	AnimMode = FalseBan:CreateDropdown({Name = 'Animation', List = animNames, Default = 'Dance', Darker = true, Visible = false,
		Function = function() lastAnimId, nextAnim = nil, 0 end})
	AnimSpeed = FalseBan:CreateSlider({Name = 'Animation Speed', Min = 0.1, Max = 5, Default = 1, Decimal = 10, Darker = true, Visible = false})
	Notify = FalseBan:CreateToggle({Name = 'Notify', Default = true})
	Debug = FalseBan:CreateToggle({Name = 'Debug log'})
	FalseBan:CreateButton({Name = 'Refresh player list', Function = function()
		local n = targetList()
		pcall(function() PlayerList.List = n end)
		pcall(function() PlayerList:RefreshList(n) end)
		pcall(function() PlayerList:UpdateList(n) end)
		pcall(function() PlayerList:Refresh(n) end)
		notif('FalseBan', 'players: ' .. (#n - 1), 4)
	end})
	FalseBan:CreateButton({Name = 'Status', Function = function()
		notif('FalseBan', 'on=' .. tostring(isOn(FalseBan)) .. ' attached=' .. tostring(attached)
			.. ' target=' .. (targetPlr and targetPlr.Name or 'none')
			.. ' mode=' .. str(Method, 'Fly') .. ' engine=' .. str(Engine, 'Joints')
			.. ' joints=' .. size(joints) .. ' tracks=' .. #tracks .. ' | ' .. status, 10)
	end})

	syncVisibility(str(Method, 'Fly'))
end)

run(function()
local AntiFalseBan
local lastRootCF = nil
local safeguardActive = false

AntiFalseBan = resolveCategory('Utility', 'Blatant', 'Render'):CreateModule({
Name = 'AntiFalseBan',
Function = function(callback)
if callback then
safeguardActive = true
lastRootCF = entitylib.isAlive and entitylib.character.RootPart.CFrame or nil
AntiFalseBan:Clean(runService.RenderStepped:Connect(function()
if not safeguardActive or not entitylib.isAlive or not entitylib.character.Character then return end
local root = entitylib.character.RootPart
if root and lastRootCF then
local dist = (root.CFrame.Position - lastRootCF.Position).Magnitude
if dist > 40 then
root.CFrame = lastRootCF
end
end
if root then lastRootCF = root.CFrame end
end))
AntiFalseBan:Clean(entitylib.Events.LocalAdded:Connect(function()
task.wait(0.5)
lastRootCF = entitylib.character and entitylib.character.RootPart.CFrame or nil
end))
else
safeguardActive = false
lastRootCF = nil
end
end,
Tooltip = 'Safeguard: Reverts your RootPart CFrame if a local script tries to hijack it.'
})
end)

run(function()
	local AutoGingerbread
	local Range, Delay, PlaceDelay
	local Break, Place, Jump, Switch, OwnOnly, SuccessfulOnly, KitCheck
	local Old, Hooked
	local NextPlace = 0

	-- CATVAPE の CanPlace() 相当（HIYOKOVAPE に存在しないので自作）
	local function canPlaceNow()
		local placer = bedwars.BlockPlacementController
		if placer and placer.disabled then return false end
		local casting = lplr:GetAttribute('IsCasting')
		if casting and casting ~= 0 and casting ~= '' and casting ~= false then return false end
		if lplr:GetAttribute('DenyBlockPlace') then return false end
		return true
	end

	local function placeCPS()
		local sc = bedwars.SharedConstants
		local cps = sc and sc.BLOCK_PLACE_CPS
		if type(cps) ~= 'number' or cps <= 0 then cps = 12 end
		return cps
	end

	local function kitOk()
		return (not KitCheck.Enabled) or store.hasKit('gingerbread_man')
	end

	AutoGingerbread = resolveCategory('Kits', 'Kit', 'Utility'):CreateModule({
		Name = 'AutoGingerbreadMan',
		Function = function(callback)
			if callback then
				NextPlace = 0

				AutoGingerbread:Clean(runService.Heartbeat:Connect(function()
					if not Place.Enabled then return end
					if not entitylib.isAlive then return end
					if not kitOk() then return end
					if tick() < NextPlace then return end
					if not getItem('gumdrop_bounce_pad') then return end
					if not canPlaceNow() then return end

					local char = entitylib.character
					local pos = roundPos(char.RootPart.Position - Vector3.new(0, char.HipHeight + 1.5, 0))
					if getPlacedBlock(pos) then return end

					NextPlace = tick() + math.max(PlaceDelay.Value, 1 / placeCPS())
					pcall(bedwars.placeBlock, pos, 'gumdrop_bounce_pad')
				end))

				Hooked = false
				local session = {}
				AutoGingerbread.Session = session

				task.spawn(function()
					local deadline = os.clock() + 60
					while AutoGingerbread.Enabled and AutoGingerbread.Session == session do
						local ctrl = bedwars.LaunchPadController
						if ctrl and type(ctrl.attemptLaunch) == 'function' then
							Old = ctrl.attemptLaunch
							Hooked = ctrl

							ctrl.attemptLaunch = function(self, block, ...)
								local lastLaunch = self and self.lastLaunch or 0
								local ok, a, b, c = pcall(Old, self, block, ...)
								if not ok then return nil end

								local launched = (not SuccessfulOnly.Enabled)
									or (self and self.lastLaunch and self.lastLaunch ~= lastLaunch)

								if launched then
									if Break.Enabled and entitylib.isAlive and kitOk()
										and typeof(block) == 'Instance' and block:IsA('BasePart')
										and (not OwnOnly.Enabled or block:GetAttribute('PlacedByUserId') == lplr.UserId)
										and (block.Position - entitylib.character.RootPart.Position).Magnitude <= Range.Value then

										task.delay(Delay.Value, function()
											if not AutoGingerbread.Enabled then return end
											if not block.Parent then return end
											if Switch.Enabled then
												pcall(function()
													local meta = itemMeta(block.Name)
													local breakType = meta and meta.block and meta.block.breakType
													local tool = (breakType and store.tools[breakType]) or store.tools.sword
													if not tool then return end
													local slot = getHotbar(tool.tool)
													if slot then
														hotbarSwitch(slot)
													else
														switchItem(tool.tool)
													end
												end)
											end
											pcall(bedwars.breakBlock, block, false, nil, nil, Switch.Enabled)
										end)
									end

									if Jump.Enabled and entitylib.isAlive and kitOk() then
										pcall(function()
											entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
										end)
									end
								end

								return a, b, c
							end
							break
						end
						if os.clock() > deadline then break end
						task.wait(0.25)
					end
				end)

				AutoGingerbread:Clean(function()
					if Hooked and Old then
						pcall(function() Hooked.attemptLaunch = Old end)
					end
					Hooked, Old = nil, nil
				end)
			else
				AutoGingerbread.Session = nil
				if Hooked and Old then
					pcall(function() Hooked.attemptLaunch = Old end)
				end
				Hooked, Old = nil, nil
			end
		end,
		Tooltip = 'Automatically handles Gingerbread Man launch pads.'
	})

	Place = AutoGingerbread:CreateToggle({
		Name = 'Place pads',
		Function = function(callback)
			if PlaceDelay and PlaceDelay.Object then
				PlaceDelay.Object.Visible = callback
			end
		end,
		Default = true,
		Tooltip = 'Drops a bounce pad into the cell below you whenever it is empty, so a jump lands you straight back onto one'
	})

	PlaceDelay = AutoGingerbread:CreateSlider({
		Name = 'Place delay',
		Min = 0, Max = 1, Default = 0, Decimal = 100, Darker = true,
		Suffix = function(val) return val == 1 and 'sec' or 'secs' end
	})

	Break = AutoGingerbread:CreateToggle({
		Name = 'Break launch pad',
		Function = function(callback)
			if Range then
				Range.Object.Visible = callback
				Delay.Object.Visible = callback
				Switch.Object.Visible = callback
				OwnOnly.Object.Visible = callback
			end
		end,
		Default = true
	})

	Jump = AutoGingerbread:CreateToggle({Name = 'Jump after launch'})
	Switch = AutoGingerbread:CreateToggle({Name = 'Legit switch', Darker = true})
	OwnOnly = AutoGingerbread:CreateToggle({Name = 'Own pads only', Default = true, Darker = true})
	SuccessfulOnly = AutoGingerbread:CreateToggle({Name = 'Successful launch only', Default = true})

	Range = AutoGingerbread:CreateSlider({
		Name = 'Range', Min = 1, Max = 30, Default = 30, Darker = true,
		Suffix = function(val) return val <= 1 and 'stud' or 'studs' end
	})

	Delay = AutoGingerbread:CreateSlider({
		Name = 'Break delay', Min = 0, Max = 1, Default = 0.05, Decimal = 100, Darker = true,
		Suffix = function(val) return val == 1 and 'sec' or 'secs' end
	})

	KitCheck = AutoGingerbread:CreateToggle({
		Name = 'Kit check', Default = true,
		Tooltip = 'Only runs while you are using the Gingerbread Man kit'
	})
end)

run(function()
	-- ============================================================
	-- HitregAdjuster : CATVAPE 完全移植 (HIYOKOVAPE)
	--   同期イベント / レート制限 / fury倍率 / swordtiming を自前で解決
	-- ============================================================
	local RS = replicatedStorage

	-- ---- 安全 require ----
	local function req(fn)
		local ok, res = pcall(fn)
		if ok then return res end
		return nil
	end

	-- ---- SwordSwing SyncEvent (CATVAPE: bedwars.SyncEvents.SwordSwing) ----
	local SyncEvents = bedwars.ClientSyncEvents
	if not (SyncEvents and SyncEvents.SwordSwing) then
		SyncEvents = req(function()
			return require(lplr.PlayerScripts.TS['client-sync-events']).ClientSyncEvents
		end)
	end
	local SwordSwingEvent = SyncEvents and SyncEvents.SwordSwing
	if not SwordSwingEvent then
		notif('HitregAdjuster', 'SwordSwing sync event missing', 8, 'alert')
		return
	end

	-- ---- StatusEffectUtil ----
	local StatusEffectUtil = bedwars.StatusEffectUtil or req(function()
		return require(RS.TS['status-effect']['status-effect-util']).StatusEffectUtil
	end)

	-- ---- fury potion 倍率 (CATVAPE: BlackMarketeerBalance) ----
	local BlackMarketeerBalance = bedwars.BlackMarketeerBalance or req(function()
		return require(RS.TS.balance['black-marketeer-balance']).BlackMarketeerBalance
	end)
	local FuryMultiplier = (BlackMarketeerBalance and BlackMarketeerBalance.FURY_POTION_ATTACK_SPEED_MULTIPLIER) or 1.35
	local FuryScale = 1 - (FuryMultiplier - 1)

	-- ---- 本物のレート制限 (HIYOKOVAPEのHandlerは300固定なので使わない) ----
	local function readRateLimit()
		local Remotes = req(function() return require(RS.TS.remotes).default end)
		local Client = Remotes and Remotes.Client
		if not Client then return nil end
		local gm = getrawmetatable(Client)
		local getter = gm and rawget(gm, '__index')
		getter = (type(getter) == 'table' and rawget(getter, 'Get')) or rawget(Client, 'Get')
		if type(getter) ~= 'function' then return nil end
		local ok, up = pcall(debug.getupvalue, getter, 1)
		if not ok or type(up) ~= 'table' then return nil end
		local construct = next(up)
		if type(construct) ~= 'table' then return nil end
		local middleware = construct.globalMiddleware
		middleware = type(middleware) == 'table' and middleware[2] or nil
		if type(middleware) ~= 'function' then return nil end
		local ok2, global = pcall(debug.getupvalue, middleware, 1)
		global = ok2 and global or nil
		if type(global) ~= 'table' then return nil end
		local v = global['SwordHit']
		if type(v) == 'number' and v > 0 then return v end
		local defs = construct[1]
		local def = type(defs) == 'table' and defs['SwordHit'] or nil
		local server = def and def.ServerMiddleware
		if type(server) == 'table' and type(debug.getupvalues) == 'function' then
			for _, fn in server do
				if type(fn) == 'function' then
					local ok3, ups = pcall(debug.getupvalues, fn)
					if ok3 and type(ups) == 'table' and #ups >= 6 and tostring(ups[6]):find('Request limit') then
						if type(ups[3]) == 'number' and ups[3] > 0 then return ups[3] end
					end
				end
			end
		end
		return nil
	end

	local HitBudget = 0.2
	task.spawn(function()
		local ok, limit = pcall(readRateLimit)
		if ok and type(limit) == 'number' and limit > 0 then
			HitBudget = 60 / limit
		end
	end)

	-- ---- swordtiming (libraries/swordtiming.lua 相当) ----
	local SwordTiming = {
		HighSpacing = 10 / 34,
		SafeSpacing = 10 / 33,
		WeaponMargin = 0.03,
		WeaponSpacing = {[0.21] = 0.229, [0.25] = 0.249, [0.35] = 0.345, [0.4] = 0.341, [0.6] = 0.63}
	}
	function SwordTiming.Calculate(speed, fury, high, budget, hitsPer10)
		speed = speed or 0.3
		fury = fury or 1
		budget = budget or 0.2
		local stock = math.abs(speed - 0.3) < 0.0001
		local spacing
		if stock then
			spacing = high and SwordTiming.HighSpacing or SwordTiming.SafeSpacing
			if high and type(hitsPer10) == 'number' and hitsPer10 > 0 then
				spacing = 10 / hitsPer10
			end
		else
			spacing = SwordTiming.WeaponSpacing[speed] or (speed + SwordTiming.WeaponMargin)
		end
		spacing = spacing * fury
		local cooldown = math.max((speed * fury) - ((0.017999999225139618 / 10) + 0.013412), 0)
		return math.max(spacing, budget), fury, spacing, cooldown, stock
	end

	-- ---- 本体 (CATVAPE と同一) ----
	local HitregAdjuster
	local Hitreg
	local SwordSpeed, SwingSpeed, SwingRestore, SwingStamp
	local Hold = 0

	HitregAdjuster = vape.Categories.Combat:CreateModule({
		Name = 'HitregAdjuster',
		Function = function(callback)
			if callback then
				local LastSwing, Gap = 0, 0.3

				SwingSpeed = SwordSwingEvent:setPriority(150):connect(function(Event)
					SwordSpeed = Event.attackSpeed
					local Fury = (StatusEffectUtil and StatusEffectUtil:isActive(lplr.Character, 'fury_potion')) and FuryScale or 1
					if lplr.Character and lplr.Character:GetAttribute('StatusEffect_fury_potion') then
						Fury = FuryScale
					end
					local BaseSpeed = SwordSpeed / Fury
					local Meta = itemMeta(Event.swordType)
					local MetaSpeed = Meta and Meta.sword and Meta.sword.attackSpeed
					if MetaSpeed and math.abs(BaseSpeed - MetaSpeed) < 0.000001 then
						BaseSpeed = MetaSpeed
					end
					local Spacing, _, _, Cooldown = SwordTiming.Calculate(BaseSpeed, Fury, Hitreg.Value >= 35, HitBudget, Hitreg.Value)
					Event.attackSpeed = math.max(Spacing, Cooldown)
					Gap = Event.attackSpeed
				end)

				SwingRestore = SwordSwingEvent:setPriority(300):connect(function(Event)
					Event.attackSpeed = SwordSpeed
				end)

				SwingStamp = SwordSwingEvent:setPriority(500):connect(function(Event)
					if not Event:isCancelled() then
						LastSwing = os.clock()
					end
				end)

				local OldHold = bedwars.SwordController:isHoldAutoSwingDisabled()
				bedwars.SwordController:disableHoldAutoSwing()

				HitregAdjuster:Clean(inputService.InputBegan:Connect(function(Input)
					local Controller = bedwars.KeybindLoadController
					local Keybinds = Controller and typeof(Controller.getKeybinds) == 'function' and Controller:getKeybinds()
					local Attack = Keybinds and Keybinds.gamepad and Keybinds.gamepad.controlActions.Attack
					if Input.UserInputType ~= Enum.UserInputType.Gamepad1 or Input.KeyCode ~= (typeof(Attack) == 'EnumItem' and Attack or Enum.KeyCode.ButtonR2) then
						return
					end
					Hold += 1
					local Current = Hold
					task.spawn(function()
						repeat
							if os.clock() - LastSwing >= Gap and store.hand.toolType == 'sword' and not bedwars.SwordController.disableSwingState then
								bedwars.SwordController:swingSwordAtMouse()
							end
							runService.Heartbeat:Wait()
						until Hold ~= Current or not inputService:IsGamepadButtonDown(Input.UserInputType, Input.KeyCode)
					end)
				end))

				HitregAdjuster:Clean(function()
					SwingSpeed:Destroy()
					SwingRestore:Destroy()
					SwingStamp:Destroy()
					Hold += 1
					if not OldHold then
						bedwars.SwordController:enableHoldAutoSwing()
					end
				end)
			end
		end,
		Tooltip = 'Swaps the games attack cooldown for a hit count of your own'
	})

	Hitreg = HitregAdjuster:CreateSlider({
		Name = 'Hitreg',
		Min = 1,
		Max = 36,
		Default = 35,
		Suffix = function(val)
			return val == 1 and 'hit / 10s' or 'hits / 10s'
		end,
		Tooltip = 'Spacing your manual and autoclicker hits fire at, 35 is the killaura spacing (fury potion still speeds it up)'
	})
end)

run(function()
	local NineTzESP
	local ScreenGui
	local CollectCount = 0 -- 途中経過を保持するための変数（モジュール外のスコープに近い扱い）
	local MAX_COLLECT = 10
	local ActiveLabels = {} -- 現在表示中のラベル管理用
	
	-- UI生成関数
	local function CreateLabel()
		if not ScreenGui or not ScreenGui.Parent then return end
		
		local label = Instance.new("TextButton")
		label.Name = "9tz_Target"
		label.Size = UDim2.fromOffset(40, 40)
		-- 画面端すぎず、かつランダムな位置に配置
		label.Position = UDim2.fromScale(
			math.random(5, 95) / 100, 
			math.random(10, 90) / 100
		)
		label.BackgroundTransparency = 1
		label.Text = "9tz"
		label.Font = Enum.Font.GothamBlack
		label.TextSize = 24
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextTransparency = 0.7 -- 隠れてる感を出すため薄く
		label.ZIndex = 100
		label.AutoButtonColor = false
		label.Parent = ScreenGui
		
		-- タップ時の処理
		label.MouseButton1Click:Connect(function()
			if label.Text == "9tz" then
				label.Text = "Collect!"
				label.TextColor3 = Color3.fromRGB(85, 255, 127)
				label.TextTransparency = 0
				label.Active = false -- 連打防止
				
				CollectCount += 1
				
				-- 演出後に削除
				task.delay(0.5, function()
					if label and label.Parent then
						label:Destroy()
					end
				end)
				
				-- 勝利判定
				if CollectCount >= MAX_COLLECT then
					-- 勝利画面作成
					local winFrame = Instance.new("Frame")
					winFrame.Size = UDim2.fromScale(1, 1)
					winFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					winFrame.BackgroundTransparency = 0.3
					winFrame.ZIndex = 200
					winFrame.Parent = ScreenGui
					
					local winLabel = Instance.new("TextLabel")
					winLabel.Size = UDim2.fromScale(1, 0.2)
					winLabel.Position = UDim2.fromScale(0, 0.4)
					winLabel.BackgroundTransparency = 1
					winLabel.Text = "VICTORY\n10/10 Collected"
					winLabel.Font = Enum.Font.GothamBold
					winLabel.TextSize = 48
					winLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
					winLabel.TextStrokeTransparency = 0.5
					winLabel.ZIndex = 201
					winLabel.Parent = winFrame
					
					-- 自動オフ＆片付け
					task.delay(3, function()
						if NineTzESP and NineTzESP.Enabled then
							NineTzESP:Toggle()
						end
					end)
				else
					-- 次のターゲットを補充（常に1つだけ表示させる場合）
					task.delay(0.6, function()
						if NineTzESP and NineTzESP.Enabled and CollectCount < MAX_COLLECT then
							CreateLabel()
						end
					end)
				end
			end
		end)
		
		table.insert(ActiveLabels, label)
	end
	
	-- クリーンアップ関数
	local function CleanupLabels()
		for _, v in ipairs(ActiveLabels) do
			pcall(function() v:Destroy() end)
		end
		table.clear(ActiveLabels)
	end

	NineTzESP = vape.Categories.Render:CreateModule({
		Name = "9tzESP",
		Function = function(callback)
			if callback then
				-- ScreenGui作成（再利用または新規）
				if not ScreenGui then
					ScreenGui = Instance.new("ScreenGui")
					ScreenGui.Name = "9tzESP_GUI"
					ScreenGui.ResetOnSpawn = false -- リスポーンしても消えない
					ScreenGui.IgnoreGuiInset = true
					ScreenGui.DisplayOrder = 999
					ScreenGui.Parent = lplr:WaitForChild("PlayerGui")
				end
				ScreenGui.Enabled = true
				
				-- 勝利済みならリセットするか、続行するか（今回は途中再開仕様なのでリセットしない）
				-- もし前回のセッションで勝利してたらカウントリセットしたい場合はここで判断
				
				-- ターゲット生成（まだ集まってない場合のみ）
				if CollectCount < MAX_COLLECT then
					-- 既存のラベルが残ってるか確認し、なければ生成
					local hasActive = false
					for _, v in ipairs(ActiveLabels) do
						if v and v.Parent and v.Active then hasActive = true break end
					end
					if not hasActive then
						CreateLabel()
					end
				end
			else
				-- OFF時：GUIは非表示にするが、CollectCountは維持する（途中再開のため）
				if ScreenGui then
					ScreenGui.Enabled = false
					-- ラベルは一旦全部消す（ON時に再生成するため）
					CleanupLabels()
				end
			end
		end,
		Tooltip = "Find and tap hidden '9tz' text. Collect 10 to win! (Progress saves on toggle)"
	})
	
	-- モジュール破棄時の完全クリーンアップ
	vape:Clean(function()
		CollectCount = 0
		CleanupLabels()
		if ScreenGui then
			ScreenGui:Destroy()
			ScreenGui = nil
		end
	end)
end)

run(function()
	local ProjectileAimbot
	local TargetPart
	local Targets
	local FOV
	local Range
	local OtherProjectiles
	local Blacklist
	local SortMethod
	local skidPAChargePercent
	local RandomHeadPercent
	local RandomTorsoPercent
	local DesirePAWorkMode
	local DesirePAHideCursor
	local DesirePACursorViewMode
	local DesirePACursorLimitBow
	local DesirePACursorShowGUI
	local cursorRenderConnection
	local lastGUIState = false
	local rayCheck = RaycastParams.new()
	rayCheck.FilterType = Enum.RaycastFilterType.Include
	local _rayMap = nil
	local function refreshRayCheck()
		local map = workspace:FindFirstChild('Map')
		if map ~= _rayMap or not map or not map.Parent then
			_rayMap = map
			if map and map.Parent then
				rayCheck.FilterDescendantsInstances = {map}
			else
				rayCheck.FilterType = Enum.RaycastFilterType.Exclude
				rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
				return
			end
			rayCheck.FilterType = Enum.RaycastFilterType.Include
		end
	end
	refreshRayCheck()
	local old
	local math_sqrt = math.sqrt
	local math_rad = math.rad
	local math_cos = math.cos
	local math_clamp = math.clamp
	local math_min = math.min
	local math_max = math.max
	local lockedRandomPart = nil
	local wasHovering = false
	local _paVelHistory = {}
	local CustomPredictions
	local PredictHorizontal
	local PredictVertical
	local PAFOVCircle
	local paFOVCircleDrawing = nil
	local AutoCharge
	local paFOVCircleConnection = nil

	local paFOVCircleDrawing = nil 
	local paFOVCircleConnection = nil

	local function runPAFOVCircle(call)
		if paFOVCircleConnection then
			paFOVCircleConnection:Disconnect()
			paFOVCircleConnection = nil
		end
		if paFOVCircleDrawing then
			paFOVCircleDrawing:Destroy()
			paFOVCircleDrawing = nil
		end
		if not call then return end

		paFOVCircleDrawing = Instance.new('Frame')
		paFOVCircleDrawing.Name = 'PAFOVCircle'
		paFOVCircleDrawing.BackgroundTransparency = 1
		paFOVCircleDrawing.AnchorPoint = Vector2.new(0.5, 0.5)
		paFOVCircleDrawing.Visible = false
		local stroke = Instance.new('UIStroke')
		stroke.Thickness = 1
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Parent = paFOVCircleDrawing
		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = paFOVCircleDrawing
		paFOVCircleDrawing.Parent = vape.gui

		paFOVCircleConnection = runService.RenderStepped:Connect(function()
			if not paFOVCircleDrawing or not FOV or not FOV.Value then
				paFOVCircleDrawing.Visible = false
				return
			end

			local shouldShow = false
			if PAFOVCircle and PAFOVCircle.Enabled and ProjectileAimbot and ProjectileAimbot.Enabled then
				local tool = store.hand and store.hand.tool
				local itemType = tool and tool.Name or ""
				local itemMeta = bedwars.ItemMeta and bedwars.ItemMeta[itemType]
				if store.owlAiming or itemType == 'owl_orb' then
					shouldShow = true
				elseif itemMeta and itemMeta.projectileSource then
					local src = itemMeta.projectileSource
					local isArrow = src.ammoItemTypes and table.find(src.ammoItemTypes, 'arrow')
					local isHeadhunter = itemType:find('headhunter')
					if isArrow or isHeadhunter then
						shouldShow = true
					elseif OtherProjectiles and OtherProjectiles.Enabled then
						local projectileType = src.projectileType and (type(src.projectileType) == 'function' and src.projectileType('arrow') or src.projectileType) or ""
						local blacklisted = false
						for _, black in ipairs(Blacklist and Blacklist.ListEnabled or {}) do
							if tostring(projectileType):find(black) then
								blacklisted = true
								break
							end
						end
						if not blacklisted then
							shouldShow = true
						end
					end
				end
			end

			paFOVCircleDrawing.Visible = shouldShow

			if shouldShow then
				local mousePos
				if inputService.TouchEnabled then
					mousePos = gameCamera.ViewportSize / 2
				else
					local mp = inputService:GetMouseLocation()
					mousePos = Vector2.new(mp.X, mp.Y)
				end
				paFOVCircleDrawing.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
				paFOVCircleDrawing.Size = UDim2.fromOffset(FOV.Value * 2, FOV.Value * 2)
			end
		end)
	end

	local function hasBowEquipped()
		if not store.hand or not store.hand.toolType then return false end
		return store.hand.toolType == 'bow' or store.hand.toolType == 'crossbow'
	end

	local function shouldHideCursor()
		if not DesirePAHideCursor or not DesirePAHideCursor.Enabled then return false end
		if DesirePACursorShowGUI and DesirePACursorShowGUI.Enabled and isGUIOpen() then return false end
		if DesirePACursorLimitBow and DesirePACursorLimitBow.Enabled and not hasBowEquipped() then return false end
		local inFirstPerson = isFirstPerson()
		if DesirePACursorViewMode then
			if DesirePACursorViewMode.Value == 'First Person' then return inFirstPerson
			elseif DesirePACursorViewMode.Value == 'Third Person' then return not inFirstPerson
			end
		end
		return true
	end

	local function updateCursor()
		pcall(function() inputService.MouseIconEnabled = not shouldHideCursor() end)
	end

	local function checkGUIState()
		local currentGUIState = isGUIOpen()
		if lastGUIState ~= currentGUIState then
			updateCursor()
			lastGUIState = currentGUIState
		end
	end

	local paLockedTarget = nil
	local paLockTime = 0
	local paLeadStart = 0
	local paVelSmooth = setmetatable({}, {__mode = 'k'})

	local function paValidLock(originPos)
		local t = paLockedTarget
		if not t then return nil end
		if tick() - paLockTime > 0.4 then return nil end
		if not t.Character or not t.Character.Parent then return nil end
		if not t.RootPart or not t.RootPart.Parent then return nil end
		local hp = t.Humanoid and t.Humanoid.Health or t.Health
		if type(hp) == 'number' and hp <= 0 then return nil end
		if (t.RootPart.Position - originPos).Magnitude > Range.Value then return nil end
		local _, visible = gameCamera:WorldToViewportPoint(t.RootPart.Position)
		if not visible then return nil end
		return t
	end

	local function shouldPAWork()
		if not DesirePAWorkMode then return true end
		local inFirstPerson = isFirstPerson()
		if DesirePAWorkMode.Value == 'First Person' then return inFirstPerson
		elseif DesirePAWorkMode.Value == 'Third Person' then return not inFirstPerson
		end
		return true
	end

	local function isBlacklisted(projectileName)
		if not OtherProjectiles or not OtherProjectiles.Enabled then
			local isTurret = projectileName:find('turret') ~= nil or projectileName:find('vulcan') ~= nil
			return not projectileName:find('arrow') and not isTurret and not projectileName:find('owl')
		end
		for _, black in ipairs(Blacklist and Blacklist.ListEnabled or {}) do
			if projectileName:find(black) then
				return true
			end
		end
		return false
	end

	local function pickRandomPart(character)
		local roll = math.random(1, 100)
		local headChance = RandomHeadPercent.Value
		local torsoChance = RandomTorsoPercent.Value
		if roll <= headChance then
			return character:FindFirstChild('Head') or character:FindFirstChild('HumanoidRootPart')
		elseif roll <= headChance + torsoChance then
			return character:FindFirstChild('UpperTorso') or character:FindFirstChild('HumanoidRootPart')
		else
			return character:FindFirstChild('HumanoidRootPart')
		end
	end

	local function getClosestPart(character, mousePos)
		local parts = {
			'HumanoidRootPart', 'Head', 'LeftHand', 'RightHand',
			'LeftLowerArm', 'RightLowerArm', 'LeftUpperArm', 'RightUpperArm',
			'LeftFoot', 'RightFoot', 'LeftLowerLeg', 'RightLowerLeg',
			'LeftUpperLeg', 'RightUpperLeg', 'LowerTorso', 'UpperTorso'
		}
		local camera = gameCamera
		local rayOrigin = camera.CFrame.Position
		local rayDir = camera:ScreenPointToRay(mousePos.X, mousePos.Y, 0).Direction
		local bestAngle = math.huge
		local bestPart = nil

		for _, partName in ipairs(parts) do
			local part = character:FindFirstChild(partName)
			if part then
				local dirToPart = (part.Position - rayOrigin).Unit
				local angle = math.acos(math_clamp(rayDir:Dot(dirToPart), -1, 1))
				if angle < bestAngle then
					bestAngle = angle
					bestPart = part
				end
			end
		end
		return bestPart or character:FindFirstChild('HumanoidRootPart')
	end

	ProjectileAimbot = vape.Categories.Blatant:CreateModule({
		Name = 'AEROProjectileAimbot',
		Function = function(callback)
			if callback then
				if SilentAim and SilentAim.Enabled then
					SilentAim:Toggle(false)
					notif('ProjectileAimbot', 'turned off SilentAim, they cant both run at once gng', 4)
				end
				if PAFOVCircle then
					runPAFOVCircle(PAFOVCircle.Enabled)
				end
				ProjectileAimbot:Clean(watchTargets())
				if DesirePAHideCursor and DesirePAHideCursor.Enabled and not cursorRenderConnection then
					cursorRenderConnection = runService.RenderStepped:Connect(function()
						checkGUIState()
						updateCursor()
					end)
					ProjectileAimbot:Clean(cursorRenderConnection)
				end

				old = bedwars.ProjectileController.calculateImportantLaunchValues
				bedwars.ProjectileController.calculateImportantLaunchValues = function(...)
					local self, projmeta, worldmeta, origin, shootpos = ...
					local originPos = entitylib.isAlive and (shootpos or (entitylib.character and entitylib.character.RootPart and entitylib.character.RootPart.Position)) or Vector3.zero
					if not originPos then return old(...) end

					local plr = entitylib.EntityMouse({
						Part = 'RootPart',
						Range = FOV.Value,
						Players = Targets.Players.Enabled,
						NPCs = (Targets.NPCs and Targets.NPCs.Enabled) or false,
						Wallcheck = Targets.Walls.Enabled,
						Sort = sortmethods[SortMethod.Value or 'Cursor'],
						Origin = originPos
					})
					if plr and plr ~= paLockedTarget then
						paLeadStart = tick()
					end
					if plr then
						paLockedTarget = plr
						paLockTime = tick()
					end

					if not plr then
						paLockedTarget = nil
						paLeadStart = 0
						wasHovering = false
						return old(...)
					end
					
					if not shouldPAWork() then
						wasHovering = false
						return old(...)
					end

					local targetBodyPart = nil
					if TargetPart.Value == 'Dynamic' then
						local tool = (typeof(origin) == 'Instance' and origin) or (store.hand and store.hand.tool)
						local itemType = tostring(tool and tool.Name or ""):lower()
						local isHH = itemType:find("headhunter") or tostring(projmeta.projectile or ""):find("headhunter")
						targetBodyPart = (isHH and plr.Character and plr.Character:FindFirstChild("Head")) or plr.RootPart
					elseif TargetPart.Value == 'RootPart' then
						targetBodyPart = plr.RootPart
					elseif TargetPart.Value == 'Head' then
						targetBodyPart = (plr.Character and plr.Character:FindFirstChild('Head')) or plr.RootPart
					elseif TargetPart.Value == 'Closest' then
						local mousePos = inputService.TouchEnabled and (gameCamera.ViewportSize / 2) or inputService:GetMouseLocation()
						targetBodyPart = plr.Character and getClosestPart(plr.Character, mousePos) or plr.RootPart
					elseif TargetPart.Value == 'Randomize' then
						if lockedRandomPart and lockedRandomPart.Parent ~= plr.Character then
							lockedRandomPart = nil
						end
						if plr.Character and (not lockedRandomPart or not lockedRandomPart.Parent) then
							lockedRandomPart = pickRandomPart(plr.Character)
						end
						targetBodyPart = lockedRandomPart or plr.RootPart
					else
						targetBodyPart = plr.RootPart
					end
					if not targetBodyPart then
						wasHovering = false
						return old(...)
					end
					local dist = (targetBodyPart.Position - originPos).Magnitude
					if dist > Range.Value then
						wasHovering = false
						return old(...)
					end
					local pos = shootpos or self:getLaunchPosition(origin)
					if not pos then
						wasHovering = false
						return old(...)
					end
					local projectileName = projmeta.projectile or ""
					if isBlacklisted(projectileName) then
						wasHovering = false
						return old(...)
					end
					refreshRayCheck()
					local meta = projmeta:getProjectileMeta()
					local overrides

					if meta.getProjectileOverridesFunction then
						pcall(function()
							overrides = meta.getProjectileOverridesFunction(lplr)
						end)
					end

					overrides = type(overrides) == 'table' and overrides or {}

					local predictionLifetime = tonumber(overrides.predictionLifetimeOverride) or tonumber(meta.predictionLifetimeSec)
					local normalLifetime = tonumber(overrides.lifetimeOverride) or tonumber(meta.lifetimeSec) or 3
					local lifetime = worldmeta and (predictionLifetime or normalLifetime) or normalLifetime
					local gravityMultiplier = tonumber(projmeta.gravityMultiplier) or 1
					local gravity = (tonumber(meta.gravitationalAcceleration) or 196.2) * gravityMultiplier

					local toolMeta = origin and bedwars.ItemMeta[origin.Name]
					local sourceMeta = toolMeta and toolMeta.projectileSource
					local maxDraw = tonumber(sourceMeta and sourceMeta.maxStrengthChargeSec)
						or tonumber(sourceMeta and sourceMeta.maxDrawDurationSeconds)
						or (tostring(projmeta.projectile):find('arrow') and 0.65 or 0.8)

					local paMinScalar = tonumber(sourceMeta and sourceMeta.minStrengthScalar) or 1
					local baseSpeed = tonumber(overrides.launchVelocityOverride) or tonumber(meta.launchVelocity) or 100
					local nativeValues = old(...)
					local projSpeed
					local customDrawDuration
					local offsetpos

					if nativeValues and typeof(nativeValues.positionFrom) == 'Vector3' then
						offsetpos = nativeValues.positionFrom
					else
						local safeOffset = projmeta.fromPositionOffset

						if typeof(safeOffset) ~= 'Vector3' then
							safeOffset = Vector3.new(0, 2, 0)
						end

						offsetpos = pos + safeOffset
					end

					if nativeValues and type(nativeValues.gravitationalAcceleration) == 'number' then
						gravity = nativeValues.gravitationalAcceleration
					end

					if AutoCharge.Enabled then
						local drawPct = math.clamp(skidPAChargePercent.Value / 100, 0, 1)

						projSpeed = baseSpeed * (paMinScalar + (1 - paMinScalar) * drawPct)
						customDrawDuration = maxDraw * drawPct
					else
						if nativeValues
							and typeof(nativeValues.initialVelocity) == 'Vector3'
							and nativeValues.initialVelocity.Magnitude > 0 then

							projSpeed = nativeValues.initialVelocity.Magnitude
						else
							local liveDraw = tonumber(projmeta.drawDurationSeconds) or 0
							local livePct = maxDraw > 0 and math.clamp(liveDraw / maxDraw, 0, 1) or 0

							projSpeed = baseSpeed * (paMinScalar + (1 - paMinScalar) * livePct)
						end

						customDrawDuration = nativeValues
							and tonumber(nativeValues.drawDurationSeconds)
							or tonumber(projmeta.drawDurationSeconds)
							or 0
					end
					local balloons = plr.Character and plr.Character:GetAttribute('InflatedBalloons')
					local playerGravity = workspace.Gravity
					if balloons and balloons > 0 then
						playerGravity = balloonGravity(balloons, plr.Character)
					end
					if plr.Character and plr.Character.PrimaryPart and plr.Character.PrimaryPart:FindFirstChild('rbxassetid://8200754399') then
						playerGravity = 6
					end
					if plr.Player and plr.Player:GetAttribute('IsOwlTarget') then
						for _, owl in ipairs(collectionService:GetTagged('Owl')) do
							if owl:GetAttribute('Target') == plr.Player.UserId and owl:GetAttribute('Status') == 2 then
								playerGravity = 0
								break
							end
						end
					end
					local rawVel = plr.RootPart.AssemblyLinearVelocity or plr.RootPart.Velocity or Vector3.zero
					local aimTarget = targetBodyPart.Position
					if tostring(projmeta.projectile):find('fireball') then
						aimTarget = splashAimPoint(plr.RootPart, plr.HipHeight) or aimTarget
					end
					local solverVelocity = projmeta.projectile == 'telepearl' and Vector3.zero or rawVel
					local tAirborne = (plr.Humanoid and plr.Humanoid.FloorMaterial == Enum.Material.Air) or math.abs(rawVel.Y) > 0.01
					local tJump = plr.Jumping and 42.6 or nil
					local horizLead = 1
					local vertLead = 1
					if CustomPredictions and CustomPredictions.Enabled and projmeta.projectile ~= 'telepearl' then
						horizLead = PredictHorizontal.Value / 100
						vertLead = PredictVertical.Value / 100
					end
					if horizLead ~= 1 or vertLead ~= 1 then
						solverVelocity = Vector3.new(
							solverVelocity.X * horizLead,
							solverVelocity.Y * vertLead,
							solverVelocity.Z * horizLead
						)
					end

					local leadAlpha = nil
					local launchOrigin = offsetpos
					local solveOrigin = offsetpos
					local calc, _, flightTime = prediction.SolveTrajectory(
						solveOrigin, projSpeed, gravity,
						aimTarget,
						solverVelocity,
						playerGravity, plr.HipHeight,
						tJump,
						rayCheck,
						tAirborne,
						plr.RootPart.Position,
						plr.RootPart,
						nil,
						true,
						leadAlpha
					)

					if calc then
						local bow = bedwars.BowConstantsTable or {}
						local rel = sourceMeta and sourceMeta.relativeOverride
						local rx, ry, rz = bow.RelX or 0.8, bow.RelY or -0.6, bow.RelZ or 0
						if type(rel) == 'table' then
							rx, ry, rz = rel.relX or 0, rel.relY or 0, rel.relZ or 0
						end
						local function aimFrom(offset)
							local point = aimTarget + (typeof(offset) == 'Vector3' and offset or Vector3.new(0, offset, 0))
							local c1, _, f1 = prediction.SolveTrajectory(solveOrigin, projSpeed, gravity, point, solverVelocity, playerGravity, plr.HipHeight, tJump, rayCheck, tAirborne, plr.RootPart.Position, plr.RootPart, nil, true, leadAlpha)
							if not c1 then return nil end
							local s1 = prediction.GetSpawnPosition(solveOrigin, c1, rx, ry, rz)
							local c2, _, f2 = prediction.SolveTrajectory(s1, projSpeed, gravity, point, solverVelocity, playerGravity, plr.HipHeight, tJump, rayCheck, tAirborne, plr.RootPart.Position, plr.RootPart, nil, true, leadAlpha)
							if c2 and f2 then
								c1 = solveOrigin + (c2 - s1)
								f1 = f2
								s1 = prediction.GetSpawnPosition(solveOrigin, c1, rx, ry, rz)
							end
							return c1, f1, s1
						end
						local c0, f0, s0 = aimFrom(0)
						if c0 and f0 then
							calc, flightTime = c0, f0
							if not worldmeta and not prediction.IsTrajectoryClear(s0, (c0 - solveOrigin).Unit * projSpeed, gravity, f0 * 0.97, rayCheck) then
								local los = (aimTarget - solveOrigin) * Vector3.new(1, 0, 1)
								local side = los.Magnitude > 0.01 and Vector3.new(-los.Z, 0, los.X).Unit or Vector3.new(1, 0, 0)
								local up = Vector3.new(0, 1, 0)
								for _, offset in {up * 0.8, up * -0.8, side * 0.9, side * -0.9, up * 1.6, up * -1.6, side * 0.9 + up * 1.2, side * -0.9 + up * 1.2, up * 2.1, up * -2.4, side * 0.9 - up * 1.2, side * -0.9 - up * 1.2} do
									local c3, f3, s3 = aimFrom(offset)
									if c3 and f3 and prediction.IsTrajectoryClear(s3, (c3 - solveOrigin).Unit * projSpeed, gravity, f3 * 0.97, rayCheck) then
										calc, flightTime = c3, f3
										break
									end
								end
							end
						end
					end
					local returnDist = tonumber(overrides.returnDistanceOverride) or tonumber(meta.returnDistance)
					if calc and flightTime and flightTime <= lifetime and (not returnDist or projSpeed * flightTime <= returnDist - 2) then
						paLockedTarget = plr
						paLockTime = tick()

						if targetinfo and targetinfo.Targets then
							targetinfo.Targets[plr] = tick() + 1
						end

						wasHovering = false
						return {
							initialVelocity = CFrame.lookAt(solveOrigin, calc).LookVector * projSpeed,
							positionFrom = launchOrigin,
							deltaT = lifetime,
							gravitationalAcceleration = gravity,
							drawDurationSeconds = customDrawDuration
						}
					end
					wasHovering = false
					return old(...)
				end
			else
				bedwars.ProjectileController.calculateImportantLaunchValues = old
				paLockedTarget = nil
				paLeadStart = 0
				wasHovering = false
				lockedRandomPart = nil
				table.clear(_paVelHistory)
				if cursorRenderConnection then
					cursorRenderConnection:Disconnect()
					cursorRenderConnection = nil
				end
				runPAFOVCircle(false)
				pcall(function() inputService.MouseIconEnabled = true end)
				task.defer(function()
					pcall(function() inputService.MouseIconEnabled = true end)
					pcall(function() game:GetService('UserInputService').MouseIconEnabled = true end)
				end)
			end
		end,
		Tooltip = 'helps your shitty ass aim'
	})

	Targets = ProjectileAimbot:CreateTargets({
		Players = true,
		NPCs = true,
		Walls = true
	})

	TargetPart = ProjectileAimbot:CreateDropdown({
		Name = 'Part',
		List = {'Dynamic', 'RootPart', 'Head', 'Closest', 'Randomize'},
		Default = 'RootPart',
		Function = function()
			lockedRandomPart = nil
			wasHovering = false
		end
	})

	SortMethod = ProjectileAimbot:CreateDropdown({
		Name = 'Sort Method',
		List = getSortList({'Distance', 'Damage', 'Cursor'}),
		Default = 'Cursor',
	})

	DesirePAWorkMode = ProjectileAimbot:CreateDropdown({
		Name = 'PA Work Mode',
		List = {'First Person', 'Third Person', 'Both'},
		Default = 'Both',
	})

	Range = ProjectileAimbot:CreateSlider({
		Name = 'Range',
		Min = 10,
		Max = 500,
		Default = 100,
	})

	FOV = ProjectileAimbot:CreateSlider({
		Name = 'FOV',
		Min = 1,
		Max = 1000,
		Default = 300,
	})

	PAFOVCircle = ProjectileAimbot:CreateToggle({
		Name = 'FOV Circle',
		Function = function(call)
			runPAFOVCircle(call)
		end
	})

	RandomHeadPercent = ProjectileAimbot:CreateSlider({
		Name = 'Head Chance',
		Min = 0,
		Max = 100,
		Default = 50,
		Darker = true,
		Visible = false
	})

	RandomTorsoPercent = ProjectileAimbot:CreateSlider({
		Name = 'Torso Chance',
		Min = 0,
		Max = 100,
		Default = 50,
		Darker = true,
		Visible = false,
		Function = function(val)
			if RandomHeadPercent and (RandomHeadPercent.Value + val) > 100 then
				notif('ProjectileAimbot', 'head or torso chance is more than 100% so root part will never be picked..', 3)
			end
		end
	})

	local function updateRandomizeVisibility()
		local vis = (TargetPart.Value == 'Randomize')
		RandomHeadPercent.Object.Visible = vis
		RandomTorsoPercent.Object.Visible = vis
	end
	if TargetPart.AddHook then
		TargetPart:AddHook(updateRandomizeVisibility)
	end
	updateRandomizeVisibility()

	DesirePAHideCursor = ProjectileAimbot:CreateToggle({
		Name = 'Hide Cursor',
		Default = false,
		Tooltip = 'Hides the cursor while aiming',
		Function = function(callback)
			if DesirePACursorViewMode then DesirePACursorViewMode.Object.Visible = callback end
			if DesirePACursorLimitBow then DesirePACursorLimitBow.Object.Visible = callback end
			if DesirePACursorShowGUI then DesirePACursorShowGUI.Object.Visible = callback end
			if callback and ProjectileAimbot.Enabled then
				if not cursorRenderConnection then
					cursorRenderConnection = runService.RenderStepped:Connect(function()
						checkGUIState()
						updateCursor()
					end)
				end
				updateCursor()
			else
				if cursorRenderConnection then
					cursorRenderConnection:Disconnect()
					cursorRenderConnection = nil
				end
				pcall(function() inputService.MouseIconEnabled = true end)
				task.defer(function()
					pcall(function() inputService.MouseIconEnabled = true end)
					pcall(function() game:GetService('UserInputService').MouseIconEnabled = true end)
				end)
			end
		end
	})

	DesirePACursorViewMode = ProjectileAimbot:CreateDropdown({
		Name = 'Cursor View Mode',
		List = {'First Person', 'Third Person', 'Both'},
		Default = 'First Person',
		Darker = true,
		Visible = false,
		Function = function()
			if ProjectileAimbot.Enabled and DesirePAHideCursor.Enabled then
				updateCursor()
			end
		end
	})

	DesirePACursorLimitBow = ProjectileAimbot:CreateToggle({
		Name = 'Limit to Bow',
		Darker = true,
		Visible = false,
		Function = function()
			if ProjectileAimbot.Enabled and DesirePAHideCursor.Enabled then
				updateCursor()
			end
		end
	})

	DesirePACursorShowGUI = ProjectileAimbot:CreateToggle({
		Name = 'Show on GUI',
		Darker = true,
		Visible = false,
		Function = function()
			if ProjectileAimbot.Enabled and DesirePAHideCursor.Enabled then
				updateCursor()
			end
		end
	})

	OtherProjectiles = ProjectileAimbot:CreateToggle({
		Name = 'Other Projectiles',
		Default = true,
		Function = function(call)
			if Blacklist then Blacklist.Object.Visible = call end
		end
	})

	Blacklist = ProjectileAimbot:CreateTextList({
		Name = 'Blacklist',
		Darker = true,
		Default = {'telepearl'},
		Visible = OtherProjectiles.Enabled
	})

	CustomPredictions = ProjectileAimbot:CreateToggle({
		Name = 'Custom Predictions',
		Default = false,
		Tooltip = 'lets u control how much it leads the target urself',
		Function = function(callback)
			if PredictHorizontal then PredictHorizontal.Object.Visible = callback end
			if PredictVertical then PredictVertical.Object.Visible = callback end
		end
	})
	PredictHorizontal = ProjectileAimbot:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 300,
		Default = 100,
		Suffix = '%',
		Darker = true,
		Visible = false
	})
	PredictVertical = ProjectileAimbot:CreateSlider({
		Name = 'Vertical',
		Min = 0,
		Max = 300,
		Default = 100,
		Suffix = '%',
		Darker = true,
		Visible = false
	})
	AutoCharge = ProjectileAimbot:CreateToggle({
		Name = "AutoCharge",
		Default = true,
		Function = function(v)
			if skidPAChargePercent and skidPAChargePercent.Object then skidPAChargePercent.Object.Visible = v end
		end
	})
	skidPAChargePercent = ProjectileAimbot:CreateSlider({
		Name = 'Charge Percent',
		Min = 1,
		Max = 100,
		Default = 100,
	})
end)

run(function()
    local ProximityMaxDistance
    local MaxDistance
    local oldDistances = {}
    local addedConnection
    local removedConnection
    local trackedPrompts = {}
    
    ProximityMaxDistance = vape.Categories.Utility:CreateModule({
        Name = "ProximityExtender",
        Function = function(callback)
            
            if callback then
                table.clear(oldDistances)
                table.clear(trackedPrompts)
                
                local function applyToPrompt(prompt)
                    if not prompt:IsA("ProximityPrompt") then return end
                    if trackedPrompts[prompt] then return end 
                    
                    trackedPrompts[prompt] = true
                    oldDistances[prompt] = prompt.MaxActivationDistance
                    prompt.MaxActivationDistance = MaxDistance.Value
                end
                
                local function scanForPrompts(parent)
                    for _, obj in ipairs(parent:GetDescendants()) do
                        if obj:IsA("ProximityPrompt") then
                            applyToPrompt(obj)
                        end
                    end
                end
                
                scanForPrompts(workspace)
                
                addedConnection = workspace.DescendantAdded:Connect(function(obj)
                    if obj:IsA("ProximityPrompt") then
                        applyToPrompt(obj)
                    end
                end)
                
                removedConnection = workspace.DescendantRemoving:Connect(function(obj)
                    if obj:IsA("ProximityPrompt") then
                        oldDistances[obj] = nil
                        trackedPrompts[obj] = nil
                    end
                end)
                
                MaxDistance.Function = function(value)
                    for prompt in pairs(trackedPrompts) do
                        if prompt and prompt.Parent then
                            prompt.MaxActivationDistance = value
                        end
                    end
                end
            else
                if addedConnection then
                    addedConnection:Disconnect()
                    addedConnection = nil
                end
                
                if removedConnection then
                    removedConnection:Disconnect()
                    removedConnection = nil
                end
                
                for prompt, dist in pairs(oldDistances) do
                    if prompt and prompt.Parent then
                        pcall(function()
                            prompt.MaxActivationDistance = dist
                        end)
                    end
                end
                
                table.clear(oldDistances)
                table.clear(trackedPrompts)
                MaxDistance.Function = function() end
            end
        end,
        Tooltip = "increase the range of proximity"
    })
    
    MaxDistance = ProximityMaxDistance:CreateSlider({
        Name = 'Max Distance',
        Min = 10,
        Max = 20,
        Default = 20,
    })
end)

print("hiyoko house is nakanocity")

print("9tz and saku is gay")