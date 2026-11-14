// MediWrist wristband casing, design 2: no donut board.
// Each module sits in its own pocket and the modules are wired point to point
// (hardware/README.md, "Design 2"). Three layers, skin side up:
//   base floor : MAX30102 in the sensor boss, GY-521 beside it
//   middle     : the LiPo, resting on both on foam tape
//   lid        : ESP32-C3 and TP4056 taped to the ceiling, parts facing down, USB-C
//                through the end walls
// The foam between the layers keeps a gentle, constant push on the sensor.
//
// Frame: X along the forearm (ESP32 USB at -X, TP4056 USB at +X), Y around the wrist,
// Z = 0 on the skin. The origin is the inside corner of the case.
//   PART = "base" | "lid" | "assembly" | "exploded" | "section" | "clash" | "info"
//   openscad -D 'PART="base"' -o stl/MediWrist_Case2_NoBoard_Base.stl mediwrist_band_case_direct.scad
//
// Module sizes are typical listings, NOT measured: measure yours and edit this block.

PART = "assembly";
$fn = 40;

// ---- modules ----
esp  = [22.5, 18, 1.0];       // ESP32-C3 Super Mini Plus PCB
esp_under = 3.2;              // tallest part on its component side (USB-C)
tp   = [28, 17, 1.0];         // TP4056 USB-C with protection
tp_under = 3.2;
gy   = [21, 16.4, 1.6];       // GY-521 MPU6050
gy_parts = 1.6;               // its parts above the PCB
mx   = [20.3, 15.2, 1.6];     // MAX30102 module PCB
mx_back = 1.0;                // parts on the MAX30102's back
chip = [5.6, 3.3, 1.55];      // MAX30102 package on its sensor side
batt = [40, 30, 6];           // 800 mAh LiPo: MEASURE YOURS (603040 assumed)

// ---- case ----
L = 44;  W = 37;              // inside, along the arm x around the wrist
floor_t = 1.6;
wall    = 2.0;
lid_t   = 1.6;
tape    = 0.3;                // double-sided tape holding the lid modules
foam    = 0.8;                // foam pads between the layers (compressed)
boss_h  = 1.5;                // sensor boss stands this far proud of the back
proud   = 0.1;
relief  = 0.8;
rim     = 1.2;

// ---- heights ----
face_z   = -boss_h - proud;
shelf_z  = face_z + chip[2];                      // sensor-side face of the MAX30102 PCB
gy_z     = floor_t + 0.5;                         // GY-521 on foam tape
layer1   = max(shelf_z + mx[2] + mx_back, gy_z + gy[2] + gy_parts);
batt_z   = layer1 + 0.7;                          // room for wires soldered on top
split_z  = batt_z + batt[2];                      // base walls end at the battery top
ceil_z   = split_z + foam + max(esp_under, tp_under) + max(esp[2], tp[2]) + tape;
total_h  = ceil_z + lid_t;

// ---- placements ----
mx_lo  = [1.0, (W - mx[1]) / 2];
mx_c   = mx_lo + [mx[0], mx[1]] / 2;               // sensor centre (chip assumed centred)
gy_lo  = [mx_lo[0] + mx[0] + 1.2, (W - gy[1]) / 2];
batt_lo = [(L - batt[0]) / 2, (W - batt[1]) / 2];
esp_lo = [0.7, 0.5];                              // USB-C flush with the inside wall
tp_lo  = [L - 0.5 - tp[0], W - 0.5 - tp[1]];
esp_usb_z = ceil_z - tape - esp[2] - esp_under / 2;
tp_usb_z  = ceil_z - tape - tp[2] - tp_under / 2;

out_lo = [-wall, -wall];
out_hi = [L + wall, W + wall];
out_c  = (out_lo + out_hi) / 2;
lobe   = 2.2;                                     // screw centres sit out in corner lobes
screws = [[-lobe, -lobe], [L + lobe, -lobe], [-lobe, W + lobe], [L + lobe, W + lobe]];

strap_w = 22;  ear_t = 2.5;  bar_d = 1.6;  bar_off = 3.0;  bar_z = 4.0;

// ================= helpers =================
module rbox(lo, hi, r, z0, z1) {
    hull() for (x = [lo[0]+r, hi[0]-r], y = [lo[1]+r, hi[1]-r])
        translate([x, y, z0]) cylinder(r=r, h=z1-z0);
}
module box(lo, hi, z0, z1) translate([lo[0], lo[1], z0]) cube([hi[0]-lo[0], hi[1]-lo[1], z1-z0]);
module ctr_box(c, s, z0, z1) box(c - s/2, c + s/2, z0, z1);

