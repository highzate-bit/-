"use strict";

// WeChat only. The open-data domain owns every friend row. The main game
// receives a sharedCanvas texture source, never a friend list or pixel buffer.
const VERTEX = `#version 300 es
out vec2 uv;
void main() {
  vec2 pos = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
  uv = vec2(pos.x, 1.0 - pos.y);
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;
const FRAGMENT = `#version 300 es
precision highp float;
uniform sampler2D page;
in vec2 uv;
out vec4 color;
void main() {
  vec4 ink = texture(page, uv);
  color = vec4(mix(vec3(18., 39., 37.) / 255., ink.rgb, ink.a), 1.);
}`;

function dispose(g, layer) {
  if (layer.vao) g.deleteVertexArray(layer.vao);
  if (layer.texture) g.deleteTexture(layer.texture);
  if (layer.program) g.deleteProgram(layer.program);
}

function createLayer(g) {
  const layer = {};
  try {
    layer.program = g.createProgram();
    for (const [kind, source] of [[g.VERTEX_SHADER, VERTEX], [g.FRAGMENT_SHADER, FRAGMENT]]) {
      const shader = g.createShader(kind);
      try {
        g.shaderSource(shader, source);
        g.compileShader(shader);
        if (!g.getShaderParameter(shader, g.COMPILE_STATUS)) throw new Error("Rank shader");
        g.attachShader(layer.program, shader);
      } finally {
        if (shader) g.deleteShader(shader);
      }
    }
    g.linkProgram(layer.program);
    if (!g.getProgramParameter(layer.program, g.LINK_STATUS)) throw new Error("Rank program");
    layer.texture = g.createTexture();
    layer.vao = g.createVertexArray();
    if (!layer.texture || !layer.vao) throw new Error("Rank resources");
    layer.flags = [g.SCISSOR_TEST, g.DEPTH_TEST, g.STENCIL_TEST, g.BLEND,
      g.CULL_FACE, g.RASTERIZER_DISCARD, g.SAMPLE_ALPHA_TO_COVERAGE, g.SAMPLE_COVERAGE];
    layer.unpack = [g.UNPACK_FLIP_Y_WEBGL, g.UNPACK_PREMULTIPLY_ALPHA_WEBGL,
      g.UNPACK_ROW_LENGTH, g.UNPACK_SKIP_ROWS, g.UNPACK_SKIP_PIXELS];
    return layer;
  } catch (err) {
    dispose(g, layer);
    throw err;
  }
}

function upload(g, layer) {
  const buffer = g.getParameter(g.PIXEL_UNPACK_BUFFER_BINDING);
  const packing = layer.unpack.map(key => g.getParameter(key));
  try {
    if (buffer) g.bindBuffer(g.PIXEL_UNPACK_BUFFER, null);
    layer.unpack.forEach((key, i) => { if (packing[i]) g.pixelStorei(key, 0); });
    if (!layer.initialized) {
      g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR);
      g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MAG_FILTER, g.LINEAR);
      g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE);
      g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE);
      layer.initialized = true;
    }
    g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, layer.canvas);
  } finally {
    layer.unpack.forEach((key, i) => { if (packing[i]) g.pixelStorei(key, packing[i]); });
    if (buffer) g.bindBuffer(g.PIXEL_UNPACK_BUFFER, buffer);
  }
}

// Keep Godot's GL state cache valid, including if a platform rejects the upload.
function composite(g, layer) {
  const W = g.drawingBufferWidth, H = g.drawingBufferHeight;
  if (!W || !H) return;
  const viewport = g.getParameter(g.VIEWPORT);
  const colorMask = g.getParameter(g.COLOR_WRITEMASK);
  const framebuffer = g.getParameter(g.DRAW_FRAMEBUFFER_BINDING);
  const program = g.getParameter(g.CURRENT_PROGRAM);
  const vao = g.getParameter(g.VERTEX_ARRAY_BINDING);
  const enabled = layer.flags.filter(cap => g.isEnabled(cap));
  const active = g.getParameter(g.ACTIVE_TEXTURE);
  g.activeTexture(g.TEXTURE0);
  try {
    const sampler = g.getParameter(g.SAMPLER_BINDING);
    const texture = g.getParameter(g.TEXTURE_BINDING_2D);
    try {
      if (sampler) g.bindSampler(0, null);
      g.bindTexture(g.TEXTURE_2D, layer.texture);
      // The static board can update asynchronously after an initial loading frame.
      const now = Date.now();
      if (now >= layer.next || now < layer.changed) {
        upload(g, layer);
        layer.next = now + (now - layer.changed < 1800 ? 110 : 400);
      }
      for (const cap of enabled) g.disable(cap);
      if (framebuffer) g.bindFramebuffer(g.DRAW_FRAMEBUFFER, null);
      g.colorMask(true, true, true, true);
      const [x, y, w, h] = layer.rect;
      g.viewport(Math.round(x * W), Math.round((1 - y - h) * H),
        Math.round(w * W), Math.round(h * H));
      g.useProgram(layer.program); // A linked sampler2D defaults to unit zero.
      g.bindVertexArray(layer.vao);
      g.drawArrays(g.TRIANGLES, 0, 3);
    } finally {
      g.bindVertexArray(vao);
      g.useProgram(program);
      g.viewport(...viewport);
      g.colorMask(...colorMask);
      if (framebuffer) g.bindFramebuffer(g.DRAW_FRAMEBUFFER, framebuffer);
      for (const cap of enabled) g.enable(cap);
      g.bindTexture(g.TEXTURE_2D, texture);
      if (sampler) g.bindSampler(0, sampler);
    }
  } finally {
    g.activeTexture(active);
  }
}

function create(api) {
  let slot, layer, error = false;
  function hide() {
    if (slot && slot.frame === frame) slot.frame = null;
    if (slot && layer) {
      try { dispose(slot.gl, layer); } catch (_) { /* disposed context */ }
    }
    layer = slot = null;
  }
  function frame() {
    try {
      composite(slot.gl, layer);
    } catch (_) {
      error = true;
      hide();
    }
  }
  function show(canvas, x, y, w, h) {
    error = false;
    try {
      const scope = typeof GameGlobal !== "undefined" ? GameGlobal : globalThis;
      const current = scope.__adapter && scope.__adapter.scarletRank;
      if (!current || !current.gl || !canvas || ![x,y,w,h].every(Number.isFinite) ||
          w <= 0 || h <= 0) throw new Error("Rank view unavailable");
      if (current !== slot) {
        hide();
        slot = current;
        layer = createLayer(slot.gl);
      }
      layer.canvas = canvas;
      layer.rect = [x, y, w, h];
      layer.changed = Date.now();
      layer.next = 0;
      slot.frame = frame;
      return true;
    } catch (_) {
      error = true;
      hide();
      return false;
    }
  }
  return {show, hide, failed: () => error};
}

module.exports = {create};
