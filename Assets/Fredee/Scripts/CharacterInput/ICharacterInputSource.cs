namespace Fredee.CharacterInput
{
    /// <summary>
    /// Anything that can drive a character: a keyboard, an on-screen touch pad, a test script,
    /// and later a network replay or an AI. The movement layer only ever sees this interface.
    /// </summary>
    public interface ICharacterInputSource
    {
        /// <summary>
        /// Called exactly once per frame, before movement runs, by the single update driver.
        /// Implementations read their device here and nowhere else.
        /// </summary>
        void Sample(float deltaTime);

        /// <summary>Continuous intent for this frame.</summary>
        MoveIntent Intent { get; }

        /// <summary>True once per buffered jump press. Clears the buffer.</summary>
        bool ConsumeJump();

        /// <summary>True once per buffered Body Flicker / dash press. Clears the buffer.</summary>
        bool ConsumeDash();

        /// <summary>
        /// True once per buffered evasive side-step press.
        /// <paramref name="sign"/> is -1 for left and +1 for right.
        /// </summary>
        bool ConsumeSideStep(out float sign);

        /// <summary>Drops every buffered press. Called on respawn, stun or state resets.</summary>
        void FlushBufferedPresses();
    }
}
