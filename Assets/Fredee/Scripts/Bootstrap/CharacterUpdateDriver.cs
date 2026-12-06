using System.Collections.Generic;
using Fredee.CameraRig;
using Fredee.Locomotion;
using UnityEngine;

namespace Fredee.Bootstrap
{
    /// <summary>
    /// The single <c>Update</c> for the whole movement system.
    /// <para>
    /// Every character and camera registers here instead of running its own Update. Two
    /// reasons, both of which matter on Android:
    /// </para>
    /// <list type="bullet">
    /// <item>
    /// Update order becomes explicit and deterministic. All characters move, then all
    /// cameras follow. Scattered Update methods are ordered arbitrarily by Unity, which
    /// shows up as a frame of camera jitter that is very hard to track down later.
    /// </item>
    /// <item>
    /// Unity's per-MonoBehaviour Update dispatch crosses the native/managed boundary once
    /// per component. One Update plus a plain loop avoids that cost entirely, which is
    /// free performance once there are characters, effects and projectiles in the scene.
    /// </item>
    /// </list>
    /// <para>
    /// The driver creates itself on demand, so a scene never has to remember to include it.
    /// </para>
    /// </summary>
    [DefaultExecutionOrder(-200)]
    [AddComponentMenu("")]
    public sealed class CharacterUpdateDriver : MonoBehaviour
    {
        private static CharacterUpdateDriver _instance;

        private readonly List<CharacterLocomotion> _characters = new List<CharacterLocomotion>(8);
        private readonly List<ThirdPersonCamera> _cameras = new List<ThirdPersonCamera>(2);

        /// <summary>Characters currently being ticked. Read-only; used by the debug HUD.</summary>
        public IReadOnlyList<CharacterLocomotion> Characters
        {
            get { return _characters; }
        }

        public static CharacterUpdateDriver Instance
        {
            get { return _instance; }
        }

        public static void Register(CharacterLocomotion character)
        {
            if (character == null) return;
            CharacterUpdateDriver driver = EnsureInstance();
            if (driver == null) return;
            if (!driver._characters.Contains(character)) driver._characters.Add(character);
        }

        public static void Unregister(CharacterLocomotion character)
        {
            if (_instance == null || character == null) return;
            _instance._characters.Remove(character);
        }

        public static void RegisterCamera(ThirdPersonCamera camera)
        {
            if (camera == null) return;
            CharacterUpdateDriver driver = EnsureInstance();
            if (driver == null) return;
            if (!driver._cameras.Contains(camera)) driver._cameras.Add(camera);
        }

        public static void UnregisterCamera(ThirdPersonCamera camera)
        {
            if (_instance == null || camera == null) return;
            _instance._cameras.Remove(camera);
        }

        private static CharacterUpdateDriver EnsureInstance()
        {
            if (_instance != null) return _instance;
            if (!Application.isPlaying) return null;

            GameObject host = new GameObject("[Fredee] Character Update Driver");
            host.hideFlags = HideFlags.DontSave;
            _instance = host.AddComponent<CharacterUpdateDriver>();
            return _instance;
        }

        private void Awake()
        {
            if (_instance != null && _instance != this)
            {
                Destroy(gameObject);
                return;
            }
            _instance = this;
        }

        private void OnDestroy()
        {
            if (_instance == this) _instance = null;
        }

        private void Update()
        {
            float deltaTime = Time.deltaTime;

            // Characters first: every capsule reaches its new position before anything looks
            // at it.
            for (int i = _characters.Count - 1; i >= 0; i--)
            {
                CharacterLocomotion character = _characters[i];
                if (character == null)
                {
                    _characters.RemoveAt(i);
                    continue;
                }
                character.Tick(deltaTime);
            }

            // Cameras second, so they frame this frame's positions rather than last frame's.
            for (int i = _cameras.Count - 1; i >= 0; i--)
            {
                ThirdPersonCamera camera = _cameras[i];
                if (camera == null)
                {
                    _cameras.RemoveAt(i);
                    continue;
                }
                camera.Tick(deltaTime);
            }
        }
    }
}
