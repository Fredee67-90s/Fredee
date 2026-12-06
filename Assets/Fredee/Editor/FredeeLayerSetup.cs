using System.Collections.Generic;
using Fredee.Core;
using UnityEditor;
using UnityEngine;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Creates the project's layers and the physics collision matrix the dash depends on.
    /// <para>
    /// The matrix rule that matters: PlayerPhased must not collide with Player or with
    /// PlayerPhased. That single pair of switches is what lets a Body Flicker pass through
    /// other characters while still being stopped by walls, and it is also why a dash can
    /// never accidentally trigger Sprint Clash.
    /// </para>
    /// </summary>
    public static class FredeeLayerSetup
    {
        /// <summary>Layer index to name. Indices 8+ only; 0-7 belong to Unity.</summary>
        private static readonly KeyValuePair<int, string>[] RequiredLayers =
        {
            new KeyValuePair<int, string>(8, FredeeLayers.EnvironmentName),
            new KeyValuePair<int, string>(9, FredeeLayers.PlayerName),
            new KeyValuePair<int, string>(10, FredeeLayers.PlayerPhasedName),
            new KeyValuePair<int, string>(11, FredeeLayers.HitboxName),
            new KeyValuePair<int, string>(12, FredeeLayers.HurtboxName)
        };

        public static bool EnsureLayers(List<string> report)
        {
            Object[] assets = AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/TagManager.asset");
            if (assets == null || assets.Length == 0)
            {
                report.Add("FAILED: could not open ProjectSettings/TagManager.asset.");
                return false;
            }

            SerializedObject tagManager = new SerializedObject(assets[0]);
            SerializedProperty layers = tagManager.FindProperty("layers");
            if (layers == null || !layers.isArray)
            {
                report.Add("FAILED: TagManager has no layers array.");
                return false;
            }

            bool changed = false;
            for (int i = 0; i < RequiredLayers.Length; i++)
            {
                int index = RequiredLayers[i].Key;
                string name = RequiredLayers[i].Value;
                if (index >= layers.arraySize) continue;

                SerializedProperty slot = layers.GetArrayElementAtIndex(index);
                if (slot.stringValue == name) continue;

                if (!string.IsNullOrEmpty(slot.stringValue))
                {
                    report.Add("WARNING: layer " + index + " is '" + slot.stringValue +
                               "', expected '" + name + "'. Left alone so nothing you set up " +
                               "by hand is overwritten; move it and run setup again.");
                    continue;
                }

                slot.stringValue = name;
                changed = true;
                report.Add("Created layer " + index + ": " + name);
            }

            if (changed)
            {
                tagManager.ApplyModifiedProperties();
                AssetDatabase.SaveAssets();
                FredeeLayers.InvalidateCache();
            }
            else
            {
                report.Add("Layers already correct.");
            }

            return true;
        }

        public static void EnsureCollisionMatrix(List<string> report)
        {
            FredeeLayers.InvalidateCache();

            int player = FredeeLayers.Player;
            int phased = FredeeLayers.PlayerPhased;
            int environment = FredeeLayers.Environment;

            if (player < 0 || phased < 0)
            {
                report.Add("FAILED: Player / PlayerPhased layers missing, collision matrix " +
                           "not configured.");
                return;
            }

            // The dash passes through characters...
            Physics.IgnoreLayerCollision(phased, player, true);
            Physics.IgnoreLayerCollision(phased, phased, true);

            // ...but never through the world.
            if (environment >= 0)
            {
                Physics.IgnoreLayerCollision(phased, environment, false);
                Physics.IgnoreLayerCollision(player, environment, false);
            }

            // Characters collide with each other normally, which is what Sprint Clash needs.
            Physics.IgnoreLayerCollision(player, player, false);

            AssetDatabase.SaveAssets();

            report.Add("Collision matrix: PlayerPhased ignores Player and PlayerPhased; " +
                       "both still collide with Environment.");
        }

        /// <summary>Reports whether the matrix is currently in the state the dash needs.</summary>
        public static bool IsCollisionMatrixCorrect(out string detail)
        {
            FredeeLayers.InvalidateCache();
            int player = FredeeLayers.Player;
            int phased = FredeeLayers.PlayerPhased;
            int environment = FredeeLayers.Environment;

            if (player < 0 || phased < 0)
            {
                detail = "Player or PlayerPhased layer is missing.";
                return false;
            }

            if (!Physics.GetIgnoreLayerCollision(phased, player))
            {
                detail = "PlayerPhased still collides with Player, so a dash would be blocked " +
                         "by other characters.";
                return false;
            }

            if (!Physics.GetIgnoreLayerCollision(phased, phased))
            {
                detail = "PlayerPhased still collides with itself, so two dashing characters " +
                         "would block each other.";
                return false;
            }

            if (environment >= 0 && Physics.GetIgnoreLayerCollision(phased, environment))
            {
                detail = "PlayerPhased ignores Environment, so a dash would pass through walls.";
                return false;
            }

            detail = "Correct.";
            return true;
        }
    }
}
