local rs = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local players = game:GetService("Players")
local lib = rs:WaitForChild("Apex")
local P = require(lib.Pilot)(require(lib.Tune), require(lib.Contact))
local C = require(lib.Circuit)
local bus = lib.Signal
local pilots = {}
local parked = {}
local budget = {}
local function park(p, on)
	parked[p] = on
	local ch = p.Character
	if not ch then
		return
	end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if on then
		root.Anchored = true
		ch:PivotTo(CFrame.new(16000, 3000 + (math.abs(p.UserId) % 200) * 12, 0))
	elseif root.Anchored then
		ch:PivotTo(CFrame.new(16000, 4, 13))
		root.Anchored = false
	end
end
local function emit(id, kind, serial, data)
	local p = pilots[id]
	if not p then
		return
	end
	if kind == "Load" then
		park(p, true)
	elseif kind == "Lobby" then
		park(p, false)
	end
	bus:FireClient(p, kind, serial, data)
end
local heat = require(script.Parent.Heat)(C, P, emit, require(lib.Ignition), require(script.Parent.Wake))
local function add(p)
	pilots[p.UserId] = p
	budget[p] = 35
	p.CharacterAdded:Connect(function(c)
		if c:WaitForChild("HumanoidRootPart", 10) and parked[p] then
			park(p, true)
		end
	end)
end
players.PlayerAdded:Connect(add)
for _, p in ipairs(players:GetPlayers()) do
	add(p)
end
players.PlayerRemoving:Connect(function(p)
	pilots[p.UserId] = nil
	heat.remove(p.UserId, "")
	heat.forget(p.UserId)
	budget[p], parked[p] = nil, nil
end)
bus.OnServerEvent:Connect(function(p, op, id, value, loadout)
	if not budget[p] or budget[p] < 1 then
		return
	end
	budget[p] -= 1
	if op == "Join" then
		heat.join(p.UserId, p.DisplayName, id, value, run:IsStudio() and #players:GetPlayers() == 1, loadout)
	else
		heat.cmd(p.UserId, op, id, value)
	end
end)
local acc = 0
run.Heartbeat:Connect(function(dt)
	for p, b in pairs(budget) do
		budget[p] = math.min(35, b + dt * 55)
	end
	acc += math.min(0.25, dt)
	while acc >= P.dt do
		acc -= P.dt
		heat.step()
	end
end)
