namespace Fredee.EditorTools
{
    /// <summary>
    /// Proportions for the placeholder figure.
    /// <para>
    /// Exists so the undecided chibi-versus-normal question can be looked at rather than
    /// argued about: build one of each in the arena and run them side by side. Nothing in
    /// the movement system reads this; it only shapes the stand-in geometry.
    /// </para>
    /// </summary>
    public struct FredeeProxyShape
    {
        /// <summary>Total height in metres the geometry is authored to.</summary>
        public float Height;

        /// <summary>Head size multiplier. Chibi heads are far larger relative to the body.</summary>
        public float HeadScale;

        /// <summary>Limb length multiplier. Chibi limbs are short and stubby.</summary>
        public float LimbScale;

        /// <summary>Body thickness multiplier.</summary>
        public float GirthScale;

        public static FredeeProxyShape NormalAnime
        {
            get
            {
                FredeeProxyShape shape = default(FredeeProxyShape);
                shape.Height = 1.8f;
                shape.HeadScale = 1f;
                shape.LimbScale = 1f;
                shape.GirthScale = 1f;
                return shape;
            }
        }

        public static FredeeProxyShape Chibi
        {
            get
            {
                // Roughly four heads tall: an oversized head, short limbs, chunkier torso.
                FredeeProxyShape shape = default(FredeeProxyShape);
                shape.Height = 1.15f;
                shape.HeadScale = 1.95f;
                shape.LimbScale = 0.62f;
                shape.GirthScale = 1.3f;
                return shape;
            }
        }
    }
}
