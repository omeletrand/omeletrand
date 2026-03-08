-- ============================================================
-- CandyCoaster.server.lua  (v5 完全版)
-- 🍭 キャンディコースター — 全10ステージのオビー
-- GameManager の _G.addCoins / _G.setCheckpoint / _G.stageComplete を使用
-- ============================================================
local TweenService = game:GetService("TweenService")
local Players      = game:GetService("Players")
local RS           = game:GetService("ReplicatedStorage")

-- GameManager が Events フォルダを作るまで待つ
local events = RS:WaitForChild("Events", 30)

-- ── キャンディカラー ──────────────────────────────────────
local C = {
	pink     = Color3.fromRGB(255,150,200),
	mint     = Color3.fromRGB(150,255,200),
	lemon    = Color3.fromRGB(255,255,100),
	sky      = Color3.fromRGB(150,220,255),
	lavender = Color3.fromRGB(200,150,255),
	peach    = Color3.fromRGB(255,200,150),
	red      = Color3.fromRGB(255, 80, 80),
	white    = Color3.fromRGB(255,255,255),
	choco    = Color3.fromRGB(160, 90, 30),
	gold     = Color3.fromRGB(255,210, 50),
	green    = Color3.fromRGB(100,220,100),
	orange   = Color3.fromRGB(255,160, 50),
	darkRed  = Color3.fromRGB(160, 20, 20),
	blue     = Color3.fromRGB(100,160,255),
	purple   = Color3.fromRGB(180,100,255),
	teal     = Color3.fromRGB(80,220,200),
}
local CANDY = {C.pink,C.mint,C.lemon,C.sky,C.lavender,C.peach,C.red,C.green,C.orange,C.blue,C.purple,C.teal}

-- ── フォルダ ──────────────────────────────────────────────
local ccFolder = Instance.new("Folder")
ccFolder.Name   = "CandyCoaster"
ccFolder.Parent = workspace

local function makeFolder(name)
	local f = Instance.new("Folder"); f.Name = name; f.Parent = ccFolder; return f
end

-- ── ヘルパー ──────────────────────────────────────────────
local function P(t)
	local p = Instance.new("Part")
	p.Anchored   = (t.anc  ~= false)
	p.CanCollide = (t.col  ~= false)
	p.Size       = t.size  or Vector3.new(4,1,4)
	p.CFrame     = t.cf    or CFrame.new(t.pos or Vector3.new(0,0,0))
	p.Color      = t.color or C.pink
	p.Material   = t.mat   or Enum.Material.SmoothPlastic
	p.Name       = t.name  or "Part"
	if t.shape then p.Shape = t.shape end
	p.Parent     = t.par   or ccFolder
	return p
end

local function W2(t)
	local p = Instance.new("WedgePart")
	p.Anchored   = (t.anc ~= false)
	p.CanCollide = (t.col ~= false)
	p.Size       = t.size  or Vector3.new(4,4,4)
	p.CFrame     = t.cf    or CFrame.new(t.pos or Vector3.new(0,0,0))
	p.Color      = t.color or C.pink
	p.Material   = Enum.Material.SmoothPlastic
	p.Parent     = t.par   or ccFolder
	return p
end

local function sign(part, text, width, col)
	local bb = Instance.new("BillboardGui")
	bb.Size        = UDim2.new(0, width or 200, 0, 60)
	bb.StudsOffset = Vector3.new(0, part.Size.Y/2+0.5, 0)
	bb.Parent      = part
	local lb = Instance.new("TextLabel")
	lb.Size                   = UDim2.new(1,0,1,0)
	lb.BackgroundTransparency = 0.2
	lb.BackgroundColor3       = Color3.fromRGB(240,200,240)
	lb.Text       = text or ""
	lb.TextColor3 = col or C.darkRed
	lb.TextScaled = true
	lb.Font       = Enum.Font.GothamBold
	lb.Parent     = bb
end

