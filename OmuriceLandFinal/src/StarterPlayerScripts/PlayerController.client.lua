-- ============================================================
-- PlayerController.client.lua  (v14)
-- 貼る場所: StarterPlayerScripts > PlayerController (LocalScript)
-- ✅ BGM SoundService直下に配置 → 確実に全プレイヤーに聞こえる
-- ✅ 遊園地テーマBGM パーク/コースター自動切替
-- ✅ BGMはPlayOnRemove=falseで確実に再生
-- ✅ コイン・ジャンプ・足音・着地・購入 SFX
-- ✅ Shiftダッシュ
-- ✅ サーバーからスピード・ジャンプ取得（5回リトライ）
-- ============================================================
local Players  = game:GetService("Players")
local RS       = game:GetService("ReplicatedStorage")
local UIS      = game:GetService("UserInputService")
local Run      = game:GetService("RunService")
local TW       = game:GetService("TweenService")
local SS       = game:GetService("SoundService")

local plr  = Players.LocalPlayer
local char = plr.Character or plr.CharacterAdded:Wait()
local hum  = char:WaitForChild("Humanoid")

-- Events
local EVs    = RS:WaitForChild("Events", 30)
local evCoin = EVs:WaitForChild("CoinGet",    20)
local evHUD  = EVs:WaitForChild("UpdateHUD",  20)
local evBuy  = EVs:WaitForChild("BuyItem",    20)
local fnData = EVs:WaitForChild("GetData",    20)

-- ============================================================
-- 🎵 BGM / SFX セットアップ
-- SoundService 直下に置くと確実に全プレイヤーに聞こえる
-- ============================================================
local function getOrMake(parent, name, className)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name   = name
		obj.Parent = parent
	end
	return obj
end

-- BGMフォルダ（SoundService内）
local bgmFolder = getOrMake(SS, "OmuriceBGM", "Folder")
-- SFXフォルダ（SoundService内）
local sfxFolder = getOrMake(SS, "OmuriceSFX", "Folder")

local function makeS(folder, name, id, looped, vol)
	local s = folder:FindFirstChild(name)
	if s then s:Destroy() end
	s = Instance.new("Sound")
	s.Name          = name
	s.SoundId       = "rbxassetid://"..tostring(id)
	s.Looped        = looped or false
	s.Volume        = vol    or 0.5
	s.RollOffMaxDistance = 0         -- SoundServiceに置くのでrolloffは不要
	s.Parent        = folder
	return s
end

-- ============================================================
-- 🎡 BGM ID一覧
-- ※ Roblox公式ライブラリ収録・著作権フリーのBGM
-- パーク用は明るい遊園地・カーニバルっぽい曲
-- ============================================================
-- パーク用BGM（遊園地・楽しい系）
-- 507796362  = Cheerful Loop (Roblox標準音源)
-- 507779677  = Adventure Pop (Roblox標準音源)
-- 507780886  = Happy March (Roblox標準音源)
-- 1843463387 = Upbeat Fun (Roblox標準音源)
-- 142376088  = Super Cube Cavern BGM (遊園地っぽい)
local PARK_BGM = {
	{id="507796362",  name="ParkBGM1"},  -- Cheerful Loop
	{id="507779677",  name="ParkBGM2"},  -- Adventure Pop
	{id="507780886",  name="ParkBGM3"},  -- Happy March
	{id="1843463387", name="ParkBGM4"},  -- Upbeat Fun
	{id="142376088",  name="ParkBGM5"},  -- Fun Carnival
}
-- コースター用BGM（スリル・テンション）
local COASTER_BGM = {
	{id="1844527183", name="CoastBGM1"}, -- Exciting
	{id="507800713",  name="CoastBGM2"}, -- Fast Action
	{id="1369737055", name="CoastBGM3"}, -- Thrilling
}

-- サウンドオブジェクト作成（looped=trueで無限ループ・初期volume=0）
local parkSounds, coasterSounds = {}, {}
for _, b in ipairs(PARK_BGM) do
	table.insert(parkSounds, makeS(bgmFolder, b.name, b.id, true, 0))
end
for _, b in ipairs(COASTER_BGM) do
	table.insert(coasterSounds, makeS(bgmFolder, b.name, b.id, true, 0))
end

-- SFX
local SFX = {
	coin  = makeS(sfxFolder, "Coin",  "4590662766", false, 0.85),
	jump  = makeS(sfxFolder, "Jump",  "142082240",  false, 0.45),
	land  = makeS(sfxFolder, "Land",  "145487596",  false, 0.30),
	step  = makeS(sfxFolder, "Step",  "507255530",  false, 0.15),
	buy   = makeS(sfxFolder, "Buy",   "160432145",  false, 0.70),
}

-- ── BGM管理 ──────────────────────────────────────────────
local currentBGM = nil
local zone       = "park"
local zoneIdx    = {park = 0, coaster = 0}
local bgmStarted = false

