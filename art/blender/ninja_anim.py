"""The nine movement clips.

Global rules from section 5, all enforced here rather than left to habit:

  * 24 fps
  * every curve baked to keyframes — each clip is sampled on every frame from
    a continuous function, so there are no drivers and no constraints at all
  * root motion off, every clip in place: the hips never translate along Y
    (the character's facing axis), which is asserted at export time
  * loops seamless: the pose function is periodic and frame N is evaluated at
    phase 1.0, the same sample as phase 0.0
  * action names exactly: idle walk run naruto_run jump_start jump_rise
    jump_fall jump_land double_jump

Poses are authored as armature-space orientations (see PoseBuilder), so
"the arms are held straight back" is written as the angle it actually is,
not as a chain of relative offsets that has to be re-derived when the spine
pitch changes.
"""

from __future__ import annotations

import math

import bpy
from mathutils import Quaternion, Vector

from ninja_common import (
    PoseBuilder, action_fcurves, apply_pose, clear_pose, q_char,
)

TAU = math.tau

# Positive roll opens the arm away from the body, per side.
OUT = {"Left": 1.0, "Right": -1.0}

ALL_BONES = [
    "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
    "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
    "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes",
]


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def _ease(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)


# How far an ankle may leave its neutral angle, in degrees. A real one gives
# about 20 of dorsiflexion (toes up) and 50 of plantarflexion (toes down).
ANKLE_UP = -20.0
ANKLE_DOWN = 50.0
TOE_UP = -5.0
TOE_DOWN = 60.0


def leg(P: PoseBuilder, side: str, thigh_forward: float, knee_bend: float,
        foot_pitch: float, toe_pitch: float = 0.0, splay: float = 0.0) -> None:
    """Set a whole leg from readable angles.

    thigh_forward  degrees the thigh is ahead of vertical (negative = behind)
    knee_bend      degrees the shin trails the thigh (always >= 0)
    foot_pitch     degrees the toes point down from horizontal
    splay          degrees the leg opens sideways

    `foot_pitch` is deliberately an angle against the *horizon*, not against
    the shin, because that is what keeps a planted foot flat on the ground
    through the contact phase however the leg above it is arranged.

    The catch, and it was a real bug: left unbounded that also pins the foot
    flat while the leg is in the air, so a run swinging the shin back 58 asks
    the ankle for 58 of bend and the foot folds in a way no ankle does. So the
    flat-to-the-horizon angle is worked out first and then clamped to a human
    range around neutral. Planted feet still sit flat; swinging ones give up
    and follow the shin once they run out of joint.
    """
    s = OUT[side]
    shin_pitch = -(thigh_forward - knee_bend)
    # Neutral ankle is foot pitch == shin pitch: both bones then sit at their
    # rest angle to each other, whatever that rest angle happens to be.
    ankle = clamp(foot_pitch - shin_pitch, ANKLE_UP, ANKLE_DOWN)
    foot = shin_pitch + ankle
    toe = clamp(toe_pitch - foot, TOE_UP, TOE_DOWN) + foot

    P.world(f"{side}UpperLeg", pitch=-thigh_forward, roll=s * splay)
    P.world(f"{side}LowerLeg", pitch=shin_pitch, roll=s * splay * 0.6)
    P.world(f"{side}Foot", pitch=foot, roll=s * splay * 0.4)
    P.world(f"{side}Toes", pitch=toe)


def arm(P: PoseBuilder, side: str, forward: float, elbow: float,
        out: float = 6.0, shoulder_back: float = 0.0,
        shoulder_lift: float = 0.0, hand: float = 0.0) -> None:
    """Set a whole arm from readable angles.

    forward        degrees the upper arm swings ahead of hanging straight
                   down; negative swings it behind, so -97 holds it straight
                   back and a touch above the body line
    elbow          degrees of bend at the elbow
    out            degrees the arm is held away from the ribs
    shoulder_back  degrees the shoulder itself is pulled back
    """
    s = OUT[side]
    P.world(f"{side}Shoulder", yaw=-s * shoulder_back, pitch=-shoulder_lift)
    P.world(f"{side}UpperArm", pitch=-forward, roll=s * out)
    P.rel(f"{side}LowerArm", pitch=-elbow)
    P.rel(f"{side}Hand", pitch=hand)


