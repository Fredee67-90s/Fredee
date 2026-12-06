using System;
using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// A rectangular on-screen button defined in normalized screen space (0..1), so the
    /// layout holds up across phone aspect ratios without per-device tuning.
    /// </summary>
    [Serializable]
    public struct TouchButtonZone
    {
        [Tooltip("Centre of the button in normalized screen space. (0,0) is bottom-left.")]
        public Vector2 Center;

        [Tooltip("Half-size of the button in normalized screen space.")]
        public Vector2 HalfSize;

        [Tooltip("Optional visual. Purely cosmetic; input works without it.")]
        public RectTransform Visual;

        public bool Contains(Vector2 screenPosition, float screenWidth, float screenHeight)
        {
            if (HalfSize.x <= 0f || HalfSize.y <= 0f) return false;
            float nx = screenPosition.x / Mathf.Max(1f, screenWidth);
            float ny = screenPosition.y / Mathf.Max(1f, screenHeight);
            return Mathf.Abs(nx - Center.x) <= HalfSize.x &&
                   Mathf.Abs(ny - Center.y) <= HalfSize.y;
        }

        public static TouchButtonZone Create(float cx, float cy, float hx, float hy)
        {
            TouchButtonZone zone = default(TouchButtonZone);
            zone.Center = new Vector2(cx, cy);
            zone.HalfSize = new Vector2(hx, hy);
            return zone;
        }
    }
}
