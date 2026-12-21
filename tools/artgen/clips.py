"""
Kagerai - animation clip definitions.

Poses are joint angles in degrees. 0 means the bone points straight down;
positive swings the bone backwards (towards -x) since the figure faces +x.

Cycles are authored as ONE half-cycle and mirrored, which guarantees the
second half matches the first exactly - a hand-authored full cycle almost
always drifts, and drift in a walk reads immediately as a limp.

`stride` is how far the character travels in one full cycle, in world pixels.
The engine advances cycle phase by distance travelled divided by stride, so
the feet cannot slide no matter what speed the character is moving at.
"""
from __future__ import annotations

# key order: (hip, knee, ankle) for legs, (shoulder, elbow, wrist) for arms
def P(torso, head, leg_near, leg_far, arm_near, arm_far, root=(0.0, 0.0),
      pelvis=0.0):
    return {"pelvis": pelvis, "torso": torso, "head": head,
            "leg_near": leg_near, "leg_far": leg_far,
            "arm_near": arm_near, "arm_far": arm_far, "root": root}


def mirrored(pose):
    """Swap near and far limbs: the second half of any gait cycle."""
    m = dict(pose)
    m["leg_near"], m["leg_far"] = pose["leg_far"], pose["leg_near"]
    m["arm_near"], m["arm_far"] = pose["arm_far"], pose["arm_near"]
    return m


def cycle(half):
    """Full loop from a half-cycle: keys, then the same keys mirrored."""
    return list(half) + [mirrored(p) for p in half]


# ------------------------------------------------------------------- idle
# Breathing only. The feet never move, which is the whole point: a stationary
# character whose feet drift is the most obvious animation fault there is.
IDLE = [
    P(-2.0, 1.0, (-7.0, -4.0, 3.0), (8.0, -6.0, -2.0),
      (-6.0, -14.0, 2.0), (8.0, -11.0, 0.0), root=(0.0, 0.0)),
    P(-3.2, 2.0, (-7.0, -5.2, 3.6), (8.0, -7.2, -2.0),
      (-7.4, -16.0, 2.0), (9.4, -12.6, 0.0), root=(0.0, 1.4)),
    P(-2.4, 1.4, (-7.0, -4.4, 3.2), (8.0, -6.4, -2.0),
      (-6.4, -14.8, 2.0), (8.5, -11.6, 0.0), root=(0.0, 0.5)),
    P(-1.4, 0.4, (-7.0, -3.4, 2.6), (8.0, -5.2, -2.0),
      (-5.2, -12.8, 2.0), (7.0, -10.0, 0.0), root=(0.0, -0.9)),
]

# -------------------------------------------------------------------- walk
# contact -> loading -> midstance -> push-off, then mirrored.
WALK_HALF = [
    P(-4.0, 2.0, (-26.0, -5.0, 7.0), (23.0, -17.0, -7.0),
      (19.0, -15.0, 2.0), (-21.0, -24.0, 2.0), root=(0.0, 1.0)),
    P(-5.0, 2.5, (-15.0, -21.0, 4.0), (27.0, -10.0, -14.0),
      (13.0, -17.0, 2.0), (-15.0, -28.0, 2.0), root=(0.0, 3.4)),
    P(-3.5, 1.5, (-2.0, -11.0, 1.0), (15.0, -44.0, 9.0),
      (3.0, -15.0, 2.0), (-4.0, -24.0, 2.0), root=(0.0, -0.6)),
    P(-4.5, 2.0, (9.0, -7.0, -7.0), (-4.0, -54.0, 13.0),
      (-8.0, -14.0, 2.0), (9.0, -21.0, 2.0), root=(0.0, -2.6)),
]
WALK = cycle(WALK_HALF)

# --------------------------------------------------------------------- run
# Longer stride, deeper knee lift, forward lean, and a true airborne phase.
RUN_HALF = [
    P(-13.0, 7.0, (-34.0, -12.0, 10.0), (36.0, -28.0, -8.0),
      (34.0, -58.0, 0.0), (-36.0, -52.0, 0.0), root=(0.0, 2.0)),
    P(-15.0, 8.0, (-16.0, -34.0, 6.0), (44.0, -16.0, -16.0),
      (22.0, -66.0, 0.0), (-26.0, -60.0, 0.0), root=(0.0, 5.0)),
    P(-12.0, 6.0, (4.0, -26.0, 2.0), (22.0, -76.0, 14.0),
      (2.0, -62.0, 0.0), (-4.0, -56.0, 0.0), root=(0.0, -2.0)),
    P(-14.0, 7.0, (26.0, -14.0, -10.0), (-14.0, -92.0, 20.0),
      (-22.0, -56.0, 0.0), (20.0, -50.0, 0.0), root=(0.0, -6.0)),
]
RUN = cycle(RUN_HALF)