def spine(P: PoseBuilder, total_pitch: float, yaw: float = 0.0,
          head_pitch: float = 0.0, head_yaw: float = 0.0,
          hips_share: float = 0.22) -> None:
    """Distribute a forward pitch down the spine and keep the head where asked.

    Because orientations are absolute, asking for head_pitch = -5 while the
    torso is at 62 gives the neck counter-rotation for free. That is what keeps
    the gaze forward instead of at the floor in the naruto run.

    `hips_share` is how much of the lean the pelvis takes. At the default 0.22
    the character hinges at the waist, which is right for a walk or a run where
    the hips stay under the shoulders. The naruto run needs the opposite: the
    reference shows one straight line from head to trailing foot, so it asks
    for a much larger share and the body leans as a whole instead of folding.
    The three joints above the hips are spaced evenly through what is left.
    """
    rest = 1.0 - hips_share
    P.world("Hips", pitch=total_pitch * hips_share, yaw=yaw * 0.30)
    P.world("Spine", pitch=total_pitch * (hips_share + rest * 0.38),
            yaw=yaw * 0.55)
    P.world("Chest", pitch=total_pitch * (hips_share + rest * 0.72),
            yaw=yaw * 0.80)
    P.world("UpperChest", pitch=total_pitch, yaw=yaw)
    P.world("Neck", pitch=(total_pitch + head_pitch) * 0.5, yaw=head_yaw * 0.4)
    P.world("Head", pitch=head_pitch, yaw=head_yaw)


# ---------------------------------------------------------------------------
# idle — loop, 96 frames
# ---------------------------------------------------------------------------

def pose_idle(P: PoseBuilder, p: float) -> None:
    """Standing, weight even. Very small breathing in the chest and shoulders.
    Almost nothing else."""
    breath = math.sin(p * TAU * 2.0)          # two breaths over four seconds
    sway = math.sin(p * TAU)                  # one slow weight shift

    spine(P, total_pitch=1.6 - breath * 1.1, yaw=sway * 0.8,
          head_pitch=-1.0 + breath * 0.5, head_yaw=-sway * 0.9)

    for side in ("Left", "Right"):
        arm(P, side, forward=-1.0 + breath * 1.2, elbow=7.0 + breath * 1.0,
            out=5.0 + breath * 1.4, shoulder_lift=breath * 1.6)
        leg(P, side, thigh_forward=0.0, knee_bend=3.0, foot_pitch=0.0,
            splay=2.5)

    P.loc["Hips"] = Vector((sway * 0.004, 0.0, breath * 0.004))


# ---------------------------------------------------------------------------
# walk — loop, 32 frames, two full steps
# ---------------------------------------------------------------------------

def pose_walk(P: PoseBuilder, p: float) -> None:
    """Contact / down / pass / up, twice.

    Spine effectively upright, elbows about 15 degrees, swing about +-15.
    Stride moderate, feet stay low — no lift-off, one foot is always near the
    ground. No exaggerated hip sway and no head bob: head bob at low speed
    reads as drunk.
    """
    a = p * TAU

    for side, phase in (("Left", a), ("Right", a + math.pi)):
        thigh = 34.0 * math.sin(phase)
        knee = 4.0 + 30.0 * max(0.0, math.sin(phase - 1.75))
        foot = -8.0 * math.sin(phase + 0.6)
        leg(P, side, thigh_forward=thigh, knee_bend=knee, foot_pitch=foot,
            toe_pitch=max(0.0, 14.0 * math.sin(phase + 2.6)), splay=2.0)

    # Opposition: the arm swings against the leg on the same side.
    for side, phase in (("Left", a + math.pi), ("Right", a)):
        arm(P, side, forward=15.0 * math.sin(phase), elbow=15.0,
            out=5.0, shoulder_lift=1.5 * math.sin(phase))

    spine(P, total_pitch=2.0, yaw=2.2 * math.sin(a),
          head_pitch=-1.5, head_yaw=-1.6 * math.sin(a))

    # Small vertical dip twice per cycle. Deliberately tiny.
    P.loc["Hips"] = Vector((0.006 * math.sin(a), 0.0,
                            -0.004 + 0.006 * math.cos(2.0 * a)))


