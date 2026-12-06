using Fredee.Core;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Maps real speed onto the animator's 0..3 blend axis and back.
    /// <para>
    /// Driving the blend from measured speed rather than from the gait enum is what removes
    /// animation snapping: when the character accelerates from walk to run the blend slides
    /// continuously through 1 -> 2 instead of jumping between two states.
    /// </para>
    /// </summary>
    public static class GaitBlendMath
    {
        /// <summary>
        /// Converts a speed in m/s to the blend axis, where
        /// 0 = idle, 1 = walk speed, 2 = run speed, 3 = sprint speed.
        /// </summary>
        public static float SpeedToBlend(float speed, float walkSpeed, float runSpeed, float sprintSpeed)
        {
            if (speed <= 0f) return 0f;
            if (speed < walkSpeed) return MathUtil.Remap(speed, 0f, walkSpeed, 0f, 1f);
            if (speed < runSpeed) return MathUtil.Remap(speed, walkSpeed, runSpeed, 1f, 2f);
            if (speed < sprintSpeed) return MathUtil.Remap(speed, runSpeed, sprintSpeed, 2f, 3f);
            return 3f;
        }

        /// <summary>
        /// The ground speed the blended animation naturally travels at, given the authored
        /// speeds of the clips on the blend tree. Used to work out playback scaling.
        /// </summary>
        public static float BlendToClipSpeed(float blend, float walkClipSpeed, float runClipSpeed,
                                             float sprintClipSpeed)
        {
            blend = Mathf.Clamp(blend, 0f, 3f);
            if (blend <= 1f) return Mathf.Lerp(0f, walkClipSpeed, blend);
            if (blend <= 2f) return Mathf.Lerp(walkClipSpeed, runClipSpeed, blend - 1f);
            return Mathf.Lerp(runClipSpeed, sprintClipSpeed, blend - 2f);
        }

        /// <summary>
        /// Playback multiplier that makes the feet travel at the speed the character is
        /// actually moving. This is the standard cure for foot sliding.
        /// </summary>
        public static float SpeedMultiplier(float actualSpeed, float clipSpeedAtBlend,
                                            float min, float max)
        {
            if (clipSpeedAtBlend <= MathUtil.Epsilon) return 1f;
            return Mathf.Clamp(actualSpeed / clipSpeedAtBlend, min, max);
        }
    }
}
