-- Fixed tick geometry / camera clearance. Uses the actual chase rig without emulating a framebuffer.
local rig = require("../expanse/client/ChaseRig")
local clearance = require("../expanse/client/CameraClearance")
local courses = require("../zenith/shared/Course")
local series = require("../zenith/shared/Series")
local routes = require("../zenith/shared/Routes")
local gates = require("../zenith/shared/Sectors")
local track = require("../src/shared/Track")
local art = require("../zenith/shared/Art")
local rules = require("../expanse/shared/FlightRules")
local fleet = series.fleet(rules.fleet(require("../candidate/shared/Fleet")))
local cfg = fleet.tune(require("../src/shared/Tune"), fleet.profile(), "Sable", false)
local keys = rules.keys(require("../src/shared/Controls"))
for _, key in ipairs(series.keys) do
	local t = routes.build(series.track(courses, track, gates, key), track)
	local sun = art.forVenue(t.venue.theme)
	local limit = routes.clearance(t, clearance.new(t.geo.surface, t.rocks, { sun.landmarks(t, t.geo.surface) }))
	local engine = routes.drive(
		require("../expanse/shared/Arcade")(
			require("../src/shared/Driving"),
			require("../expanse/shared/Contact"),
			t.geo
		),
		t
	)
	local minHeight, minArm, maxStep = math.huge, 1, 0
	for _, drop in pairs(t.dives) do
		for _, boost in ipairs({ 0, 256 }) do
			local x, z = drop.x - drop.dx * 288, drop.z - drop.dz * 288
			local car = engine.new(x, z, t.ground(x, z) + cfg.hover, math.atan2(drop.dz, drop.dx))
			car.vx, car.vz = drop.dx * cfg.top, drop.dz * cfg.top
			local cam = rig.new()
			local airborne, landed = false, false
			for _ = 1, 315 do
				engine.step(car, keys.decode(1 + boost), cfg, cfg.step, t.ground, t.sweep)
				car.pitch = routes.pitch(t, car)
				car.speed = math.sqrt(car.vx ^ 2 + car.vz ^ 2)
				local previous = cam.pitch
				rig.step(cam, cfg.step, car, cfg.top, cfg.class, true, 1, false, 3, 16 / 9, limit)
				minHeight = math.min(minHeight, cam.y - t.geo.surface(cam.x, cam.z))
				minArm = math.min(minArm, cam.arm / cam.distance)
				if previous then
					maxStep = math.max(maxStep, math.abs(previous - cam.pitch))
				end
				if not car.ground then
					airborne = true
				elseif airborne then
					landed = true
				end
			end
			assert(landed)
		end
	end
	print(
		string.format(
			"OPTICS %s floor margin %.2f arm ratio %.3f peak pitch step %.3f degrees",
			key,
			minHeight,
			minArm,
			math.deg(maxStep)
		)
	)
	assert(minHeight > 1.2 and minArm > 0.90 and maxStep < math.rad(3))
end
