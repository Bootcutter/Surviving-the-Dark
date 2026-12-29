// Writes maps/small_town.tscn. Run: node maps/tools/small_town_layout.js
// While the layout is being tried out, change it here and run this again. Once
// the owner accepts it, edit the scene itself and delete this file.
// Metres; x runs east, z runs south, and the base is in the middle.
const fs = require('fs');
const path = require('path');

let seed = 20;
const random = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
const between = (a, b) => a + random() * (b - a);
const round = (n) => Math.round(n * 100) / 100;
const vector = (a) => `Vector3(${a.map(round).join(', ')})`;

const nodes = [];
const counts = {};
const groups = ['Ground', 'Streets', 'Base', 'Places', 'Houses', 'Landmarks', 'Railway', 'Cover', 'Edges', 'Signs', 'Marks'];
function box(group, name, at, size, color, solid = true) {
  counts[name] = (counts[name] || 0) + 1;
  nodes.push(`[node name="${name}${counts[name]}" type="StaticBody3D" parent="${group}"]\nposition = ${vector(at)}\nscript = ExtResource("box")\nsize = ${vector(size)}\ncolor = Color(${color.join(', ')}, 1)\n${solid ? '' : 'solid = false\n'}`);
}
function mark(name, at) {
  nodes.push(`[node name="${name}" type="Marker3D" parent="Marks"]\nposition = ${vector(at)}\n`);
}
function sign(text, at, size = 1) {
  counts.Sign = (counts.Sign || 0) + 1;
  nodes.push(`[node name="Sign${counts.Sign}" type="Label3D" parent="Signs"]\nposition = ${vector(at)}\npixel_size = ${0.012 * size}\nbillboard = 2\nmodulate = Color(1, 0.95, 0.8, 1)\noutline_size = 14\nfont_size = 64\ntext = "${text}"\n`);
}

// A hollow building. Openings: [side n/s/e/w, offset along the wall, width].
function shell(group, name, x, z, w, d, h, color, openings, roof = true) {
  const thick = 0.3, top = 2.6;
  const wall = (side) => {
    const alongX = side === 'n' || side === 's';
    const length = alongX ? w : d;
    const fixed = side === 'n' ? z - d / 2 : side === 's' ? z + d / 2 : side === 'w' ? x - w / 2 : x + w / 2;
    const piece = (from, to, low, high) => {
      if (to - from < 0.05 || high - low < 0.05) return;
      const mid = (from + to) / 2, y = (low + high) / 2;
      box(group, name + 'Wall', alongX ? [x + mid, y, fixed] : [fixed, y, z + mid],
        alongX ? [to - from, high - low, thick] : [thick, high - low, to - from], color);
    };
    let from = -length / 2;
    for (const [, at, width] of openings.filter((o) => o[0] === side).sort((a, b) => a[1] - b[1])) {
      piece(from, at - width / 2, 0, h);
      piece(at - width / 2, at + width / 2, Math.min(top, h), h);
      from = at + width / 2;
    }
    piece(from, length / 2, 0, h);
  };
  ['n', 's', 'e', 'w'].forEach(wall);
  if (roof) box(group, name + 'Roof', [x, h + 0.15, z], [w + 0.6, 0.3, d + 0.6], color.map((c) => round(c * 0.8)));
}

// Ground and streets
box('Ground', 'Snow', [0, -0.5, 0], [380, 1, 340], [0.8, 0.83, 0.87]);
const HALF = 4.5;
const streets = [
  [[-30, -26], [30, -26], [30, 26], [-30, 26], [-30, -26]], // Around the base
  [[30, 0], [165, 0]], // East: long and straight, with open sight lines
  [[-30, -10], [-90, -10], [-90, -30], [-165, -30]], // West: bends hide what is ahead
  [[-30, -26], [-30, -50], [-60, -50], [-60, -150]], // North-west
  [[30, -26], [30, -60], [75, -60], [75, -150]], // North-east
  [[-60, -100], [75, -100]], // Behind the railway
  [[-30, 26], [-30, 60], [-75, 60], [-75, 145]], // South-west
  [[30, 26], [30, 55], [90, 55], [90, 145]], // South-east
  [[-75, 110], [90, 110]], // Far south
  [[-125, -30], [-125, 60], [-75, 60]], // West loop
  [[75, -60], [125, -60], [125, 55], [90, 55]], // East loop
];
const taken = []; // [left, top, right, bottom], kept free of houses
for (const line of streets) {
  for (let i = 1; i < line.length; i++) {
    const [ax, az] = line[i - 1], [bx, bz] = line[i];
    const area = [Math.min(ax, bx) - HALF, Math.min(az, bz) - HALF, Math.max(ax, bx) + HALF, Math.max(az, bz) + HALF];
    taken.push(area);
    box('Streets', 'Street', [(ax + bx) / 2, 0.01 + i * 0.001, (az + bz) / 2],
      [area[2] - area[0], 0.02, area[3] - area[1]], [0.42, 0.44, 0.48], false);
  }
}
const keep = (x, z, w, d, margin) => taken.push([x - w / 2 - margin, z - d / 2 - margin, x + w / 2 + margin, z + d / 2 + margin]);

