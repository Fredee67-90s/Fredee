using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// Accepts and discards everything. Used by headless tests and by characters that have
    /// no visual yet, so movement can always be exercised on its own.
    /// </summary>
    [AddComponentMenu("Fredee/Presentation/Null Animation Driver")]
    public sealed class NullAnimationDriver : MonoBehaviour, ICharacterAnimationDriver
    {
        public AnimationSnapshot LastSnapshot { get; private set; }
        public AnimationEventId LastTrigger { get; private set; }

        public void Apply(in AnimationSnapshot snapshot, float deltaTime)
        {
            LastSnapshot = snapshot;
        }

        public void Trigger(AnimationEventId id)
        {
            LastTrigger = id;
        }
    }
}
