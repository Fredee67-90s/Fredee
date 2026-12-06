using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// Shared base for every concrete input source. Owns the press-buffer plumbing so each
    /// device implementation only has to answer "what is the device doing right now".
    /// </summary>
    public abstract class CharacterInputSource : MonoBehaviour, ICharacterInputSource
    {
        [Header("Buffering")]
        [Tooltip("How long a press stays available to the movement layer. 0.12-0.18s feels " +
                 "forgiving without feeling laggy.")]
        [SerializeField, Range(0f, 0.4f)] private float _pressBufferSeconds = 0.15f;

        [Header("Stick shaping")]
        [SerializeField, Range(0f, 0.5f)] private float _innerDeadzone = 0.14f;
        [SerializeField, Range(0.5f, 1f)] private float _outerLimit = 0.95f;

        protected MoveIntent Current;
        protected BufferedPress Jump;
        protected BufferedPress Dash;
        protected BufferedPress SideStepLeft;
        protected BufferedPress SideStepRight;

        public float PressBufferSeconds
        {
            get { return _pressBufferSeconds; }
        }

        public float InnerDeadzone
        {
            get { return _innerDeadzone; }
        }

        public float OuterLimit
        {
            get { return _outerLimit; }
        }

        public MoveIntent Intent
        {
            get { return Current; }
        }

        public void Sample(float deltaTime)
        {
            ReadDevice(deltaTime);
        }

        /// <summary>
        /// Read the underlying device and fill <see cref="Current"/> plus the press buffers.
        /// Called once per frame. Implementations must not allocate.
        /// </summary>
        protected abstract void ReadDevice(float deltaTime);

        public bool ConsumeJump()
        {
            return Jump.TryConsume();
        }

        public bool ConsumeDash()
        {
            return Dash.TryConsume();
        }

        public bool ConsumeSideStep(out float sign)
        {
            if (SideStepLeft.TryConsume())
            {
                sign = -1f;
                return true;
            }
            if (SideStepRight.TryConsume())
            {
                sign = 1f;
                return true;
            }
            sign = 0f;
            return false;
        }

        public virtual void FlushBufferedPresses()
        {
            Jump.Flush();
            Dash.Flush();
            SideStepLeft.Flush();
            SideStepRight.Flush();
        }
    }
}
