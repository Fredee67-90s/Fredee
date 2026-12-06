namespace Fredee.Locomotion
{
    /// <summary>
    /// Supplies the yaw that camera-relative movement is measured against.
    /// <para>
    /// Declared here rather than in the camera namespace so the movement layer depends on an
    /// idea it owns, not on a particular camera implementation. A fixed arena camera, a
    /// lock-on camera or a cutscene rig can all satisfy it.
    /// </para>
    /// </summary>
    public interface ICameraYawProvider
    {
        /// <summary>Current yaw in degrees.</summary>
        float Yaw { get; }
    }
}