local function addSparkles(part)
	local sp = Instance.new("Sparkles"); sp.SparkleColor = C.lemon; sp.Parent = part
end

local function lightPart(part, col)
	local l = Instance.new("PointLight")
	l.Brightness = 0.8; l.Range = 8; l.Color = col or C.lemon; l.Parent = part
end

-- ── コイン生成 ──────────────────────────────────────────
local function makeCoin(parent, pos, amount)
	amount = amount or 5
	local coin = P{
		size  = Vector3.new(2,0.5,2),
		pos   = pos,
		color = C.gold,
		mat   = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		name  = "Coin",
		par   = parent,
	}
	coin.CFrame = CFrame.new(pos) * CFrame.Angles(0,0,math.pi/2)
	addSparkles(coin)
	task.spawn(function()
		while coin and coin.Parent do
			coin.CFrame = coin.CFrame * CFrame.Angles(0, 0.04, 0)
			task.wait(0.05)
		end
	end)
	coin.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr or not coin.Parent then return end
		coin.Parent = nil
		if _G.addCoins then _G.addCoins(plr, amount) end
		task.delay(10, function()
			if coin then coin.Parent = parent end
		end)
	end)
end

-- ── プラットフォーム作成 ──────────────────────────────────
-- 通常プラットフォーム
local function makePlatform(parent, pos, size, col)
	return P{
		size  = size  or Vector3.new(8,1,8),
		pos   = pos,
		color = col   or CANDY[math.random(#CANDY)],
		par   = parent,
		name  = "Platform",
	}
end

-- 動くプラットフォーム
local function makeMovingPlatform(parent, pos, size, col, tgt, t)
	local plat = makePlatform(parent, pos, size, col)
	plat.Anchored = true
	local tw = TweenService:Create(plat,
		TweenInfo.new(t or 2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{CFrame = CFrame.new(tgt)})
	tw:Play()
	return plat
end

-- 落ちるプラットフォーム（踏んだら2.3秒後に消えて10秒後復活）
local function makeFallingPlatform(parent, pos, size, col)
	local plat = makePlatform(parent, pos, size, col or C.orange)
	local falling = false
	plat.Touched:Connect(function(hit)
		if falling then return end
		local char = hit.Parent
		if not Players:GetPlayerFromCharacter(char) then return end
		falling = true
		task.delay(0.6, function()
			-- 落ちる演出（揺れ）
			for i=1,5 do
				plat.Color = (i%2==0) and C.orange or C.red
				task.wait(0.15)
			end
			plat.CanCollide = false
			plat.Transparency = 0.8
			task.delay(10, function()
				plat.Transparency = 0
				plat.CanCollide   = true
				plat.Color        = col or C.orange
				falling = false
			end)
		end)
	end)
	return plat
end

-- スプリングプラットフォーム
local function makeSpringPlatform(parent, pos, col)
	local plat = P{
		size  = Vector3.new(6,1.5,6),
		pos   = pos,
		color = col or C.mint,
		par   = parent,
		name  = "SpringPad",
	}
	P{size=Vector3.new(4,2,4),pos=pos+Vector3.new(0,1,0),
	  color=C.green,par=parent,name="SpringCoil"}
	local bounced = {}
	plat.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if bounced[plr] then return end
		bounced[plr] = true
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.AssemblyLinearVelocity = Vector3.new(0, 85, 0) end
		task.delay(1.5, function() bounced[plr] = nil end)
	end)
	return plat
end

-- チェックポイント
local function makeCheckpoint(parent, pos, stageNum)
	local base = P{
		size  = Vector3.new(6,0.8,6),
		pos   = pos,
		color = C.gold,
		mat   = Enum.Material.SmoothPlastic,
		name  = "Checkpoint",
		par   = parent,
	}
	addSparkles(base)
	lightPart(base, C.gold)
	sign(base, "⭐ ステージ"..stageNum.."スタート", 240, C.darkRed)
	base.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr then return end
		if _G.setCheckpoint then _G.setCheckpoint(plr, stageNum) end
	end)
	return base
end

-- ゴール
local function makeGoal(parent, pos, stageNum)
	local goal = P{
		size  = Vector3.new(8,2,8),
		pos   = pos,
		color = C.gold,
		mat   = Enum.Material.SmoothPlastic,
		name  = "Goal",
		par   = parent,
	}
	addSparkles(goal)
	lightPart(goal, Color3.fromRGB(255,200,0))
	sign(goal, "🌟 ステージ"..stageNum.." クリア！！", 300, C.darkRed)
	local touched = {}
	goal.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr  = Players:GetPlayerFromCharacter(char)
		if not plr or touched[plr] then return end
		touched[plr] = true
		if _G.stageComplete then _G.stageComplete(plr, stageNum) end
		task.delay(4, function() touched[plr] = nil end)
	end)
	return goal
