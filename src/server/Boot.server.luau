local run = game:GetService("RunService")
if not script.Parent:FindFirstChild("EnableTest") or not run:IsStudio() then
	return
end
local players = game:GetService("Players")
players.CharacterAutoLoads = false
local shared = game:GetService("ReplicatedStorage"):WaitForChild("GR_Phase1")
local c = require(shared.Tune)
local keys = require(shared.Controls)
local track = require(shared.Track).build(c.halfWidth)
local factory = require(shared.Session)
local d = require(shared.Driving)
local r = require(shared.Race)
local net = Instance.new("Folder")
net.Name = "GR_TestNet"
local function remote(n)
	local e = Instance.new("RemoteEvent")
	e.Name = n
	e.Parent = net
	return e
end
local input = remote("Input")
local state = remote("Sample")
local hull = require(script.Parent.Greybox)(workspace, track, net)
local sim, driver, seq, mask, queue, lastPacket, credit, acc, ready
local function enter(p)
	if driver then
		return
	end
	driver = p
	sim = factory(d, r, keys, c, track)
	seq = -1
	mask = 0
	queue = {}
	lastPacket = os.clock()
	credit = 50
	acc = 0
	ready = false
end
players.PlayerAdded:Connect(enter)
players.PlayerRemoving:Connect(function(p)
	if driver == p then
		driver = nil
		sim = nil
	end
end)
for _, p in ipairs(players:GetPlayers()) do
	enter(p)
end
input.OnServerEvent:Connect(function(p, n, b)
	if p ~= driver or not sim or not keys.valid(n, b, seq) or credit < 1 then
		return
	end
	credit -= 1
	seq = n
	lastPacket = os.clock()
	ready = true
	if #queue < 12 and (#queue > 0 and queue[#queue] or mask) ~= b then
		table.insert(queue, b)
	end
end)
net.Parent = game:GetService("ReplicatedStorage")
run.Heartbeat:Connect(function(dt)
	if not sim or not ready then
		return
	end
	credit = math.min(50, credit + dt * 45)
	if os.clock() - lastPacket > 0.65 then
		table.clear(queue)
		mask = 0
	end
	sim.frame(dt, function()
		if #queue > 0 then
			mask = table.remove(queue, 1)
		end
		return mask
	end)
	acc += dt
	if acc >= 1 / 20 then
		acc %= 1 / 20
		local s = sim.snapshot(mask)
		local pos = Vector3.new(s.x, s.y, s.z)
		hull.CFrame = CFrame.lookAt(pos, pos + Vector3.new(math.cos(s.yaw), 0, math.sin(s.yaw)))
		state:FireClient(driver, s)
	end
end)
print("[GR] READY | Studio solo | Kestrel-G0 | " .. #track.gates .. " ordered gates")