# ---------------------------------------------------------------------------
# run — loop, 20 frames, two full steps
# ---------------------------------------------------------------------------

def pose_run(P: PoseBuilder, p: float) -> None:
    """An ordinary athletic run.

    Spine 10-15 forward, elbows about 80, arms swinging about +-40 and kept
    close to the ribs, clear airborne phase between steps.
    """
    a = p * TAU

    for side, phase in (("Left", a), ("Right", a + math.pi)):
        thigh = 58.0 * math.sin(phase)
        knee = 12.0 + 88.0 * max(0.0, math.sin(phase - 1.5)) \
            + 26.0 * max(0.0, math.sin(phase + 2.9))
        foot = 6.0 - 20.0 * math.sin(phase + 0.5)
        leg(P, side, thigh_forward=thigh, knee_bend=knee, foot_pitch=foot,
            toe_pitch=max(0.0, 18.0 * math.sin(phase + 2.4)), splay=2.0)

    for side, phase in (("Left", a + math.pi), ("Right", a)):
        arm(P, side, forward=40.0 * math.sin(phase), elbow=80.0,
            out=7.0, shoulder_lift=4.0 * math.sin(phase))

    spine(P, total_pitch=12.0, yaw=4.0 * math.sin(a),
          head_pitch=-10.0, head_yaw=-3.0 * math.sin(a))

    # Both feet are off the ground at the pass pose, so the hips lift twice a
    # cycle and drop through each contact.
    P.loc["Hips"] = Vector((0.010 * math.sin(a), 0.0,
                            0.012 + 0.030 * math.cos(2.0 * a)))


# ---------------------------------------------------------------------------
# naruto_run — loop, 18 frames, two full steps
# ---------------------------------------------------------------------------

