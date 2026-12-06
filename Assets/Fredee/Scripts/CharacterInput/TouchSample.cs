using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>Backend-neutral snapshot of one finger, so touch code is written once.</summary>
    public struct TouchSample
    {
        public int FingerId;
        public Vector2 ScreenPosition;
        public bool Began;
        public bool Ended;
        public bool Active;
    }
}
