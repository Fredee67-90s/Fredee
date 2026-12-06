using Fredee.Bootstrap;
using Fredee.CharacterInput;
using Fredee.Core;
using Fredee.Motor;
using Fredee.Presentation;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Orchestrates one character's movement for one frame.
    /// <para>
    /// This class holds no movement rules of its own. It resolves dependencies, owns the
    /// shared <see cref="CharacterMovementState"/>, and calls each module in a fixed order:
    /// </para>
    /// <list type="number">
    /// <item>sample input</item>
    /// <item>resolve the camera-relative heading</item>
    /// <item>choose the gait</item>
    /// <item>turn the body</item>
    /// <item>update horizontal velocity</item>
    /// <item>update vertical velocity</item>
    /// <item>hand the result to the motor and read back what actually happened</item>
    /// <item>publish an animation snapshot</item>
    /// </list>
    /// <para>
    /// Jumping, air control, the Body Flicker and Sprint Clash arrive in later stages as
    /// additional steps between 6 and 7. Nothing already here has to change for them.
    /// </para>
    /// <para>
    /// There is deliberately no <c>Update</c> here. A single
    /// <see cref="CharacterUpdateDriver"/> ticks every character, which keeps the update
    /// order deterministic and keeps per-object Update call overhead off the mobile main
    /// thread.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Character Locomotion")]
    [DisallowMultipleComponent]
    public sealed class CharacterLocomotion : MonoBehaviour
    {
        [Header("Configuration")]
        [SerializeField] private LocomotionConfig _config;

        [Header("Dependencies (found automatically when left empty)")]
        [Tooltip("Component implementing ICharacterInputSource.")]
        [SerializeField] private MonoBehaviour _inputSourceBehaviour;

        [Tooltip("Component implementing ICameraYawProvider. Without one, headings are " +
                 "measured against world forward.")]
        [SerializeField] private MonoBehaviour _cameraYawProviderBehaviour;

        [SerializeField] private CharacterControllerMotor _motorComponent;
        [SerializeField] private CharacterPresentation _presentation;

        private ICharacterInputSource _input;
        private ICameraYawProvider _cameraYawProvider;
        private ICharacterMotor _motor;

        private readonly CharacterMovementState _state = new CharacterMovementState();

        private GaitSelector _gaitSelector;
        private FacingModule _facing;
        private GroundMovementModule _groundMovement;
        private GravityModule _gravity;

        private float _animationBlend;
        private bool _initialized;

        public CharacterMovementState State
        {
            get { return _state; }
        }

        public LocomotionConfig Config
        {
            get { return _config; }
        }

        public ICharacterMotor Motor
        {
            get { return _motor; }
        }

        public ICharacterInputSource InputSource
        {
            get { return _input; }
        }

        public CharacterPresentation Presentation
        {
            get { return _presentation; }
        }

        public GaitSelector GaitSelector
        {
            get { return _gaitSelector; }
        }

        /// <summary>Smoothed animator blend position, 0..3. Exposed for the debug HUD.</summary>
        public float AnimationBlend
        {
            get { return _animationBlend; }
        }

        private float CameraYaw
        {
            get { return _cameraYawProvider != null ? _cameraYawProvider.Yaw : 0f; }
        }

        private void Awake()
        {
            Initialize();
        }

        /// <summary>
        /// Wire this character up from code instead of from the inspector, for runtime
        /// spawning and for tests.
        /// <para>
        /// Create the GameObject inactive, add the components, call this, then activate it.
        /// Awake then finds everything already in place. Anything passed as null is still
        /// resolved automatically.
        /// </para>
        /// </summary>
        public void Configure(LocomotionConfig config,
                              ICharacterInputSource inputSource,
                              ICharacterMotor motor,
                              CharacterPresentation presentation = null,
                              ICameraYawProvider cameraYawProvider = null)
        {
            if (config != null) _config = config;
            if (inputSource != null) _input = inputSource;
            if (motor != null) _motor = motor;
            if (presentation != null) _presentation = presentation;
            if (cameraYawProvider != null) _cameraYawProvider = cameraYawProvider;

            _initialized = false;
            Initialize();
        }

        private void Initialize()
        {
            if (_initialized) return;

            // Only resolve what has not already been supplied, so Configure wins over the
            // automatic lookups.
            if (_motor == null)
            {
                if (_motorComponent == null) _motorComponent = GetComponent<CharacterControllerMotor>();
                _motor = _motorComponent;
            }

            if (_input == null)
            {
                _input = _inputSourceBehaviour as ICharacterInputSource;
                if (_input == null) _input = GetComponentInChildren<ICharacterInputSource>(true);
            }

            if (_cameraYawProvider == null)
            {
                _cameraYawProvider = _cameraYawProviderBehaviour as ICameraYawProvider;
                if (_cameraYawProvider == null) _cameraYawProvider = FindCameraYawProvider();
            }

            if (_presentation == null) _presentation = GetComponentInChildren<CharacterPresentation>(true);

            if (_config == null)
            {
                Debug.LogError(
                    "[Fredee] CharacterLocomotion on '" + name + "' has no LocomotionConfig. " +
                    "Movement is disabled. Run Fredee > Setup > Run Full Setup, or assign one.",
                    this);
                enabled = false;
                return;
            }

            _gaitSelector = new GaitSelector(_config);
            _facing = new FacingModule(_config);
            _groundMovement = new GroundMovementModule(_config);
            _gravity = new GravityModule(_config);

            _state.Reset();
            _state.FacingYaw = transform.eulerAngles.y;

            if (_presentation != null) _presentation.ApplyProfile(_motor);
            if (_motor != null)
            {
                _state.IsGrounded = _motor.IsGrounded;
                _state.WasGrounded = _state.IsGrounded;
                _state.GroundNormal = _motor.GroundNormal;
            }

            _initialized = true;
        }

        /// <summary>
        /// Finds the scene's camera yaw provider. Runs once at startup; a scene has a handful
        /// of cameras at most, so the scan cost never reaches a frame budget.
        /// </summary>
        private static ICameraYawProvider FindCameraYawProvider()
        {
#if UNITY_2023_1_OR_NEWER
            MonoBehaviour[] candidates = Object.FindObjectsByType<MonoBehaviour>(FindObjectsSortMode.None);
#else
            MonoBehaviour[] candidates = Object.FindObjectsOfType<MonoBehaviour>();
#endif
            for (int i = 0; i < candidates.Length; i++)
            {
                ICameraYawProvider provider = candidates[i] as ICameraYawProvider;
                if (provider != null) return provider;
            }
            return null;
        }

        private void OnEnable()
        {
            Initialize();
            if (_initialized) CharacterUpdateDriver.Register(this);
        }

        private void OnDisable()
        {
            CharacterUpdateDriver.Unregister(this);
        }

        /// <summary>
        /// Advance this character by one step. Called by the update driver, or directly by
        /// tests so movement can be stepped with an exact delta time.
        /// </summary>
        public void Tick(float deltaTime)
        {
            if (!_initialized || _motor == null || _input == null) return;

            deltaTime = Mathf.Min(deltaTime, _config.MaxDeltaTime);
            if (deltaTime <= 0f) return;

            // 1. input
            _input.Sample(deltaTime);
            MoveIntent intent = _input.Intent;

            // 2. camera-relative heading
            float magnitude;
            _state.DesiredDirection = CameraRelativeDirection.Resolve(intent.Move, CameraYaw, out magnitude);
            _state.InputMagnitude = magnitude;
            _state.SprintRequested = intent.SprintHeld;

            // 3. gait
            _gaitSelector.Tick(_state, deltaTime);

            // 4. body rotation
            _facing.Tick(_state, deltaTime);

            // 5. horizontal velocity
            _groundMovement.Tick(_state, deltaTime);

            // 6. vertical velocity
            _gravity.Tick(_state, deltaTime);

            // 7. hand off to physics, then reconcile with what the world allowed
            ApplyToMotor(deltaTime);

            // 8. tell the presentation layer what happened
            FeedAnimation(deltaTime);
        }

        private void ApplyToMotor(float deltaTime)
        {
            Vector3 planar = _state.PlanarVelocity;

            // Following the slope keeps the character glued to ramps instead of launching off
            // the top of them, and keeps uphill speed honest.
            if (_state.IsGrounded && _state.VerticalVelocity <= 0f)
                planar = MathUtil.ProjectOnSlope(planar, _state.GroundNormal);

            Vector3 velocity = planar;
            velocity.y += _state.VerticalVelocity;

            float intendedHorizontal = MathUtil.MagnitudeXZ(velocity);
            float intendedVertical = velocity.y;

            _motor.SetRotation(Quaternion.Euler(0f, _state.FacingYaw, 0f));
            _motor.Move(velocity, deltaTime);

            _state.WasGrounded = _state.IsGrounded;
            _state.IsGrounded = _motor.IsGrounded;
            _state.GroundNormal = _motor.GroundNormal;
            _state.GroundAngle = _motor.GroundAngle;
            _state.AchievedVelocity = _motor.Velocity;

            if (_state.IsGrounded)
            {
                _state.TimeGrounded += deltaTime;
                _state.TimeSinceGrounded = 0f;
            }
            else
            {
                _state.TimeGrounded = 0f;
                _state.TimeSinceGrounded += deltaTime;
            }

            ReconcileWithCollisions(intendedHorizontal, intendedVertical);
        }

        /// <summary>
        /// If a wall stopped the character, drop the stored speed to match.
        /// Without this the character banks up velocity while pressed against geometry and
        /// then shoots away the instant the wall clears.
        /// </summary>
        private void ReconcileWithCollisions(float intendedHorizontal, float intendedVertical)
        {
            if (intendedHorizontal > MathUtil.Epsilon)
            {
                float achievedHorizontal = MathUtil.MagnitudeXZ(_state.AchievedVelocity);
                // 5% tolerance: step offsets and depenetration cost a little speed legitimately.
                if (achievedHorizontal < intendedHorizontal * 0.95f)
                {
                    float scale = Mathf.Clamp01(achievedHorizontal / intendedHorizontal);
                    _state.PlanarVelocity *= scale;
                }
            }

            // Ceiling contact: we asked to rise and did not.
            if (!_state.IsGrounded && intendedVertical > 0f &&
                _state.AchievedVelocity.y < intendedVertical * 0.5f)
            {
                _state.VerticalVelocity = 0f;
            }
        }

        private void FeedAnimation(float deltaTime)
        {
            if (_presentation == null) return;

            float speed = _state.PlanarSpeed;

            float blendTarget = GaitBlendMath.SpeedToBlend(
                speed, _config.WalkSpeed, _config.RunSpeed, _config.SprintSpeed);

            _animationBlend = MathUtil.ExpSmooth(_animationBlend, blendTarget,
                                                 _config.AnimationBlendHalfLife, deltaTime);

            float speedMultiplier = 1f;
            CharacterProportionProfile profile = _presentation.Profile;
            if (profile != null)
            {
                float clipSpeed = GaitBlendMath.BlendToClipSpeed(
                    _animationBlend, profile.WalkClipSpeed, profile.RunClipSpeed, profile.SprintClipSpeed);
                speedMultiplier = GaitBlendMath.SpeedMultiplier(
                    speed, clipSpeed,
                    _config.MinAnimationSpeedMultiplier, _config.MaxAnimationSpeedMultiplier);
            }

            AnimationSnapshot snapshot = default(AnimationSnapshot);
            snapshot.GaitBlend = _animationBlend;
            snapshot.PlanarSpeed = speed;
            snapshot.SpeedMultiplier = speedMultiplier;
            snapshot.IsGrounded = _state.IsGrounded;
            snapshot.VerticalSpeed = _state.VerticalVelocity;
            snapshot.TurnRate = _state.TurnRate;
            snapshot.LocalMove = ToLocalMove(_state.DesiredDirection, _state.InputMagnitude);

            _presentation.Apply(snapshot, deltaTime);
        }

        private Vector2 ToLocalMove(Vector3 worldDirection, float magnitude)
        {
            if (worldDirection.sqrMagnitude < MathUtil.SqrEpsilon) return Vector2.zero;
            Vector3 forward = MathUtil.DirectionFromYaw(_state.FacingYaw);
            Vector3 right = new Vector3(forward.z, 0f, -forward.x);
            return new Vector2(Vector3.Dot(right, worldDirection), Vector3.Dot(forward, worldDirection)) * magnitude;
        }

        /// <summary>
        /// Place the character somewhere and clear its motion. Used by the test harness and
        /// by the reset control in the test scene.
        /// </summary>
        public void ResetTo(Vector3 position, float yaw)
        {
            Initialize();
            if (_motor == null) return;

            _motor.Teleport(position);
            _motor.SetRotation(Quaternion.Euler(0f, yaw, 0f));

            _state.Reset();
            _state.FacingYaw = yaw;
            _state.IsGrounded = _motor.IsGrounded;
            _state.WasGrounded = _state.IsGrounded;
            _animationBlend = 0f;

            if (_gaitSelector != null) _gaitSelector.ForceCancelSprint();
            if (_input != null) _input.FlushBufferedPresses();
        }
    }
}
