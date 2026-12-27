// Sensr Air case
//
// A retro two-colour enclosure for the Sensr CPU ("occupancy") board and the
// Sensr Air (air-stcc4 0.4.0) board, with an optional LTR-390UV light board.
//
//   variant = "base"   CPU + air
//   variant = "light"  CPU + air + light
//
//   mount = "desk"            stands on two fins
//   mount = "wall_portrait"   hangs on a wall, CPU above the air board
//   mount = "wall_landscape"  hangs on a wall, CPU beside the air board
//
// The boards screw to the back of the front panel, component side facing the
// panel. The shell is a tub that slips over the back and is held by four
// screws. On the desk, two fins lift the body so the bottom vents can breathe.
// The wall mounts have fins on top instead, a closed back and two keyholes.
//
// Assembly coordinates: X right, Y up, Z towards the viewer. The shell's back
// is z = 0 and the panel face is z = total_d. Board positions are given in
// "cavity" coordinates, measured from the inner bottom-left corner.
//
// Compatible with OpenSCAD 2021.01 and later.

/* [Output] */
// Which boards the case holds
variant = "base"; // [base, light]
// How the case is mounted
mount = "desk"; // [desk, wall_portrait, wall_landscape]
// What to render. The *_main / *_accent parts come out in print orientation.
part = "assembly"; // [assembly, exploded, print, shell_main, shell_accent, panel_main, panel_accent, interference]
// Show mock circuit boards in the assembly and exploded views
show_boards = true;

/* [Colours (preview only)] */
main_colour = "#EFE6CF";
accent_colour = "#1F8A8A";

/* [Case] */
wall = 2.4;
back_t = 2.4;
panel_t = 2.4;
corner_r = 10;
// Depth of the accent inlay on the panel face
inlay = 0.6;
// Inside depth, panel to back wall
in_d = 24;
// Clearance between the panel's locating lip and the shell
fit = 0.25;

/* [Fasteners] */
// Self-tapping hole for M2 screws
m2_tap = 1.7;
m2_clear = 2.4;
m2_head = 4.6;
standoff_d = 5;
post_d = 5.5;

/* [Grilles] */
slot_w = 2.4;
slot_pitch = 5;
vent_w = 2.6;
vent_pitch = 6;

/* [Hidden] */
$fa = 6;
$fs = 0.5;
eps = 0.01;

light_on = variant == "light";
wall_mount = mount != "desk";
landscape = mount == "wall_landscape";
assert(mount == "desk" || mount == "wall_portrait" || landscape, str("unknown mount: ", mount));

// Inside width and height
in_w = landscape ? 116.5 : 70;
base_in_h = landscape ? 54 : 96;
in_h = !light_on ? base_in_h : landscape ? 70 : 119;
out_w = in_w + 2 * wall;
out_h = in_h + 2 * wall;
shell_d = back_t + in_d;
total_d = shell_d + panel_t;

// ---------------------------------------------------------------- boards
// [x0, y0, width, height, gap, turned]. x0/y0 is the lower-left corner of the
// board as mounted, in cavity coordinates; width and height are the KiCad size;
// gap is panel inner face to PCB component side. A turned board is rotated a
// quarter turn clockwise, seen from the front.
//
// In landscape the CPU board is turned so that USB-C points down and the
// buttons point up. That also puts the antenna at the far end from the air board.
air_board = [7.25, landscape && !light_on ? 8 : 4, 50, 35, 6.5, false];
cpu_board = landscape ? [in_w - 7.25 - 40, 1, 40, 40, 8, true]
                      : [in_w - 1 - 40, 45, 40, 40, 8, false];
light_board = [23.1, landscape ? 43.5 : 93, 25, 20, 4.5, false];
boards = light_on ? [air_board, cpu_board, light_board] : [air_board, cpu_board];

// All three boards use M2 holes 2.5 mm in from each corner.
hole_inset = 2.5;

// KiCad board coordinates (x right, y down from the top-left corner) to
// assembly XY.
function bpos(b, kx, ky) = b[5]
  ? [wall + b[0] + b[3] - ky, wall + b[1] + b[2] - kx]
  : [wall + b[0] + kx, wall + b[1] + b[3] - ky];
