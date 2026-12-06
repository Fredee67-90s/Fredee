using Fredee.Core;
using UnityEngine;

namespace Fredee.Motor
{
    /// <summary>
    /// <see cref="ICharacterMotor"/> on top of Unity's kinematic <c>CharacterController</c>.
    /// <para>
    /// Chosen for a mobile PvP fighter because it is deterministic (no solver mush), cheap on
    /// Android, and gives exact control over airborne trajectories, which a dynamic Rigidbody
    /// does not. Step offset and slope limits come free from the built-in controller; grounding
    /// is done with our own sphere cast because <c>CharacterController.isGrounded</c> is
    /// unreliable on slopes and at the apex of small bumps.
    /// </para>
    /// </summary>
    [RequireComponent(typeof(CharacterController))]
    [AddComponentMenu("Fredee/Motor/Character Controller Motor")]
    public sealed class CharacterControllerMotor : MonoBehaviour, ICharacterMotor
    {
        [Header("Grounding")]
        [Tooltip("How far below the capsule we look for ground. Larger values keep the " +
                 "character glued over bumps but can make it 'stick' when leaving ledges.")]
        [SerializeField, Range(0.02f, 0.5f)] private float _groundProbeDistance = 0.16f;

        [Tooltip("Ground probe sphere radius as a fraction of the capsule radius. Slightly " +
                 "under 1 avoids catching on walls next to the feet.")]
        [SerializeField, Range(0.5f, 1f)] private float _groundProbeRadiusScale = 0.92f;

        [Tooltip("Steepest surface treated as ground rather than a wall.")]
        [SerializeField, Range(10f, 80f)] private float _maxGroundAngle = 50f;

        [Tooltip("Layers the feet can stand on. Must exclude characters so a player cannot " +
                 "stand on another player's head during a clash test.")]
        [SerializeField] private LayerMask _groundMask = 0;

        [Header("Collision layers")]
        [SerializeField] private string _normalLayerName = FredeeLayers.PlayerName;
        [SerializeField] private string _phasedLayerName = FredeeLayers.PlayerPhasedName;

        private CharacterController _controller;
        private Vector3 _achievedVelocity;
        private bool _isGrounded;
        private Vector3 _groundNormal = Vector3.up;
        private float _groundAngle;
        private CountdownTimer _groundSuppression;
        private int _normalLayer = -1;
        private int _phasedLayer = -1;
        private bool _isPhased;
        private bool _groundMaskExplicit;

        public Vector3 Position
        {
            get { return transform.position; }
        }

        public Quaternion Rotation
        {
            get { return transform.rotation; }
        }

        public Vector3 Velocity
        {
            get { return _achievedVelocity; }
        }

        public bool IsGrounded
        {
            get { return _isGrounded; }
        }

        public Vector3 GroundNormal
        {
            get { return _groundNormal; }
        }

        public float GroundAngle
        {
            get { return _groundAngle; }
        }

        public float Height
        {
            get { return _controller != null ? _controller.height : 0f; }
        }

        public float Radius
        {
            get { return _controller != null ? _controller.radius : 0f; }
        }

        public bool IsPhased
        {
            get { return _isPhased; }
        }

        public float MaxGroundAngle
        {
            get { return _maxGroundAngle; }
        }

        private void Awake()
        {
            _controller = GetComponent<CharacterController>();
            _groundMaskExplicit = _groundMask.value != 0;
            _normalLayer = LayerMask.NameToLayer(_normalLayerName);
            _phasedLayer = LayerMask.NameToLayer(_phasedLayerName);

            if (_normalLayer >= 0) gameObject.layer = _normalLayer;

            // The built-in controller should never fight our own slope rules.
            _controller.slopeLimit = _maxGroundAngle;
            _controller.enableOverlapRecovery = true;

            ProbeGround();
        }

        private int ActiveGroundMask
        {
            get { return _groundMaskExplicit ? _groundMask.value : FredeeLayers.GroundMask; }
        }

        public void SetRotation(Quaternion rotation)
        {
            transform.rotation = rotation;
        }

        public Vector3 Move(Vector3 velocity, float deltaTime)
        {
            if (deltaTime <= 0f) return Vector3.zero;

            _groundSuppression.Tick(deltaTime);

            Vector3 before = transform.position;
            _controller.Move(velocity * deltaTime);
            Vector3 displacement = transform.position - before;

            _achievedVelocity = displacement / deltaTime;

            ProbeGround();
            return displacement;
        }

