using Fredee.Core;
using UnityEngine;
#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
using UnityEngine.InputSystem;
#endif

namespace Fredee.CharacterInput
{
    /// <summary>
    /// Desktop/editor input: WASD + mouse, with gamepad support when the Input System
    /// package is the active handler.
    /// <para>
    /// Compiles against either input backend. Unity defines ENABLE_INPUT_SYSTEM when the
    /// Input System package is the active handler and ENABLE_LEGACY_INPUT_MANAGER for the old
    /// one; this file supports both so the project cannot arrive dead on first open whichever
    /// way Player Settings happens to be configured.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Input/Keyboard and Mouse Input Source")]
    public sealed class KeyboardMouseInputSource : CharacterInputSource
    {
        [Header("Look")]
        [SerializeField] private float _mouseYawSensitivity = 0.12f;
        [SerializeField] private float _mousePitchSensitivity = 0.10f;
        [SerializeField] private float _gamepadYawSensitivity = 160f;
        [SerializeField] private float _gamepadPitchSensitivity = 110f;
        [SerializeField] private bool _invertPitch;

        [Header("Behaviour")]
        [Tooltip("Hold right mouse button to steer the camera. Off means the camera always " +
                 "follows the mouse, which is handier while testing movement.")]
        [SerializeField] private bool _requireHoldToLook;

        protected override void ReadDevice(float deltaTime)
        {
            Vector2 move = Vector2.zero;
            Vector2 look = Vector2.zero;
            bool sprint = false;
            bool jumpDown = false;
            bool dashDown = false;
            bool stepLeftDown = false;
            bool stepRightDown = false;

#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
            Keyboard keyboard = Keyboard.current;
            if (keyboard != null)
            {
                if (keyboard.wKey.isPressed) move.y += 1f;
                if (keyboard.sKey.isPressed) move.y -= 1f;
                if (keyboard.dKey.isPressed) move.x += 1f;
                if (keyboard.aKey.isPressed) move.x -= 1f;
                sprint |= keyboard.leftShiftKey.isPressed;
                jumpDown |= keyboard.spaceKey.isPressed;
                dashDown |= keyboard.fKey.isPressed || keyboard.leftCtrlKey.isPressed;
                stepLeftDown |= keyboard.qKey.isPressed;
                stepRightDown |= keyboard.eKey.isPressed;
            }

            Mouse mouse = Mouse.current;
            if (mouse != null)
            {
                bool lookAllowed = !_requireHoldToLook || mouse.rightButton.isPressed;
                if (lookAllowed)
                {
                    Vector2 delta = mouse.delta.ReadValue();
                    look.x += delta.x * _mouseYawSensitivity;
                    look.y += delta.y * _mousePitchSensitivity;
                }
                dashDown |= mouse.middleButton.isPressed;
            }

            Gamepad pad = Gamepad.current;
            if (pad != null)
            {
                Vector2 stick = pad.leftStick.ReadValue();
                if (stick.sqrMagnitude > move.sqrMagnitude) move = stick;

                Vector2 rightStick = pad.rightStick.ReadValue();
                look.x += rightStick.x * _gamepadYawSensitivity * deltaTime;
                look.y += rightStick.y * _gamepadPitchSensitivity * deltaTime;

                sprint |= pad.leftStickButton.isPressed || pad.leftTrigger.ReadValue() > 0.5f;
                jumpDown |= pad.buttonSouth.isPressed;
                dashDown |= pad.buttonEast.isPressed || pad.rightTrigger.ReadValue() > 0.5f;
                stepLeftDown |= pad.leftShoulder.isPressed;
                stepRightDown |= pad.rightShoulder.isPressed;
            }
#elif ENABLE_LEGACY_INPUT_MANAGER
            if (Input.GetKey(KeyCode.W)) move.y += 1f;
            if (Input.GetKey(KeyCode.S)) move.y -= 1f;
            if (Input.GetKey(KeyCode.D)) move.x += 1f;
            if (Input.GetKey(KeyCode.A)) move.x -= 1f;
            sprint = Input.GetKey(KeyCode.LeftShift);
            jumpDown = Input.GetKey(KeyCode.Space);
            dashDown = Input.GetKey(KeyCode.F) || Input.GetKey(KeyCode.LeftControl) || Input.GetMouseButton(2);
            stepLeftDown = Input.GetKey(KeyCode.Q);
            stepRightDown = Input.GetKey(KeyCode.E);

            bool legacyLookAllowed = !_requireHoldToLook || Input.GetMouseButton(1);
            if (legacyLookAllowed)
            {
                look.x += Input.GetAxisRaw("Mouse X") * _mouseYawSensitivity * 10f;
                look.y += Input.GetAxisRaw("Mouse Y") * _mousePitchSensitivity * 10f;
            }
#endif

            if (move.sqrMagnitude > 1f) move.Normalize();
            if (_invertPitch) look.y = -look.y;

            float buffer = PressBufferSeconds;
            Jump.Update(jumpDown, buffer, deltaTime);
            Dash.Update(dashDown, buffer, deltaTime);
            SideStepLeft.Update(stepLeftDown, buffer, deltaTime);
            SideStepRight.Update(stepRightDown, buffer, deltaTime);

            Current.Move = MathUtil.ApplyRadialDeadzone(move, InnerDeadzone, OuterLimit);
            Current.Look = look;
            Current.SprintHeld = sprint;
            Current.JumpHeld = jumpDown;
        }
    }
}
