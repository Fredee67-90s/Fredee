using System;
using UnityEngine;

namespace Fredee.Presentation
{
    /// <summary>
    /// Bone references for the placeholder proxy figure. Deliberately a small, explicit set:
    /// enough to read movement quality from, nothing more.
    /// </summary>
    [Serializable]
    public sealed class ProxyRigBones
    {
        public Transform Hips;
        public Transform Spine;
        public Transform Head;
        public Transform UpperArmLeft;
        public Transform LowerArmLeft;
        public Transform UpperArmRight;
        public Transform LowerArmRight;
        public Transform UpperLegLeft;
        public Transform LowerLegLeft;
        public Transform UpperLegRight;
        public Transform LowerLegRight;
        public Transform Scarf;

        public bool IsComplete
        {
            get
            {
                return Hips != null && Spine != null &&
                       UpperArmLeft != null && UpperArmRight != null &&
                       UpperLegLeft != null && UpperLegRight != null;
            }
        }
    }
}