def pose_naruto_run(P: PoseBuilder, p: float) -> None:
    """The signature clip.

    Spine pitched 55-70 forward so the torso is close to parallel with the
    ground. Neck counter-rotated so the gaze is forward, not down — head down
    reads as a stumble, head up reads as intent.

    Arms extended straight back from the shoulders, elbows nearly straight,
    held roughly in line with the torso. THEY DO NOT SWING. Only a few degrees
    of secondary motion so they do not look frozen. The moment they swing this
    is just a fast run and the whole thing is lost.
    """
    a = p * TAU

    # Most of the lean comes from the hips, so the body reads as one line
    # rather than a fold at the waist. The head sits near the body line and
    # looks along it: asking for a level head while the chest is at 66 makes
    # the neck counter-rotate the whole way and buries the skull in the
    # shoulders, which is what it was doing.
    spine(P, total_pitch=66.0 + 2.0 * math.sin(2.0 * a),
          yaw=3.0 * math.sin(a),
          head_pitch=34.0, head_yaw=-2.0 * math.sin(a),
          hips_share=0.46)

    # Trailing back at roughly shoulder height, NOT stacked along the spine.
    #
    # This used to ask for -114, on the reasoning that the torso's back line
    # runs 24 above horizontal so the arms should too. Hold it next to
    # reference/naruto_run_two_angles.jpg and that is plainly not what the
    # footage does: the arms stream backwards at or a little below the
    # shoulders, hands around hip height. Along the spine instead puts both
    # arms above the shoulder line, and from behind they read as a V over the
    # head. -84 trails them straight back and a few degrees down, and the
    # splay comes down with them so they stop looking like wings.
    #
    # The sine terms are the few degrees of secondary motion, nothing more.
    # They must never become a swing.
    for side in ("Left", "Right"):
        arm(P, side,
            forward=-84.0 + 2.5 * math.sin(2.0 * a),
            elbow=8.0 + 1.5 * math.sin(2.0 * a + 1.0),
            out=14.0,
            shoulder_back=12.0,
            shoulder_lift=0.0,
            hand=8.0)

    # Long, fully extended stride reaching far in front and far behind, with a
    # longer airborne phase than run.
    for side, phase in (("Left", a), ("Right", a + math.pi)):
        thigh = 72.0 * math.sin(phase)
        knee = 8.0 + 96.0 * max(0.0, math.sin(phase - 1.35))
        foot = 10.0 - 24.0 * math.sin(phase + 0.4)
        leg(P, side, thigh_forward=thigh, knee_bend=knee, foot_pitch=foot,
            toe_pitch=max(0.0, 22.0 * math.sin(phase + 2.2)), splay=1.0)

    P.loc["Hips"] = Vector((0.008 * math.sin(a), 0.0,
                            0.030 + 0.022 * math.cos(2.0 * a)))


# ---------------------------------------------------------------------------
# jump_start — one-shot, 6 frames
# ---------------------------------------------------------------------------

def pose_jump_start(P: PoseBuilder, p: float) -> None:
    """Legs extend and push off.

    No crouch wind-up. The push begins on frame 1, because the jump has to fire
    the instant the button is pressed — a wind-up would put the visual behind
    the physics.
    """
    t = _ease(p)
    spine(P, total_pitch=6.0 - 4.0 * t, head_pitch=-4.0 - 6.0 * t)
    for side in ("Left", "Right"):
        leg(P, side,
            thigh_forward=6.0 - 8.0 * t,
            knee_bend=14.0 * (1.0 - t),
            foot_pitch=4.0 + 34.0 * t,
            toe_pitch=10.0 * t,
            splay=3.0)
        arm(P, side, forward=-10.0 - 20.0 * t, elbow=18.0 - 8.0 * t,
            out=6.0 + 22.0 * t, shoulder_lift=6.0 * t)
    P.loc["Hips"] = Vector((0.0, 0.0, 0.028 * t))


# ---------------------------------------------------------------------------
# jump_rise — one-shot, 8 frames
# ---------------------------------------------------------------------------

def pose_jump_rise(P: PoseBuilder, p: float) -> None:
    """Arms open outward from the sides to wide, close to a T. Legs separate.
    Body stays upright. By the last frame the arms are fully open.

    This splayed pose is deliberate and is most of the character — it is not a
    tucked athletic jump."""
    t = _ease(p)
    spine(P, total_pitch=2.0 - 4.0 * t, head_pitch=-6.0)
    for side in ("Left", "Right"):
        arm(P, side,
            forward=-30.0 + 24.0 * t,
            elbow=10.0 - 6.0 * t,
            out=28.0 + 48.0 * t,          # 76 degrees out is "close to a T"
            shoulder_lift=6.0 + 8.0 * t)
    leg(P, "Left", thigh_forward=-6.0 + 26.0 * t, knee_bend=16.0 + 10.0 * t,
        foot_pitch=26.0, toe_pitch=12.0, splay=4.0 + 14.0 * t)
    leg(P, "Right", thigh_forward=-6.0 - 22.0 * t, knee_bend=16.0 + 34.0 * t,
        foot_pitch=26.0, toe_pitch=12.0, splay=4.0 + 14.0 * t)
    P.loc["Hips"] = Vector((0.0, 0.0, 0.028 - 0.028 * t))