end

-- ============================================================
-- ステージ定数
-- ============================================================
local STAGE_BASE_Y = 100    -- ステージの床Y座標ベース
local STAGE_SEP_Y  = 85     -- ステージ間の高さ差
local STAGE_BASE_X = 320    -- ステージ群のX座標

local stageThemes = {
	{mainCol=C.pink,    subCol=C.mint,    name="🍓 イチゴの丘"},
	{mainCol=C.mint,    subCol=C.sky,     name="🌿 ミントの森"},
	{mainCol=C.lemon,   subCol=C.peach,   name="🍋 レモンの空"},
	{mainCol=C.sky,     subCol=C.lavender,name="🌊 マシュマロ海"},
	{mainCol=C.lavender,subCol=C.pink,    name="🍇 グレープの塔"},
	{mainCol=C.peach,   subCol=C.orange,  name="🍑 ピーチタウン"},
	{mainCol=C.blue,    subCol=C.teal,    name="💙 ブルーワールド"},
	{mainCol=C.purple,  subCol=C.lavender,name="💜 パープルナイト"},
	{mainCol=C.orange,  subCol=C.lemon,   name="🔥 ホットキャンディ"},
	{mainCol=C.teal,    subCol=C.mint,    name="🌈 レインボーゴール"},
}

-- ============================================================
-- ステージ生成
-- ============================================================
_G.stageSpawns = {}
_G.stageGoals  = {}

