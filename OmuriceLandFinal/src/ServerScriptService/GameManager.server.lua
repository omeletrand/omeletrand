-- ============================================================
-- GameManager.server.lua  (v6)
-- コイン / ショップ / スピード・ジャンプ / DataStore
-- ============================================================
local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local DSS     = game:GetService("DataStoreService")
local DS      = DSS:GetDataStore("OmuriceLand_v6")

-- Events フォルダ（重複防止）
local EV = RS:FindFirstChild("Events") or Instance.new("Folder")
EV.Name = "Events"; EV.Parent = RS

local function ev(n)
	local e = EV:FindFirstChild(n)
	if not e then
		e = Instance.new("RemoteEvent")
		e.Name = n; e.Parent = EV
	end
	return e
end
local function fn(n)
	local f = EV:FindFirstChild(n)
	if not f then
		f = Instance.new("RemoteFunction")
		f.Name = n; f.Parent = EV
	end
	return f
end

local evHUD    = ev("UpdateHUD")
local evNotif  = ev("ShowNotif")
local evCoin   = ev("CoinGet")
local evStage  = ev("StageComplete")
local evBuy    = ev("BuyItem")
local fnData   = fn("GetData")
ev("ReturnToPark")

-- ============================================================
-- ショップアイテム定義
-- ============================================================
local ITEMS = {
	{id="spd1", name="🏃 スニーカーLv1",    price=30,  desc="少し速くなる！",            eff="speed",  val=20},
	{id="spd2", name="⚡ スニーカーLv2",    price=80,  desc="かなり速くなる！",          eff="speed",  val=26},
	{id="spd3", name="🚀 ロケットシューズ",  price=180, desc="めちゃくちゃ速い！",        eff="speed",  val=34},
	{id="jmp1", name="🦘 ジャンプシューズ",  price=60,  desc="高くジャンプ！",            eff="jump",   val=70},
	{id="jmp2", name="🪂 スーパージャンプ",  price=130, desc="超高くジャンプ！",          eff="jump",   val=95},
	{id="cx2",  name="🪙 コイン2倍カード",   price=150, desc="コインが2倍になる！",       eff="coinx",  val=2},
	{id="cx3",  name="💎 コイン3倍カード",   price=350, desc="コインがなんと3倍に！",     eff="coinx",  val=3},
}

local pData = {}

local function newData()
	return {
		coins       = 100,
		stage       = 1,
		checkpoint  = 1,
		inCoaster   = false,
		visitCount  = 0,
		lastVisit   = 0,
		speedLevel  = 16,
		jumpPower   = 50,
		coinMult    = 1,
		items       = {},
	}
end

local function load(uid)
	local ok, d = pcall(function() return DS:GetAsync("v6_"..uid) end)
	if ok and d then
		local base = newData()
		for k, v in pairs(d) do base[k] = v end
		return base
	end
	return newData()
end

local function save(uid, d)
	pcall(function() DS:SetAsync("v6_"..uid, d) end)
end

local function sendHUD(p)
	local d = pData[p.UserId]
	if not d then return end
	evHUD:FireClient(p, {
		coins      = d.coins,
		stage      = d.stage,
		checkpoint = d.checkpoint,
		inCoaster  = d.inCoaster,
		speedLevel = d.speedLevel,
		jumpPower  = d.jumpPower,
		coinMult   = d.coinMult,
		items      = d.items,
	})
end

local function notify(p, msg, col)
	evNotif:FireClient(p, {msg = msg, color = col or "Yellow"})
end

local function applyStats(p, d)
	local c = p.Character
	if not c then return end
	local h = c:FindFirstChildOfClass("Humanoid")
	if not h then return end
	h.WalkSpeed = d.speedLevel or 16
	h.JumpPower  = d.jumpPower  or 50
end

-- ============================================================
-- _G 公開関数
-- ============================================================
_G.addCoins = function(p, amount)
	local d = pData[p.UserId]
	if not d then return end
	local total = math.floor(amount * (d.coinMult or 1))
	d.coins = d.coins + total
	sendHUD(p)
	evCoin:FireClient(p, total)
end

_G.setCheckpoint = function(p, n)
	local d = pData[p.UserId]
	if not d then return end
	if n > (d.checkpoint or 1) then
		d.checkpoint = n
		sendHUD(p)
		notify(p, "⭐ チェックポイント！ステージ"..n.."から再開できるよ！", "Gold")
	end
