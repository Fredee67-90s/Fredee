using UnityEngine;

namespace Fredee.Core
{
    /// <summary>
    /// Allocation-free math helpers shared by every movement module.
    /// Deliberately static and stateless so modules stay independent of each other.
    /// </summary>
    public static class MathUtil
    {
        public const float Epsilon = 1e-5f;
        public const float SqrEpsilon = 1e-10f;

        /// <summary>
        /// Fraction of the remaining distance to cover this frame for a given half-life.
        /// Framerate independent: at 30fps and 240fps the motion settles over the same
        /// wall-clock time, which plain Lerp(a, b, k) does not do.
        /// </summary>
        public static float SmoothFactor(float halfLife, float deltaTime)
        {
            if (halfLife <= Epsilon) return 1f;
            return 1f - Mathf.Pow(0.5f, deltaTime / halfLife);
        }

        public static float ExpSmooth(float current, float target, float halfLife, float deltaTime)
        {
            return current + (target - current) * SmoothFactor(halfLife, deltaTime);
        }

        public static Vector3 ExpSmooth(Vector3 current, Vector3 target, float halfLife, float deltaTime)
        {
            float k = SmoothFactor(halfLife, deltaTime);
            current.x += (target.x - current.x) * k;
            current.y += (target.y - current.y) * k;
            current.z += (target.z - current.z) * k;
            return current;
        }

        public static float ExpSmoothAngle(float currentDeg, float targetDeg, float halfLife, float deltaTime)
        {
            float delta = Mathf.DeltaAngle(currentDeg, targetDeg);
            return currentDeg + delta * SmoothFactor(halfLife, deltaTime);
        }

        /// <summary>Drops the Y component. The planar (XZ) plane is the movement plane.</summary>
        public static Vector3 Flatten(Vector3 v)
        {
            v.y = 0f;
            return v;
        }

        public static float MagnitudeXZ(Vector3 v)
        {
            return Mathf.Sqrt(v.x * v.x + v.z * v.z);
        }

        public static float SqrMagnitudeXZ(Vector3 v)
        {
            return v.x * v.x + v.z * v.z;
        }

        /// <summary>Normalizes on the XZ plane, returning <paramref name="fallback"/> for a zero vector.</summary>
        public static Vector3 NormalizeXZ(Vector3 v, Vector3 fallback)
        {
            float sqr = v.x * v.x + v.z * v.z;
            if (sqr < SqrEpsilon) return fallback;
            float inv = 1f / Mathf.Sqrt(sqr);
            return new Vector3(v.x * inv, 0f, v.z * inv);
        }

        public static Vector3 ClampMagnitudeXZ(Vector3 v, float maxMagnitude)
        {
            float sqr = v.x * v.x + v.z * v.z;
            float max = maxMagnitude * maxMagnitude;
            if (sqr <= max || sqr < SqrEpsilon) return v;
            float scale = maxMagnitude / Mathf.Sqrt(sqr);
            return new Vector3(v.x * scale, v.y, v.z * scale);
        }

        /// <summary>Yaw in degrees of an XZ direction. 0 = +Z (world forward), 90 = +X.</summary>
        public static float YawFromDirection(Vector3 direction)
        {
            return Mathf.Atan2(direction.x, direction.z) * Mathf.Rad2Deg;
        }

        public static Vector3 DirectionFromYaw(float yawDegrees)
        {
            float r = yawDegrees * Mathf.Deg2Rad;
            return new Vector3(Mathf.Sin(r), 0f, Mathf.Cos(r));
        }

        /// <summary>
        /// Radial deadzone with rescaling, so the stick still reaches full magnitude
        /// and small drift does not creep the character.
        /// </summary>
        public static Vector2 ApplyRadialDeadzone(Vector2 raw, float innerDeadzone, float outerLimit)
        {
            float magnitude = raw.magnitude;
            if (magnitude <= innerDeadzone) return Vector2.zero;
            float span = Mathf.Max(Epsilon, outerLimit - innerDeadzone);
            float rescaled = Mathf.Min(1f, (magnitude - innerDeadzone) / span);
            return raw * (rescaled / magnitude);
        }

        /// <summary>
        /// Index of the nearest of the eight compass directions. 0 = forward, then clockwise:
        /// 1 = forward-right, 2 = right, 3 = back-right, 4 = back, 5 = back-left, 6 = left, 7 = forward-left.
        /// Used by the Body Flicker to pick one of its eight dash animations.
        /// </summary>
        public static int DirectionIndex8(Vector2 stick)
        {
            if (stick.sqrMagnitude < SqrEpsilon) return 0;
            float angle = Mathf.Atan2(stick.x, stick.y) * Mathf.Rad2Deg;
            if (angle < 0f) angle += 360f;
            return Mathf.RoundToInt(angle / 45f) % 8;
        }

        /// <summary>Snaps a stick vector to the nearest of the eight compass directions, unit length.</summary>
        public static Vector2 SnapTo8(Vector2 stick)
        {
            if (stick.sqrMagnitude < SqrEpsilon) return Vector2.zero;
            float angle = DirectionIndex8(stick) * 45f * Mathf.Deg2Rad;
            return new Vector2(Mathf.Sin(angle), Mathf.Cos(angle));
        }

        /// <summary>Remaps <paramref name="value"/> from [inMin,inMax] to [outMin,outMax], clamped.</summary>
        public static float Remap(float value, float inMin, float inMax, float outMin, float outMax)
        {
            if (Mathf.Abs(inMax - inMin) < Epsilon) return outMin;
            float t = Mathf.Clamp01((value - inMin) / (inMax - inMin));
            return outMin + (outMax - outMin) * t;
        }

        /// <summary>
        /// Projects a planar movement vector onto a slope so the character neither
        /// launches off downhill ramps nor loses speed walking uphill.
        /// </summary>
        public static Vector3 ProjectOnSlope(Vector3 planarMotion, Vector3 groundNormal)
        {
            if (groundNormal.sqrMagnitude < SqrEpsilon) return planarMotion;
            Vector3 projected = planarMotion - groundNormal * Vector3.Dot(planarMotion, groundNormal);
            float originalMagnitude = planarMotion.magnitude;
            if (originalMagnitude < Epsilon) return Vector3.zero;
            float projectedMagnitude = projected.magnitude;
            if (projectedMagnitude < Epsilon) return Vector3.zero;
            // Preserve speed along the surface instead of shortening the vector.
            return projected * (originalMagnitude / projectedMagnitude);
        }
    }
}