# ------------------------------------------------------- jump / fall / land
JUMP_CROUCH = [            # anticipation: compress before leaving the ground
    P(-6.0, 3.0, (-10.0, -14.0, 6.0), (10.0, -16.0, -4.0),
      (-10.0, -20.0, 2.0), (12.0, -18.0, 0.0), root=(0.0, 2.0)),
    P(-16.0, 9.0, (-16.0, -46.0, 18.0), (16.0, -48.0, 14.0),
      (26.0, -34.0, 2.0), (30.0, -30.0, 0.0), root=(0.0, 15.0)),
]
JUMP_RISE = [              # drive up, arms trail down, legs extend
    P(-8.0, -4.0, (-22.0, -18.0, -12.0), (14.0, -10.0, -14.0),
      (-28.0, -24.0, 2.0), (-20.0, -22.0, 0.0), root=(0.0, -4.0)),
    P(-4.0, -6.0, (-14.0, -26.0, -6.0), (10.0, -16.0, -10.0),
      (-34.0, -30.0, 2.0), (-26.0, -28.0, 0.0), root=(0.0, -2.0)),
]
FALL = [                   # tuck slightly, arms come up to balance
    P(4.0, -2.0, (-18.0, -42.0, 8.0), (12.0, -30.0, 4.0),
      (-30.0, -44.0, 2.0), (24.0, -40.0, 0.0), root=(0.0, 0.0)),
    P(6.0, -3.0, (-20.0, -48.0, 10.0), (14.0, -34.0, 6.0),
      (-34.0, -48.0, 2.0), (28.0, -44.0, 0.0), root=(0.0, 1.0)),
]
LAND = [                   # absorb, then recover: the impact needs both
    P(-10.0, 5.0, (-14.0, -34.0, 14.0), (14.0, -36.0, 10.0),
      (18.0, -30.0, 2.0), (22.0, -28.0, 0.0), root=(0.0, 10.0)),
    P(-18.0, 10.0, (-18.0, -56.0, 24.0), (18.0, -58.0, 20.0),
      (32.0, -40.0, 2.0), (36.0, -36.0, 0.0), root=(0.0, 21.0)),
    P(-8.0, 4.0, (-11.0, -22.0, 8.0), (11.0, -24.0, 4.0),
      (10.0, -22.0, 2.0), (14.0, -20.0, 0.0), root=(0.0, 6.0)),
]

# ------------------------------------------------------------ dash / dodge
DASH = [                   # low forward lean, trailing arms
    P(-26.0, 14.0, (-30.0, -20.0, 10.0), (32.0, -40.0, -6.0),
      (42.0, -30.0, 2.0), (34.0, -26.0, 0.0), root=(0.0, 6.0)),
    P(-30.0, 16.0, (-38.0, -14.0, 12.0), (24.0, -62.0, 8.0),
      (48.0, -34.0, 2.0), (40.0, -30.0, 0.0), root=(0.0, 8.0)),
]
BACKSTEP = [               # push away, chest open, guard up
    P(10.0, -6.0, (18.0, -26.0, -6.0), (-16.0, -20.0, 8.0),
      (-24.0, -52.0, 2.0), (-18.0, -46.0, 0.0), root=(0.0, 2.0)),
    P(14.0, -8.0, (26.0, -40.0, -10.0), (-22.0, -14.0, 12.0),
      (-30.0, -60.0, 2.0), (-24.0, -54.0, 0.0), root=(0.0, -3.0)),
]

# name -> (keys, loop, frames, stride_px, seconds)
CLIPS = {
    "idle":        (IDLE,        True,  12, 0.0,   2.20),
    "walk":        (WALK,        True,  12, 150.0, 0.78),
    "run":         (RUN,         True,  12, 230.0, 0.52),
    "jump_crouch": (JUMP_CROUCH, False,  3, 0.0,   0.10),
    "jump_rise":   (JUMP_RISE,   False,  3, 0.0,   0.18),
    "fall":        (FALL,        True,   4, 0.0,   0.42),
    "land":        (LAND,        False,  5, 0.0,   0.24),
    "dash":        (DASH,        False,  4, 0.0,   0.16),
    "backstep":    (BACKSTEP,    False,  4, 0.0,   0.22),
}
