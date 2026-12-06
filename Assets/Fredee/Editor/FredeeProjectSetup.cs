using System.Collections.Generic;
using UnityEditor;
using UnityEditor.Build;
using UnityEngine;
using UnityEngine.Rendering;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Applies the project-wide settings this game wants: linear colour, Android IL2CPP and
    /// ARM64, a Vulkan-first graphics API list, snappy gravity and a 60 Hz physics tick.
    /// <para>
    /// Done in code through the official APIs rather than by committing ProjectSettings YAML.
    /// Those files are version-specific and a hand-written one that Unity cannot parse resets
    /// silently; a setup pass can be re-run, reported on, and verified.
    /// </para>
    /// </summary>
    public static class FredeeProjectSetup
    {
        public const float Gravity = -28f;

        public static void Apply(List<string> report)
        {
            ApplyPlayerSettings(report);
            ApplyPhysics(report);
            ApplyTime(report);
            ApplyInputHandler(report);
        }

        private static void ApplyPlayerSettings(List<string> report)
        {
            if (string.IsNullOrEmpty(PlayerSettings.companyName) ||
                PlayerSettings.companyName == "DefaultCompany")
            {
                PlayerSettings.companyName = "Fredee";
            }
            PlayerSettings.productName = "Fredee";

            // Linear colour is effectively required for stylized cel shading to look right.
            if (PlayerSettings.colorSpace != ColorSpace.Linear)
            {
                PlayerSettings.colorSpace = ColorSpace.Linear;
                report.Add("Colour space set to Linear (triggers a shader reimport).");
            }

            PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;

            // Android: 64-bit only, IL2CPP, Vulkan first with GLES3 as the fallback for
            // older mid-range devices.
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
            PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel24;

            PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android, false);
            PlayerSettings.SetGraphicsAPIs(BuildTarget.Android, new[]
            {
                GraphicsDeviceType.Vulkan,
                GraphicsDeviceType.OpenGLES3
            });

            report.Add("Android: ARM64, IL2CPP, min API 24, Vulkan then GLES3.");
        }

        private static void ApplyPhysics(List<string> report)
        {
            // Stronger than earth gravity. Anime jumps rise fast and fall faster; real gravity
            // makes a character feel like it is wading.
            Physics.gravity = new Vector3(0f, Gravity, 0f);

            // Our own queries never want to hit triggers; hitboxes added later will be triggers.
            Physics.queriesHitTriggers = false;

            report.Add("Physics: gravity " + Gravity + " m/s^2, queries ignore triggers.");
        }

        private static void ApplyTime(List<string> report)
        {
            Time.fixedDeltaTime = 1f / 60f;
            Time.maximumDeltaTime = 0.1f;
            report.Add("Time: 60 Hz fixed timestep, 100 ms maximum delta time.");
        }

        /// <summary>
        /// Switches active input handling to "Both" so the project works whichever backend the
        /// code paths resolve to. There is no public API for this, so the setting is edited
        /// through the serialized project settings.
        /// </summary>
        private static void ApplyInputHandler(List<string> report)
        {
            Object[] assets = AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/ProjectSettings.asset");
            if (assets == null || assets.Length == 0)
            {
                report.Add("WARNING: could not open ProjectSettings.asset to set input handling.");
                return;
            }

            SerializedObject settings = new SerializedObject(assets[0]);
            SerializedProperty handler = settings.FindProperty("activeInputHandler");
            if (handler == null)
            {
                report.Add("WARNING: activeInputHandler property not found; set Project " +
                           "Settings > Player > Active Input Handling to 'Both' by hand.");
                return;
            }

            // 0 = Input Manager (old), 1 = Input System Package (new), 2 = Both.
            if (handler.intValue == 2)
            {
                report.Add("Active input handling already set to Both.");
                return;
            }

            handler.intValue = 2;
            settings.ApplyModifiedProperties();
            AssetDatabase.SaveAssets();
            report.Add("Active input handling set to Both. RESTART THE EDITOR for this to " +
                       "take effect.");
        }

        /// <summary>
        /// URP pipeline assets are not created here on purpose: their internal layout changes
        /// between URP versions, and a wrong one is worse than none. This reports what is
        /// missing and what to click.
        /// </summary>
        public static void CheckRenderPipeline(List<string> report)
        {
            if (GraphicsSettings.defaultRenderPipeline != null)
            {
                report.Add("Render pipeline: '" + GraphicsSettings.defaultRenderPipeline.name +
                           "' is assigned.");
                return;
            }

            report.Add("ACTION NEEDED: no render pipeline asset assigned, so the project is " +
                       "still on the built-in pipeline.");
            report.Add("  1. In the Project window: Assets/Fredee/Settings > right-click > " +
                       "Create > Rendering > URP Asset (with Universal Renderer)");
            report.Add("  2. Project Settings > Graphics > set Default Render Pipeline to it");
            report.Add("  3. Project Settings > Quality > set Render Pipeline Asset to it for " +
                       "each quality level");
            report.Add("  Placeholder materials adapt to whichever pipeline is active, so the " +
                       "test arena is usable either way.");
        }
    }
}
