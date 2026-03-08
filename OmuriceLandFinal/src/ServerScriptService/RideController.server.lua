-- ============================================================
-- RideController.server.lua  (v2)
-- 貼る場所: ServerScriptService > RideController (Script)
-- ✅ コーヒーカップ 5台 → Seatに乗ると回転（乗客ごと移動）
-- ✅ ゴーカート 4台 → VehicleSeat で自分で運転 (WASD)
-- ✅ メリーゴーランド → Seatに乗って一緒に回転（上下あり）
-- ✅ 観覧車 → Seatに乗って高く回る
-- ✅ ミニ列車 → Seatに座ってパーク内をぐるり一周
-- ✅ 全アトラクション乗降通知付き
-- ============================================================
local Players      = game:GetService("Players")
local RS           = game:GetService("ReplicatedStorage")
local TW           = game:GetService("TweenService")
local RunService   = game:GetService("RunService")

-- GameManagerのEventsを待つ
local EV      = RS:WaitForChild("Events", 30)
local evNotif = EV:WaitForChild("ShowNotif", 20)

local function notify(p, msg, col)
	if p and evNotif then evNotif:FireClient(p, {msg=msg, color=col or "Yellow"}) end
end

-- ============================================================
-- ユーティリティ
-- ============================================================
local function P(t)
	local p = Instance.new("Part")
	p.Anchored   = (t.anc ~= false)
	p.CanCollide = (t.col ~= false)
	p.Size       = t.size  or Vector3.new(4,1,4)
	p.CFrame     = t.cf    or CFrame.new(t.pos or Vector3.new())
	p.Color      = t.color or Color3.fromRGB(200,200,200)
	p.Material   = t.mat   or Enum.Material.SmoothPlastic
	p.Name       = t.name  or "Part"
	if t.shape then p.Shape = t.shape end
	p.CastShadow = (t.shadow ~= false)
	p.Parent     = t.par   or workspace
	return p
end

local function cyl(x,y,z, rad, h, col, par)
	return P{
		size  = Vector3.new(rad*2, h, rad*2),
		pos   = Vector3.new(x,y,z),
		color = col,
		shape = Enum.PartType.Cylinder,
		par   = par,
	}
end

local function addLabel(part, text, w, h)
	local bb = Instance.new("BillboardGui")
	bb.Size        = UDim2.new(0, w or 180, 0, h or 48)
	bb.StudsOffset = Vector3.new(0, (part.Size.Y/2 or 1) + 1.2, 0)
	bb.AlwaysOnTop = false
	bb.Parent      = part
	local lb = Instance.new("TextLabel")
	lb.Size                   = UDim2.new(1,0,1,0)
	lb.BackgroundColor3       = Color3.fromRGB(20,8,0)
	lb.BackgroundTransparency = 0.25
	lb.Text                   = text
	lb.TextColor3             = Color3.fromRGB(255,230,60)
	lb.TextScaled             = true
	lb.Font                   = Enum.Font.GothamBold
	lb.Parent                 = lb.Parent or bb
	lb.Parent                 = bb
end

local function addLight(part, col, bright, range)
	local l = Instance.new("PointLight")
	l.Color      = col    or Color3.fromRGB(255,220,150)
	l.Brightness = math.min(bright or 0.7, 1.0)
	l.Range      = math.min(range  or 10,  14)
	l.Parent     = part
end

-- 乗り物専用フォルダ
local rideCtrl = workspace:FindFirstChild("RideCtrl") or Instance.new("Folder")
rideCtrl.Name   = "RideCtrl"
rideCtrl.Parent = workspace