function board_holes(b) = [
  bpos(b, hole_inset, hole_inset), bpos(b, b[2] - hole_inset, hole_inset),
  bpos(b, hole_inset, b[3] - hole_inset), bpos(b, b[2] - hole_inset, b[3] - hole_inset)
];

// ---------------------------------------------------------------- sensor eyes
// A funnel that reaches from the panel face down to just above a sensor.
// [points, gap, tip, bore_r, in_field]
//   points  one or two assembly XY centres (two makes an oblong eye)
//   gap     the board's gap
//   tip     height of the funnel's inner lip above the PCB
//   bore_r  radius of the opening at the lip
//   in_field  true if the eye sits inside an accent grille field
//
// BMV080: the lens is 3.0 mm above the PCB and wants 0.35 mm of clearance.
// Its sensing region is about 5 mm above the lens and has to be in free air,
// which is why the funnel opens at 45 degrees.
bmv_eye = [[bpos(air_board, 27.75, 6.1)], air_board[4], 3.4, 1.6, true];
// STHS34PF80 presence sensor, 80 degree field of view
presence_eye = [[bpos(cpu_board, 16.5, 28.02)], cpu_board[4], 2.5, 2.5, false];
// LTR-390UV and TSL2591 share one oblong window
light_eye = [[bpos(light_board, 13, 4.65), bpos(light_board, 10.85, 9.3)],
             light_board[4], 1.6, 1.8, false];
eyes = light_on ? [bmv_eye, presence_eye, light_eye] : [bmv_eye, presence_eye];

eye_lip = 0.6;
eye_wall = 1.2;
function eye_tip_z(e) = shell_d - e[1] + e[2];
function eye_face_r(e) = e[3] + total_d - eye_tip_z(e) - eye_lip;

// ---------------------------------------------------------------- layout
// Accent grille fields in cavity coordinates [x0, y0, x1, y1, centre_rib]
air_field = landscape ? [6, 3, 64, light_on ? 41 : in_h - 3.5, true]
                      : [3.5, 3, in_w - 3.5, 41, true];
cpu_field = !landscape ? [3.5, 46.5, 27, base_in_h - 3.5, false]
          : light_on ? [69, 43.5, in_w - 3.5, in_h - 3.5, false]
                     : [cpu_board[0] + 26.5, 20, in_w - 3.5, in_h - 3.5, false];
fields = [air_field, cpu_field];

// CPU status LED shines through the middle of the star
led_pos = bpos(cpu_board, 30.5, 3.4);
star_r = 7;

// Posts that take the shell screws, cavity coordinates
post_xy = [[3.8, 5], [in_w - 3.8, 5], [3.8, in_h - 5], [in_w - 3.8, in_h - 5]];

// USB-C: centre of the receptacle on the CPU board's KiCad right edge. It comes
// out of the right side, or the bottom when the board is turned.
usb_pos = bpos(cpu_board, cpu_board[2], 12.495);
usb_z = shell_d - cpu_board[4] + 1.6;

// Reset and boot buttons on the CPU board's KiCad left edge. They are reached
// through the left side, or the top when the board is turned.
button_pos = [bpos(cpu_board, 0, 10.75), bpos(cpu_board, 0, 22)];
button_pitch = 11.25 / 2;  // two vents per button spacing

// Wall-mount keyholes: distance between centres, and drop from the top edge
keyhole_spacing = landscape ? 80 : 40;
keyhole_drop = 20;

// Landscape only: a baffle on the panel, between the boards, keeps the CPU's
// warm air away from the gas sensors. A notch level with the top of the CPU
// board, open at the back, lets the Qwiic cable through.
baffle_t = 1.6;
baffle_d = 14;
baffle_x = cpu_board[0] - 2 - baffle_t;
cable_notch_w = 8;
cable_notch_y = cpu_board[1] + cpu_board[2] + 0.5;
cable_notch_floor = 2;  // height of baffle left at the panel

// ---------------------------------------------------------------- 2D helpers
module rrect(w, h, r) {
  translate([r, r]) offset(r = r) square([w - 2 * r, h - 2 * r]);
}

module outline() { rrect(out_w, out_h, corner_r); }

