using System.Collections.Generic;
using Fredee.Core;
using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// Drives a Unity <c>Animator</c>. This is the production path: a Humanoid rig with a
    /// 1D locomotion blend tree over the 0..3 gait axis.
    /// <para>
    /// Parameter names are checked once at startup, so a half-finished Animator produces one
    /// clear report rather than a console full of per-frame warnings, and an unfinished rig
    /// never breaks movement.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Presentation/Animator Animation Driver")]
    public sealed class AnimatorAnimationDriver : MonoBehaviour, ICharacterAnimationDriver
    {
        public const string GaitBlendParam = "MoveBlend";
        public const string PlanarSpeedParam = "PlanarSpeed";
        public const string SpeedMultiplierParam = "AnimSpeed";
        public const string GroundedParam = "Grounded";
        public const string VerticalSpeedParam = "VerticalSpeed";
        public const string TurnRateParam = "TurnRate";
        public const string MoveXParam = "MoveX";
        public const string MoveYParam = "MoveY";

        [SerializeField] private Animator _animator;

        [Tooltip("Extra smoothing on the blend parameter, on top of the smoothing the " +
                 "locomotion layer already applies. Usually leave at 0.")]
        [SerializeField, Range(0f, 0.2f)] private float _extraBlendHalfLife;

        private readonly HashSet<int> _available = new HashSet<int>();
        private float _smoothedBlend;
        private bool _initialized;

        private static readonly int GaitBlendHash = Animator.StringToHash(GaitBlendParam);
        private static readonly int PlanarSpeedHash = Animator.StringToHash(PlanarSpeedParam);
        private static readonly int SpeedMultiplierHash = Animator.StringToHash(SpeedMultiplierParam);
        private static readonly int GroundedHash = Animator.StringToHash(GroundedParam);
        private static readonly int VerticalSpeedHash = Animator.StringToHash(VerticalSpeedParam);
        private static readonly int TurnRateHash = Animator.StringToHash(TurnRateParam);
        private static readonly int MoveXHash = Animator.StringToHash(MoveXParam);
        private static readonly int MoveYHash = Animator.StringToHash(MoveYParam);

        public Animator Animator
        {
            get { return _animator; }
        }

        /// <summary>Parameter names the assigned controller is missing. Used by the validator.</summary>
        public IReadOnlyCollection<string> MissingParameters
        {
            get
            {
                EnsureInitialized();
                List<string> missing = new List<string>();
                CheckMissing(missing, GaitBlendHash, GaitBlendParam);
                CheckMissing(missing, SpeedMultiplierHash, SpeedMultiplierParam);
                CheckMissing(missing, GroundedHash, GroundedParam);
                CheckMissing(missing, VerticalSpeedHash, VerticalSpeedParam);
                return missing;
            }
        }

        private void Awake()
        {
            EnsureInitialized();
        }

        private void EnsureInitialized()
        {
            if (_initialized) return;
            if (_animator == null) _animator = GetComponentInChildren<Animator>();

            _available.Clear();
            if (_animator != null && _animator.runtimeAnimatorController != null)
            {
                AnimatorControllerParameter[] parameters = _animator.parameters;
                for (int i = 0; i < parameters.Length; i++)
                    _available.Add(parameters[i].nameHash);
            }
            _initialized = true;
        }

        private void CheckMissing(List<string> into, int hash, string name)
        {
            if (!_available.Contains(hash)) into.Add(name);
        }

        public void Apply(in AnimationSnapshot snapshot, float deltaTime)
        {
            EnsureInitialized();
            if (_animator == null) return;

            _smoothedBlend = _extraBlendHalfLife > 0f
                ? MathUtil.ExpSmooth(_smoothedBlend, snapshot.GaitBlend, _extraBlendHalfLife, deltaTime)
                : snapshot.GaitBlend;

            if (_available.Contains(GaitBlendHash)) _animator.SetFloat(GaitBlendHash, _smoothedBlend);
            if (_available.Contains(PlanarSpeedHash)) _animator.SetFloat(PlanarSpeedHash, snapshot.PlanarSpeed);
            if (_available.Contains(SpeedMultiplierHash)) _animator.SetFloat(SpeedMultiplierHash, snapshot.SpeedMultiplier);
            if (_available.Contains(GroundedHash)) _animator.SetBool(GroundedHash, snapshot.IsGrounded);
            if (_available.Contains(VerticalSpeedHash)) _animator.SetFloat(VerticalSpeedHash, snapshot.VerticalSpeed);
            if (_available.Contains(TurnRateHash)) _animator.SetFloat(TurnRateHash, snapshot.TurnRate);
            if (_available.Contains(MoveXHash)) _animator.SetFloat(MoveXHash, snapshot.LocalMove.x);
            if (_available.Contains(MoveYHash)) _animator.SetFloat(MoveYHash, snapshot.LocalMove.y);
        }

        public void Trigger(AnimationEventId id)
        {
            EnsureInitialized();
            if (_animator == null || id == AnimationEventId.None) return;

            string triggerName = TriggerNameFor(id);
            int hash = Animator.StringToHash(triggerName);
            if (_available.Contains(hash)) _animator.SetTrigger(hash);
        }

        public static string TriggerNameFor(AnimationEventId id)
        {
            switch (id)
            {
                case AnimationEventId.Jump: return "Jump";
                case AnimationEventId.DoubleJump: return "DoubleJump";
                case AnimationEventId.Land: return "Land";
                case AnimationEventId.HardLand: return "HardLand";
                case AnimationEventId.Backflip: return "Backflip";
                case AnimationEventId.SideStepLeft: return "SideStepLeft";
                case AnimationEventId.SideStepRight: return "SideStepRight";
                case AnimationEventId.BodyFlicker: return "BodyFlicker";
                case AnimationEventId.ClashImpact: return "ClashImpact";
                default: return string.Empty;
            }
        }
    }
}
