import "./adapter";
import "./fetch";
import Loader from "./js/loader";
import { PlatformRuntime } from "./js/platform_runtime";

const _api = PlatformRuntime.requirePlatform("wechat", "WeChat entrypoint");

const scarlet = require("./scarlet-host.js").install(_api, "wechat", require("./scarlet-settings.js"));
PlatformRuntime.global.__adapter.window.ScarletHost = scarlet;

function checkUpdate() {
  try {
    if (typeof _api.getUpdateManager !== "function") return;
    const updater = _api.getUpdateManager();
    if (!updater) return;
    if (typeof updater.onCheckForUpdate === "function") updater.onCheckForUpdate(() => {});
    if (typeof updater.onUpdateReady === "function") updater.onUpdateReady(() => {
      if (typeof _api.showModal !== "function") return;
      _api.showModal({
        title: "更新提示",
        content: "新版本已准备好，是否重启应用？",
        success(res) {
          if (res.confirm && typeof updater.applyUpdate === "function") updater.applyUpdate();
        },
      });
    });
    if (typeof updater.onUpdateFailed === "function") updater.onUpdateFailed(() => {});
  } catch {}
}

checkUpdate();

let loader;
function bootError(err) {
  const stage = (loader && loader.bootStage) || "D1 初始化画面";
  console.error("[Game] WeChat startup failed:", stage, err);
  if (typeof _api.showModal === "function") {
    let info = {};
    try { info = _api.getSystemInfoSync() || {}; } catch (_) {}
    const version = "微信 " + (info.version || "?") + " · 基础库 " + (info.SDKVersion || "?");
    const hint = stage.startsWith("G1")
      ? "请更新微信后重试。若已是最新版，请截图反馈。"
      : "请截图反馈这个编号。";
    _api.showModal({title:"绯月蝶舞 · 启动失败", showCancel:false,
      content: stage + "\n" + version + "\n" + hint});
  }
}
try {
  loader = new Loader();
  loader.load().catch(bootError);
} catch (err) {
  bootError(err);
}
