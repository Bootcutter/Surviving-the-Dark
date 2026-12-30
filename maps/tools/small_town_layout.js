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
const fronts = []; // Furniture with a front: [node, place, size]
const marks = [];
const counts = {};
const groups = ['Ground', 'Streets', 'Base', 'Places', 'Houses', 'Landmarks', 'Railway', 'Cover', 'Edges', 'Signs', 'Marks'];
// What each kind of thing looks like: a surface or a model from look.gd.
const looks = {
  Snow: 'snow', Drift: 'snow', Street: 'asphalt', Floor: 'concrete', Ceiling: 'plaster', Inner: 'plaster',
  BaseWall: 'stone', SchoolWall: 'brick', MarketWall: 'sheet', WorkshopWall: 'sheet', PetrolWall: 'plaster',
  PharmacyWall: 'plaster', PoliceWall: 'concrete', ShedWall: 'wood', Brickworks: 'brick', Bank: 'concrete', Bridge: 'wood',
  House: 'house', Roof: 'roof', Fence: 'fence', Tree: 'pine', Car: 'car', StuckCar: 'car',
  TowerLeg: 'post', CanopyLeg: 'post', BellPost: 'post', WaterTank: 'tank', Silo: 'tank', Chimney: 'stack', Mast: 'mast',
  Shelf: 'shelf', LowShelf: 'shelf', TallShelf: 'shelf', BookShelf: 'shelf', Pantry: 'shelf', PartsRack: 'shelf', FuelRack: 'shelf', ColdRack: 'shelf',
  KitchenTable: 'table', LongTable: 'table', CanteenTable: 'table', Workbench: 'table', Desk: 'school_desk', TeacherDesk: 'desk', OfficeDesk: 'desk', RadioDesk: 'radio',
  Counter: 'counter', Till: 'counter', Checkout: 'counter', Cupboard: 'cupboard',
  Fridge: 'cabinet', Files: 'cabinet', Vending: 'cabinet', NurseCabinet: 'cabinet', MedicineCabinet: 'cabinet', Locker: 'cabinet', SchoolLockers: 'cabinet',
  Bunk: 'bunk', SickBed: 'bed', NurseBed: 'bed', LockerBench: 'bench', Crate: 'crate', CrisisCrate: 'crate', Pallet: 'crate',
  Stove: 'stove', Generator: 'generator', Bell: 'bell', Pump: 'pump', Bin: 'bin', Canopy: 'flat_roof', LampShade: 'hanging_lamp',
};
function box(group, name, at, size, color, solid = true, look = looks[name] || (name.endsWith('Roof') ? 'flat_roof' : null)) {
  if (!look) throw Error('No look for ' + name);
  counts[name] = (counts[name] || 0) + 1;
  if (['counter', 'desk', 'radio', 'school_desk'].includes(look)) fronts.push([nodes.length, at, size]);
  nodes.push(`[node name="${name}${counts[name]}" type="StaticBody3D" parent="${group}"]\nposition = ${vector(at)}\nscript = ExtResource("box")\nsize = ${vector(size)}\ncolor = Color(${color.join(', ')}, 1)\nlook = "${look}"\n${solid ? '' : 'solid = false\n'}`);
}
function mark(name, at) {
  marks.push(at);
  nodes.push(`[node name="${name}" type="Marker3D" parent="Marks"]\nposition = ${vector(at)}\n`);
}
function sign(text, at, size = 1) {
  counts.Sign = (counts.Sign || 0) + 1;
  nodes.push(`[node name="Sign${counts.Sign}" type="Label3D" parent="Signs"]\nposition = ${vector(at)}\npixel_size = ${0.012 * size}\nbillboard = 2\nmodulate = Color(1, 0.95, 0.8, 1)\noutline_size = 14\nfont_size = 64\ntext = "${text}"\n`);
}

// A hollow building. Openings: [side n/s/e/w, offset along the wall, width,
// height of the sill for a window].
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
    for (const [, at, width, sill = 0] of openings.filter((o) => o[0] === side).sort((a, b) => a[1] - b[1])) {
      piece(from, at - width / 2, 0, h);
      piece(at - width / 2, at + width / 2, 0, sill);
      piece(at - width / 2, at + width / 2, Math.min(top, h), h);
      from = at + width / 2;
    }
    piece(from, length / 2, 0, h);
  };
  ['n', 's', 'e', 'w'].forEach(wall);
  if (roof) box(group, name + 'Roof', [x, h + 0.15, z], [w + 0.6, 0.3, d + 0.6], color.map((c) => round(c * 0.8)));
}