-- ============================================================
-- ① コーヒーカップ乗車システム（完全版）
-- WorldBuilderのコーヒーカップの上に Seat を追加して回転
-- 位置: ccX=-150, ccZ=200
-- ============================================================
local CC_CENTER = Vector3.new(-150, 1.5, 200)
local CUP_COLORS = {
	Color3.fromRGB(218,38,38),   -- 赤
	Color3.fromRGB(28,98,218),   -- 青
	Color3.fromRGB(255,198,0),   -- 黄
	Color3.fromRGB(28,155,75),   -- 緑
	Color3.fromRGB(228,95,155),  -- ピンク
}

-- プラットフォームベース（回転土台）
P{
	size  = Vector3.new(32, 0.6, 32),
	pos   = CC_CENTER,
	color = Color3.fromRGB(120, 80, 200),
	mat   = Enum.Material.SmoothPlastic,
	name  = "CupPlatform",
	shape = Enum.PartType.Cylinder,
	par   = rideCtrl,
}

local cupModels = {}

for i = 0, 4 do
	local baseAngle = i / 5 * math.pi * 2
	local cx = CC_CENTER.X + math.cos(baseAngle) * 9
	local cz = CC_CENTER.Z + math.sin(baseAngle) * 9
	local col = CUP_COLORS[i + 1]

	-- カップ外側
	local cupBody = P{
		size  = Vector3.new(5, 4.5, 5),
		pos   = Vector3.new(cx, CC_CENTER.Y + 1.5, cz),
		color = col,
		mat   = Enum.Material.SmoothPlastic,
		name  = "CupBody" .. i,
		shape = Enum.PartType.Cylinder,
		par   = rideCtrl,
		anc   = true,
	}
	addLight(cupBody, col, 0.5, 8)

	-- カップ内側（白い内部）
	local cupInner = P{
		size  = Vector3.new(3.5, 5.5, 3.5),
		pos   = Vector3.new(cx, CC_CENTER.Y + 2, cz),
		color = Color3.fromRGB(255, 255, 255),
		mat   = Enum.Material.SmoothPlastic,
		name  = "CupInner" .. i,
		shape = Enum.PartType.Cylinder,
		par   = rideCtrl,
		anc   = true,
	}

	-- 取っ手
	local handleAngle = baseAngle + 0.5
	P{
		size  = Vector3.new(0.8, 2.5, 2.8),
		pos   = Vector3.new(cx + 3.2 * math.cos(handleAngle), CC_CENTER.Y + 2.5,
		                    cz + 3.2 * math.sin(handleAngle)),
		color = col,
		mat   = Enum.Material.SmoothPlastic,
		name  = "CupHandle" .. i,
		par   = rideCtrl,
		anc   = true,
	}

	-- Seat（乗車シート）
	local seat = Instance.new("Seat")
	seat.Name       = "CupSeat" .. i
	seat.Size       = Vector3.new(3.2, 0.5, 3.2)
	seat.CFrame     = CFrame.new(cx, CC_CENTER.Y + 2.5, cz)
	seat.Color      = col
	seat.Material   = Enum.Material.SmoothPlastic
	seat.CanCollide = false
	seat.Anchored   = true
	seat.Parent     = rideCtrl
	addLabel(seat, "☕ 乗る (E)", 110, 40)

	table.insert(cupModels, {
		body      = cupBody,
		inner     = cupInner,
		seat      = seat,
		baseAngle = baseAngle,
		spin      = 0,
	})

	-- 乗車通知
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local plrObj = Players:GetPlayerFromCharacter(occ.Parent)
			if plrObj then
				notify(plrObj, "☕ コーヒーカップに乗ったよ！ぐるぐる回るよ～！", "Pink")
			end
		end
	end)
end

