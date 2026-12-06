namespace Fredee.Locomotion
{
    /// <summary>
    /// Ground movement tiers. The numeric values double as the animator's blend positions,
    /// which is why they are explicit and contiguous.
    /// </summary>
    public enum Gait
    {
        Idle = 0,
        Walk = 1,
        Run = 2,

        /// <summary>The Naruto arms-back sprint.</summary>
        Sprint = 3
    }
}
