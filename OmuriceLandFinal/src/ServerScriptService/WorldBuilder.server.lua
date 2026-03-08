-- ============================================================
-- WorldBuilder.server.lua  (v9 看板削減・遊べる版)
-- ✅ 超広大マップ 2400×2400
-- ✅ 大量の木（500本超）・自然な森エリア
-- ✅ リアルな駐車場・広い道路・街灯
-- ✅ 本格的な建物（ホテル・レストラン・土産物屋・管理棟）
-- ✅ 観覧車・メリーゴーランド・コーヒーカップ・ジェットコースター・スライダー
-- ✅ 噴水・花壇・ベンチ・池・小川・橋
-- ✅ 虹の橋・お菓子の家・ジャンプゾーン
-- ✅ Neon完全排除・ライト輝度制限
-- ============================================================
local TW  = game:GetService("TweenService")
local PL  = game:GetService("Players")

-- ============================================================
-- カラーパレット
-- ============================================================
local C = {
	grass      = Color3.fromRGB(106,127,63),
	grassLight = Color3.fromRGB(130,168,72),
	grassDark  = Color3.fromRGB(76,102,42),
	dirt       = Color3.fromRGB(145,108,73),
	treeTrunk  = Color3.fromRGB(90,58,28),
	treeLeaf   = Color3.fromRGB(34,130,34),
	treeLeaf2  = Color3.fromRGB(48,155,48),
	treeLeaf3  = Color3.fromRGB(22,105,22),
	treeLeaf4  = Color3.fromRGB(60,170,60),
	road       = Color3.fromRGB(65,65,70),
	roadLine   = Color3.fromRGB(248,240,60),
	sidewalk   = Color3.fromRGB(195,190,180),
	concrete   = Color3.fromRGB(175,170,162),
	wallWhite  = Color3.fromRGB(248,244,234),
	wallCream  = Color3.fromRGB(255,248,215),
	wallBlue   = Color3.fromRGB(95,145,215),
	wallRed    = Color3.fromRGB(205,55,55),
	wallYellow = Color3.fromRGB(255,208,45),
	wallGreen  = Color3.fromRGB(60,155,80),
	wallBrown  = Color3.fromRGB(148,98,55),
	wallGray   = Color3.fromRGB(165,160,155),
	roofRed    = Color3.fromRGB(185,35,35),
	roofBlue   = Color3.fromRGB(35,75,175),
	roofGreen  = Color3.fromRGB(28,125,75),
	roofGray   = Color3.fromRGB(110,105,100),
	roofYellow = Color3.fromRGB(205,165,15),
	rideRed    = Color3.fromRGB(218,38,38),
	rideBlue   = Color3.fromRGB(28,98,218),
	rideYellow = Color3.fromRGB(255,198,0),
	rideGreen  = Color3.fromRGB(28,155,75),
	ridePink   = Color3.fromRGB(228,95,155),
	ridePurple = Color3.fromRGB(128,55,178),
	rideOrange = Color3.fromRGB(255,130,0),
	metal      = Color3.fromRGB(135,135,142),
	metalDark  = Color3.fromRGB(75,75,83),
	metalLight = Color3.fromRGB(180,180,188),
	water      = Color3.fromRGB(45,145,215),
	waterDark  = Color3.fromRGB(28,98,168),
	stone      = Color3.fromRGB(155,150,142),
	stoneDark  = Color3.fromRGB(110,105,98),
	wood       = Color3.fromRGB(155,105,55),
	woodDark   = Color3.fromRGB(105,68,32),
	white      = Color3.fromRGB(255,255,255),
	black      = Color3.fromRGB(18,18,18),
	yellow     = Color3.fromRGB(255,208,0),
	orange     = Color3.fromRGB(255,138,0),
	pink       = Color3.fromRGB(255,148,178),
	purple     = Color3.fromRGB(128,58,178),
	gold       = Color3.fromRGB(210,172,52),
	sky        = Color3.fromRGB(130,202,232),
	sand       = Color3.fromRGB(225,200,155),
	candy1     = Color3.fromRGB(255,140,185),
	candy2     = Color3.fromRGB(148,230,148),
	candy3     = Color3.fromRGB(255,255,128),
	candy4     = Color3.fromRGB(148,215,255),
	rainbow1   = Color3.fromRGB(255,60,60),
	rainbow2   = Color3.fromRGB(255,175,0),
	rainbow3   = Color3.fromRGB(255,255,0),
	rainbow4   = Color3.fromRGB(60,220,60),
	rainbow5   = Color3.fromRGB(0,180,255),
	rainbow6   = Color3.fromRGB(100,60,220),
	rainbow7   = Color3.fromRGB(220,0,220),
}

-- ============================================================
-- フォルダ構造
-- ============================================================
-- 既存フォルダを削除（重複防止）
local existingFolder = workspace:FindFirstChild("OmuriceLand")
if existingFolder then existingFolder:Destroy() end

local W = Instance.new("Folder")
W.Name   = "OmuriceLand"
W.Parent = workspace

local function fld(n, par)
	local f = Instance.new("Folder")
	f.Name   = n
	f.Parent = par or W
	return f
end

local fGround   = fld("Ground")
local fRoad     = fld("Road")
local fTrees    = fld("Trees")
local fBuilding = fld("Buildings")
local fRides    = fld("Rides")
local fDeco     = fld("Deco")
local fLights   = fld("Lights")
local fCoins    = fld("Coins")
local fShop     = fld("Shop")
local fExtra    = fld("Extra")
local fPark     = fld("ParkZone")

-- ============================================================
-- ヘルパー関数
-- ============================================================
local function P(t)
	local p = Instance.new("Part")
	p.Anchored   = (t.anc ~= false)
	p.CanCollide = (t.col ~= false)
	p.Size       = t.size  or Vector3.new(4,1,4)
	p.CFrame     = t.cf    or CFrame.new(t.pos or Vector3.new(0,0,0))
	p.Color      = t.color or C.white
	local mat    = t.mat   or Enum.Material.SmoothPlastic
	if mat == Enum.Material.Neon then mat = Enum.Material.SmoothPlastic end
	p.Material   = mat
	p.Name       = t.name  or "Part"
	if t.shape then p.Shape = t.shape end
	p.CastShadow = (t.shadow ~= false)
	p.Parent     = t.par   or fGround
	return p
end

local function lit(par, col, bright, range)
	local l = Instance.new("PointLight")
	l.Brightness = math.min(bright or 0.8, 1.0)
	l.Range      = math.min(range  or 10,  16)
	l.Color      = col or Color3.fromRGB(255,240,200)
	l.Parent     = par
	return l
end

-- sgn: show=falseを渡すと看板を出さない（看板削減用）
local function sgn(par, text, w, h, col, bg, show)
	if show == false then return end  -- 看板省略
	local bb = Instance.new("BillboardGui")
	bb.Size        = UDim2.new(0, w or 200, 0, h or 50)
	bb.StudsOffset = Vector3.new(0, 0.6, 0)
	bb.AlwaysOnTop = false
	bb.Parent      = par
	local lb = Instance.new("TextLabel")
	lb.Size                   = UDim2.new(1,0,1,0)
	lb.BackgroundColor3       = bg or Color3.fromRGB(30,10,0)
	lb.BackgroundTransparency = 0.25
	lb.Text                   = text or ""
	lb.TextColor3             = col or Color3.fromRGB(255,235,80)
	lb.TextScaled             = true
	lb.Font                   = Enum.Font.GothamBold
	lb.Parent                 = bb
end

-- ウェッジパーツ
local function W2(t)
	local p = Instance.new("WedgePart")
	p.Anchored   = (t.anc ~= false)
	p.CanCollide = (t.col ~= false)
	p.Size       = t.size  or Vector3.new(4,4,4)
	p.CFrame     = t.cf    or CFrame.new(t.pos or Vector3.new(0,0,0))
	p.Color      = t.color or C.roofRed
	p.Material   = t.mat   or Enum.Material.SmoothPlastic
	p.Name       = t.name  or "Wedge"
	p.Parent     = t.par   or fBuilding
	return p
