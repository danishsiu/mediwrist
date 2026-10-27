// MediWrist wristband casing, built around the stripboard plan in WIRING.md.
// All units mm. Frame: the perfboard's corner is the origin, X runs along the forearm
// (ESP32 USB at -X, TP4056 USB at +X), Y runs around the wrist (strap direction),
// Z = 0 is the case back that rests on the skin.
//
//   PART = "base" | "lid" | "assembly" | "exploded" | "section" | "clash"
//   openscad -D 'PART="base"' -o stl/MediWrist_Case1_DonutBoard_Base.stl mediwrist_band_case.scad
//   "clash" renders where any part overlaps the case; it must come out empty.
//
// Module sizes are typical listings for the parts on the order, NOT measured.
// Measure yours with a caliper and change the numbers in this block first.

PART = "assembly";
$fn = 40;

// ---- the half donut board (5x7 cm cut across the 70 mm side) ----
BL = 50;  BW = 35;  BT = 1.6;
P  = 2.54;
HX0 = (BL - 17*P)/2;          // column 1 (18 columns)
HY0 = 1.27;                   // row 1 sits by the cut edge (-Y); rows are centred on the 70 mm side,
                              // so the cut edge keeps 1.27 mm and the factory edge (+Y) 5.79 mm
function hole(c, r) = [HX0 + (c-1)*P, HY0 + (r-1)*P];
corner_clip = 6;              // snip each board corner diagonally, 6 mm along each edge

// ---- modules ----
esp  = [22.5, 18, 1.0];       // ESP32-C3 Super Mini Plus PCB
esp_gap = 1.0;                // soldered on its pins, plastic spacer slid off
esp_top = 3.2;                // USB-C receptacle height on its PCB
tp   = [28, 17, 1.0];         // TP4056 USB-C with protection
tp_tape = 0.5;                // foam tape under it
gy   = [21, 16.4, 1.6];       // GY-521 MPU6050
gy_drop = 4.2;                // board underside to the GY-521's lowest part
mx   = [20.3, 15.2, 1.6];     // MAX30102 module PCB
chip = [5.6, 3.3, 1.55];      // MAX30102 package on its sensor side
batt = [40, 30, 6];           // 800 mAh LiPo: MEASURE YOURS (603040 assumed)

// ---- case ----
floor_t = 1.6;
wall    = 2.0;
clr     = 0.3;                // board in its pocket
lid_t   = 1.6;
foam    = 0.5;                // pad over the battery
boss_h  = 1.5;                // sensor boss stands this far proud of the back
proud   = 0.1;                // sensor face stands this far proud of the boss
relief  = 0.8;                // clearance for passives on the sensor side
rim     = 1.2;                // shelf the MAX30102 PCB sits on

// ---- derived heights ----
board_z   = floor_t + gy_drop + 0.4;           // underside of the board
board_top = board_z + BT;                      // split line between base and lid
top_h     = esp_gap + esp[2] + esp_top;        // tallest part on the top side
batt_z    = board_top + top_h + 0.5;
total_h   = batt_z + batt[2] + foam + lid_t;
face_z    = -boss_h - proud;                   // sensor face
shelf_z   = face_z + chip[2];                  // sensor-side face of the MAX30102 PCB

// ---- placements (board frame) ----
esp_pins_c = [1, 8];          // ESP32 pin rows on rows 3 and 9, columns 1..8
esp_y  = (hole(1,3)[1] + hole(1,9)[1]) / 2;
esp_x0 = (hole(1,1)[0] + hole(8,1)[0]) / 2 - esp[0]/2;
tp_x0  = esp_x0 + esp[0] + 0.4;
tp_y   = 15.5;                                  // clear of the row-11 header joints
gy_x   = (hole(1,11)[0] + hole(8,11)[0]) / 2;  // GY-521 header on row 11, columns 1..8
gy_y1  = hole(1,11)[1] + 1.3;                  // header sits 1.3 mm in from its edge
mx_x   = hole(14,11)[0];                       // MAX30102 header on row 11, columns 11..17
mx_y1  = hole(1,11)[1] + 1.3;
mx_c   = [mx_x, mx_y1 - mx[1]/2];              // sensor centre (chip assumed centred)

cav_lo = [-0.5, -0.5];                         // lid cavity (room for the TP4056's USB overhang)
cav_hi = [max(BL, tp_x0 + tp[0]) + 0.5, BW + 0.5];
out_lo = cav_lo - [wall, wall];
out_hi = cav_hi + [wall, wall];
out_c  = (out_lo + out_hi) / 2;
post_in = 1.2;                                 // post centre, in from each board corner
posts  = [[post_in, post_in], [BL-post_in, post_in], [post_in, BW-post_in], [BL-post_in, BW-post_in]];

// ---- strap ----
strap_w = 22;  ear_t = 2.5;  bar_d = 1.6;  bar_off = 3.0;  bar_z = 4.0;

