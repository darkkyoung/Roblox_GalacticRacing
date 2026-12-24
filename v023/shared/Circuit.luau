-- Periodic cubic B-splines. All coordinates in the design table are hectostuds.
-- The previous parameter selects a continuous road sheet at a grade crossing.
local C = {}
C.routes = {}
local route4: any = {
	name = "적풍 협곡",
	theme = "Redwash",
	level = "상급",
	note = "여울 · 송곳바위 · 폐광 · 낙조 절벽",
	width = 17,
	scale = 0.01,
	-- Periodic B-spline controls fitted to the 35 stud Redwash design stations.
	nodes = {
		{ -500.5822261, -772.6393009, 329.3961710 },
		{ -465.5822255, -772.6392680, 329.4142886 },
		{ -430.5822278, -772.6393943, 330.7746619 },
		{ -395.5822194, -772.6389220, 334.2588479 },
		{ -360.5822507, -772.6406848, 340.2286328 },
		{ -325.5821340, -772.6341060, 348.6812124 },
		{ -290.5825693, -772.6586587, 359.3211930 },
		{ -255.5809452, -772.5632783, 371.6280857 },
		{ -220.5989807, -771.1267170, 384.9250035 },
		{ -185.7652666, -767.4850416, 398.4470567 },
		{ -151.3379710, -760.9871517, 411.4097518 },
		{ -117.6737395, -751.2548792, 423.0776759 },
		{ -85.1591698, -738.1791076, 432.8320387 },
		{ -54.1229438, -721.9096647, 440.2424973 },
		{ -24.7481004, -702.8184448, 445.1229909 },
		{ 2.9971900, -681.4471973, 447.6472545 },
		{ 29.4022705, -658.4592507, 448.2416075 },
		{ 55.0110381, -634.5998905, 448.3089613 },
		{ 80.6223019, -610.7452347, 447.4956785 },
		{ 106.1979486, -586.8520403, 443.1804345 },
		{ 131.9728070, -563.1719577, 434.1813247 },
		{ 158.3971029, -540.2126007, 419.8613869 },
		{ 185.7554370, -518.3673993, 400.2366161 },
		{ 214.2393727, -498.0034655, 375.8153617 },
		{ 243.9269421, -479.4309734, 347.5097014 },
		{ 274.7981504, -462.8952252, 316.5275285 },
		{ 306.7508126, -448.5584551, 284.2698064 },
		{ 339.6243511, -436.4847127, 252.2264421 },
		{ 373.2264918, -426.6281284, 221.8725167 },
		{ 407.3600722, -418.8256314, 194.5644681 },
		{ 441.8464291, -412.7978295, 171.4361086 },
		{ 476.5401893, -408.1423485, 153.2953499 },
		{ 511.3374674, -404.3719580, 140.5182646 },
		{ 546.1538677, -400.7931119, 132.9530941 },
		{ 580.9660299, -397.1714451, 129.7871337 },
		{ 615.7793276, -393.5612520, 129.5521623 },
		{ 650.5923211, -389.9479846, 129.6128181 },
		{ 685.4053962, -386.3355410, 129.5965654 },
		{ 720.2184493, -382.7228766, 129.6009203 },
		{ 755.0315084, -379.1102714, 129.5997534 },
		{ 789.8445658, -375.4976503, 129.6000661 },
		{ 824.6576237, -371.8850335, 129.5999822 },
		{ 859.4706815, -368.2724154, 129.6000050 },
		{ 894.2837393, -364.6597980, 129.5999978 },
		{ 929.0967970, -361.0471795, 129.6000039 },
		{ 963.9098551, -357.4345645, 129.5999864 },
		{ 998.7229118, -353.8219366, 129.6000503 },
		{ 1033.5359738, -350.2093568, 129.5998125 },
		{ 1068.3490158, -346.5965977, 129.6006997 },
		{ 1103.1621325, -342.9845075, 129.5973888 },
		{ 1137.9749705, -339.3699208, 129.6097451 },
		{ 1172.7888487, -335.7646514, 129.5636308 },
		{ 1207.5988448, -332.1246094, 129.7423169 },
		{ 1242.4233288, -328.6143405, 132.1861419 },
		{ 1277.0915549, -323.6816935, 138.0776017 },
		{ 1311.2306128, -315.7529835, 148.1205351 },
		{ 1344.2169681, -303.8305347, 162.5279168 },
		{ 1375.2319639, -287.4076966, 181.1145239 },
		{ 1403.4411121, -266.5197555, 203.3615020 },
		{ 1428.2165404, -241.6665993, 228.4884600 },
		{ 1449.3297363, -213.6628585, 255.5235487 },
		{ 1467.0900754, -183.4530318, 283.3740785 },
		{ 1482.3093339, -151.9202043, 310.8969928 },
		{ 1496.5064542, -119.9290474, 336.9693832 },
		{ 1510.8238600, -87.9911725, 360.5589790 },
		{ 1525.2078272, -56.0840038, 380.7947006 },
		{ 1539.0243105, -23.9200276, 397.0369807 },
		{ 1550.9046680, 9.0286468, 408.9489503 },
		{ 1559.7544251, 42.9410123, 416.5643996 },
		{ 1564.5323621, 77.6886589, 420.3677729 },
		{ 1564.3740834, 112.7876968, 421.3292534 },
		{ 1558.6594773, 147.4404957, 421.1074531 },
		{ 1547.0996202, 180.6210272, 421.5504257 },
		{ 1529.7877061, 211.2068794, 423.6478303 },
		{ 1507.1996763, 238.1337461, 428.1110071 },
		{ 1480.1340377, 260.5448818, 435.3050373 },
		{ 1449.5990261, 277.9071029, 445.3200457 },
		{ 1416.6686974, 290.0736478, 458.0051934 },
		{ 1382.3369714, 297.2897206, 473.0126673 },
		{ 1347.3980946, 300.1482623, 489.8389912 },
		{ 1312.3723518, 299.5290227, 507.8670546 },
		{ 1277.4928127, 296.5051854, 526.4079492 },
		{ 1242.7344599, 292.3952164, 544.7428561 },
		{ 1207.9658722, 288.3783268, 562.1649241 },
		{ 1173.1993434, 284.3409790, 578.0211309 },
		{ 1138.4348135, 280.2923847, 591.7542221 },
		{ 1103.6601618, 276.3098158, 602.9443575 },
		{ 1068.7332515, 273.8242861, 611.3518494 },
		{ 1033.6989466, 273.9681420, 616.9558245 },
		{ 998.8396330, 277.6719854, 620.0081024 },
		{ 964.6715592, 285.5906663, 621.0302797 },
		{ 931.8779849, 298.0664703, 621.0227802 },
		{ 901.1991612, 315.1037424, 620.8725533 },
		{ 873.3005913, 336.3868516, 618.6168790 },
		{ 848.6475922, 361.3434315, 613.1667607 },
		{ 827.4083897, 389.2428098, 603.8354201 },
		{ 809.4068055, 419.3091018, 590.3871422 },
		{ 794.0984045, 450.8100257, 572.9466928 },
		{ 780.6568475, 483.1322913, 551.9460957 },
		{ 767.7885991, 515.6803547, 528.0613993 },
		{ 754.8115952, 548.1858825, 502.1521255 },
		{ 741.8663616, 580.7038132, 475.2000000 },
		{ 728.9028023, 613.2146678, 448.2478745 },
		{ 715.9807756, 645.7414241, 422.3386007 },
		{ 702.9017034, 678.2079657, 398.4539043 },
		{ 688.5163005, 710.1290786, 377.4533072 },
		{ 671.9957143, 741.0164312, 360.0128580 },
		{ 652.7000518, 770.2718931, 346.5645790 },
		{ 630.2567845, 797.2107507, 337.2332426 },
		{ 604.5709760, 821.0997815, 331.7831086 },
		{ 575.8296770, 841.2282800, 329.5274930 },
		{ 544.4730606, 856.9894651, 329.3770468 },
		{ 511.1352536, 867.9575222, 329.3703661 },
		{ 476.5586771, 873.9441389, 330.4045238 },
		{ 441.4939869, 875.0243894, 333.4132017 },
		{ 406.6013181, 871.5285404, 338.7926693 },
		{ 372.3667183, 864.0081230, 346.6293863 },
		{ 339.0497158, 853.1791897, 356.7156009 },
		{ 306.6501132, 839.8947435, 368.6217549 },
		{ 274.9603828, 825.0278476, 381.7536676 },
		{ 243.4578241, 809.7778747, 395.4137945 },
		{ 212.1653084, 794.0938841, 408.8614103 },
		{ 181.5073966, 777.1885923, 421.3730184 },
		{ 151.8029973, 758.6477094, 432.3029322 },
		{ 123.3838526, 738.1812878, 441.1429393 },
		{ 96.5372168, 715.6868778, 447.5854668 },
		{ 71.4794951, 691.2147799, 451.5736546 },
		{ 48.3162033, 664.9457638, 453.4002988 },
		{ 27.0104678, 637.1551688, 453.6244061 },
		{ 7.3587456, 608.1790389, 453.6684334 },
		{ -11.0137109, 578.3831575, 452.6842561 },
		{ -28.6727002, 548.1639345, 449.2820423 },
		{ -46.2809185, 517.9159964, 442.7608251 },
		{ -64.1895275, 487.8430600, 432.7349536 },
		{ -82.9162864, 458.2681919, 419.1699538 },
		{ -102.8586182, 429.4929968, 402.3086880 },
		{ -124.3484731, 401.8468125, 382.6269095 },
		{ -147.6251599, 375.6789413, 360.7809397 },
		{ -172.8326734, 351.3565702, 337.5574571 },
		{ -200.0140805, 329.2529182, 313.8227196 },
		{ -229.1116827, 309.7315829, 290.4719404 },
		{ -259.9718564, 293.1277824, 268.3786151 },
		{ -292.3556298, 279.7289377, 248.3438919 },
		{ -325.9547688, 269.7566925, 231.0458174 },
		{ -360.4126642, 263.3523856, 216.9890375 },
		{ -395.3486552, 260.5675370, 206.4528022 },
		{ -430.3839870, 261.3602713, 199.4452981 },
		{ -465.1673833, 265.5978438, 195.6343697 },
		{ -499.3982765, 273.0646482, 194.3663534 },
		{ -532.8460457, 283.4743840, 194.3560760 },
		{ -565.3640783, 296.4845823, 194.6192703 },
		{ -596.8981258, 311.7112740, 198.1375522 },
		{ -627.4885885, 328.7420562, 206.1750036 },
		{ -657.2680584, 347.1441350, 219.1299759 },
		{ -686.4506353, 366.4712827, 236.5544972 },
		{ -715.3277891, 386.2480997, 257.3967146 },
		{ -744.2160804, 406.0082424, 280.1835902 },
		{ -773.1026202, 425.7710658, 303.2195499 },
		{ -801.9850285, 445.5398406, 324.7810656 },
		{ -830.8857142, 465.2821292, 343.3115499 },
		{ -859.7174219, 485.1244111, 357.6190707 },
		{ -888.9824406, 504.3352076, 367.0624700 },
		{ -919.4025147, 521.6987914, 371.7810491 },
		{ -951.3293794, 536.1625141, 372.7615819 },
		{ -984.7928854, 546.6791605, 372.5124502 },
		{ -1019.4407907, 552.3097584, 372.9612048 },
		{ -1054.5652517, 552.3031403, 374.5739987 },
		{ -1089.1717828, 546.1977454, 377.8540097 },
		{ -1122.1001350, 533.8974434, 383.0224074 },
		{ -1152.1771865, 515.7012890, 390.1375600 },
		{ -1178.3764837, 492.2718296, 399.0968149 },
		{ -1199.9546523, 464.5441105, 409.6697447 },
		{ -1216.5409678, 433.5925303, 421.5229605 },
		{ -1228.1685366, 400.4830731, 434.2471862 },
		{ -1235.2531283, 366.1404733, 447.3837259 },
		{ -1238.5315320, 331.2546574, 460.4510940 },
		{ -1239.0056196, 296.2402533, 472.9716049 },
		{ -1237.8347407, 261.2572646, 484.4979588 },
		{ -1236.4931847, 226.2836063, 494.6398858 },
		{ -1235.2121977, 191.3068097, 503.0905578 },
		{ -1233.8521544, 156.3335125, 509.6538747 },
		{ -1232.8221193, 121.3466390, 514.2684824 },
		{ -1233.0255370, 86.3385577, 517.0439905 },
		{ -1235.0636251, 51.3824372, 518.2516588 },
		{ -1239.3919982, 16.6292022, 518.4850114 },
		{ -1246.2688519, -17.7143763, 518.1862678 },
		{ -1255.7640266, -51.4285893, 520.8229546 },
		{ -1267.7620170, -84.3324254, 528.7530829 },
		{ -1281.9807473, -116.3331870, 542.2093055 },
		{ -1297.9877893, -147.4703349, 560.1261146 },
		{ -1315.2424171, -177.9256324, 580.5000570 },
		{ -1333.0244495, -208.0720357, 600.8736574 },
		{ -1350.7436799, -238.2552811, 618.7914928 },
		{ -1368.4797401, -268.4286536, 632.2439521 },
		{ -1386.2112833, -298.6046757, 640.1881072 },
		{ -1403.9440644, -328.7799719, 642.7724498 },
		{ -1421.6764112, -358.9555224, 642.6690562 },
		{ -1439.4092573, -389.1307816, 642.0602596 },
		{ -1457.1405403, -419.3069514, 637.0542988 },
		{ -1474.8775766, -449.4797703, 625.9785348 },
		{ -1492.5931626, -479.6650822, 607.8370040 },
		{ -1510.3887966, -509.8037730, 582.5474247 },
		{ -1527.3217280, -540.4451793, 550.7014017 },
		{ -1542.2622353, -572.1264108, 513.4523883 },
		{ -1554.1865258, -605.0853956, 472.3694170 },
		{ -1562.1086306, -639.2536436, 429.3000003 },
		{ -1565.1588583, -674.2194416, 386.2305819 },
		{ -1562.6598308, -709.2503421, 345.1476156 },
		{ -1554.2147969, -743.3571727, 307.8985838 },
		{ -1539.7745183, -775.4018720, 276.0526293 },
		{ -1519.6640839, -804.2340254, 250.7627943 },
		{ -1494.5563439, -828.8345952, 232.6222178 },
		{ -1465.3920672, -848.4414986, 221.5428923 },
		{ -1433.2595975, -862.6353230, 216.5502235 },
		{ -1399.2561470, -871.3732384, 215.8918206 },
		{ -1364.3561050, -874.9714314, 215.9735601 },
		{ -1329.3077317, -874.0505106, 216.6758775 },
		{ -1294.5737324, -869.4582922, 219.1471539 },
		{ -1260.3145207, -862.2157273, 223.7348178 },
		{ -1226.4355472, -853.4184153, 230.5765758 },
		{ -1192.6106765, -844.4273640, 239.5119177 },
		{ -1158.7719987, -835.4856052, 250.1757533 },
		{ -1124.9379101, -826.5273103, 262.0432476 },
		{ -1091.0992721, -817.5858673, 274.4877306 },
		{ -1057.2742421, -808.5935527, 286.8351114 },
		{ -1023.3785047, -799.8667998, 298.4191999 },
		{ -989.2745266, -791.9798843, 308.6368928 },
		{ -954.9141290, -785.2851658, 317.0029965 },
		{ -920.3046598, -780.0169750, 323.2066377 },
		{ -885.4990238, -776.2570662, 327.1616848 },
		{ -850.5692788, -773.9399422, 329.0795395 },
		{ -815.5824675, -772.8409245, 329.4584384 },
		{ -780.5821461, -772.6071401, 329.3843414 },
		{ -745.5822474, -772.6479103, 329.4041961 },
		{ -710.5822203, -772.6369860, 329.3988744 },
		{ -675.5822275, -772.6399131, 329.4003065 },
		{ -640.5822256, -772.6391288, 329.3998995 },
		{ -605.5822261, -772.6393388, 329.4000953 },
		{ -570.5822260, -772.6392832, 329.3997193 },
		{ -535.5822260, -772.6392958, 329.4010274 },
	},
}
C.routes[4] = route4
local built = {}
local function cubic(a, b, c, d)
	return { (a + 4 * b + c) / 6, (c - a) * 0.5, (a - 2 * b + c) * 0.5, (-a + 3 * b - 3 * c + d) / 6 }