// The base: an old bus garage with 6 ways in. Its inside is WP-21.
shell('Base', 'Base', 0, 0, 30, 24, 6, [0.45, 0.5, 0.56],
  [['n', -8, 2], ['n', 8, 2], ['s', 0, 5], ['s', -11, 1.6], ['e', 3, 2], ['w', -3, 2]]);
keep(0, 0, 50, 44, 0);
sign('BASE', [0, 8, 0], 2);
[[-8, -12.8], [8, -12.8], [0, 12.8], [-11, 12.8], [15.8, 3], [-15.8, -3]].forEach(([x, z], i) => mark(`Gate${i}`, [x, 0.1, z]));
for (let i = 0; i < 10; i++) mark(`Spawn${i}`, [-6 + (i % 5) * 3, 0.05, i < 5 ? 1 : 4]);

// Places. Their insides are WP-22 and WP-23.
const place = (name, x, z, w, d, h, color, openings, door) => {
  shell('Places', name, x, z, w, d, h, color, openings);
  keep(x, z, w, d, 5);
  mark(`Place${name}`, [door[0], 0.1, door[1]]);
};
place('Petrol', 150, 24, 14, 10, 4, [0.72, 0.36, 0.28], [['n', 0, 2.4], ['s', 4, 1.4]], [150, 17.8]);
box('Places', 'Canopy', [150, 5.2, 11], [18, 0.5, 9], [0.8, 0.42, 0.32]);
for (const x of [143, 157]) box('Places', 'CanopyLeg', [x, 2.5, 11], [0.5, 5, 0.5], [0.6, 0.6, 0.6]);
for (const x of [147, 153]) box('Places', 'Pump', [x, 0.8, 11], [0.7, 1.6, 1.1], [0.85, 0.75, 0.3]);
keep(150, 11, 20, 12, 3);
place('School', -88, -128, 40, 30, 8, [0.68, 0.5, 0.42], [['e', 0, 3], ['w', 8, 1.6], ['s', -12, 1.6]], [-66.8, -128]);
place('Market', -140, -52, 36, 26, 6, [0.42, 0.58, 0.44], [['s', 0, 5], ['n', 12, 1.6], ['w', 0, 3]], [-140, -37.8]);
place('Pharmacy', -94, 96, 14, 12, 4, [0.4, 0.62, 0.66], [['e', 0, 1.6]], [-85.8, 96]);
place('Police', 98, -125, 24, 20, 7, [0.34, 0.42, 0.62], [['w', 0, 2.4], ['n', 6, 1.4]], [84.8, -125]);
place('Workshop', 112, 98, 28, 22, 6, [0.62, 0.52, 0.32], [['w', 0, 4], ['e', -6, 1.6]], [96.8, 98]);
sign('PETROL', [150, 7.5, 11], 1.5); sign('SCHOOL', [-68, 10, -128], 1.5); sign('MARKET', [-140, 8, -39], 1.5);
sign('PHARMACY', [-87, 6, 96], 1.5); sign('POLICE', [86, 9, -125], 1.5); sign('WORKSHOP', [98, 8, 98], 1.5);

// A disused railway bank cuts off the north. Four ways through.
const gaps = [[-150, 4], [-60, 14], [8, 3], [75, 14]];
let from = -184;
for (const [at, width] of gaps) {
  const to = at - width / 2;
  box('Railway', 'Bank', [(from + to) / 2, 1.9, -78], [to - from, 3.8, 8], [0.55, 0.53, 0.52]);
  box('Railway', 'Bridge', [at, 4.05, -78], [width + 2, 0.5, 6], [0.4, 0.32, 0.28]);
  from = at + width / 2;
}
box('Railway', 'Bank', [(from + 184) / 2, 1.9, -78], [184 - from, 3.8, 8], [0.55, 0.53, 0.52]);
taken.push([-184, -85, 184, -71]);
for (const [at, width] of gaps) taken.push([at - width / 2 - 1.5, -95, at + width / 2 + 1.5, -62]);

// Landmarks, one in each direction, tall enough to steer by.
for (const [x, z] of [[-3, -131], [3, -131], [-3, -125], [3, -125]]) box('Landmarks', 'TowerLeg', [x, 9, z], [0.6, 18, 0.6], [0.5, 0.42, 0.38]);
box('Landmarks', 'WaterTank', [0, 21.5, -128], [9, 7, 9], [0.62, 0.34, 0.28]);
keep(0, -128, 10, 10, 3);
for (let i = 0; i < 6; i++) box('Landmarks', 'Mast', [160, 4 + i * 8, -40], [1.4 - i * 0.15, 8, 1.4 - i * 0.15], i % 2 ? [0.9, 0.9, 0.9] : [0.85, 0.25, 0.2]);
keep(160, -40, 6, 6, 3);
for (const z of [27, 38]) box('Landmarks', 'Silo', [-160, 14, z], [10, 28, 10], [0.8, 0.72, 0.45]);
keep(-160, 32, 12, 24, 4);
box('Landmarks', 'Chimney', [8, 18, 137], [4, 36, 4], [0.52, 0.3, 0.26]);
box('Landmarks', 'Brickworks', [22, 4, 137], [22, 8, 16], [0.56, 0.36, 0.3]);
keep(17, 137, 34, 18, 4);
sign('RADIO MAST', [160, 6, -40]); 

