namespace Fredee.Presentation
{
    /// <summary>
    /// The seam between movement and visuals.
    /// <para>
    /// Movement code never touches an <c>Animator</c>. It hands over an
    /// <see cref="AnimationSnapshot"/>, and whatever is on the other side decides what to do
    /// with it: a Humanoid rig with retargeted clips, a procedural placeholder, or nothing at
    /// all. This is what makes the character model genuinely replaceable, and what keeps the
    /// movement system independent of chibi or normal body proportions.
    /// </para>
    /// </summary>
    public interface ICharacterAnimationDriver
    {
        void Apply(in AnimationSnapshot snapshot, float deltaTime);

        /// <summary>Request a one-shot animation such as a jump or a backflip.</summary>
        void Trigger(AnimationEventId id);
    }
}
