using System.Text;
using Fredee.Locomotion;
using UnityEngine;
#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
using UnityEngine.InputSystem;
#endif

namespace Fredee.Debugging
{
    /// <summary>
    /// On-screen readout of the numbers that matter while tuning movement, plus frame timing.
    /// <para>
    /// This exists so movement problems can be reported precisely. "The sprint feels wrong"
    /// is hard to act on; "gait says Sprint but speed is stuck at 5.6 and the blend sits at
    /// 2.0" is a bug report that points straight at a line of code.
    /// </para>
    /// <para>
    /// The string is rebuilt a few times a second rather than every frame, and the whole
    /// component should be switched off when measuring performance: <c>OnGUI</c> itself costs
    /// a measurable amount on mobile.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Debugging/Movement Debug HUD")]
    public sealed class MovementDebugHud : MonoBehaviour
    {
        [SerializeField] private CharacterLocomotion _target;

        [Header("Display")]
        [SerializeField] private bool _visible = true;
        [SerializeField, Range(0.05f, 1f)] private float _refreshInterval = 0.1f;
        [SerializeField, Range(10, 40)] private int _fontSize = 16;
        [SerializeField] private Vector2 _screenOffset = new Vector2(12f, 12f);

        [Header("Toggle")]
        [Tooltip("F1 on desktop, or this many simultaneous fingers on a phone.")]
        [SerializeField, Range(2, 5)] private int _touchFingersToToggle = 3;

        private readonly StringBuilder _builder = new StringBuilder(512);
        private string _cached = string.Empty;
        private float _refreshTimer;

        // Frame timing over a rolling window.
        private const int SampleCount = 120;
        private readonly float[] _frameTimes = new float[SampleCount];
        private int _sampleIndex;
        private int _samplesFilled;

        private GUIStyle _style;
        private bool _toggleLatched;

        public void SetTarget(CharacterLocomotion target)
        {
            _target = target;
        }

        private void Update()
        {
            RecordFrameTime(Time.unscaledDeltaTime);
            HandleToggle();

            _refreshTimer -= Time.unscaledDeltaTime;
            if (_refreshTimer <= 0f)
            {
                _refreshTimer = _refreshInterval;
                Rebuild();
            }
        }

        private void RecordFrameTime(float unscaledDeltaTime)
        {
            _frameTimes[_sampleIndex] = unscaledDeltaTime;
            _sampleIndex = (_sampleIndex + 1) % SampleCount;
            if (_samplesFilled < SampleCount) _samplesFilled++;
        }

        private void HandleToggle()
        {
            bool pressed = false;

#if ENABLE_INPUT_SYSTEM && FREDEE_INPUTSYSTEM
            if (Keyboard.current != null) pressed = Keyboard.current.f1Key.wasPressedThisFrame;
            if (Touchscreen.current != null)
            {
                int active = 0;
                var touches = Touchscreen.current.touches;
                for (int i = 0; i < touches.Count; i++)
                    if (touches[i].press.isPressed) active++;
                if (active >= _touchFingersToToggle)
                {
                    if (!_toggleLatched) pressed = true;
                    _toggleLatched = true;
                }
                else
                {
                    _toggleLatched = false;
                }
            }
#elif ENABLE_LEGACY_INPUT_MANAGER
            pressed = Input.GetKeyDown(KeyCode.F1);
            if (Input.touchCount >= _touchFingersToToggle)
            {
                if (!_toggleLatched) pressed = true;
                _toggleLatched = true;
            }
            else
            {
                _toggleLatched = false;
            }
#endif

            if (pressed) _visible = !_visible;
        }

