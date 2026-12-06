using UnityEngine;

namespace Fredee.CameraRig
{
    /// <summary>Tunables for the third-person follow camera.</summary>
    [CreateAssetMenu(menuName = "Fredee/Third Person Camera Config", fileName = "CameraConfig")]
    public sealed class ThirdPersonCameraConfig : ScriptableObject
    {
        [Header("Framing")]
        [SerializeField, Min(0.5f)] private float _distance = 4f;
        [Tooltip("Sideways offset of the camera from the pivot. A small positive value puts " +
                 "the character slightly left of centre, which reads better in combat.")]
        [SerializeField] private float _shoulderOffset = 0.45f;
        [SerializeField] private float _verticalOffset = 0.1f;

        [Header("Angles")]
        [SerializeField] private float _startPitch = 11f;
        [SerializeField] private float _minPitch = -35f;
        [SerializeField] private float _maxPitch = 65f;

        [Header("Smoothing (half-life in seconds)")]
        [Tooltip("Position lag. Small values are tight and responsive, larger values are " +
                 "cinematic but can feel disconnected in a fighter.")]
        [SerializeField, Range(0.005f, 0.4f)] private float _followHalfLife = 0.045f;
        [Tooltip("Rotation lag applied to the player's look input.")]
        [SerializeField, Range(0f, 0.3f)] private float _rotationHalfLife = 0.02f;

        [Header("Sprint framing")]
        [Tooltip("Field of view at rest and at full sprint. The widening is what sells speed.")]
        [SerializeField, Range(30f, 110f)] private float _baseFieldOfView = 60f;
        [SerializeField, Range(30f, 120f)] private float _sprintFieldOfView = 72f;
        [Tooltip("Extra distance pulled back at full sprint.")]
        [SerializeField] private float _sprintDistanceBoost = 0.8f;
        [SerializeField, Range(0.02f, 1f)] private float _sprintBlendHalfLife = 0.22f;

        [Header("Collision")]
        [Tooltip("Keeps the camera out of walls. Radius of the sphere swept from the pivot.")]
        [SerializeField, Min(0.02f)] private float _collisionRadius = 0.26f;
        [Tooltip("How quickly the camera returns to full distance after a wall releases it. " +
                 "Pulling in must be instant, pushing back out must not be.")]
        [SerializeField, Range(0.02f, 1f)] private float _collisionRecoverHalfLife = 0.18f;
        [SerializeField] private LayerMask _collisionMask = 0;

        [Header("Mobile")]
        [Tooltip("Caps pitch input on touch devices, where a drag is coarser than a mouse.")]
        [SerializeField, Range(0.1f, 2f)] private float _touchPitchScale = 0.8f;

        public float Distance { get { return _distance; } }
        public float ShoulderOffset { get { return _shoulderOffset; } }
        public float VerticalOffset { get { return _verticalOffset; } }
        public float StartPitch { get { return _startPitch; } }
        public float MinPitch { get { return _minPitch; } }
        public float MaxPitch { get { return _maxPitch; } }
        public float FollowHalfLife { get { return _followHalfLife; } }
        public float RotationHalfLife { get { return _rotationHalfLife; } }
        public float BaseFieldOfView { get { return _baseFieldOfView; } }
        public float SprintFieldOfView { get { return _sprintFieldOfView; } }
        public float SprintDistanceBoost { get { return _sprintDistanceBoost; } }
        public float SprintBlendHalfLife { get { return _sprintBlendHalfLife; } }
        public float CollisionRadius { get { return _collisionRadius; } }
        public float CollisionRecoverHalfLife { get { return _collisionRecoverHalfLife; } }
        public LayerMask CollisionMask { get { return _collisionMask; } }
        public float TouchPitchScale { get { return _touchPitchScale; } }

#if UNITY_EDITOR
        private void OnValidate()
        {
            _maxPitch = Mathf.Max(_maxPitch, _minPitch + 5f);
        }
#endif
    }
}