// One straight inside wall along x or z, with openings [middle, width].
function inner(axis, fixed, from, to, openings, h = 3.2, group = 'Base') {
  const color = [0.72, 0.69, 0.63];
  const piece = (a, b, low, high) => {
    if (b - a < 0.05) return;
    const mid = (a + b) / 2, y = (low + high) / 2;
    box(group, 'Inner', axis === 'x' ? [mid, y, fixed] : [fixed, y, mid],
      axis === 'x' ? [b - a, high - low, 0.2] : [0.2, high - low, b - a], color);
  };
  let at = from;
  for (const [middle, width] of openings) {
    piece(at, middle - width / 2, 0, h);
    piece(middle - width / 2, middle + width / 2, 2.2, h);
    at = middle + width / 2;
  }
  piece(at, to, 0, h);
}
function door(axis, fixed, middle, group = 'Base') {
  counts.Door = (counts.Door || 0) + 1;
  const at = axis === 'x' ? [middle - 0.7, 0, fixed] : [fixed, 0, middle - 0.7];
  nodes.push(`[node name="Door${counts.Door}" type="AnimatableBody3D" parent="${group}"]\nposition = ${vector(at)}\n${axis === 'x' ? 'rotation = Vector3(0, 1.570796, 0)\n' : ''}script = ExtResource("door")\nsize = Vector3(0.08, 2.15, 1.34)\n`);
}
// A door to a room that can be locked, and the ground it covers: [x, z, width, depth].
function lockable(axis, fixed, middle, room, area) {
  door(axis, fixed, middle, 'Places');
  nodes[nodes.length - 1] += `room = "${room}"\nroom_area = Rect2(${area.join(', ')})\n`;
}
// An outer door that attackers cannot open or break.
function sturdyDoor(axis, fixed, middle) {
  door(axis, fixed, middle);
  nodes[nodes.length - 1] = nodes[nodes.length - 1].replace('size = Vector3(0.08,', 'sturdy = true\ncolor = Color(0.3, 0.33, 0.34, 1)\nsize = Vector3(0.12,').replace('2.15', '2.5');
}
// Planks across an opening, which attackers tear down.
function boards(axis, fixed, middle, width) {
  counts.Boards = (counts.Boards || 0) + 1;
  nodes.push(`[node name="Boards${counts.Boards}" type="StaticBody3D" parent="Base"]\nposition = ${vector(axis === 'x' ? [middle, 0, fixed] : [fixed, 0, middle])}\n${axis === 'x' ? '' : 'rotation = Vector3(0, 1.570796, 0)\n'}script = ExtResource("boards")\nsize = Vector2(${width}, 2.6)\n`);
}
function lamp(x, z, range = 9, group = 'Base') {
  counts.Lamp = (counts.Lamp || 0) + 1;
  nodes.push(`[node name="Lamp${counts.Lamp}" type="OmniLight3D" parent="${group}"]\nposition = ${vector([x, 2.9, z])}\nlight_color = Color(1, 0.68, 0.38, 1)\nlight_energy = 1.9\nomni_range = ${range}\n`);
  box(group, 'LampShade', [x, 2.95, z], [0.4, 0.7, 0.4], [1, 1, 1], false);
}

// Ground and streets
box('Ground', 'Snow', [0, -0.5, 0], [380, 1, 340], [0.93, 0.95, 1]);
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
      [area[2] - area[0], 0.02, area[3] - area[1]], [1, 1, 1], false);
  }
}
const keep = (x, z, w, d, margin) => taken.push([x - w / 2 - margin, z - d / 2 - margin, x + w / 2 + margin, z + d / 2 + margin]);

// The base: an old bus garage with 6 boarded openings, which attackers can
// break through, and 3 sturdy doors, which only players can open (WP-39).
shell('Base', 'Base', 0, 0, 30, 24, 6, [0.6, 0.61, 0.64],
  [['n', -8, 2], ['n', 8, 2], ['s', 0, 5], ['s', -11, 1.6], ['e', 3, 2], ['w', 1.4, 1.6], ['w', -3, 1.4], ['e', -3, 1.4], ['s', 5.2, 1.4]]);
