"""Install a WeChat-only post-frame callback on an exported Scarlet project copy."""
from pathlib import Path
import sys


def patch(directory):
    root = Path(directory)
    if 'requirePlatform("wechat"' not in (root / 'game.js').read_text(encoding='utf-8'):
        raise ValueError('Expected Scarlet WeChat project')
    engine = (root / 'js/libs/godot.js').read_text(encoding='utf-8')
    for marker in ['Module["postMainLoop"]', 'me.config.getModuleConfig(', 'for(var post of MainLoop.postMainLoop)']:
        if marker not in engine:
            raise ValueError('Unsupported Godot template: missing ' + marker)
    loader = root / 'js/loader.js'
    content = loader.read_bytes()
    target = b'      engine.config.update(engineConfig);'
    hook = b'''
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
      }'''
    if b'\r\n' in content:
        hook = hook.replace(b'\n', b'\r\n')
    if target + hook in content:
        return
    if content.count(target) != 1 or b'scarletRank' in content:
        raise ValueError('Expected a unique loader initialization point')
    loader.write_bytes(content.replace(target, target + hook))


if __name__ == '__main__':
    patch(sys.argv[1])

