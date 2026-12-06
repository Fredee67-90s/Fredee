using UnityEngine;

namespace Fredee.Core
{
    /// <summary>
    /// The project's layer names in one place, with lazily cached indices.
    /// <para>
    /// The important one is <see cref="PlayerPhased"/>. While a character is mid Body Flicker
    /// it is moved onto that layer, which the physics collision matrix is set up to not collide
    /// with Player or PlayerPhased. That is how the dash passes through other characters while
    /// still being stopped by walls, without disabling anyone's collider.
    /// </para>
    /// </summary>
    public static class FredeeLayers
    {
        public const string EnvironmentName = "Environment";
        public const string PlayerName = "Player";
        public const string PlayerPhasedName = "PlayerPhased";
        public const string HitboxName = "Hitbox";
        public const string HurtboxName = "Hurtbox";

        private static int _environment = -2;
        private static int _player = -2;
        private static int _playerPhased = -2;

        public static int Environment
        {
            get { return Resolve(ref _environment, EnvironmentName); }
        }

        public static int Player
        {
            get { return Resolve(ref _player, PlayerName); }
        }

        public static int PlayerPhased
        {
            get { return Resolve(ref _playerPhased, PlayerPhasedName); }
        }

        /// <summary>Everything a character's feet can stand on. Deliberately excludes characters.</summary>
        public static int GroundMask
        {
            get
            {
                int mask = 1 << 0; // Default
                if (Environment >= 0) mask |= 1 << Environment;
                return mask;
            }
        }

        /// <summary>Solid geometry a dash must respect. Deliberately excludes characters.</summary>
        public static int DashBlockingMask
        {
            get { return GroundMask; }
        }

        /// <summary>Characters, for Sprint Clash overlap queries.</summary>
        public static int CharacterMask
        {
            get
            {
                int mask = 0;
                if (Player >= 0) mask |= 1 << Player;
                if (PlayerPhased >= 0) mask |= 1 << PlayerPhased;
                return mask;
            }
        }

        private static int Resolve(ref int cache, string layerName)
        {
            if (cache == -2) cache = LayerMask.NameToLayer(layerName);
            return cache;
        }

        /// <summary>Call after editing layers so the cached indices are re-resolved.</summary>
        public static void InvalidateCache()
        {
            _environment = -2;
            _player = -2;
            _playerPhased = -2;
        }
    }
}
