local players = game:GetService("Players")
players.CharacterAutoLoads = false
local run = game:GetService("RunService")
local lib = game:GetService("ReplicatedStorage"):WaitForChild("Apex")
local C = require(lib.Circuit)
local P = require(lib.Pilot)(require(lib.Tune), require(lib.Contact))
local M = require(lib.Market)
local bus = lib.Signal
local accounts, ledger = {}, {}
-- Studio is entirely local. A separate namespace is used only in a published server.
local store
if not run:IsStudio() and game.GameId ~= 0 then
	local ok, t = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore("SaffronProfiles_021")
	end)
	if ok then
		store = t
	end
end
local function push(a, message)
	bus:FireClient(a.player, "Profile", 0, { data = a.p, message = message, localOnly = not a.online })
end
local function emit(id, kind, serial, data)
	local a = accounts[id]
	if not a then
		return
	end
	if kind == "Result" then
		local reward, record = M.settle(a.p, serial, id, data.list, ledger)
		if reward > 0 then
			a.rev += 1
		end
		data = table.clone(data)
		data.reward, data.record = reward, record
		push(a, "")
	end
	bus:FireClient(a.player, kind, serial, data)
end
local heat = require(script.Parent.Heat)(C, P, emit, require(lib.Ignition), require(script.Parent.Wake))
local function save(a, closing)
	if not a.online then
		return
	end
	if closing then
		while a.busy do
			task.wait(0.1)
		end
	end
	if a.busy or (a.saved == a.rev and not closing) or not a.online then
		return
	end
	a.busy = true
	local rev = a.rev
	local payload = M.restore(a.p)
	local ok, result = pcall(function()
		return store:UpdateAsync(a.key, function(old)
			if type(old) ~= "table" or old.writer ~= a.token then
				return nil
			end
			return { writer = a.token, data = payload }
		end)
	end)
	a.busy = false
	if ok and result then
		a.saved = rev
	elseif ok then
		a.online = false
	else
		warn("Profile save failed", a.player.UserId)
	end
	if not closing and (not ok or not result) and accounts[a.player.UserId] == a then
		push(a, "저장 연결을 확인해 주세요")
	end
	return ok and result ~= nil
end
local function add(p)
	if accounts[p.UserId] then
		return
	end
	local a = {
		player = p,
		p = M.new(),
		budget = 40,
		rev = 0,
		saved = 0,
		key = "pilot/" .. p.UserId,
		token = game:GetService("HttpService"):GenerateGUID(false),
	}
	accounts[p.UserId] = a
	if store then
		local ok, r = pcall(function()
			return store:UpdateAsync(a.key, function(old)
				if accounts[p.UserId] ~= a then
					return nil
				end
				return { writer = a.token, data = M.restore(old and old.data) }
			end)
		end)
		if ok and r then
			a.p = M.restore(r.data)
			a.online = true
		end
	end
	a.ready = true
	if a.waiting and accounts[p.UserId] == a then
		push(a, "")
	end
end
players.PlayerAdded:Connect(add)
for _, p in ipairs(players:GetPlayers()) do
	task.spawn(add, p)
end
local pending = 0
local function remove(p)
	local a = accounts[p.UserId]
	if not a then
		return
	end
	accounts[p.UserId] = nil
	ledger[p.UserId] = nil
	heat.remove(p.UserId, "")
	heat.forget(p.UserId)
	pending += 1
	if a.online then
		for _ = 1, 3 do
			if save(a, true) or not a.online then
				break
			end
			task.wait(1)
		end
	end
	pending -= 1
end
players.PlayerRemoving:Connect(remove)
game:BindToClose(function()
	for _, a in pairs(table.clone(accounts)) do
		task.spawn(remove, a.player)
	end
	while pending > 0 do
		task.wait(0.1)
	end
end)
bus.OnServerEvent:Connect(function(p, op, id, value, loadout, solo)
	local a = accounts[p.UserId]
	if not a or a.budget < 1 then
		return
	end
	a.budget -= 1
	if not a.ready then
		a.waiting = true
		return
	end
	if op == "Profile" then
		push(a, "")
		return
	end
	if op == "Buy" or op == "Equip" or op == "Upgrade" then
		if heat.byId[p.UserId] then
			return
		end
		local ok, message = M.transact(a.p, op, id, value)
		if ok then
			a.rev += 1
		end
		push(a, message)
	elseif op == "Join" then
		if heat.byId[p.UserId] then
			return
		end
		if id ~= 4 or value ~= a.p.craft or not a.p.owned[value] then
			push(a, "장착 기체를 확인하세요")
			return
		end
		heat.join(p.UserId, p.DisplayName, 4, value, solo == true, loadout, a.p)
		if not heat.byId[p.UserId] then
			push(a, "전술 장비를 확인하세요")
		end
	else
		heat.cmd(p.UserId, op, id, value)
	end
end)
local acc, flush = 0, 0
run.Heartbeat:Connect(function(dt)
	flush += dt
	for _, a in pairs(accounts) do
		a.budget = math.min(40, a.budget + dt * 55)
		if flush > 45 and a.ready then
			task.spawn(save, a, false)
		end
	end
	if flush > 45 then
		flush = 0
	end
	acc += math.min(0.25, dt)
	while acc >= P.dt do
		acc -= P.dt
		heat.step()
	end
end)