// ================= parts dummies =================
module max30102() { box(mx_lo, mx_lo + [mx[0], mx[1]], shelf_z, shelf_z + mx[2]);
                    box(mx_lo + [1, 1], mx_lo + [mx[0] - 1, mx[1] - 1], shelf_z + mx[2], shelf_z + mx[2] + mx_back);
                    ctr_box(mx_c, [chip[0], chip[1]], face_z, shelf_z); }
module gy521()    { box(gy_lo, gy_lo + [gy[0], gy[1]], gy_z, gy_z + gy[2]);
                    box(gy_lo + [1, 1], gy_lo + [gy[0] - 1, gy[1] - 1], gy_z + gy[2], gy_z + gy[2] + gy_parts); }
module battery()    box(batt_lo, batt_lo + [batt[0], batt[1]], batt_z, batt_z + batt[2]);
// Battery-level divider (hardware/README.md): the two 100 kOhm resistors end to end in heat-shrink,
// lying in the 3.5 mm channel between the battery and the +Y wall, beside the wire bundle.
module divider()  translate([12, (batt_lo[1] + batt[1] + W) / 2, batt_z + batt[2] / 2])
                      rotate([0, 90, 0]) cylinder(d=3.0, h=22);
module esp32() {
    pcb_top = ceil_z - tape;
    box(esp_lo, esp_lo + [esp[0], esp[1]], pcb_top - esp[2], pcb_top);
    box([esp_lo[0] - 0.6, esp_lo[1] + esp[1]/2 - 4.5], [esp_lo[0] + 7.3, esp_lo[1] + esp[1]/2 + 4.5],
        pcb_top - esp[2] - esp_under, pcb_top - esp[2]);
}
module tp4056() {
    pcb_top = ceil_z - tape;
    box(tp_lo, tp_lo + [tp[0], tp[1]], pcb_top - tp[2], pcb_top);
    box([tp_lo[0] + tp[0] - 7.3, tp_lo[1] + tp[1]/2 - 4.5], [tp_lo[0] + tp[0] + 0.4, tp_lo[1] + tp[1]/2 + 4.5],
        pcb_top - tp[2] - tp_under, pcb_top - tp[2]);
}

// ================= case =================
module shell_outer(z0, z1, ch_bot=0, ch_top=0) {
    hull() {
        rbox(out_lo + [ch_bot, ch_bot], out_hi - [ch_bot, ch_bot], 4 - ch_bot, z0, z0 + 0.01);
        rbox(out_lo, out_hi, 4, z0 + ch_bot, z1 - ch_top);
        rbox(out_lo + [ch_top, ch_top], out_hi - [ch_top, ch_top], 4 - ch_top, z1 - 0.01, z1);
    }
    for (s = screws) hull() {
        translate([s[0], s[1], z0 + ch_bot]) cylinder(d=6.4, h=z1 - z0 - ch_bot - ch_top);
        translate([s[0], s[1], z0]) cylinder(d=6.4 - 2*ch_bot, h=z1 - z0);
        if (ch_top > 0) translate([s[0], s[1], z1 - 0.01]) cylinder(d=6.4 - 2*ch_top, h=0.01);
    }
}

module ports() {
    translate([out_lo[0] - 1, esp_lo[1] + esp[1]/2, esp_usb_z]) rotate([0, 90, 0]) {
        hull() for (s = [-1, 1]) translate([0, s*(9.4 - 3.6)/2, 0]) cylinder(d=3.6, h=wall + 2);
        hull() for (s = [-1, 1]) translate([0, s*(12.6 - 7)/2, 0]) cylinder(d=7, h=1 + wall - 0.8);
    }
    translate([L - 0.5, tp_lo[1] + tp[1]/2, tp_usb_z]) rotate([0, 90, 0]) {
        hull() for (s = [-1, 1]) translate([0, s*(9.4 - 3.6)/2, 0]) cylinder(d=3.6, h=wall + 2);
        translate([0, 0, 0.5 + 0.8]) hull() for (s = [-1, 1]) translate([0, s*(12.6 - 7)/2, 0]) cylinder(d=7, h=wall);
    }
}

module lugs() {
    for (s = [-1, 1]) for (e = [-1, 1]) {
        yw = s < 0 ? out_lo[1] : out_hi[1];
        x  = out_c[0] + e*(strap_w/2 + ear_t/2 + 0.3);
        difference() {
            hull() {
                translate([x - ear_t/2, s > 0 ? yw - 2 : yw, 0.6]) cube([ear_t, 2, min(split_z, 9) - 1.2]);
                translate([x, yw + s*bar_off, bar_z]) rotate([0, 90, 0]) cylinder(d=5, h=ear_t, center=true);
            }
            translate([x, yw + s*bar_off, bar_z]) rotate([0, 90, 0]) cylinder(d=bar_d + 0.2, h=ear_t + 2, center=true);
        }
    }
}

