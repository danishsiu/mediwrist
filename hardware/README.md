# MediWrist wristband: circuit, board and case

A build plan for the parts on the Myduino order (INV S2601469). Everything mounts on **half of the
5×7 cm donut board**, cut across the 70 mm side: 50 × 35 mm, 18 × 12 holes. The case is a parametric
OpenSCAD model built around that board, with the pulse sensor held against the skin.

| File | What it is |
|---|---|
| `wiring.png` / `wiring.svg` | Soldering plan: top side, underside, wire list. Made by `wiring_diagram.py` |
| `mediwrist_band_case.scad` | The case. Edit the numbers at the top, then re-export |
| `base.stl`, `lid.stl` | The case, ready to slice (lid is already upside down for printing) |
| `exploded.png`, `section.png`, `back.png` | Renders: the stack, a cut through the sensor, the skin side |
| `wiring_check/wiring_check.ino` | Bench test: finds both sensors on I²C and prints live readings |
| `firmware/` | **The wristband firmware**: readings and falls to Firebase. Setup in `firmware/README.md` |

**Nothing here has been built or printed yet.** Module sizes and pin orders are typical listings for
these boards, not measurements of yours. Measure first (below).

## Parts

**Used from the kit:** ESP32-C3 Super Mini Plus · MAX30102 · GY-521 (MPU6050) · TP4056 with protection ·
3.7 V 800 mAh LiPo · half the donut board · multicore wire.

**Left out:** T-plugs, KF301 terminals, the stackable and female headers. They are all 8–15 mm tall, which
a wrist case can't take, so the battery is soldered straight to the TP4056.

**Buy before building (about RM 10):**
- **1N5817 (or 1N5819) Schottky diode.** This one is needed. Without it, plugging USB into the ESP32 pushes 5 V
  back through the TP4056's output into the battery.
- Thin double-sided foam tape and kapton tape.
- 4 × M2 × 12 mm countersunk screws.
- A 22 mm watch strap and spring bars (silicone or elastic holds the sensor on best).
- Optional: 2 × 100 kΩ resistors, for reading the battery level on GPIO0.

## Circuit

```
LiPo + ── TP4056 B+          TP4056 OUT+ ──►|── ESP32 5V        (1N5817, band toward the ESP32)
LiPo − ── TP4056 B−          TP4056 OUT− ────── GND

ESP32 3V3 ──── GY-521 VCC ──── MAX30102 VIN
ESP32 GND ──── GY-521 GND ──── MAX30102 GND
ESP32 GPIO4 ── GY-521 SDA ──── MAX30102 SDA        I²C: MPU6050 at 0x68, MAX30102 at 0x57
ESP32 GPIO3 ── GY-521 SCL ──── MAX30102 SCL
ESP32 GPIO1 ── GY-521 INT                          (optional: motion wake-up)
```

- **Two USB-C ports, two jobs.** You charge through the TP4056's port and flash through the ESP32's. The diode lets
  both be plugged in at once. The device has no off switch: a fall monitor that can be switched off by
  accident is worse than one that's always on.
- **Pins chosen to stay clear of trouble.** GPIO2, 8 and 9 are boot-strapping pins, and GPIO8 also drives the on-board LED. GPIO18/19 are the
  USB. GPIO3/4 sit next to 3V3 and GND, so the I²C wires are short.
- **One set of pull-ups.** The GY-521 already has 3.3 V pull-ups on SDA/SCL. Many purple MAX30102 boards pull up to
  1.8 V instead; if yours has a 1.8V/3.3V jumper on the back, set it to 3.3V.
- **Charge current.** The TP4056 charges at 1 A, which is 1.25C for this battery. If the battery says 0.5C,
  swap the TP4056's 1.2 kΩ R_PROG resistor for 2 kΩ (about 580 mA).
- **Firmware pins:** `SDA 4`, `SCL 3`, `IMU_INT 1` (wired but unused: the firmware polls), battery ADC `0` (only with the divider).

## Board layout

![wiring](wiring.png)

- **Top side:** the ESP32 is at one end, with its USB-C at the board edge and its pin rows in rows 3 and 9, columns 1–8.
  The TP4056 is taped at the other end with its USB-C overhanging the edge by about 2 mm. That's on purpose: the case wall meets it there.
- **Underside:** the GY-521 hangs under the ESP32 on its header (row 11, columns 1–8). The MAX30102 hangs under
  the TP4056 (row 11, columns 11–17), sensor down. The wires run on top, in the strip by the factory edge.

## Build order

