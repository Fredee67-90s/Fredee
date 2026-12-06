using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Owns the vertical velocity. Separated from horizontal movement so the jump, air
    /// control and dash modules added in later stages can each take over one axis without
    /// disturbing the other.
    /// </summary>
    public sealed class GravityModule
    {
        private readonly LocomotionConfig _config;

        public GravityModule(LocomotionConfig config)
        {
            _config = config;
        }

        public void Tick(CharacterMovementState state, float deltaTime)
        {
            if (state.IsGrounded && state.VerticalVelocity <= 0f)
            {
                // A small constant downward push keeps the capsule in contact over bumps and
                // while descending slopes, instead of stepping off and re-landing every frame.
                state.VerticalVelocity = -_config.GroundStickSpeed;
                return;
            }

            state.VerticalVelocity += _config.Gravity * deltaTime;
            if (state.VerticalVelocity < -_config.MaxFallSpeed)
                state.VerticalVelocity = -_config.MaxFallSpeed;
        }
    }
}
