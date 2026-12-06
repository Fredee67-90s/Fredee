namespace Fredee.Core
{
    /// <summary>
    /// A value-type countdown. Used for cooldowns, coyote time and input buffers.
    /// Being a struct, it never allocates and can live inside other structs.
    /// </summary>
    public struct CountdownTimer
    {
        private float _remaining;

        public bool IsRunning
        {
            get { return _remaining > 0f; }
        }

        public float Remaining
        {
            get { return _remaining > 0f ? _remaining : 0f; }
        }

        public void Set(float duration)
        {
            _remaining = duration;
        }

        public void Clear()
        {
            _remaining = 0f;
        }

        public void Tick(float deltaTime)
        {
            if (_remaining > 0f)
            {
                _remaining -= deltaTime;
                if (_remaining < 0f) _remaining = 0f;
            }
        }

        /// <summary>Returns true once while the timer is running, then clears it.</summary>
        public bool TryConsume()
        {
            if (_remaining > 0f)
            {
                _remaining = 0f;
                return true;
            }
            return false;
        }
    }
}
