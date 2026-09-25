import 'package:flutter/material.dart';

/// Spacing, radii, sizes and motion for the Base Station system. Screens
/// take their measurements from here; no widget picks its own.
abstract final class Mw {
  // --- Spacing: one 4dp scale ------------------------------------------------
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double space12 = 48;

  /// The side gutter every screen is set on.
  static const double gutter = space4;

  /// Between windows in a stack.
  static const double stackGap = space3;

  /// Between groups, each under its own legend.
  static const double sectionGap = space6;

  /// Padding shared by every tab body.
  static const EdgeInsets page = EdgeInsets.fromLTRB(gutter, space2, gutter, space8);

  /// Inside a window.
  static const EdgeInsets windowPadding = EdgeInsets.all(space4);

  // --- Radii ------------------------------------------------------------------
  /// A recessed window: readings, lists, the status panel.
  static const double windowRadius = 22;

  /// A small well: text fields, latched segments and choices.
  static const double wellRadius = 16;

  /// A raised panel that sits over the body: dialogs.
  static const double panelRadius = 28;

  /// Snackbars and tooltips.
  static const double chipRadius = 14;

  static BorderRadius radius(double r) => BorderRadius.all(Radius.circular(r));

  /// Square brand tiles round in proportion to their size, so a small tile
  /// and a large one read as the same shape.
  static BorderRadius tileRadius(double size) => BorderRadius.circular(size * 0.28);

  // --- Moulding ---------------------------------------------------------------
  /// How far a raised key stands off the body: the height of its lip. Kept
  /// low so the moulding reads as a quiet texture, not as depth.
  static const double lip = 2;

  /// The lip left showing while a key is held down: it sinks by the rest.
  static const double pressedLip = 0.5;

  /// How deep a window's moulded top edge reads: just enough that a window
  /// is read as sunk into the body, not as a card laid on it.
  static const double recess = 2.5;

  // --- Sizes ------------------------------------------------------------------
  /// Every key and touch target is at least this tall.
  static const double target = 48;

  /// Filled and face keys.
  static const double keyHeight = 52;

  /// The status ring on Vitals and the Alerts fall panel.
  static const double ring = 148;

  /// A live reading in its window: the largest figure in the app.
  static const double readingFigure = 56;

  /// Leading glyphs on window legends and rows.
  static const double legendIcon = 20;

  // --- Motion -----------------------------------------------------------------
  /// A key sinking onto its lip.
  static const Duration press = Duration(milliseconds: 90);

  /// A changed digit rolling out and its successor rolling in.
  static const Duration digit = Duration(milliseconds: 220);

  /// A status change: the ring redraws its mark, the panel changes tint.
  static const Duration stateChange = Duration(milliseconds: 320);

  /// Tabs sliding along the shared axis.
  static const Duration tab = Duration(milliseconds: 300);

  /// A reveal inside a screen, such as the profile form opening.
  static const Duration reveal = Duration(milliseconds: 240);

  /// The slow cycle a loading outline breathes on.
  static const Duration breath = Duration(milliseconds: 1600);

  /// Exponential ease-out: things arrive fast and settle, never bounce.
  static const Curve settle = Cubic(0.16, 1, 0.3, 1);

  /// For something leaving.
  static const Curve leave = Cubic(0.7, 0, 0.84, 0);

  /// True when Android's "Remove animations" is on. Every motion in the
  /// system then becomes an instant cut and a steady state.
  static bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or nothing at all under "Remove animations".
  static Duration motion(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;
}