// Houses fill the lots between streets. Each side of town has its own colour.
const free = (area) => taken.every((t) => area[2] < t[0] || area[0] > t[2] || area[3] < t[1] || area[1] > t[3]);
const tint = (x, z) => {
  const base = z < -78 ? [0.5, 0.56, 0.68] : z > 45 ? [0.5, 0.6, 0.52] : x < 0 ? [0.7, 0.62, 0.46] : [0.68, 0.5, 0.44];
  const shade = [0.92, 1, 1.08][Math.floor(random() * 3)];
  return base.map((c) => round(c * shade));
};
let sheds = 0;
for (let gx = -168; gx <= 170; gx += 19) {
  for (let gz = -146; gz <= 150; gz += 17) {
    const w = between(9, 13), d = between(8, 11), x = gx + between(-2, 2), z = gz + between(-2, 2);
    if (free([x - w / 2 - 1.5, z - d / 2 - 1.5, x + w / 2 + 1.5, z + d / 2 + 1.5])) {
      const h = between(4.5, 8);
      box('Houses', 'House', [x, h / 2, z], [w, h, d], tint(x, z));
      box('Houses', 'Roof', [x, h + 0.2, z], [w + 0.8, 0.4, d + 0.8], [0.86, 0.88, 0.92]);
      // Yard fences close some gaps between houses, so routes are not all alike.
      if (random() < 0.35 && free([x + w / 2, z - 1, x + w / 2 + 6, z + 1])) {
        box('Cover', 'Fence', [x + w / 2 + 2, 0.95, z], [4, 1.9, 0.12], [0.45, 0.38, 0.32]);
      }
    } else if (sheds < 14 && free([x - 2.5, z - 2.5, x + 2.5, z + 2.5])) {
      // Left-over corners get a shed to hide in.
      shell('Cover', 'Shed', x, z, 3.4, 3, 2.4, [0.42, 0.36, 0.32], [['nsew'[sheds % 4], 0, 1.4]]);
      mark(`Hide${sheds}`, [x, 0.1, z]);
      sheds++;
    }
  }
}

// Stuck cars break up the streets and give cover.
for (const line of streets.slice(1)) {
  for (let i = 1; i < line.length; i++) {
    const [ax, az] = line[i - 1], [bx, bz] = line[i];
    const length = Math.hypot(bx - ax, bz - az), alongX = az === bz;
    for (let at = between(14, 24); at < length - 10; at += between(26, 48)) {
      const side = random() < 0.5 ? -2.6 : 2.6, t = at / length;
      const x = ax + (bx - ax) * t + (alongX ? 0 : side), z = az + (bz - az) * t + (alongX ? side : 0);
      if (Math.abs(z + 78) < 12) continue; // Keep the railway bridges clear
      const color = [[0.35, 0.4, 0.5], [0.5, 0.3, 0.28], [0.6, 0.6, 0.58]][Math.floor(random() * 3)];
      box('Cover', 'Car', [x, 0.75, z], alongX ? [4.3, 1.5, 1.8] : [1.8, 1.5, 4.3], color);
    }
  }
}

// Snowdrifts too high to climb close the edges.
for (const z of [-161, 161]) box('Edges', 'Drift', [0, 3, z], [376, 6, 6], [0.9, 0.92, 0.95]);
for (const x of [-181, 181]) box('Edges', 'Drift', [x, 3, 0], [6, 6, 328], [0.9, 0.92, 0.95]);
[[-160, -140], [160, -145], [170, 60], [150, 150], [-150, 150], [-170, 0]].forEach(([x, z], i) => mark(`Attackers${i}`, [x, 0.1, z]));

const scene = `[gd_scene format=3]

[ext_resource type="Script" path="res://world/objects/grey_box.gd" id="box"]

[sub_resource type="Environment" id="environment"]
background_mode = 1
background_color = Color(0.68, 0.74, 0.8, 1)
ambient_light_source = 2
ambient_light_color = Color(0.75, 0.82, 0.9, 1)
ambient_light_energy = 0.6
tonemap_mode = 2
fog_enabled = true
fog_light_color = Color(0.68, 0.74, 0.8, 1)
fog_density = 0.0025

[node name="SmallTown" type="Node3D"]
metadata/walk_cell_size = 0.25

[node name="Environment" type="WorldEnvironment" parent="."]
environment = SubResource("environment")

[node name="Sun" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.75, 0.6, 0)
light_color = Color(1, 0.93, 0.84, 1)
shadow_enabled = true

${groups.map((g) => `[node name="${g}" type="Node3D" parent="."]\n`).join('\n')}
${nodes.join('\n')}`;
fs.writeFileSync(path.join(__dirname, '..', 'small_town.tscn'), scene);
console.log(`${nodes.length} parts, ${counts.House} houses, ${counts.Car} cars, ${sheds} sheds`);