boards('x', -12, -8, 2); boards('x', -12, 8, 2); boards('x', 12, 0, 5); boards('x', 12, -11, 1.6); boards('z', 15, 3, 2); boards('z', -15, 1.4, 1.6);
sturdyDoor('z', -15, -3); sturdyDoor('z', 15, -3); sturdyDoor('x', 12, 5.2);
[[-15.8, -3], [15.8, -3], [5.2, 12.8]].forEach(([x, z], i) => mark(`Exit${i}`, [x, 0.1, z]));
keep(0, 0, 50, 44, 0);
sign('BASE', [0, 8, 0], 2);
[[-8, -12.8], [8, -12.8], [0, 12.8], [-11, 12.8], [15.8, 3], [-15.8, 1.4]].forEach(([x, z], i) => mark(`Gate${i}`, [x, 0.1, z]));
for (let i = 0; i < 10; i++) mark(`Spawn${i}`, [-3 + (i % 5) * 1.9, 0.05, i < 5 ? 7.5 : 9.5]);
box('Base', 'Floor', [0, 0.012, 0], [29.7, 0.024, 23.7], [0.5, 0.5, 0.5], false);

// Inside: the old bus hall in the middle with rooms around it. No spot sees
// more than a few of the entrances, and most rooms have two ways out.
inner('x', -5, -14.85, -5, [[-10, 1.4]]); // Kitchen / west passage
inner('x', -1, -14.85, -5, [[-13, 1.4]]); // West passage / sleeping area
inner('x', 6, -14.85, -5, [[-7, 1.4]]); // Sleeping area / lockers
inner('z', -5, -11.85, 11.85, [[-8.5, 1.4], [-2.2, 1.4], [3.4, 1.4], [9, 1.4]]);
inner('x', -4, -5, 4, [[1.5, 1.4]]); // Stockroom / hall
inner('z', 4, -11.85, -4, []); // Stockroom / generator
inner('x', -5, 4, 14.85, [[11.5, 1.4]]); // Generator / east passage
inner('z', 7, -5, 11.85, [[-3, 1.4], [1.9, 1.4], [9, 1.4]]);
inner('x', -1, 7, 14.85, [[13.6, 1.4]]); // East passage / sick bay
inner('x', 6, 7, 14.85, [[9, 1.4]]); // Sick bay / tool room
door('z', -5, -8.5); door('x', -4, 1.5); door('z', -5, 9); door('x', -5, 11.5);