# ---------------------------------------------------------------------------
# jump_fall — loop, 24 frames
# ---------------------------------------------------------------------------

def pose_fall_base(P: PoseBuilder, drift: float) -> None:
    spine(P, total_pitch=-2.0 + drift * 2.0, head_pitch=-8.0)
    # Out and a little forward, elbows bent. Held at 76 out with the elbows
    # straight -- which is what this was -- the pose is a capital T, and from
    # the game camera, which sits behind, a T reads as the arms being thrown
    # up into a V above the shoulders.
    # Forward and down rather than straight out to the sides. Wide arms read
    # as a star in a still, which is what this pose used to be; carried a
    # little ahead of the body with a real elbow bend it reads as falling.
    for side in ("Left", "Right"):
        arm(P, side, forward=26.0 + drift * 5.0, elbow=38.0,
            out=19.0 + drift * 4.0, shoulder_lift=4.0)
    leg(P, "Left", thigh_forward=20.0 + drift * 4.0, knee_bend=26.0,
        foot_pitch=26.0, toe_pitch=12.0, splay=18.0)
    leg(P, "Right", thigh_forward=-28.0 - drift * 4.0, knee_bend=50.0,
        foot_pitch=26.0, toe_pitch=12.0, splay=18.0)


def pose_jump_fall(P: PoseBuilder, p: float) -> None:
    """Arms held wide. Very slow drift in the arms and legs so it does not look
    frozen on a long fall. Body upright."""
    pose_fall_base(P, math.sin(p * TAU))
    P.loc["Hips"] = Vector((0.0, 0.0, 0.004 * math.sin(p * TAU)))


# ---------------------------------------------------------------------------
# jump_land — one-shot, 10 frames
# ---------------------------------------------------------------------------

def pose_jump_land(P: PoseBuilder, p: float) -> None:
    """Absorb: knees bend on contact, torso dips, then returns.

    Frames 1-4 are the impact, 5-10 the recovery. This clip is what sells the
    weight — do not shorten it.
    """
    # 0.0 -> 0.4 of the clip is the impact, the rest is the recovery.
    if p <= 0.4:
        t = _ease(p / 0.4)
        absorb = t
    else:
        absorb = 1.0 - _ease((p - 0.4) / 0.6)

    spine(P, total_pitch=4.0 + 20.0 * absorb, head_pitch=-6.0 - 8.0 * absorb)
    for side in ("Left", "Right"):
        arm(P, side,
            forward=-8.0 + 16.0 * absorb,
            elbow=18.0 + 40.0 * absorb,
            out=22.0 - 8.0 * absorb,
            shoulder_lift=6.0 - 8.0 * absorb)
        leg(P, side,
            thigh_forward=4.0 + 32.0 * absorb,
            knee_bend=8.0 + 58.0 * absorb,
            foot_pitch=10.0 - 10.0 * absorb,
            splay=4.0 + 8.0 * absorb)
    P.loc["Hips"] = Vector((0.0, 0.0, -0.16 * absorb))


# ---------------------------------------------------------------------------
# double_jump — one-shot, 24 frames
# ---------------------------------------------------------------------------

