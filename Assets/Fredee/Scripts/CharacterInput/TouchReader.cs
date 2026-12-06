using UnityEngine;
#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.Controls;
#endif

namespace Fredee.CharacterInput
{
    /// <summary>
    /// Reads fingers from whichever input backend is active into a caller-owned buffer.
    /// Never allocates, so it is safe to call every frame on Android.
    /// </summary>
    public static class TouchReader
    {
        public const int MaxTouches = 10;

        /// <summary>
        /// Fills <paramref name="buffer"/> and returns how many entries are valid.
        /// Optionally emulates a single finger with the mouse, which makes the on-screen
        /// controls testable in the editor without a device.
        /// </summary>
        public static int Read(TouchSample[] buffer, bool emulateWithMouse)
        {
            int count = 0;

#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
            Touchscreen screen = Touchscreen.current;
            if (screen != null)
            {
                var touches = screen.touches;
                for (int i = 0; i < touches.Count && count < buffer.Length; i++)
                {
                    TouchControl touch = touches[i];
                    UnityEngine.InputSystem.TouchPhase phase = touch.phase.ReadValue();
                    bool began = phase == UnityEngine.InputSystem.TouchPhase.Began;
                    bool ended = phase == UnityEngine.InputSystem.TouchPhase.Ended ||
                                 phase == UnityEngine.InputSystem.TouchPhase.Canceled;
                    bool active = began || ended ||
                                  phase == UnityEngine.InputSystem.TouchPhase.Moved ||
                                  phase == UnityEngine.InputSystem.TouchPhase.Stationary;
                    if (!active) continue;

                    buffer[count].FingerId = touch.touchId.ReadValue();
                    buffer[count].ScreenPosition = touch.position.ReadValue();
                    buffer[count].Began = began;
                    buffer[count].Ended = ended;
                    buffer[count].Active = !ended;
                    count++;
                }
            }

            if (emulateWithMouse && count == 0)
            {
                Mouse mouse = Mouse.current;
                if (mouse != null && (mouse.leftButton.isPressed || mouse.leftButton.wasReleasedThisFrame))
                {
                    buffer[count].FingerId = -1;
                    buffer[count].ScreenPosition = mouse.position.ReadValue();
                    buffer[count].Began = mouse.leftButton.wasPressedThisFrame;
                    buffer[count].Ended = mouse.leftButton.wasReleasedThisFrame;
                    buffer[count].Active = mouse.leftButton.isPressed;
                    count++;
                }
            }
#elif ENABLE_LEGACY_INPUT_MANAGER
            int touchCount = Input.touchCount;
            for (int i = 0; i < touchCount && count < buffer.Length; i++)
            {
                Touch touch = Input.GetTouch(i);
                buffer[count].FingerId = touch.fingerId;
                buffer[count].ScreenPosition = touch.position;
                buffer[count].Began = touch.phase == UnityEngine.TouchPhase.Began;
                buffer[count].Ended = touch.phase == UnityEngine.TouchPhase.Ended ||
                                      touch.phase == UnityEngine.TouchPhase.Canceled;
                buffer[count].Active = !buffer[count].Ended;
                count++;
            }

            if (emulateWithMouse && count == 0 &&
                (Input.GetMouseButton(0) || Input.GetMouseButtonUp(0)))
            {
                buffer[count].FingerId = -1;
                buffer[count].ScreenPosition = Input.mousePosition;
                buffer[count].Began = Input.GetMouseButtonDown(0);
                buffer[count].Ended = Input.GetMouseButtonUp(0);
                buffer[count].Active = Input.GetMouseButton(0);
                count++;
            }
#endif
            return count;
        }
    }
}
