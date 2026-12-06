using Fredee.Core;
using Fredee.Locomotion;
using NUnit.Framework;
using UnityEngine;

namespace Fredee.Tests
{
    /// <summary>
    /// Pure-function tests. No scene, no physics, so these are fast and can never flake.
    /// They pin down the two pieces of maths that quietly break everything if they drift:
    /// the camera-relative heading, and the speed-to-blend mapping that prevents animation
    /// snapping.
    /// </summary>
    public sealed class LocomotionMathTests
    {
        private const float Tolerance = 0.001f;

        [Test]
        public void StickForward_WithZeroCameraYaw_PointsWorldForward()
        {
            float magnitude;
            Vector3 direction = CameraRelativeDirection.Resolve(new Vector2(0f, 1f), 0f, out magnitude);

            Assert.AreEqual(1f, magnitude, Tolerance);
            Assert.AreEqual(0f, direction.x, Tolerance);
            Assert.AreEqual(1f, direction.z, Tolerance);
        }

        [Test]
        public void StickForward_WithCameraYaw90_PointsWorldRight()
        {
            // The camera looking down +X means "push the stick forward" has to send the
            // character along +X. This is the whole of camera-relative movement.
            float magnitude;
            Vector3 direction = CameraRelativeDirection.Resolve(new Vector2(0f, 1f), 90f, out magnitude);

            Assert.AreEqual(1f, direction.x, Tolerance);
            Assert.AreEqual(0f, direction.z, Tolerance);
        }

        [Test]
        public void StickRight_WithCameraYaw90_PointsWorldBackward()
        {
            float magnitude;
            Vector3 direction = CameraRelativeDirection.Resolve(new Vector2(1f, 0f), 90f, out magnitude);

            Assert.AreEqual(0f, direction.x, Tolerance);
            Assert.AreEqual(-1f, direction.z, Tolerance);
        }

        [Test]
        public void Resolve_ClampsMagnitudeToOne()
        {
            float magnitude;
            CameraRelativeDirection.Resolve(new Vector2(3f, 4f), 0f, out magnitude);
            Assert.AreEqual(1f, magnitude, Tolerance);
        }

        [Test]
        public void Resolve_DeadStick_ReportsZero()
        {
            float magnitude;
            Vector3 direction = CameraRelativeDirection.Resolve(Vector2.zero, 37f, out magnitude);

            Assert.AreEqual(0f, magnitude, Tolerance);
            Assert.AreEqual(Vector3.zero, direction);
        }

        [Test]
        public void SpeedToBlend_LandsExactlyOnEachGaitTier()
        {
            const float walk = 1.9f;
            const float run = 5.6f;
            const float sprint = 10f;

            Assert.AreEqual(0f, GaitBlendMath.SpeedToBlend(0f, walk, run, sprint), Tolerance);
            Assert.AreEqual(1f, GaitBlendMath.SpeedToBlend(walk, walk, run, sprint), Tolerance);
            Assert.AreEqual(2f, GaitBlendMath.SpeedToBlend(run, walk, run, sprint), Tolerance);
            Assert.AreEqual(3f, GaitBlendMath.SpeedToBlend(sprint, walk, run, sprint), Tolerance);
        }

        [Test]
        public void SpeedToBlend_IsMonotonic()
        {
            // If this ever stops increasing, the blend tree will jump backwards through gaits
            // as the character speeds up, which reads as animation popping.
            float previous = -1f;
            for (float speed = 0f; speed <= 12f; speed += 0.1f)
            {
                float blend = GaitBlendMath.SpeedToBlend(speed, 1.9f, 5.6f, 10f);
                Assert.GreaterOrEqual(blend, previous, "Blend went backwards at speed " + speed);
                previous = blend;
            }
        }

        [Test]
        public void SpeedToBlend_SaturatesAboveSprintSpeed()
        {
            Assert.AreEqual(3f, GaitBlendMath.SpeedToBlend(50f, 1.9f, 5.6f, 10f), Tolerance);
        }

