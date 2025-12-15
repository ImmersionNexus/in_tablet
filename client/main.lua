-- ============================================
-- Variables
-- ============================================

local Bridge = exports['in_bridge']:GetBridge()
local isTabletOpen = false
local tabletProp = nil
local tabletDict = Config.Animation.dict
local tabletAnim = Config.Animation.anim

-- ============================================
-- Functions
-- ============================================

--- タブレットが開いているかチェック
--- @return boolean
local function IsTabletOpen()
    return isTabletOpen
end

--- タブレットを開く
local function OpenTablet()
    if isTabletOpen then return end
    
    -- アイテムチェック
    if Config.RequireItem then
        Bridge.TriggerCallback('in_tablet:server:hasTablet', function(hasTablet)
            if not hasTablet then
                Bridge.Notify(
                    Config.Notifications.itemRequired.title,
                    Config.Notifications.itemRequired.message,
                    Config.Notifications.itemRequired.type,
                    Config.Notifications.itemRequired.duration
                )
                return
            end
            
            OpenTabletInternal()
        end)
    else
        OpenTabletInternal()
    end
end

--- タブレットを開く（内部処理）
function OpenTabletInternal()
    local ped = PlayerPedId()
    
    -- アニメーションとPropを表示
    RequestAnimDict(tabletDict)
    while not HasAnimDictLoaded(tabletDict) do
        Wait(100)
    end
    
    -- Prop作成
    local propModel = GetHashKey(Config.Animation.prop)
    RequestModel(propModel)
    while not HasModelLoaded(propModel) do
        Wait(100)
    end
    
    -- アニメーション再生
    TaskPlayAnim(ped, tabletDict, tabletAnim, 3.0, 3.0, -1, 49, 0, false, false, false)
    
    -- Propを手に持たせる
    tabletProp = CreateObject(propModel, 0.0, 0.0, 0.0, true, true, false)
    AttachEntityToEntity(
        tabletProp,
        ped,
        GetPedBoneIndex(ped, Config.Animation.bone),
        Config.Animation.pos.x,
        Config.Animation.pos.y,
        Config.Animation.pos.z,
        Config.Animation.rot.x,
        Config.Animation.rot.y,
        Config.Animation.rot.z,
        true, true, false, true, 1, true
    )
    
    -- UIを表示
    SendNUIMessage({
        action = 'openTablet',
        apps = GetAvailableApps(),
        config = {
            backgroundColor = Config.UI.backgroundColor,
            iconSize = Config.UI.iconSize,
            grid = Config.UI.grid,
            animationSpeed = Config.UI.animationSpeed,
        }
    })
    
    SetNuiFocus(true, true)
    isTabletOpen = true
    
    -- コントロール無効化
    CreateThread(function()
        while isTabletOpen do
            DisableControlAction(0, 1, true) -- LookLeftRight
            DisableControlAction(0, 2, true) -- LookUpDown
            DisableControlAction(0, 24, true) -- Attack
            DisableControlAction(0, 25, true) -- Aim
            DisableControlAction(0, 142, true) -- MeleeAttackAlternate
            DisableControlAction(0, 106, true) -- VehicleMouseControlOverride
            Wait(0)
        end
    end)
end

--- タブレットを閉じる
local function CloseTablet()
    if not isTabletOpen then return end
    
    local ped = PlayerPedId()
    
    -- アニメーション停止
    StopAnimTask(ped, tabletDict, tabletAnim, 1.0)
    
    -- Prop削除
    if DoesEntityExist(tabletProp) then
        DeleteObject(tabletProp)
        tabletProp = nil
    end
    
    -- UI非表示
    SendNUIMessage({
        action = 'closeTablet'
    })
    
    SetNuiFocus(false, false)
    isTabletOpen = false
end

--- タブレット開閉トグル
local function ToggleTablet()
    if isTabletOpen then
        CloseTablet()
    else
        OpenTablet()
    end
end

