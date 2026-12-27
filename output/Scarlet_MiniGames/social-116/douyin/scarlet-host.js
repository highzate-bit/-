'use strict';

// Install synchronously during game.js startup, before loading the engine.
// Host callbacks only change this small snapshot; GDScript polls on its own frame.
function install(api, platform, options) {
    const douyin = platform === 'douyin';
    const state = {
        visible: true, paused: false, top: 0, bottom: 0,
        sideAvailable: false, fromSide: false, sideError: '',
        ready: false, reward: ''
    };
    function get(name) {
        try { return api[name] && api[name](); } catch (_) { return null; }
    }
    function listen(name, fn) {
        try { if (typeof api[name] === 'function') api[name](fn); } catch (_) {}
    }
    function px(n) { return Number.isFinite(n) && n > 0 ? n : 0; }
    function measure() {
        const info = get('getWindowInfo') || get('getSystemInfoSync') || {};
        const height = px(info.windowHeight) || px(info.screenHeight);
        if (!height) return;
        const offset = px(info.screenTop);
        const safe = info.safeArea || {};
        const menu = (douyin && get('getMenuButtonLayout')) || get('getMenuButtonBoundingClientRect') || {};
        const capsule = px(menu.bottom) || px(menu.top) + px(menu.height);
        const top = Math.max(px(safe.top), px(info.statusBarHeight));
        // Missing menu geometry is common in older clients: reserve a title strip.
        const above = Math.max(top, capsule || top + 40) - offset;
        const below = px(safe.bottom) ? height + offset - safe.bottom : 0;
        state.top = Math.min(0.30, Math.max(0, above / height));
        state.bottom = Math.min(0.25, Math.max(0, below / height));
    }
    function isSidebar(opts) {
        if (!douyin || !opts) return false;
        if (opts.launch_from || opts.location) {
            return opts.launch_from === 'homepage' && opts.location === 'sidebar_card';
        }
        return opts.scene === '021036' || opts.scene === 21036;
    }
    state.fromSide = isSidebar(get('getLaunchOptionsSync'));
    listen('onShow', function (opts) {
        state.visible = true;
        state.fromSide = isSidebar(opts); // Never infer a warm launch from the original cold launch.
        measure();
    });
    listen('onHide', function () {
        state.visible = false;
        state.paused = true; // Still pause even when no frames run between onHide and onShow.
    });
    listen('onWindowResize', measure);
    measure();

    if (douyin && typeof api.checkScene === 'function' && typeof api.navigateToScene === 'function') {
        try {
            api.checkScene({
                scene: 'sidebar',
                success: function (res) { state.sideAvailable = !!res && res.isExist === true; },
                fail: function () { state.sideAvailable = false; }
            });
        } catch (_) { state.sideAvailable = false; }
    }
    function goSidebar() {
        if (!state.sideAvailable) {
            state.sideError = 'unavailable';
            return false;
        }
        state.sideError = '';
        try {
            api.navigateToScene({
                scene: 'sidebar',
                success: function () {},
                fail: function () { state.sideError = 'failed'; }
            });
            return !state.sideError;
        } catch (_) {
            state.sideError = 'failed';
            return false;
        }
    }

    // Blank/malformed/placeholder IDs disable the entire ad path, including all SDK requests.
    const id = options && typeof options.rewardedId === 'string' ? options.rewardedId.trim() : '';
    const validId = (douyin ? /^[a-zA-Z0-9_-]{6,128}$/ : /^adunit-[a-zA-Z0-9_-]{6,128}$/).test(id)
        && !(douyin && /^(?:(?:tt|wx)[a-f0-9]{16,}$|adunit-|test[_-]|your[_-]?ad)/i.test(id))
        && !/(?:placeholder|your_?unit|xxxxxx|^test$|^undefined$|^replace_me$)/i.test(id);
    let ad = null;
    let blocked = false;
    function sdkFailure(error) {
        // An unavailable slot can recover; an invalid/closed ID cannot be fixed by polling.
        const code = Number(error && (error.errCode || error.errorCode || error.code));
        if (douyin && (code === 1001 || code === 1002 || code === 1007 || code === 1008)) {
            blocked = true;
        }
        if (showing) finish('failed');
        else notLoaded();
    }
    let loading = 0, showing = 0, sequence = 0, retryAt = 0, expiresAt = 0;
    function finish(result) {
        if (!showing) return; // Ignore unsolicited and duplicate close/error events.
        showing = 0;
        state.ready = false;
        state.reward = result;
        retryAt = Date.now() + (result === 'failed' ? 30000 : 1000);
    }
    function notLoaded() {
        loading = 0;
        state.ready = false;
        retryAt = Date.now() + 30000;
    }
    function loaded() {
        if (!loading) return;
        loading = 0;
        state.ready = true;
    }
    function preload() {
        if (!ad || blocked || !state.visible || showing || loading || state.ready || state.reward || Date.now() < retryAt) return;
        const token = ++sequence;
        loading = token;
        expiresAt = Date.now() + 30000;
        try {
            const p = ad.load();
            if (p && typeof p.then === 'function') {
                p.then(function () { if (loading === token) loaded(); },
                    function (err) { if (loading === token) sdkFailure(err); });
            }
        } catch (err) { sdkFailure(err); }
    }
    function showReward() {
        if (showing || state.reward) return false;
        if (!ad || !state.ready || !state.visible) {
            state.reward = 'failed';
            return false;
        }
        const token = ++sequence;
        showing = token;
        state.ready = false;
        expiresAt = Date.now() + 119000;
        try {
            const p = ad.show();
            if (p && typeof p.then === 'function') {
                p.then(function () {}, function (err) { if (showing === token) sdkFailure(err); });
            }
            return state.reward !== 'failed';
        } catch (err) {
            sdkFailure(err);
            return false;
        }
    }
    if (validId && typeof api.createRewardedVideoAd === 'function') {
        try {
            ad = api.createRewardedVideoAd({ adUnitId: id });
            ad.onClose(function (event) {
                finish(event && event.isEnded === true ? 'earned' : 'closed');
            });
            ad.onLoad(loaded);
            ad.onError(sdkFailure);
            preload();
        } catch (_) { ad = null; notLoaded(); }
    }
    function poll() {
        if (ad) {
            if (showing && Date.now() >= expiresAt) finish('failed');
            if (loading && Date.now() >= expiresAt) notLoaded();
            preload();
        }
        state.rankStatus = board.poll().status;
        const data = JSON.stringify(state);
        state.paused = false;
        state.sideError = '';
        state.reward = '';
        return data;
    }
    const host = { poll: poll, goSidebar: goSidebar, showReward: showReward };
    const board = require('./dou-rank.js').create(api, options);
    host.rank = function (action) { return action === 'open' && board.open(); };
    host.submitScore = board.submit;
    const root = typeof globalThis !== 'undefined' ? globalThis : {};
    const game = typeof GameGlobal !== 'undefined' ? GameGlobal : root.GameGlobal || root;
    // Godot JavaScriptBridge looks up objects on the adapter's scoped window.
    const targets = [root, game, game.__adapter && game.__adapter.window];
    targets.forEach(function (target) {
        if (target) { try { target.ScarletHost = host; } catch (_) {} }
    });
    return host;
}

module.exports = { install: install };
