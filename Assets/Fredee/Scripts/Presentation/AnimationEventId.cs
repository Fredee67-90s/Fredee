namespace Fredee.Presentation
{
    /// <summary>
    /// One-shot animation events the movement layer can request.
    /// <para>
    /// The full set is declared now, in stage 1, even though only locomotion is implemented.
    /// That way the presentation contract does not change shape as jumping, dashing and the
    /// backflip arrive, and a character model can be authored against a stable list.
    /// </para>
    /// </summary>
    public enum AnimationEventId
    {
        None = 0,
        Jump = 1,
        DoubleJump = 2,
        Land = 3,
        HardLand = 4,
        Backflip = 5,
        SideStepLeft = 6,
        SideStepRight = 7,
        BodyFlicker = 8,
        ClashImpact = 9
    }
}