module slot2d(a, b, w) {
  hull() {
    translate(a) circle(d = w);
    translate(b) circle(d = w);
  }
}

module eye_face2d(e, grow = 0) {
  offset(r = grow) hull() for (p = e[0]) translate(p) circle(r = eye_face_r(e));
}

module field2d(f) {
  translate([wall + f[0], wall + f[1]]) rrect(f[2] - f[0], f[3] - f[1], 4);
}

// Four-point sparkle, taller than it is wide
module star2d(r) {
  w = r * 0.7;
  k = 0.7;  // narrower than the LED hole, so the four points are separate
  polygon([[0, r], [k, k], [w, 0], [k, -k], [0, -r], [-k, -k], [-w, 0], [-k, k]]);
}

// Everything the grille slots have to keep clear of
module slot_keepout2d() {
  for (e = eyes) eye_face2d(e, 2.8);
  for (b = boards) for (p = board_holes(b)) translate(p) circle(d = standoff_d + 2);
  for (p = post_xy) translate([wall + p[0], wall + p[1]]) circle(d = post_d + 2);
}

module field_slots2d(f) {
  m = 3;
  fh = f[3] - f[1];
  n = floor((fh - 2 * m - slot_w) / slot_pitch) + 1;
  y0 = wall + (f[1] + f[3]) / 2 - (n - 1) * slot_pitch / 2;
  xa = wall + f[0] + m + slot_w / 2;
  xb = wall + f[2] - m - slot_w / 2;
  xm = (xa + xb) / 2;
  difference() {
    for (i = [0 : n - 1]) slot2d([xa, y0 + i * slot_pitch], [xb, y0 + i * slot_pitch], slot_w);
    if (f[4]) translate([xm - 1.3, wall + f[1]]) square([2.6, fh]);
  }
}

module panel_slots2d() {
  difference() {
    for (f = fields) field_slots2d(f);
    slot_keepout2d();
  }
}

// The accent colour as seen on the panel face
module accent2d() {
  difference() {
    for (f = fields) field2d(f);
    for (e = eyes) if (e[4]) eye_face2d(e, 1.2);
  }
  for (e = eyes) if (!e[4]) difference() {
    eye_face2d(e, 3);
    eye_face2d(e, 1.2);
  }
  translate(led_pos) star2d(star_r);
}

// ---------------------------------------------------------------- eyes
module eye_void(e) {
  zt = eye_tip_z(e);
  hc = total_d - zt - eye_lip;
  hull() for (p = e[0]) translate([p[0], p[1], zt - eps])
    cylinder(h = eye_lip + 2 * eps, r = e[3]);
  hull() for (p = e[0]) translate([p[0], p[1], zt + eye_lip])
    cylinder(h = hc + eps, r1 = e[3], r2 = e[3] + hc + eps);
}

module eye_boss(e) {
  zt = eye_tip_z(e);
  h = shell_d - zt;
  hull() for (p = e[0]) translate([p[0], p[1], zt])
    cylinder(h = h, r1 = e[3] + eye_wall, r2 = e[3] + eye_wall + h);
}

// ---------------------------------------------------------------- panel
module panel_plate() {
  ch = 1;
  translate([0, 0, shell_d]) hull() {
    linear_extrude(panel_t - ch) outline();
    linear_extrude(panel_t) offset(delta = -ch) outline();
  }
}

module panel_lip() {
  lip_h = 3;
  translate([0, 0, shell_d - lip_h]) difference() {
    linear_extrude(lip_h + eps) difference() {
      offset(delta = -(wall + fit)) outline();
      offset(delta = -(wall + fit + 1.6)) outline();
    }
    // leave room for a USB-C plug's overmould
    if (landscape) translate([usb_pos[0] - 8, wall, -eps]) cube([16, 3, lip_h + 1]);
    else translate([out_w - wall - 3, usb_pos[1] - 8, -eps]) cube([3, 16, lip_h + 1]);
  }
}

module baffle() {
  translate([wall + baffle_x, wall, shell_d - baffle_d]) difference() {
    translate([0, 1, 0]) cube([baffle_t, in_h - 2, baffle_d + eps]);
    translate([-1, cable_notch_y, -1])
      cube([baffle_t + 2, cable_notch_w, baffle_d - cable_notch_floor + 1]);
  }
}