1. **Measure.** Use a caliper on the ESP32, TP4056, GY-521, MAX30102 and the battery. If anything differs from the block at
   the top of the `.scad` file by more than 0.5 mm, change it there and re-export (commands below).
2. **Print the case first.** The base is also the jig that sets the sensor height. PETG or PLA, 0.2 mm layers, 3 walls.
   Print the base **in black or another dark colour**: stray light through the case wall swamps the pulse signal.
   Print it back-down, with supports from the build plate under the back (the sensor boss stands 1.5 mm
   proud). The lid prints flat on its top, with no supports.
3. **Cut the board.** Score both faces along the gap between hole rows 12 and 13, snap it, and file the edge.
   Snip each corner off diagonally, 6 mm along each edge (one hole). The case's screw posts sit there.
   Keep the cut edge as "row 1".
4. **ESP32.** Solder its two header strips into the module. Slide the black plastic off the pins, then
   seat it in rows 3 and 9, columns 1–8, with a 1 mm shim (a piece of card) under it. Solder from below and
   trim the tails flush. Its USB-C must face the end of the board.
5. **GY-521.** Solder its header so the parts face *away* from the perfboard, then slide the plastic off. Put it
   through row 11, columns 1–8, from **below**, 1 mm off the board, with INT at column 1 and VCC at column 8.
   Solder on top.
6. **MAX30102.** Solder its 7-pin header with the plastic on the plain side and the joints on the sensor side.
   Trim them flush, because the sensor side sits flat on the case's rim. Don't solder it to the board yet.
7. **Set the sensor height in the case.** Drop the MAX30102 into the base's pocket, sensor through the window.
   Lower the board onto the ledge so the MAX30102's pins come up through row 11, columns 11–17. Solder
   those 7 joints from above with the board in place. The sensor is now exactly flush with the boss.
   Lift the board out.
8. **TP4056.** Tape it at the far end, USB-C over the edge, pads toward the ESP32.
9. **Wires**, following the wire list. Solder onto the pin tops, using the kit's colours. Put the diode on the TP4056
   (kapton under it), with its anode on OUT+ and its band toward the ESP32.
10. **Test** with `wiring_check.ino`, USB on the ESP32 and no battery yet. Both sensors should report OK.
    A finger on the MAX30102 should push IR above 50 000.
    Then flash `firmware/mediwrist_band` (see `firmware/README.md`).
11. **Battery last.** Put kapton over the ESP32 and TP4056, then tape the battery on top. Solder red to B+ and
    black to B−. Check twice: a reversed LiPo destroys the TP4056.
12. **Close.** Fit the board on its ledge, then the lid (its ribs clamp the board down). Fit four M2 × 12 screws from the back.

## How the sensor keeps skin contact

- **Raised sensor boss.** The MAX30102 sits on a rim inside a 1.5 mm boss on the back. Its face stands 0.1 mm proud of the boss,
  so it's the first thing that touches the wrist.
- **Located from the case.** The module is located by the case, not the board. Step 7 sets its height in the
  pocket, so it can't sit high or tilt.
- **The board can't move.** It is clamped between the base's ledge and the lid's ribs, so pressing on the case
  pushes the sensor into the skin rather than flexing it away.
- **Low strap bars.** The spring bars sit low, 4 mm above the skin, so strap tension pulls the case flat onto
  the wrist rather than rocking it.
- **Sealing (optional).** A thin coat of clear UV resin over the sensor face waterproofs it without blocking the light.

## The case

- **Size:** about 57 × 40 mm (51 mm across the strap lugs) and 23 mm tall including the boss.
- **What sets the height:** the 6 mm battery. The stack is the back, the parts under the board, the board, the parts on top,
  the battery, then the lid.
- **Thinner option:** a smaller battery (e.g. 4 × 25 × 35 mm, about 300 mAh) brings it to about 21 mm. It also
  keeps the battery off the ESP32's antenna, which sits at the module's far end under the battery.
- **Placement:** the long side runs along the forearm, with the ESP32 port toward the elbow and the charging port toward the hand.

```
openscad -D 'PART="base"' -o base.stl mediwrist_band_case.scad
openscad -D 'PART="lid"'  -o lid.stl  mediwrist_band_case.scad
openscad -D 'PART="clash"' -o clash.stl mediwrist_band_case.scad   # must say "top level object is empty"
python3 wiring_diagram.py                                           # redraws wiring.svg
```

`PART="clash"` overlaps every module, the board and the battery with the case. It must come out empty,
so run it after changing any size. Other parts: `assembly`, `exploded`, `section`.
