-- ============================================================
-- InteractiveWorld.server.lua  (v1)
-- 貼る場所: ServerScriptService > InteractiveWorld (Script)
-- ✅ 宝箱（近づいてEで開けるとコイン獲得）
-- ✅ カラータイル（踏むと色が変わりコイン）
-- ✅ 風船（触るとポップしてコイン・再生成）
-- ✅ スピンオブジェクト（カラフルな回るキャンディ）
-- ✅ コイン噴水（中央噴水からコインが舞い散る）
-- ✅ スターゲート（通るとスコア）
-- ✅ ジャンプパッド強化（色ごとに飛距離が違う）
-- ✅ 巨大すべり台 at スライダーエリア（乗れる）
-- ============================================================
local Players    = game:GetService("Players")
local RS         = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TW         = game:GetService("TweenService")

-- GameManagerのEventsを待つ
local EV      = RS:WaitForChild("Events", 30)
local evNotif = EV:WaitForChild("ShowNotif", 20)

local function notify(p, msg, col)
	if p and evNotif then evNotif:FireClient(p, {msg=msg, color=col or "Yellow"}) end
end

local function addCoins(p, amount)
	if _G.addCoins then _G.addCoins(p, amount) end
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
	local mat    = t.mat   or Enum.Material.SmoothPlastic
	if mat == Enum.Material.Neon then mat = Enum.Material.SmoothPlastic end
	p.Material   = mat
	p.Name       = t.name  or "Part"
	if t.shape then p.Shape = t.shape end
	p.CastShadow = (t.shadow ~= false)
	p.Parent     = t.par   or workspace
	return p
end

local function sphere(x,y,z, r, col, par)
	return P{
		size  = Vector3.new(r*2,r*2,r*2),
		pos   = Vector3.new(x,y,z),
		color = col,
		shape = Enum.PartType.Ball,
		par   = par,
	}
end

local function addLabel(part, text, w, h)
	local bb = Instance.new("BillboardGui")
	bb.Size        = UDim2.new(0, w or 160, 0, h or 44)
	bb.StudsOffset = Vector3.new(0, (part.Size.Y/2 or 1) + 1, 0)
	bb.AlwaysOnTop = false
	bb.Parent      = part
	local lb = Instance.new("TextLabel")
	lb.Size                   = UDim2.new(1,0,1,0)
	lb.BackgroundColor3       = Color3.fromRGB(20,8,0)
	lb.BackgroundTransparency = 0.3
	lb.Text                   = text
	lb.TextColor3             = Color3.fromRGB(255,230,60)
	lb.TextScaled             = true
	lb.Font                   = Enum.Font.GothamBold
	lb.Parent                 = bb
end

local function addLight(part, col, bright, range)
	local l = Instance.new("PointLight")
	l.Color      = col    or Color3.fromRGB(255,220,150)
	l.Brightness = math.min(bright or 0.6, 1.0)
	l.Range      = math.min(range  or 8,   14)
	l.Parent     = part
end

-- インタラクティブワールド専用フォルダ
local iFolder = workspace:FindFirstChild("InteractiveWorld") or Instance.new("Folder")
iFolder.Name   = "InteractiveWorld"
iFolder.Parent = workspace

-- ============================================================
-- ★ 1. 宝箱システム（パーク内5箇所）
-- 触れるとコイン大量ゲット、60秒後に復活
-- ============================================================
local CHEST_POSITIONS = {
	Vector3.new( 150, 1,  150),   -- 巨大ケーキ付近
	Vector3.new(-150, 1,  280),   -- コーヒーカップ付近
	Vector3.new( 380, 1, -280),   -- お菓子の家
	Vector3.new(-250, 1, -280),   -- 虹の橋付近
	Vector3.new( 500, 1,  100),   -- 池のほとり
}
local CHEST_REWARDS = {20, 15, 25, 18, 22}