module panel_solid() {
  difference() {
    union() {
      panel_plate();
      panel_lip();
      for (e = eyes) eye_boss(e);
      for (b = boards) for (p = board_holes(b))
        translate([p[0], p[1], shell_d - b[4]]) cylinder(h = b[4] + eps, d = standoff_d);
      for (p = post_xy) translate([wall + p[0], wall + p[1], back_t + 0.2])
        cylinder(h = in_d - 0.2 + eps, d = post_d);
      if (landscape) baffle();
    }
    translate([0, 0, shell_d - eps]) linear_extrude(panel_t + 2 * eps) panel_slots2d();
    for (e = eyes) eye_void(e);
    // board screws, stopping 1.4 mm short of the face
    for (b = boards) for (p = board_holes(b))
      translate([p[0], p[1], shell_d - b[4] - eps]) cylinder(h = b[4] + 1, d = m2_tap);
    // shell screws
    for (p = post_xy) translate([wall + p[0], wall + p[1], back_t])
      cylinder(h = 9, d = m2_tap);
    // status LED
    translate([led_pos[0], led_pos[1], shell_d - eps]) cylinder(h = panel_t + 2 * eps, d = 2.2);
  }
}

module accent_slab() {
  translate([0, 0, total_d - inlay]) linear_extrude(inlay + eps) accent2d();
}

module panel_main() {
  difference() {
    panel_solid();
    accent_slab();
  }
}

module panel_accent() {
  intersection() {
    panel_solid();
    accent_slab();
  }
}

// ---------------------------------------------------------------- shell
module keyhole2d() {
  circle(d = 8);
  slot2d([0, 0], [0, 7], 4);
}

vent_z0 = back_t + 4;
vent_z1 = shell_d - 4;

// Slots through the top or bottom wall, at the given x centres
module edge_vents(xs, top, w) {
  for (x = xs) translate([x - w / 2, top ? out_h - wall - 1 : -1, vent_z0])
    cube([w, wall + 2, vent_z1 - vent_z0]);
}

module shell_vents() {
  // evenly spaced along the top and bottom
  nx = floor((out_w - 2 * corner_r - 4 - vent_w) / vent_pitch) + 1;
  even_x = [for (i = [0 : nx - 1]) out_w / 2 + (i - (nx - 1) / 2) * vent_pitch];

  // Clear of the USB-C plug, which is in the bottom wall in landscape
  edge_vents([for (x = even_x) if (!landscape || abs(x - usb_pos[0]) > 10) x], false, vent_w);

  // Clear of the top fins. In landscape two of the top vents line up with the
  // buttons, so they are spaced to suit.
  if (landscape) {
    edge_vents([for (i = [-20 : 20]) let (x = button_pos[1][0] + i * button_pitch)
      if (x > fin_clear_x[0] && x < fin_clear_x[1]) x], true, 3);
  } else {
    edge_vents([for (x = even_x) if (x > fin_clear_x[0] && x < fin_clear_x[1]) x], true, vent_w);
  }

  // Left wall. In portrait two of these line up with the buttons.
  left_y = landscape ? [for (y = [14 : 6 : out_h - 14]) y]
                     : [for (i = [-1 : 4]) button_pos[1][1] + i * button_pitch];
  for (y = left_y)
    translate([-1, y - 1.5, vent_z0]) cube([wall + 2, 3, vent_z1 - vent_z0]);
}

module usb_window() {
  if (landscape) translate([usb_pos[0], -1, usb_z]) rotate([-90, 0, 0])
    linear_extrude(wall + 2) offset(r = 2) square([9.5, 4], center = true);
  else translate([out_w - wall - 1, usb_pos[1], usb_z]) rotate([0, 90, 0])
    linear_extrude(wall + 2) offset(r = 2) square([4, 9.5], center = true);
}