-- コーヒーカップ 公転+自転アニメーション
local cupOrbitAngle = 0
RunService.Heartbeat:Connect(function(dt)
	cupOrbitAngle = cupOrbitAngle + dt * 0.45   -- 公転速度

	for idx, cup in ipairs(cupModels) do
		local baseA  = cup.baseAngle
		local orbitA = baseA + cupOrbitAngle
		local cx     = CC_CENTER.X + math.cos(orbitA) * 9
		local cz     = CC_CENTER.Z + math.sin(orbitA) * 9
		local spinA  = cupOrbitAngle * 2.8           -- 自転速度

		-- カップ全体のCFrame（位置 + 自転）
		local newCF = CFrame.new(cx, CC_CENTER.Y + 1.5, cz)
			* CFrame.Angles(0, spinA + baseA, 0)

		cup.body.CFrame  = newCF * CFrame.new(0, 1.5, 0)
		cup.inner.CFrame = newCF * CFrame.new(0, 2.0, 0)
		cup.seat.CFrame  = newCF * CFrame.new(0, 2.5, 0)
	end
end)

-- コーヒーカップ入場サイン
do
	local signPole = P{
		size  = Vector3.new(0.4, 9, 0.4),
		pos   = Vector3.new(CC_CENTER.X, 4.5, CC_CENTER.Z - 18),
		color = Color3.fromRGB(80, 50, 150),
		mat   = Enum.Material.Metal,
		name  = "CupSignPole",
		par   = rideCtrl,
	}
	local signBoard = P{
		size  = Vector3.new(18, 4, 0.5),
		pos   = Vector3.new(CC_CENTER.X, 9, CC_CENTER.Z - 18),
		color = Color3.fromRGB(180, 80, 220),
		name  = "CupSign",
		par   = rideCtrl,
	}
	addLabel(signBoard, "☕ コーヒーカップ乗り場", 280, 60)
end

-- ============================================================
-- ② ゴーカート（VehicleSeat 自分で運転 WASD）
-- 位置: パーク入口の南 (z=560付近)
-- ============================================================
local KART_STARTS = {
	Vector3.new(-30, 1.5, 555),
	Vector3.new(-10, 1.5, 555),
	Vector3.new( 10, 1.5, 555),
	Vector3.new( 30, 1.5, 555),
}
local KART_COLORS = {
	Color3.fromRGB(218, 38,  38),   -- 赤
	Color3.fromRGB(28,  98,  218),  -- 青
	Color3.fromRGB(255, 198,  0),   -- 黄
	Color3.fromRGB(28,  155, 75),   -- 緑
}

for i, startPos in ipairs(KART_STARTS) do
	local col = KART_COLORS[i]

	-- カートボディ（Anchored=false で物理動作）
	local body = P{
		size  = Vector3.new(5, 1.4, 8),
		pos   = startPos,
		color = col,
		mat   = Enum.Material.SmoothPlastic,
		name  = "KartBody" .. i,
		par   = rideCtrl,
		anc   = false,
	}
	addLight(body, col, 0.5, 6)

	-- フロントバンパー
	P{
		size  = Vector3.new(5, 1.2, 0.8),
		pos   = startPos + Vector3.new(0, 0.1, -4.1),
		color = Color3.fromRGB(40, 40, 40),
		mat   = Enum.Material.SmoothPlastic,
		par   = rideCtrl, name = "KartBump" .. i,
		anc   = false,
	}

	-- 車輪（前×2・後×2）
	local wheelPositions = {
		{-2.9,  0, -2.8},
		{ 2.9,  0, -2.8},
		{-2.9,  0,  2.8},
		{ 2.9,  0,  2.8},
	}
	for _, wp in ipairs(wheelPositions) do
		local whl = P{
			size  = Vector3.new(0.7, 2.2, 2.2),
			pos   = startPos + Vector3.new(wp[1], wp[2] - 0.3, wp[3]),
			color = Color3.fromRGB(25, 25, 25),
			mat   = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			name  = "KartWheel" .. i,
			par   = rideCtrl,
			anc   = false,
		}
		local weld = Instance.new("WeldConstraint")
		weld.Part0  = body
		weld.Part1  = whl
		weld.Parent = body
	end

	-- エンジンカバー（前部）
	P{
		size  = Vector3.new(4.2, 0.8, 3),
		pos   = startPos + Vector3.new(0, 1.2, -2.5),
		color = Color3.fromRGB(200, 200, 200),
		mat   = Enum.Material.SmoothPlastic,
		par   = rideCtrl, name = "KartHood" .. i,
		anc   = false,
	}

	-- VehicleSeat（乗って運転できる）
	local vs = Instance.new("VehicleSeat")
	vs.Name           = "KartSeat" .. i
	vs.Size           = Vector3.new(3.8, 0.6, 3.5)
	vs.CFrame         = CFrame.new(startPos + Vector3.new(0, 1.5, 0.8))
	vs.Color          = Color3.fromRGB(245, 245, 245)
	vs.Material       = Enum.Material.SmoothPlastic
	vs.MaxSpeed       = 45
	vs.Torque         = 10000
	vs.TurnSpeed      = 3.0
	vs.HeadsUpDisplay = false
	vs.Parent         = rideCtrl

	local weldSeat = Instance.new("WeldConstraint")
	weldSeat.Part0  = body
	weldSeat.Part1  = vs
	weldSeat.Parent = body
	addLabel(vs, "🏎️ 乗って運転！(WASD)", 200, 48)

	-- 乗車通知
	vs:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = vs.Occupant
		if occ then
			local plrObj = Players:GetPlayerFromCharacter(occ.Parent)
			if plrObj then
				notify(plrObj,
					"🏎️ ゴーカートに乗った！WASDで運転しよう！アクセルはW！", "Gold")
			end
		end
	end)