const wood = [0.55, 0.42, 0.3], steel = [0.45, 0.48, 0.52], cloth = [0.45, 0.5, 0.42];
const thing = (name, x, z, w, h, d, color) => box('Base', name, [x, h / 2, z], [w, h, d], color);
// Stockroom: tall shelves hide what someone at the back is doing.
// One marked shelf for each kind of supply (WP-40).
const rack = (kind, x, z, w) => nodes.push(`[node name="Rack_${kind}" type="StaticBody3D" parent="Base"]\nposition = ${vector([x, 0, z])}\nscript = ExtResource("rack")\nkind = "${kind}"\nsize = Vector3(${w}, 2.42, 0.5)\n`);
rack('food', -1.2, -10.4, 5); rack('fuel', -0.25, -8.4, 2.5); rack('medicine', 2.25, -8.4, 2.5); rack('parts', -2.2, -6.4, 3); rack('weapons', 0.3, -6.4, 2);
for (const [i, z] of [-10.4, -8.4, -6.4].entries()) {
  mark(`JobStock${i}`, [i === 1 ? 1 : -1.2, 0.1, z + 0.8]);
}
// Kitchen
thing('Counter', -14.2, -8.5, 0.8, 0.95, 5, steel); thing('Stove', -11, -11.3, 1.4, 1, 0.8, [0.3, 0.3, 0.32]);
thing('KitchenTable', -11, -8, 2.2, 0.8, 1, wood); mark('JobCook', [-11, 0.1, -10.4]);
// Generator room
thing('Generator', 12.6, -9.6, 2.6, 1.5, 1.5, [0.7, 0.55, 0.2]); thing('FuelRack', 5, -8, 0.8, 1.6, 2.4, steel);
mark('JobRefuel', [12.6, 0.1, -8.3]);
// Sleeping area: bunks for players and guests
for (let i = 0; i < 5; i++) for (const z of [0.6, 4.7]) {
  if (z < 1 && i === 0) continue; // Keep the way in from the passage clear
  if (z > 4 && i === 4) continue; // And the way to the lockers
  thing('Bunk', -14 + i * 1.7, z, 0.95, 1.5, 2, cloth); 
}
mark('JobSleep', [-10, 0.1, 2.7]);
// Lockers: one for each of 10 players
for (let i = 0; i < 10; i++) {
  const x = -14.4 + (i % 5) * 0.7 + (i < 5 ? 0 : 5), back = i < 5 ? 6.5 : 11.4;
  thing('Locker', x, back, 0.62, 2, 0.6, [0.35, 0.45, 0.5]);
  mark(`JobLocker${i}`, [x, 0.1, back + (i < 5 ? 0.8 : -0.8)]);
}
thing('LockerBench', -10.5, 9, 2.4, 0.45, 0.5, wood);
// Sick bay
for (const x of [10.6, 12.6]) thing('SickBed', x, 4.8, 1, 0.7, 2.1, [0.8, 0.82, 0.84]);
thing('MedicineCabinet', 7.5, 4, 0.6, 1.9, 1.4, [0.8, 0.82, 0.84]); mark('JobTreat', [11.6, 0.1, 3.2]);
// Tool room, for repairs
thing('Workbench', 14.3, 9, 0.9, 0.95, 4, wood); mark('JobTools', [13.3, 0.1, 9]);
// Hall: where people meet
thing('LongTable', 1, 1, 4.5, 0.8, 1.2, wood); thing('CrisisCrate', 5.8, 5, 1.2, 1, 1.2, [0.62, 0.3, 0.24]);
thing('BellPost', -3.6, -2.8, 0.2, 2.4, 0.2, steel); box('Base', 'Bell', [-3.3, 2.2, -2.8], [0.4, 0.45, 0.4], [0.8, 0.65, 0.25]);
thing('RadioDesk', 5.9, -4.2, 1.6, 0.85, 0.8, wood);
const notice = (shows, at, turn, w = 2.2, h = 1.35) => nodes.push(`[node name="Notice_${shows}" type="Node3D" parent="Base"]\nposition = ${vector(at)}\nrotation = Vector3(0, ${turn}, 0)\nscript = ExtResource("notice")\nshows = "${shows}"\nsize = Vector2(${w}, ${h})\n`);
notice('mission', [-4.86, 1.8, 1.35], 1.570796, 2.5, 1.75); notice('rules', [-4.86, 1.8, -0.72], 1.570796, 1.45, 1.75);
notice('crisis', [6.86, 1.95, 5], -1.570796); notice('stock', [-1, 1.85, -3.86], 0);
mark('JobCrate', [4.6, 0.1, 5]); mark('JobBell', [-3.2, 0.1, -1.9]); mark('JobRadio', [5.4, 0.1, -3.2]);
// Where someone stands to board up each opening.
[[-8, -12], [8, -12], [0, 12], [-11, 12], [15, 3], [-15, 1.4]].forEach(([x, z], i) => mark(`JobBarricade${i}`, [x - Math.sign(x) * (Math.abs(x) === 15 ? 1 : 0), 0.1, z - Math.sign(z) * (Math.abs(z) === 12 ? 1 : 0)]));
for (const [x, z] of [[-10, -8.5], [-0.5, -9.4], [9.5, -8.5], [-10, -3], [-10, 2.7], [-10, 9], [1, 0], [1, 7.5], [11, -3], [11, 2], [11, 9]]) lamp(x, z);
for (const [text, x, z] of [['KITCHEN', -10, -8.5], ['STOCKROOM', 0, -5.5], ['GENERATOR', 9.5, -8.5], ['SLEEPING', -10, 2.7], ['LOCKERS', -10, 9], ['SICK BAY', 11, 2], ['TOOLS', 11, 9]]) sign(text, [x, 2.6, z], 0.28);

