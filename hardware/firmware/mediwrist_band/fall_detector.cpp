#include "fall_detector.h"

#include <math.h>

bool FallDetector::update(float ax, float ay, float az, uint32_t nowMs) {
  const float mag = sqrtf(ax * ax + ay * ay + az * az);

  if (state_ == State::Watching) {
    // Slow average of the gravity direction, sampled into a short history so the
    // impact can be compared with where the wrist pointed a second before it.
    if (!primed_) {
      gravity_ = {ax, ay, az};
      primed_ = true;
      lastSnapshotMs_ = nowMs;
    }
    const float k = 0.05f;
    gravity_ = {gravity_.x + k * (ax - gravity_.x), gravity_.y + k * (ay - gravity_.y),
                gravity_.z + k * (az - gravity_.z)};
    if (nowMs - lastSnapshotMs_ >= kSnapshotMs) {
      history_[historyHead_] = gravity_;
      historyHead_ = (historyHead_ + 1) % kHistory;
      if (historyCount_ < kHistory) historyCount_++;
      lastSnapshotMs_ = nowMs;
    }

    if (mag < cfg_.freefallG) {
      sawFreefall_ = true;
      freefallMs_ = nowMs;
    }
    const bool afterFreefall = sawFreefall_ && nowMs - freefallMs_ <= cfg_.freefallToImpactMs;
    if (mag >= cfg_.hardImpactG || (mag >= cfg_.impactG && afterFreefall)) {
      before_ = gravityAgo(1000);
      state_ = State::Settling;
      eventMs_ = nowMs;
      report_.impactG = mag;
    }
    return false;
  }

  if (state_ == State::Settling) {
    if (nowMs - eventMs_ >= cfg_.settleMs) {
      state_ = State::Checking;
      eventMs_ = nowMs;
      sumMag_ = sumMag2_ = 0;
      sumVec_ = {0, 0, 0};
      samples_ = 0;
    }
    return false;
  }

  // Checking: is the wearer lying still, at a new angle?
  sumMag_ += mag;
  sumMag2_ += (double)mag * mag;
  sumVec_ = {sumVec_.x + ax, sumVec_.y + ay, sumVec_.z + az};
  samples_++;
  if (nowMs - eventMs_ < cfg_.stillMs) return false;

  const double mean = sumMag_ / samples_;
  const double variance = sumMag2_ / samples_ - mean * mean;
  const float stdG = variance > 0 ? (float)sqrt(variance) : 0.0f;
  const Vec after = {sumVec_.x / samples_, sumVec_.y / samples_, sumVec_.z / samples_};
  const float tilt = angleDeg(before_, after);
  const bool fell = stdG <= cfg_.stillStdG && tilt >= cfg_.minTiltDeg;
  report_.stdG = stdG;
  report_.tiltDeg = tilt;
  reported_ = true;

  state_ = State::Watching;
  sawFreefall_ = false;
  gravity_ = after;
  historyCount_ = 0;
  return fell;
}

FallDetector::Vec FallDetector::gravityAgo(uint32_t ms) const {
  if (historyCount_ == 0) return gravity_;
  int back = (int)(ms / kSnapshotMs);
  if (back > historyCount_) back = historyCount_;
  if (back < 1) back = 1;
  return history_[(historyHead_ - back + kHistory) % kHistory];
}

float FallDetector::angleDeg(const Vec &a, const Vec &b) {
  const float la = sqrtf(a.x * a.x + a.y * a.y + a.z * a.z);
  const float lb = sqrtf(b.x * b.x + b.y * b.y + b.z * b.z);
  if (la < 1e-3f || lb < 1e-3f) return 0;
  float c = (a.x * b.x + a.y * b.y + a.z * b.z) / (la * lb);
  if (c > 1) c = 1;
  if (c < -1) c = -1;
  return acosf(c) * 57.29578f;
}
