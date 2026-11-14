"""Draws wiring.svg, the soldering plan for the half donut board.

Hole coordinates match mediwrist_band_case.scad (HX0, HY0, P), so the drawing and the
case agree. Run:  python3 wiring_diagram.py   (writes wiring.svg next to this file)
"""
from pathlib import Path

BL, BW, P = 50.0, 35.0, 2.54
HX0, HY0 = (BL - 17 * P) / 2, 1.27
CLIP = 6.0
S = 14.0  # px per mm


def hole(c, r):
    return HX0 + (c - 1) * P, HY0 + (r - 1) * P


ESP_ROW_POWER = ["5V", "GND", "3V3", "G4", "G3", "G2", "G1", "G0"]          # row 9, columns 1..8
ESP_ROW_IO = ["G5", "G6", "G7", "G8", "G9", "G10", "G20", "G21"]             # row 3, columns 1..8
GY = ["INT", "AD0", "XCL", "XDA", "SDA", "SCL", "GND", "VCC"]               # row 11, columns 1..8
MAX = ["GND", "RD", "IRD", "INT", "SDA", "SCL", "VIN"]                      # row 11, columns 11..17

ESP_X0 = (hole(1, 1)[0] + hole(8, 1)[0]) / 2 - 22.5 / 2
ESP_Y = (hole(1, 3)[1] + hole(1, 9)[1]) / 2
TP_X0, TP_Y = ESP_X0 + 22.5 + 0.4, 15.5
GY_X, GY_Y1 = (hole(1, 11)[0] + hole(8, 11)[0]) / 2, hole(1, 11)[1] + 1.3
MX_X, MX_Y1 = hole(14, 11)[0], hole(1, 11)[1] + 1.3

NET = {  # wire colours from the kit (red, green, black, blue, yellow)
    "5V": "#D32F2F", "3V3": "#2E7D32", "GND": "#212121", "SDA": "#1565C0", "SCL": "#F9A825",
    "INT": "#8E24AA", "BAT+": "#D32F2F", "BAT-": "#212121", "SENSE": "#EF6C00",
}
PIN_NET = {"5V": "5V", "GND": "GND", "3V3": "3V3", "VCC": "3V3", "VIN": "3V3", "G4": "SDA", "SDA": "SDA",
           "G3": "SCL", "SCL": "SCL", "G1": "INT", "INT": "INT", "G0": "SENSE"}

TP_PADS = {"OUT+": 21.5, "B+": 17.5, "B-": 13.5, "OUT-": 9.5}  # y, at the TP4056's -X end
TP_PAD_X = TP_X0 + 1.6


class Svg:
    def __init__(self, w, h):
        self.w, self.h, self.items = w, h, []

    def add(self, s):
        self.items.append(s)

    def text(self, x, y, s, size=12, anchor="start", weight=400, fill="#1b1b1b", bg=False):
        if bg:
            w = len(s) * size * 0.58 + 6
            x0 = x - (w / 2 if anchor == "middle" else (w - 3 if anchor == "end" else 3))
            self.add(f'<rect x="{x0:.1f}" y="{y-size+1:.1f}" width="{w:.1f}" height="{size+4:.1f}" rx="3" '
                     f'fill="#ffffff" fill-opacity="0.92"/>')
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" text-anchor="{anchor}" '
                 f'font-weight="{weight}" fill="{fill}">{s}</text>')

    def out(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}" font-family="Helvetica, Arial, sans-serif">'
                f'<rect width="100%" height="100%" fill="#ffffff"/>' + "".join(self.items) + "</svg>")


