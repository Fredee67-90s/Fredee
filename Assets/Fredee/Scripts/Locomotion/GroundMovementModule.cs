using Fredee.Core;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Owns the horizontal velocity while the character is on the ground: target speed from
    /// stick deflection and gait, acceleration and deceleration toward it, and the hard-turn
    /// brake that makes a sharp reversal read as a plant-and-pivot rather than a skid.
    /// </summary>
    public sealed class GroundMovementModule
    {
        private readonly LocomotionConfig _config;

        public GroundMovementModule(LocomotionConfig config)
        {
            _config = config;
        }

        public void Tick(CharacterMovementState state, float deltaTime)
        {
            if (deltaTime <= 0f) return;

            float currentSpeed = state.PlanarSpeed;
            float targetSpeed = ResolveTargetSpeed(state);

            state.IsHardTurning = IsHardTurn(state, currentSpeed);

            float rate;
            if (state.IsHardTurning)
            {
                rate = _config.Deceleration * _config.HardTurnBrakeMultiplier;
                // Brake toward a crawl rather than to a dead stop, so the pivot keeps flowing.
                targetSpeed = Mathf.Min(targetSpeed, _config.WalkSpeed * 0.5f);
            }
            else
            {
                rate = targetSpeed > currentSpeed
                    ? _config.AccelerationFor(state.Gait)
                    : _config.Deceleration;
            }

            float newSpeed = Mathf.MoveTowards(currentSpeed, targetSpeed, rate * deltaTime);

            if (newSpeed <= MathUtil.Epsilon)
            {
                state.PlanarVelocity = Vector3.zero;
                return;
            }

            // Velocity follows the body's facing, not the raw stick. The facing module has
            // already turned the body this frame.
            Vector3 heading = MathUtil.DirectionFromYaw(state.FacingYaw);
            state.PlanarVelocity = heading * newSpeed;
        }

        /// <summary>
        /// Analog target speed. Partial stick deflection walks, full deflection runs, and the
        /// sprint is a flat top speed so it always feels like the same committed move.
        /// </summary>
        private float ResolveTargetSpeed(CharacterMovementState state)
        {
            switch (state.Gait)
            {
                case Gait.Sprint:
                    return _config.SprintSpeed;

                case Gait.Walk:
                {
                    float t = Mathf.Clamp01(state.InputMagnitude / Mathf.Max(0.01f, _config.WalkThreshold));
                    return _config.WalkSpeed * t;
                }

                case Gait.Run:
                {
                    float t = MathUtil.Remap(state.InputMagnitude, _config.WalkThreshold, 1f, 0f, 1f);
                    return Mathf.Lerp(_config.WalkSpeed, _config.RunSpeed, t);
                }

                default:
                    return 0f;
            }
        }

        private bool IsHardTurn(CharacterMovementState state, float currentSpeed)
        {
            // Only meaningful above a walk; below that the character can pivot freely.
            if (currentSpeed < _config.WalkSpeed) return false;
            if (state.DesiredDirection.sqrMagnitude < MathUtil.SqrEpsilon) return false;

            Vector3 velocityDirection = MathUtil.NormalizeXZ(state.PlanarVelocity, Vector3.zero);
            if (velocityDirection.sqrMagnitude < MathUtil.SqrEpsilon) return false;

            float angle = Vector3.Angle(velocityDirection, state.DesiredDirection);
            return angle >= _config.HardTurnAngle;
        }
    }
}