--- 利用可能なアプリを取得
--- @return table
function GetAvailableApps()
    local availableApps = {}
    
    -- サーバーからジョブ情報を取得
    Bridge.TriggerCallback('in_tablet:server:getPlayerJob', function(playerJob)
        for _, app in ipairs(Config.Apps) do
            -- ジョブチェック
            local hasAccess = true
            if app.jobs and #app.jobs > 0 then
                hasAccess = false
                for _, job in ipairs(app.jobs) do
                    if playerJob == job then
                        hasAccess = true
                        break
                    end
                end
            end
            
            if hasAccess then
                table.insert(availableApps, {
                    id = app.id,
                    name = app.name,
                    icon = app.icon,
                    color = app.color,
                    type = app.type,
                    order = app.order or 100,
                    system = app.system or false,
                })
            end
        end
        
        -- 順序でソート
        table.sort(availableApps, function(a, b)
            return a.order < b.order
        end)
    end)
    
    -- 同期的に待つ必要があるため、一時的に全アプリを返す
    local tempApps = {}
    for _, app in ipairs(Config.Apps) do
        table.insert(tempApps, {
            id = app.id,
            name = app.name,
            icon = app.icon,
            color = app.color,
            type = app.type,
            order = app.order or 100,
            system = app.system or false,
            jobs = app.jobs,
        })
    end
    
    table.sort(tempApps, function(a, b)
        return a.order < b.order
    end)
    
    return tempApps
end

-- ============================================
-- NUI Callbacks
-- ============================================

--- NUIからアプリを開くリクエスト
RegisterNUICallback('openApp', function(data, cb)
    local appId = data.appId
    
    -- アプリ設定を取得
    local app = nil
    for _, a in ipairs(Config.Apps) do
        if a.id == appId then
            app = a
            break
        end
    end
    
    if not app then
        cb({ success = false, message = 'App not found' })
        return
    end
    
    -- ジョブチェック
    if app.jobs and #app.jobs > 0 then
        Bridge.TriggerCallback('in_tablet:server:hasJobAccess', function(hasAccess)
            if not hasAccess then
                Bridge.Notify(
                    Config.Notifications.jobRestricted.title,
                    Config.Notifications.jobRestricted.message,
                    Config.Notifications.jobRestricted.type,
                    Config.Notifications.jobRestricted.duration
                )
                cb({ success = false, message = 'Job restricted' })
                return
            end
            
            -- システムアプリの処理
            if app.type == 'system' then
                if app.id == 'home' then
                    SendNUIMessage({ action = 'showHome' })
                elseif app.id == 'settings' then
                    SendNUIMessage({ action = 'showSettings' })
                end
                cb({ success = true })
                return
            end
            
            -- アプリを開く
            TriggerEvent('in_tablet:client:openApp', app)
            cb({ success = true })
        end, app.jobs)
    else
        -- ジョブ制限なし
        if app.type == 'system' then
            if app.id == 'home' then
                SendNUIMessage({ action = 'showHome' })
            elseif app.id == 'settings' then
                SendNUIMessage({ action = 'showSettings' })
            end
            cb({ success = true })
            return
        end
        
        TriggerEvent('in_tablet:client:openApp', app)
        cb({ success = true })
    end
end)

--- NUIからタブレットを閉じるリクエスト
RegisterNUICallback('closeTablet', function(data, cb)
    CloseTablet()
    cb({ success = true })
end)

--- NUIから設定を保存
RegisterNUICallback('saveSettings', function(data, cb)
    -- 設定を保存（将来的な拡張用）
    cb({ success = true })
end)

-- ============================================
-- Events
-- ============================================

--- タブレットを開く（イベント）
RegisterNetEvent('in_tablet:client:open', function()
    OpenTablet()
end)

--- タブレットを閉じる（イベント）
RegisterNetEvent('in_tablet:client:close', function()
    CloseTablet()
end)

--- タブレット開閉トグル（イベント）
RegisterNetEvent('in_tablet:client:toggle', function()
    ToggleTablet()
end)

-- ============================================
-- Key Mapping
-- ============================================

RegisterKeyMapping('tablet', 'Open Tablet', 'keyboard', Config.OpenKey)
RegisterCommand('tablet', function()
    ToggleTablet()
end, false)

-- ============================================
-- Exports
-- ============================================

exports('OpenTablet', OpenTablet)
exports('CloseTablet', CloseTablet)
exports('IsTabletOpen', IsTabletOpen)

-- ============================================
-- Cleanup
-- ============================================

--- プレイヤーが死亡したらタブレットを閉じる
CreateThread(function()
    while true do
        Wait(1000)
        
        if isTabletOpen then
            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPauseMenuActive() then
                CloseTablet()
            end
        end
    end
end)

--- リソース停止時のクリーンアップ
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    
    if isTabletOpen then
        CloseTablet()
    end
end)
