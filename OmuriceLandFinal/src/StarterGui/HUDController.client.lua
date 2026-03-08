-- ============================================================
-- HUDController.client.lua  (v9)
-- 貼る場所: StarterGui > HUDController (LocalScript)
-- ✅ コイン・スピード表示（起動時GetDataで即取得・最大7回リトライ）
-- ✅ 通知・ショップ・コースターバー
-- ✅ コイン取得エフェクト・ステージクリア演出
-- ✅ ヒントバー・スプラッシュ
-- ============================================================
local Players  = game:GetService("Players")
local RS       = game:GetService("ReplicatedStorage")
local TW       = game:GetService("TweenService")

local plr  = Players.LocalPlayer
local pGui = plr:WaitForChild("PlayerGui")

-- 古いHUDを消す（重複防止）
local old = pGui:FindFirstChild("HUD")
if old then old:Destroy() end

-- Events を待つ（長めに待つ）
local EVs     = RS:WaitForChild("Events",  30)
local evHUD   = EVs:WaitForChild("UpdateHUD",    20)
local evNotif = EVs:WaitForChild("ShowNotif",    20)
local evCoin  = EVs:WaitForChild("CoinGet",      20)
local evStage = EVs:WaitForChild("StageComplete",20)
local evBuy   = EVs:WaitForChild("BuyItem",      20)
local fnData  = EVs:WaitForChild("GetData",      20)

-- ScreenGui（死んでも消えない）
local sg = Instance.new("ScreenGui")
sg.Name           = "HUD"
sg.ResetOnSpawn   = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.IgnoreGuiInset = false
sg.Parent         = pGui

-- ============================================================
-- ヘルパー
-- ============================================================
local function mkFrame(par, name, size, pos, bg, alpha, radius)
	local f = Instance.new("Frame")
	f.Name                   = name
	f.Size                   = size
	f.Position               = pos
	f.BackgroundColor3       = bg    or Color3.fromRGB(20,15,5)
	f.BackgroundTransparency = alpha or 0
	f.BorderSizePixel        = 0
	f.Parent                 = par
	if radius and radius > 0 then
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,radius); c.Parent = f
	end
	return f
end

local function mkLabel(par, name, text, size, pos, color, font, xAlign)
	local l = Instance.new("TextLabel")
	l.Name                   = name
	l.Size                   = size
	l.Position               = pos
	l.BackgroundTransparency = 1
	l.Text                   = text
	l.TextColor3             = color  or Color3.new(1,1,1)
	l.TextScaled             = true
	l.Font                   = font   or Enum.Font.GothamBold
	l.TextXAlignment         = xAlign or Enum.TextXAlignment.Center
	l.Parent                 = par
	return l
end

local function mkBtn(par, name, text, size, pos, bg, tc, cb)
	local b = Instance.new("TextButton")
	b.Name             = name
	b.Size             = size
	b.Position         = pos
	b.BackgroundColor3 = bg or Color3.fromRGB(255,200,0)
	b.BorderSizePixel  = 0
	b.Text             = text
	b.TextColor3       = tc or Color3.fromRGB(30,10,0)
	b.TextScaled       = true
	b.Font             = Enum.Font.GothamBold
	b.Parent           = par
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,12); c.Parent = b
	if cb then b.MouseButton1Click:Connect(cb) end
	return b
end

-- ============================================================
-- 1. コインバー（左上）
-- ============================================================
local coinBar = mkFrame(sg, "CoinBar",
	UDim2.new(0,195,0,56),
	UDim2.new(0,10,0,10),
	Color3.fromRGB(16,10,2), 0.07, 22)

local coinStroke = Instance.new("UIStroke")
coinStroke.Color     = Color3.fromRGB(255,215,40)
coinStroke.Thickness = 2.5
coinStroke.Parent    = coinBar

mkLabel(coinBar,"Icon","🪙",
	UDim2.new(0,42,1,0), UDim2.new(0,5,0,0),
	Color3.fromRGB(255,220,50))

local coinLbl = mkLabel(coinBar,"Num","---",
	UDim2.new(1,-56,1,0), UDim2.new(0,50,0,0),
	Color3.fromRGB(255,228,65),
	Enum.Font.GothamBold,
	Enum.TextXAlignment.Left)