        private void Rebuild()
        {
            _builder.Length = 0;

            AppendFrameTiming();

            if (_target == null)
            {
                _builder.Append("\nNo CharacterLocomotion assigned to the HUD.");
                _cached = _builder.ToString();
                return;
            }

            CharacterMovementState state = _target.State;
            LocomotionConfig config = _target.Config;

            _builder.Append("\n-- Movement --");
            _builder.Append("\nGait        : ").Append(state.Gait.ToString());
            _builder.Append("\nSpeed       : ").Append(state.PlanarSpeed.ToString("F2")).Append(" m/s");

            if (config != null)
            {
                _builder.Append("   (walk ").Append(config.WalkSpeed.ToString("F1"))
                        .Append(" / run ").Append(config.RunSpeed.ToString("F1"))
                        .Append(" / sprint ").Append(config.SprintSpeed.ToString("F1")).Append(')');
            }

            _builder.Append("\nAnim blend  : ").Append(_target.AnimationBlend.ToString("F2"))
                    .Append("  (0 idle, 1 walk, 2 run, 3 sprint)");
            _builder.Append("\nInput mag   : ").Append(state.InputMagnitude.ToString("F2"));
            _builder.Append("\nSprint req  : ").Append(state.SprintRequested ? "yes" : "no");
            _builder.Append("   engaged ").Append(state.SprintTime > 0f
                ? state.SprintTime.ToString("F2") + "s"
                : "no");
            _builder.Append("\nFacing yaw  : ").Append(state.FacingYaw.ToString("F0")).Append((char)176);
            _builder.Append("   turn ").Append(state.TurnRate.ToString("F0")).Append((char)176).Append("/s");
            _builder.Append("\nHard turn   : ").Append(state.IsHardTurning ? "BRAKING" : "no");

            _builder.Append("\n\n-- Ground --");
            _builder.Append("\nGrounded    : ").Append(state.IsGrounded ? "yes" : "no");
            _builder.Append("   slope ").Append(state.GroundAngle.ToString("F0")).Append((char)176);
            _builder.Append("\nVert speed  : ").Append(state.VerticalVelocity.ToString("F2")).Append(" m/s");
            _builder.Append("\nAirborne    : ").Append(state.TimeSinceGrounded.ToString("F2")).Append('s');

            _builder.Append("\n\n-- Reality check --");
            _builder.Append("\nAchieved    : ")
                    .Append(new Vector2(state.AchievedVelocity.x, state.AchievedVelocity.z).magnitude.ToString("F2"))
                    .Append(" m/s horizontal");
            _builder.Append("\nPosition    : ").Append(_target.transform.position.ToString("F1"));

            _builder.Append("\n\nF1 or ").Append(_touchFingersToToggle).Append(" fingers: toggle HUD");

            _cached = _builder.ToString();
        }

        private void AppendFrameTiming()
        {
            if (_samplesFilled == 0)
            {
                _builder.Append("-- Frame --\ncollecting...");
                return;
            }

            float total = 0f;
            float worst = 0f;
            for (int i = 0; i < _samplesFilled; i++)
            {
                float sample = _frameTimes[i];
                total += sample;
                if (sample > worst) worst = sample;
            }

            float averageMs = (total / _samplesFilled) * 1000f;
            float worstMs = worst * 1000f;
            float fps = averageMs > 0.0001f ? 1000f / averageMs : 0f;

            _builder.Append("-- Frame --");
            _builder.Append("\nAvg ").Append(averageMs.ToString("F1")).Append(" ms  (")
                    .Append(fps.ToString("F0")).Append(" fps)");
            _builder.Append("\nWorst ").Append(worstMs.ToString("F1")).Append(" ms over ")
                    .Append(_samplesFilled).Append(" frames");
        }

        private void OnGUI()
        {
            if (!_visible || string.IsNullOrEmpty(_cached)) return;

            if (_style == null)
            {
                _style = new GUIStyle(GUI.skin.label);
                _style.alignment = TextAnchor.UpperLeft;
                _style.wordWrap = false;
            }

            _style.fontSize = _fontSize;

            // Drawn twice to stay legible against both bright sky and dark geometry.
            Rect shadow = new Rect(_screenOffset.x + 1f, _screenOffset.y + 1f, 640f, 640f);
            Rect main = new Rect(_screenOffset.x, _screenOffset.y, 640f, 640f);

            Color previous = _style.normal.textColor;
            _style.normal.textColor = new Color(0f, 0f, 0f, 0.7f);
            GUI.Label(shadow, _cached, _style);
            _style.normal.textColor = Color.white;
            GUI.Label(main, _cached, _style);
            _style.normal.textColor = previous;
        }
    }
}