// Places. The insides of the first three are below; the others are WP-23.
const place = (name, x, z, w, d, h, color, openings, door) => {
  shell('Places', name, x, z, w, d, h, color, openings);
  keep(x, z, w, d, 5);
  mark(`Place${name}`, [door[0], 0.1, door[1]]);
};
place('Petrol', 150, 24, 14, 10, 4, [0.72, 0.36, 0.28], [['n', 0, 2.4], ['s', 4, 1.4], ['n', -4.6, 3.4, 0.9], ['n', 4.6, 3.4, 0.9], ['e', -2, 3.5, 0.9], ['w', -2, 3.5, 0.9]], [150, 17.8]);
box('Places', 'Canopy', [150, 5.2, 11], [18, 0.5, 9], [0.8, 0.42, 0.32]);
for (const x of [143, 157]) box('Places', 'CanopyLeg', [x, 2.5, 11], [0.5, 5, 0.5], [0.6, 0.6, 0.6]);
for (const x of [147, 153]) box('Places', 'Pump', [x, 0.8, 11], [0.7, 1.6, 1.1], [0.85, 0.75, 0.3]);
keep(150, 11, 20, 12, 3);
place('School', -88, -128, 40, 30, 8, [0.68, 0.5, 0.42], [['e', 0, 3], ['w', 8, 1.6], ['s', -12, 1.6], ['n', -13.5, 5, 1], ['n', -0.5, 5, 1], ['s', 16, 4, 1]], [-66.8, -128]);
place('Market', -140, -52, 36, 26, 6, [0.42, 0.58, 0.44], [['s', 0, 5], ['n', 12, 1.6], ['w', 0, 3], ['s', -10, 8, 0.9], ['s', 10, 8, 0.9]], [-140, -37.8]);
place('Pharmacy', -94, 96, 14, 12, 4, [0.4, 0.62, 0.66], [['e', 0, 1.6]], [-85.8, 96]);
place('Police', 98, -125, 24, 20, 7, [0.34, 0.42, 0.62], [['w', 0, 2.4], ['n', 6, 1.4]], [84.8, -125]);
place('Workshop', 112, 98, 28, 22, 6, [0.62, 0.52, 0.32], [['w', 0, 4], ['e', -6, 1.6]], [96.8, 98]);
sign('PETROL', [150, 7.5, 11], 1.5); sign('SCHOOL', [-68, 10, -128], 1.5); sign('MARKET', [-140, 8, -39], 1.5);
sign('PHARMACY', [-87, 6, 96], 1.5); sign('POLICE', [86, 9, -125], 1.5); sign('WORKSHOP', [98, 8, 98], 1.5);

// Insides. Search* marks are where things can be found, Lurk* marks are where
// attackers may wait, and Shelter* marks are where a stranger may hide.
function fit(name, h) {
  let spots = 0, lurkers = 0;
  return {
    wall: (axis, fixed, from, to, openings) => inner(axis, fixed, from, to, openings, h, 'Places'),
    door: (axis, fixed, middle) => door(axis, fixed, middle, 'Places'),
    thing: (part, x, z, w, high, d, color) => box('Places', part, [x, high / 2, z], [w, high, d], color),
    search: (list) => list.forEach(([x, z]) => mark(`Search${name}${spots++}`, [x, 0.1, z])),
    lurk: (list) => list.forEach(([x, z]) => mark(`Lurk${name}${lurkers++}`, [x, 0.1, z])),
    lamps: (list) => list.forEach(([x, z]) => lamp(x, z, 10, 'Places')),
    floor: (x, z, w, d) => box('Places', 'Floor', [x, 0.012, z], [w, 0.024, d], [0.5, 0.5, 0.5], false),
  };
}
const grey = [0.8, 0.82, 0.84];