-- ============================================================
-- 2. スピードバー（コインの下）
-- ============================================================
local speedBar = mkFrame(sg,"SpeedBar",
	UDim2.new(0,195,0,36),
	UDim2.new(0,10,0,70),
	Color3.fromRGB(16,10,2), 0.12, 14)

local speedLbl = mkLabel(speedBar,"SpLbl","🏃 ×1.0",
	UDim2.new(1,-8,1,0), UDim2.new(0,5,0,0),
	Color3.fromRGB(155,218,255),
	Enum.Font.Gotham,
	Enum.TextXAlignment.Left)

-- ============================================================
-- 3. コースターバー（上部中央・コースター時のみ）
-- ============================================================
local coasterBar = mkFrame(sg,"CoasterBar",
	UDim2.new(0,270,0,42),
	UDim2.new(0.5,-135,0,10),
	Color3.fromRGB(140,18,80), 0.08, 16)
coasterBar.Visible = false

mkLabel(coasterBar,"Icon","🍭",
	UDim2.new(0,32,1,0), UDim2.new(0,4,0,0))

local stageLbl = mkLabel(coasterBar,"StgLbl","ステージ 1",
	UDim2.new(1,-40,1,0), UDim2.new(0,36,0,0),
	Color3.fromRGB(255,200,240),
	Enum.Font.GothamBold,
	Enum.TextXAlignment.Left)

-- ============================================================
-- 4. 通知バー（スライドイン）
-- ============================================================
local notifF = mkFrame(sg,"Notif",
	UDim2.new(0,420,0,54),
	UDim2.new(0.5,-210,0,-66),
	Color3.fromRGB(16,10,2), 0.06, 18)

local notifLbl = mkLabel(notifF,"Txt","",
	UDim2.new(1,-14,1,0), UDim2.new(0,7,0,0))

local notifLine = mkFrame(notifF,"Line",
	UDim2.new(1,0,0,3), UDim2.new(0,0,1,-3),
	Color3.fromRGB(255,215,40), 0, 2)

local nQ = {}; local nBusy = false
local COLOR_MAP = {
	Yellow = Color3.fromRGB(255,220,50),
	Gold   = Color3.fromRGB(220,175,40),
	Pink   = Color3.fromRGB(255,130,200),
	Red    = Color3.fromRGB(255,65,65),
	Cyan   = Color3.fromRGB(100,210,255),
	White  = Color3.new(1,1,1),
}

