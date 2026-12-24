-- Standard Sound backend. No writer, HTTP audio, invented IDs or Studio-only DSP dependency.
local M = {}
local built = "rbxasset://sounds/"
local ping = "volume_slider.ogg"
local specs = {
	Turbine = { "Engine", "action_falling.ogg", true },
	Slipstream = { "Ambience", "action_falling.ogg", true },
	Engine = { "Engine", "action_falling.ogg", true },
	Burn = { "SFX", "action_falling.ogg", true },
	Copper = { "Ambience", "action_falling.ogg", true },
	Metro = { "Ambience", "action_get_up.mp3", true },
	Fjord = { "Ambience", "action_falling.ogg", true },
	Music = { "Music", ping, false },
	Test = { "SFX", ping, false },
	UI = { "SFX", ping, false },
	Count = { "SFX", ping, false },
	Launch = { "SFX", "action_jump.mp3", false },
	Boost = { "SFX", "action_jump.mp3", false },
	Wreck = { "SFX", "impact_explosion_03.mp3", false },
	Return = { "SFX", ping, false },
	Scrape = { "SFX", "action_jump_land.mp3", false },
	Bad = { "SFX", "action_get_up.mp3", false },
	Thump = { "SFX", "impact_explosion_03.mp3", false },
	Impact = { "SFX", "impact_explosion_03.mp3", false },
	Land = { "SFX", "action_jump_land.mp3", false },
	Finish = { "SFX", ping, false },
	Gate = { "SFX", ping, false },
}
for k, tone in ipairs({
	"action_jump_land.mp3",
	"action_get_up.mp3",
	"impact_explosion_03.mp3",
	"action_jump.mp3",
	ping,
	"action_jump_land.mp3",
	"action_get_up.mp3",
	"action_jump_land.mp3",
	"action_falling.ogg",
}) do
	specs["Alert" .. k] = { "SFX", tone, false }