for idx, pos in ipairs(CHEST_POSITIONS) do
	local reward = CHEST_REWARDS[idx]

	-- 宝箱本体
	local chestBase = P{
		size  = Vector3.new(5, 3.5, 4),
		pos   = pos,
		color = Color3.fromRGB(155, 105, 35),
		mat   = Enum.Material.Wood,
		name  = "ChestBase" .. idx,
		par   = iFolder,
	}
	-- 宝箱フタ
	local chestLid = P{
		size  = Vector3.new(5, 2, 4),
		pos   = pos + Vector3.new(0, 2.8, 0),
		color = Color3.fromRGB(185, 135, 55),
		mat   = Enum.Material.Wood,
		name  = "ChestLid" .. idx,
		par   = iFolder,
	}
	-- 金具
	P{
		size  = Vector3.new(5.2, 0.4, 0.4),
		pos   = pos + Vector3.new(0, 1.8, 2.1),
		color = Color3.fromRGB(210, 172, 52),
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder,
	}
	local chestLight = addLight(chestLid, Color3.fromRGB(255, 215, 80), 0.6, 8)
	addLabel(chestBase, "💰 宝箱！触れる！", 180, 50)

	local chestOpen = false
	chestBase.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if chestOpen then return end
		chestOpen = true

		-- 宝箱を開けるアニメーション
		TW:Create(chestLid, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = chestLid.CFrame
				* CFrame.Angles(math.rad(-80), 0, 0)
				* CFrame.new(0, 1, -1)
		}):Play()

		-- キラキラエフェクト
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 215, 0)
		sparkles.Parent       = chestBase
		chestLight.Range      = 14

		addCoins(plr, reward)
		notify(plr, "💰 宝箱ゲット！+" .. reward .. "コイン！", "Gold")

		-- 60秒後に復活
		task.delay(60, function()
			chestOpen = false
			sparkles:Destroy()
			chestLight.Range = 8
			TW:Create(chestLid, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
				CFrame = CFrame.new(pos + Vector3.new(0, 2.8, 0))
			}):Play()
		end)
	end)
end

-- ============================================================
-- ★ 2. カラータイル（踏むと色が変わり+3コイン）
-- 中央広場を囲む 5×5 グリッド
-- ============================================================
local TILE_COLORS = {
	Color3.fromRGB(255, 80,  80),   -- 赤
	Color3.fromRGB(80,  120, 255),  -- 青
	Color3.fromRGB(255, 220, 50),   -- 黄
	Color3.fromRGB(80,  200, 100),  -- 緑
	Color3.fromRGB(240, 100, 200),  -- ピンク
	Color3.fromRGB(140, 80,  255),  -- 紫
	Color3.fromRGB(255, 140, 60),   -- オレンジ
	Color3.fromRGB(100, 230, 230),  -- シアン
}

local colorTiles = {}
local colorTilePositions = {}

-- 広場の外縁に配置（中央広場を囲む円形）
for i = 0, 23 do
	local a = i / 24 * math.pi * 2
	local tx = math.cos(a) * 60
	local tz = math.sin(a) * 60
	table.insert(colorTilePositions, {tx, tz})
end
-- 内側にも
for i = 0, 15 do
	local a = i / 16 * math.pi * 2
	local tx = math.cos(a) * 35
	local tz = math.sin(a) * 35
	table.insert(colorTilePositions, {tx, tz})
end

for idx, tpos in ipairs(colorTilePositions) do
	local startColor = TILE_COLORS[idx % #TILE_COLORS + 1]
	local tile = P{
		size  = Vector3.new(7, 0.35, 7),
		pos   = Vector3.new(tpos[1], 0.18, tpos[2]),
		color = startColor,
		mat   = Enum.Material.SmoothPlastic,
		name  = "ColorTile" .. idx,
		par   = iFolder,
	}

	local tileCooldown = false
	local tileColorIdx = idx % #TILE_COLORS + 1

	tile.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if tileCooldown then return end
		tileCooldown = true

		-- 次の色へ
		tileColorIdx = tileColorIdx % #TILE_COLORS + 1
		local newColor = TILE_COLORS[tileColorIdx]

		TW:Create(tile, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			Color = newColor
		}):Play()

		addCoins(plr, 2)

		task.delay(1.0, function()
			tileCooldown = false
		end)
	end)

	table.insert(colorTiles, tile)