def board_view(svg, ox, oy, flipped, title, subtitle):
    """flipped: the board turned over top-to-bottom (X unchanged, Y mirrored)."""
    X = lambda x: ox + x * S
    Y = (lambda y: oy + y * S) if flipped else (lambda y: oy + (BW - y) * S)

    def rect(x0, y0, x1, y1, fill, stroke, op=1.0):
        xs, ys = sorted([X(x0), X(x1)]), sorted([Y(y0), Y(y1)])
        svg.add(f'<rect x="{xs[0]:.1f}" y="{ys[0]:.1f}" width="{xs[1]-xs[0]:.1f}" height="{ys[1]-ys[0]:.1f}" '
                f'rx="5" fill="{fill}" fill-opacity="{op}" stroke="{stroke}" stroke-width="1.6"/>')

    svg.text(ox, oy - 78, title, 19, weight=700)
    svg.text(ox, oy - 57, subtitle, 13, fill="#555")
    k = CLIP
    pts = [(k, 0), (BL - k, 0), (BL, k), (BL, BW - k), (BL - k, BW), (k, BW), (0, BW - k), (0, k)]
    svg.add('<polygon points="' + " ".join(f"{X(x):.1f},{Y(y):.1f}" for x, y in pts) +
            '" fill="#EFE3C2" stroke="#8D6E63" stroke-width="2"/>')
    for c in range(1, 19):
        for r in range(1, 13):
            x, y = hole(c, r)
            if min(x + y, BL - x + y, x + BW - y, BL - x + BW - y) < k:
                continue
            svg.add(f'<circle cx="{X(x):.1f}" cy="{Y(y):.1f}" r="{0.8*S:.1f}" fill="#E0BE73" stroke="#B8924A"/>'
                    f'<circle cx="{X(x):.1f}" cy="{Y(y):.1f}" r="{0.38*S:.1f}" fill="#fff"/>')
    edge_far = Y(BW) - 10 if not flipped else Y(BW) + 22
    for c in (1, 5, 10, 15, 18):
        svg.text(X(hole(c, 1)[0]), edge_far, str(c), 11, "middle", fill="#8D6E63")
    for r in (1, 3, 9, 11, 12):
        svg.text(X(0) - 10, Y(hole(1, r)[1]) + 4, f"row {r}", 11, "end", fill="#8D6E63")
    svg.text(X(BL / 2), Y(0) + (18 if not flipped else -8), "cut edge", 11, "middle", fill="#8D6E63")
    if flipped:
        svg.text(X(BL / 2), Y(BW) + 40, "factory edge", 11, "middle", fill="#8D6E63")
    return X, Y, rect


def joint(svg, X, Y, c, r, net=None):
    x, y = hole(c, r)
    fill = NET[net] if net else "#B0BEC5"
    svg.add(f'<circle cx="{X(x):.1f}" cy="{Y(y):.1f}" r="{0.95*S:.1f}" fill="{fill}" stroke="#37474F" stroke-width="1.2"/>')


def wire(svg, pts, net, X, Y, dash=None, width=3.6):
    d = " ".join(("M" if i == 0 else "L") + f"{X(x):.1f},{Y(y):.1f}" for i, (x, y) in enumerate(pts))
    da = f' stroke-dasharray="{dash}"' if dash else ""
    svg.add(f'<path d="{d}" fill="none" stroke="#fff" stroke-width="{width+2.6}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{NET[net]}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"{da}/>')


