local run = game:GetService("RunService")
if not script.Parent:WaitForChild("EnableTest", 2) or not run:IsStudio() then
	return
end
local ps = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local uis = game:GetService("UserInputService")
local cas = game:GetService("ContextActionService")
local player = ps.LocalPlayer
local net = rs:WaitForChild("GR_TestNet", 20)
assert(net, "GR test server did not start; see server Output")
local input = net:WaitForChild("Input")
local event = net:WaitForChild("Sample")
local keys = require(rs:WaitForChild("GR_Phase1"):WaitForChild("Controls"))
local model = net:WaitForChild("KestrelTemplate"):Clone()
model.Name = "Kestrel"
model.Parent = workspace
local config = table.clone(keys.defaults)
local gui = Instance.new("ScreenGui")
gui.Name = "GR_Instruments"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local function box(class, pos, size, text)
	local o = Instance.new(class)
	o.Position = pos
	o.Size = size
	o.BackgroundColor3 = Color3.fromRGB(24, 37, 50)
	o.BackgroundTransparency = 0.12
	o.TextColor3 = Color3.fromRGB(219, 244, 235)
	o.Text = text
	o.Font = Enum.Font.GothamMedium
	o.TextSize = 15
	o.Parent = gui
	return o
end
local top = box("TextLabel", UDim2.fromScale(0.18, 0.015), UDim2.fromScale(0.64, 0.065), "SOLO TEST  •  connecting")
local speed = box("TextLabel", UDim2.fromScale(0.02, 0.81), UDim2.fromScale(0.34, 0.15), "")
local help = box("TextButton", UDim2.fromScale(0.73, 0.88), UDim2.fromScale(0.25, 0.085), "키 설정 / Controls")
local flash = box("TextLabel", UDim2.fromScale(0.30, 0.23), UDim2.fromScale(0.40, 0.10), "")
flash.BackgroundTransparency = 0.4
flash.TextScaled = true
local trace = box("TextLabel", UDim2.fromScale(0.02, 0.10), UDim2.fromScale(0.37, 0.16), "")
trace.Visible = false
local panel = box("TextLabel", UDim2.fromScale(0.2, 0.16), UDim2.fromScale(0.60, 0.68), "")
panel.Visible = false
local function button(parent, text, x, y, w, h, fn)
	local b = box("TextButton", UDim2.fromScale(x, y), UDim2.fromScale(w, h), text)
	b.Parent = parent
	b.BackgroundColor3 = Color3.fromRGB(45, 66, 81)
	b.Activated:Connect(fn)
	return b
end
local bits = { Gas = 1, Brake = 2, Left = 4, Right = 8, Drift = 16, Boost = 32, Reset = 64, Restart = 128 }
local mask, seq = 0, 0
local function transmit()
	seq += 1
	input:FireServer(seq, mask)
end
local cameras = {
	{ name = "Chase", back = 15, up = 6, fov = 72 },
	{ name = "Near", back = 10, up = 4, fov = 77 },
	{ name = "Wide", back = 21, up = 9, fov = 80 },
}
local cameraMode = 1
local waiting = nil
local buttons = {}
local message
local rebind
local function labels()
	for a, b in pairs(buttons) do
		b.Text = a .. "   [" .. config[a] .. "]"
	end
end
local function menu(on)
	panel.Visible = on
	waiting = nil
	mask = 0
	transmit()
	message.Text = "기능 선택 → 새 키 입력"
	labels()
end
for i, a in ipairs(keys.order) do
	buttons[a] = button(
		panel,
		"",
		0.04 + ((i - 1) % 2) * 0.47,
		0.14 + math.floor((i - 1) / 2) * 0.108,
		0.44,
		0.096,
		function()
			waiting = a
			message.Text = a .. ": 사용할 키를 누르세요"
		end
	)
end
message = button(panel, "", 0.04, 0.015, 0.92, 0.10, function() end)
button(panel, "기본 키", 0.04, 0.83, 0.44, 0.13, function()
	config = table.clone(keys.defaults)
	waiting = nil
	labels()
	rebind()
	message.Text = "기본값 복원"
end)
button(panel, "닫기", 0.51, 0.83, 0.44, 0.13, function()
	menu(false)
end)
help.Activated:Connect(function()
	menu(not panel.Visible)
end)
local function dump()
	trace.Visible = not trace.Visible
	if trace.Visible then
		print(
			"GR,tick,speed_stud_s,steer,yaw_rad,yaw_rate,slip_rad,charge,drift,boost,hits,resets,air,phase,clock,dropped_s"
		)
	end