// ================= helpers =================
module rbox(lo, hi, r, z0, z1) {
    hull() for (x = [lo[0]+r, hi[0]-r], y = [lo[1]+r, hi[1]-r])
        translate([x, y, z0]) cylinder(r=r, h=z1-z0);
}
module box(lo, hi, z0, z1) translate([lo[0], lo[1], z0]) cube([hi[0]-lo[0], hi[1]-lo[1], z1-z0]);
module ctr_box(c, s, z0, z1) box(c - s/2, c + s/2, z0, z1);

module board_outline(grow=0) {
    k = corner_clip;
    offset(delta=grow) polygon([[k,0],[BL-k,0],[BL,k],[BL,BW-k],[BL-k,BW],[k,BW],[0,BW-k],[0,k]]);
}

// ================= parts dummies =================
module esp32()   { box([esp_x0, esp_y-esp[1]/2], [esp_x0+esp[0], esp_y+esp[1]/2], board_top+esp_gap, board_top+esp_gap+esp[2]);
                   box([esp_x0-0.6, esp_y-4.5], [esp_x0+7.3, esp_y+4.5], board_top+esp_gap+esp[2], board_top+top_h); }
module tp4056()  { box([tp_x0, tp_y-tp[1]/2], [tp_x0+tp[0], tp_y+tp[1]/2], board_top+tp_tape, board_top+tp_tape+tp[2]);
                   box([tp_x0+tp[0]-7.3, tp_y-4.5], [tp_x0+tp[0]+0.4, tp_y+4.5], board_top+tp_tape+tp[2], board_top+tp_tape+tp[2]+3.2); }
module gy521()   box([gy_x-gy[0]/2, gy_y1-gy[1]], [gy_x+gy[0]/2, gy_y1], board_z-gy_drop, board_z-1.0);
module max30102(){ box([mx_x-mx[0]/2, mx_y1-mx[1]], [mx_x+mx[0]/2, mx_y1], shelf_z, shelf_z+mx[2]);
                   ctr_box(mx_c, [chip[0], chip[1]], face_z, shelf_z); }
module battery() ctr_box([BL/2, BW/2], [batt[0], batt[1]], batt_z, batt_z+batt[2]);
module board()   translate([0,0,board_z]) linear_extrude(BT) board_outline();
// Battery-level divider (hardware/README.md): two 1/4 W 100 kOhm resistors lying flat in row 2
// by the cut edge, under the battery and clear of the lid rib; R2 in columns 9-13, R1 in 14-18.
// The optional 100 nF capacitor lies under the board across R2's holes.
res = [6.3, 2.4];             // resistor body length, diameter
module divider() {
    for (c = [[9, 13], [14, 18]]) {
        a = hole(c[0], 2);  b = hole(c[1], 2);
        translate([(a[0] + b[0]) / 2, a[1], board_top + res[1] / 2])
            rotate([0, 90, 0]) cylinder(d=res[1], h=res[0], center=true);
    }
    cx = (hole(9, 2)[0] + hole(13, 2)[0]) / 2;
    box([cx - 2.5, hole(1, 2)[1] - 1.5], [cx + 2.5, hole(1, 2)[1] + 1.5], board_z - 3.0, board_z);
}
module parts()   { board(); esp32(); tp4056(); gy521(); max30102(); battery(); divider(); }

// ================= case =================
module shell_outer(z0, z1, ch_bot=0, ch_top=0) {
    hull() {
        rbox(out_lo + [ch_bot,ch_bot], out_hi - [ch_bot,ch_bot], 4-ch_bot, z0, z0+0.01);
        rbox(out_lo, out_hi, 4, z0+ch_bot, z1-ch_top);
        rbox(out_lo + [ch_top,ch_top], out_hi - [ch_top,ch_top], 4-ch_top, z1-0.01, z1);
    }
}

// cut-outs that cross the split line live in both halves
module ports() {
    // ESP32 USB-C (flashing), thin wall locally so the plug seats
    translate([out_lo[0]-1, esp_y, board_top+esp_gap+esp[2]+1.6]) rotate([0,90,0]) {
        hull() for (s=[-1,1]) translate([0, s*(9.4-3.6)/2, 0]) cylinder(d=3.6, h=wall+2);
        hull() for (s=[-1,1]) translate([0, s*(12.6-7)/2, 0]) cylinder(d=7, h=1+wall-0.8);
    }
    // TP4056 USB-C (charging)
    translate([cav_hi[0]-0.5, tp_y, board_top+tp_tape+tp[2]+1.6]) rotate([0,90,0]) {
        hull() for (s=[-1,1]) translate([0, s*(9.4-3.6)/2, 0]) cylinder(d=3.6, h=wall+2);
        translate([0,0,0.5+0.8]) hull() for (s=[-1,1]) translate([0, s*(12.6-7)/2, 0]) cylinder(d=7, h=wall);
    }
}