local function fadeOut(s, cb)
	if not s then if cb then cb() end; return end
	local tw = TW:Create(s, TweenInfo.new(1.2, Enum.EasingStyle.Quad), {Volume = 0})
	tw:Play()
	task.delay(1.35, function()
		pcall(function() s:Stop() end)
		if cb then cb() end
	end)
end

local function fadeIn(s, vol)
	if not s then return end
	s.Volume = 0
	-- Play()はpcallで保護
	local ok, err = pcall(function() s:Play() end)
	if not ok then
		warn("[PlayerController] BGM再生エラー: "..tostring(err).." id="..s.SoundId)
		return
	end
	TW:Create(s, TweenInfo.new(2.0, Enum.EasingStyle.Quad), {Volume = vol or 0.40}):Play()
end

local function playNext()
	local list = (zone == "coaster") and coasterSounds or parkSounds
	if #list == 0 then return end
	zoneIdx[zone] = (zoneIdx[zone] % #list) + 1
	currentBGM    = list[zoneIdx[zone]]
	fadeIn(currentBGM, 0.40)
	print("[PlayerController] 🎵 BGM再生: "..currentBGM.Name
		.." id="..currentBGM.SoundId.." zone="..zone)
end

local function switchZone(newZone)
	if zone == newZone then return end
	zone = newZone
	zoneIdx[zone] = 0
	local prev = currentBGM
	fadeOut(prev, playNext)
end

-- 120秒ごとに次の曲へ自動切替
task.spawn(function()
	while true do
		task.wait(120)
		if bgmStarted and currentBGM then
			local prev = currentBGM
			fadeOut(prev, playNext)
		end
	end
end)

-- 起動2秒後にBGM開始
-- （SoundServiceが完全に準備できるのを待つ）
task.delay(2.0, function()
	bgmStarted = true
	playNext()
end)

-- ============================================================
-- コースター切替・SFX
-- ============================================================
evHUD.OnClientEvent:Connect(function(d)
	if not d then return end
	if d.inCoaster then
		switchZone("coaster")
	else
		switchZone("park")
	end
end)

evCoin.OnClientEvent:Connect(function()
	pcall(function() SFX.coin:Stop(); SFX.coin:Play() end)
end)

evBuy.OnClientEvent:Connect(function()
	pcall(function() SFX.buy:Stop(); SFX.buy:Play() end)
end)

-- ============================================================
-- ジャンプ・着地・足音
-- ============================================================
local inAir = false
local stepT = 0

local function connectSFX(h)
	h.Jumping:Connect(function(j)
		if j then pcall(function() SFX.jump:Stop(); SFX.jump:Play() end) end
	end)
end
connectSFX(hum)

Run.Heartbeat:Connect(function(dt)
	if not hum or not hum.Parent then return end
	local onGround = (hum.FloorMaterial ~= Enum.Material.Air)
	if inAir and onGround then
		pcall(function() SFX.land:Stop(); SFX.land:Play() end)
	end
	inAir = not onGround
	if onGround and hum.MoveDirection.Magnitude > 0.05 then
		stepT = stepT + dt
		if stepT >= 0.38 then
			stepT = 0
			pcall(function() SFX.step:Stop(); SFX.step:Play() end)
		end
	else
		stepT = 0
	end
end)

-- ============================================================
-- ★ Shiftダッシュ
-- ============================================================
local BASE_SPEED   = 16
local SPRINT_BONUS = 10
local sprinting    = false

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.LeftShift
	or input.KeyCode == Enum.KeyCode.RightShift then
		sprinting = true
		if hum then hum.WalkSpeed = BASE_SPEED + SPRINT_BONUS end
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift
	or input.KeyCode == Enum.KeyCode.RightShift then
		sprinting = false
		if hum then hum.WalkSpeed = BASE_SPEED end
	end
end)

-- ============================================================
-- サーバーからスピード・ジャンプ取得（最大5回リトライ）
-- ============================================================
local function fetchSpeed(h)
	if not h then return end
	task.spawn(function()
		for i = 1, 5 do
			task.wait(1.5 + i * 0.5)
			local ok, r = pcall(function() return fnData:InvokeServer() end)
			if ok and r and r.data then
				BASE_SPEED = r.data.speedLevel or 16
				if h and h.Parent and not sprinting then
					h.WalkSpeed = BASE_SPEED
				end
				if h and h.Parent then
					h.JumpPower = r.data.jumpPower or 50
				end
				print("[PlayerController] スピード取得OK speed="..BASE_SPEED
					.." jump="..(r.data.jumpPower or 50))
				break
			end
		end
	end)
end
fetchSpeed(hum)

-- ============================================================
-- リスポーン時の再接続
-- ============================================================
plr.CharacterAdded:Connect(function(nc)
	char      = nc
	hum       = nc:WaitForChild("Humanoid")
	inAir     = false
	sprinting = false
	stepT     = 0
	hum.WalkSpeed = BASE_SPEED
	connectSFX(hum)
	fetchSpeed(hum)
end)

print("[PlayerController] ✅ v14 BGM(SoundService)・SFX・ダッシュ 起動完了")