// Petrol station: big windows and low shelves, so you see out and are seen.
{
  const p = fit('Petrol', 4);
  p.floor(150, 24, 13.7, 9.7);
  p.wall('x', 25.5, 143.15, 156.85, [[146, 1.4]]); // Shop / back rooms
  p.wall('z', 151, 25.5, 28.85, [[27.2, 1.4]]); // Office / store
  for (const [z, x] of [[25.5, 146], [29, 154]]) lockable('x', z, x, 'PetrolBack', [143, 25.5, 14, 3.5]);
  for (const x of [152.5, 155]) p.thing('LowShelf', x, 22.6, 0.5, 1.2, 3.2, wood);
  p.thing('Till', 145.5, 22.4, 0.8, 1, 3, steel); p.thing('Fridge', 148.5, 25, 2, 2, 0.6, grey);
  p.thing('OfficeDesk', 144.2, 28.2, 1.6, 0.8, 0.8, wood); p.thing('Files', 148.5, 28.5, 1.4, 1.9, 0.5, steel);
  p.thing('PartsRack', 156.4, 27.2, 0.6, 2, 2.5, steel); p.thing('Crate', 152, 28.2, 1.2, 1, 1, wood);
  p.thing('StuckCar', 144.5, 14.5, 4.3, 1.5, 1.8, [0.35, 0.4, 0.5]); p.thing('Bin', 147, 30.3, 1.6, 1.1, 1, steel);
  p.search([[151.6, 22], [153.75, 22.6], [156, 22.6], [144.4, 22.4], [148.5, 24.1], [144.2, 27.2], [148.5, 27.6],
    [155.5, 27.4], [152, 27.1], [147, 12.2], [153, 12.2], [144.5, 13], [147, 31.5]]);
  p.lurk([[150, 21], [147, 27], [150, 14], [155, 32]]);
  p.lamps([[150, 22], [147, 27.2], [154, 27.2]]);
}

// School: a corridor with rooms on both sides. You rarely see past a doorway.
{
  const p = fit('School', 3.2);
  box('Places', 'Floor', [-88, 0.012, -128], [39.7, 0.024, 29.7], [0.8, 0.82, 0.78], false, 'tile');
  box('Places', 'Ceiling', [-88, 3.3, -128], [39.7, 0.2, 29.7], [0.6, 0.6, 0.6]);
  p.wall('x', -130, -107.85, -68.15, [[-101, 1.4], [-88, 1.4], [-74, 1.4]]); // Classrooms and library / corridor
  p.wall('x', -126, -107.85, -68.15, [[-98, 2.4], [-87, 1.4], [-79, 1.4], [-72, 1.4]]); // Corridor / canteen, kitchen, nurse, office
  p.wall('z', -95, -142.85, -130, [[-141, 1.4]]); p.wall('z', -82, -142.85, -130, [[-133, 1.4]]);
  p.wall('z', -92, -126, -113.15, [[-118, 1.4]]); p.wall('z', -82, -126, -113.15, []);
  p.wall('z', -76, -126, -113.15, [[-116, 1.4]]);
  for (const x of [-101, -88, -74]) p.door('x', -130, x);
  p.door('x', -126, -87);
  for (const [axis, at, middle] of [['x', -126, -79], ['z', -76, -116]]) lockable(axis, at, middle, 'SchoolNurse', [-82, -126, 6, 13]);
  for (const left of [-104.5, -91.5]) for (let i = 0; i < 3; i++) for (const z of [-139.5, -137, -134.5]) p.thing('Desk', left + i * 3, z, 1.2, 0.75, 0.6, wood);
  p.thing('Cupboard', -107.4, -136.5, 0.7, 2, 2, wood); p.thing('TeacherDesk', -98, -141.8, 1.8, 0.8, 0.8, wood);
  p.thing('Cupboard', -88.5, -142.4, 2.4, 2, 0.7, wood); p.thing('TeacherDesk', -93.5, -133, 1.8, 0.8, 0.8, wood);
  for (const z of [-140, -137.2, -134.4]) p.thing('BookShelf', -75.5, z, 8, 2.2, 0.5, wood);
  p.thing('SchoolLockers', -94.5, -129.6, 5, 1.9, 0.5, steel);
  p.thing('Vending', -107.4, -124.8, 0.8, 1.9, 1.2, [0.7, 0.3, 0.28]);
  for (const [x, z] of [[-104.5, -122.6], [-104.5, -117], [-96.5, -122.6], [-96.5, -115.5]]) p.thing('CanteenTable', x, z, 3, 0.8, 1, wood);
  p.thing('Counter', -87, -113.7, 7, 0.95, 0.8, steel); p.thing('Fridge', -82.7, -118, 0.9, 2, 1.6, grey); p.thing('Pantry', -87, -120, 4, 2.2, 0.6, wood);
  p.thing('NurseBed', -80.9, -115, 1, 0.7, 2.1, grey); p.thing('NurseCabinet', -81.5, -121, 0.6, 1.9, 1.6, grey);
  p.thing('OfficeDesk', -71.5, -118, 2, 0.8, 0.9, wood); p.thing('Files', -68.6, -122, 0.6, 1.9, 2, steel);
  p.search([[-106.4, -136.5], [-98, -140.8], [-88.5, -141.4], [-93.5, -132], [-77, -138.6], [-73, -135.8], [-75, -141.4],
    [-94.5, -128.6], [-106.3, -124.8], [-88.5, -114.7], [-83.8, -118], [-87, -121], [-80.5, -121], [-71.5, -116.9], [-69.6, -122]]);
  p.lurk([[-101, -119.5], [-85, -136]]);
  mark('ShelterSchool', [-69.8, 0.1, -141.4]);
  p.lamps([[-101.5, -136.5], [-88.5, -136.5], [-75, -136], [-101, -128], [-88, -128], [-75, -128], [-100, -119.5], [-87, -117], [-79, -119], [-72, -119.5]]);
}