module lugs() {
    for (s=[-1,1]) for (e=[-1,1]) {
        yw = s < 0 ? out_lo[1] : out_hi[1];
        x  = out_c[0] + e*(strap_w/2 + ear_t/2 + 0.3);
        difference() {
            hull() {
                translate([x-ear_t/2, s > 0 ? yw-2 : yw, 0.6]) cube([ear_t, 2, board_top-1.2]);
                translate([x, yw + s*bar_off, bar_z]) rotate([0,90,0]) cylinder(d=5, h=ear_t, center=true);
            }
            translate([x, yw + s*bar_off, bar_z]) rotate([0,90,0]) cylinder(d=bar_d+0.2, h=ear_t+2, center=true);
        }
    }
}

module sensor_boss() {
    s = [mx[0]+5, mx[1]+5];
    hull() {
        rbox(mx_c - s/2 + [1,1], mx_c + s/2 - [1,1], 2.5, -boss_h, -boss_h+0.01);
        rbox(mx_c - s/2, mx_c + s/2, 3.5, -boss_h+1, 0.01);
    }
}

module base() {
    difference() {
        union() {
            shell_outer(0, board_top, ch_bot=1.0);
            sensor_boss();
            lugs();
        }
        // under-board space, leaving a ledge for the board
        box([1.2, 1.2], [BL-1.2, BW-1.2], floor_t, board_z+0.01);
        // board pocket: locates the board in X and Y
        translate([0,0,board_z]) linear_extrude(BT+0.01) board_outline(clr);
        // MAX30102 pocket: the sensor PCB sits on a rim, its chip pokes through to the skin
        box([mx_x-mx[0]/2-0.3, mx_y1-mx[1]-0.3], [mx_x+mx[0]/2+0.3, mx_y1+0.3], shelf_z, floor_t+0.01);
        box([mx_x-mx[0]/2+rim, mx_y1-mx[1]+rim], [mx_x+mx[0]/2-rim, mx_y1+0.3], shelf_z-relief, shelf_z+0.01);
        ctr_box(mx_c, [chip[0]+0.6, chip[1]+0.6], -boss_h-1, shelf_z);
        // screws from the back: M2 x 12 countersunk
        for (p = posts) translate([p[0], p[1], -0.01]) {
            cylinder(d=2.4, h=board_top+1);
            cylinder(d1=4.2, d2=2.4, h=0.9);
        }
        ports();
    }
    // corner posts (the board's snipped corners clear them)
    for (p = posts) translate([p[0], p[1], floor_t-0.01]) difference() {
        cylinder(d=4.4, h=board_top-floor_t);
        translate([0,0,-1]) cylinder(d=2.4, h=board_top+2);
    }
}

module lid() {
    difference() {
        shell_outer(board_top, total_h, ch_top=1.5);
        rbox(cav_lo, cav_hi, 1.0, board_top-0.01, total_h-lid_t);
        ports();
        for (p = posts) translate([p[0], p[1], board_top-0.01]) cylinder(d=1.6, h=8);
    }
    for (p = posts) translate([p[0], p[1], board_top]) difference() {
        cylinder(d=4.4, h=total_h-lid_t-board_top+0.01);
        translate([0,0,-0.01]) cylinder(d=1.6, h=8);
    }
    // ribs press the board's long edges down onto the base ledge
    box([6, cav_lo[1]], [BL-6, 1.2], board_top, board_top+1.5);
    box([6, BW-1.2], [BL-6, cav_hi[1]], board_top, board_top+1.5);
}

module electronics_color() {
    color("#2E7D32") board();
    color("#37474F") esp32();
    color("#1565C0") tp4056();
    color("#6A1B9A") gy521();
    color("#B71C1C") max30102();
    color("#9E9E9E") battery();
    color("#E65100") divider();
}

if (PART == "base") base();
else if (PART == "lid") translate([0,0,total_h]) rotate([180,0,0]) lid();   // printed top-down
else if (PART == "assembly") { color("#08778B") base(); color("#0F1C1F", 0.35) lid(); electronics_color(); }
else if (PART == "exploded") {
    color("#08778B") base(); electronics_color();
    color("#0F1C1F") translate([0,0,22]) lid();
}
else if (PART == "section") difference() {
    union() { color("#08778B") base(); color("#0F1C1F") lid(); electronics_color(); }
    translate([out_lo[0]-10, mx_c[1], -10]) cube([100, 50, 60]);
}
else if (PART == "clash") intersection() {
    union() { base(); lid(); }
    union() {
        esp32(); tp4056(); gy521(); battery(); divider();
        translate([0,0,0.05]) max30102();     // it rests on its rim: lift it off the contact face
        translate([0,0,board_z+0.05]) linear_extrude(BT-0.1) board_outline(-0.05);
    }
}
else if (PART == "info") echo(total_h=total_h, outer=out_hi-out_lo, board_top=board_top, face_z=face_z, mx_c=mx_c);