module shell_back2d() {
  if (wall_mount) {
    // The back is against the wall, so vents there would do nothing.
    for (s = [-1, 1]) translate([out_w / 2 + s * keyhole_spacing / 2, out_h - keyhole_drop])
      keyhole2d();
  } else {
    // louvres, stopping short of the keyhole
    ny = floor((out_h - 44) / vent_pitch) + 1;
    for (i = [0 : ny - 1])
      slot2d([15, 12 + i * vent_pitch], [out_w - 15, 12 + i * vent_pitch], vent_w);
    translate([out_w / 2, out_h - keyhole_drop]) keyhole2d();
  }
}

module shell_main() {
  difference() {
    linear_extrude(shell_d, convexity = 4) outline();
    translate([0, 0, back_t]) linear_extrude(shell_d, convexity = 4) offset(delta = -wall) outline();

    shell_vents();
    usb_window();
    translate([0, 0, -eps]) linear_extrude(back_t + 2 * eps) shell_back2d();

    // countersunk screw holes into the panel posts
    for (p = post_xy) translate([wall + p[0], wall + p[1], -eps]) {
      cylinder(h = back_t + 1, d = m2_clear);
      cylinder(h = 1.2, d1 = m2_head, d2 = m2_clear);
    }
  }
}

// Fins are full depth where they meet the body and thin to a blade at the tip,
// flush with the back, so the shell still prints on its back without supports.
fin_tip_t = 6;

module fin_solid(blade, root) {
  difference() {
    hull() {
      linear_extrude(fin_tip_t) polygon(blade);
      linear_extrude(shell_d) polygon(root);
    }
    translate([0, 0, -1]) linear_extrude(shell_d + 2) outline();
  }
}

// Desk: one leg, on the right. The foot sits 6 mm below the body.
module leg_fin() {
  fin_solid(
    [[out_w - 4, 52], [out_w + 13, 10], [out_w + 17, -6], [out_w + 6, -6], [out_w - 9, 2]],
    [[out_w - 4, 46], [out_w + 3, 10], [out_w + 7, -6], [out_w + 6, -6], [out_w - 9, 2]]);
}

// Wall mounts: a tail fin on the top edge, swept back to the left. x is the
// left end of its root, w the root's length and h its height.
module tail_fin(x, w, h) {
  t = out_h;
  fin_solid(
    [[x, t - 2], [x - h * 0.45, t + h], [x - h * 0.2, t + h], [x + w, t - 2]],
    [[x, t - 2], [x - h * 0.1, t + h * 0.3], [x + w * 0.5, t + h * 0.3], [x + w, t - 2]]);
}

// Vent centres on the top edge have to fall between these
fin_clear_x = !wall_mount ? [0, out_w]
            : landscape ? [54, out_w - 12]
                        : [36, out_w];

module shell_accent() {
  if (landscape) {
    tail_fin(12, 24, 28);
    tail_fin(37, 14, 16);
  } else if (wall_mount) {
    tail_fin(11, 23, 30);
  } else {
    leg_fin();
    translate([out_w, 0, 0]) mirror([1, 0, 0]) leg_fin();
  }
}

// ---------------------------------------------------------------- mock boards
module mock_board(b, parts) {
  z = shell_d - b[4];
  translate([wall + b[0], wall + b[1] + (b[5] ? b[2] : 0), z - 1.6]) rotate(b[5] ? -90 : 0) {
    color("#2E6B3A") difference() {
      cube([b[2], b[3], 1.6]);
      for (x = [hole_inset, b[2] - hole_inset]) for (y = [hole_inset, b[3] - hole_inset])
        translate([x, y, -1]) cylinder(h = 4, d = 2.2);
    }
    // parts: [kicad x, kicad y, size x, size y, height, colour]
    for (p = parts) color(p[5])
      translate([p[0] - p[2] / 2, b[3] - p[1] - p[3] / 2, 1.6]) cube([p[2], p[3], p[4]]);
  }
}