// Market: tall shelves in a big hall, and a cold store with one way out.
{
  const p = fit('Market', 3.2);
  p.floor(-140, -52, 35.7, 25.7);
  p.wall('x', -58, -157.85, -122.15, [[-150, 1.4], [-134, 1.4]]); // Cold store and loading room / hall
  p.wall('z', -141, -64.85, -58, []); // Cold store / loading room
  lockable('x', -58, -150, 'MarketCold', [-158, -65, 17, 7]); p.door('x', -58, -134);
  for (const x of [-153, -148.5, -144, -136, -131.5, -127]) for (const z of [-52.4, -46.4]) p.thing('TallShelf', x, z, 0.7, 2, 4.6, wood);
  for (const x of [-146, -134]) p.thing('Checkout', x, -41.5, 1, 1, 2, steel);
  p.thing('ColdRack', -154, -64.3, 5, 2.2, 0.7, grey); p.thing('ColdRack', -145, -64.3, 4, 2.2, 0.7, grey); p.thing('ColdRack', -157.4, -60.5, 0.7, 2.2, 2, grey);
  p.thing('Pallet', -137, -62, 1.6, 1.4, 1.6, wood); p.thing('Pallet', -124, -60.5, 1.6, 1.4, 1.4, wood);
  p.search([[-152, -52], [-152, -46], [-147.5, -52], [-143, -46], [-135, -52], [-135, -46], [-130.5, -46], [-126, -52],
    [-144.9, -41.5], [-132.9, -41.5], [-154, -63.3], [-145, -63.3], [-156.4, -60.5], [-137, -60.6], [-125.5, -60.5]]);
  p.lurk([[-150.7, -49], [-146.2, -46], [-140, -50], [-133.8, -49], [-129.3, -53], [-125, -44], [-148, -61], [-130, -62]]);
  p.lamps([[-151, -49], [-140, -49], [-129, -49], [-150, -61.5], [-132, -61.5]]);
}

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
// Where a betrayer may leave things for others to fetch (WP-10).
mark('HideoutSilos', [-167.5, 0.1, 32.5]); mark('HideoutBrickworks', [22, 0.1, 147.5]); mark('HideoutMast', [163, 0.1, -43]); mark('HideoutTower', [0, 0.1, -128]);
sign('RADIO MAST', [160, 6, -40]); 