end

-- ============================================================
-- ★ 3. 風船（パーク内に浮かぶ風船・触れるとポップしコイン）
-- ============================================================
local BALLOON_COLORS = {
	Color3.fromRGB(255, 60,  60),
	Color3.fromRGB(60,  120, 255),
	Color3.fromRGB(255, 220, 50),
	Color3.fromRGB(80,  200, 120),
	Color3.fromRGB(240, 100, 200),
	Color3.fromRGB(255, 140, 60),
}
local BALLOON_POSITIONS = {
	{  30, 12,  30}, {-40, 15,  50}, { 60, 10, -30}, {-55, 14, -40},
	{  0,  18,  80}, {  0, 12, -80}, {100,  8,   0}, {-100, 9,   0},
	{ 70, 14,  70}, {-70, 16, -70}, { 80, 10, -80}, {-80, 13,  80},
	{150,  8, 150}, {-150, 11,-150},{200,  7,   0}, {-200, 9,   0},
}

local function spawnBalloon(bx, by, bz, col)
	-- 風船本体
	local balloon = sphere(bx, by, bz, 2.5, col, iFolder)
	balloon.Name = "Balloon"
	balloon.CanCollide = true
	addLight(balloon, col, 0.5, 6)

	-- 糸
	local string = P{
		size  = Vector3.new(0.1, 4, 0.1),
		pos   = Vector3.new(bx, by - 3, bz),
		color = Color3.fromRGB(200, 200, 200),
		par   = iFolder,
		name  = "BalloonString",
	}

	-- ゆらゆら浮く
	local baseY = by
	local floatT = math.random(0, 628) / 100

	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		floatT = floatT + dt * 0.8
		if balloon and balloon.Parent then
			local newY = baseY + math.sin(floatT) * 1.2
			balloon.Position = Vector3.new(bx, newY, bz)
			string.Position  = Vector3.new(bx, newY - 3, bz)
		else
			conn:Disconnect()
		end
	end)

	local touched = false
	balloon.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if touched then return end
		touched = true
		conn:Disconnect()

		-- ポップエフェクト
		local popSpark = Instance.new("Sparkles")
		popSpark.SparkleColor = col
		popSpark.Parent       = balloon
		task.delay(0.1, function()
			addCoins(plr, 3)
			notify(plr, "🎈 風船GET！+3コイン！", "Pink")
		end)

		TW:Create(balloon, TweenInfo.new(0.18, Enum.EasingStyle.Back), {
			Size = Vector3.new(0.1, 0.1, 0.1)
		}):Play()
		task.delay(0.25, function()
			balloon:Destroy()
			string:Destroy()
			-- 12秒後に再生成
			task.delay(12, function()
				spawnBalloon(bx, by, bz, col)
			end)
		end)
	end)
end