def top_view(svg, ox, oy):
    X, Y, rect = board_view(svg, ox, oy, False, "1 · Top side",
                            "ESP32-C3 and TP4056 on top; wires solder onto the pin tops. Factory edge at the top.")
    rect(ESP_X0, ESP_Y - 9, ESP_X0 + 22.5, ESP_Y + 9, "#37474F", "#263238", op=0.16)
    rect(ESP_X0 - 0.6, ESP_Y - 4.5, ESP_X0 + 7.3, ESP_Y + 4.5, "#90A4AE", "#455A64", op=0.55)
    svg.text(X(ESP_X0 + 3.3), Y(ESP_Y) + 4, "USB-C", 10, "middle", 700, "#263238")
    svg.text(X(ESP_X0 + 15.5), Y(ESP_Y) - 4, "ESP32-C3", 13, "middle", 700, "#263238")
    svg.text(X(ESP_X0 + 15.5), Y(ESP_Y) + 12, "Super Mini Plus", 11, "middle", 600, "#263238")
    rect(TP_X0, TP_Y - 8.5, TP_X0 + 28, TP_Y + 8.5, "#1565C0", "#0D47A1", op=0.12)
    rect(TP_X0 + 20.7, TP_Y - 4.5, TP_X0 + 28.4, TP_Y + 4.5, "#90CAF9", "#0D47A1", op=0.55)
    svg.text(X(TP_X0 + 24.5), Y(TP_Y) + 4, "USB-C", 10, "middle", 700, "#0D47A1")
    svg.text(X(41.6), Y(TP_Y + 3.8) + 4, "TP4056", 13, "end", 700, "#0D47A1")
    svg.text(X(41.6), Y(TP_Y - 3.6) + 4, "on foam tape", 11, "end", 600, "#0D47A1")

    for i, lab in enumerate(ESP_ROW_POWER):
        joint(svg, X, Y, i + 1, 9, PIN_NET.get(lab) if lab in ("5V", "GND", "3V3", "G4", "G3", "G1", "G0") else None)
        svg.text(X(hole(i + 1, 9)[0]), Y(hole(1, 9)[1]) + 28, lab, 10.5, "middle", 700, "#263238", bg=True)
    for i, lab in enumerate(ESP_ROW_IO):
        joint(svg, X, Y, i + 1, 3)
        svg.text(X(hole(i + 1, 3)[0]), Y(hole(1, 3)[1]) - 17, lab, 10, "middle", 600, "#78909C", bg=True)
    for i, lab in enumerate(GY):
        joint(svg, X, Y, i + 1, 11, PIN_NET.get(lab))
    for i, lab in enumerate(MAX):
        joint(svg, X, Y, i + 11, 11, PIN_NET.get(lab) if lab in ("GND", "SDA", "SCL", "VIN") else None)

    h = lambda c, r: hole(c, r)
    y11 = h(1, 11)[1]
    # ESP32 row 9 -> GY-521 row 11, each in its own level between the two rows
    lv = {"5V": 22.75, "SCL": 23.3, "SDA": 23.85, "INT": 24.4, "3V3": 24.95, "GND": 25.5}
    wire(svg, [h(5, 9), (h(5, 9)[0], lv["SCL"]), (h(6, 11)[0], lv["SCL"]), h(6, 11)], "SCL", X, Y)
    wire(svg, [h(4, 9), (h(4, 9)[0], lv["SDA"]), (h(5, 11)[0], lv["SDA"]), h(5, 11)], "SDA", X, Y)
    wire(svg, [h(7, 9), (h(7, 9)[0], lv["INT"]), (h(1, 11)[0], lv["INT"]), h(1, 11)], "INT", X, Y, dash="7 4")
    wire(svg, [h(3, 9), (h(3, 9)[0], lv["3V3"]), (h(8, 11)[0], lv["3V3"]), h(8, 11)], "3V3", X, Y)
    wire(svg, [h(2, 9), (h(2, 9)[0], lv["GND"]), (h(7, 11)[0], lv["GND"]), h(7, 11)], "GND", X, Y)
    # GY-521 -> MAX30102, in lanes along the factory edge
    lane = {"GND": 28.5, "SCL": 30.0, "SDA": 31.5, "3V3": 33.0}
    for net, gc, mc in (("GND", 7, 11), ("SCL", 6, 16), ("SDA", 5, 15), ("3V3", 8, 17)):
        wire(svg, [h(gc, 11), (h(gc, 11)[0], lane[net]), (h(mc, 11)[0], lane[net]), h(mc, 11)], net, X, Y)
    # TP4056 OUT- -> GND at the MAX30102 header
    wire(svg, [(TP_PAD_X, TP_PADS["OUT-"]), (44.2, TP_PADS["OUT-"]), (44.2, 27.75), (h(11, 11)[0] + 0.6, 27.75),
               (h(11, 11)[0] + 0.6, y11)], "GND", X, Y)
    # TP4056 OUT+ -> 1N5817 -> ESP32 5V
    d0, d1 = (TP_PAD_X + 2.4, TP_PADS["OUT+"]), (TP_PAD_X + 7.6, TP_PADS["OUT+"])
    wire(svg, [(TP_PAD_X, TP_PADS["OUT+"]), d0], "5V", X, Y)
    wire(svg, [d1, (d1[0] + 1.0, d1[1]), (d1[0] + 1.0, lv["5V"]), (h(1, 9)[0], lv["5V"]), h(1, 9)], "5V", X, Y)
    svg.add(f'<rect x="{X(d0[0]):.1f}" y="{Y(d0[1])-8:.1f}" width="{(d1[0]-d0[0])*S:.1f}" height="16" rx="4" fill="#424242"/>'
            f'<rect x="{X(d1[0])-12:.1f}" y="{Y(d0[1])-8:.1f}" width="7" height="16" fill="#E0E0E0"/>')
    svg.text(X((d0[0] + d1[0]) / 2), Y(d0[1]) + 24, "1N5817, band toward ESP32", 10.5, "middle", 700, "#424242", bg=True)
    # battery leads go straight up to the battery above
    for name, net in (("B+", "BAT+"), ("B-", "BAT-")):
        py = TP_PADS[name]
        wire(svg, [(TP_PAD_X, py), (TP_PAD_X + 3.2, py)], net, X, Y)
        svg.text(X(TP_PAD_X + 3.9), Y(py) + 4, "battery " + ("red" if net == "BAT+" else "black") + " (up)",
                 10.5, "start", 600, "#333", bg=True)
    # battery-level divider in row 2 by the cut edge: B+ -> R1 -> junction -> R2 -> OUT- (GND),
    # junction -> GPIO0. Both resistors lie flat, under the battery.
    r2a, r2b, r1a, r1b = h(9, 2), h(13, 2), h(14, 2), h(18, 2)
    wire(svg, [(TP_PAD_X + 1.0, TP_PADS["B+"]), (TP_PAD_X + 1.0, 15.6), (42.4, 15.6), (42.4, 6.2), (r1b[0], 6.2), r1b],
         "BAT+", X, Y)
    wire(svg, [r2a, (r2a[0], 5.4), (TP_PAD_X, 5.4), (TP_PAD_X, TP_PADS["OUT-"])], "GND", X, Y)
    wire(svg, [r2b, (r2b[0], 6.9), (22.4, 6.9), (22.4, h(8, 9)[1]), h(8, 9)], "SENSE", X, Y)
    for (a, b, name) in ((r2a, r2b, "R2 100 kΩ"), (r1a, r1b, "R1 100 kΩ")):
        for c in (a, b):
            joint(svg, X, Y, round((c[0] - HX0) / P) + 1, 2, "SENSE" if c in (r2b, r1a) else None)
        mx = (a[0] + b[0]) / 2
        svg.add(f'<rect x="{X(mx - 3.15):.1f}" y="{Y(a[1]) - 9:.1f}" width="{6.3 * S:.1f}" height="18" rx="8" '
                f'fill="#D7B98E" stroke="#6D4C41" stroke-width="1.4"/>')
        for k, band in enumerate(("#6D4C41", "#212121", "#F9A825")):   # brown black yellow: 100 kΩ
            svg.add(f'<rect x="{X(mx - 1.9 + k * 1.1):.1f}" y="{Y(a[1]) - 9:.1f}" width="6" height="18" fill="{band}"/>')
        svg.text(X(mx), Y(a[1]) + 26, name, 10.5, "middle", 700, "#4E342E", bg=True)
    svg.add(f'<line x1="{X(r2b[0]):.1f}" y1="{Y(r2b[1]):.1f}" x2="{X(r1a[0]):.1f}" y2="{Y(r1a[1]):.1f}" '
            f'stroke="#9E9E9E" stroke-width="6" stroke-linecap="round"/>')
    svg.text(X((r2b[0] + r1a[0]) / 2), Y(r2b[1]) - 14, "solder bridge", 9.5, "middle", 700, "#616161", bg=True)
    for name, py in TP_PADS.items():
        svg.add(f'<rect x="{X(TP_PAD_X)-19:.1f}" y="{Y(py)-8:.1f}" width="38" height="16" rx="3" '
                f'fill="#FFD54F" stroke="#8D6E63"/>')
        svg.text(X(TP_PAD_X), Y(py) + 4, name, 10.5, "middle", 700, "#3E2723")
    svg.text(X(hole(4.5, 11)[0]), Y(BW) - 30, "GY-521 pins (module hangs below)", 11, "middle", 700, "#6A1B9A")
    svg.text(X(hole(14, 11)[0]), Y(BW) - 30, "MAX30102 pins (module hangs below)", 11, "middle", 700, "#B71C1C")