def pose_double_jump(P: PoseBuilder, p: float) -> None:
    """A full 360 degree forward rotation about the character's local
    left-right axis, tucked, finishing into the jump_fall pose.

    Confirmed with Ferdinand: front flip, direction locked for its duration.

    The rotation completes on frame 18 of 24 (p = 0.75) and frames 19-24 extend
    back out into jump_fall, so the player never lands mid-spin. The clip is
    also time-scaled by the animator to fit double_jump_flip_duration, which is
    the belt to this braces.
    """
    spin_p = min(p / 0.75, 1.0)
    # Snappy: most of the revolution happens in the first two thirds.
    spin = 360.0 * _ease(spin_p)

    # Tuck in while spinning, extend out as the rotation finishes.
    tuck = math.sin(min(spin_p, 1.0) * math.pi) ** 0.7
    out_p = 0.0 if p <= 0.75 else _ease((p - 0.75) / 0.25)

    spine(P, total_pitch=-4.0 + 26.0 * tuck, head_pitch=-10.0 - 14.0 * tuck)
    for side in ("Left", "Right"):
        arm(P, side,
            forward=-8.0 + 46.0 * tuck,
            elbow=10.0 + 102.0 * tuck,
            out=70.0 - 52.0 * tuck + 6.0 * out_p,
            shoulder_lift=12.0 - 6.0 * tuck)
        leg(P, side,
            thigh_forward=6.0 + 104.0 * tuck,
            knee_bend=14.0 + 116.0 * tuck,
            foot_pitch=24.0,
            toe_pitch=14.0,
            splay=6.0 + 10.0 * (1.0 - tuck))

    # Blend the last six frames into the fall pose the controller returns to.
    if out_p > 0.0:
        fall = PoseBuilder(P.arm)
        pose_fall_base(fall, 0.0)
        P.blend_toward(fall, out_p)

    P.apply_global(q_char(pitch=spin))
    P.loc["Hips"] = Vector((0.0, 0.0, -0.02 * tuck))


# ---------------------------------------------------------------------------
# Clip table
# ---------------------------------------------------------------------------

CLIPS: list[tuple[str, int, bool, object]] = [
    ("idle", 96, True, pose_idle),
    ("walk", 32, True, pose_walk),
    ("run", 20, True, pose_run),
    ("naruto_run", 18, True, pose_naruto_run),
    ("jump_start", 6, False, pose_jump_start),
    ("jump_rise", 8, False, pose_jump_rise),
    ("jump_fall", 24, True, pose_jump_fall),
    ("jump_land", 10, False, pose_jump_land),
    ("double_jump", 24, False, pose_double_jump),
]


def bake_clip(arm_obj: bpy.types.Object, name: str, frames: int, loop: bool,
              pose_fn, align: dict | None = None,
              only: set | None = None) -> bpy.types.Action:
    """Sample `pose_fn` on every frame and key it.

    For a loop the function is evaluated at phase i / frames, so the final
    frame lands on phase 1.0 — the same sample as phase 0.0. That is what
    makes the loop seamless rather than merely close, and the check in
    verify_glb.py measures it rather than assuming it.
    """
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    arm_obj.animation_data.action = action

    previous: dict[str, Quaternion] = {}

    for i in range(frames + 1):
        phase = i / float(frames)
        clear_pose(arm_obj)
        builder = PoseBuilder(arm_obj)
        pose_fn(builder, phase)
        apply_pose(arm_obj, builder, align, only)

        # Keep successive quaternions in the same hemisphere, or the 360 degree
        # flip interpolates the short way and unwinds itself.
        for bone_name in ALL_BONES:
            pbone = arm_obj.pose.bones[bone_name]
            q = pbone.rotation_quaternion
            prev = previous.get(bone_name)
            if prev is not None and prev.dot(q) < 0.0:
                pbone.rotation_quaternion = Quaternion((-q.w, -q.x, -q.y, -q.z))
            previous[bone_name] = pbone.rotation_quaternion.copy()

        for bone_name in ALL_BONES:
            pbone = arm_obj.pose.bones[bone_name]
            pbone.keyframe_insert(data_path="rotation_quaternion", frame=i)
        arm_obj.pose.bones["Hips"].keyframe_insert(data_path="location", frame=i)

    for fcurve in action_fcurves(action):
        for kp in fcurve.keyframe_points:
            kp.interpolation = "LINEAR"
        fcurve.update()

    # Loop flag is carried by the Godot import (see ninja.glb.import), not by
    # a Blender fcurve modifier — a modifier would not survive the bake anyway.
    action["fredee_loop"] = loop
    return action