end

-- ゴーカートエリアのサイン・フェンス
do
	local signBoard = P{
		size  = Vector3.new(22, 0.4, 5),
		pos   = Vector3.new(0, 0.7, 544),
		color = Color3.fromRGB(40, 40, 40),
		mat   = Enum.Material.SmoothPlastic,
		name  = "KartSign",
		par   = rideCtrl,
	}
	addLabel(signBoard, "🏎️ ゴーカート乗り場 - WASD で運転！", 340, 54)

	-- スタートライン
	for ix = -5, 5 do
		P{
			size  = Vector3.new(1.8, 0.1, 5),
			pos   = Vector3.new(ix * 2.5 + 0, 0.5, 548),
			color = ix % 2 == 0 and Color3.fromRGB(255,255,255) or Color3.fromRGB(10,10,10),
			mat   = Enum.Material.SmoothPlastic,
			par   = rideCtrl,
		}
	end
end

-- ============================================================
-- ③ メリーゴーランド乗車シート（WorldBuilderの視覚上に追加）
-- 位置: mgX=310, mgZ=-50  高さ3m付近
-- ============================================================
local MG_CENTER = Vector3.new(310, 3, -50)
local mgOrbitAngle = 0
local mgSeats = {}
local MG_COLORS = {
	Color3.fromRGB(255,220,100),
	Color3.fromRGB(255,150,200),
	Color3.fromRGB(150,200,255),
	Color3.fromRGB(150,255,180),
	Color3.fromRGB(255,180,120),
	Color3.fromRGB(200,150,255),
	Color3.fromRGB(255,255,130),
	Color3.fromRGB(180,230,255),
}

for i = 0, 7 do
	local baseA = i / 8 * math.pi * 2
	local hx    = MG_CENTER.X + math.cos(baseA) * 6.5
	local hz    = MG_CENTER.Z + math.sin(baseA) * 6.5

	local seat = Instance.new("Seat")
	seat.Name       = "MgSeat" .. i
	seat.Size       = Vector3.new(2.2, 0.5, 1.8)
	seat.CFrame     = CFrame.new(hx, MG_CENTER.Y + 0.5, hz)
	seat.Color      = MG_COLORS[i + 1]
	seat.Material   = Enum.Material.SmoothPlastic
	seat.CanCollide = false
	seat.Anchored   = true
	seat.Parent     = rideCtrl
	addLabel(seat, "🎠 乗る (E)", 100, 38)
	table.insert(mgSeats, {seat = seat, idx = i})

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local plrObj = Players:GetPlayerFromCharacter(occ.Parent)
			if plrObj then
				notify(plrObj, "🎠 メリーゴーランドに乗ったよ！ゆらゆら楽しいね！", "Pink")
			end
		end
	end)
