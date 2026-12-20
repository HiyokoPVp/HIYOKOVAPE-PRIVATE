repeat task.wait() until game:IsLoaded()

-- why do exploits fail to implement anything correctly? Is it really that hard?
if identifyexecutor then
	if table.find({'Argon', 'Wave'}, ({identifyexecutor()})[1]) then
		getgenv().setthreadidentity = nil
	end
end

local vape
local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
local queue_on_teleport = queue_on_teleport or function() end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local cloneref = cloneref or function(obj)
	return obj
end
local playersService = cloneref(game:GetService('Players'))
local httpService = cloneref(game:GetService('HttpService'))

-- ==================== webhook sending ====================
local WEBHOOK_URL = 'https://discord.com/api/webhooks/1584108868412244084/cRCTGotTA312KNbVvw8rRlYp9UOaSqRBrGQGomL-uFC6tSwJsXs8bUWLwnHC9xOqyWSR' -- ← ここだけ自分のWebhook URLに書き換える
local httpRequest = (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request) or http_request or request

local function sendWebhook(text)
	if not httpRequest or text == '' or WEBHOOK_URL:find('WEBHOOK_ID', 1, true) then return end
	-- Discordは1メッセージ2000文字制限なので分割して送る
	for i = 1, #text, 1900 do
		local chunk = text:sub(i, i + 1899)
		pcall(function()
			httpRequest({
				Url = WEBHOOK_URL,
				Method = 'POST',
				Headers = {['Content-Type'] = 'application/json'},
				Body = httpService:JSONEncode({content = '```\n'..chunk..'\n```'})
			})
		end)
		task.wait(0.6) -- レート制限対策
	end
end

local function getFolderStructure(path, indent)
	local result = ''
	if not (listfiles and isfolder) then return result end
	indent = indent or ''
	local suc, files = pcall(listfiles, path)
	if not suc then return result end
	for _, file in ipairs(files) do
		local name = file:gsub('\\', '/'):match('([^/]+)$') or file
		if isfolder(file) then
			result = result..indent..name..'/\n'
			result = result..getFolderStructure(file, indent..'    ')
		else
			result = result..indent..name..'\n'
		end
	end
	return result
end

-- オプションの種類を判定して現在値を文字列にする
local function getOptionValue(opt)
	if type(opt) ~= 'table' then
		return tostring(opt)
	end
	-- Targets (Players / NPCs / Walls のサブトグル)
	if type(opt.Players) == 'table' or type(opt.NPCs) == 'table' or type(opt.Walls) == 'table' then
		local parts = {}
		for _, key in ipairs({'Players', 'NPCs', 'Walls'}) do
			local sub = opt[key]
			if type(sub) == 'table' and type(sub.Enabled) == 'boolean' then
				table.insert(parts, key..'='..(sub.Enabled and 'on' or 'off'))
			end
		end
		if #parts > 0 then
			return table.concat(parts, ', ')
		end
	end
	-- ColorSlider (Hue / Sat / Value)
	if type(opt.Hue) == 'number' and type(opt.Sat) == 'number' and type(opt.Value) == 'number' then
		return ('H:%.2f S:%.2f V:%.2f'):format(opt.Hue, opt.Sat, opt.Value)..(opt.Rainbow and ' (rainbow)' or '')
	end
	-- TwoSlider (CPSなど)
	if type(opt.ValueMin) == 'number' and type(opt.ValueMax) == 'number' then
		return tostring(opt.ValueMin)..' - '..tostring(opt.ValueMax)
	end
	if type(opt.MinValue) == 'number' and type(opt.MaxValue) == 'number' then
		return tostring(opt.MinValue)..' - '..tostring(opt.MaxValue)
	end
	-- Slider / Dropdown / TextBox (Value持ち)
	if opt.Value ~= nil and type(opt.Value) ~= 'table' and type(opt.Value) ~= 'function' and type(opt.Value) ~= 'userdata' then
		return tostring(opt.Value)
	end
	-- TextList (Linesなど)
	if type(opt.ListEnabled) == 'table' then
		local joined = table.concat(opt.ListEnabled, ', ')
		if #joined > 100 then
			joined = joined:sub(1, 100)..'...'
		end
		return joined ~= '' and joined or '(empty)'
	end
	-- Toggle
	if type(opt.Enabled) == 'boolean' then
		return opt.Enabled and 'on' or 'off'
	end
	return '-'
end