end

-- 球体
local function sphere(x,y,z, r, col, par, mat)
	return P{
		size  = Vector3.new(r*2,r*2,r*2),
		pos   = Vector3.new(x,y,z),
		color = col,
		mat   = mat or Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		par   = par,
	}
end

-- 円柱
local function cyl(x,y,z, rad, h, col, par, mat)
	return P{
		size  = Vector3.new(rad*2, h, rad*2),
		pos   = Vector3.new(x,y,z),
		color = col,
		mat   = mat or Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		par   = par,
	}
end

-- コイン生成
local coinCount = 0
local function makeCoin(x,y,z, amount)
	coinCount = coinCount + 1
	amount = amount or 5
	local coin = P{
		size  = Vector3.new(2.4,0.5,2.4),
		pos   = Vector3.new(x,y,z),
		color = C.gold,
		mat   = Enum.Material.SmoothPlastic,
		name  = "Coin"..coinCount,
		par   = fCoins,
		shape = Enum.PartType.Cylinder,
	}
	coin.CFrame = CFrame.new(x,y,z) * CFrame.Angles(0,0,math.pi/2)
	local sp = Instance.new("Sparkles"); sp.SparkleColor = C.yellow; sp.Parent = coin
	sgn(coin, "🪙+"..amount, 60, 35, Color3.fromRGB(255,200,0))
	-- 回転アニメ（コルーチン）
	task.spawn(function()
		while coin and coin.Parent do
			coin.CFrame = coin.CFrame * CFrame.Angles(0, 0.05, 0)
			task.wait(0.04)
		end
	end)
	coin.Touched:Connect(function(hit)
		local char = hit.Parent
		local plr = PL:GetPlayerFromCharacter(char)
		if not plr then return end
		if not coin.Parent then return end
		coin.Parent = nil  -- 一時消去
		if _G.addCoins then _G.addCoins(plr, amount) end
		task.delay(12, function()
			if not coin then return end
			coin.Parent = fCoins
		end)
	end)
	return coin
end

-- ============================================================
-- ★ 木生成（リアルな木・複数種類）
-- ============================================================
local function makeTree(x,z, par, treeType)
	par = par or fTrees
	treeType = treeType or math.random(1,4)
	local baseY = 0.5

	if treeType == 1 then
		-- 細長い針葉樹
		local h = math.random(18,28)
		P{size=Vector3.new(1.2,h,1.2),pos=Vector3.new(x,baseY+h/2,z),
		  color=C.treeTrunk,mat=Enum.Material.Wood,par=par,name="Trunk"}
		for i=1,4 do
			local s = 6-i*0.8
			P{size=Vector3.new(s*2,2.5,s*2),
			  pos=Vector3.new(x,baseY+h*0.3+i*4.5,z),
			  color=({C.treeLeaf,C.treeLeaf2,C.treeLeaf3,C.treeLeaf4})[math.random(1,4)],
			  mat=Enum.Material.Grass,par=par,name="Leaf",shape=Enum.PartType.Cylinder}
		end
	elseif treeType == 2 then
		-- 丸い広葉樹
		local h = math.random(12,20)
		P{size=Vector3.new(1.5,h,1.5),pos=Vector3.new(x,baseY+h/2,z),
		  color=C.treeTrunk,mat=Enum.Material.Wood,par=par,name="Trunk"}
		local lr = math.random(5,8)
		sphere(x,baseY+h+lr*0.6,z,lr,
		  ({C.treeLeaf,C.treeLeaf2,C.treeLeaf3})[math.random(1,3)],par,Enum.Material.Grass)
		-- サブ葉っぱ
		sphere(x+lr*0.5,baseY+h+lr*0.3,z+lr*0.4,lr*0.6,C.treeLeaf2,par,Enum.Material.Grass)
		sphere(x-lr*0.4,baseY+h+lr*0.2,z-lr*0.5,lr*0.55,C.treeLeaf3,par,Enum.Material.Grass)
	elseif treeType == 3 then
		-- 大きな傘型
		local h = math.random(10,16)
		P{size=Vector3.new(2,h,2),pos=Vector3.new(x,baseY+h/2,z),
		  color=C.treeTrunk,mat=Enum.Material.Wood,par=par,name="Trunk"}
		P{size=Vector3.new(14,2.5,14),pos=Vector3.new(x,baseY+h+1,z),
		  color=C.treeLeaf,mat=Enum.Material.Grass,par=par,name="Leaf",
		  shape=Enum.PartType.Cylinder}
		P{size=Vector3.new(10,2,10),pos=Vector3.new(x,baseY+h+3,z),
		  color=C.treeLeaf2,mat=Enum.Material.Grass,par=par,name="Leaf2",
		  shape=Enum.PartType.Cylinder}
	else
		-- 小さな低木
		local h = math.random(5,9)
		P{size=Vector3.new(0.8,h,0.8),pos=Vector3.new(x,baseY+h/2,z),
		  color=C.treeTrunk,mat=Enum.Material.Wood,par=par,name="Trunk"}
		sphere(x,baseY+h+3,z,math.random(3,5),
		  ({C.treeLeaf,C.treeLeaf2,C.grassLight})[math.random(1,3)],par,Enum.Material.Grass)
	end
end