end
local function term(q, u)
	return q[1] + u * (q[2] + u * (q[3] + u * q[4])), q[2] + u * (2 * q[3] + u * 3 * q[4]), 2 * q[3] + 6 * u * q[4]
end
local function forks(lanes, sample, base, project, dist, half)
	-- Offset both mouths clear of the centre line. The bypass and its
	-- centre-line race distance use different arc length coordinates.
	for k, l in ipairs(lanes) do
		l.name = if k == 1 then "송곳바위 틈새" else "폐광 갱도"
		local a, b = sample(l.from), sample(l.to)
		local x0, z0 = a.x - a.dz * l.side, a.z + a.dx * l.side
		local y0 = base(l.from, l.side)
		local reach = if k == 1 then 212 else 255
		local bend = sample(if k == 1 then 2700 else 4700)
		local function path(u)
			local h = 1 - u
			local f = u * u * (3 - 2 * u)
			local v, w = 3 * u * h * h * reach, 3 * u * u * h * reach
			local x = x0 * (1 - f) + b.x * f + a.dx * v - b.dx * w
			local z = z0 * (1 - f) + b.z * f + a.dz * v - b.dz * w
			local flare = if k == 2
				then -52 * math.sin(math.pi * math.min(1, u / 0.55)) ^ 2
				else 26 * math.sin(math.pi * math.max(0, (u - 0.38) / 0.62)) ^ 2
			x -= bend.dz * flare
			z += bend.dx * flare
			local y = y0 * (1 - f) + b.y * f + a.slope * v - b.slope * w
			local depth = if k == 1 then 1 else 12
			return x, y - depth * math.sin(math.pi * u) ^ 2, z
		end
		local curve, span = {}, 0
		local ys = {}
		local x, y, z = path(0)
		for i = 0, 96 do
			local u = i / 96
			local X, Y, Z = path(u)
			-- Meet the road at both mouths, matching the banked elevation
			-- even where the bypass overlaps the main shoulder.
			if u < 0.28 or u > 0.58 then
				local p = project(sample(l.from + (l.to - l.from) * u).t, X, Z)
				for _ = 1, 8 do
					p = project(p.t, X, Z)
				end
				local d = dist(p.t)
				local f = math.clamp((math.abs(p.side) - half(d) - 9) / 21, 0, 1)
				local road = base(d, p.side) + math.sin(math.pi * u) * 1.15
				Y = road + (Y - road) * f * f * (3 - 2 * f)
			end
			ys[i] = Y
			span += math.sqrt((X - x) ^ 2 + (Y - y) ^ 2 + (Z - z) ^ 2)
			curve[i] = span
			x, y, z = X, Y, Z
		end
		l.span = span
		l.point = function(f)
			local m = math.clamp(f, 0, 1) * span
			local lo, hi = 0, 96
			while hi - lo > 1 do
				local j = math.floor((lo + hi) * 0.5)
				if curve[j] < m then
					lo = j
				else
					hi = j
				end
			end
			local u = (lo + (m - curve[lo]) / (curve[hi] - curve[lo])) / 96
			local x, y, z = path(u)
			local X, _, Z = path(u + 0.00001)
			y = ys[lo] + (ys[hi] - ys[lo]) * (u * 96 - lo)
			local n = math.sqrt((X - x) ^ 2 + (Z - z) ^ 2)
			return {
				x = x,
				y = y,
				z = z,
				dx = (X - x) / n,
				dz = (Z - z) / n,
				slope = (ys[hi] - ys[lo]) / (curve[hi] - curve[lo]),
			}
		end
	end