end

-- メリーゴーランドシート回転（上下動付き）
RunService.Heartbeat:Connect(function(dt)
	mgOrbitAngle = mgOrbitAngle + dt * 0.55

	for _, ms in ipairs(mgSeats) do
		local baseA = ms.idx / 8 * math.pi * 2
		local a     = baseA + mgOrbitAngle
		local hx    = MG_CENTER.X + math.cos(a) * 6.5
		local hz    = MG_CENTER.Z + math.sin(a) * 6.5
		local hy    = MG_CENTER.Y + 0.5
			+ math.sin(mgOrbitAngle * 1.5 + baseA) * 1.5  -- 上下動き

		ms.seat.CFrame = CFrame.new(hx, hy, hz)
			* CFrame.Angles(0, a + math.pi / 2, 0)
	end
end)

-- ============================================================
-- ④ 観覧車 乗車シート（ゆっくり回転・景色を楽しむ）
-- 位置: fwX=-310, fwZ=-50  中心高さ35m
-- ============================================================
local FW_CENTER = Vector3.new(-310, 35, -50)
local fwAngle   = 0
local fwSeats   = {}

for i = 0, 7 do
	-- 4カ所に乗り物シートを置く（正面側だけ: i%2==0 で絞る）
	if i % 2 == 0 then
		local a   = i / 8 * math.pi * 2
		local sx  = FW_CENTER.X + math.cos(a) * 28
		local sy  = FW_CENTER.Y + math.sin(a) * 28

		-- ゴンドラベース
		local gondola = P{
			size  = Vector3.new(4.5, 4.5, 2.5),
			pos   = Vector3.new(sx, sy, FW_CENTER.Z - 1),
			color = ({Color3.fromRGB(218,38,38),Color3.fromRGB(28,98,218),
			          Color3.fromRGB(255,198,0),Color3.fromRGB(28,155,75)})[i/2 + 1],
			mat   = Enum.Material.SmoothPlastic,
			name  = "Gondola" .. i,
			par   = rideCtrl,
			anc   = true,
		}
		addLight(gondola, Color3.fromRGB(255,240,200), 0.6, 8)

		-- 乗車Seat
		local seat = Instance.new("Seat")
		seat.Name       = "FwSeat" .. i
		seat.Size       = Vector3.new(3.8, 0.5, 1.8)
		seat.CFrame     = CFrame.new(sx, sy - 1.5, FW_CENTER.Z - 1)
		seat.Color      = Color3.fromRGB(100, 180, 255)
		seat.Material   = Enum.Material.SmoothPlastic
		seat.Anchored   = true
		seat.CanCollide = false
		seat.Parent     = rideCtrl
		addLabel(seat, "🎡 乗る (E)", 95, 38)

		table.insert(fwSeats, {seat = seat, gondola = gondola, baseA = a})

		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occ = seat.Occupant
			if occ then
				local plrObj = Players:GetPlayerFromCharacter(occ.Parent)
				if plrObj then
					notify(plrObj, "🎡 観覧車に乗ったよ！高いところからの景色を楽しんでね！", "Cyan")
				end
			end
		end)
	end
end

-- 観覧車回転（ゆっくり）
RunService.Heartbeat:Connect(function(dt)
	fwAngle = fwAngle + dt * 0.12

	for _, fw in ipairs(fwSeats) do
		local a  = fw.baseA + fwAngle
		local sx = FW_CENTER.X + math.cos(a) * 28
		local sy = FW_CENTER.Y + math.sin(a) * 28
		fw.gondola.CFrame = CFrame.new(sx, sy,     FW_CENTER.Z - 1)
		fw.seat.CFrame    = CFrame.new(sx, sy - 1.5, FW_CENTER.Z - 1)
	end
end)

