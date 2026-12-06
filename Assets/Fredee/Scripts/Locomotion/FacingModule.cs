using Fredee.Core;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Rotates the character toward its desired heading. Owns <c>FacingYaw</c> and nothing else.
    /// <para>
    /// The turn rate blends from the standing-still rate up to the gait's rate as the character
    /// gains speed, so a standing turn is near-instant and responsive while a full sprint turn
    /// is a wide committed arc. Velocity is then applied along the facing direction, which is
    /// what stops the character from sliding sideways while its body points elsewhere.
    /// </para>
    /// </summary>
    public sealed class FacingModule
    {
        private readonly LocomotionConfig _config;

        public FacingModule(LocomotionConfig config)
        {
            _config = config;
        }

        public void Tick(CharacterMovementState state, float deltaTime)
        {
            if (deltaTime <= 0f) return;

            if (state.DesiredDirection.sqrMagnitude < MathUtil.SqrEpsilon)
            {
                state.TurnRate = MathUtil.ExpSmooth(state.TurnRate, 0f, 0.06f, deltaTime);
                return;
            }

            float targetYaw = MathUtil.YawFromDirection(state.DesiredDirection);
            float turnRate = ResolveTurnRate(state);

            float newYaw = Mathf.MoveTowardsAngle(state.FacingYaw, targetYaw, turnRate * deltaTime);
            state.TurnRate = Mathf.DeltaAngle(state.FacingYaw, newYaw) / deltaTime;
            state.FacingYaw = newYaw;
        }

        private float ResolveTurnRate(CharacterMovementState state)
        {
            float gaitRate = _config.TurnRateFor(state.Gait);
            float standingRate = _config.TurnRateFor(Gait.Idle);
            float speedFraction = Mathf.Clamp01(state.PlanarSpeed / Mathf.Max(0.01f, _config.RunSpeed));
            return Mathf.Lerp(standingRate, gaitRate, speedFraction);
        }
    }
}