end
specs.Gear = { "SFX", ping, false }
specs.Guard = { "SFX", "action_jump_land.mp3", false }
specs.Warp = { "SFX", "action_jump.mp3", false }
specs.Lock = { "SFX", ping, false }
local defaults = { Master = 80, Engine = 80, SFX = 75, Ambience = 55, Music = 0 }
function M.new(run, rs)
	local folder = Instance.new("Folder")
	folder.Name = "GR_OverdriveAudio"
	folder.Parent = game:GetService("SoundService")
	local levels = table.clone(defaults)
	local silent = false
	local voices = {}
	local theme = "Garage"
	local draft, rev, broken = 0, 0, false
	local speed, burn, drive, covered = 0, false, false, false
	local pulse, air, down, rotor = false, false, 0, 0
	local beat, index, clock, peak, lastCue = 0, 0, 0, 0, "—"
	local library = rs:FindFirstChild("FoundryCues")
	local function source(v, uri, sourceName)
		v.sound:Stop()
		v.sound.SoundId = uri
		v.source = sourceName
		v.start = nil
		v.dead = false
		v.sound.Volume = 0
		v.env = 0
	end
	for name, data in pairs(specs) do
		local s = Instance.new("Sound")
		s.Name = name
		s.Looped = data[3]
		s.Volume = 0
		s.Parent = folder
		local v = { sound = s, bus = data[1], env = 0, want = 0, ttl = 0, base = data[2] }
		if data[1] == "Engine" or data[1] == "Ambience" or name == "Burn" or name == "Thump" then
			local eq = Instance.new("EqualizerSoundEffect")
			eq.Name = "ReactorTone"
			eq.Parent = s
			v.eq = eq
			if name == "Thump" then
				eq.HighGain = -25
				eq.MidGain = -12
				eq.LowGain = 3
			end
		end
		voices[name] = v
		local custom = library and library:FindFirstChild(name)
		if custom and custom:IsA("Sound") and string.match(custom.SoundId, "^rbxassetid://[1-9]%d*$") then
			source(v, custom.SoundId, "등록")
			if name == "Music" then
				s.Looped = true
			end
		else
			source(v, built .. v.base, "내장")
		end
	end
	local function gain(bus)
		return if silent then 0 else levels.Master * levels[bus] / 10000
	end
	local pitches = {
		Gear = 1.95,
		Guard = 1.2,
		Warp = 0.67,
		Lock = 0.62,
		Alert1 = 0.74,
		Alert2 = 0.97,
		Alert3 = 0.62,
		Alert4 = 0.8,
		Alert5 = 0.54,
		Alert6 = 1.5,
		Alert7 = 1.6,
		Alert8 = 0.93,
		Alert9 = 1.4,
		Gate = 1.33,
		Count = 0.87,
		Launch = 1.27,
		Boost = 1.42,
		Impact = 0.72,
		Scrape = 1.66,
		Wreck = 0.85,
		Return = 1.42,
		Bad = 0.52,
		Land = 0.73,
		Finish = 1.56,
		UI = 1.18,
		Thump = 1.75,
	}
	local gains = {
		Thump = 0.32,
		Boost = 0.51,
		Land = 0.41,
		Impact = 0.24,
		Scrape = 0.21,
		Wreck = 0.77,
		Bad = 0.7,
		Return = 0.40,
	}
	local times = { Thump = 0.32, Impact = 0.68, Scrape = 0.18, Wreck = 1.55 }
	for k = 1, 9 do
		gains["Alert" .. k] = 0.30
		times["Alert" .. k] = 0.56
	end
	local function cue(name)
		local v = voices[name]
		if not v or v.dead or v.sound.Looped then
			return
		end
		if name == "Scrape" and v.ttl > 0 then
			return
		end
		if name == "Boost" then
			cue("Thump")
		end
		lastCue = name
		v.sound.PlaybackSpeed = pitches[name] or 1
		v.wanted = gains[name] or 0.53
		v.ttl = times[name] or 1.15
		v.sound.Volume = v.wanted * gain(v.bus)
		v.sound.TimePosition = 0
		v.start = v.start or clock
		v.sound:Play()
	end
	local function scene(k)
		if k ~= theme then
			theme = k
			beat = 0
			index = 0
			for _, v in pairs(voices) do
				if not v.sound.Looped then
					v.ttl = 0
					v.sound:Stop()
				end
			end
		end
	end
	local conn = run.Heartbeat:Connect(function(dt)
		clock += dt
		local blend = 1 - math.exp(-12 * math.min(dt, 0.25))
		rotor += (math.min(speed / 205, 1.35) - rotor) * blend
		for name, v in pairs(voices) do
			local s = v.sound
			if v.dead and s.IsLoaded then
				v.dead = false
			end
			if not v.dead and not s.IsLoaded and v.start and clock - v.start > 8 then
				if v.source == "등록" then
					warn("[GR_AUDIO] asset not loaded; falling back", name)
					source(v, built .. v.base, "내장 대체")
					s.Looped = specs[name][3]
				elseif v.base == "action_falling.ogg" and v.source ~= "이전 내장" then
					source(v, built .. "action_falling.mp3", "이전 내장")
				else
					v.dead = true
					s:Stop()
					warn("[GR_AUDIO] unavailable", name, s.SoundId)
				end
			end
			if v.dead then
				continue
			end
			if s.Looped then
				local amount = 0
				local pitch = 1
				if name == "Engine" then
					amount = if broken
						then 0
						elseif drive then (0.23 + rotor * 0.18) * (if air then 0.57 else 1)
						else 0.05 + 0.29 * rev
					pitch = 0.39 + 0.76 * rotor + (if pulse then 0.26 else 0) + rev * 0.87 + math.sin(clock * 7) * 0.016
				elseif name == "Turbine" and (drive or rev > 0.01) then
					amount = (0.08 + rotor * 0.16 + (if pulse then 0.18 else 0)) * (if air then 0.43 else 1)
					pitch = 0.97 + rotor * 0.96 + (if pulse then 0.52 else 0) + rev * 1.08
					if not drive then
						amount = 0.24 * rev
					end
				elseif name == "Slipstream" and drive then
					amount = (0.15 * rotor ^ 2 + 0.29 * draft + (if air then 0.16 + 0.28 * down else 0))
						* (if covered then 0.26 else 1)
					pitch = 1.14 + rotor * 0.35 + down * 0.78 + 0.48 * draft
				elseif name == "Burn" and drive and burn then
					amount = 0.51 + 0.06 * math.sin(clock * 25)
					pitch = 0.3 + rotor * 0.15
				elseif name == theme then
					amount = (if covered then 0.12 else 0.26) * (0.68 + 0.32 * math.clamp(speed / 200, 0, 1))
					pitch = if name == "Fjord" then 1.21 elseif name == "Metro" then 0.51 else 0.84
				elseif name == "Music" then
					amount = if theme == "Garage" then 0.36 else 0.18
				end
				if covered and name == "Engine" then
					pitch *= 0.86
				end
				v.env += (amount - v.env) * blend
				if v.eq then
					local treble = if name == "Turbine"
						then 3
						elseif name == "Burn" then -12
						elseif name == "Engine" then -17
						elseif name == "Slipstream" then 6
						else -3
					local bass = if name == "Turbine" or name == "Slipstream"
						then -18
						elseif name == "Burn" then 7
						elseif name == "Engine" then 6
						else -2
					v.eq.HighGain += (treble - (if covered and drive then 9 else 0) - v.eq.HighGain) * blend
					v.eq.LowGain = bass + (if covered and name == "Engine" then 3 else 0)
				end
				s.PlaybackSpeed = (s.PlaybackSpeed or 1) + (pitch - (s.PlaybackSpeed or 1)) * blend
				s.Volume = v.env * gain(v.bus)
				if s.Volume > 0.002 and not s.Playing then
					v.start = v.start or clock
					s:Play()
				elseif s.Volume <= 0.002 and s.Playing then
					s:Stop()
				end
			else
				v.ttl = math.max(0, v.ttl - dt)
				s.Volume = (if v.ttl > 0 then v.wanted or 0.35 else 0) * gain(v.bus)
			end
		end
		local music = voices.Music
		if not music.sound.Looped and gain("Music") > 0 and not music.dead then
			beat -= dt
			if beat <= 0 then
				beat = if theme == "Garage" then 0.65 else 0.43
				index = index % 8 + 1
				cue("Music")
				music.sound.PlaybackSpeed = ({ 0.5, 0.75, 1, 1.12, 0.67, 0.84, 1.26, 1 })[index]
				music.wanted = 0.18
			end
		end
		peak = math.max(voices.Test.sound.PlaybackLoudness, voices.Engine.sound.PlaybackLoudness, peak * math.exp(-dt))
	end)
	local function status()
		local v = voices.Test
		local e = voices.Engine
		local n = 0
		for _, w in pairs(voices) do
			if w.dead then
				n += 1
			end
		end
		return string.format(
			"Sound / 엔진 %s · 테스트 %s\n최근 %s · 출력 %.0f · 누락 %d",
			if e.sound.IsLoaded then e.source else "미로드",
			if v.sound.IsLoaded then v.source else "미로드",
			lastCue,
			peak,
			n
		)
	end
	return {
		levels = levels,
		adjust = function(k, d)
			levels[k] = math.clamp(levels[k] + d, 0, 100)
		end,
		mute = function()
			silent = not silent
		end,
		muted = function()
			return silent
		end,
		defaults = function()
			for k, v in pairs(defaults) do
				levels[k] = v
			end
			silent = false
		end,
		drive = function(v, k, on, tunnel, venue, airborne, vy, slip, power)
			scene(venue)
			speed = v
			burn = k == "Boost" or k == "Launch" or k == "Pad"
			pulse = burn
			broken = k == "Wreck"
			draft = math.clamp(slip or 0, 0, 1)
			rev = if not on and not broken and venue ~= "Garage" then math.clamp((power or 0) / 100, 0, 1) else 0
			air = airborne == true
			down = if air then math.clamp(-(vy or 0) / 125, 0, 1) else 0
			drive = on and not broken
			covered = tunnel
		end,
		scene = scene,
		cue = cue,
		status = status,
		destroy = function()
			conn:Disconnect()
			folder:Destroy()
		end,
	}
end
return M