-- ============================================================
-- ⑤ ミニ列車（パーク内一周）
-- VehicleSeatで乗って自動走行のような感じで動く
-- 位置: 中央広場を周回するコース（半径80の円形）
-- ============================================================
local TRAIN_RADIUS = 85
local TRAIN_CENTER = Vector3.new(0, 1.5, 0)
local trainAngle   = 0

-- 機関車ボディ
local trainBody = P{
	size  = Vector3.new(8, 4, 14),
	pos   = Vector3.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y, TRAIN_CENTER.Z),
	color = Color3.fromRGB(180, 30, 30),
	mat   = Enum.Material.SmoothPlastic,
	name  = "TrainBody",
	par   = rideCtrl,
	anc   = true,
}
addLight(trainBody, Color3.fromRGB(255,200,100), 0.7, 10)

-- 煙突
local chimney = P{
	size  = Vector3.new(1.5, 4, 1.5),
	pos   = Vector3.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y + 4, TRAIN_CENTER.Z - 4),
	color = Color3.fromRGB(50, 50, 50),
	mat   = Enum.Material.SmoothPlastic,
	name  = "TrainChimney",
	par   = rideCtrl,
	anc   = true,
}

-- 煙エフェクト
local smoke = Instance.new("ParticleEmitter")
smoke.Color         = ColorSequence.new(Color3.fromRGB(200,200,200))
smoke.LightEmission = 0
smoke.Lifetime      = NumberRange.new(1.5, 3.0)
smoke.Rate          = 20
smoke.Speed         = NumberRange.new(3, 6)
smoke.SpreadAngle   = Vector2.new(30, 30)
smoke.Size          = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.5),
	NumberSequenceKeypoint.new(1, 2.0),
})
smoke.Transparency  = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.1),
	NumberSequenceKeypoint.new(1, 1.0),
})
smoke.Parent = chimney

-- 客車1
local car1 = P{
	size  = Vector3.new(8, 3.5, 12),
	pos   = Vector3.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y, TRAIN_CENTER.Z + 16),
	color = Color3.fromRGB(255, 200, 0),
	mat   = Enum.Material.SmoothPlastic,
	name  = "TrainCar1",
	par   = rideCtrl,
	anc   = true,
}
addLight(car1, Color3.fromRGB(255,255,150), 0.5, 8)

-- 客車2
local car2 = P{
	size  = Vector3.new(8, 3.5, 12),
	pos   = Vector3.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y, TRAIN_CENTER.Z + 30),
	color = Color3.fromRGB(100, 200, 100),
	mat   = Enum.Material.SmoothPlastic,
	name  = "TrainCar2",
	par   = rideCtrl,
	anc   = true,
}
addLight(car2, Color3.fromRGB(200,255,200), 0.5, 8)

-- 列車乗車シート（VehicleSeat → 乗ると列車と一緒に動く）
local trainSeat = Instance.new("Seat")
trainSeat.Name       = "TrainSeat"
trainSeat.Size       = Vector3.new(6, 0.5, 10)
trainSeat.CFrame     = CFrame.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y + 2.3,
	TRAIN_CENTER.Z + 16)
trainSeat.Color      = Color3.fromRGB(200, 160, 80)
trainSeat.Material   = Enum.Material.SmoothPlastic
trainSeat.Anchored   = true
trainSeat.CanCollide = false
trainSeat.Parent     = rideCtrl
addLabel(trainSeat, "🚂 ミニ列車に乗る (E)", 220, 50)

