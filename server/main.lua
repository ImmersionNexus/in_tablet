-- ============================================
-- Server Side
-- ============================================

local Bridge = exports['in_bridge']:GetBridge()

-- ============================================
-- Callbacks
-- ============================================

--- タブレットアイテムを所持しているかチェック
Bridge.RegisterCallback('in_tablet:server:hasTablet', function(source, cb)
    if not Config.RequireItem then
        cb(true)
        return
    end
    
    local hasItem = Bridge.HasItem(source, Config.TabletItem, 1)
    cb(hasItem)
end)

--- プレイヤーのジョブを取得
Bridge.RegisterCallback('in_tablet:server:getPlayerJob', function(source, cb)
    local job, grade = Bridge.GetJob(source)
    cb(job)
end)

--- プレイヤーがジョブアクセス権を持っているかチェック
Bridge.RegisterCallback('in_tablet:server:hasJobAccess', function(source, cb, allowedJobs)
    if not allowedJobs or #allowedJobs == 0 then
        cb(true)
        return
    end
    
    local playerJob, grade = Bridge.GetJob(source)
    
    for _, job in ipairs(allowedJobs) do
        if playerJob == job then
            cb(true)
            return
        end
    end
    
    cb(false)
end)

-- ============================================
-- Events
-- ============================================

--- プレイヤーにタブレットを付与
RegisterNetEvent('in_tablet:server:giveTablet', function()
    local source = source
    
    if Config.RequireItem then
        if Bridge.AddItem(source, Config.TabletItem, 1) then
            Bridge.Notify(
                'タブレット取得',
                'タブレットを入手しました',
                'success',
                3000
            )
        end
    end
end)

-- ============================================
-- Commands
-- ============================================

--- タブレットを付与するコマンド（管理者用）
RegisterCommand('givetablet', function(source, args, rawCommand)
    local targetId = tonumber(args[1]) or source
    
    -- 権限チェック（管理者のみ）
    if source ~= 0 then  -- サーバーコンソールでない場合
        -- ここに管理者チェックを追加
        -- 例: if not IsPlayerAceAllowed(source, 'command.givetablet') then return end
    end
    
    if Config.RequireItem then
        Bridge.AddItem(targetId, Config.TabletItem, 1)
        print(('[in_tablet] Tablet given to player %s'):format(targetId))
    end
end, false)

-- ============================================
-- Logging
-- ============================================

--- アプリ使用ログ（オプション）
RegisterNetEvent('in_tablet:server:logAppUsage', function(appId, appName)
    local source = source
    local playerName = Bridge.GetPlayerName(source)
    local identifier = Bridge.GetIdentifier(source)
    
    -- ログを記録
    Bridge.Log(
        source,
        'tablet_app_usage',
        ('%s opened app: %s'):format(playerName, appName),
        {
            appId = appId,
            identifier = identifier,
        }
    )
    
    -- Discord Webhook（オプション）
    -- Bridge.SendDiscordLog(
    --     'YOUR_WEBHOOK_URL',
    --     'Tablet Logger',
    --     'App Usage',
    --     {
    --         {name = 'Player', value = playerName, inline = true},
    --         {name = 'App', value = appName, inline = true},
    --     },
    --     0x3498DB
    -- )
end)

-- ============================================
-- Startup
-- ============================================

CreateThread(function()
    print('[in_tablet] Server initialized')
end)