module sensor_boss() {
    s = [mx[0] + 5, mx[1] + 5];
    hull() {
        rbox(mx_c - s/2 + [1, 1], mx_c + s/2 - [1, 1], 2.5, -boss_h, -boss_h + 0.01);
        rbox(mx_c - s/2, mx_c + s/2, 3.5, -boss_h + 1, 0.01);
    }
}

module base() {
    difference() {
        union() {
            shell_outer(0, split_z, ch_bot=1.0);
            sensor_boss();
            lugs();
        }
        rbox([0, 0], [L, W], 1.0, floor_t, split_z + 0.01);
        // MAX30102: PCB on a rim, chip through the window. The header edge (+X, toward the
        // GY-521) has no rim, so the solder joints there don't rock it.
        box(mx_lo - [0.3, 0.3], mx_lo + [mx[0] + 0.3, mx[1] + 0.3], shelf_z, floor_t + 0.01);
        box(mx_lo + [rim, rim], mx_lo + [mx[0] + 0.3, mx[1] - rim], shelf_z - relief, shelf_z + 0.01);
        ctr_box(mx_c, [chip[0] + 0.6, chip[1] + 0.6], -boss_h - 1, shelf_z);
        // M2 x 16 countersunk from the back, up into the lid's corner lobes
        for (s = screws) translate([s[0], s[1], -0.01]) {
            cylinder(d=2.4, h=split_z + 1);
            cylinder(d1=4.2, d2=2.4, h=0.9);
        }
        ports();
    }
    // a low frame locates the GY-521 on the floor
    difference() {
        box(gy_lo - [0.9, 0.9], gy_lo + [gy[0] + 0.9, gy[1] + 0.9], floor_t - 0.01, floor_t + 1.6);
        box(gy_lo - [0.3, 0.3], gy_lo + [gy[0] + 0.3, gy[1] + 0.3], floor_t - 1, floor_t + 2);
        // gaps in the frame for the wires off its header (the -Y edge) and to the MAX30102
        box(gy_lo + [1.5, -2], gy_lo + [gy[0] - 1.5, 0.5], floor_t - 1, floor_t + 2);
        box(gy_lo + [-2, 3], gy_lo + [0.5, gy[1] - 3], floor_t - 1, floor_t + 2);
    }
}

module lid() {
    difference() {
        shell_outer(split_z, total_h, ch_top=1.5);
        rbox([0, 0], [L, W], 1.0, split_z - 0.01, ceil_z);
        ports();
        for (s = screws) translate([s[0], s[1], split_z - 0.01]) cylinder(d=1.6, h=8);
    }
    // ribs hanging from the ceiling locate the two boards, so their USB-C ports meet the wall holes
    rib = 2.5;
    box([esp_lo[0] + esp[0] + 0.3, esp_lo[1]], [esp_lo[0] + esp[0] + 1.3, esp_lo[1] + esp[1]], ceil_z - rib, ceil_z + 0.01);
    box([tp_lo[0] - 1.3, tp_lo[1]], [tp_lo[0] - 0.3, tp_lo[1] + tp[1]], ceil_z - rib, ceil_z + 0.01);
    box([1, esp_lo[1] + esp[1] + 0.1], [L - 1, tp_lo[1] - 0.1], ceil_z - rib, ceil_z + 0.01);
}

module electronics_color() {
    color("#37474F") esp32();
    color("#1565C0") tp4056();
    color("#6A1B9A") gy521();
    color("#B71C1C") max30102();
    color("#9E9E9E") battery();
    color("#E65100") divider();
}

if (PART == "base") base();
else if (PART == "lid") translate([0, 0, total_h]) rotate([180, 0, 0]) lid();   // printed top-down
else if (PART == "assembly") { color("#08778B") base(); color("#0F1C1F", 0.35) lid(); electronics_color(); }
else if (PART == "exploded") {
    color("#08778B") base(); electronics_color();
    color("#0F1C1F") translate([0, 0, 20]) lid();
}
else if (PART == "section") difference() {
    union() { color("#08778B") base(); color("#0F1C1F") lid(); electronics_color(); }
    translate([out_lo[0] - 10, mx_c[1], -10]) cube([100, 50, 60]);
}
else if (PART == "clash") intersection() {
    union() { base(); lid(); }
    union() { esp32(); tp4056(); gy521(); battery(); divider(); translate([0, 0, 0.05]) max30102(); }
}
else if (PART == "info") echo(total_h=total_h, with_boss=total_h + boss_h, outer=out_hi - out_lo,
                              split_z=split_z, ceil_z=ceil_z, layer1=layer1, mx_c=mx_c);
