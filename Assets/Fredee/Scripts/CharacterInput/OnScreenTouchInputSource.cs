using Fredee.Core;
using UnityEngine;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// Mobile input: a floating virtual stick on the left, camera drag and action buttons on
    /// the right. Produces exactly the same <see cref="MoveIntent"/> as the keyboard source,
    /// so the movement layer cannot tell them apart.
    /// <para>
    /// Sprint is entered by pushing the stick past the outer ring and holding it there, the
    /// convention most mobile action games use, and also by an optional sprint button.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Input/On-Screen Touch Input Source")]
    public sealed class OnScreenTouchInputSource : CharacterInputSource
    {
        [Header("Virtual stick")]
        [Tooltip("Fraction of screen width, from the left edge, that acts as the stick area.")]
        [SerializeField, Range(0.2f, 0.8f)] private float _stickAreaWidth = 0.5f;

        [Tooltip("Drag distance for full stick deflection, as a fraction of screen height.")]
        [SerializeField, Range(0.04f, 0.3f)] private float _stickRadius = 0.11f;

        [Tooltip("Stick deflection the character must exceed to run rather than walk is set in " +
                 "the locomotion config; this is the extra push that requests the Naruto sprint.")]
        [SerializeField, Range(0.7f, 1f)] private float _sprintStickThreshold = 0.93f;

        [SerializeField, Range(0f, 0.6f)] private float _sprintStickHoldTime = 0.12f;

        [Header("Camera drag")]
        [SerializeField] private float _dragYawSensitivity = 0.14f;
        [SerializeField] private float _dragPitchSensitivity = 0.11f;
        [SerializeField] private bool _invertPitch;

        [Header("Buttons (normalized screen space)")]
        [SerializeField] private TouchButtonZone _jumpButton = TouchButtonZone.Create(0.90f, 0.16f, 0.07f, 0.09f);
        [SerializeField] private TouchButtonZone _dashButton = TouchButtonZone.Create(0.76f, 0.26f, 0.07f, 0.09f);
        [SerializeField] private TouchButtonZone _sprintButton = TouchButtonZone.Create(0.90f, 0.40f, 0.06f, 0.08f);
        [SerializeField] private TouchButtonZone _sideStepLeftButton = TouchButtonZone.Create(0.63f, 0.13f, 0.055f, 0.07f);
        [SerializeField] private TouchButtonZone _sideStepRightButton = TouchButtonZone.Create(0.76f, 0.07f, 0.055f, 0.07f);

        [Header("Stick visuals (optional)")]
        [SerializeField] private RectTransform _stickBase;
        [SerializeField] private RectTransform _stickKnob;
        [SerializeField] private bool _hideStickWhenIdle = true;

        [Header("Editor")]
        [Tooltip("Lets the mouse stand in for one finger so the touch layout can be tested " +
                 "in the editor.")]
        [SerializeField] private bool _emulateTouchWithMouse = true;

        private readonly TouchSample[] _touches = new TouchSample[TouchReader.MaxTouches];

        private int _stickFinger = int.MinValue;
        private Vector2 _stickOrigin;
        private Vector2 _stickCurrent;

        private int _lookFinger = int.MinValue;
        private Vector2 _lookLastPosition;

        private int _sprintFinger = int.MinValue;
        private float _sprintStickTimer;

        public Vector2 StickValue
        {
            get { return Current.Move; }
        }

        public bool StickActive
        {
            get { return _stickFinger != int.MinValue; }
        }

        protected override void ReadDevice(float deltaTime)
        {
            float screenWidth = Screen.width;
            float screenHeight = Screen.height;
            float radiusPixels = Mathf.Max(1f, _stickRadius * screenHeight);
            float stickBoundary = _stickAreaWidth * screenWidth;

            int count = TouchReader.Read(_touches, _emulateTouchWithMouse && Application.isEditor);

            Vector2 look = Vector2.zero;
            bool jumpDown = false;
            bool dashDown = false;
            bool sprintButtonDown = false;
            bool stepLeftDown = false;
            bool stepRightDown = false;

            bool stickStillDown = false;
            bool lookStillDown = false;

            for (int i = 0; i < count; i++)
            {
                TouchSample touch = _touches[i];

                // --- continue tracking fingers we already own -------------------------
                if (touch.FingerId == _stickFinger)
                {
                    if (touch.Ended)
                    {
                        _stickFinger = int.MinValue;
                    }
                    else
                    {
                        stickStillDown = true;
                        _stickCurrent = touch.ScreenPosition;
                    }
                    continue;
                }

                if (touch.FingerId == _lookFinger)
                {
                    if (touch.Ended)
                    {
                        _lookFinger = int.MinValue;
                    }
                    else
                    {
                        lookStillDown = true;
                        Vector2 delta = touch.ScreenPosition - _lookLastPosition;
                        _lookLastPosition = touch.ScreenPosition;
                        look.x += delta.x * _dragYawSensitivity;
                        look.y += delta.y * _dragPitchSensitivity;
                    }
                    continue;
                }

                if (touch.FingerId == _sprintFinger)
                {
                    if (touch.Ended) _sprintFinger = int.MinValue;
                    else sprintButtonDown = true;
                    continue;
                }

                // --- buttons are evaluated while held, not only on the press frame ----
                if (_jumpButton.Contains(touch.ScreenPosition, screenWidth, screenHeight))
                {
                    jumpDown = true;
                    continue;
                }
                if (_dashButton.Contains(touch.ScreenPosition, screenWidth, screenHeight))
                {
                    dashDown = true;
                    continue;
                }
                if (_sprintButton.Contains(touch.ScreenPosition, screenWidth, screenHeight))
                {
                    sprintButtonDown = true;
                    if (touch.Began) _sprintFinger = touch.FingerId;
                    continue;
                }
                if (_sideStepLeftButton.Contains(touch.ScreenPosition, screenWidth, screenHeight))
                {
                    stepLeftDown = true;
                    continue;
                }
                if (_sideStepRightButton.Contains(touch.ScreenPosition, screenWidth, screenHeight))
                {
                    stepRightDown = true;
                    continue;
                }

                // --- unclaimed new finger: stick on the left, camera on the right ------
                if (!touch.Began) continue;

                if (touch.ScreenPosition.x <= stickBoundary && _stickFinger == int.MinValue)
                {
                    _stickFinger = touch.FingerId;
                    _stickOrigin = touch.ScreenPosition;
                    _stickCurrent = touch.ScreenPosition;
                    stickStillDown = true;
                }
                else if (_lookFinger == int.MinValue)
                {
                    _lookFinger = touch.FingerId;
                    _lookLastPosition = touch.ScreenPosition;
                    lookStillDown = true;
                }
            }

            if (!stickStillDown) _stickFinger = int.MinValue;
            if (!lookStillDown) _lookFinger = int.MinValue;

            // --- resolve the stick ---------------------------------------------------
            Vector2 move = Vector2.zero;
            if (_stickFinger != int.MinValue)
            {
                Vector2 offset = _stickCurrent - _stickOrigin;
                float distance = offset.magnitude;

                // Let the origin trail the finger so a long drag never runs out of travel.
                if (distance > radiusPixels)
                {
                    _stickOrigin += offset * ((distance - radiusPixels) / distance);
                    offset = _stickCurrent - _stickOrigin;
                    distance = radiusPixels;
                }

                move = offset / radiusPixels;
                if (move.sqrMagnitude > 1f) move.Normalize();

                if (move.magnitude >= _sprintStickThreshold) _sprintStickTimer += deltaTime;
                else _sprintStickTimer = 0f;
            }
            else
            {
                _sprintStickTimer = 0f;
            }

            bool sprintFromStick = _sprintStickTimer >= _sprintStickHoldTime;

            if (_invertPitch) look.y = -look.y;

            float buffer = PressBufferSeconds;
            Jump.Update(jumpDown, buffer, deltaTime);
            Dash.Update(dashDown, buffer, deltaTime);
            SideStepLeft.Update(stepLeftDown, buffer, deltaTime);
            SideStepRight.Update(stepRightDown, buffer, deltaTime);

            Current.Move = MathUtil.ApplyRadialDeadzone(move, InnerDeadzone, OuterLimit);
            Current.Look = look;
            Current.SprintHeld = sprintFromStick || sprintButtonDown;
            Current.JumpHeld = jumpDown;

            UpdateStickVisuals(radiusPixels);
        }

        private void UpdateStickVisuals(float radiusPixels)
        {
            bool active = _stickFinger != int.MinValue;

            if (_stickBase != null)
            {
                if (_hideStickWhenIdle && _stickBase.gameObject.activeSelf != active)
                    _stickBase.gameObject.SetActive(active);
                if (active) _stickBase.position = new Vector3(_stickOrigin.x, _stickOrigin.y, 0f);
            }

            if (_stickKnob != null)
            {
                if (_hideStickWhenIdle && _stickKnob.gameObject.activeSelf != active)
                    _stickKnob.gameObject.SetActive(active);
                if (active)
                {
                    Vector2 knob = _stickOrigin + Current.Move * radiusPixels;
                    _stickKnob.position = new Vector3(knob.x, knob.y, 0f);
                }
            }
        }
    }
}
