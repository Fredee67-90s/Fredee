using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// Merges several input sources into one, so a build can carry both the keyboard source
    /// and the on-screen touch source and simply respond to whichever the player uses.
    /// That means the Android layout is testable in the editor without swapping components.
    /// <para>
    /// Movement wins by magnitude, presses are OR-ed, look deltas are summed.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Input/Character Input Router")]
    public sealed class CharacterInputRouter : MonoBehaviour, ICharacterInputSource
    {
        [Tooltip("Sources to merge. Order only matters for tie-breaking the sprint flag.")]
        [SerializeField] private CharacterInputSource[] _sources = new CharacterInputSource[0];

        private MoveIntent _intent;

        public MoveIntent Intent
        {
            get { return _intent; }
        }

        public void SetSources(CharacterInputSource[] sources)
        {
            _sources = sources != null ? sources : new CharacterInputSource[0];
        }

        public void Sample(float deltaTime)
        {
            MoveIntent merged = MoveIntent.None;
            float bestMagnitude = 0f;

            for (int i = 0; i < _sources.Length; i++)
            {
                CharacterInputSource source = _sources[i];
                if (source == null || !source.enabled) continue;

                source.Sample(deltaTime);
                MoveIntent intent = source.Intent;

                float magnitude = intent.Move.sqrMagnitude;
                if (magnitude > bestMagnitude)
                {
                    bestMagnitude = magnitude;
                    merged.Move = intent.Move;
                }

                merged.Look += intent.Look;
                merged.SprintHeld |= intent.SprintHeld;
                merged.JumpHeld |= intent.JumpHeld;
            }

            _intent = merged;
        }

        public bool ConsumeJump()
        {
            bool consumed = false;
            for (int i = 0; i < _sources.Length; i++)
                if (_sources[i] != null && _sources[i].ConsumeJump()) consumed = true;
            return consumed;
        }

        public bool ConsumeDash()
        {
            bool consumed = false;
            for (int i = 0; i < _sources.Length; i++)
                if (_sources[i] != null && _sources[i].ConsumeDash()) consumed = true;
            return consumed;
        }

        public bool ConsumeSideStep(out float sign)
        {
            sign = 0f;
            bool consumed = false;
            for (int i = 0; i < _sources.Length; i++)
            {
                if (_sources[i] == null) continue;
                float localSign;
                if (_sources[i].ConsumeSideStep(out localSign))
                {
                    sign = localSign;
                    consumed = true;
                }
            }
            return consumed;
        }

        public void FlushBufferedPresses()
        {
            for (int i = 0; i < _sources.Length; i++)
                if (_sources[i] != null) _sources[i].FlushBufferedPresses();
        }
    }
}