end

_G.getCheckpoint = function(p)
	local d = pData[p.UserId]
	return d and d.checkpoint or 1
end

_G.stageComplete = function(p, n)
	local d = pData[p.UserId]
	if not d then return end
	local bonus = math.floor((15 + n * 5) * (d.coinMult or 1))
	d.coins = d.coins + bonus
	if n > (d.stage or 0) then d.stage = n end
	d.checkpoint = math.min(n + 1, 10)
	sendHUD(p)
	evStage:FireClient(p, {
		stageNum  = n,
		coinBonus = bonus,
		nextStage = n < 10 and n + 1 or nil,
	})
	task.delay(3, function()
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp and _G.stageSpawns then
			local sp = _G.stageSpawns[math.min(n + 1, 10)]
			if sp then hrp.CFrame = CFrame.new(sp) end
		end
	end)
end

_G.enterCoaster = function(p)
	local d = pData[p.UserId]
	if not d then return end
	d.inCoaster = true
	sendHUD(p)
	notify(p, "🍭 キャンディコースターへようこそ！", "Pink")
end

_G.exitCoaster = function(p)
	local d = pData[p.UserId]
	if not d then return end
	d.inCoaster = false
	sendHUD(p)
	notify(p, "🍳 Omurice Land に戻ったよ！", "Yellow")
end

-- ============================================================
-- ショップ購入
-- ============================================================
evBuy.OnServerEvent:Connect(function(p, itemId)
	local d = pData[p.UserId]
	if not d then return end
	local item
	for _, it in ipairs(ITEMS) do
		if it.id == itemId then item = it; break end
	end
	if not item then return end
	-- cx アイテムの重複チェック
	if item.eff == "coinx" then
		for _, id in ipairs(d.items or {}) do
			if id == itemId then
				notify(p, "そのカードはもう持ってるよ！", "Red")
				return
			end
		end
	end
	if d.coins < item.price then
		notify(p, "コインが足りない！あと"..(item.price - d.coins).."コイン必要！", "Red")
		return
	end
	d.coins = d.coins - item.price
	table.insert(d.items, itemId)
	if item.eff == "speed" then
		d.speedLevel = math.max(d.speedLevel or 16, item.val)
	elseif item.eff == "jump" then
		d.jumpPower  = math.max(d.jumpPower  or 50, item.val)
	elseif item.eff == "coinx" then
		d.coinMult   = math.max(d.coinMult   or 1,  item.val)
	end
	applyStats(p, d)
	sendHUD(p)
	notify(p, "✅ "..item.name.." を買ったよ！", "Gold")
end)

-- ============================================================
-- GetData
-- ============================================================
fnData.OnServerInvoke = function(p)
	return {
		data  = pData[p.UserId] or newData(),
		items = ITEMS,
	}
end

-- ============================================================
-- プレイヤー入退室
-- ============================================================
Players.PlayerAdded:Connect(function(p)
	local d = load(p.UserId)
	d.visitCount = (d.visitCount or 0) + 1
	local now   = os.time()
	local first = (d.visitCount == 1)
	if first then
		d.coins = d.coins + 100
	elseif now - (d.lastVisit or 0) >= 86400 then
		d.coins = d.coins + 50
	end
	d.lastVisit = now
	pData[p.UserId] = d

	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyStats(p, d)
		sendHUD(p)
		task.delay(1.5, function()
			if first then
				notify(p, "🍳 Omurice Land へようこそ！+100コイン！", "Yellow")
			else
				notify(p, "🍳 おかえり！"..p.Name.."！", "Yellow")
			end
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(p)
	local d = pData[p.UserId]
	if d then
		save(p.UserId, d)
		pData[p.UserId] = nil
	end
end)

game:BindToClose(function()
	for uid, d in pairs(pData) do
		save(uid, d)
	end
end)

-- 定期HUD更新（30秒ごと）
task.spawn(function()
	while true do
		task.wait(30)
		for _, p in ipairs(Players:GetPlayers()) do
			sendHUD(p)
		end
	end
end)

print("[GameManager] ✅ v6 起動！ショップ7種・DataStore・全イベント登録完了")
