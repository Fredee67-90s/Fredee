using Fredee.Core;

namespace Fredee.CharacterInput
{
    /// <summary>
    /// A button press that stays available for a short window after it happened.
    /// <para>
    /// Input buffering is the difference between a controller that feels responsive and one
    /// that feels like it ignores you: a jump pressed 80 ms before landing should still jump.
    /// Movement code calls <see cref="TryConsume"/>, which guarantees a single press is
    /// never acted on twice.
    /// </para>
    /// </summary>
    public struct BufferedPress
    {
        private CountdownTimer _buffer;
        private bool _held;

        public bool IsHeld
        {
            get { return _held; }
        }

        public bool IsBuffered
        {
            get { return _buffer.IsRunning; }
        }

        public void Tick(float deltaTime)
        {
            _buffer.Tick(deltaTime);
        }

        /// <summary>Feed the raw device state each frame; the edge is detected here.</summary>
        public void Update(bool isDown, float bufferSeconds, float deltaTime)
        {
            _buffer.Tick(deltaTime);
            if (isDown && !_held) _buffer.Set(bufferSeconds);
            _held = isDown;
        }

        /// <summary>Register a press from a source that only reports edges (such as touch buttons).</summary>
        public void Press(float bufferSeconds)
        {
            _buffer.Set(bufferSeconds);
            _held = true;
        }

        public void Release()
        {
            _held = false;
        }

        public bool TryConsume()
        {
            return _buffer.TryConsume();
        }

        public void Flush()
        {
            _buffer.Clear();
        }
    }
}
