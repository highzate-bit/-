'use strict';

// The ledger belongs only to this WeChat game instance. It never uses friend data.
const LEDGER = 'scarlet.wx.plays.v1';
const SCORE = 'scarlet_v1_best';
const LIMIT = 3, HOUR = 3600000;

function create(api) {
    const layer = require('./wx-render.js').create(api);
    let context = null, rankStatus = 'idle', shown = false;
    let times = [], fault = false, readFailed = false, last = 0;
    function read() {
        try {
            const raw = api.getStorageSync(LEDGER);
            const rows = raw === '' || raw == null ? [] : typeof raw === 'string' ? JSON.parse(raw) : raw;
            if (!Array.isArray(rows) || rows.length > LIMIT ||
                rows.some(t => !Number.isSafeInteger(t) || t < 0)) throw Error('invalid play ledger');
            times = rows.slice().sort((a,b) => a-b);
            last = Math.max(last, times[times.length-1] || 0);
            fault = readFailed = false;
        } catch (_) { fault = readFailed = true; }
    }
    read();
    function now() {
        last = Math.max(last, Date.now());
        while (times.length && times[0] <= last-HOUR) times.shift();
        return last;
    }
    function store(rows) {
        try {
            api.setStorageSync(LEDGER, JSON.stringify(rows));
            times = rows;
            fault = false;
            return true;
        } catch (_) { fault = true; return false; }
    }
    function spend() {
        if (fault) read();
        const t = now();
        return !readFailed && times.length < LIMIT && store(times.concat(t));
    }
    // Synchronous rollback if creating a classic campaign save failed.
    function undoStart() {
        return times.length > 0 && store(times.slice(0,-1));
    }
    function canRestore() {
        now();
        return !fault && times.length > 0;
    }
    function restore() {
        now();
        if (fault) return 'failed';
        // Cancel the newest debit; don't delay a natural recovery already due.
        if (!times.length) return 'full';
        return store(times.slice(0,-1)) ? 'earned' : 'failed';
    }

    // Serialize writes. A delayed callback must not replace a later high score.
    let best = 0, sent = 0, writing = false, retryAt = 0, retries = 0, serial = 0, deadline = 0;
    function flush() {
        if (best <= sent || writing || Date.now() < retryAt || typeof api.setUserCloudStorage !== 'function') return;
        const value = best, id = ++serial;
        writing = true;
        deadline = Date.now() + 20000;
        const finish = ok => {
            if (!writing || id !== serial) return;
            writing = false;
            if (!ok) {
                retryAt = Date.now() + Math.min(300000, 10000 * Math.pow(2, Math.min(5,retries++)));
                return;
            }
            sent = value;
            retries = 0;
            if (shown) post('refresh');
            if (best > sent) flush();
        };
        try {
            api.setUserCloudStorage({
                KVDataList: [{ key: SCORE, value: JSON.stringify({ wxgame: {
                    score: value, update_time: Math.floor(Date.now()/1000)
                }}) }],
                success() { finish(true); }, fail() { finish(false); }
            });
        } catch (_) { finish(false); }
    }
    function submit(score) {
        if (!Number.isSafeInteger(score) || score <= 0) return false;
        best = Math.max(best, score);
        flush();
        return true;
    }
    function post(action) {
        try {
            context.postMessage({type:'scarlet.rank', key:SCORE, action});
            return true;
        } catch (_) { return false; }
    }
    function close() {
        if (shown) post('close');
        shown = false;
        layer.hide();
    }
    function rank(action,x,y,w,h) {
        if (action === 'close') { close(); rankStatus = 'idle'; return true; }
        if (!['open','prev','next','refresh','layout'].includes(action)) return false;
        try {
            if (!shown && (action === 'open' || action === 'refresh')) {
                context = api.getOpenDataContext();
                context.canvas.width = 608;
                context.canvas.height = 676;
                action = 'open';
            }
            if (action === 'open' || action === 'refresh') { retryAt = 0; flush(); }
            if (!context || !layer.show(context.canvas,x,y,w,h)) throw Error('no shared canvas');
            shown = true;
            if (action !== 'layout' && !post(action)) throw Error('open data unavailable');
            rankStatus = 'ok';
            return true;
        } catch (_) {
            close();
            rankStatus = 'error';
            return false;
        }
    }
    function snapshot(state) {
        const t = now();
        if (shown && layer.failed()) { close(); rankStatus = 'error'; }
        if (writing && Date.now() >= deadline) { writing = false; ++serial; }
        if (state.visible && best > sent && !writing && Date.now() >= retryAt) flush();
        state.wechat = true;
        state.energy = readFailed ? 0 : LIMIT - times.length;
        state.nextEnergy = times.length ? Math.ceil((times[0]+HOUR-t)/1000) : 0;
        state.storageError = fault;
        state.rankStatus = rankStatus;
        state.syncPending = best > sent;
    }
    return {spend, undoStart, restore, canRestore, submit, rank, snapshot};
}

module.exports = {create};

