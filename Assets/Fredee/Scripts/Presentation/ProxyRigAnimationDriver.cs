using Fredee.Core;
using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// A code-driven stand-in for real animation clips.
    /// <para>
    /// Its only job is to let movement feel be judged on day one, before any Mixamo clip has
    /// been imported, and to show the arms-back sprint pose clearly. It is a throwaway: once
    /// real clips exist, swap this component for <see cref="AnimatorAnimationDriver"/> and
    /// nothing else in the project changes.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Presentation/Proxy Rig Animation Driver")]
    public sealed class ProxyRigAnimationDriver : MonoBehaviour, ICharacterAnimationDriver
    {
        [SerializeField] private ProxyRigBones _bones = new ProxyRigBones();

        [Header("Step cadence")]
        [Tooltip("Strides per second at walk, run and sprint. Drives leg and arm frequency.")]
        [SerializeField] private float _walkCadence = 1.6f;
        [SerializeField] private float _runCadence = 2.7f;
        [SerializeField] private float _sprintCadence = 3.6f;

        [Header("Amplitudes (degrees)")]
        [SerializeField] private float _legSwingWalk = 24f;
        [SerializeField] private float _legSwingRun = 44f;
        [SerializeField] private float _legSwingSprint = 58f;
        [SerializeField] private float _armSwingRun = 38f;
        [SerializeField] private float _kneeBend = 48f;

        [Header("Naruto sprint pose")]
        [Tooltip("How far back the arms are pinned at full sprint, in degrees from hanging " +
                 "straight down. 90 is horizontal behind; ~72 reads as the straight-arms-" +
                 "trailing ninja run with the hands a little below shoulder height.")]
        [SerializeField, Range(40f, 110f)] private float _sprintArmSweepBack = 72f;
        [Tooltip("Arms are held slightly out to the sides rather than flat against the body.")]
        [SerializeField] private float _sprintArmFlare = 14f;
        [SerializeField] private float _sprintTorsoLean = 26f;
        [SerializeField] private float _runTorsoLean = 9f;

        [Header("Idle")]
        [SerializeField] private float _idleBreathAmplitude = 0.018f;
        [SerializeField] private float _idleBreathRate = 0.55f;

        [Header("Air")]
        [SerializeField] private float _airLegTuck = 38f;
        [Tooltip("Arms swing forward and down while airborne. Negative pitch is forward.")]
        [SerializeField] private float _airArmRaise = 45f;

        [Header("Smoothing")]
        [Tooltip("Half-life for pose blending. Keeps gait changes from popping.")]
        [SerializeField, Range(0.01f, 0.3f)] private float _poseHalfLife = 0.08f;

        private float _phase;
        private float _blend;
        private float _lean;
        private float _airWeight;
        private float _hipsBaseY;
        private bool _hipsBaseCaptured;

        public ProxyRigBones Bones
        {
            get { return _bones; }
        }

        public void SetBones(ProxyRigBones bones)
        {
            _bones = bones ?? new ProxyRigBones();
            _hipsBaseCaptured = false;
        }

        public void Apply(in AnimationSnapshot snapshot, float deltaTime)
        {
            if (!_bones.IsComplete || deltaTime <= 0f) return;

            if (!_hipsBaseCaptured && _bones.Hips != null)
            {
                _hipsBaseY = _bones.Hips.localPosition.y;
                _hipsBaseCaptured = true;
            }

            _blend = MathUtil.ExpSmooth(_blend, snapshot.GaitBlend, _poseHalfLife, deltaTime);
            _airWeight = MathUtil.ExpSmooth(_airWeight, snapshot.IsGrounded ? 0f : 1f,
                                            _poseHalfLife, deltaTime);

            // Advance the stride phase at a cadence that matches the gait, so the feet do not
            // shuffle at low speed or blur at sprint.
            float cadence = CadenceFor(_blend);
            _phase += cadence * Mathf.PI * 2f * deltaTime;
            if (_phase > Mathf.PI * 4f) _phase -= Mathf.PI * 4f;

            float swing = Mathf.Sin(_phase);
            float swingOpposite = Mathf.Sin(_phase + Mathf.PI);

            float groundWeight = 1f - _airWeight;
            float strideWeight = Mathf.Clamp01(_blend) * groundWeight;
            float legAmplitude = LegAmplitudeFor(_blend);
            float sprintWeight = Mathf.Clamp01(_blend - 2f) * groundWeight;

            ApplyLegs(swing, swingOpposite, legAmplitude * strideWeight);
            ApplyArms(swing, swingOpposite, strideWeight, sprintWeight);
            ApplyTorso(snapshot, sprintWeight, groundWeight, deltaTime);
            ApplyHips(strideWeight, legAmplitude);
        }

        public void Trigger(AnimationEventId id)
        {
            // One-shot poses are not meaningful on a proxy figure; real clips handle these.
            // Declared so the proxy satisfies the same contract as the production driver.
        }

        private float CadenceFor(float blend)
        {
            if (blend <= 1f) return Mathf.Lerp(0f, _walkCadence, blend);
            if (blend <= 2f) return Mathf.Lerp(_walkCadence, _runCadence, blend - 1f);
            return Mathf.Lerp(_runCadence, _sprintCadence, Mathf.Clamp01(blend - 2f));
        }

        private float LegAmplitudeFor(float blend)
        {
            if (blend <= 1f) return Mathf.Lerp(0f, _legSwingWalk, blend);
            if (blend <= 2f) return Mathf.Lerp(_legSwingWalk, _legSwingRun, blend - 1f);
            return Mathf.Lerp(_legSwingRun, _legSwingSprint, Mathf.Clamp01(blend - 2f));
        }

        private void ApplyLegs(float swing, float swingOpposite, float amplitude)
        {
            float tuck = _airLegTuck * _airWeight;

            SetLocalPitch(_bones.UpperLegLeft, swing * amplitude - tuck);
            SetLocalPitch(_bones.UpperLegRight, swingOpposite * amplitude - tuck);

            // Knees only bend one way.
            float kneeLeft = Mathf.Max(0f, -swing) * _kneeBend * (amplitude / Mathf.Max(1f, _legSwingRun));
            float kneeRight = Mathf.Max(0f, -swingOpposite) * _kneeBend * (amplitude / Mathf.Max(1f, _legSwingRun));
            SetLocalPitch(_bones.LowerLegLeft, kneeLeft + tuck * 1.4f);
            SetLocalPitch(_bones.LowerLegRight, kneeRight + tuck * 1.4f);
        }

        private void ApplyArms(float swing, float swingOpposite, float strideWeight, float sprintWeight)
        {
            // Normal run: arms counter-swing to the legs with a bent elbow.
            float runLeft = swingOpposite * _armSwingRun * strideWeight;
            float runRight = swing * _armSwingRun * strideWeight;
            float runElbow = -35f * strideWeight;

            // Naruto sprint: both arms straight and pinned behind, no swing at all.
            // Positive pitch swings a downward-hanging limb backwards.
            float sprintPitch = _sprintArmSweepBack;
            float sprintElbow = 0f;

            float airPitch = -_airArmRaise;

            float leftPitch = Mathf.Lerp(runLeft, sprintPitch, sprintWeight);
            float rightPitch = Mathf.Lerp(runRight, sprintPitch, sprintWeight);
            leftPitch = Mathf.Lerp(leftPitch, airPitch, _airWeight);
            rightPitch = Mathf.Lerp(rightPitch, airPitch, _airWeight);

            float elbow = Mathf.Lerp(runElbow, sprintElbow, sprintWeight);
            float flare = _sprintArmFlare * sprintWeight;

            SetLocalRotation(_bones.UpperArmLeft, leftPitch, 0f, -flare);
            SetLocalRotation(_bones.UpperArmRight, rightPitch, 0f, flare);
            SetLocalPitch(_bones.LowerArmLeft, elbow);
            SetLocalPitch(_bones.LowerArmRight, elbow);
        }

        private void ApplyTorso(in AnimationSnapshot snapshot, float sprintWeight,
                                float groundWeight, float deltaTime)
        {
            float runWeight = Mathf.Clamp01(_blend - 1f) * groundWeight;
            float targetLean = Mathf.Lerp(0f, _runTorsoLean, runWeight);
            targetLean = Mathf.Lerp(targetLean, _sprintTorsoLean, sprintWeight);
            _lean = MathUtil.ExpSmooth(_lean, targetLean, _poseHalfLife, deltaTime);

            // Bank into turns a little; reads as weight shifting through a corner.
            float bank = Mathf.Clamp(-snapshot.TurnRate * 0.035f, -16f, 16f) * groundWeight;

            // Negative pitch leans the chest forward over the hips.
            SetLocalRotation(_bones.Spine, -_lean, 0f, bank);

            // The head counter-rotates so it stays level, which is what makes a leaning run
            // read as deliberate rather than hunched.
            if (_bones.Head != null)
                SetLocalRotation(_bones.Head, _lean * 0.65f, 0f, -bank * 0.4f);

            // The scarf trails backwards, scaled by speed.
            if (_bones.Scarf != null)
            {
                float trail = Mathf.Lerp(8f, 78f, Mathf.Clamp01(_blend / 3f));
                float flutter = Mathf.Sin(_phase * 1.7f) * 7f * Mathf.Clamp01(_blend / 3f);
                SetLocalRotation(_bones.Scarf, trail, 0f, flutter);
            }
        }

        private void ApplyHips(float strideWeight, float legAmplitude)
        {
            if (_bones.Hips == null || !_hipsBaseCaptured) return;

            // Two bobs per stride while moving, one slow breath while idle.
            float bob = -Mathf.Abs(Mathf.Cos(_phase)) * 0.035f *
                        (legAmplitude / Mathf.Max(1f, _legSwingRun)) * strideWeight;
            float breath = Mathf.Sin(Time.time * _idleBreathRate * Mathf.PI * 2f) *
                           _idleBreathAmplitude * (1f - Mathf.Clamp01(_blend));

            Vector3 local = _bones.Hips.localPosition;
            local.y = _hipsBaseY + bob + breath;
            _bones.Hips.localPosition = local;
        }

        private static void SetLocalPitch(Transform bone, float pitchDegrees)
        {
            if (bone == null) return;
            bone.localRotation = Quaternion.Euler(pitchDegrees, 0f, 0f);
        }

        private static void SetLocalRotation(Transform bone, float pitch, float yaw, float roll)
        {
            if (bone == null) return;
            bone.localRotation = Quaternion.Euler(pitch, yaw, roll);
        }
    }
}
