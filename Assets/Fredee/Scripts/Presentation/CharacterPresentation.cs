using Fredee.Motor;
using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// The replaceable character presentation layer.
    /// <para>
    /// Holds the visual root, the camera pivot and the animation driver, and applies the
    /// proportion profile to the collision capsule. Swap the visual root for a chibi rig or a
    /// normal-proportion rig, assign the matching profile, and the movement system below is
    /// untouched. If there is no model yet, movement still runs with no driver at all.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Presentation/Character Presentation")]
    public sealed class CharacterPresentation : MonoBehaviour
    {
        [Header("Profile")]
        [SerializeField] private CharacterProportionProfile _profile;

        [Header("Hierarchy")]
        [Tooltip("Parent of the mesh and rig. Scaled by the profile's visual scale.")]
        [SerializeField] private Transform _visualRoot;

        [Tooltip("Point the third-person camera orbits. Height comes from the profile.")]
        [SerializeField] private Transform _cameraPivot;

        [Tooltip("Component implementing ICharacterAnimationDriver. Found automatically in " +
                 "children when left empty.")]
        [SerializeField] private MonoBehaviour _animationDriverBehaviour;

        private ICharacterAnimationDriver _driver;
        private Renderer[] _renderers;
        private bool _visible = true;
        private bool _resolved;

        public CharacterProportionProfile Profile
        {
            get { return _profile; }
        }

        public Transform CameraPivot
        {
            get { return _cameraPivot != null ? _cameraPivot : transform; }
        }

        public Transform VisualRoot
        {
            get { return _visualRoot; }
        }

        public ICharacterAnimationDriver Driver
        {
            get
            {
                Resolve();
                return _driver;
            }
        }

        public bool IsVisible
        {
            get { return _visible; }
        }

        private void Awake()
        {
            Resolve();
        }

        private void Resolve()
        {
            if (_resolved) return;
            _resolved = true;

            _driver = _animationDriverBehaviour as ICharacterAnimationDriver;
            if (_driver == null)
            {
                // GetComponentInChildren works with interfaces, so any driver implementation
                // is picked up without the movement layer knowing which one it is.
                _driver = GetComponentInChildren<ICharacterAnimationDriver>(true);
            }

            _renderers = GetComponentsInChildren<Renderer>(true);
        }

        /// <summary>
        /// Push the proportion profile into the capsule, the visual scale and the camera pivot.
        /// Safe to call at runtime, which is how a character can change proportions live.
        /// </summary>
        public void ApplyProfile(ICharacterMotor motor)
        {
            if (_profile == null) return;

            if (motor != null)
            {
                motor.Resize(_profile.CapsuleHeight, _profile.CapsuleRadius);
                motor.SetStepOffset(_profile.StepOffset);
            }

            if (_visualRoot != null)
            {
                float scale = _profile.VisualScale;
                _visualRoot.localScale = new Vector3(scale, scale, scale);
            }

            if (_cameraPivot != null)
            {
                Vector3 local = _cameraPivot.localPosition;
                local.y = _profile.CameraPivotHeight;
                _cameraPivot.localPosition = local;
            }
        }

        public void Apply(in AnimationSnapshot snapshot, float deltaTime)
        {
            Resolve();
            if (_driver != null) _driver.Apply(snapshot, deltaTime);
        }

        public void Trigger(AnimationEventId id)
        {
            Resolve();
            if (_driver != null) _driver.Trigger(id);
        }

        /// <summary>
        /// Hide or show the character's meshes. This is how the Body Flicker makes the ninja
        /// vanish and reappear, with no ghost copies or trails involved.
        /// </summary>
        public void SetVisible(bool visible)
        {
            Resolve();
            if (_visible == visible) return;
            _visible = visible;

            if (_renderers == null) return;
            for (int i = 0; i < _renderers.Length; i++)
            {
                if (_renderers[i] != null) _renderers[i].enabled = visible;
            }
        }

        /// <summary>Re-scan for renderers after the visual model has been swapped at runtime.</summary>
        public void RefreshVisualCache()
        {
            _resolved = false;
            Resolve();
        }
    }
}
