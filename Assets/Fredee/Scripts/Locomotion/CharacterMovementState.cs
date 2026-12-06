using UnityEngine;

namespace Fredee.Locomotion
{
    /// <summary>
    /// The shared, readable state of one character for the current frame.
    /// <para>
    /// Modules communicate only through this object, never by calling each other. That is what
    /// keeps locomotion, gravity, facing, jumping and dashing genuinely separable: a new module
    /// reads what it needs and writes what it owns, and nothing else has to know it exists.
    /// </para>
    /// </summary>
    public sealed class CharacterMovementState
    {
        // ---- written by the input/camera resolution step -------------------------------
        /// <summary>Desired heading in world space on the XZ plane, unit length or zero.</summary>
        public Vector3 DesiredDirection;

        /// <summary>Stick magnitude, 0..1.</summary>
        public float InputMagnitude;

        /// <summary>True while the player is asking for the sprint.</summary>
        public bool SprintRequested;

        // ---- written by the gait selector ----------------------------------------------
        public Gait Gait;
        public Gait PreviousGait;

        /// <summary>Seconds the current sprint has been engaged. 0 when not sprinting.</summary>
        public float SprintTime;

        // ---- written by the movement modules -------------------------------------------
        /// <summary>World-space horizontal velocity. The Y component is always zero.</summary>
        public Vector3 PlanarVelocity;

        /// <summary>World-space vertical velocity, separated so air modules can own it alone.</summary>
        public float VerticalVelocity;

        /// <summary>True on the frame a hard turn brake is being applied.</summary>
        public bool IsHardTurning;

        // ---- written by the facing module ------------------------------------------------
        public float FacingYaw;

        /// <summary>Signed turn rate in degrees per second. Feeds lean and turn animations.</summary>
        public float TurnRate;

        // ---- written back from the motor --------------------------------------------------
        public bool IsGrounded;
        public bool WasGrounded;
        public Vector3 GroundNormal = Vector3.up;
        public float GroundAngle;

        /// <summary>Seconds since the character last touched the ground.</summary>
        public float TimeSinceGrounded;

        /// <summary>Seconds the character has been continuously grounded.</summary>
        public float TimeGrounded;

        /// <summary>Velocity the motor actually achieved, after collision.</summary>
        public Vector3 AchievedVelocity;

        public float PlanarSpeed
        {
            get { return new Vector2(PlanarVelocity.x, PlanarVelocity.z).magnitude; }
        }

        /// <summary>True on the frame the character landed.</summary>
        public bool JustLanded
        {
            get { return IsGrounded && !WasGrounded; }
        }

        /// <summary>True on the frame the character left the ground.</summary>
        public bool JustLeftGround
        {
            get { return !IsGrounded && WasGrounded; }
        }

        public void Reset()
        {
            DesiredDirection = Vector3.zero;
            InputMagnitude = 0f;
            SprintRequested = false;
            Gait = Gait.Idle;
            PreviousGait = Gait.Idle;
            SprintTime = 0f;
            PlanarVelocity = Vector3.zero;
            VerticalVelocity = 0f;
            IsHardTurning = false;
            TurnRate = 0f;
            IsGrounded = false;
            WasGrounded = false;
            GroundNormal = Vector3.up;
            GroundAngle = 0f;
            TimeSinceGrounded = 0f;
            TimeGrounded = 0f;
            AchievedVelocity = Vector3.zero;
        }
    }
}
