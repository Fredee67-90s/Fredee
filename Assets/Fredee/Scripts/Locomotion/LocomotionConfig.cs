using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Every tunable number for ground locomotion, as an asset so the feel can be iterated
    /// on without recompiling, and so chibi and normal-proportion characters can share or
    /// diverge from one profile.
    /// </summary>
    [CreateAssetMenu(menuName = "Fredee/Locomotion Config", fileName = "LocomotionConfig")]
    public sealed class LocomotionConfig : ScriptableObject
    {
        [Header("Speeds (metres per second)")]
        [SerializeField, Min(0f)] private float _walkSpeed = 1.9f;
        [SerializeField, Min(0f)] private float _runSpeed = 5.6f;
        [Tooltip("Naruto arms-back sprint. Deliberately far above run speed so the sprint " +
                 "reads as a distinct mechanic rather than a faster run.")]
        [SerializeField, Min(0f)] private float _sprintSpeed = 10f;

        [Header("Acceleration")]
        [Tooltip("Acceleration toward walk/run target speed.")]
        [SerializeField, Min(0.1f)] private float _acceleration = 42f;
        [Tooltip("Acceleration while in sprint. Lower than run so the sprint has weight and " +
                 "a visible wind-up.")]
        [SerializeField, Min(0.1f)] private float _sprintAcceleration = 24f;
        [Tooltip("Deceleration when the stick is released or the target speed drops.")]
        [SerializeField, Min(0.1f)] private float _deceleration = 34f;

        [Header("Direction changes")]
        [Tooltip("Turn rate in degrees per second, per gait: Idle, Walk, Run, Sprint. " +
                 "Sprint turns slowest, which is what makes it feel committed.")]
        [SerializeField] private float _idleTurnRate = 1080f;
        [SerializeField] private float _walkTurnRate = 760f;
        [SerializeField] private float _runTurnRate = 520f;
        [SerializeField] private float _sprintTurnRate = 250f;

        [Tooltip("Angle between current heading and desired heading above which the character " +
                 "brakes instead of arcing. Produces a plant-and-pivot rather than ice skating.")]
        [SerializeField, Range(60f, 180f)] private float _hardTurnAngle = 130f;
        [Tooltip("Extra deceleration applied during a hard turn.")]
        [SerializeField, Range(1f, 5f)] private float _hardTurnBrakeMultiplier = 2.4f;

        [Header("Input shaping")]
        [Tooltip("Stick magnitude below this walks, above it runs.")]
        [SerializeField, Range(0.05f, 0.95f)] private float _walkThreshold = 0.55f;
        [Tooltip("Minimum stick magnitude required to enter the sprint.")]
        [SerializeField, Range(0.1f, 1f)] private float _sprintEntryMagnitude = 0.75f;
        [Tooltip("Sprint conditions must hold this long before the sprint engages. Stops the " +
                 "sprint from flickering on during a quick tap.")]
        [SerializeField, Range(0f, 0.6f)] private float _sprintEntryDelay = 0.1f;
        [Tooltip("Maximum angle between the character's heading and the stick direction that " +
                 "still allows a sprint. You cannot sprint sideways.")]
        [SerializeField, Range(10f, 180f)] private float _sprintMaxHeadingError = 70f;
        [Tooltip("Grace period before the sprint drops when conditions briefly lapse, so a " +
                 "small stick wobble does not break the sprint.")]
        [SerializeField, Range(0f, 0.8f)] private float _sprintExitGrace = 0.18f;

        [Header("Vertical")]
        [Tooltip("Stronger than real gravity. Anime jumps rise and fall fast.")]
        [SerializeField] private float _gravity = -28f;
        [SerializeField, Min(1f)] private float _maxFallSpeed = 42f;
        [Tooltip("Downward velocity held while grounded to keep the capsule in contact over " +
                 "bumps and down slopes.")]
        [SerializeField, Min(0f)] private float _groundStickSpeed = 5f;

        [Header("Grounding tolerance")]
        [Tooltip("How long after leaving the ground the character still counts as grounded " +
                 "for locomotion purposes. Also feeds coyote-time jumping in stage 2.")]
        [SerializeField, Range(0f, 0.3f)] private float _coyoteTime = 0.1f;

        [Header("Animation matching")]
        [Tooltip("How quickly the animator's blend parameter chases the real speed. Small " +
                 "values are responsive, larger values are smoother. 0.04-0.08 is the sweet spot.")]
        [SerializeField, Range(0.005f, 0.3f)] private float _animationBlendHalfLife = 0.055f;
        [Tooltip("Clamp on animation playback scaling used to kill foot sliding.")]
        [SerializeField, Range(0.25f, 1f)] private float _minAnimationSpeedMultiplier = 0.7f;
        [SerializeField, Range(1f, 2.5f)] private float _maxAnimationSpeedMultiplier = 1.45f;

        [Header("Simulation")]
        [Tooltip("Longest frame the character simulates in one step. Caps the damage a hitch " +
                 "or a breakpoint can do to movement.")]
        [SerializeField, Range(0.02f, 0.2f)] private float _maxDeltaTime = 0.05f;

        public float WalkSpeed { get { return _walkSpeed; } }
        public float RunSpeed { get { return _runSpeed; } }
        public float SprintSpeed { get { return _sprintSpeed; } }
        public float Acceleration { get { return _acceleration; } }
        public float SprintAcceleration { get { return _sprintAcceleration; } }
        public float Deceleration { get { return _deceleration; } }
        public float HardTurnAngle { get { return _hardTurnAngle; } }
        public float HardTurnBrakeMultiplier { get { return _hardTurnBrakeMultiplier; } }
        public float WalkThreshold { get { return _walkThreshold; } }
        public float SprintEntryMagnitude { get { return _sprintEntryMagnitude; } }
        public float SprintEntryDelay { get { return _sprintEntryDelay; } }
        public float SprintMaxHeadingError { get { return _sprintMaxHeadingError; } }
        public float SprintExitGrace { get { return _sprintExitGrace; } }
        public float Gravity { get { return _gravity; } }
        public float MaxFallSpeed { get { return _maxFallSpeed; } }
        public float GroundStickSpeed { get { return _groundStickSpeed; } }
        public float CoyoteTime { get { return _coyoteTime; } }
        public float AnimationBlendHalfLife { get { return _animationBlendHalfLife; } }
        public float MinAnimationSpeedMultiplier { get { return _minAnimationSpeedMultiplier; } }
        public float MaxAnimationSpeedMultiplier { get { return _maxAnimationSpeedMultiplier; } }
        public float MaxDeltaTime { get { return _maxDeltaTime; } }

        public float TargetSpeedFor(Gait gait)
        {
            switch (gait)
            {
                case Gait.Walk: return _walkSpeed;
                case Gait.Run: return _runSpeed;
                case Gait.Sprint: return _sprintSpeed;
                default: return 0f;
            }
        }

        public float TurnRateFor(Gait gait)
        {
            switch (gait)
            {
                case Gait.Walk: return _walkTurnRate;
                case Gait.Run: return _runTurnRate;
                case Gait.Sprint: return _sprintTurnRate;
                default: return _idleTurnRate;
            }
        }

        public float AccelerationFor(Gait gait)
        {
            return gait == Gait.Sprint ? _sprintAcceleration : _acceleration;
        }

#if UNITY_EDITOR
        private void OnValidate()
        {
            // Keep the speed tiers ordered, otherwise the animator blend map inverts.
            _runSpeed = Mathf.Max(_runSpeed, _walkSpeed + 0.1f);
            _sprintSpeed = Mathf.Max(_sprintSpeed, _runSpeed + 0.1f);
            _maxAnimationSpeedMultiplier = Mathf.Max(_maxAnimationSpeedMultiplier,
                                                     _minAnimationSpeedMultiplier + 0.05f);
        }
#endif
    }
}
