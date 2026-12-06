using UnityEngine;

namespace Fredee.Motor
{
    /// <summary>
    /// The only thing the movement layer knows about physics.
    /// <para>
    /// Today this is backed by Unity's kinematic <c>CharacterController</c>. Because every
    /// locomotion, jump and dash module talks through this interface, a hand-written
    /// sweep-and-slide motor can replace it later for deterministic PvP without touching
    /// a line of movement code.
    /// </para>
    /// </summary>
    public interface ICharacterMotor
    {
        Vector3 Position { get; }
        Quaternion Rotation { get; }

        /// <summary>Velocity actually achieved by the last <see cref="Move"/>, after collision.</summary>
        Vector3 Velocity { get; }

        bool IsGrounded { get; }
        Vector3 GroundNormal { get; }

        /// <summary>Slope angle in degrees under the character, 0 while airborne.</summary>
        float GroundAngle { get; }

        float Height { get; }
        float Radius { get; }

        /// <summary>True while the character is on the pass-through layer used by Body Flicker.</summary>
        bool IsPhased { get; }

        void SetRotation(Quaternion rotation);

        /// <summary>
        /// Integrate <paramref name="velocity"/> for <paramref name="deltaTime"/>, resolving
        /// collisions, then refresh grounding. Returns the displacement actually achieved.
        /// </summary>
        Vector3 Move(Vector3 velocity, float deltaTime);

        void Teleport(Vector3 position);

        /// <summary>
        /// Capsule sweep used by the dash to find how far it may travel before a wall.
        /// Pass a mask without the character layers and the sweep ignores other players.
        /// </summary>
        bool SweepCapsule(Vector3 direction, float distance, int layerMask,
                          out float hitDistance, out Vector3 hitNormal);

        /// <summary>
        /// Switch the character between the normal and pass-through collision layers.
        /// Used for the duration of a Body Flicker only.
        /// </summary>
        void SetPhased(bool phased);

        /// <summary>Resize the capsule. Lets chibi and normal proportions share one controller.</summary>
        void Resize(float height, float radius);

        /// <summary>Highest obstacle the character walks up without jumping.</summary>
        void SetStepOffset(float stepOffset);

        /// <summary>
        /// Ignore the ground for a moment. Called when a jump starts so the character does not
        /// immediately re-detect the floor it just left.
        /// </summary>
        void SuppressGroundProbe(float seconds);
    }
}
