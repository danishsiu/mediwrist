# MediWrist wristband: circuit, board and case

A build plan for the parts on the Myduino order (INV S2601469). There are **two case designs**, with
the same circuit and firmware in both:

- **Design 1, on the donut board.** Everything mounts on half of the 5×7 cm donut board, cut across the
  70 mm side (50 × 35 mm, 18 × 12 holes). Files: `mediwrist_band_case.scad`, `stl/MediWrist_Case1_DonutBoard_Base.stl`, `stl/MediWrist_Case1_DonutBoard_Lid.stl`.
- **Design 2, no board.** Each module sits in its own pocket in the case, wired point to point.
  Files: `mediwrist_band_case_direct.scad`, `stl/MediWrist_Case2_NoBoard_Base.stl`, `stl/MediWrist_Case2_NoBoard_Lid.stl`. See
  [Design 2](#design-2-no-donut-board) below.

| | Design 1: donut board | Design 2: no board |
|---|---|---|
| Size (along arm × across × tall, incl. sensor boss) | 57 × 40 × 23 mm | 48 × 41 × 20 mm body; 55 × 48 mm counting the four corner screw lobes |
| Across the strap lugs | 51 mm | 52 mm |
| Building it | Modules soldered to a rigid board. Tidy, easy to probe and rework | Free wires, fewer joints. Wire lengths matter, and it's harder to keep tidy |
| Sensor on the skin | Rigid: the board is clamped and the sensor height is set in the case | Sprung: foam between the layers presses the sensor down |
| Wi-Fi | Battery sits over the ESP32's antenna | ESP32 sits under the lid, above the battery: better signal |
| Screws | 4 × M2 × 12 countersunk | 4 × M2 × 16 countersunk |

Both cases are parametric OpenSCAD models with the pulse sensor held against the skin.

| File | What it is |
|---|---|
| `wiring.png` / `wiring.svg` | Soldering plan: top side, underside, wire list. Made by `wiring_diagram.py` |
| `mediwrist_band_case.scad` | The case. Edit the numbers at the top, then re-export |
| `stl/MediWrist_Case1_DonutBoard_Base.stl`, `…_Lid.stl` | Design 1, ready to slice (the lid is already upside down for printing) |
| `exploded.png`, `section.png`, `back.png` | Renders: the stack, a cut through the sensor, the skin side |
| `mediwrist_band_case_direct.scad` | Design 2 (no board) |
| `stl/MediWrist_Case2_NoBoard_Base.stl`, `…_Lid.stl` | Design 2, ready to slice |
| `direct_exploded.png`, `direct_section.png`, `direct_back.png` | Design 2 renders |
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
- **2 × 100 kΩ resistors** (¼ W through-hole), for the battery level on GPIO0. The firmware expects them.
- Optional: 1 × 100 nF ceramic capacitor, which steadies the battery reading.

## Circuit

```
LiPo + ── TP4056 B+          TP4056 OUT+ ──►|── ESP32 5V        (1N5817, band toward the ESP32)
LiPo − ── TP4056 B−          TP4056 OUT− ────── GND

ESP32 3V3 ──── GY-521 VCC ──── MAX30102 VIN
ESP32 GND ──── GY-521 GND ──── MAX30102 GND
ESP32 GPIO4 ── GY-521 SDA ──── MAX30102 SDA        I²C: MPU6050 at 0x68, MAX30102 at 0x57
ESP32 GPIO3 ── GY-521 SCL ──── MAX30102 SCL
ESP32 GPIO1 ── GY-521 INT                          (optional: motion wake-up)

TP4056 B+ ──[R1 100 kΩ]──┬──[R2 100 kΩ]── TP4056 OUT− (GND)      battery level
                         ├── ESP32 GPIO0      (sees half the battery: 4.2 V full → 2.1 V)
                         └──[100 nF]── GND    (optional, across R2)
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
- **Battery level.** The two resistors halve the battery voltage so GPIO0 can read it. It's an ADC1 pin, so Wi-Fi
  doesn't disturb it, and it isn't a boot-strapping pin. The divider draws about 0.02 mA, which is nothing next
  to the band. Its ground end goes to OUT−, never B−: the TP4056's protection switch sits between B− and the
  circuit's ground.
- **Firmware pins:** `SDA 4`, `SCL 3`, `IMU_INT 1` (wired but unused: the firmware polls), battery ADC `0`
  (`HAS_BATTERY_DIVIDER = true` in `firmware/mediwrist_band/config.h`; set it false if you leave the divider out).

## Board layout

![wiring](wiring.png)

- **Top side:** the ESP32 is at one end, with its USB-C at the board edge and its pin rows in rows 3 and 9, columns 1–8.
  The TP4056 is taped at the other end with its USB-C overhanging the edge by about 2 mm. That's on purpose: the case wall meets it there.
- **Battery divider:** the two resistors lie flat in row 2 along the cut edge, R2 in columns 9–13 and R1 in 14–18,
  with columns 13 and 14 bridged with solder. That strip is the one free space on top: it's under the battery,
  below the ESP32 and TP4056, and clear of the lid's rib. The optional capacitor lies on the underside across
  R2's two holes. Both case models include these parts, and the overlap check still comes out empty.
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
   **Battery divider:** lay R1 and R2 flat in row 2 (bend the leads right at the body so they lie flat), bridge
   columns 13–14, then wire B+ → column 18, column 9 → OUT−, and column 13 → the ESP32's G0 pin top.
   Tag the G0 wire "BAT".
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
openscad -D 'PART="base"' -o stl/MediWrist_Case1_DonutBoard_Base.stl mediwrist_band_case.scad
openscad -D 'PART="lid"'  -o stl/MediWrist_Case1_DonutBoard_Lid.stl  mediwrist_band_case.scad
openscad -D 'PART="clash"' -o clash.stl mediwrist_band_case.scad   # must say "top level object is empty"
python3 wiring_diagram.py                                           # redraws wiring.svg
```

`PART="clash"` overlaps every module, the board and the battery with the case. It must come out empty,
so run it after changing any size. Other parts: `assembly`, `exploded`, `section`.

## Design 2: no donut board

![design 2, exploded](direct_exploded.png)

Same circuit, same wire list, same firmware. Only the mounting changes: the wires solder straight
onto each module's pads, with no headers and no perfboard. Three layers, from the skin up:

1. **Base floor:** the MAX30102 sits in the sensor boss, on a rim like design 1, with its pads toward
   the GY-521. The GY-521 lies flat beside it in a low frame, on foam tape.
2. **The battery:** it rests on both modules, with foam tape on the MAX30102's back.
3. **Under the lid:** the ESP32 and TP4056 are taped to the lid's ceiling, parts facing down. Ribs in the
   lid locate them so the two USB-C ports line up with the holes in the end walls.

**Sensor contact:** the lid presses the top modules onto foam over the battery, and the battery presses
foam onto the MAX30102. The sensor gets a gentle, sprung push into the wrist, and a bump doesn't lift it.

### Wires

Use the kit's 0.5 mm multicore and the wire list on `wiring.png`. Cut the wires long enough to open the
case flat, with the lid lying beside the base:

| Run | Wires | Length |
|---|---|---|
| GY-521 to MAX30102 (both in the base) | VCC, GND, SDA, SCL | about 3 cm |
| ESP32 (lid) to GY-521 (base) | 3V3, GND, SDA, SCL, INT (optional) | about 8 cm |
| TP4056 OUT+ → 1N5817 → ESP32 5V, OUT− → ESP32 GND (both in the lid) | 2 | about 3 cm |
| Battery (base) to TP4056 B+ / B− (lid) | the battery leads | about 8 cm; extend them if they're shorter |
| Battery divider (base) to TP4056 B+ and ESP32 GPIO0 (lid) | 2 | about 8 cm |
| Battery divider (base) to GY-521 GND (base) | 1 | about 3 cm |

**Battery divider:** solder R1 and R2 end to end, with the GPIO0 wire on the joint between them. Cover the
whole thing in heat-shrink and lay it in the 3.5 mm gap between the battery and the long wall, beside the
wire bundle (the model has it there, and the overlap check stays empty). R1's free end goes to TP4056 B+,
R2's free end to the GY-521's GND pad: that's the circuit's ground, which B− isn't.

Run the bundle up beside the battery: there is 3.5 mm free along each long side. Tin each pad and
solder the wire flat along the PCB, so nothing stands up into the next layer. On the MAX30102,
solder from the back and keep the sensor side flat.

### Build order (design 2)

1. **Measure** all five modules and the battery. Edit the block at the top of `mediwrist_band_case_direct.scad`
   and re-export (commands below).
2. **Print** `stl/MediWrist_Case2_NoBoard_Base.stl` (back down, supports from the build plate under the back) and `stl/MediWrist_Case2_NoBoard_Lid.stl`
   (flat on its top, no supports), in a dark colour.
3. **Wire the base pair first:** the MAX30102 to the GY-521, about 3 cm each.
4. Solder the long wires to the GY-521, then **test** with `wiring_check.ino` before anything goes in the case.
5. **Fit the base:** the MAX30102 into the boss pocket (sensor through the window), the GY-521 into its frame
   on foam tape, foam tape on the MAX30102's back.
6. **Fit the lid:** kapton on the ceiling, then tape the ESP32 and TP4056 against the ribs, USB-C into the
   wall holes. Wire the diode and the TP4056's output to the ESP32.
7. **Flash and test** the firmware with USB on the ESP32 and the battery not yet connected.
8. **Battery last:** put it in the base on the foam. Solder red to B+ and black to B− and check twice.
   Put foam on top, then close the case with 4 × M2 × 16 from the back.

```
openscad -D 'PART="base"' -o stl/MediWrist_Case2_NoBoard_Base.stl mediwrist_band_case_direct.scad
openscad -D 'PART="lid"'  -o stl/MediWrist_Case2_NoBoard_Lid.stl  mediwrist_band_case_direct.scad
openscad -D 'PART="clash"' -o clash.stl mediwrist_band_case_direct.scad   # must say "top level object is empty"
```

