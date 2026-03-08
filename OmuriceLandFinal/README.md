# 🍳 OmuriceLand Final

Roblox テーマパーク Lua スクリプト集。

## ファイル構成

| ファイル | 場所 | 説明 |
|---------|------|------|
| GameManager.server.lua | ServerScriptService | コイン・ショップ・DataStore |
| WorldBuilder.server.lua | ServerScriptService | テーマパーク地形・建物生成 |
| CandyCoaster.server.lua | ServerScriptService | キャンディコースター10ステージ |
| RideController.server.lua | ServerScriptService | 乗り物システム（コーヒーカップ・ゴーカート・列車など） |
| InteractiveWorld.server.lua | ServerScriptService | 宝箱・風船・タイル・スターゲートなど |
| HUDController.client.lua | StarterGui | HUD・ショップUI |
| PlayerController.client.lua | StarterPlayerScripts | BGM・SFX・ダッシュ |

## 乗り物 (RideController)
- ☕ **コーヒーカップ** 5台: Eキーで乗るとぐるぐる回転
- 🏎️ **ゴーカート** 4台: WASD で自分で運転
- 🎠 **メリーゴーランド**: 8席・上下動付き回転
- 🎡 **観覧車**: ゴンドラ4個・高い景色
- 🚂 **ミニ列車**: パーク内一周コース

## インタラクティブ要素 (InteractiveWorld)
- 💰 宝箱 5個 (+15〜25コイン、60秒で復活)
- 🎨 カラータイル 40枚 (踏むと色変わり+2コイン)
- 🎈 風船 16個 (触れると+3コイン、12秒で復活)
- 🌟 スターゲート 3か所 (+5コイン)
- 🦘 ジャンプパッド 5個 (色で飛距離が違う)
- 💃 ダンサー 3体 (アニメーション付き)

## BGM
SoundService直下に配置した音源が確実に再生されます。
パーク用5曲・コースター用3曲、120秒ごとに自動切替。
