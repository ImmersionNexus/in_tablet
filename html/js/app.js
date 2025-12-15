// ============================================
// Global Variables
// ============================================

let currentApps = [];
let currentConfig = {};
let currentScreen = 'home';

// ============================================
// NUI Message Handler
// ============================================

window.addEventListener('message', function(event) {
    const data = event.data;

    switch(data.action) {
        case 'openTablet':
            openTablet(data.apps, data.config);
            break;
        case 'closeTablet':
            closeTablet();
            break;
        case 'updateApps':
            updateApps(data.apps);
            break;
        case 'showHome':
            showScreen('home');
            break;
        case 'showSettings':
            showScreen('settings');
            break;
    }
});

// ============================================
// Tablet Functions
// ============================================

/**
 * タブレットを開く
 * @param {Array} apps - アプリリスト
 * @param {Object} config - 設定
 */
function openTablet(apps, config) {
    currentApps = apps;
    currentConfig = config;
    
    // アプリを表示
    renderApps();
    
    // タブレットを表示
    $('#tablet-container').removeClass('tablet-hidden');
    
    // 時計を更新
    updateClock();
    setInterval(updateClock, 1000);
    
    // ホーム画面を表示
    showScreen('home');
}

/**
 * タブレットを閉じる
 */
function closeTablet() {
    $('#tablet-container').addClass('tablet-hidden');
    
    // NUIにメッセージを送信
    $.post('https://in_tablet/closeTablet', JSON.stringify({}));
}

/**
 * アプリを更新
 * @param {Array} apps - 新しいアプリリスト
 */
function updateApps(apps) {
    currentApps = apps;
    renderApps();
}

/**
 * アプリをレンダリング
 */
function renderApps() {
    const appGrid = $('#app-grid');
    appGrid.empty();
    
    currentApps.forEach((app, index) => {
        // 色の計算
        const appColor = app.color || '#3498db';
        const appColorDark = darkenColor(appColor, 20);
        
        // アプリアイテムを作成
        const appItem = $('<div>')
            .addClass('app-item')
            .css({
                'animation-delay': `${index * 0.05}s`
            })
            .on('click', function() {
                openApp(app);
            });
        
        // アプリアイコン
        const appIcon = $('<div>')
            .addClass('app-icon')
            .css({
                '--app-color': appColor,
                '--app-color-dark': appColorDark
            })
            .html(`<i class="${app.icon}"></i>`);
        
        // アプリ名
        const appName = $('<div>')
            .addClass('app-name')
            .text(app.name);
        
        appItem.append(appIcon, appName);
        appGrid.append(appItem);
    });
}

/**
 * アプリを開く
 * @param {Object} app - アプリ情報
 */
function openApp(app) {
    // システムアプリの処理
    if (app.type === 'system') {
        if (app.id === 'home') {
            showScreen('home');
            return;
        } else if (app.id === 'settings') {
            showScreen('settings');
            return;
        }
    }
    
    // アニメーション効果
    playClickAnimation(event.target);
    
    // NUIにメッセージを送信
    $.post('https://in_tablet/openApp', JSON.stringify({
        appId: app.id
    }), function(response) {
        if (response.success) {
            console.log(`App opened: ${app.name}`);
        } else {
            console.error(`Failed to open app: ${response.message}`);
        }
    });
}

/**
 * 画面を切り替える
 * @param {string} screenId - 画面ID
 */
function showScreen(screenId) {
    // すべての画面を非表示
    $('.screen').removeClass('active');
    
    // 指定された画面を表示
    $(`#${screenId}-screen`).addClass('active');
    
    // ページタイトルを更新
    let title = 'ホーム';
    if (screenId === 'settings') {
        title = '設定';
    }
    $('#page-title').text(title);
    
    currentScreen = screenId;
}

// ============================================
// Navigation Functions
// ============================================

/**
 * ホーム画面に戻る
 */
function goHome() {
    showScreen('home');
}

/**
 * 前の画面に戻る
 */
function goBack() {
    if (currentScreen === 'settings') {
        showScreen('home');
    }
}

// ============================================
// Utility Functions
// ============================================

/**
 * 時計を更新
 */
function updateClock() {
    const now = new Date();
    const hours = String(now.getHours()).padStart(2, '0');
    const minutes = String(now.getMinutes()).padStart(2, '0');
    $('#current-time').text(`${hours}:${minutes}`);
}

/**
 * 色を暗くする
 * @param {string} color - HEX色コード
 * @param {number} percent - 暗くする割合（0-100）
 * @returns {string} - 暗くしたHEX色コード
 */
function darkenColor(color, percent) {
    const num = parseInt(color.replace('#', ''), 16);
    const amt = Math.round(2.55 * percent);
    const R = (num >> 16) - amt;
    const G = (num >> 8 & 0x00FF) - amt;
    const B = (num & 0x0000FF) - amt;
    return '#' + (
        0x1000000 +
        (R < 255 ? (R < 1 ? 0 : R) : 255) * 0x10000 +
        (G < 255 ? (G < 1 ? 0 : G) : 255) * 0x100 +
        (B < 255 ? (B < 1 ? 0 : B) : 255)
    ).toString(16).slice(1);
}

/**
 * クリックアニメーションを再生
 * @param {HTMLElement} element - アニメーション対象
 */
function playClickAnimation(element) {
    const $element = $(element).closest('.app-item');
    $element.addClass('pulse');
    
    setTimeout(() => {
        $element.removeClass('pulse');
    }, 500);
}

// ============================================
// Keyboard Events
// ============================================

document.addEventListener('keydown', function(event) {
    // ESCキーでタブレットを閉じる
    if (event.key === 'Escape') {
        closeTablet();
    }
    
    // Backspaceで戻る
    if (event.key === 'Backspace') {
        event.preventDefault();
        goBack();
    }
});

// ============================================
// Settings Handlers
// ============================================

// 明るさスライダー
$('#brightness-slider').on('input', function() {
    const brightness = $(this).val();
    $('.tablet-device').css('opacity', brightness / 100);
});

// ============================================
// Debug Functions (開発用)
// ============================================

// 開発環境でのテスト用
if (window.location.protocol === 'file:') {
    console.log('[DEBUG] Running in file:// mode');
    
    // テスト用のダミーデータ
    const dummyApps = [
        {
            id: 'home',
            name: 'ホーム',
            icon: 'fas fa-home',
            color: '#3498db',
            type: 'system',
            system: true,
            order: 0,
        },
        {
            id: 'police',
            name: 'Police MDT',
            icon: 'fas fa-shield-alt',
            color: '#3498db',
            type: 'event',
            order: 1,
        },
        {
            id: 'banking',
            name: 'Banking',
            icon: 'fas fa-university',
            color: '#2ecc71',
            type: 'export',
            order: 2,
        },
        {
            id: 'garage',
            name: 'Garage',
            icon: 'fas fa-car',
            color: '#e74c3c',
            type: 'command',
            order: 3,
        },
        {
            id: 'phone',
            name: 'Phone',
            icon: 'fas fa-mobile-alt',
            color: '#9b59b6',
            type: 'nui',
            order: 4,
        },
        {
            id: 'settings',
            name: '設定',
            icon: 'fas fa-cog',
            color: '#95a5a6',
            type: 'system',
            system: true,
            order: 999,
        },
    ];
    
    const dummyConfig = {
        backgroundColor: '#1a1a1a',
        iconSize: 80,
        grid: {
            columns: 4,
            rows: 3,
        },
        animationSpeed: 300,
    };
    
    // 1秒後にタブレットを開く
    setTimeout(() => {
        openTablet(dummyApps, dummyConfig);
    }, 1000);
}
