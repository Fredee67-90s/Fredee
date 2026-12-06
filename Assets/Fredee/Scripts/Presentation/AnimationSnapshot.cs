using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// Everything the presentation layer needs to know about this frame of movement.
    /// Passed by <c>in</c> reference so it never allocates.
    /// </summary>
    public struct AnimationSnapshot
    {
        /// <summary>0 = idle, 1 = walk, 2 = run, 3 = Naruto sprint. Continuous, not stepped.</summary>
        public float GaitBlend;

        /// <summary>Horizontal speed in metres per second.</summary>
        public float PlanarSpeed;

        /// <summary>Playback scaling that keeps the feet matched to the ground speed.</summary>
        public float SpeedMultiplier;

        public bool IsGrounded;
        public float VerticalSpeed;

        /// <summary>Signed turn rate in degrees per second. Drives lean and turn blends.</summary>
        public float TurnRate;

        /// <summary>
        /// Desired movement in the character's own space: x = right, y = forward.
        /// Unused by the stage 1 blend tree, present so a strafing combat stance can be
        /// added later without touching the movement layer.
        /// </summary>
        public Vector2 LocalMove;
    }
}
