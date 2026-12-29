// Writes art/textures/*.png: a seamless picture and bump map for each surface
// that the downloaded packs lack.
// Run: node art/tools/make_textures.js
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');
const N = 512;

const hash = (x, y, seed) => {
  let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(seed, 1274126177);
  h = Math.imul(h ^ (h >>> 13), 1103515245);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
};
const smooth = (t) => t * t * (3 - 2 * t);
const mod = (a, n) => ((a % n) + n) % n;
// Noise that repeats after px by py cells, so the edges meet.
function noise(u, v, px, py, seed) {
  const x = u * px, y = v * py, xi = Math.floor(x), yi = Math.floor(y);
  const fx = smooth(x - xi), fy = smooth(y - yi);
  const at = (i, j) => hash(mod(xi + i, px), mod(yi + j, py), seed);
  return (at(0, 0) * (1 - fx) + at(1, 0) * fx) * (1 - fy) + (at(0, 1) * (1 - fx) + at(1, 1) * fx) * fy;
}
function layers(u, v, px, py, seed, count = 4) {
  let sum = 0, weight = 0.5, total = 0;
  for (let i = 0; i < count; i++) {
    sum += noise(u, v, px << i, py << i, seed + i) * weight;
    total += weight; weight /= 2;
  }
  return sum / total;
}
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const step = (a, b, x) => smooth(clamp((x - a) / (b - a)));
const mix = (a, b, t) => a.map((c, i) => c + (b[i] - c) * t);
const grey = (x) => [x, x, x];

// Each returns [colour, height]. Colours are light, because every object
// multiplies them with its own colour.
const surfaces = {
  brick: (u, v) => {
    const row = Math.floor(v * 16), shift = row % 2 ? 0.5 : 0, col = u * 8 + shift;
    const x = mod(col, 1), y = mod(v * 16, 1), id = hash(mod(Math.floor(col), 8), row, 21);
    const edge = Math.min(Math.min(x, 1 - x) * 2, Math.min(y, 1 - y));
    const face = step(0.05, 0.16, edge), rough = layers(u, v, 16, 16, 22);
    return [mix(grey(0.72 + rough * 0.12), [0.78 + id * 0.24, 0.74 + id * 0.22, 0.72 + id * 0.22], face).map((c) => clamp(c - rough * 0.08 + 0.04)), face * 2.6 + rough * 0.8];
  },
  sheet: (u, v) => {
    const wave = Math.sin(u * 16 * Math.PI * 2), streak = step(0.55, 0.8, layers(u, v, 24, 3, 61));
    return [mix(grey(0.86 + wave * 0.1), [0.62, 0.45, 0.36], streak * 0.5), wave * 5];
  },
  metal: (u, v) => {
    const brush = noise(u, v, 4, 200, 71), scuff = step(0.6, 0.78, layers(u, v, 6, 6, 72, 5));
    return [mix(grey(0.88 + brush * 0.08), [0.6, 0.48, 0.4], scuff * 0.6), brush * 0.25 - scuff * 0.8];
  },
  tile: (u, v) => {
    const x = mod(u * 4, 1), y = mod(v * 4, 1), dark = (Math.floor(u * 4) + Math.floor(v * 4)) % 2;
    const face = step(0.01, 0.03, Math.min(x, 1 - x, y, 1 - y)), dirt = layers(u, v, 5, 5, 81);
    return [mix(grey(0.45), grey((dark ? 0.72 : 0.96) - dirt * 0.14), face), face * 1.2 + dirt * 0.3];
  },
  cloth: (u, v) => {
    const a = Math.sin(u * 64 * Math.PI * 2), b = Math.sin(v * 64 * Math.PI * 2), fold = layers(u, v, 4, 4, 91);
    return [grey(0.78 + fold * 0.2 + a * b * 0.05), a * b * 0.5 + fold * 3];
  },
};

function crc(data) {
  let c = -1;
  for (const byte of data) { c ^= byte; for (let i = 0; i < 8; i++) c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0); }
  return (c ^ -1) >>> 0;
}
function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0); body.copy(out, 4); out.writeUInt32BE(crc(body), body.length + 4);
  return out;
}
function save(name, pixel) {
  const raw = Buffer.alloc(N * (N * 3 + 1));
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    pixel(x, y).forEach((c, i) => { raw[y * (N * 3 + 1) + 1 + x * 3 + i] = Math.round(clamp(c) * 255); });
  }
  const head = Buffer.alloc(13);
  head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 2;
  fs.writeFileSync(path.join(__dirname, '..', 'textures', name + '.png'), Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
}

for (const [name, paint] of Object.entries(surfaces)) {
  const height = new Float32Array(N * N), color = [];
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const [c, h] = paint((x + 0.5) / N, (y + 0.5) / N);
    color.push(c); height[y * N + x] = h;
  }
  save(name, (x, y) => color[y * N + x]);
  const at = (x, y) => height[mod(y, N) * N + mod(x, N)];
  save(name + '_bump', (x, y) => {
    const dx = (at(x - 1, y) - at(x + 1, y)) * 0.9, dy = (at(x, y + 1) - at(x, y - 1)) * 0.9, l = Math.hypot(dx, dy, 1);
    return [dx / l / 2 + 0.5, dy / l / 2 + 0.5, 1 / l / 2 + 0.5];
  });
}
console.log(Object.keys(surfaces).length + ' surfaces');
