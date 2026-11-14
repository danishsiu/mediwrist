#pragma once
#include <stdint.h>

// Wrist-worn fall detection from the accelerometer alone, in three steps:
//   1. impact: a spike above impactG soon after a free-fall dip, or above hardImpactG at any time;
//   2. settle: the bounce after the landing is ignored;
//   3. check: the wearer then stays still, with the wrist at a new angle.
// A clap, a dropped arm or a slapped table fails step 3: the arm keeps moving, or
// comes to rest at the angle it started at. Plain C++ so test_fall_detector.cpp can
// run it on a computer.
struct FallConfig {
  float freefallG = 0.5f;
  float impactG = 2.5f;
  float hardImpactG = 3.5f;
  uint32_t freefallToImpactMs = 800;
  uint32_t settleMs = 1000;
  uint32_t stillMs = 2000;
  float stillStdG = 0.15f;
  float minTiltDeg = 35.0f;
};

class FallDetector {
 public:
  enum class State { Watching, Settling, Checking };

  explicit FallDetector(const FallConfig &config = FallConfig()) : cfg_(config) {}

  // The caregiver's impact threshold from the app (Profile > Fall Detection). A hard impact,
  // which needs no free fall before it, stays 1 g above it, as in the defaults.
  void setImpactG(float g) {
    cfg_.impactG = g;
    cfg_.hardImpactG = g + 1.0f;
  }
  const FallConfig &config() const { return cfg_; }

  // One accelerometer sample, in g. Returns true once, when a fall is confirmed.
  bool update(float ax, float ay, float az, uint32_t nowMs);
  State state() const { return state_; }

  // What the last candidate fall looked like, so a missed one can be tuned from the serial log.
  struct Report { float impactG, stdG, tiltDeg; };
  bool takeReport(Report &out) {
    if (!reported_) return false;
    out = report_;
    reported_ = false;
    return true;
  }

 private:
  struct Vec { float x, y, z; };
  static constexpr int kHistory = 16;          // gravity snapshots, one every 100 ms
  static constexpr uint32_t kSnapshotMs = 100;

  Vec gravityAgo(uint32_t ms) const;
  static float angleDeg(const Vec &a, const Vec &b);

  FallConfig cfg_;
  Report report_ = {};
  bool reported_ = false;
  State state_ = State::Watching;
  Vec gravity_ = {0, 0, 1};
  bool primed_ = false;
  Vec history_[kHistory] = {};
  int historyHead_ = 0;
  int historyCount_ = 0;
  uint32_t lastSnapshotMs_ = 0;
  bool sawFreefall_ = false;
  uint32_t freefallMs_ = 0;
  uint32_t eventMs_ = 0;
  Vec before_ = {0, 0, 1};
  double sumMag_ = 0, sumMag2_ = 0;
  Vec sumVec_ = {0, 0, 0};
  uint32_t samples_ = 0;
};
