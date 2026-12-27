/**
 * Godot engine loader for mini games.
 *
 * Handles: loading screen → engine subpackage → boot Godot → FS restore → auto-sync.
 */

import "./libs/godot";
import { BRIDGE_GLOBAL_NAME, GodotSDK } from "./libs/sdk";
import { PlatformRuntime } from "./platform_runtime";

const _api = PlatformRuntime.requireCapabilities(
  ["canvas", "fileSystem", "lifecycle", "subpackage", "windowInfo"],
  "engine loader",
);
const _global = PlatformRuntime.global;
const _DEBUG = !!_global.__godotDebug;
function _debugLog(...args) {
  if (_DEBUG) console.log(...args);
}

const fallbackCrypto = {
  // Compatibility fallback only. Preserve a native crypto implementation
  // whenever the host provides one.
  getRandomValues(view) {
    for (let i = 0; i < view.length; i++) view[i] = Math.floor(Math.random() * 256);
    return view;
  },
};

class FakeBlob {
  constructor(data, opts) {
    this.data = data || [];
    this.type = opts?.type || "";
    this.size = this.data.reduce((t, i) => t + (i.length || 0), 0);
  }
}

const godotSdk = new GodotSDK();
const _persistentWritebackEnabled = godotSdk.platform !== "tiktok";

function _safeSet(obj, key, value) {
  if (!obj) return false;
  try {
    const desc = Object.getOwnPropertyDescriptor(obj, key);
    if (desc && !desc.writable && !desc.configurable) return obj[key] === value;
    Object.defineProperty(obj, key, { value, configurable: true, writable: true });
  } catch (_) { /* read-only in this runtime — skip */ }
  return obj[key] === value;
}

if (!_global.crypto || typeof _global.crypto.getRandomValues !== "function") {
  _safeSet(_global, "crypto", fallbackCrypto);
}
if (!globalThis.crypto || typeof globalThis.crypto.getRandomValues !== "function") {
  _safeSet(globalThis, "crypto", fallbackCrypto);
}
_safeSet(_global, "Blob", FakeBlob);
const _bridgeTargets = [_global, globalThis];
if (_global.__adapter && _global.__adapter.window) {
  _bridgeTargets.push(_global.__adapter.window);
}
for (const target of [...new Set(_bridgeTargets)]) {
  if (!_safeSet(target, BRIDGE_GLOBAL_NAME, godotSdk)) {
    throw new Error(`[Loader] Cannot register versioned bridge ${BRIDGE_GLOBAL_NAME}`);
  }
  // Backward-compatible alias for projects that access the JavaScript object
  // directly. GDScript uses the versioned name and performs an ABI handshake.
  _safeSet(target, "godotSdk", godotSdk);
}

// Use __adapter.canvas which has properly wrapped addEventListener/getContext,
// even when GameGlobal.canvas is a non-configurable native getter that we can't replace.
const _canvas = (_global.__adapter && _global.__adapter.canvas) || _global.canvas || _api.createCanvas();
const _window = (_global.__adapter && _global.__adapter.window) || _global.window || globalThis;
_debugLog("[Loader] canvas source:", _global.__adapter?.canvas ? "__adapter.canvas" : "GameGlobal.canvas");
_debugLog("[Loader] canvas.addEventListener:", typeof _canvas.addEventListener);

class Loader {
  constructor() {
    this.bootStage = "D1 启动";
    this._loadingVisible = false;
    this.state = "idle";
    this.engine = null;
    this._loadPromise = null;
    this._syncTimer = null;
    this._syncPromise = null;
    this._hideSyncPending = false;
    this._hideSyncHandler = null;
  }

  // A splash must not reserve the game's WebGL2 canvas or require a second
  // high-DPI 2D surface. The platform hint is optional, never a boot condition.
  _showLoading() {
    if (typeof _api.showLoading !== "function" || typeof _api.hideLoading !== "function") return;
    try {
      _api.showLoading({ title: "正在展开画卷" });
      this._loadingVisible = true;
    } catch (_) {}
  }

  _hideLoading() {
    if (!this._loadingVisible) return;
    this._loadingVisible = false;
    try { _api.hideLoading({}); } catch (_) {}
  }

  async loadSubpackages() {
    _debugLog("[Loader] await loadSubpackage('engine')...");
    await new Promise((resolve, reject) => {
      _api.loadSubpackage({ name: "engine", success: resolve, fail: reject });
    });
    _debugLog("[Loader] await loadSubpackage('engine') done");
  }

  load() {
    if (this.state === "disposed") {
      return Promise.reject(new Error("[Loader] Cannot load after dispose()"));
    }
    if (!this._loadPromise) {
      this.state = "loading";
      this._loadPromise = this._loadOnce();
    }
    return this._loadPromise;
  }

