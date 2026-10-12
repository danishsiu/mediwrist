# MediWrist band casing

Parametric two-part casing (base + lid), written in OpenSCAD. The dimensions at the top of
`mediwrist_band_case.scad` are **assumed** (36x26 mm board, 30x20x3.5 mm LiPo, MAX30102 window,
USB-C, side button, 20 mm strap with spring bars). Replace them with the real parts, then re-render.

    openscad -D 'PART="base"' -o base.stl mediwrist_band_case.scad   # skin side, sensor window + lugs
    openscad -D 'PART="lid"'  -o lid.stl  mediwrist_band_case.scad   # top, printed flat on the bed
    # PART="assembly" for a preview

Assembly: 4x M1.6 self-tapping screws through the lid into the base posts. A 0.6 mm clear lens
sits in the sensor window. Print in PETG/resin; check fit with a test print before finalising.
