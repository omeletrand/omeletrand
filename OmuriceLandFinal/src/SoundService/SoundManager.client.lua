-- ============================================================
-- SoundManager.client.lua
-- 貼る場所: SoundService の中に「LocalScript」を新規作成して貼る
--
-- ★ なぜここに置くか？
--   SoundService の LocalScript は
--   ゲーム開始と同時に最速で実行されるため
--   BGM・SFXが必ず鳴る。PlayerController に頼らない独立した実装。
-- ============================================================

local SS  = game:GetService("SoundService")
local RS  = game:GetService("ReplicatedStorage")
local TW  = game:GetService("TweenService")
local Players = game:GetService("Players")

local plr = Players.LocalPlayer

-- ============================================================
-- BGM リスト（Roblox公式フリー音源）
-- ============================================================
local BGM = {
    park = {
        "1843463387",   -- Happy Upbeat
        "1369737055",   -- Upbeat Kids
        "507796362",    -- Adventure
        "1837403445",   -- Fun Game
        "2531523644",   -- Cheerful Loop
    },
    coaster = {
        "1844527183",   -- Space Rush
        "1369737055",   -- Excitement
        "507796362",    -- Adventure
    },
}

-- ============================================================
-- SFX リスト（Roblox標準・確実に鳴る）
-- ============================================================
local SFX_IDS = {
    coin  = "4590662766",
    jump  = "142082240",
    land  = "142082240",
    step  = "507255530",
    buy   = "160432145",
    clear = "4590662766",
}

-- ============================================================
-- Sound オブジェクト生成ヘルパー
-- ★ SoundService の直下に置く → 3Dロールオフなし・常に聴こえる
-- ============================================================
local function makeSound(id, looped, vol)
    local s = Instance.new("Sound")
    s.SoundId  = "rbxassetid://" .. tostring(id)
    s.Looped   = looped or false
    s.Volume   = vol or 0.5
    s.Parent   = SS   -- ← SoundService直下が重要
    return s
end

-- BGM用サウンドを全部先に生成（事前ロード）
local bgmSounds = { park = {}, coaster = {} }
for _, id in ipairs(BGM.park) do
    table.insert(bgmSounds.park, makeSound(id, true, 0))
end
for _, id in ipairs(BGM.coaster) do
    table.insert(bgmSounds.coaster, makeSound(id, true, 0))
end

-- SFX生成
local SFX = {}
for name, id in pairs(SFX_IDS) do
    SFX[name] = makeSound(id, false, 0.6)
end
SFX.step.Volume = 0.18
SFX.land.Volume = 0.30

-- ============================================================
-- BGM プレイヤー
-- ============================================================
local currentBGM  = nil
local zone        = "park"
local zoneIdx     = { park = 0, coaster = 0 }

local function fadeOut(s, onDone)
    if not s then if onDone then onDone() end; return end
    TW:Create(s, TweenInfo.new(1.0, Enum.EasingStyle.Quad), {Volume=0}):Play()
    task.delay(1.1, function()
        pcall(function() s:Stop() end)
        if onDone then onDone() end
    end)
end

local function fadeIn(s, vol)
    if not s then return end
    s.Volume = 0
    s:Play()
    TW:Create(s, TweenInfo.new(1.5, Enum.EasingStyle.Quad), {Volume = vol or 0.30}):Play()
end

local function playNextTrack()
    local list = bgmSounds[zone]
    if not list or #list == 0 then return end
    zoneIdx[zone] = (zoneIdx[zone] % #list) + 1
    local next = list[zoneIdx[zone]]
    fadeIn(next, 0.30)
    currentBGM = next

    -- 曲が終わったら次の曲へ（Looped=trueだが120秒で強制ローテーション）
    task.delay(120, function()
        if currentBGM == next then
            fadeOut(next, playNextTrack)
        end
    end)
end

local function switchZone(newZone)
    if zone == newZone then return end
    zone = newZone
    zoneIdx[zone] = 0
    local prev = currentBGM
    fadeOut(prev, playNextTrack)
end

-- ★ 起動 2 秒後に BGM スタート（ロード完了を待つ）
task.delay(2.0, function()
    playNextTrack()
    print("[SoundManager] ✅ BGM開始！ゾーン:", zone)
end)

-- ============================================================
-- Events からコースター判定・SFX受け取り
-- ============================================================
task.spawn(function()
    local EVs = RS:WaitForChild("Events", 30)
    if not EVs then
        warn("[SoundManager] Events フォルダが見つかりません")
        return
    end

    -- HUD更新イベント → コースターゾーン切り替え
    local evHUD = EVs:WaitForChild("UpdateHUD", 20)
    evHUD.OnClientEvent:Connect(function(d)
        if not d then return end
        if d.inCoaster then
            switchZone("coaster")
        else
            switchZone("park")
        end
    end)

    -- コイン取得 → コインSFX
    local evCoin = EVs:WaitForChild("CoinGet", 20)
    evCoin.OnClientEvent:Connect(function()
        local s = SFX.coin
        if s then
            s:Stop(); s:Play()
        end
    end)

    print("[SoundManager] ✅ Events 接続完了")
end)

-- ============================================================
-- キャラクターのジャンプ・着地・足音SFX
-- ============================================================
local inAir  = false
local stepT  = 0

local function connectChar(char)
    local hum = char:WaitForChild("Humanoid")
    local hrp = char:WaitForChild("HumanoidRootPart")

    -- ジャンプ
    hum.Jumping:Connect(function(active)
        if active then
            SFX.jump:Stop(); SFX.jump:Play()
        end
    end)

    -- Heartbeat で着地・足音チェック
    local conn
    conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not hum or not hum.Parent then
            conn:Disconnect(); return
        end
        local onGround = hum.FloorMaterial ~= Enum.Material.Air

        -- 着地検知
        if inAir and onGround then
            SFX.land:Stop(); SFX.land:Play()
        end
        inAir = not onGround

        -- 足音（歩いているときだけ）
        if onGround and hum.MoveDirection.Magnitude > 0.05 then
            stepT = stepT + dt
            if stepT >= 0.38 then
                stepT = 0
                SFX.step:Stop(); SFX.step:Play()
            end
        else
            stepT = 0
        end
    end)
end

-- 初回キャラ
if plr.Character then
    task.spawn(function() connectChar(plr.Character) end)
end
plr.CharacterAdded:Connect(function(char)
    inAir = false; stepT = 0
    task.spawn(function() connectChar(char) end)
end)

print("[SoundManager] ✅ 起動！BGM・SFX・ジャンプ音・足音・コイン音 全対応")