// Houses fill the lots between streets. Each side of town has its own colour.
const free = (area) => taken.every((t) => area[2] < t[0] || area[0] > t[2] || area[3] < t[1] || area[1] > t[3]);
const tint = (x, z) => {
  const base = z < -78 ? [0.5, 0.56, 0.68] : z > 45 ? [0.5, 0.6, 0.52] : x < 0 ? [0.7, 0.62, 0.46] : [0.68, 0.5, 0.44];
  const shade = [0.92, 1, 1.08][Math.floor(random() * 3)];
  return base.map((c) => round(c * shade));
};
let sheds = 0;
const built = [];
for (let gx = -168; gx <= 170; gx += 19) {
  for (let gz = -146; gz <= 150; gz += 17) {
    const w = between(9, 13), d = between(8, 11), x = gx + between(-2, 2), z = gz + between(-2, 2);
    if (free([x - w / 2 - 1.5, z - d / 2 - 1.5, x + w / 2 + 1.5, z + d / 2 + 1.5])) {
      const h = between(4.5, 8);
      built.push([x - w / 2, z - d / 2, x + w / 2, z + d / 2]);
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

// Pines in the yards. They use their own dice, so adding one moves nothing else.
seed = 77;
const trees = [];
for (let tries = 0; tries < 900 && trees.length < 110; tries++) {
  const x = between(-172, 172), z = between(-152, 152), area = [x - 1.6, z - 1.6, x + 1.6, z + 1.6];
  const apart = (t) => area[2] < t[0] || area[0] > t[2] || area[3] < t[1] || area[1] > t[3];
  if (!free(area) || !built.every(apart) || trees.some((t) => Math.hypot(t[0] - x, t[1] - z) < 5)) continue;
  trees.push([x, z]);
  box('Cover', 'Tree', [x, 3, z], [0.5, 6, 0.5], [1, 1, 1]);
}

// Snowdrifts too high to climb close the edges.
for (const z of [-161, 161]) box('Edges', 'Drift', [0, 3, z], [376, 6, 6], [0.93, 0.95, 1]);
for (const x of [-181, 181]) box('Edges', 'Drift', [x, 3, 0], [6, 6, 328], [0.93, 0.95, 1]);
[[-160, -140], [160, -145], [170, 60], [150, 150], [-150, 150], [-170, 0]].forEach(([x, z], i) => mark(`Attackers${i}`, [x, 0.1, z]));

// Furniture faces the spot where someone uses it.
for (const [i, at, size] of fronts) {
  const near = marks.map((m) => [Math.hypot(m[0] - at[0], m[2] - at[2]), m]).sort((a, b) => a[0] - b[0])[0][1];
  const side = size[0] >= size[2] ? near[2] - at[2] : near[0] - at[0];
  if (side < 0) nodes[i] += 'flipped = true\n';
}

const scene = `[gd_scene format=3]

[ext_resource type="Script" path="res://world/objects/grey_box.gd" id="box"]
[ext_resource type="Script" path="res://world/objects/door.gd" id="door"]
[ext_resource type="Script" path="res://world/objects/boards.gd" id="boards"]
[ext_resource type="Script" path="res://world/objects/rack.gd" id="rack"]
[ext_resource type="Script" path="res://world/objects/notice_board.gd" id="notice"]
[ext_resource type="Script" path="res://world/snowfall.gd" id="snowfall"]

[sub_resource type="Environment" id="environment"]
background_mode = 1
background_color = Color(0.27, 0.31, 0.36, 1)
ambient_light_source = 2
ambient_light_color = Color(0.5, 0.6, 0.74, 1)
ambient_light_energy = 0.42
tonemap_mode = 2
fog_enabled = true
fog_light_color = Color(0.27, 0.31, 0.36, 1)
fog_density = 0.009
glow_enabled = true
glow_intensity = 0.5
adjustment_enabled = true
adjustment_contrast = 1.08
adjustment_saturation = 0.8
ssao_enabled = true
ssao_radius = 1.2
ssao_intensity = 1.6

[node name="SmallTown" type="Node3D"]
metadata/walk_cell_size = 0.25
metadata/stockroom = Rect2(-5, -12, 9, 8)
metadata/base = Rect2(-15, -12, 30, 24)

[node name="Environment" type="WorldEnvironment" parent="."]
environment = SubResource("environment")

[node name="Sun" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.75, 0.6, 0)
light_color = Color(0.66, 0.76, 0.92, 1)
light_energy = 0.45
shadow_enabled = true

[node name="Snowfall" type="GPUParticles3D" parent="."]
script = ExtResource("snowfall")

${groups.map((g) => `[node name="${g}" type="Node3D" parent="."]\n`).join('\n')}
${nodes.join('\n')}`;
fs.writeFileSync(path.join(__dirname, '..', 'small_town.tscn'), scene);
console.log(`${nodes.length} parts, ${counts.House} houses, ${counts.Car} cars, ${sheds} sheds`);