        [Test]
        public void SpeedMultiplier_IsOne_WhenClipSpeedMatchesActualSpeed()
        {
            // The anti-foot-slide rule: if the clip was authored at the speed we are moving,
            // playback must not be scaled at all.
            float multiplier = GaitBlendMath.SpeedMultiplier(5.6f, 5.6f, 0.7f, 1.45f);
            Assert.AreEqual(1f, multiplier, Tolerance);
        }

        [Test]
        public void SpeedMultiplier_SpeedsUpPlaybackWhenMovingFasterThanTheClip()
        {
            float multiplier = GaitBlendMath.SpeedMultiplier(7f, 5.6f, 0.7f, 1.45f);
            Assert.Greater(multiplier, 1f);
            Assert.LessOrEqual(multiplier, 1.45f);
        }

        [Test]
        public void SpeedMultiplier_RespectsClamps()
        {
            Assert.AreEqual(0.7f, GaitBlendMath.SpeedMultiplier(0.1f, 5.6f, 0.7f, 1.45f), Tolerance);
            Assert.AreEqual(1.45f, GaitBlendMath.SpeedMultiplier(99f, 5.6f, 0.7f, 1.45f), Tolerance);
        }

        [Test]
        public void DirectionIndex8_CoversAllEightCompassDirections()
        {
            // Stage 3's Body Flicker picks one of eight dash animations from this.
            Assert.AreEqual(0, MathUtil.DirectionIndex8(new Vector2(0f, 1f)), "forward");
            Assert.AreEqual(1, MathUtil.DirectionIndex8(new Vector2(1f, 1f)), "forward-right");
            Assert.AreEqual(2, MathUtil.DirectionIndex8(new Vector2(1f, 0f)), "right");
            Assert.AreEqual(3, MathUtil.DirectionIndex8(new Vector2(1f, -1f)), "back-right");
            Assert.AreEqual(4, MathUtil.DirectionIndex8(new Vector2(0f, -1f)), "backward");
            Assert.AreEqual(5, MathUtil.DirectionIndex8(new Vector2(-1f, -1f)), "back-left");
            Assert.AreEqual(6, MathUtil.DirectionIndex8(new Vector2(-1f, 0f)), "left");
            Assert.AreEqual(7, MathUtil.DirectionIndex8(new Vector2(-1f, 1f)), "forward-left");
        }

        [Test]
        public void ExpSmooth_IsFramerateIndependent()
        {
            // The same wall-clock duration must give the same result at 30 and at 240 fps,
            // or movement feel changes with the frame rate.
            const float halfLife = 0.1f;
            const float duration = 0.5f;

            float slow = 0f;
            int slowSteps = Mathf.RoundToInt(duration / (1f / 30f));
            for (int i = 0; i < slowSteps; i++) slow = MathUtil.ExpSmooth(slow, 1f, halfLife, 1f / 30f);

            float fast = 0f;
            int fastSteps = Mathf.RoundToInt(duration / (1f / 240f));
            for (int i = 0; i < fastSteps; i++) fast = MathUtil.ExpSmooth(fast, 1f, halfLife, 1f / 240f);

            Assert.AreEqual(slow, fast, 0.01f,
                            "Smoothing drifted with frame rate: 30fps gave " + slow +
                            ", 240fps gave " + fast);
        }

        [Test]
        public void ApplyRadialDeadzone_RemovesDriftButStillReachesFullMagnitude()
        {
            Assert.AreEqual(0f, MathUtil.ApplyRadialDeadzone(new Vector2(0.05f, 0f), 0.14f, 0.95f).magnitude,
                            Tolerance, "small drift should be ignored");
            Assert.AreEqual(1f, MathUtil.ApplyRadialDeadzone(new Vector2(1f, 0f), 0.14f, 0.95f).magnitude,
                            Tolerance, "a fully pushed stick must still reach 1");
        }

        [Test]
        public void ProjectOnSlope_PreservesSpeedAlongTheSurface()
        {
            Vector3 flat = new Vector3(0f, 0f, 5f);
            Vector3 normal = Quaternion.Euler(-30f, 0f, 0f) * Vector3.up;
            Vector3 projected = MathUtil.ProjectOnSlope(flat, normal);

            Assert.AreEqual(5f, projected.magnitude, 0.01f,
                            "Walking up a slope must not silently cost speed.");
        }
    }
}