local function buildStage(stageNum, baseY)
	local theme  = stageThemes[stageNum]
	local mc, sc = theme.mainCol, theme.subCol
	local bx     = STAGE_BASE_X
	local folder = makeFolder("Stage"..stageNum)

	-- チェックポイント（スタート台）
	local spawnPos = Vector3.new(bx, baseY, 0)
	_G.stageSpawns[stageNum] = spawnPos
	makeCheckpoint(folder, spawnPos, stageNum)

	-- ステージ名板
	local namePlate = P{size=Vector3.new(14,2,0.5),pos=Vector3.new(bx,baseY+3.5,0),
	  color=mc,par=folder,name="NamePlate"}
	sign(namePlate, "Stage "..stageNum.." "..theme.name, 340, C.darkRed)

	-- プラットフォーム群（ステージごとに異なるレイアウト）
	if stageNum == 1 then
		-- 基本ジャンプ
		local platforms = {
			{bx+18, baseY, 0}, {bx+36, baseY+3, 0}, {bx+54, baseY+6, 0},
			{bx+72, baseY+9, 0}, {bx+88, baseY+6, 0}, {bx+106, baseY+9, 0},
			{bx+124, baseY+12, 0},
		}
		for i, pos in ipairs(platforms) do
			local sz = Vector3.new(math.random(7,10), 1, math.random(7,10))
			makePlatform(folder, Vector3.new(pos[1],pos[2],pos[3]), sz,
			  i%2==0 and mc or sc)
			if i%3==0 then
				makeCoin(folder, Vector3.new(pos[1],pos[2]+2,pos[3]), 5)
			end
		end
		makeGoal(folder, Vector3.new(bx+140, baseY+14, 0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+140, baseY+14, 0)

	elseif stageNum == 2 then
		-- ジグザグ＋段差
		local zigzag = {
			{bx+18,baseY,  10},{bx+36,baseY+4,  -10},{bx+52,baseY+8,  10},
			{bx+70,baseY+4,  -10},{bx+88,baseY+10, 5},{bx+108,baseY+14, -5},
			{bx+128,baseY+18, 0},
		}
		for i,pos in ipairs(zigzag) do
			makePlatform(folder, Vector3.new(pos[1],pos[2],pos[3]),
			  Vector3.new(8,1,8), i%2==0 and sc or mc)
			if i%2==0 then
				makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),6)
			end
		end
		makeGoal(folder, Vector3.new(bx+148,baseY+20,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+148,baseY+20,0)

	elseif stageNum == 3 then
		-- 動くプラットフォーム
		local bases = {
			{bx+16,baseY,0}, {bx+34,baseY+4,0}, {bx+52,baseY+8,0},
			{bx+70,baseY+6,0}, {bx+88,baseY+12,0},
		}
		for i,pos in ipairs(bases) do
			local ox = i%2==0 and 12 or -12
			makeMovingPlatform(folder,
			  Vector3.new(pos[1],pos[2],pos[3]),
			  Vector3.new(7,1,7), mc,
			  Vector3.new(pos[1],pos[2],pos[3]+ox), 2.2+i*0.3)
			makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]+ox/2),7)
		end
		-- 追加ステップ
		makePlatform(folder, Vector3.new(bx+108,baseY+15,0), Vector3.new(9,1,9), sc)
		makePlatform(folder, Vector3.new(bx+126,baseY+18,0), Vector3.new(9,1,9), mc)
		makeGoal(folder, Vector3.new(bx+144,baseY+22,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+144,baseY+22,0)

	elseif stageNum == 4 then
		-- 落ちるプラットフォーム
		local fallers = {
			{bx+18,baseY,0},{bx+30,baseY+3,0},{bx+42,baseY+6,8},
			{bx+54,baseY+9,-8},{bx+66,baseY+12,0},{bx+80,baseY+15,0},
		}
		for i,pos in ipairs(fallers) do
			makeFallingPlatform(folder,
			  Vector3.new(pos[1],pos[2],pos[3]),
			  Vector3.new(7,1,7), i%2==0 and mc or sc)
			makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),8)
		end
		-- 安全地帯
		makePlatform(folder,Vector3.new(bx+98,baseY+16,0),Vector3.new(12,1,12),C.gold)
		makeGoal(folder, Vector3.new(bx+116,baseY+18,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+116,baseY+18,0)

	elseif stageNum == 5 then
		-- スプリング＋段差
		local steps = {
			{bx+16,baseY,0},
			{bx+34,baseY+5,0},
			{bx+50,baseY+2,0},  -- スプリングで飛ぶ
			{bx+72,baseY+18,0}, -- 高台
			{bx+90,baseY+14,0},
			{bx+108,baseY+20,0},
		}
		for i,pos in ipairs(steps) do
			if i==3 then
				makeSpringPlatform(folder, Vector3.new(pos[1],pos[2],pos[3]), mc)
				makeCoin(folder, Vector3.new(pos[1],pos[2]+22,pos[3]), 10)
			else
				makePlatform(folder,Vector3.new(pos[1],pos[2],pos[3]),
				  Vector3.new(8,1,8),i%2==0 and sc or mc)
				makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),7)
			end
		end
		makeGoal(folder, Vector3.new(bx+126,baseY+24,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+126,baseY+24,0)

	elseif stageNum == 6 then
		-- 動く＋落ちる混合
		local poses = {
			{bx+18,baseY,0},   -- 通常
			{bx+36,baseY+6,0}, -- 動く
			{bx+54,baseY+10,8},-- 落ちる
			{bx+68,baseY+10,-8},--落ちる
			{bx+86,baseY+15,0},-- 動く
			{bx+106,baseY+20,0},-- 通常
			{bx+124,baseY+24,0},-- 通常
		}
		for i,pos in ipairs(poses) do
			local v = Vector3.new(pos[1],pos[2],pos[3])
			if i==2 or i==5 then
				makeMovingPlatform(folder,v,Vector3.new(7,1,7),mc,
				  Vector3.new(pos[1],pos[2],pos[3]+14),2.8)
			elseif i==3 or i==4 then
				makeFallingPlatform(folder,v,Vector3.new(6,1,6),sc)
			else
				makePlatform(folder,v,Vector3.new(8,1,8),i%2==0 and mc or sc)
			end
			makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),8)
		end
		makeGoal(folder, Vector3.new(bx+142,baseY+28,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+142,baseY+28,0)

	elseif stageNum == 7 then
		-- 細い通路＋落ちる
		local thinPath = {
			{bx+15,baseY,0,16,1,3},
			{bx+33,baseY+5,0,3,1,16},
			{bx+38,baseY+10,12,16,1,3},
			{bx+56,baseY+15,6,3,1,16},
			{bx+61,baseY+20,-6,16,1,3},
			{bx+79,baseY+25,0,3,1,16},
		}
		for i,pos in ipairs(thinPath) do
			P{size=Vector3.new(pos[4],1,pos[6]),
			  pos=Vector3.new(pos[1],pos[2],pos[3]),
			  color=i%2==0 and sc or mc, par=folder,name="ThinPath"}
			makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),9)
		end
		-- 落ちる台
		makeFallingPlatform(folder,Vector3.new(bx+84,baseY+26,0),Vector3.new(7,1,7),mc)
		makePlatform(folder,Vector3.new(bx+100,baseY+30,0),Vector3.new(10,1,10),C.gold)
		makeGoal(folder, Vector3.new(bx+116,baseY+32,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+116,baseY+32,0)

	elseif stageNum == 8 then
		-- スプリング連打＋高台
		local springPositions = {
			{bx+18,baseY,0},{bx+36,baseY+5,0},
			{bx+52,baseY+2,0},{bx+70,baseY+22,0},
			{bx+88,baseY+18,0},{bx+104,baseY+8,0},
			{bx+122,baseY+28,0},
		}
		for i,pos in ipairs(springPositions) do
			if i%2==0 then
				makeSpringPlatform(folder,Vector3.new(pos[1],pos[2],pos[3]),mc)
			else
				makePlatform(folder,Vector3.new(pos[1],pos[2],pos[3]),Vector3.new(8,1,8),sc)
			end
			makeCoin(folder,Vector3.new(pos[1],pos[2]+2,pos[3]),10)
		end
		makeGoal(folder, Vector3.new(bx+140,baseY+32,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+140,baseY+32,0)

	elseif stageNum == 9 then
		-- 全混合（最難関）
		-- 段1：通常
		for i=1,3 do
			makePlatform(folder,Vector3.new(bx+14*i,baseY+i*3,0),Vector3.new(6,1,6),mc)
		end
		-- 段2：動く
		makeMovingPlatform(folder,Vector3.new(bx+52,baseY+12,0),Vector3.new(6,1,6),sc,
		  Vector3.new(bx+52,baseY+12,16),2.5)
		makeMovingPlatform(folder,Vector3.new(bx+68,baseY+16,0),Vector3.new(6,1,6),mc,
		  Vector3.new(bx+68,baseY+16,-16),2.2)
		-- 段3：落ちる
		for i=1,3 do
			makeFallingPlatform(folder,Vector3.new(bx+84+i*14,baseY+18+i*2,i%2==0 and 8 or -8),
			  Vector3.new(6,1,6),sc)
		end
		-- 段4：スプリング
		makeSpringPlatform(folder,Vector3.new(bx+134,baseY+24,0),mc)
		makeCoin(folder,Vector3.new(bx+134,baseY+46,0),15)
		makePlatform(folder,Vector3.new(bx+152,baseY+40,0),Vector3.new(10,1,10),C.gold)
		makeGoal(folder, Vector3.new(bx+166,baseY+42,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(bx+166,baseY+42,0)

	elseif stageNum == 10 then
		-- ★ 最終ステージ（レインボー）
		local rainbow = {C.red,C.orange,C.lemon,C.mint,C.sky,C.blue,C.lavender}
		-- 螺旋状に上昇
		for i=1,20 do
			local a = i/20*math.pi*3.5
			local r = 20
			local rx = bx + 20 + i*8
			local ry = baseY + i*3
			local rz = math.cos(a)*r
			local col = rainbow[(i-1)%7+1]
			if i%4==0 then
				makeMovingPlatform(folder,Vector3.new(rx,ry,rz),
				  Vector3.new(7,1,7),col,Vector3.new(rx,ry,rz+18),2.0)
			elseif i%5==0 then
				makeFallingPlatform(folder,Vector3.new(rx,ry,rz),
				  Vector3.new(7,1,7),col)
			elseif i%6==0 then
				makeSpringPlatform(folder,Vector3.new(rx,ry,rz),col)
			else
				makePlatform(folder,Vector3.new(rx,ry,rz),Vector3.new(8,1,8),col)
			end
			makeCoin(folder,Vector3.new(rx,ry+2,rz+3), i%3==0 and 12 or 8)
		end
		-- 最終台（豪華）
		local finalX = bx+188
		local finalY = baseY+65
		P{size=Vector3.new(24,3,24),pos=Vector3.new(finalX,finalY-1.5,0),
		  color=C.gold,mat=Enum.Material.SmoothPlastic,par=folder,name="FinalPlatform"}
		for i=0,6 do
			local a = i/7*math.pi*2
			P{size=Vector3.new(2,8,2),
			  pos=Vector3.new(finalX+math.cos(a)*12,finalY+4,math.sin(a)*12),
			  color=rainbow[i+1],mat=Enum.Material.SmoothPlastic,par=folder,name="Trophy"}
		end
		addSparkles(P{size=Vector3.new(5,5,5),pos=Vector3.new(finalX,finalY+6,0),
		  color=C.gold,mat=Enum.Material.SmoothPlastic,par=folder,shape=Enum.PartType.Ball})
		makeGoal(folder, Vector3.new(finalX,finalY+2,0), stageNum)
		_G.stageGoals[stageNum] = Vector3.new(finalX,finalY+2,0)

		-- 全クリア演出トリガー
		sign(P{size=Vector3.new(20,4,0.5),pos=Vector3.new(finalX,finalY+8,0),
		  color=C.gold,par=folder},"🌟 全ステージクリア！おめでとう！",440,C.darkRed)
	end

	print("[CandyCoaster] Stage "..stageNum.." '"..theme.name.."' 生成完了")
	return folder
end

-- ============================================================
-- 全ステージ生成
-- ============================================================
print("[CandyCoaster] ステージ生成開始...")
for i = 1, 10 do
	local y = STAGE_BASE_Y + (i-1) * STAGE_SEP_Y
	buildStage(i, y)
end

-- ============================================================
-- コースター入口から戻るパッド
-- ============================================================
local returnPad = P{
	size  = Vector3.new(10,0.8,10),
	pos   = Vector3.new(STAGE_BASE_X - 10, STAGE_BASE_Y, 20),
	color = Color3.fromRGB(255,180,60),
	mat   = Enum.Material.SmoothPlastic,
	name  = "ReturnPad",
	par   = ccFolder,
}
sign(returnPad, "🍳 パークへ戻る", 200, C.darkRed)
returnPad.Touched:Connect(function(hit)
	local char = hit.Parent
	local plr  = Players:GetPlayerFromCharacter(char)
	if not plr then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.CFrame = CFrame.new(0, 3, 460) end
	if _G.exitCoaster then _G.exitCoaster(plr) end
end)

print("[CandyCoaster] ✅ v5 全10ステージ生成完了！")