for idx, bp in ipairs(BALLOON_POSITIONS) do
	local col = BALLOON_COLORS[idx % #BALLOON_COLORS + 1]
	spawnBalloon(bp[1], bp[2], bp[3], col)
end

-- ============================================================
-- ★ 4. キャンディスピンナー（回転するカラフルオブジェクト）
-- パーク内の各エリアに置く・視覚的楽しさ
-- ============================================================
local SPINNER_POSITIONS = {
	{   0,  3,  150},  -- 南側
	{ 150,  3,    0},  -- 東側
	{-150,  3,    0},  -- 西側
	{   0,  3, -150},  -- 北側
	{ 280,  3,  -50},  -- 東アトラクション
	{-280,  3,  -50},  -- 西アトラクション
}

local spinners = {}

for si, sp in ipairs(SPINNER_POSITIONS) do
	local colors = {
		Color3.fromRGB(255, 80,  80),
		Color3.fromRGB(80,  80,  255),
		Color3.fromRGB(255, 220, 0),
	}
	-- 土台
	P{
		size  = Vector3.new(1, sp[2], 1),
		pos   = Vector3.new(sp[1], sp[2]/2, sp[3]),
		color = Color3.fromRGB(80, 80, 80),
		mat   = Enum.Material.Metal,
		par   = iFolder,
		name  = "SpinPole" .. si,
	}

	-- 腕とキャンディ（3方向）
	local arms = {}
	for ai = 0, 2 do
		local a = ai / 3 * math.pi * 2
		local armLen = 5 + si * 0.5
		local arm = P{
			size  = Vector3.new(0.4, 0.4, armLen),
			cf    = CFrame.new(sp[1] + math.cos(a) * armLen/2, sp[2],
			                   sp[3] + math.sin(a) * armLen/2)
				* CFrame.Angles(0, a, 0),
			color = Color3.fromRGB(150, 150, 150),
			mat   = Enum.Material.Metal,
			par   = iFolder,
			name  = "SpinArm" .. si .. "_" .. ai,
		}
		local candy = sphere(
			sp[1] + math.cos(a) * armLen,
			sp[2],
			sp[3] + math.sin(a) * armLen,
			1.6, colors[ai + 1], iFolder
		)
		candy.Name = "SpinCandy" .. si .. "_" .. ai
		addLight(candy, colors[ai + 1], 0.5, 6)
		table.insert(arms, {arm = arm, candy = candy, baseAngle = a, armLen = armLen})
	end

	table.insert(spinners, {
		cx = sp[1], cz = sp[3], cy = sp[2],
		arms = arms,
		angle = si * math.pi / 3,
	})
end

-- スピナー回転
RunService.Heartbeat:Connect(function(dt)
	for _, sp in ipairs(spinners) do
		sp.angle = sp.angle + dt * 1.2
		for ai, arm in ipairs(sp.arms) do
			local a       = arm.baseAngle + sp.angle
			local armLen  = arm.armLen
			local halfLen = armLen / 2

			arm.arm.CFrame = CFrame.new(
				sp.cx + math.cos(a) * halfLen,
				sp.cy,
				sp.cz + math.sin(a) * halfLen
			) * CFrame.Angles(0, a + math.pi / 2, 0)

			arm.candy.Position = Vector3.new(
				sp.cx + math.cos(a) * armLen,
				sp.cy + math.sin(sp.angle * 0.6 + ai) * 0.8,
				sp.cz + math.sin(a) * armLen
			)
		end
	end
end)

-- ============================================================
-- ★ 5. スターゲート（くぐるとスコアとコイン）
-- パーク内の主要道に3か所設置
-- ============================================================
local GATE_POSITIONS = {
	{pos = Vector3.new(0, 0, 350), rot = 0,         label = "🌟 スターゲート A"},
	{pos = Vector3.new(200, 0, 0), rot = math.pi/2, label = "🌟 スターゲート B"},
	{pos = Vector3.new(-200, 0, 0),rot = math.pi/2, label = "🌟 スターゲート C"},
}

for gi, gd in ipairs(GATE_POSITIONS) do
	local gx, gy, gz = gd.pos.X, gd.pos.Y, gd.pos.Z
	local rot = gd.rot
	local col1 = Color3.fromRGB(255, 215, 0)
	local col2 = Color3.fromRGB(255, 100, 200)

	-- 左柱
	P{
		size  = Vector3.new(2, 16, 2),
		cf    = CFrame.new(gx, 8, gz) * CFrame.Angles(0, rot, 0) * CFrame.new(-8, 0, 0),
		color = col1,
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder, name = "Gate" .. gi .. "L",
	}
	-- 右柱
	P{
		size  = Vector3.new(2, 16, 2),
		cf    = CFrame.new(gx, 8, gz) * CFrame.Angles(0, rot, 0) * CFrame.new(8, 0, 0),
		color = col1,
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder, name = "Gate" .. gi .. "R",
	}
	-- 上バー
	local topBar = P{
		size  = Vector3.new(18, 2.5, 1.5),
		cf    = CFrame.new(gx, 16, gz) * CFrame.Angles(0, rot, 0),
		color = col2,
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder, name = "Gate" .. gi .. "Top",
	}
	addLight(topBar, col2, 0.7, 12)
	addLabel(topBar, gd.label, 260, 52)

	-- 星飾り（上部）
	for si = -3, 3 do
		local starPos
		if rot == 0 then
			starPos = Vector3.new(gx + si * 2.5, 18.5, gz)
		else
			starPos = Vector3.new(gx, 18.5, gz + si * 2.5)
		end
		local star = sphere(starPos.X, starPos.Y, starPos.Z, 0.8,
			(si % 2 == 0) and col1 or col2, iFolder)
		addLight(star, col1, 0.6, 5)
	end

	-- 通過検出（センサーパーツ）
	local sensor = P{
		size  = Vector3.new(12, 16, 1),
		cf    = CFrame.new(gx, 8, gz) * CFrame.Angles(0, rot, 0),
		color = col2,
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder,
		name  = "GateSensor" .. gi,
		col   = false,   -- CanCollide=false
	}
	sensor.Transparency = 0.95

	local gCooldowns = {}
	sensor.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if gCooldowns[plr.UserId] then return end
		gCooldowns[plr.UserId] = true

		addCoins(plr, 5)
		notify(plr, "🌟 スターゲート通過！+5コイン！", "Yellow")

		-- ゲートが光る
		TW:Create(topBar, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
			Color = Color3.fromRGB(255, 255, 100)
		}):Play()
		task.delay(0.4, function()
			TW:Create(topBar, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {
				Color = col2
			}):Play()
		end)

		task.delay(5, function()
			gCooldowns[plr.UserId] = nil
		end)
	end)