end

function C.get(id: number)
	if built[id] then
		return built[id]
	end
	local spec = C.routes[id]
	local nodes: { { number } } = spec.nodes
	local n = #nodes
	local pieces = {}
	for k = 0, n - 1 do
		local piece = {}
		for axis = 1, 3 do
			local function coord(j)
				return nodes[(k + j) % n + 1][axis]
					* 100
					* spec.scale
					/ (if axis == 3 then (if id == 3 then 4.25 else 5.4) else 1)
			end
			piece[axis] = cubic(coord(-1), coord(0), coord(1), coord(2))
		end
		pieces[k] = piece
	end
	local function at(t)
		local k = math.floor(t)
		local u = t - k
		local p = pieces[k % n]
		local x, a, ax = term(p[1], u)
		local z, b, bz = term(p[2], u)
		local y, h = term(p[3], u)
		local v = math.sqrt(a * a + b * b)
		return {
			x = x,
			z = z,
			y = y + 120,
			dx = a / v,
			dz = b / v,
			tx = a,
			tz = b,
			ax = ax,
			bz = bz,
			v = v,
			slope = h / v,
			t = t,
			curve = (a * bz - b * ax) / v ^ 3,
		}
	end
	local arc = { [0] = 0 }
	local step = if id == 4 then 4 else 40
	local length = 0
	for j = 1, n * step do
		length += at((j - 0.5) / step).v / step
		arc[j] = length
	end
	local function dist(t)
		local f = (t % n) * step
		local k = math.min(#arc - 1, math.floor(f))
		return math.floor(t / n) * length + arc[k] + (arc[k + 1] - arc[k]) * (f - k)
	end
	local function sample(s)
		local x = s % length
		local a, b = 0, #arc
		while b - a > 1 do
			local m = math.floor((a + b) / 2)
			if arc[m] < x then
				a = m
			else
				b = m
			end
		end
		return at(math.floor(s / length) * n + (a + (x - arc[a]) / (arc[b] - arc[a])) / step)
	end
	local function project(t, x, z)
		local q = at(t)
		for _ = 1, 5 do
			local a, b = x - q.x, z - q.z
			local dt = math.clamp((a * q.tx + b * q.tz) / math.max(1, q.v * q.v - a * q.ax - b * q.bz), -0.075, 0.075)
			if math.abs(dt) < 1e-10 then
				break
			end
			q = at(q.t + dt)
		end
		q.side = (z - q.z) * q.dx - (x - q.x) * q.dz
		return q
	end
	-- Each district starts at an exact arc distance. Flight decks are intentionally
	-- bounded. Outside them the track sits on an unbroken surface of the planet.
	local sectors = ({
		{
			{ 0, "Plain" },
			{ 660, "Rift" },
			{ 1230, "Tunnel" },
			{ 1670, "Plain" },
			{ 2210, "Rift" },
			{ 2700, "Plain" },
			{ 3140, "Carrier" },
			{ 3530, "Bridge" },
			{ 4190, "Plain" },
			{ 4500, "Rift" },
			{ 4910, "Plain" },
			{ 5510, "Tunnel" },
			{ 6050, "Highway" },
			{ 6680, "Plain" },
			{ 7090, "Rift" },
			{ 7590, "Plain" },
		},
		{
			{ 0, "Plain" },
			{ 490, "Tunnel" },
			{ 930, "Rift" },
			{ 1510, "Plain" },
			{ 2120, "Highway" },
			{ 2380, "Carrier" },
			{ 2820, "Bridge" },
			{ 3590, "Plain" },
			{ 3860, "Rift" },
			{ 4560, "Highway" },
			{ 5010, "Plain" },
			{ 5410, "Tunnel" },
			{ 6070, "Plain" },
			{ 6680, "Rift" },
			{ 7220, "Highway" },
			{ 7880, "Plain" },
			{ 8240, "Tunnel" },
			{ 8780, "Rift" },
			{ 9240, "Plain" },
		},
		{
			{ 0, "Plain" },
			{ 610, "Rift" },
			{ 1210, "Plain" },
			{ 1650, "Tunnel" },
			{ 2180, "Plain" },
			{ 2650, "Rift" },
			{ 3160, "Highway" },
			{ 3600, "Plain" },
			{ 4140, "Tunnel" },
			{ 4620, "Rift" },
			{ 4870, "Carrier" },
			{ 5370, "Bridge" },
			{ 6430, "Plain" },
			{ 6970, "Rift" },
			{ 7310, "Tunnel" },
			{ 7800, "Plain" },
			{ 8400, "Rift" },
			{ 8900, "Highway" },
			{ 9410, "Plain" },
			{ 9780, "Tunnel" },
			{ 10320, "Rift" },
			{ 10740, "Plain" },
		},
		{
			{ 0, "Highway" },
			{ 285, "Rift" },
			{ 1080, "Plain" },
			{ 1910, "Rift" },
			{ 3080, "Plain" },
			{ 3420, "Rift" },
			{ 3930, "Tunnel" },
			{ 4260, "Rift" },
			{ 5490, "Plain" },
			{ 6110, "Rift" },
			{ 6560, "Plain" },
			{ 6830, "Rift" },
			{ 7980, "Highway" },
		},
	})[id]
	local function zone(d)
		local x = d % length
		for i = #sectors, 1, -1 do
			if x >= sectors[i][1] then
				return sectors[i][2], x - sectors[i][1], (if sectors[i + 1] then sectors[i + 1][1] else length) - x
			end
		end
		return "Plain", 0, 0
	end
	local widths = ({
		{
			{ 0, 78 },
			{ 338, 94 },
			{ 590, 68 },
			{ 810, 32 },
			{ 1000, 44 },
			{ 1290, 31 },
			{ 1530, 31 },
			{ 1770, 66 },
			{ 2080, 66 },
			{ 2380, 32 },
			{ 2530, 32 },
			{ 2830, 88 },
			{ 3000, 83 },
			{ 3170, 48 },
			{ 3300, 48 },
			{ 3480, 64 },
			{ 3980, 64 },
			{ 4210, 82 },
			{ 4360, 67 },
			{ 4570, 30 },
			{ 4790, 36 },
			{ 5040, 90 },
			{ 5280, 73 },
			{ 5330, 69 },
			{ 5560, 32 },
			{ 5900, 32 },
			{ 6250, 62 },
			{ 6460, 40 },
			{ 6760, 90 },
			{ 6980, 66 },
			{ 7190, 30 },
			{ 7370, 39 },
			{ 7800, 66 },
			{ 8070, 66 },
			{ length - 90, 78 },
		},
		{
			{ 0, 74 },
			{ 230, 77 },
			{ 520, 32 },
			{ 810, 38 },
			{ 991, 44 },
			{ 1180, 54 },
			{ 1450, 54 },
			{ 1600, 64 },
			{ 1880, 86 },
			{ 2170, 37 },
			{ 2260, 43 },
			{ 2450, 46 },
			{ 2670, 64 },
			{ 3180, 64 },
			{ 3420, 42 },
			{ 3650, 74 },
			{ 3890, 33 },
			{ 4060, 47 },
			{ 4490, 47 },
			{ 4690, 52 },
			{ 4860, 38 },
			{ 5120, 72 },
			{ 5250, 65 },
			{ 5480, 30 },
			{ 5750, 30 },
			{ 5970, 36 },
			{ 6350, 90 },
			{ 6570, 65 },
			{ 6890, 29 },
			{ 7080, 41 },
			{ 7330, 56 },
			{ 7580, 47 },
			{ 7780, 48 },
			{ 7970, 72 },
			{ 8140, 54 },
			{ 8390, 26 },
			{ 8620, 32 },
			{ 8940, 47 },
			{ 9130, 32 },
			{ length - 100, 74 },
		},
		{
			{ 0, 70 },
			{ 160, 55 },
			{ 470, 55 },
			{ 680, 33 },
			{ 880, 40 },
			{ 1160, 39 },
			{ 1360, 81 },
			{ 1520, 56 },
			{ 1720, 32 },
			{ 2010, 27 },
			{ 2330, 74 },
			{ 2470, 60 },
			{ 2680, 32 },
			{ 2880, 36 },
			{ 3110, 37 },
			{ 3400, 50 },
			{ 3790, 80 },
			{ 3960, 52 },
			{ 4190, 31 },
			{ 4480, 33 },
			{ 4670, 42 },
			{ 4860, 49 },
			{ 5100, 39 },
			{ 5260, 36 },
			{ 5470, 48 },
			{ 5800, 33 },
			{ 5980, 46 },
			{ 6370, 46 },
			{ 6650, 86 },
			{ 6860, 59 },
			{ 7070, 34 },
			{ 7270, 38 },
			{ 7510, 27 },
			{ 7730, 40 },
			{ 8010, 72 },
			{ 8220, 48 },
			{ 8410, 26 },
			{ 8610, 42 },
			{ 8960, 32 },
			{ 9230, 48 },
			{ 9440, 71 },
			{ 9660, 44 },
			{ 9840, 27 },
			{ 10120, 34 },
			{ 10340, 45 },
			{ 10550, 32 },
			{ 10800, 64 },
			{ 11430, 64 },
			{ 11640, 83 },
			{ length - 90, 70 },
		},
		{
			{ 0, 86 },
			{ 243, 78 },
			{ 600, 48 },
			{ 950, 58 },
			{ 1210, 94 },
			{ 1500, 94 },
			{ 1750, 94 },
			{ 1950, 61 },
			{ 2200, 60 },
			{ 2590, 49 },
			{ 2780, 43 },
			{ 3120, 93 },
			{ 3340, 104 },
			{ 3660, 53 },
			{ 4020, 57 },
			{ 4330, 73 },
			{ 4510, 62 },
			{ 4790, 53 },
			{ 5200, 43 },
			{ 5550, 70 },
			{ 5800, 102 },
			{ 6080, 93 },
			{ 6390, 54 },
			{ 6580, 86 },
			{ 6810, 66 },
			{ 7180, 56 },
			{ 7430, 43 },
			{ 7720, 56 },
			{ 7980, 78 },
			{ 8400, 86 },
		},
	})[id]
	-- Each racing line has three inset bypasses in addition to the long aerial branch.
	-- The acceleration lane follows the shorter inner arc of the real banked road.
	local lanes = {}
	for k, u in
		ipairs(({
			{ { 810, 1280, -1, "Gate" }, { 2990, 3430, -1, "Hidden" }, { 7040, 7480, -1, "Drift" } },
			{ { 2070, 2530, 1, "Drift" }, { 6560, 7040, 1, "Gate" }, { 8460, 8880, -1, "Hidden" } },
			{ { 1520, 2020, 1, "Gate" }, { 2830, 3320, 1, "Hidden" }, { 9920, 10460, -1, "Drift" } },
			{ { 2200, 2940, 1, "Drift" }, { 4510, 5550, -1, "Gate" } },
		})[id])
	do
		local number = if u[4] == "Gate" then 1 elseif u[4] == "Drift" then 2 else 3
		lanes[k] = {
			id = k,
			from = u[1],
			to = u[2],
			sign = u[3],
			side = 24 * u[3],
			kind = u[4],
			name = ({ "개폐 격벽", "드리프트", "비밀 통로" })[number],
			color = ({ "energy", "boost", "lamp" })[number],
		}
	end
	local function shutter(age: number)
		local phase = (age + ({ 12, 12, 3, 1 })[id]) % 13
		local open = phase < 8
		local left = if open then 8 - phase else 13 - phase
		-- At the switching instant the lower edge is at 6 studs. Never signal green below that.
		local height = if open
			then math.min(1, 0.5 + math.min(phase, left) / 0.44)
			else math.max(0, 0.5 - math.min(phase - 8, left) / 0.44)
		return open, left, height
	end
	local function originalHalf(d)
		local x = d % length
		local a, b = 1, #widths
		if x >= widths[b][1] then
			return widths[b][2] / 2, 0
		end
		while b - a > 1 do
			local m = math.floor((a + b) / 2)
			if widths[m][1] <= x then
				a = m
			else
				b = m
			end
		end
		local u, v = widths[a], widths[b]
		local span, delta = v[1] - u[1], (v[2] - u[2]) / 2
		local f = (x - u[1]) / span
		return u[2] / 2 + delta * f * f * (3 - 2 * f), delta * 6 * f * (1 - f) / span
	end
	local function half(d)
		local w, dw = originalHalf(d)
		local x = d % length
		if id == 4 then
			-- Flare the approach to each split without widening the rest of the canyon.
			for _, lip in ipairs({ 2200, 4510, 6810 }) do
				local delta = x - lip
				local tail = if lip == 6810 then 325 else 22
				local dist = math.max(-delta, delta - tail, 0)
				if dist < 165 then
					local u = 1 - dist / 165
					local f = u * u * (3 - 2 * u)
					local df = if dist == 0 then 0 else 6 * u * (1 - u) * (if delta < 0 then 1 else -1) / 165
					return w + (36 - w) * f, dw * (1 - f) + (36 - w) * df
				end
			end
			return w, dw
		end
		for _, lane in ipairs(lanes) do
			local distance = math.max(lane.from - x, x - lane.to, 0)
			if distance < 190 then
				local u = 1 - distance / 190
				local f = u * u * (3 - 2 * u)
				local rate = 6 * u * (1 - u) * (if x < lane.from then 1 else -1) / 190
				return w + (36 - w) * f, dw * (1 - f) + (36 - w) * rate
			end
		end
		return w, dw
	end
	-- Bank smoothly into turns, even across the spline's piece boundaries.
	local count = math.ceil(length / 20)
	local grades = {}
	for i = 0, count - 1 do
		local d = i * length / count
		local g = 0
		for j = -3, 3 do
			g += math.clamp(-sample(d + j * 32).curve * 32, -0.18, 0.18) * (4 - math.abs(j)) / 16
		end
		grades[i] = g
	end
	local function bank(d)
		local x = (d % length) * count / length
		local a = math.floor(x)
		local f = x - a
		local m, b, c, n = grades[(a - 1) % count], grades[a % count], grades[(a + 1) % count], grades[(a + 2) % count]
		return b + f * 0.5 * (c - m + f * (2 * m - 5 * b + 4 * c - n + f * (3 * (b - c) + n - m)))
	end
	local jumps, pads, posts = {}, {}, {}
	local function addPad(d, side, width, energy, span)
		local room = math.min(half(d - 14), (half(d + 14))) - width / 2 - 2
		if not span then
			side = math.clamp(side, -room, room)
		end
		table.insert(
			pads,
			{ d = d, side = side, width = width, length = span or 28, kind = if energy then "Energy" else "Speed" }
		)
	end
	local function addPost(d, side, radius, h)
		for _, lane in ipairs(lanes) do
			if d > lane.from - 202 and d < lane.to + 195 and lane.sign * side > 0 then
				return
			end
		end
		table.insert(posts, { d = d, side = side, radius = radius, height = h })
	end
	local lips = ({ { 1870, 7900, 5040 }, { 1270, 4300, 2880 }, { 250, 6050, 6560 }, { [3] = 6810 } })[id]
	for i = if id == 4 then 3 else 1, 3 do
		local d = lips[i]
		local cut = i == 3
		local side = if cut then (if id == 2 or id == 4 then -21 else 21) else 0
		local width = if cut then 18 else half(d) * 2
		local gap = if cut then 168 else 68
		table.insert(jumps, { d = d, side = side, width = width, length = gap, shortcut = cut, ramp = 48, rise = 5 })
		if cut then
			-- Amber lane over the void bypasses paired pylons on the main road.
			local sign = math.sign(side)
			if id == 4 then
				addPost(d + 135, 16, 3.5, 19)
			elseif id == 1 then
				addPost(d + 40, -sign * 10.8, 3.6, 22)
				addPost(d + 126, sign * 9, 2.8, 15)
			else
				-- Align to a clear 11 stud channel, then move back over the centreline.
				for k = 0, 3 do
					addPost(d + 22, -sign * (6.2 + 7.2 * k), 3.8, 13 + k * 2)
				end
				addPost(d + 148, sign * 6.2, 3.8, 20)
			end
			addPad(d - 275, sign * 8, 14, true)
			addPad(({ 6370, 4980, 8940, 7900 })[id] + 30, 0, 14, false, 60)
			pads[#pads].exit = d
		else
			addPad(d - 106, 0, 15, false)
		end
	end
	-- Each line follows the road's right vector in studs. Some ribbons are in
	-- pairs, others sit close to a warning post to reward a precise approach.
	local ribbons = ({
		{
			{ 292, -8 },
			{ 292, 9 },
			{ 495, -8 },
			{ 692, 0, 14 },
			{ 1450, 0 },
			{ 1580, 0 },
			{ 2220, 10 },
			{ 2370, 6 },
			{ 2720, -10, 11, true },
			{ 3170, 0 },
			{ 4050, 0 },
			{ 4220, 0 },
			{ 4500, 0 },
			{ 4740, 6 },
			{ 5000, -10, 11, true },
			{ 5650, -10 },
			{ 6030, 0 },
			{ 6320, 9, 11, true },
			{ 6850, 0 },
			{ 7570, 0 },
			{ 8190, 0 },
		},
		{
			{ 235, -9 },
			{ 235, 9 },
			{ 430, 0 },
			{ 677, 10, 9, true },
			{ 1490, 0 },
			{ 1710, -7 },
			{ 2130, 0 },
			{ 2510, -10 },
			{ 3290, 0 },
			{ 3850, -7, 10, true },
			{ 4070, 0 },
			{ 4490, 8 },
			{ 4910, 0 },
			{ 5450, 7, 10, true },
			{ 5650, 0 },
			{ 5860, 0 },
			{ 6140, -9 },
			{ 6480, 10 },
			{ 6890, 0 },
			{ 7110, -10, 10, true },
			{ 7410, -6 },
			{ 7580, -6 },
			{ 7850, 4 },
			{ 8250, -6 },
			{ 8620, 0, 12, true },
			{ 9240, 0 },
		},
		{
			{ 505, 0 },
			{ 715, 0 },
			{ 996, 8 },
			{ 1370, 0, 10, true },
			{ 1650, -4 },
			{ 1980, 0 },
			{ 2220, -6 },
			{ 2560, 0 },
			{ 2840, 8 },
			{ 3210, -7, 9, true },
			{ 3500, 0 },
			{ 3840, 6 },
			{ 4140, -9 },
			{ 4330, -9 },
			{ 4970, 0 },
			{ 5250, -6, 10, true },
			{ 5610, 0 },
			{ 5780, -7 },
			{ 6350, 0 },
			{ 6410, -9, 11, true },
			{ 6840, -9 },
			{ 7110, -9, 10, true },
			{ 7380, 0 },
			{ 7630, -7 },
			{ 7930, 8 },
			{ 8390, 4, 9, true },
			{ 9080, 0 },
			{ 9720, 0 },
			{ 9970, -7 },
			{ 10590, 0 },
			{ 11540, -6 },
			{ 11740, 0 },
		},
		{
			{ 250, -9 },
			{ 250, 9 },
			{ 530, 0 },
			{ 895, 15, 16, true },
			{ 1140, -14 },
			{ 1320, 0 },
			{ 1600, 0 },
			{ 1880, 12, 16, true },
			{ 2070, 0, 13, true },
			{ 2640, -7, 10, true },
			{ 3040, 0, 13, true },
			{ 3440, 0 },
			{ 3640, 0 },
			{ 4000, -10 },
			{ 4200, 10, 14, true },
			{ 4710, 6, 11, true },
			{ 5030, 4, 10, true },
			{ 5430, 0 },
			{ 5640, -9 },
			{ 5640, 9 },
			{ 5890, 0 },
			{ 6200, 0 },
			{ 6430, -15, 18, true },
			{ 6520, 0, 16, true },
			{ 7230, 0, 10, true },
			{ 7620, 3, 9, true },
			{ 8130, 0 },
		},
	})[id]
	for _, r in ipairs(ribbons) do
		addPad(r[1], r[2], r[3] or 12, r[4])
	end
	local slalom = ({
		{
			{ 600, 1 },
			{ 935, -1 },
			{ 1340, 1 },
			{ 1665, 1 },
			{ 2130, -1 },
			{ 2360, -1 },
			{ 2600, 1 },
			{ 3140, -1 },
			{ 4170, -1 },
			{ 4690, -1 },
			{ 5365, 1 },
			{ 5490, 1 },
			{ 5920, -1 },
			{ 6240, -1 },
			{ 6770, -1 },
			{ 7050, 1 },
			{ 7495, -1 },
			{ 7700, 1 },
		},
		{
			{ 342, 1 },
			{ 588, -1 },
			{ 720, -1 },
			{ 912, 1 },
			{ 1520, -1 },
			{ 1720, 1 },
			{ 2030, -1 },
			{ 2250, 1 },
			{ 2440, 1 },
			{ 2660, 1 },
			{ 3230, -1 },
			{ 3450, 1 },
			{ 3750, -1 },
			{ 3970, 1 },
			{ 4150, 1 },
			{ 4590, -1 },
			{ 4830, 1 },
			{ 5060, -1 },
			{ 5350, -1 },
			{ 5540, 1 },
			{ 5780, -1 },
			{ 6040, 1 },
			{ 6280, -1 },
			{ 6570, -1 },
			{ 6970, 1 },
			{ 7230, 1 },
			{ 7440, 1 },
			{ 7680, 1 },
			{ 8070, -1 },
			{ 8480, 1 },
			{ 8760, -1 },
			{ 9150, 1 },
		},
		{
			{ 558, 1 },
			{ 784, -1 },
			{ 998, -1 },
			{ 1210, 1 },
			{ 1330, -1 },
			{ 1750, 1 },
			{ 1840, -1 },
			{ 2120, 1 },
			{ 2300, 1 },
			{ 2520, -1 },
			{ 2740, 1 },
			{ 2930, -1 },
			{ 3180, 1 },
			{ 3360, -1 },
			{ 3600, 1 },
			{ 3800, -1 },
			{ 4050, 1 },
			{ 4180, 1 },
			{ 4410, 1 },
			{ 4560, -1 },
			{ 4820, 1 },
			{ 5040, 1 },
			{ 5210, 1 },
			{ 5460, -1 },
			{ 5720, 1 },
			{ 5860, 1 },
			{ 6310, -1 },
			{ 6460, -1 },
			{ 6805, -1 },
			{ 6850, 1 },
			{ 7000, 1 },
			{ 7200, 1 },
			{ 7400, -1 },
			{ 7590, 1 },
			{ 7860, -1 },
			{ 8100, 1 },
			{ 8310, -1 },
			{ 8520, -1 },
			{ 8770, 1 },
			{ 8860, -1 },
			{ 9170, 1 },
			{ 9410, -1 },
			{ 9710, 1 },
			{ 10050, 1 },
			{ 10320, -1 },
			{ 10580, 1 },
			{ 10840, -1 },
			{ 11420, -1 },
			{ 11670, 1 },
		},
		{
			{ 454, -1 },
			{ 745, 1 },
			{ 1170, 1 },
			{ 1330, -1 },
			{ 1810, 1 },
			{ 2360, -1 },
			{ 2500, -1 },
			{ 3120, 1 },
			{ 3560, -1 },
			{ 3880, 1 },
			{ 4100, -1 },
			{ 4770, 1 },
			{ 4990, 1 },
			{ 5700, -1 },
			{ 6100, 1 },
			{ 6320, -1 },
			{ 7000, 1 },
			{ 7440, -1 },
			{ 7670, 1 },
			{ 8180, -1 },
		},
	})[id]
	for i, r in ipairs(slalom) do
		local w = half(r[1])
		local radius = if i % 4 == 0 then 4.2 else 3.1
		local side = math.max(radius + 9.8 - id, math.min(w - radius - 1, w * 0.60))
		addPost(r[1], math.min(w - radius - 0.18, side) * r[2], radius, if i % 4 == 0 then 11 else 23 + 3 * (i % 3))
	end
	table.sort(pads, function(a, b)
		return a.d < b.d
	end)
	table.sort(posts, function(a, b)
		return a.d < b.d
	end)
	table.sort(jumps, function(a, b)
		return a.d < b.d
	end)
	local function base(d, side)
		return sample(d).y + bank(d) * side
	end
	local function height(d, side)
		local y = base(d, side)
		local x = d % length
		for _, j in ipairs(jumps) do
			if x >= j.d - j.ramp and x <= j.d then
				local blend = if j.shortcut then math.clamp((j.width / 2 - math.abs(side - j.side)) / 1.5, 0, 1) else 1
				local f = (x - j.d + j.ramp) / j.ramp
				return y + j.rise * f * f * blend
			end
		end
		return y
	end
	-- A second physical path. Arc-length parameterisation keeps speed continuous
	-- even though race ranking uses equivalent progress along the bypassed bend.
	local depart, merge = lips[3], ({ 6370, 4980, 8940, 7900 })[id]
	local a, b = sample(depart), sample(merge)
	local lane = if id == 2 or id == 4 then -21 else 21
	local x0, z0, y0 = a.x - lane * a.dz, a.z + lane * a.dx, height(depart, lane)
	local reach = ({ 440, 340, 465, 265 })[id]
	local top = ({ 159, 152, 203, 87 })[id]
	local function point(f: number): (number, number, number)
		local h = 1 - f
		local u, v = h * h * (1 + 2 * f), f * f * (3 - 2 * f)
		local m, n = 3 * h * h * f * reach, 3 * h * f * f * reach
		return x0 * u + b.x * v + a.dx * m - b.dx * n,
			y0 * u + b.y * v + 4 * top * h * f,
			z0 * u + b.z * v + a.dz * m - b.dz * n
	end
	local knots: { [number]: { x: number, y: number, z: number, m: number } } = {}
	local total = 0
	local px, py, pz = point(0)
	for i = 0, 160 do
		local x, y, z = point(i / 160)
		total += math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
		knots[i] = { x = x, y = y, z = z, m = total }
		px, py, pz = x, y, z
	end
	local function sky(m)
		local low, high = 0, #knots
		while high - low > 1 do
			local mid = math.floor((low + high) / 2)
			if knots[mid].m < m then
				low = mid
			else
				high = mid
			end
		end
		local c, e = knots[low], knots[high]
		local f = (low + math.clamp((m - c.m) / (e.m - c.m), 0, 1)) / 160
		local x, y, z = point(f)
		local bx, by, bz = point(f + 0.0001)
		local ax, ay, az = point(f - 0.0001)
		local size = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		return { x = x, y = y, z = z, dx = (bx - ax) / size, dz = (bz - az) / size, slope = (by - ay) / size }
	end
	local branch =
		{ from = depart, to = merge, span = total, side = lane, limit = ({ 16, 14, 12, 10 })[id], point = sky }
	if id == 4 then
		forks(lanes, sample, base, project, dist, half)
	end
	-- Laterally travelling machines occupy a marked strip, never the full width.
	local movers = {}
	local machinery = ({
		{ { 402, 1 }, { 2825, -1 }, { 4295, 1 }, { 6810, -1 } },
		{ { 190, -1 }, { 1835, 1 }, { 3670, -1 }, { 5110, 1 }, { 6330, -1 }, { 7950, 1 } },
		{ { 1320, 1 }, { 2310, -1 }, { 3790, 1 }, { 4655, -1 }, { 5685, 1 }, { 8030, -1 }, { 9450, 1 }, { 10960, -1 } },
		{ { 553, -1 }, { 1855, 1 }, { 3230, -1 }, { 4090, 1 }, { 5704, -1 }, { 6350, 1 } },
	})[id]
	for k, u in ipairs(machinery) do
		local d, sign = u[1], u[2]
		local family = ({ { 1, 2, 3, 1 }, { 1, 2, 3, 2, 1, 3 }, { 1, 2, 3, 2, 1, 3, 2, 1 }, { 2, 3, 6, 1, 4, 3 } })[id][k]
		local style = if id == 4 then family else 3 * (id - 1) + family
		local title = ({
			"굴착 버킷",
			"채굴 차량",
			"낙석",
			"화물선",
			"운송 격벽",
			"터빈",
			"빙주 낙하",
			"빙벽",
			"냉각 증기",
		})[style]
		local pt = sample(d)
		local outer = half(d) - 5.6
		local inner = math.min(0, outer - 13)
		local amp = (outer - inner) * 0.5
		table.insert(movers, {
			d = d,
			p = pt,
			sign = sign,
			mid = (outer + inner) * 0.5,
			amp = amp,
			omega = 1.13 + id * 0.24 + (k % 3) * 0.17,
			phase = k * 2.4,
			style = style,
			name = title,
			radius = ({ 3.6, 4, 4.1, 4.2, 4.6, 4.7, 3.85, 4.4, 4 })[style],
			height = 10.8,
			grade = bank(d),
		})
	end
	local function slide(o, seconds)
		local r = o.phase + seconds * o.omega
		if o.style == 1 then
			return o.sign * (o.mid + o.amp * math.sin(r))
		end
		if o.style == 2 or o.style == 4 then
			return o.sign * (o.mid + o.amp * math.sin(r * 0.81 + 0.14 * math.sin(2 * r)))
		end
		if o.style == 6 then
			return o.sign * (o.mid + o.amp * 0.85 * math.cos(r * 0.8))
		end
		if o.style == 8 then
			return o.sign * (o.mid + o.amp * math.clamp(1.38 * math.sin(r * 0.65), -1, 1))
		end
		return o.sign * math.min(5, o.mid)
	end
	-- A positive lift clears the deck. Falling hazards have a tell, a strike and a recovery.
	local function lift(o, seconds)
		local k = o.style
		if k == 3 or k == 7 or k == 5 or k == 9 then
			local f = (seconds * o.omega * 0.134 + o.phase * 0.51) % 1
			if k == 5 then
				return 12 * math.clamp(math.max((0.37 - f) * 7, (f - 0.78) * 7), 0, 1)
			end
			if k == 9 then
				return 13 * math.clamp(math.max((0.4 - f) * 12, (f - 0.85) * 12), 0, 1)
			end
			return 14 * math.clamp(math.max(1 - (f / 0.51) ^ 4, (f - 0.77) * 5.5), 0, 1)
		end
		return 0
	end
	-- name, steering grip, motor response, rolling speed. Blend at transitions.
	local terrain = {
		Sand = { "모래", 0.86, 0.94, 0.98 },
		Salt = { "염전", 1.04, 1.04, 1.015 },
		Snow = { "설원", 0.81, 0.95, 0.985 },
		Ice = { "빙판", 0.60, 0.91, 1.018 },
		Road = { "고속로", 1.10, 1.08, 1.045 },
		Steel = { "합금", 1.14, 1.04, 1 },
		Rock = { "암반", 1, 1, 1 },
	}
	local function surface(d)
		local name = zone(d)
		if name == "Highway" or name == "Bridge" then
			return terrain.Road
		end
		if name == "Carrier" then
			return terrain.Steel
		end
		if id == 3 and (name == "Tunnel" or name == "Rift") then
			return terrain.Ice
		end
		if name == "Plain" then
			if id == 4 then
				return terrain.Sand
			end
			return if id == 1 then terrain.Sand elseif id == 2 then terrain.Salt else terrain.Snow
		end
		return terrain.Rock
	end
	local r = {
		lanes = lanes,
		shutter = shutter,
		lift = lift,
		movers = movers,
		slide = slide,
		branch = branch,
		surface = surface,
		half = half,
		sectors = sectors,
		zone = zone,
		id = id,
		spec = spec,
		at = at,
		n = n,
		length = length,
		dist = dist,
		sample = sample,
		project = project,
		w = spec.width,
		laps = 3,
		height = height,
		bank = bank,
		base = base,
		pads = pads,
		posts = posts,
		jumps = jumps,
	}
	built[id] = r
	return r
end
return C
