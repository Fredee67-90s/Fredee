using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// One frame of player intent, expressed abstractly.
    /// <para>
    /// Nothing in this struct knows about keyboards, gamepads or touchscreens, and nothing
    /// in it knows about speeds, animations or physics. That is the whole point: the input
    /// layer produces <see cref="MoveIntent"/>, the movement layer consumes it, and neither
    /// has to change when the other does.
    /// </para>
    /// </summary>
    public struct MoveIntent
    {
        /// <summary>
        /// Desired movement in CAMERA SPACE: x = camera right, y = camera forward.
        /// Already deadzoned and clamped to magnitude 0..1. The movement layer rotates
        /// this into world space using the camera yaw, which is what makes all movement
        /// camera-relative.
        /// </summary>
        public Vector2 Move;

        /// <summary>Camera look delta for this frame, in degrees. x = yaw, y = pitch.</summary>
        public Vector2 Look;

        /// <summary>True while the sprint control is held (Naruto arms-back sprint request).</summary>
        public bool SprintHeld;

        /// <summary>True while the jump control is held. Used for variable jump height.</summary>
        public bool JumpHeld;

        public float MoveMagnitude
        {
            get { return Move.magnitude; }
        }

        public bool HasMove
        {
            get { return Move.sqrMagnitude > 1e-6f; }
        }

        public static MoveIntent None
        {
            get { return default(MoveIntent); }
        }
    }
}