  async _loadOnce() {
    try {
      _debugLog("[Loader] ▶ 开始加载流程");

      this._showLoading();
      this.bootStage = "D2 引擎分包";
      await this.loadSubpackages();
      this._assertNotDisposed();

      // The adapter caches the successful context for Godot. Do not fall
      // back to WebGL1: this engine was built for WebGL2.
      this.bootStage = "G1-E 创建图形环境";
      const gl = _canvas.getContext("webgl2");
      if (!gl) {
        this.bootStage = "G1-N WebGL2 不可用";
        throw new Error("WebGL2 unavailable");
      }

      this.bootStage = "D3 引擎和资源";
      const _Engine = _global.Engine || globalThis.Engine || null;
      _debugLog("[Loader]     Engine 类:", _Engine ? "已找到" : "未找到!");
      if (!_Engine) throw new Error("Engine not found – godot.js may not have loaded correctly");
      const engine = new _Engine();
      _global.engine = engine;
      this.engine = engine;
      godotSdk.set_engine(engine);

      const executable = "engine/godot";
      const mainPack = "engine/godot.zip";
      const persistentPaths = ["/userfs"];
      const engineConfig = {
        canvas: _canvas,
        executable,
        mainPack,
        args: [],
        // This template is built without IDBFS. Passing the Web default
        // ['/userfs'] into Engine.init() attempts to mount a missing backend.
        persistentPaths: [],
      };
      if (!engine.config || typeof engine.config.update !== "function"
          || typeof engine.init !== "function"
          || typeof engine.preloadFile !== "function"
          || typeof engine.start !== "function") {
        throw new Error("Engine does not expose the staged init/preload/start API required for persistent restore");
      }
      engine.config.update(engineConfig);
      // Draw the shared leaderboard after Godot, on the original WebGL2 canvas.
      // Leave platform animation scheduling, contexts and splash startup alone.
      const makeModule = engine.config.getModuleConfig;
      if (typeof makeModule === "function" && _global.__adapter) {
        const rank = _global.__adapter.scarletRank = { gl, frame: null };
        engine.config.getModuleConfig = function (...args) {
          const moduleOptions = makeModule.apply(this, args);
          const post = moduleOptions.postMainLoop;
          moduleOptions.postMainLoop = function () {
            if (post) post();
            if (rank.frame) rank.frame();
          };
          return moduleOptions;
        };
      }
      const configuredArgs = Array.isArray(engine.config.args) ? engine.config.args.slice() : [];
      engine.config.args = ["--main-pack", mainPack, ...configuredArgs];

      _debugLog("[Loader] 3/6 并行初始化引擎、预加载主包与读取持久目录...");
      const [, , preloadedPersistent] = await Promise.all([
        engine.init(executable),
        engine.preloadFile(mainPack, mainPack),
        godotSdk.preloadPersistentPaths(persistentPaths),
      ]);
      this._assertNotDisposed();

      _debugLog("[Loader] 4/6 写入 /userfs 持久文件系统条目...");
      this.bootStage = "D4 读取存档";
      const restored = await godotSdk.applyPreloadedPersistentPaths(preloadedPersistent);
      _debugLog(`[Loader]     已恢复 ${restored.entries || 0} 个持久文件系统条目`);
      this._assertNotDisposed();

      _debugLog("[Loader] 5/6 启动 Godot...");
      _debugLog("[Loader]     canvas:", _canvas ? `${_canvas.width}x${_canvas.height}` : "null");
      if (_DEBUG) {
        const ctx = _canvas.getContext("webgl2");
        _debugLog("[Loader]     WebGL2 context:", ctx ? "OK" : "FAILED (null)");
        if (ctx) {
          _debugLog("[Loader]     GL_RENDERER:", ctx.getParameter?.(ctx.RENDERER));
          _debugLog("[Loader]     GL_VERSION:", ctx.getParameter?.(ctx.VERSION));
        }
      }

      this.bootStage = "D5 启动游戏";
      await engine.start();
      this._assertNotDisposed();
      this._hideLoading();

      _debugLog("[Loader] 6/6 engine.start() 完成，设置文件同步...");
      if (_persistentWritebackEnabled) {
        this._syncTimer = _window.setInterval(() => {
          this._flushPersistentFiles("interval");
        }, 5000);
        this._hideSyncHandler = () => { this._flushPersistentFiles("hide"); };
        _api.onHide(this._hideSyncHandler);
      } else {
        _debugLog("[Loader]     TikTok Native persistent writeback disabled; read-only restore remains enabled");
      }
      this.state = "running";
      _debugLog("[Loader] ✓ 加载完成，游戏已启动");
      return engine;
    } catch (err) {
      if (this.state !== "disposed") this.state = "failed";
      this._hideLoading();
      console.error("[Loader] ✗ 加载失败:", err);
      if (err && err.stack) console.error("[Loader] Stack:", err.stack);
      throw err;
    }
  }

  _assertNotDisposed() {
    if (this.state === "disposed") throw new Error("[Loader] Load was disposed");
  }

  _flushPersistentFiles(reason) {
    if (this._syncPromise) {
      // A hide event may arrive after the current snapshot was captured. Keep
      // one pending follow-up so the returned promise includes the latest save.
      if (reason === "hide") this._hideSyncPending = true;
      return this._syncPromise;
    }
    const flush = async () => {
      let result = false;
      let currentReason = reason;
      do {
        this._hideSyncPending = false;
        try { result = await godotSdk.syncfs(); }
        catch (error) { console.error(`[sync:${currentReason}]`, error); result = false; }
        currentReason = "hide";
      } while (this._hideSyncPending && this.state !== "disposed");
      return result;
    };
    const operation = flush();
    this._syncPromise = operation.then((result) => {
      this._syncPromise = null;
      return result;
    }, (error) => {
      this._syncPromise = null;
      throw error;
    });
    return this._syncPromise;
  }

  dispose() {
    if (this.state === "disposed") return;
    if (this._syncTimer !== null) {
      _window.clearInterval(this._syncTimer);
      this._syncTimer = null;
    }
    if (this._hideSyncHandler !== null && typeof _api.offHide === "function") {
      try { _api.offHide(this._hideSyncHandler); } catch (_) {}
    }
    this._hideSyncHandler = null;
    if (this.engine && typeof this.engine.requestQuit === "function") {
      try { this.engine.requestQuit(); } catch (_) {}
    }
    if (_global.engine === this.engine) _safeSet(_global, "engine", null);
    this._hideLoading();
    this.state = "disposed";
  }
}

export default Loader;