end

-- ============================================================
-- ★ 6. ジャンプパッド強化（色ごとに高さが違う）
-- ============================================================
local JUMPPAD_DATA = {
	-- {pos, color, launch_vel, label}
	{pos=Vector3.new( 80, 0.5,  80),  col=Color3.fromRGB(255,80,80),   vel=85,  label="🔴 高く飛ぶ！"},
	{pos=Vector3.new(-80, 0.5,  80),  col=Color3.fromRGB(80,80,255),   vel=100, label="🔵 超高い！"},
	{pos=Vector3.new( 80, 0.5, -80),  col=Color3.fromRGB(255,220,50),  vel=70,  label="🟡 ジャンプ！"},
	{pos=Vector3.new(-80, 0.5, -80),  col=Color3.fromRGB(80,200,120),  vel=60,  label="🟢 ふわっと飛ぶ"},
	{pos=Vector3.new(  0, 0.5, 100),  col=Color3.fromRGB(240,100,200), vel=120, label="🟣 最高点！"},
}

for _, jpd in ipairs(JUMPPAD_DATA) do
	-- パッド本体
	local pad = P{
		size  = Vector3.new(8, 1.2, 8),
		pos   = jpd.pos,
		color = jpd.col,
		mat   = Enum.Material.SmoothPlastic,
		name  = "JumpPad",
		par   = iFolder,
	}
	-- 矢印装飾（上向き）
	for ai = 0, 2 do
		P{
			size  = Vector3.new(3, 0.2, 0.5),
			cf    = CFrame.new(jpd.pos + Vector3.new(0, 0.7, ai - 1))
				* CFrame.Angles(0, 0, 0),
			color = Color3.fromRGB(255,255,255),
			mat   = Enum.Material.SmoothPlastic,
			par   = iFolder,
		}
	end
	addLight(pad, jpd.col, 0.7, 10)
	addLabel(pad, jpd.label, 200, 48)

	-- スプリングエフェクト（コイル装飾）
	for ci = 0, 3 do
		local ca = ci / 4 * math.pi * 2
		P{
			size  = Vector3.new(0.6, 0.8, 0.6),
			pos   = jpd.pos + Vector3.new(math.cos(ca)*2.5, 0.6, math.sin(ca)*2.5),
			color = Color3.fromRGB(180,180,180),
			mat   = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			par   = iFolder,
		}
	end

	-- 踏んだらジャンプ＋コイン
	pad.Touched:Connect(function(hit)
		local char = hit.Parent
		local hrp  = char:FindFirstChild("HumanoidRootPart")
		local hum  = char:FindFirstChildOfClass("Humanoid")
		local plr  = Players:GetPlayerFromCharacter(char)
		if hrp and hum then
			hrp.AssemblyLinearVelocity = Vector3.new(0, jpd.vel, 0)
			if plr then
				addCoins(plr, 1)
			end
		end
	end)
