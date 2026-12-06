using System.Collections.Generic;
using Fredee.CameraRig;
using Fredee.Locomotion;
using Fredee.Presentation;
using UnityEditor;
using UnityEngine;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Creates the configuration assets with their defaults, including both proportion
    /// profiles so chibi and normal-anime builds can be compared by swapping one reference.
    /// Existing assets are never overwritten, so tuning survives re-running setup.
    /// </summary>
    public static class FredeeConfigAssetFactory
    {
        public static LocomotionConfig EnsureLocomotionConfig(List<string> report)
        {
            bool existed = AssetDatabase.LoadAssetAtPath<LocomotionConfig>(FredeePaths.LocomotionConfig) != null;
            LocomotionConfig config = FredeeAssetUtility.LoadOrCreate<LocomotionConfig>(FredeePaths.LocomotionConfig);
            report.Add(existed
                ? "Locomotion config already present (left untouched so your tuning survives)."
                : "Created " + FredeePaths.LocomotionConfig);
            return config;
        }

        public static ThirdPersonCameraConfig EnsureCameraConfig(List<string> report)
        {
            bool existed = AssetDatabase.LoadAssetAtPath<ThirdPersonCameraConfig>(FredeePaths.CameraConfig) != null;
            ThirdPersonCameraConfig config =
                FredeeAssetUtility.LoadOrCreate<ThirdPersonCameraConfig>(FredeePaths.CameraConfig);
            report.Add(existed
                ? "Camera config already present."
                : "Created " + FredeePaths.CameraConfig);
            return config;
        }

        public static CharacterProportionProfile EnsureNormalProportions(List<string> report)
        {
            bool existed = AssetDatabase.LoadAssetAtPath<CharacterProportionProfile>(
                FredeePaths.NormalProportions) != null;

            CharacterProportionProfile profile =
                FredeeAssetUtility.LoadOrCreate<CharacterProportionProfile>(FredeePaths.NormalProportions);

            if (!existed)
            {
                // 1.8 m teenage-ninja proportions.
                SerializedObject so = new SerializedObject(profile);
                Set(so, "_capsuleHeight", 1.8f);
                Set(so, "_capsuleRadius", 0.3f);
                Set(so, "_stepOffset", 0.35f);
                Set(so, "_visualScale", 1f);
                Set(so, "_cameraPivotHeight", 1.45f);
                Set(so, "_walkClipSpeed", 1.9f);
                Set(so, "_runClipSpeed", 5.6f);
                Set(so, "_sprintClipSpeed", 10f);
                so.ApplyModifiedProperties();
                report.Add("Created " + FredeePaths.NormalProportions + " (1.8 m anime-human).");
            }
            else
            {
                report.Add("Normal proportion profile already present.");
            }

            return profile;
        }

        public static CharacterProportionProfile EnsureChibiProportions(List<string> report)
        {
            bool existed = AssetDatabase.LoadAssetAtPath<CharacterProportionProfile>(
                FredeePaths.ChibiProportions) != null;

            CharacterProportionProfile profile =
                FredeeAssetUtility.LoadOrCreate<CharacterProportionProfile>(FredeePaths.ChibiProportions);

            if (!existed)
            {
                // Chibi: roughly 4 heads tall, a shorter and slightly wider capsule. The
                // gameplay speeds in LocomotionConfig stay the same, so the game plays
                // identically; only the clip reference speeds drop, because a shorter rig's
                // stride covers less ground per cycle.
                SerializedObject so = new SerializedObject(profile);
                Set(so, "_capsuleHeight", 1.15f);
                Set(so, "_capsuleRadius", 0.28f);
                Set(so, "_stepOffset", 0.24f);
                Set(so, "_visualScale", 0.64f);
                Set(so, "_cameraPivotHeight", 0.95f);
                Set(so, "_walkClipSpeed", 1.25f);
                Set(so, "_runClipSpeed", 3.6f);
                Set(so, "_sprintClipSpeed", 6.4f);
                so.ApplyModifiedProperties();
                report.Add("Created " + FredeePaths.ChibiProportions + " (chibi, ~4 heads tall).");
            }
            else
            {
                report.Add("Chibi proportion profile already present.");
            }

            return profile;
        }

        private static void Set(SerializedObject so, string propertyName, float value)
        {
            SerializedProperty property = so.FindProperty(propertyName);
            if (property != null) property.floatValue = value;
        }
    }
}