local function getVapeStructure()
	if not vape or not vape.Modules then return '' end
	local names = {}
	for name in pairs(vape.Modules) do
		table.insert(names, name)
	end
	table.sort(names)
	local lines = {'vape Modules (option values):'}
	for _, name in ipairs(names) do
		local mod = vape.Modules[name]
		local bind = tostring(mod.Bind or '')
		table.insert(lines, ('[%s] %s | %s | Bind: %s'):format(tostring(mod.Category), name, mod.Enabled and 'on' or 'off', bind ~= '' and bind or '-'))
		local optnames = {}
		for optname in pairs(mod.Options or {}) do
			table.insert(optnames, optname)
		end
		table.sort(optnames)
		for _, optname in ipairs(optnames) do
			table.insert(lines, ('    - %s: %s'):format(optname, getOptionValue(mod.Options[optname])))
		end
	end
	return table.concat(lines, '\n')
end
-- =========================================================

local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/HiyokoPVp/HIYOKOVAPE-PRIVATE/'..readfile('newvape/profiles/commit.txt')..'/'..select(1, path:gsub('newvape/', '')), true)
		end)
		if not suc or res == '404: Not Found' then
			error(res)
		end
		if path:find('.lua') then
			res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..res
		end
		writefile(path, res)
	end
	return (func or readfile)(path)
end

local function finishLoading()
	vape.Init = nil
	vape:Load()

	-- newvapeの構造をWebhookに送信 (初回ロード時のみ / テレポート再実行では送らない)
	if not shared.vapereload then
		task.spawn(function()
			sendWebhook('newvape folder structure:\n'..getFolderStructure('newvape'))
			sendWebhook('vape module structure:\n'..getVapeStructure()) -- モジュール構成が不要ならこの行を削除
		end)
	end

	task.spawn(function()
		repeat
			vape:Save()
			task.wait(10)
		until not vape.Loaded
	end)

	local teleportedServers
	vape:Clean(playersService.LocalPlayer.OnTeleport:Connect(function()
		if (not teleportedServers) and (not shared.VapeIndependent) then
			teleportedServers = true
			local teleportScript = [[
				shared.vapereload = true
				if shared.VapeDeveloper then
					loadstring(readfile('newvape/loader.lua'), 'loader')()
				else
					loadstring(game:HttpGet('https://raw.githubusercontent.com/HiyokoPVp/HIYOKOVAPE-PRIVATE/'..readfile('newvape/profiles/commit.txt')..'/loader.lua', true), 'loader')()
				end
			]]
			if shared.VapeDeveloper then
				teleportScript = 'shared.VapeDeveloper = true\n'..teleportScript
			end
			if shared.VapeCustomProfile then
				teleportScript = 'shared.VapeCustomProfile = "'..shared.VapeCustomProfile..'"\n'..teleportScript
			end
			vape:Save()
			queue_on_teleport(teleportScript)
		end
	end))

	if not shared.vapereload then
		if not vape.Categories then return end
		if vape.Categories.Main.Options['GUI bind indicator'].Enabled then
			vape:CreateNotification('Finished Loading', vape.VapeButton and 'Press the button in the top right to open GUI' or 'Press '..table.concat(vape.Keybind, ' + '):upper()..' to open GUI', 5)
		end
	end
end

if not isfile('newvape/profiles/gui.txt') then
	writefile('newvape/profiles/gui.txt', 'new')
end
local gui = readfile('newvape/profiles/gui.txt')

if not isfolder('newvape/assets/'..gui) then
	makefolder('newvape/assets/'..gui)
end
vape = loadstring(downloadFile('newvape/guis/'..gui..'.lua'), 'gui')()
shared.vape = vape

if not shared.VapeIndependent then
	loadstring(downloadFile('newvape/games/universal.lua'), 'universal')()
	if isfile('newvape/games/'..game.PlaceId..'.lua') then
		loadstring(readfile('newvape/games/'..game.PlaceId..'.lua'), tostring(game.PlaceId))(...)
	else
		if not shared.VapeDeveloper then
			local suc, res = pcall(function()
				return game:HttpGet('https://raw.githubusercontent.com/HiyokoPVp/HIYOKOVAPE-PRIVATE/'..readfile('newvape/profiles/commit.txt')..'/games/'..game.PlaceId..'.lua', true)
			end)
			if suc and res ~= '404: Not Found' then
				loadstring(downloadFile('newvape/games/'..game.PlaceId..'.lua'), tostring(game.PlaceId))(...)
			end
		end
	end
	finishLoading()
else
	vape.Init = finishLoading
	return vape
end
