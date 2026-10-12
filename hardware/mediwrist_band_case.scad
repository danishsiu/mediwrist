// MediWrist wristband casing (parametric, all units mm).
// ASSUMED dimensions: replace with your real board/battery sizes, then re-render.
//   openscad -D 'PART="base"' -o base.stl mediwrist_band_case.scad
// PART: "base" (skin side), "lid" (top), "assembly" (both, for preview), "section" (cut-away preview)

PART = "assembly";
$fn = 48;

// ---- electronics (assumed) ----
pcb      = [36, 26, 1.6];   // main board
pcb_top  = 3.5;             // tallest part above the board (MCU module, button)
batt     = [30, 20, 3.5];   // LiPo
sensor_d = 9;               // MAX30102 optical window diameter
sensor_off = 0;             // sensor offset along length

// ---- shell ----
wall     = 1.8;
clr      = 0.4;             // fit clearance around parts
inner    = [pcb[0]+2*clr, pcb[1]+2*clr];
base_h   = 2.2 + batt[2] + 0.6;       // floor + battery bay
lid_h    = pcb[2] + pcb_top + 1.0 + wall;
outer    = [inner[0]+2*wall, inner[1]+2*wall];
corner   = 7;

// ---- strap ----
strap_w  = 20;              // strap width between lugs
lug_t    = 3.0;
bar_d    = 1.6;             // spring bar diameter
lug_len  = 6;

// ---- ports ----
usbc     = [9.2, 3.4];      // USB-C cut-out
usbc_z   = 4.5;             // height above base floor
btn_d    = 4;

module rrect(s, r, h) {
    hull() for (x=[-1,1], y=[-1,1])
        translate([x*(s[0]/2-r), y*(s[1]/2-r), 0]) cylinder(r=r, h=h);
}

module lugs(h) {
    for (s=[-1,1]) difference() {
        translate([s*(outer[0]/2 + lug_len/2 - 2), 0, 0])
            hull() {
                translate([0,  strap_w/2 + lug_t/2, 0]) cylinder(d=lug_t*2.2, h=h*0.8);
                translate([0, -strap_w/2 - lug_t/2, 0]) cylinder(d=lug_t*2.2, h=h*0.8);
                translate([-lug_len/2, 0, 0]) cube([1,1,1]);
            }
    }
}

module lug_pair(h) {
    for (s=[-1,1]) {
        // two ears per end, strap sits between them
        for (y=[-1,1]) difference() {
            hull() {
                translate([s*(outer[0]/2 - 2), y*(strap_w/2 + lug_t/2), 0])
                    cube([4, lug_t, h], center=false);
                translate([s*(outer[0]/2 + lug_len - 1.5), y*(strap_w/2 + lug_t/2) + lug_t/2*0, h*0.5])
                    rotate([90,0,0]) cylinder(d=h*0.9, h=lug_t, center=true);
            }
        }
    }
}

module spring_bar_holes(h) {
    for (s=[-1,1])
        translate([s*(outer[0]/2 + lug_len - 1.5), 0, h*0.5])
            rotate([90,0,0]) cylinder(d=bar_d, h=strap_w + 2*lug_t + 2, center=true);
}

module base() {
    difference() {
        union() {
            rrect(outer, corner, base_h);
            // skin-side sensor dome (slightly convex so it contacts the wrist)
            translate([sensor_off, 0, -1.2]) cylinder(d=sensor_d+5, h=1.3);
            translate([0,0,0]) lug_pair(base_h);
        }
        // battery + board cavity
        translate([0,0,2.2]) rrect([inner[0], inner[1]], corner-wall, base_h);
        // optical window (glass/clear resin insert goes here)
        translate([sensor_off, 0, -1.4]) cylinder(d=sensor_d, h=4);
        // sensor LED shroud step so the window can hold a 0.6mm lens
        translate([sensor_off, 0, 1.0]) cylinder(d=sensor_d+1.6, h=2);
        // USB-C on the right end
        translate([outer[0]/2 - wall - 1, -usbc[0]/2, usbc_z])
            cube([wall+2, usbc[0], usbc[1]]);
        spring_bar_holes(base_h);
    }
    // screw posts (4x M1.6 self-tapping)
    for (x=[-1,1], y=[-1,1])
        translate([x*(inner[0]/2 - 2.5), y*(inner[1]/2 - 2.5), 2.2])
            difference() {
                cylinder(d=4.4, h=base_h-2.2);
                translate([0,0,0.5]) cylinder(d=1.4, h=base_h);
            }
    // board support ledge
}

module lid() {
    difference() {
        union() {
            rrect(outer, corner, lid_h);
        }
        // hollow underside
        translate([0,0,-0.01]) rrect(inner, corner-wall, lid_h-wall);
        // screw clearance and heads
        for (x=[-1,1], y=[-1,1])
            translate([x*(inner[0]/2 - 2.5), y*(inner[1]/2 - 2.5), -0.1])
                cylinder(d=1.9, h=lid_h+1);
        // power button on the side
        translate([0, outer[1]/2 - wall - 1, lid_h/2])
            rotate([-90,0,0]) cylinder(d=btn_d, h=wall+2);
        // status LED window
        translate([-8, 0, lid_h-wall-0.1]) cylinder(d=2, h=wall+1);
    }
}

if (PART == "base") base();
else if (PART == "lid") translate([0,0,lid_h]) rotate([180,0,0]) lid();   // printed upside down, flat on bed
else if (PART == "assembly") { color("#08778B") base(); color("#0F1C1F", 0.9) translate([0,0,base_h]) lid(); }
else if (PART == "section") difference() {
    union(){ color("#08778B") base(); color("#0F1C1F") translate([0,0,base_h]) lid(); }
    translate([-100,0,-10]) cube([200,100,100]);
}