def bottom_view(svg, ox, oy):
    X, Y, rect = board_view(svg, ox, oy, True, "2 · Underside (board turned over top-to-bottom)",
                            "Both modules hang on their header pins. Trim every pin tail flush first.")
    for c in range(1, 9):
        joint(svg, X, Y, c, 3)
        joint(svg, X, Y, c, 9)
    rect(GY_X - 10.5, GY_Y1 - 16.4, GY_X + 10.5, GY_Y1, "#6A1B9A", "#4A148C", op=0.16)
    svg.text(X(GY_X), Y(GY_Y1 - 11.3), "GY-521 (MPU6050)", 13, "middle", 700, "#4A148C", bg=True)
    svg.text(X(GY_X), Y(GY_Y1 - 13.6), "parts facing away, 1 mm off the board", 10.5, "middle", 600, "#4A148C", bg=True)
    rect(MX_X - 10.15, MX_Y1 - 15.2, MX_X + 10.15, MX_Y1, "#B71C1C", "#7F0000", op=0.14)
    cx, cy = MX_X, MX_Y1 - 7.6
    rect(cx - 2.8, cy - 1.65, cx + 2.8, cy + 1.65, "#B71C1C", "#7F0000", op=0.8)
    svg.text(X(MX_X), Y(cy - 4.2), "MAX30102, sensor faces skin", 13, "middle", 700, "#7F0000", bg=True)
    svg.text(X(MX_X), Y(cy + 3.6), "~4.7 mm off the board: solder it in the case", 10.5, "middle", 600, "#7F0000", bg=True)
    # turning the board over top-to-bottom keeps X, so each pin stays in its column
    for i, lab in enumerate(GY):
        joint(svg, X, Y, i + 1, 11, PIN_NET.get(lab))
        svg.text(X(hole(i + 1, 11)[0]), Y(hole(1, 11)[1]) - 17, lab, 10, "middle", 700, "#4A148C", bg=True)
    for i, lab in enumerate(MAX):
        joint(svg, X, Y, i + 11, 11, PIN_NET.get(lab) if lab in ("GND", "SDA", "SCL", "VIN") else None)
        svg.text(X(hole(i + 11, 11)[0]), Y(hole(1, 11)[1]) - 17, lab, 10, "middle", 700, "#7F0000", bg=True)
    # the resistors' leads come through row 2; the optional capacitor lies across R2's two holes
    for c in (9, 13, 14, 18):
        joint(svg, X, Y, c, 2, "SENSE" if c in (13, 14) else None)
    a, b = hole(9, 2), hole(13, 2)
    cx = (a[0] + b[0]) / 2
    svg.add(f'<path d="M{X(a[0]):.1f},{Y(a[1]):.1f} L{X(cx - 1.3):.1f},{Y(a[1]):.1f} M{X(cx + 1.3):.1f},{Y(a[1]):.1f} '
            f'L{X(b[0]):.1f},{Y(b[1]):.1f}" stroke="#78909C" stroke-width="2.4" fill="none"/>')
    rect(cx - 1.3, a[1] - 1.4, cx + 1.3, a[1] + 1.4, "#FFB300", "#E65100", op=0.9)
    svg.text(X(cx), Y(a[1]) + 30, "100 nF across R2 (optional)", 10.5, "middle", 700, "#E65100", bg=True)


