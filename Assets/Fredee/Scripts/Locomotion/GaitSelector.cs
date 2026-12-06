using Fredee.Core;
using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// Decides which gait the character is in. Owns nothing else.
    /// <para>
    /// The sprint has an entry delay and an exit grace period on purpose: without them a
    /// stick wobble or a momentary heading error makes the sprint flicker on and off, which
    /// is the single most common cause of animation popping in this kind of controller.
    /// </para>
    /// </summary>
    public sealed class GaitSelector
    {
        private readonly LocomotionConfig _config;
        private float _sprintCandidateTime;
        private float _sprintLapseTime;
        private bool _sprinting;

        public GaitSelector(LocomotionConfig config)
        {
            _config = config;
        }

        public bool IsSprinting
        {
            get { return _sprinting; }
        }

        /// <summary>Drop the sprint immediately, e.g. after a Sprint Clash.</summary>
        public void ForceCancelSprint()
        {
            _sprinting = false;
            _sprintCandidateTime = 0f;
            _sprintLapseTime = 0f;
        }

        public void Tick(CharacterMovementState state, float deltaTime)
        {
            state.PreviousGait = state.Gait;

            if (state.InputMagnitude <= 1e-4f)
            {
                _sprinting = false;
                _sprintCandidateTime = 0f;
                _sprintLapseTime = 0f;
                state.SprintTime = 0f;
                state.Gait = Gait.Idle;
                return;
            }

            bool conditionsMet = state.SprintRequested &&
                                 state.InputMagnitude >= _config.SprintEntryMagnitude &&
                                 HeadingAllowsSprint(state);

            if (_sprinting)
            {
                // Already sprinting: hold it through brief lapses.
                if (conditionsMet)
                {
                    _sprintLapseTime = 0f;
                }
                else
                {
                    _sprintLapseTime += deltaTime;
                    if (_sprintLapseTime >= _config.SprintExitGrace) _sprinting = false;
                }
            }
            else
            {
                // Entering requires the conditions to hold, and requires ground contact so a
                // sprint cannot be started mid-air.
                if (conditionsMet && (state.IsGrounded || state.TimeSinceGrounded <= _config.CoyoteTime))
                {
                    _sprintCandidateTime += deltaTime;
                    if (_sprintCandidateTime >= _config.SprintEntryDelay)
                    {
                        _sprinting = true;
                        _sprintLapseTime = 0f;
                    }
                }
                else
                {
                    _sprintCandidateTime = 0f;
                }
            }

            if (_sprinting)
            {
                state.SprintTime += deltaTime;
                state.Gait = Gait.Sprint;
                return;
            }

            _sprintCandidateTime = conditionsMet ? _sprintCandidateTime : 0f;
            state.SprintTime = 0f;
            state.Gait = state.InputMagnitude <= _config.WalkThreshold ? Gait.Walk : Gait.Run;
        }

        private bool HeadingAllowsSprint(CharacterMovementState state)
        {
            if (state.DesiredDirection.sqrMagnitude < MathUtil.SqrEpsilon) return false;
            Vector3 facing = MathUtil.DirectionFromYaw(state.FacingYaw);
            float error = Vector3.Angle(facing, state.DesiredDirection);
            return error <= _config.SprintMaxHeadingError;
        }
    }
}
