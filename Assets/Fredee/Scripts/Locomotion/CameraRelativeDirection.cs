using Fredee.Core;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Turns camera-space stick input into a world-space heading.
    /// This single function is the whole of "movement is camera-relative".
    /// </summary>
    public static class CameraRelativeDirection
    {
        /// <summary>
        /// <paramref name="stick"/> is x = camera right, y = camera forward.
        /// <paramref name="cameraYaw"/> is the camera's yaw in degrees.
        /// </summary>
        public static Vector3 Resolve(Vector2 stick, float cameraYaw, out float magnitude)
        {
            magnitude = stick.magnitude;
            if (magnitude < 1e-4f)
            {
                magnitude = 0f;
                return Vector3.zero;
            }

            if (magnitude > 1f)
            {
                stick /= magnitude;
                magnitude = 1f;
            }

            // Rotate the stick by the camera yaw on the XZ plane.
            float rad = cameraYaw * Mathf.Deg2Rad;
            float sin = Mathf.Sin(rad);
            float cos = Mathf.Cos(rad);

            Vector3 world = new Vector3(
                stick.x * cos + stick.y * sin,
                0f,
                stick.y * cos - stick.x * sin);

            return MathUtil.NormalizeXZ(world, Vector3.zero);
        }
    }
}
