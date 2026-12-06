using System;
using System.Collections;
using System.Collections.Generic;

namespace UnityEngine.InputSystem.Utilities
{
    public struct ReadOnlyArray<T> : IEnumerable<T>
    {
        public int Count { get { return 0; } }
        public T this[int index] { get { return default(T); } }
        public IEnumerator<T> GetEnumerator() { return null; }
        IEnumerator IEnumerable.GetEnumerator() { return null; }
    }
}

namespace UnityEngine.InputSystem.Controls
{
    public class InputControl
    {
        public string name { get { return ""; } }
    }

    public class InputControl<T> : InputControl
    {
        public T ReadValue() { return default(T); }
    }

    public class AxisControl : InputControl<float> { }

    public class ButtonControl : AxisControl
    {
        public bool isPressed { get { return false; } }
        public bool wasPressedThisFrame { get { return false; } }
        public bool wasReleasedThisFrame { get { return false; } }
    }

    public class Vector2Control : InputControl<UnityEngine.Vector2> { }

    public class IntegerControl : InputControl<int> { }

    public class TouchPhaseControl : InputControl<UnityEngine.InputSystem.TouchPhase> { }

    public class TouchControl : InputControl
    {
        public IntegerControl touchId { get { return null; } }
        public Vector2Control position { get { return null; } }
        public Vector2Control delta { get { return null; } }
        public TouchPhaseControl phase { get { return null; } }
        public ButtonControl press { get { return null; } }
    }
}

namespace UnityEngine.InputSystem
{
    public enum TouchPhase { None, Began, Moved, Ended, Canceled, Stationary }

    public class InputDevice { }

    public class Keyboard : InputDevice
    {
        public static Keyboard current { get { return null; } }
        public Controls.ButtonControl this[Key key] { get { return null; } }
        public Controls.ButtonControl wKey { get { return null; } }
        public Controls.ButtonControl aKey { get { return null; } }
        public Controls.ButtonControl sKey { get { return null; } }
        public Controls.ButtonControl dKey { get { return null; } }
        public Controls.ButtonControl qKey { get { return null; } }
        public Controls.ButtonControl eKey { get { return null; } }
        public Controls.ButtonControl fKey { get { return null; } }
        public Controls.ButtonControl spaceKey { get { return null; } }
        public Controls.ButtonControl leftShiftKey { get { return null; } }
        public Controls.ButtonControl leftCtrlKey { get { return null; } }
        public Controls.ButtonControl leftAltKey { get { return null; } }
        public Controls.ButtonControl f1Key { get { return null; } }
    }

    public enum Key { None = 0, W, A, S, D, Q, E, F, Space, LeftShift, LeftCtrl, LeftAlt, F1 }

    public class Mouse : InputDevice
    {
        public static Mouse current { get { return null; } }
        public Controls.Vector2Control position { get { return null; } }
        public Controls.Vector2Control delta { get { return null; } }
        public Controls.ButtonControl leftButton { get { return null; } }
        public Controls.ButtonControl rightButton { get { return null; } }
        public Controls.ButtonControl middleButton { get { return null; } }
    }

    public class Gamepad : InputDevice
    {
        public static Gamepad current { get { return null; } }
        public Controls.Vector2Control leftStick { get { return null; } }
        public Controls.Vector2Control rightStick { get { return null; } }
        public Controls.ButtonControl leftStickButton { get { return null; } }
        public Controls.ButtonControl rightStickButton { get { return null; } }
        public Controls.AxisControl leftTrigger { get { return null; } }
        public Controls.AxisControl rightTrigger { get { return null; } }
        public Controls.ButtonControl buttonSouth { get { return null; } }
        public Controls.ButtonControl buttonEast { get { return null; } }
        public Controls.ButtonControl buttonNorth { get { return null; } }
        public Controls.ButtonControl buttonWest { get { return null; } }
        public Controls.ButtonControl leftShoulder { get { return null; } }
        public Controls.ButtonControl rightShoulder { get { return null; } }
    }

    public class Touchscreen : InputDevice
    {
        public static Touchscreen current { get { return null; } }
        public Utilities.ReadOnlyArray<Controls.TouchControl> touches
        {
            get { return default(Utilities.ReadOnlyArray<Controls.TouchControl>); }
        }
        public Controls.TouchControl primaryTouch { get { return null; } }
    }
}
