'use strict';

// Only the native Douyin panel can see friend identities. The host polls a
// status snapshot; neither the login credential nor a friend list is retained.
function create(api, options) {
    let available = !!api && typeof api.login === 'function'
        && typeof api.getImRankList === 'function' && typeof api.setImRankData === 'function';
    let status = available ? 'idle' : 'unavailable';
    let best = 0, uploaded = 0, requested = false;
    let pending = null, deadline = 0;

    // Some clients can drop callbacks when backgrounded. Retire the specific
    // request on timeout, so delayed or duplicate callbacks cannot settle a retry.
    function call(name, args, done) {
        function settle(error, data) {
            if (pending !== settle) return;
            pending = null;
            done(error, data);
        }
        pending = settle;
        deadline = Date.now() + (args.force ? 120000 : 20000);
        args.success = function (data) { settle(null, data); };
        args.fail = function (error) { settle(error || {}); };
        try { api[name](args); } catch (error) { settle(error || {}); }
    }

    function failure(error) {
        const code = Number(error.errNo || error.errorCode || error.errCode);
        if (code === 10301 || /not supported|暂不支持/.test(error.errMsg || '')) {
            available = false;
            return 'unavailable';
        }
        if (code === 21101 || code === 10601 || code === 113001 || /not login|host login fail/.test(error.errMsg || '')) {
            return 'login';
        }
        return 'error';
    }

    function display() {
        const atOpen = best;
        call('getImRankList', {
            dataType: 0, relationType: 'friend', rankType: 'all',
            rankTitle: (options && options.rankTitle) || '绯月蝶舞 · 好友榜', suffix: '分'
        }, function (error) {
            requested = false;
            status = error && Number(error.errNo) !== 21105 ? failure(error) : 'ok';
            if (best > atOpen) start();
        });
    }

    function sync() {
        if (best <= uploaded) {
            if (requested) display();
            else status = 'ok';
            return;
        }
        const score = best;
        call('setImRankData', { dataType: 0, value: String(score) }, function (error) {
            if (error) {
                status = failure(error);
                // The native panel can still show existing results if only the write failed.
                if (requested && status === 'error') {
                    status = 'busy';
                    display();
                } else requested = false;
                return;
            }
            uploaded = score;
            sync(); // Coalesce higher scores arriving during an earlier write.
        });
    }

    function start() {
        if (!available || pending) return;
        status = 'busy';
        const interactive = requested;
        call('login', { force: interactive }, function (error, user) {
            if (!error && user && user.isLogin !== false && (user.code || user.isLogin === true)) {
                sync();
                return;
            }
            status = error ? failure(error) : 'login';
            // A user tap during silent login can explicitly request the login panel.
            if (available && requested && !interactive && status === 'login') start();
            else requested = false;
        });
    }

    function open() {
        if (!available || requested) return false;
        requested = true;
        start();
        return true;
    }

    function submit(score) {
        // Douyin numeric scores must be decimal strings strictly below INT32_MAX.
        if (!available || !Number.isInteger(score) || score <= 0 || score >= 2147483647) return false;
        best = Math.max(best, score);
        if (best > uploaded) start();
        return true;
    }

    function poll() {
        if (pending && Date.now() >= deadline) pending({ errMsg: 'timeout' });
        return { available: available, status: status };
    }

    return { open: open, submit: submit, poll: poll };
}

module.exports = { create: create };