-- 列車Seat2
local trainSeat2 = Instance.new("Seat")
trainSeat2.Name       = "TrainSeat2"
trainSeat2.Size       = Vector3.new(6, 0.5, 10)
trainSeat2.CFrame     = CFrame.new(TRAIN_CENTER.X + TRAIN_RADIUS, TRAIN_CENTER.Y + 2.3,
	TRAIN_CENTER.Z + 30)
trainSeat2.Color      = Color3.fromRGB(170, 220, 170)
trainSeat2.Material   = Enum.Material.SmoothPlastic
trainSeat2.Anchored   = true
trainSeat2.CanCollide = false
trainSeat2.Parent     = rideCtrl

-- 列車の車輪（装飾）
for _, t in ipairs({trainBody, car1, car2}) do
	for _, dz in ipairs({-5, 5}) do
		for _, dx in ipairs({-4.5, 4.5}) do
			P{
				size  = Vector3.new(0.8, 2.4, 2.4),
				pos   = t.Position + Vector3.new(dx, -1.5, dz),
				color = Color3.fromRGB(20, 20, 20),
				shape = Enum.PartType.Cylinder,
				mat   = Enum.Material.SmoothPlastic,
				par   = rideCtrl,
				name  = "TrainWheel",
				anc   = true,
			}
		end
	end
end

-- 列車乗車通知
trainSeat:GetPropertyChangedSignal("Occupant"):Connect(function()
	local occ = trainSeat.Occupant
	if occ then
		local plrObj = Players:GetPlayerFromCharacter(occ.Parent)
		if plrObj then
			notify(plrObj, "🚂 ミニ列車に乗ったよ！パークをぐるっと一周！", "Yellow")
		end
	end
end)

-- 列車走行アニメーション（円軌道）
-- 列車本体の各パーツのオフセット
local TRAIN_PARTS = {
	{part = trainBody,  seat = nil,       offsetZ =  0},
	{part = chimney,    seat = nil,       offsetZ = -4},
	{part = car1,       seat = trainSeat, offsetZ = 16},
	{part = car2,       seat = trainSeat2,offsetZ = 30},
}

RunService.Heartbeat:Connect(function(dt)
	trainAngle = trainAngle + dt * 0.22   -- 列車速度

	for _, entry in ipairs(TRAIN_PARTS) do
		local angleOffset = entry.offsetZ / TRAIN_RADIUS
		local a    = trainAngle - angleOffset
		local tx   = TRAIN_CENTER.X + math.cos(a) * TRAIN_RADIUS
		local tz   = TRAIN_CENTER.Z + math.sin(a) * TRAIN_RADIUS
		local yaw  = math.atan2(-math.cos(a), math.sin(a))

		local cf = CFrame.new(tx, TRAIN_CENTER.Y, tz)
			* CFrame.Angles(0, yaw, 0)

		entry.part.CFrame = cf

		if entry.seat then
			entry.seat.CFrame = cf * CFrame.new(0, 2.3, 0)
		end
	end
end)

-- 列車サイン（乗り場）
do
	local trainSignBase = P{
		size  = Vector3.new(22, 0.4, 5),
		pos   = Vector3.new(TRAIN_CENTER.X + TRAIN_RADIUS + 10, 1, TRAIN_CENTER.Z),
		color = Color3.fromRGB(50, 50, 50),
		mat   = Enum.Material.SmoothPlastic,
		name  = "TrainSign",
		par   = rideCtrl,
	}
	addLabel(trainSignBase, "🚂 ミニ列車乗り場 - 近づいてEを押す！", 360, 54)
end

-- ============================================================
-- 印字確認
-- ============================================================
print("[RideController] ✅ v2 起動完了！")
print("  ☕ コーヒーカップ5台 (回転乗車)")
print("  🏎️ ゴーカート4台 (VehicleSeat WASD運転)")
print("  🎠 メリーゴーランド乗車シート8席")
print("  🎡 観覧車ゴンドラ4個 (乗車可)")
print("  🚂 ミニ列車 パーク一周 (乗車可)")
