using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// Everything that depends on how tall and wide the character is.
    /// <para>
    /// Switching between chibi and normal anime proportions is a matter of assigning a
    /// different profile: the capsule, the camera pivot height and the animation reference
    /// speeds all come from here, while the locomotion config keeps the gameplay speeds
    /// unchanged so the game plays the same either way.
    /// </para>
    /// </summary>
    [CreateAssetMenu(menuName = "Fredee/Character Proportion Profile", fileName = "ProportionProfile")]
    public sealed class CharacterProportionProfile : ScriptableObject
    {
        [Header("Collision capsule")]
        [SerializeField, Min(0.2f)] private float _capsuleHeight = 1.8f;
        [SerializeField, Min(0.05f)] private float _capsuleRadius = 0.3f;
        [Tooltip("Highest step the character walks up without jumping.")]
        [SerializeField, Min(0f)] private float _stepOffset = 0.35f;

        [Header("Visuals")]
        [Tooltip("Uniform scale applied to the visual root. Lets one rig serve both " +
                 "proportion styles without rescaling the collision capsule by hand.")]
        [SerializeField, Min(0.05f)] private float _visualScale = 1f;

        [Header("Camera")]
        [Tooltip("Height of the point the third-person camera orbits, measured from the feet.")]
        [SerializeField, Min(0f)] private float _cameraPivotHeight = 1.45f;

        [Header("Animation reference speeds")]
        [Tooltip("Ground speed the walk clip was authored at. Used to cancel foot sliding. " +
                 "For a Mixamo clip, read it off the clip's root motion, or measure it with " +
                 "Fredee > Tools > Measure Clip Speeds.")]
        [SerializeField, Min(0.01f)] private float _walkClipSpeed = 1.9f;
        [SerializeField, Min(0.01f)] private float _runClipSpeed = 5.6f;
        [SerializeField, Min(0.01f)] private float _sprintClipSpeed = 10f;

        public float CapsuleHeight { get { return _capsuleHeight; } }
        public float CapsuleRadius { get { return _capsuleRadius; } }
        public float StepOffset { get { return _stepOffset; } }
        public float VisualScale { get { return _visualScale; } }
        public float CameraPivotHeight { get { return _cameraPivotHeight; } }
        public float WalkClipSpeed { get { return _walkClipSpeed; } }
        public float RunClipSpeed { get { return _runClipSpeed; } }
        public float SprintClipSpeed { get { return _sprintClipSpeed; } }

#if UNITY_EDITOR
        private void OnValidate()
        {
            _capsuleHeight = Mathf.Max(_capsuleHeight, _capsuleRadius * 2f + 0.01f);
            _runClipSpeed = Mathf.Max(_runClipSpeed, _walkClipSpeed + 0.01f);
            _sprintClipSpeed = Mathf.Max(_sprintClipSpeed, _runClipSpeed + 0.01f);
            _cameraPivotHeight = Mathf.Min(_cameraPivotHeight, _capsuleHeight * 1.2f);
        }
#endif
    }
}