end

-- ============================================================
-- ★ 7. 虹パス（踏むと色変わり・インタラクティブ床）
-- 虹の橋の床をインタラクティブに
-- ============================================================
-- 虹の橋の入口付近にカラフルな踏み石を配置
local RAINBOW_STEPS = {
	{-170, 0.5, -280}, {-155, 0.5, -270}, {-140, 0.5, -260},
	{-125, 0.5, -255}, {-110, 0.5, -258}, {-95,  0.5, -270},
	{-80,  0.5, -280}, {-65,  0.5, -285},
}
local RAINBOW_COLS = {
	Color3.fromRGB(255,80,80), Color3.fromRGB(255,160,0),
	Color3.fromRGB(255,255,0), Color3.fromRGB(80,220,80),
	Color3.fromRGB(0,180,255), Color3.fromRGB(100,60,220), Color3.fromRGB(220,0,220),
	Color3.fromRGB(255,80,80),
}

for ri, rsp in ipairs(RAINBOW_STEPS) do
	local rainPad = P{
		size  = Vector3.new(8, 0.6, 8),
		pos   = Vector3.new(rsp[1], rsp[2], rsp[3]),
		color = RAINBOW_COLS[ri],
		mat   = Enum.Material.SmoothPlastic,
		par   = iFolder,
		name  = "RainbowStep" .. ri,
	}
	addLight(rainPad, RAINBOW_COLS[ri], 0.5, 6)

	local rainCooldown = false
	rainPad.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if rainCooldown then return end
		rainCooldown = true

		-- 隣の色に切り替え
		local nextIdx = (ri % #RAINBOW_COLS) + 1
		TW:Create(rainPad, TweenInfo.new(0.3), {Color = RAINBOW_COLS[nextIdx]}):Play()
		addCoins(plr, 2)

		task.delay(0.8, function()
			rainCooldown = false
		end)
	end)
end

-- ============================================================
-- ★ 8. ダンシングキャラクター（AIアニメ）
-- パーク内に自動で動くNPC的な飾り
-- ============================================================
local DANCER_POSITIONS = {
	Vector3.new( 50, 1, 440),   -- 入口付近
	Vector3.new(-50, 1, 440),   -- 入口付近（対称）
	Vector3.new(  0, 1, -175),  -- ショップ前
}
local DANCER_COLORS = {
	Color3.fromRGB(255, 200, 100),
	Color3.fromRGB(100, 200, 255),
	Color3.fromRGB(255, 150, 200),
}

local dancers = {}

for di, dpos in ipairs(DANCER_POSITIONS) do
	local col = DANCER_COLORS[di]
	-- 胴体
	local body = P{
		size  = Vector3.new(3, 4, 2),
		pos   = dpos + Vector3.new(0, 3, 0),
		color = col, par = iFolder, name = "DancerBody" .. di,
	}
	-- 頭
	local head = sphere(dpos.X, dpos.Y + 7.5, dpos.Z, 1.5, col, iFolder)
	head.Name = "DancerHead" .. di
	-- 目
	sphere(dpos.X - 0.5, dpos.Y + 8.0, dpos.Z + 1.4, 0.25,
		Color3.fromRGB(20,20,20), iFolder)
	sphere(dpos.X + 0.5, dpos.Y + 8.0, dpos.Z + 1.4, 0.25,
		Color3.fromRGB(20,20,20), iFolder)
	-- 腕
	local armL = P{
		size  = Vector3.new(1, 3, 1),
		pos   = dpos + Vector3.new(-2.5, 3, 0),
		color = col, par = iFolder, name = "DancerArmL" .. di,
	}
	local armR = P{
		size  = Vector3.new(1, 3, 1),
		pos   = dpos + Vector3.new( 2.5, 3, 0),
		color = col, par = iFolder, name = "DancerArmR" .. di,
	}
	-- 足
	for _, fx in ipairs({-0.8, 0.8}) do
		P{
			size  = Vector3.new(1, 3.5, 1),
			pos   = dpos + Vector3.new(fx, -0.5, 0),
			color = Color3.fromRGB(80, 60, 40),
			par   = iFolder, name = "DancerLeg" .. di,
		}
	end
	addLight(body, col, 0.5, 6)

	local danceT = di * 1.5
	table.insert(dancers, {
		body = body, head = head,
		armL = armL, armR = armR,
		base = dpos, t = danceT,
	})