local function showNextNotif()
	if nBusy or #nQ == 0 then return end
	nBusy = true
	local item = table.remove(nQ, 1)
	notifLbl.Text = item.msg
	notifLine.BackgroundColor3 = COLOR_MAP[item.color] or COLOR_MAP.Yellow
	TW:Create(notifF,
		TweenInfo.new(0.32,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
		{Position=UDim2.new(0.5,-210,0,10)}):Play()
	task.delay(3.0,function()
		TW:Create(notifF,
			TweenInfo.new(0.24,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
			{Position=UDim2.new(0.5,-210,0,-66)}):Play()
		task.delay(0.28,function() nBusy=false; showNextNotif() end)
	end)
end

evNotif.OnClientEvent:Connect(function(item)
	table.insert(nQ,item); showNextNotif()
end)

-- ============================================================
-- 5. ショップボタン（右下）
-- ============================================================
local shopBtn = mkBtn(sg,"ShopBtn","🛒 ショップ",
	UDim2.new(0,140,0,46),
	UDim2.new(1,-154,1,-60),
	Color3.fromRGB(255,168,0),
	Color3.fromRGB(40,15,0))

-- ============================================================
-- 6. ショップパネル
-- ============================================================
local shopPanel = mkFrame(sg,"ShopPanel",
	UDim2.new(0,390,0,500),
	UDim2.new(0.5,-195,0.5,-250),
	Color3.fromRGB(22,12,2), 0.04, 24)
shopPanel.Visible = false
shopPanel.ZIndex  = 40

mkLabel(shopPanel,"Title","🛒 アイテムショップ",
	UDim2.new(1,-14,0,46), UDim2.new(0,7,0,6),
	Color3.fromRGB(255,218,48))

mkBtn(shopPanel,"CloseBtn","✕",
	UDim2.new(0,38,0,38), UDim2.new(1,-46,0,7),
	Color3.fromRGB(200,28,28), Color3.new(1,1,1),
	function() shopPanel.Visible = false end)

local shopCoinLbl = mkLabel(shopPanel,"ShopCoin","所持: 🪙 ---",
	UDim2.new(1,-14,0,28), UDim2.new(0,7,0,56),
	Color3.fromRGB(255,210,65), Enum.Font.Gotham)

local scrollF = Instance.new("ScrollingFrame")
scrollF.Size                   = UDim2.new(1,-12,1,-98)
scrollF.Position               = UDim2.new(0,6,0,94)
scrollF.BackgroundTransparency = 1
scrollF.ScrollBarThickness     = 6
scrollF.ScrollBarImageColor3   = Color3.fromRGB(200,150,25)
scrollF.BorderSizePixel        = 0
scrollF.CanvasSize             = UDim2.new(0,0,0,0)
scrollF.Parent                 = shopPanel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0,8)
listLayout.Parent  = scrollF

local cachedItems = {}
local cachedOwned = {}

local function rebuildShop(coins)
	for _,c in ipairs(scrollF:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local totalH = 0
	for idx, item in ipairs(cachedItems) do
		local owned = false
		for _,id in ipairs(cachedOwned) do
			if id == item.id then owned = true; break end
		end
		local row = mkFrame(scrollF,"Row"..idx,
			UDim2.new(1,0,0,72), UDim2.new(0,0,0,0),
			Color3.fromRGB(34,17,3), 0.07, 12)
		row.LayoutOrder = idx
		mkLabel(row,"IName",item.name,
			UDim2.new(1,-100,0,30), UDim2.new(0,8,0,4),
			Color3.new(1,1,1), Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		mkLabel(row,"IDesc",item.desc,
			UDim2.new(1,-100,0,27), UDim2.new(0,8,0,36),
			Color3.fromRGB(175,175,175), Enum.Font.Gotham, Enum.TextXAlignment.Left)
		if owned then
			local bf = mkFrame(row,"OwnBadge",
				UDim2.new(0,88,0,42), UDim2.new(1,-96,0.5,-21),
				Color3.fromRGB(35,135,35), 0, 10)
			mkLabel(bf,"OT","✅ 所持",UDim2.new(1,0,1,0),UDim2.new(0,0,0,0),Color3.new(1,1,1))
		else
			local canBuy = (coins or 0) >= item.price
			mkBtn(row,"BuyBtn","🪙"..item.price,
				UDim2.new(0,88,0,42), UDim2.new(1,-96,0.5,-21),
				canBuy and Color3.fromRGB(215,148,0) or Color3.fromRGB(82,62,42),
				Color3.new(1,1,1),
				canBuy and function()
					evBuy:FireServer(item.id)
					shopPanel.Visible = false
				end or nil)
		end
		totalH = totalH + 80
	end
	scrollF.CanvasSize = UDim2.new(0,0,0,totalH)
end

shopBtn.MouseButton1Click:Connect(function()
	shopPanel.Visible = not shopPanel.Visible
	if shopPanel.Visible then
		local ok, r = pcall(function() return fnData:InvokeServer() end)
		if ok and r then
			cachedItems = r.items or {}
			cachedOwned = (r.data and r.data.items) or {}
			local c = (r.data and r.data.coins) or 0
			shopCoinLbl.Text = "所持: 🪙 "..c
			rebuildShop(c)
		end
	end
end)

-- ============================================================
-- 7. パークへ戻るボタン（コースター中のみ）
-- ============================================================
local backBtn = mkBtn(sg,"BackBtn","🍳 パークへ戻る",
	UDim2.new(0,162,0,46),
	UDim2.new(1,-176,1,-60),
	Color3.fromRGB(205,30,30), Color3.new(1,1,1),
	function()
		local hrp = plr.Character
			and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp then hrp.CFrame = CFrame.new(0,3,460) end
	end)
backBtn.Visible = false

-- ============================================================
-- 8. HUD更新（UpdateHUDイベント受信）
-- ============================================================
evHUD.OnClientEvent:Connect(function(d)
	if not d then return end
	-- コイン表示
	coinLbl.Text = tostring(d.coins or 0)
	-- スピード倍率
	local sp   = d.speedLevel or 16
	local mult = math.floor(sp / 16 * 10 + 0.5) / 10
	speedLbl.Text = "🏃 ×"..string.format("%.1f", mult)
	if (d.coinMult or 1) >= 2 then
		speedLbl.Text = speedLbl.Text.."  🪙×"..(d.coinMult or 2)
	end
	-- コースターモード
	if d.inCoaster then
		coasterBar.Visible = true
		backBtn.Visible    = true
		shopBtn.Visible    = false
		stageLbl.Text      = "ステージ "..(d.checkpoint or 1)
	else
		coasterBar.Visible = false
		backBtn.Visible    = false
		shopBtn.Visible    = true
	end
	-- ショップ開いていたら更新
	if shopPanel.Visible then
		shopCoinLbl.Text = "所持: 🪙 "..(d.coins or 0)
		cachedOwned      = d.items or {}
		rebuildShop(d.coins)
	end
end)

-- ★ 起動時にGetDataでコイン数を即取得して表示（最大7回リトライ）
task.spawn(function()
	for retry = 1, 7 do
		task.wait(1.0 + retry * 0.5)
		local ok, r = pcall(function() return fnData:InvokeServer() end)
		if ok and r and r.data then
			-- コイン
			coinLbl.Text = tostring(r.data.coins or 0)
			-- スピード
			local sp   = r.data.speedLevel or 16
			local mult = math.floor(sp / 16 * 10 + 0.5) / 10
			speedLbl.Text = "🏃 ×"..string.format("%.1f", mult)
			if (r.data.coinMult or 1) >= 2 then
				speedLbl.Text = speedLbl.Text.."  🪙×"..(r.data.coinMult or 2)
			end
			break  -- 成功したら終了
		end
	end
end)

-- ============================================================
-- 9. コイン取得エフェクト（+🪙 が上に浮かぶ）
-- ============================================================
evCoin.OnClientEvent:Connect(function(amt)
	local lbl = Instance.new("TextLabel")
	lbl.Size                   = UDim2.new(0,96,0,44)
	lbl.Position               = UDim2.new(0.5, math.random(-80,80), 0.42, math.random(-18,18))
	lbl.BackgroundTransparency = 1
	lbl.Text                   = "+🪙"..(amt or 1)
	lbl.TextColor3             = Color3.fromRGB(255,215,48)
	lbl.TextScaled             = true
	lbl.Font                   = Enum.Font.GothamBold
	lbl.ZIndex                 = 20
	lbl.Parent                 = sg
	TW:Create(lbl,
		TweenInfo.new(0.95,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
		{Position=UDim2.new(0.5,math.random(-80,80),0.27,0), TextTransparency=1}):Play()
	task.delay(1.0, function() lbl:Destroy() end)
end)

-- ============================================================
-- 10. ステージクリア演出
-- ============================================================
evStage.OnClientEvent:Connect(function(d)
	local ov = mkFrame(sg,"ClearOv",
		UDim2.new(1,0,1,0), UDim2.new(0,0,0,0),
		Color3.fromRGB(255,215,40), 0.30)
	ov.ZIndex = 30
	local t1 = mkLabel(ov,"T1","🎉 ステージ"..d.stageNum.." クリア！",
		UDim2.new(0.82,0,0,92), UDim2.new(0.09,0,0.24,0),
		Color3.fromRGB(210,30,30)); t1.ZIndex=31
	local t2 = mkLabel(ov,"T2","+🪙"..(d.coinBonus or 0).." コイン！",
		UDim2.new(0.62,0,0,58), UDim2.new(0.19,0,0.47,0),
		Color3.fromRGB(65,20,0)); t2.ZIndex=31
	local msg = d.nextStage
		and "➡️ ステージ"..d.nextStage.."へ！"
		or  "🌟 全ステージクリア！おめでとう！"
	local t3 = mkLabel(ov,"T3",msg,
		UDim2.new(0.62,0,0,48), UDim2.new(0.19,0,0.64,0),
		d.nextStage and Color3.fromRGB(25,25,190) or Color3.fromRGB(185,125,0))
	t3.ZIndex = 31
	task.delay(3.5,function()
		local ti = TweenInfo.new(0.6,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
		for _,x in ipairs({ov,t1,t2,t3}) do
			TW:Create(x,ti,{BackgroundTransparency=1,TextTransparency=1}):Play()
		end
		task.delay(0.7, function() ov:Destroy() end)
	end)
end)

-- ============================================================
-- 11. ヒントバー（下部・5秒ごとに切り替え）
-- ============================================================
local hintBar = mkFrame(sg,"HintBar",
	UDim2.new(0,500,0,36),
	UDim2.new(0.5,-250,1,-50),
	Color3.fromRGB(16,10,2), 0.16, 12)

local HINTS = {
	"💡 光るコイン💰を踏むと +5コイン！パーク中に沢山あるよ！",
	"🛒 右下「ショップ」でスニーカーを買うと速くなるよ！",
	"🍭 キャンディコースターは北のゲートから入れるよ！",
	"🎡 観覧車に乗れるよ！シートに近づいてEキーを押そう！",
	"🎠 メリーゴーランドに乗れるよ！シートに近づいてEキーを押そう！",
	"☕ コーヒーカップに乗れるよ！ぐるぐる回って楽しいよ！",
	"🏎️ ゴーカートに乗れるよ！乗ったらWASDで運転しよう！",
	"🚂 ミニ列車に乗れるよ！パークをぐるっと一周！",
	"🏃 Shiftキーでダッシュできるよ！",
	"🎈 浮かんでいる風船を触るとコインGET！",
	"💰 光る宝箱に触れると大量コイン！60秒で復活するよ！",
	"🎨 カラータイルを踏むと色が変わってコインGET！",
	"🌟 スターゲートをくぐると +5コイン！",
	"🦘 ジャンプパッドは色で飛距離が違うよ！青が一番高い！",
	"🪙 コイン2倍カードを買うとコインが2倍になる！",
	"⭐ チェックポイントを踏むとそこから再スタートできる！",
	"🌈 虹の橋の踏み石を踏むと色が変わる！",
	"🏠 お菓子の家にはコインが沢山あるよ！",
	"🍬 空から落ちてくるお菓子を踏めるかな？",
}

local hLbl = mkLabel(hintBar,"HintLbl",HINTS[1],
	UDim2.new(1,-12,1,0), UDim2.new(0,6,0,0),
	Color3.fromRGB(235,235,235), Enum.Font.Gotham)

local hIdx = 1
task.spawn(function()
	while true do
		task.wait(5)
		hIdx = hIdx % #HINTS + 1
		TW:Create(hLbl,TweenInfo.new(0.22,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
			{TextTransparency=1}):Play()
		task.wait(0.26)
		hLbl.Text = HINTS[hIdx]
		TW:Create(hLbl,TweenInfo.new(0.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
			{TextTransparency=0}):Play()
	end
end)

-- ============================================================
-- 12. スプラッシュ画面（起動時1回だけ）
-- ============================================================
local splash = mkFrame(sg,"Splash",
	UDim2.new(1,0,1,0), UDim2.new(0,0,0,0),
	Color3.fromRGB(255,195,38), 0)
splash.ZIndex = 50

local sp1 = mkLabel(splash,"L1","🍳 Omurice Land",
	UDim2.new(0.84,0,0,90), UDim2.new(0.08,0,0.22,0),
	Color3.fromRGB(190,30,30)); sp1.ZIndex=51
local sp2 = mkLabel(splash,"L2","🏎️☕🚂🎡 乗り物で遊ぼう！",
	UDim2.new(0.72,0,0,52), UDim2.new(0.14,0,0.47,0),
	Color3.fromRGB(85,30,0)); sp2.ZIndex=51
local sp3 = mkLabel(splash,"L3","💰宝箱・🎈風船・🌟ゲートでコインGET！",
	UDim2.new(0.72,0,0,40), UDim2.new(0.14,0,0.62,0),
	Color3.fromRGB(65,30,0)); sp3.ZIndex=51

task.delay(2.8, function()
	local ti = TweenInfo.new(0.7,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
	TW:Create(splash,ti,{BackgroundTransparency=1}):Play()
	for _,x in ipairs({sp1,sp2,sp3}) do
		TW:Create(x,ti,{TextTransparency=1}):Play()
	end
	task.delay(0.8, function() splash:Destroy() end)
end)

print("[HUDController] ✅ v9 起動！コイン即時表示・乗り物/インタラクティブ対応完了")
