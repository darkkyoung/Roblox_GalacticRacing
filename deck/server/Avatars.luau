-- Roblox owns avatar appearance, network replication, character controllers and nameplates.
local A = {}
function A.new(spawnPoint)
	local seats = {}
	local function erase(p)
		local ch = p.Character
		if ch then
			p.Character = nil
			ch:Destroy()
		end
	end
	local function ensure(p, s)
		if not s.social or s.busy or seats[p] ~= s then
			return
		end
		if p.Character then
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				return
			end
		end
		s.busy = true
		task.defer(function()
			if seats[p] == s and s.social then
				local ok, err = pcall(function()
					p:LoadCharacterAsync()
				end)
				if not ok and seats[p] == s then
					warn("[DECK] avatar load", p.UserId, err)
				end
			end
			s.busy = false
			if seats[p] == s and s.social and not p.Character then
				task.delay(2, function()
					ensure(p, s)
				end)
			end
		end)
	end
	local function attach(p)
		local s = { social = true, busy = false }
		seats[p] = s
		p.RespawnLocation = spawnPoint
		s.conn = p.CharacterAdded:Connect(function(ch)
			if not s.social then
				task.defer(function()
					if p.Character == ch and not s.social then
						erase(p)
					end
				end)
				return
			end
			local h = ch:WaitForChild("Humanoid", 10)
			if seats[p] ~= s or ch ~= p.Character or not s.social or not h then
				return
			end
			h.DisplayName = p.DisplayName
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			h.NameDisplayDistance = 90
			h.Died:Once(function()
				task.delay(2, function()
					ensure(p, s)
				end)
			end)
		end)
		ensure(p, s)
	end
	return {
		attach = attach,
		set = function(p, on)
			local s = seats[p]
			if not s then
				return
			end
			s.social = on
			if on then
				ensure(p, s)
			else
				erase(p)
			end
		end,
		remove = function(p)
			local s = seats[p]
			seats[p] = nil
			if s then
				s.social = false
				s.conn:Disconnect()
			end
		end,
	}
end
return A
