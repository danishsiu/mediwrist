// Runs the fall detector on simulated wrist motion at 100 Hz.
//   g++ -std=c++17 -O1 -I../mediwrist_band test_fall_detector.cpp ../mediwrist_band/fall_detector.cpp -o t && ./t
#include <math.h>
#include <stdio.h>

#include "fall_detector.h"

struct Sim {
  FallDetector det;
  uint32_t t = 0;
  int falls = 0;
  uint32_t seed = 12345;
  float noise(float amp) {  // deterministic, so a run is repeatable
    seed = seed * 1664525u + 1013904223u;
    return amp * (((seed >> 8) & 0xFFFF) / 32768.0f - 1.0f);
  }
  void hold(float x, float y, float z, uint32_t ms, float jitter = 0.02f) {
    for (uint32_t i = 0; i < ms / 10; i++, t += 10)
      falls += det.update(x + noise(jitter), y + noise(jitter), z + noise(jitter), t);
  }
  void walk(uint32_t ms) {  // arm swinging: about 0.6-1.5 g, direction wandering
    for (uint32_t i = 0; i < ms / 10; i++, t += 10) {
      float ph = t * 0.012f;
      falls += det.update(0.35f * sinf(ph) + noise(0.1f), 0.25f * cosf(ph * 0.7f) + noise(0.1f),
                          1.0f + 0.4f * sinf(ph * 2) + noise(0.1f), t);
    }
  }
  void fallTo(float x, float y, float z, bool freefall, float impact) {
    if (freefall) hold(0.1f, 0.1f, 0.2f, 300, 0.05f);
    hold(impact * 0.6f, impact * 0.3f, impact * 0.75f, 40, 0.2f);   // |a| ~ impact
    for (int i = 0; i < 80; i++, t += 10)                            // bounce
      falls += det.update(x + noise(0.8f), y + noise(0.8f), z + noise(0.8f), t);
    hold(x, y, z, 4000, 0.03f);
  }
};

static int failures = 0;
static void expect(const char *name, int got, int want) {
  printf("%-55s %s (falls %d, want %d)\n", name, got == want ? "ok  " : "FAIL", got, want);
  if (got != want) failures++;
}

int main() {
  { Sim s; s.hold(0, 0, 1, 2000); s.walk(60000); expect("one minute of walking", s.falls, 0); }
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(1, 0, 0, true, 4.0f); expect("fall: free fall, impact, lying with wrist turned", s.falls, 1); }
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(0.7f, 0.7f, 0.1f, false, 4.2f); expect("fall: hard impact without free fall, wrist turned", s.falls, 1); }
  { Sim s; s.hold(0, 0, 1, 2000); s.hold(2.0f, 1.0f, 2.8f, 30, 0.2f); s.walk(5000); expect("clap, arm keeps moving", s.falls, 0); }
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(0, 0, 1, false, 4.0f); expect("slap a table, hand rests where it started", s.falls, 0); }
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(0.34f, 0, 0.94f, true, 2.7f); expect("sit down hard, wrist tilts only 20 degrees", s.falls, 0); }
  { Sim s; s.hold(0, 0, 1, 2000); s.hold(1.5f, 0.8f, 1.6f, 40, 0.1f); s.hold(1, 0, 0, 4000); expect("2.4 g bump with no free fall", s.falls, 0); }
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(1, 0, 0, true, 4.0f); s.hold(0, 0, 1, 3000); s.walk(5000);
    s.fallTo(0, 1, 0, true, 4.0f); expect("two falls, both reported", s.falls, 2); }
  // The caregiver's threshold from the app (Profile > Fall Detection).
  { Sim s; s.hold(0, 0, 1, 2000); s.fallTo(1, 0, 0, true, 2.1f); expect("soft fall (2.1 g) at the standard 2.5 g", s.falls, 0); }
  { Sim s; s.det.setImpactG(1.75f); s.hold(0, 0, 1, 2000); s.fallTo(1, 0, 0, true, 2.1f); expect("soft fall (2.1 g) once lowered to 1.75 g", s.falls, 1); }
  { Sim s; s.det.setImpactG(5.0f); s.hold(0, 0, 1, 2000); s.fallTo(1, 0, 0, true, 4.0f); expect("4 g fall once raised to 5 g", s.falls, 0); }
  printf("%s\n", failures ? "SOME TESTS FAILED" : "all passed");
  return failures ? 1 : 0;
}