end
rebind = function()
	for _, a in ipairs(keys.order) do
		cas:UnbindAction("GR_" .. a)
	end
	for _, a in ipairs(keys.order) do
		cas:BindActionAtPriority("GR_" .. a, function(_, st)
			if waiting or uis:GetFocusedTextBox() then
				return Enum.ContextActionResult.Pass
			end
			local down = st == Enum.UserInputState.Begin
			if panel.Visible then
				if down and a == "Settings" then
					menu(false)
				end
				return Enum.ContextActionResult.Sink
			end
			if bits[a] then
				local old = mask
				if down then
					mask = bit32.bor(mask, bits[a])
				elseif st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel then
					mask = bit32.band(mask, bit32.bnot(bits[a]))
				end
				if mask ~= old then
					transmit()
				end
			elseif down then
				if a == "Camera" then
					cameraMode = cameraMode % #cameras + 1
				elseif a == "Trace" then
					dump()
				elseif a == "Settings" then
					menu(true)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, 4000, Enum.KeyCode[config[a]])
	end
end
uis.InputBegan:Connect(function(io)
	if not waiting or io.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if keys.bind(config, waiting, io.KeyCode.Name) then
		waiting = nil
		labels()
		rebind()
		message.Text = "변경됨"
	else
		message.Text = "중복 또는 예약된 키입니다. 다른 키를 누르세요."
	end
end)
uis.WindowFocusReleased:Connect(function()
	mask = 0
	transmit()
end)
labels()
rebind()
local a, b, stamp
local tickTime = 0.05
local clock = 0
local nextTrace = 0
local eye
event.OnClientEvent:Connect(function(s)
	local snap = not b or b.epoch ~= s.epoch
	a = if snap then s else b
	b = s
	stamp = os.clock()
	tickTime = math.max(1 / 60, (b.tick - a.tick) / 60)
	if snap then
		eye = nil
	end
	top.Text = string.format(
		"POS %d/1    •    LAP %d/%d    •    NEXT %02d/%02d    •    %02d:%05.2f",
		s.rank,
		s.lap,
		s.laps,
		s.cp,
		s.n,
		math.floor(s.clock / 60),
		s.clock % 60
	)
	speed.Text = string.format(
		"%3.0f stud/s     %s\nNITRO %d%%    •    %s",
		s.speed,
		if s.drift then "DRIFT" elseif s.air then "AIR" else "GRIP",
		math.floor(s.charge * 100),
		s.boost
	)
	flash.Visible = s.phase ~= "Racing" or s.clock < 0.7
	flash.Text = if s.phase == "Countdown"
		then tostring(math.ceil(s.count))
		elseif s.phase == "Racing" then "GO"
		elseif s.phase == "DNF" then "DNF  ·  " .. config.Restart
		else string.format("%.2f s  ·  %s", s.finish, config.Restart)
	trace.Text = string.format(
		"%s   yaw %.2f   slip %+.2f\nhits %d   resets %d   dropped %.3fs\n%s",
		cameras[cameraMode].name,
		s.yaw,
		s.slip,
		s.hits,
		s.resets,
		s.dropped,
		if s.wallSeen then string.format("Wall %.0f°   retained %.0f%%", s.wallAngle, s.wallKeep) else "Wall —"
	)
	if trace.Visible and s.tick >= nextTrace then
		nextTrace = s.tick + 12
		print(
			string.format(
				"GR,%d,%.3f,%d,%.4f,%.4f,%.4f,%.4f,%s,%s,%d,%d,%s,%s,%.3f,%.3f",
				s.tick,
				s.speed,
				s.steer,
				s.yaw,
				s.turn,
				s.slip,
				s.charge,
				tostring(s.drift),
				s.boost,
				s.hits,
				s.resets,
				tostring(s.air),
				s.phase,
				s.clock,
				s.dropped
			)
		)
	end
end)
transmit()
run:BindToRenderStep("GR_Chase", Enum.RenderPriority.Camera.Value + 1, function(dt)
	clock += dt
	if clock > 0.2 then
		clock = 0
		transmit()
	end
	if not b then
		return
	end
	local alpha = math.clamp((os.clock() - stamp) / tickTime, 0, 1)
	local pos = Vector3.new(a.x, a.y, a.z):Lerp(Vector3.new(b.x, b.y, b.z), alpha)
	local yaw = a.yaw + (b.yaw - a.yaw) * alpha
	local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	model:PivotTo(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, -math.clamp(b.slip * 0.4, -0.16, 0.16)))
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local mode = cameras[cameraMode]
	local target = model.PrimaryPart.CameraTarget.WorldPosition + dir * 3
	local goal = pos - dir * mode.back + Vector3.yAxis * mode.up
	eye = if eye then eye:Lerp(goal, 1 - math.exp(-dt * 10)) else goal
	cam.CFrame = CFrame.lookAt(eye, target)
	cam.Focus = CFrame.new(target)
	cam.FieldOfView = mode.fov + math.min(7, b.speed / 20)
end)
