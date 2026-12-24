-- Paste into a CLIENT Studio Command Bar during Server & Clients. Observation only.
local Players = game:GetService("Players")
local me = assert(Players.LocalPlayer, "Use a client, not the server Command Bar")
local function sample(label)
	local roots = 0
	for _, child in ipairs(workspace:GetChildren()) do
		if child.Name == "GR_ActiveRoute" then
			roots += 1
		end
	end
	local output = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and root:IsDescendantOf(workspace) then
			local _, inFrame = workspace.CurrentCamera:WorldToViewportPoint(root.Position)
			output[p.UserId] = root.Position
			print(label, me.Name, "observes", p.Name, p.DisplayName, root.Position, "inside viewport", inFrame)
		end
	end
	print(label, "route roots", roots, "camera", workspace.CurrentCamera.CameraType)
	return output
end
local before = sample("t0")
task.delay(5, function()
	local after = sample("t+5")
	for id, pos in pairs(after) do
		if before[id] then
			print("replicated displacement", id, (pos - before[id]).Magnitude)
		end
	end
end)