        public void Teleport(Vector3 position)
        {
            // Disabling the controller around the move stops it from sweeping through the
            // world, which matters for the dash's disappear/reappear.
            bool wasEnabled = _controller.enabled;
            _controller.enabled = false;
            transform.position = position;
            _controller.enabled = wasEnabled;
            _achievedVelocity = Vector3.zero;
            ProbeGround();
        }

        public bool SweepCapsule(Vector3 direction, float distance, int layerMask,
                                 out float hitDistance, out Vector3 hitNormal)
        {
            hitDistance = distance;
            hitNormal = Vector3.zero;

            if (distance <= 0f || direction.sqrMagnitude < MathUtil.SqrEpsilon) return false;
            direction.Normalize();

            // Shrink slightly so a capsule already touching a wall does not report a zero-distance
            // hit every frame.
            float radius = Mathf.Max(0.01f, _controller.radius - _controller.skinWidth);
            float halfSpine = Mathf.Max(0f, _controller.height * 0.5f - _controller.radius);
            Vector3 center = transform.TransformPoint(_controller.center);
            Vector3 top = center + Vector3.up * halfSpine;
            Vector3 bottom = center - Vector3.up * halfSpine;

            RaycastHit hit;
            if (Physics.CapsuleCast(top, bottom, radius, direction, out hit, distance,
                                    layerMask, QueryTriggerInteraction.Ignore))
            {
                hitDistance = hit.distance;
                hitNormal = hit.normal;
                return true;
            }
            return false;
        }

        public void SetPhased(bool phased)
        {
            if (_isPhased == phased) return;
            _isPhased = phased;
            int target = phased ? _phasedLayer : _normalLayer;
            if (target >= 0) gameObject.layer = target;
        }

        public void Resize(float height, float radius)
        {
            if (_controller == null) _controller = GetComponent<CharacterController>();
            height = Mathf.Max(radius * 2f + 0.01f, height);
            _controller.height = height;
            _controller.radius = radius;
            _controller.center = new Vector3(0f, height * 0.5f, 0f);
            _controller.stepOffset = Mathf.Min(_controller.stepOffset, height * 0.45f);
        }

        public void SetStepOffset(float stepOffset)
        {
            if (_controller == null) _controller = GetComponent<CharacterController>();
            // Unity requires the step offset to stay under the capsule height, or the
            // controller silently refuses to move at all.
            _controller.stepOffset = Mathf.Clamp(stepOffset, 0f, _controller.height * 0.45f);
        }

        public void SuppressGroundProbe(float seconds)
        {
            _groundSuppression.Set(seconds);
            _isGrounded = false;
            _groundNormal = Vector3.up;
            _groundAngle = 0f;
        }

        private void ProbeGround()
        {
            if (_groundSuppression.IsRunning)
            {
                _isGrounded = false;
                _groundNormal = Vector3.up;
                _groundAngle = 0f;
                return;
            }

            float radius = Mathf.Max(0.01f, _controller.radius * _groundProbeRadiusScale);
            float halfSpine = Mathf.Max(0f, _controller.height * 0.5f - _controller.radius);
            Vector3 center = transform.TransformPoint(_controller.center);
            Vector3 origin = center - Vector3.up * halfSpine;

            // Start the sweep a little above the foot sphere so a probe that begins exactly
            // touching the floor still reports a hit.
            float lift = _controller.radius;
            origin += Vector3.up * lift;
            float castDistance = lift + _groundProbeDistance;

            RaycastHit hit;
            if (Physics.SphereCast(origin, radius, Vector3.down, out hit, castDistance,
                                   ActiveGroundMask, QueryTriggerInteraction.Ignore))
            {
                float angle = Vector3.Angle(hit.normal, Vector3.up);
                if (angle <= _maxGroundAngle)
                {
                    _isGrounded = true;
                    _groundNormal = hit.normal;
                    _groundAngle = angle;
                    return;
                }
            }

            _isGrounded = false;
            _groundNormal = Vector3.up;
            _groundAngle = 0f;
        }

#if UNITY_EDITOR
        private void OnValidate()
        {
            if (_controller == null) _controller = GetComponent<CharacterController>();
            if (_controller != null) _controller.slopeLimit = _maxGroundAngle;
        }
#endif
    }
}
