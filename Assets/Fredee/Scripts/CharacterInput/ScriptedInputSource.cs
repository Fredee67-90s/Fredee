using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// An input source driven from code instead of a device. Two uses:
    /// automated play-mode tests, and the second local character used to test Sprint Clash
    /// before any networking exists.
    /// </summary>
    [AddComponentMenu("Fredee/Input/Scripted Input Source")]
    public sealed class ScriptedInputSource : CharacterInputSource
    {
        [Header("Scripted intent")]
        [SerializeField] private Vector2 _move;
        [SerializeField] private bool _sprint;
        [SerializeField] private Vector2 _look;

        public void SetMove(Vector2 cameraSpaceMove)
        {
            _move = Vector2.ClampMagnitude(cameraSpaceMove, 1f);
        }

        public void SetSprint(bool sprint)
        {
            _sprint = sprint;
        }

        public void SetLook(Vector2 look)
        {
            _look = look;
        }

        public void QueueJump()
        {
            Jump.Press(PressBufferSeconds);
        }

        public void QueueDash()
        {
            Dash.Press(PressBufferSeconds);
        }

        public void QueueSideStep(float sign)
        {
            if (sign < 0f) SideStepLeft.Press(PressBufferSeconds);
            else SideStepRight.Press(PressBufferSeconds);
        }

        /// <summary>Clears movement and look but leaves buffered presses alone.</summary>
        public void Idle()
        {
            _move = Vector2.zero;
            _look = Vector2.zero;
            _sprint = false;
        }

        protected override void ReadDevice(float deltaTime)
        {
            Jump.Tick(deltaTime);
            Dash.Tick(deltaTime);
            SideStepLeft.Tick(deltaTime);
            SideStepRight.Tick(deltaTime);

            Current.Move = _move;
            Current.Look = _look;
            Current.SprintHeld = _sprint;
            Current.JumpHeld = false;
        }
    }
}