// Landscape only: the Qwiic cable from the air board's right-hand socket up and
// over to the CPU board's socket. 4 mm across, thicker than the real cable.
module mock_cable() {
  air_y = air_board[1] + air_board[3] - 21;
  cpu_x = cpu_board[0] + cpu_board[3] - 30.8;
  cross_y = cable_notch_y + cable_notch_w / 2;
  // cavity x and y, and depth below the panel
  path = [[50, air_y, 5], [60.5, air_y, 5], [60.5, cross_y, 5],
          [cpu_x, cross_y, 6], [cpu_x, cpu_board[1] + cpu_board[2] - 1, 6.5]];
  color("#333333") for (i = [0 : len(path) - 2]) hull() for (q = [path[i], path[i + 1]])
    translate([wall + q[0], wall + q[1], shell_d - q[2]]) sphere(d = 4);
}

module mock_boards() {
  if (landscape) mock_cable();
  mock_board(air_board, [
    [27.75, 6.1, 4.4, 3, 3, "#222222"],      // BMV080
    [18, 7.1, 16, 3, 0.4, "#222222"],        // BMV080 flex
    [17, 21.25, 12, 13, 5, "#B8B8B8"],       // SFA40
    [37, 18.85, 4, 3, 1.2, "#B8B8B8"],       // STCC4
    [39.6, 7.95, 2.5, 2.5, 0.9, "#222222"],  // SGP41
    [3.5, 21, 4.5, 6, 3, "#E8DCC0"],         // Qwiic
    [46.3, 21, 4.5, 6, 3, "#E8DCC0"]         // Qwiic
  ]);
  mock_board(cpu_board, [
    [20, 2.8, 13.2, 16.6, 2.4, "#B8B8B8"],   // ESP32-C3-MINI-1
    [36.5, 12.5, 7.4, 9, 3.2, "#B8B8B8"],    // USB-C
    [16.5, 28, 4.2, 3.2, 1, "#222222"],      // STHS34PF80
    [4.8, 10.75, 4, 6, 3.5, "#B8B8B8"],      // reset
    [4.8, 22, 4, 6, 3.5, "#B8B8B8"],         // boot
    [3.4, 30.8, 4.5, 6, 3, "#E8DCC0"],       // Qwiic
    [35.6, 25.3, 6.7, 3.5, 1.8, "#222222"]   // regulator
  ]);
  if (light_on) mock_board(light_board, [
    [13, 4.65, 2, 2, 0.7, "#222222"],        // LTR-390UV
    [10.85, 9.3, 2.4, 2, 0.7, "#222222"],    // TSL2591
    [3, 10, 4.5, 6, 3, "#E8DCC0"],           // Qwiic
    [22, 10, 4.5, 6, 3, "#E8DCC0"]           // Qwiic
  ]);
}

// ---------------------------------------------------------------- output
// Print orientation: the shell sits on its back, the panel lies face down
// beside it.
panel_print_x = 2 * out_w + 40;

module panel_print() {
  translate([panel_print_x, 0, total_d]) rotate([0, 180, 0]) children();
}

module shell_coloured() {
  color(main_colour) shell_main();
  color(accent_colour) shell_accent();
}

module panel_coloured() {
  color(main_colour) panel_main();
  color(accent_colour) panel_accent();
}

// The assembled views stand the case up the way it sits on a desk or a wall.
module stand() { rotate([90, 0, 0]) children(); }

if (part == "assembly") {
  stand() {
    shell_coloured();
    panel_coloured();
    if (show_boards) mock_boards();
  }
} else if (part == "exploded") {
  stand() {
    shell_coloured();
    translate([0, 0, 35]) mock_boards();
    translate([0, 0, 75]) panel_coloured();
  }
} else if (part == "print") {
  shell_coloured();
  panel_print() panel_coloured();
} else if (part == "shell_main") {
  shell_main();
} else if (part == "shell_accent") {
  shell_accent();
} else if (part == "panel_main") {
  panel_print() panel_main();
} else if (part == "panel_accent") {
  panel_print() panel_accent();
} else if (part == "interference") {
  // Anything rendered here is a collision. `make check` expects it empty.
  intersection() {
    union() { panel_solid(); shell_main(); shell_accent(); }
    mock_boards();
  }
  // The panel rests on the shell's rim. Back the shell off by a hair, or older
  // OpenSCAD versions report that contact as a zero-thickness collision.
  intersection() {
    panel_solid();
    translate([0, 0, -eps]) union() { shell_main(); shell_accent(); }
  }
} else {
  assert(false, str("unknown part: ", part));
}