def wire_table(svg, x, y):
    rows = [
        ("Net", "From", "To (daisy-chained)", "Kit wire"),
        ("5V", "TP4056 OUT+ → 1N5817 (band toward ESP32)", "ESP32 5V", "red"),
        ("3V3", "ESP32 3V3", "GY-521 VCC → MAX30102 VIN", "green"),
        ("GND", "ESP32 GND", "GY-521 GND → MAX30102 GND ← TP4056 OUT−", "black"),
        ("SDA", "ESP32 GPIO4", "GY-521 SDA → MAX30102 SDA", "blue"),
        ("SCL", "ESP32 GPIO3", "GY-521 SCL → MAX30102 SCL", "yellow"),
        ("INT", "ESP32 GPIO1", "GY-521 INT (optional, motion wake-up)", "spare, tag it"),
        ("BAT+", "TP4056 B+", "R1 (100 kΩ, row 2, cols 14–18)", "red"),
        ("SENSE", "R1–R2 junction (cols 13–14, bridged)", "ESP32 GPIO0 (battery level)", "spare, tag it BAT"),
        ("GND", "R2 (100 kΩ, row 2, cols 9–13)", "TP4056 OUT−", "black"),
        ("BAT", "LiPo red / black", "TP4056 B+ / B−", "battery leads"),
        ("open", "leave unconnected", "GY XDA XCL AD0 · MAX INT IRD RD · TP4056 IN+ IN− · ESP32 G2 G8 G9", ""),
    ]
    svg.text(x, y - 20, "3 · Wire list", 19, weight=700)
    cols = [x, x + 64, x + 420, x + 1010]
    for i, row in enumerate(rows):
        yy = y + 10 + i * 27
        if i:
            svg.add(f'<line x1="{x}" y1="{yy-19}" x2="{x+1180}" y2="{yy-19}" stroke="#E0E0E0"/>')
        for j, cell in enumerate(row):
            fill = NET.get(row[0], "#1b1b1b") if (j == 0 and i) else "#1b1b1b"
            svg.text(cols[j], yy, cell, 14, weight=700 if (i == 0 or j == 0) else 400, fill=fill)


def main():
    svg = Svg(1640, 1320)
    top_view(svg, 110, 175)
    bottom_view(svg, 900, 175)
    svg.text(110, 745, "Labels are the names printed on each module. If yours prints its pins in another order, "
             "keep the module where it is and wire by name, not by hole.", 14, fill="#B71C1C", weight=700)
    wire_table(svg, 110, 815)
    notes = [
        "Kit parts used: ESP32-C3 Super Mini Plus, MAX30102, GY-521, TP4056 (protected), 800 mAh LiPo, half the 5×7 board, multicore wire.",
        "Not in the kit: one 1N5817 Schottky diode, two 100 kΩ resistors (battery level), optional 100 nF capacitor, foam and kapton tape, 4× M2×12 screws.",
        "Not used: T-plugs, KF301 terminals, stackable and female headers. All are too tall for a wrist case, so the battery solders to the TP4056.",
        "On the MAX30102's back, if there is a 1.8V / 3.3V jumper for the I²C pull-ups, set it to 3.3V.",
    ]
    for i, n in enumerate(notes):
        svg.text(110, 1186 + i * 26, "• " + n, 14, fill="#333")
    Path(__file__).with_name("wiring.svg").write_text(svg.out())


if __name__ == "__main__":
    main()
