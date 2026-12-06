using Fredee.Core;
using Fredee.Locomotion;
using UnityEngine;

namespace Fredee.CameraRig
{
    /// <summary>
    /// A purpose-built third-person follow camera, and the authority on what "forward" means
    /// for camera-relative movement.
    /// <para>
    /// Written by hand rather than using Cinemachine for three reasons: a fighting game needs
    /// exact, predictable framing rather than cinematic damping; the whole rig is about a
    /// hundred lines, which is cheaper on a mid-range Android device than a general-purpose
    /// package; and it means the camera can be tuned in the same terms as the movement.
    /// </para>
    /// <para>
    /// Ticked by <see cref="Bootstrap.CharacterUpdateDriver"/> after every character has
    /// moved, which is what keeps the follow free of a frame of jitter.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Camera/Third Person Camera")]
    [RequireComponent(typeof(Camera))]
    public sealed class ThirdPersonCamera : MonoBehaviour, ICameraYawProvider
    {
        [SerializeField] private ThirdPersonCameraConfig _config;

        [Tooltip("Character this camera follows. Supplies both the pivot and the look input.")]
        [SerializeField] private CharacterLocomotion _target;

        private Camera _camera;
        private Transform _pivot;
        private float _yaw;
        private float _pitch;
        private float _targetYaw;
        private float _targetPitch;
        private float _sprintBlend;
        private float _currentDistanceScale = 1f;
        private Vector3 _smoothedPivotPosition;
        private bool _initialized;

        public float Yaw
        {
            get { return _yaw; }
        }

        public float Pitch
        {
            get { return _pitch; }
        }

        public CharacterLocomotion Target
        {
            get { return _target; }
        }

        public void SetTarget(CharacterLocomotion target)
        {
            _target = target;
            _pivot = null;
            _initialized = false;
            Initialize();
        }

        private void Awake()
        {
            Initialize();
        }

        private void Initialize()
        {
            if (_initialized) return;

            _camera = GetComponent<Camera>();

            if (_config == null)
            {
                Debug.LogError("[Fredee] ThirdPersonCamera has no config assigned. " +
                               "Run Fredee > Setup > Run Full Setup.", this);
                enabled = false;
                return;
            }

            _targetPitch = _pitch = _config.StartPitch;

            if (_target != null)
            {
                _pivot = _target.Presentation != null
                    ? _target.Presentation.CameraPivot
                    : _target.transform;
                _targetYaw = _yaw = _target.transform.eulerAngles.y;
                _smoothedPivotPosition = _pivot.position;
                SnapToTarget();
            }

            _initialized = true;
        }

        private void OnEnable()
        {
            Initialize();
            if (_initialized) Bootstrap.CharacterUpdateDriver.RegisterCamera(this);
        }

        private void OnDisable()
        {
            Bootstrap.CharacterUpdateDriver.UnregisterCamera(this);
        }

        /// <summary>Advance the camera one step. Called after characters have moved.</summary>
        public void Tick(float deltaTime)
        {
            if (!_initialized || _target == null || _pivot == null || deltaTime <= 0f) return;

            ApplyLookInput(deltaTime);
            UpdateSprintBlend(deltaTime);
            UpdateTransform(deltaTime);
        }

        private void ApplyLookInput(float deltaTime)
        {
            if (_target.InputSource == null) return;

            Vector2 look = _target.InputSource.Intent.Look;

            _targetYaw += look.x;
            _targetPitch -= look.y * _config.TouchPitchScale;
            _targetPitch = Mathf.Clamp(_targetPitch, _config.MinPitch, _config.MaxPitch);

            _yaw = MathUtil.ExpSmoothAngle(_yaw, _targetYaw, _config.RotationHalfLife, deltaTime);
            _pitch = MathUtil.ExpSmooth(_pitch, _targetPitch, _config.RotationHalfLife, deltaTime);
        }

        private void UpdateSprintBlend(float deltaTime)
        {
            // Driven by measured speed rather than the sprint flag, so the framing opens up
            // as the character winds up to top speed instead of snapping the moment the
            // sprint engages.
            float speed = _target.State.PlanarSpeed;
            float runSpeed = _target.Config != null ? _target.Config.RunSpeed : 5.6f;
            float sprintSpeed = _target.Config != null ? _target.Config.SprintSpeed : 10f;

            float target = Mathf.Clamp01(MathUtil.Remap(speed, runSpeed, sprintSpeed, 0f, 1f));
            _sprintBlend = MathUtil.ExpSmooth(_sprintBlend, target, _config.SprintBlendHalfLife, deltaTime);

            if (_camera != null)
            {
                _camera.fieldOfView = Mathf.Lerp(_config.BaseFieldOfView,
                                                 _config.SprintFieldOfView, _sprintBlend);
            }
        }

        private void UpdateTransform(float deltaTime)
        {
            // Smooth the pivot, not the final camera position: following a smoothed point at a
            // fixed offset keeps the framing stable when the character turns sharply.
            _smoothedPivotPosition = MathUtil.ExpSmooth(_smoothedPivotPosition, _pivot.position,
                                                        _config.FollowHalfLife, deltaTime);

            Quaternion rotation = Quaternion.Euler(_pitch, _yaw, 0f);
            float desiredDistance = _config.Distance + _config.SprintDistanceBoost * _sprintBlend;

            Vector3 pivotPoint = _smoothedPivotPosition +
                                 rotation * new Vector3(_config.ShoulderOffset, _config.VerticalOffset, 0f);
            Vector3 backwards = rotation * Vector3.back;

            float allowedScale = ResolveCollisionScale(pivotPoint, backwards, desiredDistance);

            // Pull in immediately when geometry intrudes, ease back out when it clears.
            if (allowedScale < _currentDistanceScale) _currentDistanceScale = allowedScale;
            else
                _currentDistanceScale = MathUtil.ExpSmooth(_currentDistanceScale, allowedScale,
                                                           _config.CollisionRecoverHalfLife, deltaTime);

            transform.position = pivotPoint + backwards * (desiredDistance * _currentDistanceScale);
            transform.rotation = rotation;
        }

        private float ResolveCollisionScale(Vector3 pivotPoint, Vector3 backwards, float desiredDistance)
        {
            int mask = _config.CollisionMask.value != 0
                ? _config.CollisionMask.value
                : FredeeLayers.GroundMask;

            RaycastHit hit;
            if (Physics.SphereCast(pivotPoint, _config.CollisionRadius, backwards, out hit,
                                   desiredDistance, mask, QueryTriggerInteraction.Ignore))
            {
                return Mathf.Clamp01(hit.distance / Mathf.Max(0.01f, desiredDistance));
            }
            return 1f;
        }

        /// <summary>Jump the camera straight to its ideal position with no easing.</summary>
        public void SnapToTarget()
        {
            if (_target == null) return;
            if (_pivot == null)
            {
                _pivot = _target.Presentation != null
                    ? _target.Presentation.CameraPivot
                    : _target.transform;
            }

            _smoothedPivotPosition = _pivot.position;
            _currentDistanceScale = 1f;
            _sprintBlend = 0f;

            Quaternion rotation = Quaternion.Euler(_pitch, _yaw, 0f);
            Vector3 pivotPoint = _smoothedPivotPosition +
                                 rotation * new Vector3(_config.ShoulderOffset, _config.VerticalOffset, 0f);
            transform.position = pivotPoint + rotation * Vector3.back * _config.Distance;
            transform.rotation = rotation;
        }
    }
}
