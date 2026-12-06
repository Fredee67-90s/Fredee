using UnityEngine;

namespace Fredee.Bootstrap
{
    /// <summary>
    /// Applies the runtime settings a mobile action game wants, at startup, in one place.
    /// <para>
    /// Frame pacing matters more than raw throughput for how responsive movement feels: a
    /// steady 60 is better than an unsteady 90. On Android, vSync is disabled and the target
    /// frame rate is set explicitly, which is what actually governs pacing there.
    /// </para>
    /// </summary>
    [AddComponentMenu("Fredee/Bootstrap/Mobile Runtime Bootstrap")]
    [DefaultExecutionOrder(-500)]
    public sealed class MobileRuntimeBootstrap : MonoBehaviour
    {
        [Header("Frame pacing")]
        [SerializeField] private int _targetFrameRate = 60;
        [Tooltip("Set to 0 on mobile so targetFrameRate governs pacing instead of the display " +
                 "refresh interval.")]
        [SerializeField] private int _vSyncCount;

        [Header("Simulation")]
        [Tooltip("Physics tick rate. 60Hz matches the movement tick and keeps queries current.")]
        [SerializeField] private float _fixedTimestep = 1f / 60f;

        [Tooltip("Longest frame Unity will simulate. Caps the catch-up work after a hitch.")]
        [SerializeField] private float _maximumDeltaTime = 0.1f;

        [Header("Device")]
        [SerializeField] private bool _keepScreenAwake = true;

        [Tooltip("Rendering resolution as a fraction of native. 0.8-0.9 buys a lot of GPU " +
                 "headroom on high-DPI phones at very little visual cost. 1 disables scaling.")]
        [SerializeField, Range(0.5f, 1f)] private float _mobileResolutionScale = 1f;

        private void Awake()
        {
            Application.targetFrameRate = _targetFrameRate;
            QualitySettings.vSyncCount = _vSyncCount;

            Time.fixedDeltaTime = _fixedTimestep;
            Time.maximumDeltaTime = _maximumDeltaTime;

            if (_keepScreenAwake) Screen.sleepTimeout = SleepTimeout.NeverSleep;

#if UNITY_ANDROID && !UNITY_EDITOR
            if (_mobileResolutionScale < 0.999f)
            {
                int width = Mathf.RoundToInt(Screen.width * _mobileResolutionScale);
                int height = Mathf.RoundToInt(Screen.height * _mobileResolutionScale);
                Screen.SetResolution(width, height, true);
            }
#endif
        }
    }
}