-- ============================================================
-- ★ 花壇生成
-- ============================================================
local function makeFlowerBed(x,z,w,d,par)
	par = par or fDeco
	P{size=Vector3.new(w,0.6,d),pos=Vector3.new(x,0.3,z),
	  color=C.dirt,mat=Enum.Material.Ground,par=par,name="FlowerBed"}
	local flowCol = {
		Color3.fromRGB(255,100,150), Color3.fromRGB(255,220,50),
		Color3.fromRGB(255,120,60),  Color3.fromRGB(200,120,255),
		Color3.fromRGB(255,255,255), Color3.fromRGB(100,200,255),
	}
	for i = 1, math.floor(w*d/6) do
		local fx = x + math.random(-w*4,w*4)/10
		local fz = z + math.random(-d*4,d*4)/10
		sphere(fx,1.0+math.random(0,6)/10,fz, 0.5,
		  flowCol[math.random(1,#flowCol)],par,Enum.Material.SmoothPlastic)
	end
end

-- ============================================================
-- ★ ベンチ生成
-- ============================================================
local function makeBench(x,y,z,rot,par)
	par = par or fDeco
	local cf = CFrame.new(x,y,z) * CFrame.Angles(0,rot or 0,0)
	local function bp(sz,ox,oy,oz)
		P{size=sz,cf=cf*CFrame.new(ox,oy,oz),color=C.wood,mat=Enum.Material.Wood,par=par,name="Bench"}
	end
	bp(Vector3.new(4,0.3,1.2),  0,0.75,0)   -- 座面
	bp(Vector3.new(4,1.2,0.25), 0,1.2,0.5)  -- 背もたれ
	bp(Vector3.new(0.3,0.8,1.2),-1.6,0.4,0) -- 脚左
	bp(Vector3.new(0.3,0.8,1.2), 1.6,0.4,0) -- 脚右
end

-- ============================================================
-- ★ 街灯生成
-- ============================================================
local function makeStreetLight(x,z,par)
	par = par or fLights
	P{size=Vector3.new(0.5,10,0.5),pos=Vector3.new(x,5,z),
	  color=C.metalDark,mat=Enum.Material.Metal,par=par,name="LightPost"}
	local lamp = P{size=Vector3.new(1.5,0.8,1.5),pos=Vector3.new(x,10.5,z),
	  color=C.yellow,mat=Enum.Material.SmoothPlastic,par=par,name="LightBulb"}
	lit(lamp, Color3.fromRGB(255,245,200), 0.9, 14)
end

-- ============================================================
-- ★ フェンス生成
-- ============================================================
local function makeFence(x1,z1,x2,z2,y,col,par)
	par = par or fDeco
	col = col or C.wallWhite
	local dx,dz = x2-x1, z2-z1
	local dist = math.sqrt(dx*dx+dz*dz)
	local n    = math.max(2,math.floor(dist/4))
	for i=0,n do
		local t = i/n
		P{size=Vector3.new(0.4,3,0.4),
		  pos=Vector3.new(x1+dx*t, (y or 0)+1.5, z1+dz*t),
		  color=col,mat=Enum.Material.SmoothPlastic,par=par,name="FencePost"}
	end
	P{size=Vector3.new(0.3,0.3,dist),
	  cf=CFrame.new(x1+dx*0.5,(y or 0)+2.3,z1+dz*0.5)*CFrame.Angles(0,math.atan2(dx,dz),0),
	  color=col,mat=Enum.Material.SmoothPlastic,par=par,name="FenceRail"}
	P{size=Vector3.new(0.3,0.3,dist),
	  cf=CFrame.new(x1+dx*0.5,(y or 0)+1.2,z1+dz*0.5)*CFrame.Angles(0,math.atan2(dx,dz),0),
	  color=col,mat=Enum.Material.SmoothPlastic,par=par,name="FenceRail2"}
end

-- ============================================================
-- 1. 地面・地形
-- ============================================================
print("[WorldBuilder] 地面生成中...")
-- メイン芝生（2400×2400）
P{size=Vector3.new(2400,2,2400),pos=Vector3.new(0,-1,0),
  color=C.grass,mat=Enum.Material.Grass,par=fGround,name="MainGround"}

-- 中央広場（タイル）
P{size=Vector3.new(240,0.2,240),pos=Vector3.new(0,0.1,0),
  color=C.sidewalk,mat=Enum.Material.SmoothPlastic,par=fGround,name="Plaza"}

-- 副広場（東西）
P{size=Vector3.new(120,0.2,120),pos=Vector3.new(280,0.1,0),
  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fGround,name="PlazaEast"}
P{size=Vector3.new(120,0.2,120),pos=Vector3.new(-280,0.1,0),
  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fGround,name="PlazaWest"}

-- 砂浜エリア（南東）
P{size=Vector3.new(200,0.2,160),pos=Vector3.new(450,-0.8,-300),
  color=C.sand,mat=Enum.Material.Sand,par=fGround,name="BeachArea"}

-- ============================================================
-- 2. 道路・入口
-- ============================================================
print("[WorldBuilder] 道路生成中...")

-- メインストリート（南北）
P{size=Vector3.new(28,0.3,2400),pos=Vector3.new(0,0.15,0),
  color=C.road,mat=Enum.Material.SmoothPlastic,par=fRoad,name="MainRoadNS"}
-- 中央線
P{size=Vector3.new(0.8,0.31,2400),pos=Vector3.new(0,0.155,0),
  color=C.roadLine,mat=Enum.Material.SmoothPlastic,par=fRoad,name="CenterLine"}

-- メインストリート（東西）
P{size=Vector3.new(2400,0.3,28),pos=Vector3.new(0,0.15,0),
  color=C.road,mat=Enum.Material.SmoothPlastic,par=fRoad,name="MainRoadEW"}
P{size=Vector3.new(2400,0.31,0.8),pos=Vector3.new(0,0.155,0),
  color=C.roadLine,mat=Enum.Material.SmoothPlastic,par=fRoad,name="CenterLineEW"}

-- 内環道路（南北・東西）
for _,x in ipairs({180,-180}) do
	P{size=Vector3.new(18,0.3,900),pos=Vector3.new(x,0.15,0),
	  color=C.road,mat=Enum.Material.SmoothPlastic,par=fRoad}
end
for _,z in ipairs({180,-180}) do
	P{size=Vector3.new(900,0.3,18),pos=Vector3.new(0,0.15,z),
	  color=C.road,mat=Enum.Material.SmoothPlastic,par=fRoad}
end

-- 歩道
for _,x in ipairs({16,-16}) do
	P{size=Vector3.new(6,0.25,2400),pos=Vector3.new(x,0.12,0),
	  color=C.sidewalk,mat=Enum.Material.SmoothPlastic,par=fRoad}
end
for _,z in ipairs({16,-16}) do
	P{size=Vector3.new(2400,0.25,6),pos=Vector3.new(0,0.12,z),
	  color=C.sidewalk,mat=Enum.Material.SmoothPlastic,par=fRoad}
end

-- 入口ゲート（南）
P{size=Vector3.new(40,0.2,30),pos=Vector3.new(0,0.1,520),
  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fRoad,name="Entrance"}
-- ゲート門柱
for _,x in ipairs({-18,18}) do
	P{size=Vector3.new(4,18,4),pos=Vector3.new(x,9,520),
	  color=C.wallYellow,mat=Enum.Material.SmoothPlastic,par=fBuilding,name="GatePost"}
	P{size=Vector3.new(2,2,2),pos=Vector3.new(x,19,520),
	  color=C.roofRed,mat=Enum.Material.SmoothPlastic,par=fBuilding,name="GateTop"}
end
-- 横バー
P{size=Vector3.new(40,3,1.5),pos=Vector3.new(0,17.5,520),
  color=C.rideRed,mat=Enum.Material.SmoothPlastic,par=fBuilding,name="GateBar"}
sgn(
	P{size=Vector3.new(30,4,0.5),pos=Vector3.new(0,20.5,520),
	  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fBuilding},
	"🍳 Omurice Land 🍳", 400, 60,
	Color3.fromRGB(180,20,20), Color3.fromRGB(255,240,100)
)

-- ============================================================
-- 3. 駐車場（南エリア）
-- ============================================================
print("[WorldBuilder] 駐車場生成中...")
local parkingY = -0.2
P{size=Vector3.new(400,0.4,220),pos=Vector3.new(0,parkingY,700),
  color=C.road,mat=Enum.Material.SmoothPlastic,par=fRoad,name="ParkingLot"}
-- 駐車枠
for col = -4,4 do
	for row = 0,7 do
		P{size=Vector3.new(7.5,0.41,11),
		  pos=Vector3.new(col*9.5-4,parkingY+0.01,680+row*13),
		  color=col%2==0 and Color3.fromRGB(55,55,60) or Color3.fromRGB(62,62,68),
		  mat=Enum.Material.SmoothPlastic,par=fRoad}
		-- 枠線
		for _,ox in ipairs({-3.5,3.5}) do
			P{size=Vector3.new(0.2,0.42,11),
			  pos=Vector3.new(col*9.5-4+ox,parkingY+0.02,680+row*13),
			  color=C.roadLine,mat=Enum.Material.SmoothPlastic,par=fRoad}
		end
	end
end
-- 駐車場入口サイン
sgn(P{size=Vector3.new(8,0.3,4),pos=Vector3.new(0,0.15,590),
  color=C.road,par=fRoad},"🅿️ 駐車場",160,50)
-- 駐車場街灯
for _,x in ipairs({-185,-100,-15,70,155}) do
	for _,z in ipairs({630,720,810}) do
		makeStreetLight(x,z,fLights)
	end
end

-- ============================================================
-- 4. 大量の木（森エリア・緑地・並木道）
-- ============================================================
print("[WorldBuilder] 木を大量生成中...")

-- 外周森（マップの縁）
local treePositions = {}
-- 外周を木で囲む
for i = -12,12 do
	for _,x in ipairs({-1050,1050}) do
		table.insert(treePositions,{x,i*80, math.random(1,4)})
	end
	for _,z in ipairs({-1050,1050}) do
		table.insert(treePositions,{i*80,z, math.random(1,4)})
	end
end

-- 中央緑地帯（東西に木の列）
for i=-9,9 do
	table.insert(treePositions,{i*22, 80,  1})
	table.insert(treePositions,{i*22,-80,  1})
	table.insert(treePositions,{i*22, 200, 2})
	table.insert(treePositions,{i*22,-200, 2})
end
-- 縦方向の並木道
for i=-9,9 do
	table.insert(treePositions,{125,  i*22, 3})
	table.insert(treePositions,{-125, i*22, 3})
	table.insert(treePositions,{250,  i*22, 4})
	table.insert(treePositions,{-250, i*22, 4})
end

-- 北エリア森
for _=1,80 do
	local x = math.random(-380,380)
	local z = math.random(-550,-220)
	table.insert(treePositions,{x, z, math.random(1,4)})
end

-- 東エリア森
for _=1,70 do
	local x = math.random(320,700)
	local z = math.random(-280,280)
	table.insert(treePositions,{x, z, math.random(1,4)})
end

-- 西エリア森
for _=1,70 do
	local x = math.random(-700,-320)
	local z = math.random(-280,280)
	table.insert(treePositions,{x, z, math.random(1,4)})
end

-- 外周角の大きな森
for _=1,60 do
	local x = math.random(550,950)
	local z = math.random(400,900)
	table.insert(treePositions,{x, z, math.random(1,3)})
end
for _=1,60 do
	local x = math.random(-950,-550)
	local z = math.random(400,900)
	table.insert(treePositions,{x, z, math.random(1,3)})
end
for _=1,60 do
	local x = math.random(550,950)
	local z = math.random(-900,-400)
	table.insert(treePositions,{x, z, math.random(1,3)})
end
for _=1,60 do
	local x = math.random(-950,-550)
	local z = math.random(-900,-400)
	table.insert(treePositions,{x, z, math.random(1,3)})
end

for _,tp in ipairs(treePositions) do
	makeTree(tp[1],tp[2], fTrees, tp[3])
end

print("[WorldBuilder] 木 "..#treePositions.."本 生成完了")

-- ============================================================
-- 5. 中央噴水・広場装飾
-- ============================================================
print("[WorldBuilder] 噴水・広場装飾生成中...")
-- 噴水台
P{size=Vector3.new(20,0.8,20),pos=Vector3.new(0,0.4,0),
  color=C.stone,mat=Enum.Material.SmoothPlastic,par=fDeco,name="FountainBase",shape=Enum.PartType.Cylinder}
P{size=Vector3.new(14,0.4,14),pos=Vector3.new(0,0.8,0),
  color=C.water,mat=Enum.Material.SmoothPlastic,par=fDeco,name="FountainWater",shape=Enum.PartType.Cylinder}
P{size=Vector3.new(2,8,2),pos=Vector3.new(0,4.5,0),
  color=C.stone,mat=Enum.Material.SmoothPlastic,par=fDeco,name="FountainPillar",shape=Enum.PartType.Cylinder}
-- 水の出口
sphere(0,9,0,1.5,C.water,fDeco,Enum.Material.SmoothPlastic)
local fwp = P{size=Vector3.new(1.5,0.5,1.5),pos=Vector3.new(0,9.5,0),
  color=C.waterDark,mat=Enum.Material.SmoothPlastic,par=fDeco}
local fw = Instance.new("ParticleEmitter")
fw.Color = ColorSequence.new({ColorSequenceKeypoint.new(0,C.sky),ColorSequenceKeypoint.new(1,C.waterDark)})
fw.LightEmission = 0
fw.Lifetime = NumberRange.new(1.5,2.5)
fw.Rate = 30
fw.Speed = NumberRange.new(12,18)
fw.SpreadAngle = Vector2.new(30,30)
fw.Rotation = NumberRange.new(0,360)
fw.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,0.5),NumberSequenceKeypoint.new(1,0.1)})
fw.Parent = fwp
-- 噴水の周り装飾
for i=0,5 do
	local a = i/6*math.pi*2
	P{size=Vector3.new(2,1.2,2),pos=Vector3.new(math.cos(a)*11,0.6,math.sin(a)*11),
	  color=C.stone,mat=Enum.Material.SmoothPlastic,par=fDeco,name="FountainSeat"}
	makeFlowerBed(math.cos(a)*8,math.sin(a)*8,2.5,2.5,fDeco)
end

-- 広場タイル装飾（模様）
for i=-5,5 do
	for j=-5,5 do
		if (i+j)%2==0 then
			P{size=Vector3.new(20,0.22,20),pos=Vector3.new(i*22,0.11,j*22),
			  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fGround}
		end
	end
end

-- メインストリート沿いの花壇・ベンチ
for i=-4,4 do
	makeFlowerBed(22, i*25, 4, 8, fDeco)
	makeFlowerBed(-22,i*25, 4, 8, fDeco)
	if i%2==0 then
		makeBench(28,0.2,i*25, 0, fDeco)
		makeBench(-28,0.2,i*25, 0, fDeco)
	end
end

-- 主要交差点の花壇（4隅）
for _,p in ipairs({{130,130},{-130,130},{130,-130},{-130,-130}}) do
	makeFlowerBed(p[1],p[2],18,18,fDeco)
	for i=1,3 do
		makeTree(p[1]+math.random(-6,6),p[2]+math.random(-6,6),fTrees,2)
	end
end

-- ============================================================
-- 6. 建物（ホテル・レストラン・ショップ・管理棟）
-- ============================================================
print("[WorldBuilder] 建物生成中...")

-- ★ メインショップ棟（中央北）
local function makeShopBuilding(bx,bz,w,d,h,wallCol,roofCol,name,label)
	P{size=Vector3.new(w,h,d),pos=Vector3.new(bx,h/2,bz),
	  color=wallCol,mat=Enum.Material.SmoothPlastic,par=fBuilding,name=name.."Wall"}
	-- 屋根
	P{size=Vector3.new(w+2,1.5,d+2),pos=Vector3.new(bx,h+0.75,bz),
	  color=roofCol,mat=Enum.Material.SmoothPlastic,par=fBuilding,name=name.."Roof"}
	W2{size=Vector3.new(w+2,6,d/2+1),
	  cf=CFrame.new(bx,h+1.5+3,bz-d/4)*CFrame.Angles(0,0,0),
	  color=roofCol,par=fBuilding,name=name.."RoofPeak"}
	W2{size=Vector3.new(w+2,6,d/2+1),
	  cf=CFrame.new(bx,h+1.5+3,bz+d/4)*CFrame.Angles(0,math.pi,0),
	  color=roofCol,par=fBuilding,name=name.."RoofPeak2"}
	-- ドア
	P{size=Vector3.new(4,6,0.5),pos=Vector3.new(bx,3,bz+d/2),
	  color=C.wallBrown,mat=Enum.Material.Wood,par=fBuilding,name=name.."Door"}
	P{size=Vector3.new(2,2.5,0.51),pos=Vector3.new(bx,5,bz+d/2),
	  color=C.sky,mat=Enum.Material.SmoothPlastic,par=fBuilding,name=name.."Window"}
	-- サイン
	local signPart = P{size=Vector3.new(w*0.6,3,0.5),pos=Vector3.new(bx,h+0.5,bz+d/2+0.1),
	  color=C.wallYellow,par=fBuilding,name=name.."Sign"}
	sgn(signPart,label,w*15,55,Color3.fromRGB(180,20,20))
end

makeShopBuilding(0,-175,  60,28,22,C.wallCream,C.roofRed,"Central","🛒 セントラルショップ")
makeShopBuilding(220,-130, 45,24,18,C.wallBlue, C.roofBlue,"RestA","🍽️ レストランA")
makeShopBuilding(-220,-130,45,24,18,C.wallGreen,C.roofGreen,"CafeB","☕ カフェテリア")
makeShopBuilding(200,200,  50,26,24,C.wallWhite,C.roofYellow,"Hotel","🏨 ホテル・オムライス")
makeShopBuilding(-200,200, 40,22,20,C.wallYellow,C.roofRed,"SouvenirA","🎁 おみやげ屋A")
makeShopBuilding(0,230,    55,26,22,C.wallCream,C.roofBlue,"InfoCenter","ℹ️ インフォメーション")
makeShopBuilding(380,-50,  42,22,18,C.wallRed,  C.roofRed,"FoodStall","🍕 フードスタンド")
makeShopBuilding(-380,-50, 42,22,18,C.wallBlue, C.roofBlue,"IceCream","🍦 アイスクリーム")
makeShopBuilding(0,400,    38,20,16,C.wallBrown, C.roofGray,"BagService","🎒 荷物預かり所")

-- 建物周りの花壇・ベンチ
for _,pos in ipairs({{0,-185},{220,-140},{-220,-140},{200,210},{-200,210},{0,240}}) do
	makeFlowerBed(pos[1]-20,pos[2]+18, 10,4, fDeco)
	makeFlowerBed(pos[1]+20,pos[2]+18, 10,4, fDeco)
	makeBench(pos[1]-18,0.2,pos[2]+16, 0, fDeco)
	makeBench(pos[1]+18,0.2,pos[2]+16, 0, fDeco)
end

-- ============================================================
-- 7. 遊具・アトラクション
-- ============================================================
print("[WorldBuilder] 遊具生成中...")

-- ★ 観覧車（西エリア）
local fwX, fwZ = -310, -50
do
	-- 土台
	P{size=Vector3.new(20,3,20),pos=Vector3.new(fwX,1.5,fwZ),
	  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fRides,name="FerrisBase"}
	-- 支柱A字型（左右）
	for _,sign in ipairs({-1,1}) do
		P{size=Vector3.new(2,60,2),
		  cf=CFrame.new(fwX+sign*12,30,fwZ)*CFrame.Angles(0,0,sign*0.22),
		  color=C.metalDark,mat=Enum.Material.Metal,par=fRides,name="FerrisLeg"}
	end
	-- 中心軸
	cyl(fwX,35,fwZ,1.5,5,C.metal,fRides,Enum.Material.Metal)
	-- スポーク（16本）とゴンドラ（8個）
	for i=0,15 do
		local a = i/16*math.pi*2
		local r = 28
		local sx,sy,sz = fwX+math.cos(a)*r, 35+math.sin(a)*r, fwZ
		-- スポーク
		P{size=Vector3.new(0.6,r*2,0.6),
		  cf=CFrame.new(fwX,35,fwZ)*CFrame.Angles(0,0,a+math.pi/2)*CFrame.new(0,0,0),
		  color=C.rideBlue,mat=Enum.Material.Metal,par=fRides}
		if i%2==0 then
			-- ゴンドラ
			local g = P{size=Vector3.new(4.5,4.5,2.5),
			  pos=Vector3.new(sx,sy,sz),
			  color=({C.rideRed,C.rideBlue,C.rideYellow,C.rideGreen})[i/2%4+1],
			  mat=Enum.Material.SmoothPlastic,par=fRides,name="Gondola"}
			lit(g,Color3.fromRGB(255,240,200),0.6,8)
		end
	end
	sgn(P{size=Vector3.new(14,3,0.5),pos=Vector3.new(fwX,65,fwZ-1),
	  color=C.rideYellow,par=fRides},"🎡 観覧車",200,55)
	makeFlowerBed(fwX,fwZ+22,18,5,fDeco)
	makeFlowerBed(fwX,fwZ-22,18,5,fDeco)
end

-- ★ メリーゴーランド（東エリア）
local mgX, mgZ = 310, -50
do
	P{size=Vector3.new(18,1.5,18),pos=Vector3.new(mgX,0.75,mgZ),
	  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fRides,name="MerryBase",shape=Enum.PartType.Cylinder}
	P{size=Vector3.new(16,1,16),pos=Vector3.new(mgX,1.75,mgZ),
	  color=C.rideRed,mat=Enum.Material.SmoothPlastic,par=fRides,name="MerryPlatform",shape=Enum.PartType.Cylinder}
	-- 中心柱
	cyl(mgX,7,mgZ,0.8,14,C.rideBlue,fRides,Enum.Material.Metal)
	-- 屋根
	P{size=Vector3.new(22,1.5,22),pos=Vector3.new(mgX,14.5,mgZ),
	  color=C.rideRed,mat=Enum.Material.SmoothPlastic,par=fRides,name="MerryRoof",shape=Enum.PartType.Cylinder}
	-- 馬（8頭）
	for i=0,7 do
		local a = i/8*math.pi*2
		local hx,hz = mgX+math.cos(a)*6.5, mgZ+math.sin(a)*6.5
		P{size=Vector3.new(2.5,4,1.2),pos=Vector3.new(hx,3.5,hz),
		  color=({C.white,C.ridePink,C.rideYellow,C.rideBlue})[i%4+1],
		  mat=Enum.Material.SmoothPlastic,par=fRides,name="Horse"}
		sphere(hx,6,hz,1.2,C.rideYellow,fRides)
	end
	-- 旗
	for i=0,3 do
		local a = i/4*math.pi*2
		P{size=Vector3.new(0.4,5,0.4),pos=Vector3.new(mgX+math.cos(a)*10,16.5,mgZ+math.sin(a)*10),
		  color=C.ridePurple,mat=Enum.Material.SmoothPlastic,par=fRides}
	end
	sgn(P{size=Vector3.new(12,2.5,0.5),pos=Vector3.new(mgX,18,mgZ),
	  color=C.ridePink,par=fRides},"🎠 メリーゴーランド",240,55)
	makeFlowerBed(mgX,mgZ+20,16,5,fDeco)
end

-- ★ コーヒーカップ（中央南西）
local ccX, ccZ = -150, 200
do
	P{size=Vector3.new(30,0.6,30),pos=Vector3.new(ccX,0.3,ccZ),
	  color=C.ridePurple,mat=Enum.Material.SmoothPlastic,par=fRides,name="CupBase",shape=Enum.PartType.Cylinder}
	for i=0,4 do
		local a = i/5*math.pi*2
		local cx2,cz2 = ccX+math.cos(a)*9, ccZ+math.sin(a)*9
		local col = ({C.rideRed,C.rideBlue,C.rideYellow,C.rideGreen,C.ridePink})[i+1]
		-- カップ本体
		P{size=Vector3.new(5,4.5,5),pos=Vector3.new(cx2,2.5,cz2),
		  color=col,mat=Enum.Material.SmoothPlastic,par=fRides,name="Cup",shape=Enum.PartType.Cylinder}
		-- カップ内側
		P{size=Vector3.new(3.5,5,3.5),pos=Vector3.new(cx2,3,cz2),
		  color=Color3.fromRGB(255,255,255),
		  mat=Enum.Material.SmoothPlastic,par=fRides,name="CupInner",shape=Enum.PartType.Cylinder}
		-- 取っ手
		P{size=Vector3.new(0.8,2.5,2.8),
		  pos=Vector3.new(cx2+3.2*math.cos(a+0.5),2.8,cz2+3.2*math.sin(a+0.5)),
		  color=col,mat=Enum.Material.SmoothPlastic,par=fRides,name="CupHandle"}
	end
	sgn(P{size=Vector3.new(14,2.5,0.5),pos=Vector3.new(ccX,8,ccZ-17),
	  color=C.ridePurple,par=fRides},"☕ コーヒーカップ",230,55)
end

-- ★ スライダー（東南）
local slX, slZ = 350, 200
do
	-- 滑り台の台（塔）
	P{size=Vector3.new(10,22,10),pos=Vector3.new(slX,11,slZ-15),
	  color=C.wallYellow,mat=Enum.Material.SmoothPlastic,par=fRides,name="SliderTower"}
	-- 屋根
	P{size=Vector3.new(12,2,12),pos=Vector3.new(slX,22.5,slZ-15),
	  color=C.roofRed,mat=Enum.Material.SmoothPlastic,par=fRides}
	-- 滑り台本体（斜め）
	P{size=Vector3.new(5,1,45),
	  cf=CFrame.new(slX,11,slZ+7)*CFrame.Angles(math.rad(-26),0,0),
	  color=C.rideBlue,mat=Enum.Material.SmoothPlastic,par=fRides,name="Slide"}
	-- 側壁
	for _,ox in ipairs({-2.7,2.7}) do
		P{size=Vector3.new(0.5,2.5,45),
		  cf=CFrame.new(slX+ox,12,slZ+7)*CFrame.Angles(math.rad(-26),0,0),
		  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fRides}
	end
	-- 階段
	for s=1,8 do
		P{size=Vector3.new(5,0.8,2),pos=Vector3.new(slX,s*2.5,slZ-15+s*1.2-8),
		  color=C.concrete,mat=Enum.Material.SmoothPlastic,par=fRides}
	end
	sgn(P{size=Vector3.new(10,2.5,0.5),pos=Vector3.new(slX,25,slZ-15),
	  color=C.rideBlue,par=fRides},"🌊 スライダー",180,55)
end

-- ★ ジェットコースター見せ台（北エリア）
local jcX, jcZ = 0, -300
do
	-- 支柱
	for i=0,6 do
		local sx = jcX-90+i*30
		P{size=Vector3.new(2.5,20+math.sin(i*0.8)*8,2.5),pos=Vector3.new(sx,10+math.sin(i*0.8)*4,-300),
		  color=C.metalDark,mat=Enum.Material.Metal,par=fRides}
	end
	-- レール
	for _,oz in ipairs({-1,1}) do
		P{size=Vector3.new(190,0.8,0.5),
		  cf=CFrame.new(jcX,20,jcZ+oz*1.5)*CFrame.Angles(0,0,0),
		  color=C.metal,mat=Enum.Material.Metal,par=fRides,name="Rail"}
	end
	-- 車両（見た目用）
	P{size=Vector3.new(8,5,5),pos=Vector3.new(jcX-30,22,jcZ),
	  color=C.rideRed,mat=Enum.Material.SmoothPlastic,par=fRides,name="CoasterCar1"}
	P{size=Vector3.new(8,4.5,4.8),pos=Vector3.new(jcX-21,22,jcZ),
	  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fRides,name="CoasterCar2"}
	P{size=Vector3.new(8,4.5,4.8),pos=Vector3.new(jcX-12,22,jcZ),
	  color=C.rideBlue,mat=Enum.Material.SmoothPlastic,par=fRides,name="CoasterCar3"}
	sgn(P{size=Vector3.new(18,3,0.5),pos=Vector3.new(jcX,26,jcZ),
	  color=C.rideRed,par=fRides},"🎢 ジェットコースター（展示）",300,60)
end

-- ★ ジャングルジム
local jgX, jgZ = -350, 200
do
	P{size=Vector3.new(22,0.6,22),pos=Vector3.new(jgX,0.3,jgZ),
	  color=C.sand,mat=Enum.Material.Sand,par=fRides}
	-- 縦横バー
	for i=0,2 do
		for j=0,2 do
			P{size=Vector3.new(0.8,18,0.8),pos=Vector3.new(jgX-8+i*8,9,jgZ-8+j*8),
			  color=C.rideRed,mat=Enum.Material.Metal,par=fRides}
		end
	end
	for lh=4,16,4 do
		P{size=Vector3.new(18,0.8,0.8),pos=Vector3.new(jgX,lh,jgZ-8),
		  color=C.rideYellow,mat=Enum.Material.Metal,par=fRides}
		P{size=Vector3.new(18,0.8,0.8),pos=Vector3.new(jgX,lh,jgZ),
		  color=C.rideYellow,mat=Enum.Material.Metal,par=fRides}
		P{size=Vector3.new(18,0.8,0.8),pos=Vector3.new(jgX,lh,jgZ+8),
		  color=C.rideYellow,mat=Enum.Material.Metal,par=fRides}
		P{size=Vector3.new(0.8,0.8,18),pos=Vector3.new(jgX-8,lh,jgZ),
		  color=C.rideBlue,mat=Enum.Material.Metal,par=fRides}
		P{size=Vector3.new(0.8,0.8,18),pos=Vector3.new(jgX+8,lh,jgZ),
		  color=C.rideBlue,mat=Enum.Material.Metal,par=fRides}
	end
	sgn(P{size=Vector3.new(12,2.5,0.5),pos=Vector3.new(jgX,20,jgZ),
	  color=C.rideGreen,par=fRides},"🧗 ジャングルジム",200,55)
end

-- ★ 巨大ケーキ（中央）
local ckX, ckZ = 150, -150
do
	P{size=Vector3.new(20,8,20),pos=Vector3.new(ckX,4,ckZ),
	  color=C.wallCream,mat=Enum.Material.SmoothPlastic,par=fDeco,name="CakeL1",shape=Enum.PartType.Cylinder}
	P{size=Vector3.new(14,7,14),pos=Vector3.new(ckX,11.5,ckZ),
	  color=C.ridePink,mat=Enum.Material.SmoothPlastic,par=fDeco,name="CakeL2",shape=Enum.PartType.Cylinder}
	P{size=Vector3.new(9,6,9),pos=Vector3.new(ckX,17,ckZ),
	  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fDeco,name="CakeL3",shape=Enum.PartType.Cylinder}
	-- ろうそく
	for i=0,4 do
		local a = i/5*math.pi*2
		local cx2,cz2 = ckX+math.cos(a)*3,ckZ+math.sin(a)*3
		P{size=Vector3.new(0.8,5,0.8),pos=Vector3.new(cx2,23,cz2),
		  color=C.candy1,mat=Enum.Material.SmoothPlastic,par=fDeco,name="Candle",shape=Enum.PartType.Cylinder}
		local fl = P{size=Vector3.new(0.6,0.6,0.6),pos=Vector3.new(cx2,26,cz2),
		  color=C.rideOrange,mat=Enum.Material.SmoothPlastic,par=fDeco,name="Flame",shape=Enum.PartType.Ball}
		lit(fl,Color3.fromRGB(255,160,60),0.8,6)
	end
	-- クリーム飾り
	for i=0,7 do
		local a = i/8*math.pi*2
		sphere(ckX+math.cos(a)*7,9,ckZ+math.sin(a)*7,1.2,C.white,fDeco)
	end
	sgn(P{size=Vector3.new(14,2.5,0.5),pos=Vector3.new(ckX,28,ckZ),
	  color=C.ridePink,par=fDeco},"🎂 ジャイアントケーキ",240,55)
end

-- ★ 虹の橋（北西）
local rbX, rbZ = -200, -280
do
	local rainbow = {C.rainbow1,C.rainbow2,C.rainbow3,C.rainbow4,C.rainbow5,C.rainbow6,C.rainbow7}
	for ri, rc in ipairs(rainbow) do
		local radius = 60 + (ri-1)*4
		for step = 0, 30 do
			local a = math.pi * step / 30
			local bx = rbX + math.cos(a)*radius
			local by = 2 + math.sin(a)*radius*0.5
			local bz2 = rbZ
			P{size=Vector3.new(2.5,3,3),pos=Vector3.new(bx,by,bz2+ri*2.5-10),
			  color=rc,mat=Enum.Material.SmoothPlastic,par=fDeco,name="Rainbow"}
		end
	end
	-- 橋の床
	for step=0,30 do
		local a = math.pi*step/30
		P{size=Vector3.new(6,1.5,20),
		  cf=CFrame.new(rbX+math.cos(a)*62,2+math.sin(a)*30,rbZ)*CFrame.Angles(0,0,-a+math.pi/2),
		  color=C.sidewalk,mat=Enum.Material.SmoothPlastic,par=fExtra}
	end
	sgn(P{size=Vector3.new(14,2.5,0.5),pos=Vector3.new(rbX,36,rbZ),
	  color=C.rainbow5,par=fExtra},"🌈 虹の橋",220,55)
end

-- ★ お菓子の家（東北）
local chX, chZ = 380, -280
do
	-- 壁
	P{size=Vector3.new(20,14,18),pos=Vector3.new(chX,7,chZ),
	  color=C.wallCream,mat=Enum.Material.SmoothPlastic,par=fExtra,name="CandyHouseWall"}
	-- 屋根
	W2{size=Vector3.new(22,10,10),
	  cf=CFrame.new(chX,17,chZ-4.5)*CFrame.Angles(0,0,0),
	  color=C.candy1,par=fExtra}
	W2{size=Vector3.new(22,10,10),
	  cf=CFrame.new(chX,17,chZ+4.5)*CFrame.Angles(0,math.pi,0),
	  color=C.candy1,par=fExtra}
	-- 窓（キャンディ色）
	for _,dx in ipairs({-6,6}) do
		P{size=Vector3.new(4,4,0.5),pos=Vector3.new(chX+dx,8,chZ+9.1),
		  color=C.candy3,mat=Enum.Material.SmoothPlastic,par=fExtra}
		P{size=Vector3.new(4,4,0.5),pos=Vector3.new(chX+dx,8,chZ-9.1),
		  color=C.candy4,mat=Enum.Material.SmoothPlastic,par=fExtra}
	end
	-- ドア
	P{size=Vector3.new(4,7,0.5),pos=Vector3.new(chX,3.5,chZ+9.1),
	  color=C.candy2,mat=Enum.Material.SmoothPlastic,par=fExtra,name="CandyDoor"}
	-- キャンディ装飾
	for i=0,5 do
		local cx2 = chX-10+i*4
		sphere(cx2,15.5,chZ,1,({C.candy1,C.candy2,C.candy3,C.candy4})[i%4+1],fExtra)
	end
	-- キャンディポール
	for _,dx in ipairs({-12,12}) do
		cyl(chX+dx,7,chZ+9,0.6,14,C.candy1,fExtra)
		sphere(chX+dx,14.5,chZ+9,2,C.candy3,fExtra)
	end
	sgn(P{size=Vector3.new(16,3,0.5),pos=Vector3.new(chX,24,chZ),
	  color=C.candy1,par=fExtra},"🏠 お菓子の家",240,60)
end

-- ★ ジャンプゾーン（スプリング）
local jzX, jzZ = -350, -180
do
	P{size=Vector3.new(40,0.5,40),pos=Vector3.new(jzX,0.25,jzZ),
	  color=C.rideGreen,mat=Enum.Material.SmoothPlastic,par=fRides,name="JumpZoneBase"}
	for i=0,4 do
		for j=0,4 do
			local sx = jzX - 16 + i*8
			local sz = jzZ - 16 + j*8
			local spring = P{size=Vector3.new(5.5,1,5.5),pos=Vector3.new(sx,1,sz),
			  color=({C.ridePink,C.rideYellow,C.rideGreen,C.rideBlue})[(i+j)%4+1],
			  mat=Enum.Material.SmoothPlastic,par=fRides,name="SpringPad"}
			spring.Touched:Connect(function(hit)
				local chr = hit.Parent
				local hum = chr:FindFirstChildOfClass("Humanoid")
				local hrp = chr:FindFirstChild("HumanoidRootPart")
				if hum and hrp then
					hrp.AssemblyLinearVelocity = Vector3.new(0, 90, 0)
				end
			end)
		end
	end
	sgn(P{size=Vector3.new(14,2.5,0.5),pos=Vector3.new(jzX,4,jzZ),
	  color=C.rideGreen,par=fRides},"🦘 ジャンプゾーン",220,55)
end

-- ★ 池（東南）
local lkX, lkZ = 500, 100
do
	P{size=Vector3.new(90,1.2,65),pos=Vector3.new(lkX,-0.6,lkZ),
	  color=C.waterDark,mat=Enum.Material.SmoothPlastic,par=fDeco,name="Lake",shape=Enum.PartType.Cylinder}
	P{size=Vector3.new(88,0.3,63),pos=Vector3.new(lkX,0.15,lkZ),
	  color=C.water,mat=Enum.Material.SmoothPlastic,par=fDeco,name="LakeSurface",shape=Enum.PartType.Cylinder}
	-- 石の縁
	for i=0,11 do
		local a = i/12*math.pi*2
		P{size=Vector3.new(5,1.5,3),
		  pos=Vector3.new(lkX+math.cos(a)*46,0.8,lkZ+math.sin(a)*33),
		  color=C.stone,mat=Enum.Material.SmoothPlastic,par=fDeco}
	end
	-- 池の周りに木・ベンチ
	for i=0,5 do
		local a = i/6*math.pi*2
		makeTree(lkX+math.cos(a)*60,lkZ+math.sin(a)*40,fTrees,2)
	end
	makeBench(lkX+50,0.2,lkZ,0,fDeco)
	makeBench(lkX-50,0.2,lkZ,0,fDeco)
	makeBench(lkX,0.2,lkZ+38,math.pi/2,fDeco)
end

-- ★ 動物記念像（ゾーン）
do
	-- ウサギ像
	local rx, rz = 240, 50
	sphere(rx,4.5,rz,4.5,C.white,fDeco)
	sphere(rx,9.5,rz,3.5,C.white,fDeco)
	sphere(rx,12.5,rz,2,C.white,fDeco) -- 頭
	-- 耳
	P{size=Vector3.new(1,6,1),pos=Vector3.new(rx-1,17,rz),color=C.white,mat=Enum.Material.SmoothPlastic,par=fDeco}
	P{size=Vector3.new(1,6,1),pos=Vector3.new(rx+1,17,rz),color=C.white,mat=Enum.Material.SmoothPlastic,par=fDeco}
	sphere(rx-1,17.5,rz,0.6,C.ridePink,fDeco)
	sphere(rx+1,17.5,rz,0.6,C.ridePink,fDeco)
	sgn(P{size=Vector3.new(8,2,0.5),pos=Vector3.new(rx,2,rz-6),
	  color=C.white,par=fDeco},"🐰 うさぎ",140,50)

	-- クマ像
	local bx, bz = -240, 50
	sphere(bx,5.5,bz,5.5,C.wallBrown,fDeco)
	sphere(bx,12.5,bz,4,C.wallBrown,fDeco)
	sphere(bx+2.5,14,bz-2,1.2,C.wallBrown,fDeco) -- 耳L
	sphere(bx-2.5,14,bz-2,1.2,C.wallBrown,fDeco) -- 耳R
	sphere(bx,13,bz+3.5,1.5,C.dirt,fDeco) -- 鼻
	sgn(P{size=Vector3.new(8,2,0.5),pos=Vector3.new(bx,2,bz+8),
	  color=C.wallBrown,par=fDeco},"🐻 くま",140,50)
end

-- ★ スポーンパッド
P{size=Vector3.new(14,0.6,14),pos=Vector3.new(0,0.3,460),
  color=C.gold,mat=Enum.Material.SmoothPlastic,par=fGround,name="SpawnPad"}
sgn(P{size=Vector3.new(12,2.5,0.5),pos=Vector3.new(0,1.5,460),
  color=C.rideYellow,par=fGround},"🍳 ここからスタート！",200,55)

-- ★ キャンディコースター入口（北ゲート）
do
	local ngX, ngZ = 0, -420
	P{size=Vector3.new(30,0.5,18),pos=Vector3.new(ngX,0.25,ngZ),
	  color=C.candy1,mat=Enum.Material.SmoothPlastic,par=fRides,name="CoasterEntrance"}
	for _,dx in ipairs({-13,13}) do
		P{size=Vector3.new(3.5,20,3.5),pos=Vector3.new(ngX+dx,10,ngZ),
		  color=C.ridePurple,mat=Enum.Material.SmoothPlastic,par=fRides}
		P{size=Vector3.new(1.5,1.5,1.5),pos=Vector3.new(ngX+dx,21.5,ngZ),
		  color=C.rideYellow,mat=Enum.Material.SmoothPlastic,par=fRides,shape=Enum.PartType.Ball}
	end
	P{size=Vector3.new(30,4,1.5),pos=Vector3.new(ngX,19,ngZ),
	  color=C.candy1,mat=Enum.Material.SmoothPlastic,par=fRides}
	local signPart = P{size=Vector3.new(22,4.5,0.5),pos=Vector3.new(ngX,24,ngZ),
	  color=C.ridePink,par=fRides}
	sgn(signPart,"🍭 キャンディコースター！",380,65,Color3.fromRGB(180,0,100))

	-- コースター入場テレパッド
	local tpad = P{size=Vector3.new(10,0.8,10),pos=Vector3.new(ngX,0.4,ngZ+5),
	  color=C.candy1,mat=Enum.Material.SmoothPlastic,par=fRides,name="CoasterTelepad"}
	sgn(tpad,"⭐ コースターへGO！",180,50,Color3.fromRGB(180,20,80))
	tpad.Touched:Connect(function(hit)
		local chr = hit.Parent
		local plr = PL:GetPlayerFromCharacter(chr)
		if plr and _G.enterCoaster then _G.enterCoaster(plr) end
		local hrp = chr:FindFirstChild("HumanoidRootPart")
		if hrp and _G.stageSpawns then
			local checkpoint = _G.getCheckpoint and _G.getCheckpoint(plr) or 1
			local sp = _G.stageSpawns[checkpoint]
			if sp then hrp.CFrame = CFrame.new(sp) + Vector3.new(0,5,0) end
		end
	end)
end

-- ============================================================
-- 8. コイン配置（パーク全体に分散）
-- ============================================================
print("[WorldBuilder] コイン配置中...")

-- 中央広場コイン
for i=-2,2 do
	for j=-2,2 do
		if (i*i+j*j) > 1 then
			makeCoin(i*30, 2, j*30, 5)
		end
	end
end
-- メインストリート沿い
for i=-6,6 do
	if i~=0 then
		makeCoin(35, 2, i*38, 5)
		makeCoin(-35,2, i*38, 5)
	end
end
-- 観覧車エリア
for i=1,4 do
	local a = i/4*math.pi*2
	makeCoin(fwX+math.cos(a)*16, 2, fwZ+math.sin(a)*16, 8)
end
-- メリーゴーランドエリア
for i=1,3 do
	local a = i/3*math.pi*2
	makeCoin(mgX+math.cos(a)*16, 2, mgZ+math.sin(a)*16, 8)
end
-- 巨大ケーキ周り
makeCoin(ckX+15,2,ckZ,    10)
makeCoin(ckX-15,2,ckZ,    10)
makeCoin(ckX,   2,ckZ+15, 10)
-- お菓子の家
makeCoin(chX+12,2,chZ,    12)
makeCoin(chX-12,2,chZ,    12)
makeCoin(chX,   2,chZ+12, 12)
-- 虹の橋入口
makeCoin(rbX+10,2,rbZ,    8)
makeCoin(rbX-10,2,rbZ,    8)
-- 池のほとり
makeCoin(lkX,2,lkZ+45,    6)
makeCoin(lkX+50,2,lkZ,    6)
-- 駐車場付近
for i=-3,3 do
	makeCoin(i*40,2,580, 5)
end
-- 北エリア（コースター方向）
for i=1,5 do
	makeCoin(math.random(-30,30),2,-80*i, 5)
end
-- 建物周り
makeCoin(0,-160,2, 7)
makeCoin(230,-115,2, 7)
makeCoin(-230,-115,2, 7)
-- ジャングルジム付近
makeCoin(jgX,2,jgZ+15, 8)
-- ジャンプゾーン
makeCoin(jzX+15,2,jzZ, 6)
makeCoin(jzX-15,2,jzZ, 6)

print("[WorldBuilder] コイン "..coinCount.."個 配置完了")

-- ============================================================
-- 9. 街灯（メインストリート沿い）
-- ============================================================
print("[WorldBuilder] 街灯生成中...")
for i=-10,10 do
	makeStreetLight(22,  i*50, fLights)
	makeStreetLight(-22, i*50, fLights)
	makeStreetLight(i*50,22,  fLights)
	makeStreetLight(i*50,-22, fLights)
end
-- 観覧車・メリーゴーランド周り
makeStreetLight(fwX+20,fwZ,    fLights)
makeStreetLight(fwX-20,fwZ,    fLights)
makeStreetLight(mgX+20,mgZ,    fLights)
makeStreetLight(mgX-20,mgZ,    fLights)

-- ============================================================
-- 10. 方向サイン
-- ============================================================
print("[WorldBuilder] 方向サイン配置中...")
local function dirSign(x,z, text, rot)
	local p = P{size=Vector3.new(0.4,9,0.4),pos=Vector3.new(x,4.5,z),
	  color=C.metalDark,mat=Enum.Material.Metal,par=fDeco}
	local board = P{size=Vector3.new(12,3,0.5),
	  cf=CFrame.new(x,8.5,z)*CFrame.Angles(0,rot or 0,0),
	  color=C.wallGreen,mat=Enum.Material.SmoothPlastic,par=fDeco}
	sgn(board,text,200,52,Color3.fromRGB(255,255,255),Color3.fromRGB(20,100,40))
end

dirSign(  50, 200, "← 🎡 観覧車",         0)
dirSign( -50, 200, "→ 🎠 メリーゴーランド",0)
dirSign(  50,-200, "↑ 🍭 コースター",      0)
dirSign( -50,-200, "↓ 🅿️ 駐車場",          0)
dirSign( 200,  50, "→ 🌊 スライダー",   math.pi/2)
dirSign(-200,  50, "← 🧗 ジャングルジム",math.pi/2)
dirSign(   0, 350, "↑ 🐰 うさぎ・🐻 くま",0)
dirSign( 350,-200, "→ 🏠 お菓子の家",   math.pi/2)
dirSign(-250,-250, "← 🌈 虹の橋",       math.pi/2)
dirSign( 200, 380, "🏨 ホテル →",         0)
dirSign(-200, 380, "← 🎁 おみやげ",       0)

-- ============================================================
-- 11. ライティング設定
-- ============================================================
print("[WorldBuilder] ライティング設定中...")
-- 既存のライト系オブジェクトを削除
local Lighting = game:GetService("Lighting")
for _, obj in ipairs(Lighting:GetChildren()) do
	if obj:IsA("Sky") or obj:IsA("Atmosphere") or obj:IsA("BloomEffect")
	or obj:IsA("ColorCorrectionEffect") or obj:IsA("SunRaysEffect") then
		obj:Destroy()
	end
end

Lighting.Brightness    = 1.4
Lighting.ClockTime     = 13.5
Lighting.Ambient       = Color3.fromRGB(100,96,88)
Lighting.OutdoorAmbient= Color3.fromRGB(148,142,134)
Lighting.FogEnd        = 1200
Lighting.FogColor      = Color3.fromRGB(200,210,220)

local atmos = Instance.new("Atmosphere")
atmos.Density  = 0.22
atmos.Offset   = 0.08
atmos.Haze     = 0.04
atmos.Glare    = 0.1
atmos.Color    = Color3.fromRGB(199,218,230)
atmos.Decay    = Color3.fromRGB(106,127,160)
atmos.Parent   = Lighting

local cc = Instance.new("ColorCorrectionEffect")
cc.Brightness = -0.06
cc.Contrast   = 0.12
cc.Saturation = 0.18
cc.TintColor  = Color3.fromRGB(255,250,245)
cc.Parent     = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.3
bloom.Size      = 18
bloom.Threshold = 0.9
bloom.Parent    = Lighting

local sky = Instance.new("Sky")
sky.SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex"
sky.SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex"
sky.SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex"
sky.SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex"
sky.SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex"
sky.SkyboxUp = "rbxasset://textures/sky/sky512_up.tex"
sky.Parent   = Lighting

-- ============================================================
-- 12. 起動後ライト輝度修正
-- ============================================================
task.defer(function()
	local function fixLights(model)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("PointLight") or d:IsA("SpotLight") then
				d.Brightness = math.min(d.Brightness, 1.0)
				d.Range      = math.min(d.Range, 16)
			end
			if d:IsA("Part") or d:IsA("WedgePart") then
				if d.Material == Enum.Material.Neon then
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end
	fixLights(workspace)
end)

print("[WorldBuilder] ✅ v8 Tree Tops風テーマパーク生成完了！")
print("  木: "..#treePositions.."本 / コイン: "..coinCount.."個")