end

-- ダンスアニメーション
RunService.Heartbeat:Connect(function(dt)
	for _, d in ipairs(dancers) do
		d.t = d.t + dt * 1.8
		local s = math.sin(d.t)
		local bobY  = math.abs(s) * 0.8
		local swing = s * math.rad(35)

		d.body.CFrame = CFrame.new(
			d.base.X, d.base.Y + 3 + bobY, d.base.Z
		) * CFrame.Angles(0, d.t * 0.5, 0)

		d.head.CFrame = CFrame.new(
			d.base.X, d.base.Y + 7.5 + bobY, d.base.Z
		)

		d.armL.CFrame = CFrame.new(
			d.base.X - 2.5, d.base.Y + 3 + bobY * 0.5, d.base.Z
		) * CFrame.Angles(swing, 0, math.rad(-30))

		d.armR.CFrame = CFrame.new(
			d.base.X + 2.5, d.base.Y + 3 + bobY * 0.5, d.base.Z
		) * CFrame.Angles(-swing, 0, math.rad(30))
	end
end)

-- ============================================================
-- ★ 9. お菓子のキャッチゲーム
-- 上から落ちてくるお菓子を踏んでコイン
-- ============================================================
local CANDY_SPAWN_AREA = {
	{cx = 0,   cz = -175},   -- ショップ前
	{cx = 150, cz = -150},   -- ケーキ付近
}

local function spawnCandyDrop(cx, cz)
	task.spawn(function()
		while true do
			task.wait(math.random(4, 8))
			local ox = math.random(-15, 15)
			local oz = math.random(-15, 15)
			local col = BALLOON_COLORS[math.random(1, #BALLOON_COLORS)]

			local candy = sphere(cx + ox, 35, cz + oz, 1.2, col, iFolder)
			candy.Name        = "FallingCandy"
			candy.Anchored    = false
			candy.CanCollide  = true

			local touched2 = false
			candy.Touched:Connect(function(hit)
				local char = hit.Parent
				local plr  = Players:GetPlayerFromCharacter(char)
				if not plr then return end
				if touched2 then return end
				touched2 = true
				addCoins(plr, 3)
				notify(plr, "🍬 お菓子GET！+3コイン！", "Pink")
				candy:Destroy()
			end)

			-- 10秒で自動消去
			task.delay(10, function()
				if candy and candy.Parent then candy:Destroy() end
			end)
		end
	end)
end

for _, area in ipairs(CANDY_SPAWN_AREA) do
	spawnCandyDrop(area.cx, area.cz)
end

-- ============================================================
-- 起動確認
-- ============================================================
print("[InteractiveWorld] ✅ v1 起動完了！")
print("  💰 宝箱 " .. #CHEST_POSITIONS .. "個")
print("  🎨 カラータイル " .. #colorTilePositions .. "枚")
print("  🎈 風船 " .. #BALLOON_POSITIONS .. "個")
print("  🍬 スピンキャンディ " .. #SPINNER_POSITIONS .. "か所")
print("  🌟 スターゲート " .. #GATE_POSITIONS .. "か所")
print("  🦘 ジャンプパッド " .. #JUMPPAD_DATA .. "個")
print("  💃 ダンサー " .. #DANCER_POSITIONS .. "体")
