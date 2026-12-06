using System.Collections.Generic;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace Fredee.EditorTools
{
    /// <summary>
    /// The menu entries that turn a freshly cloned repository into a project you can press
    /// Play in. Everything here is idempotent: running it twice changes nothing the second
    /// time, and it never overwrites a config asset you have tuned.
    /// </summary>
    public static class FredeeSetupWizard
    {
        private const string MenuRoot = "Fredee/";

        [MenuItem(MenuRoot + "Setup/Run Full Setup", false, 0)]
        public static void RunFullSetup()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())
            {
                Debug.Log("[Fredee] Setup cancelled; the open scene was not saved.");
                return;
            }

            List<string> report = new List<string>();
            report.Add("=== Fredee full setup ===");

            try
            {
                AssetDatabase.StartAssetEditing();

                report.Add("\n-- Folders --");
                FredeeAssetUtility.EnsureFolder(FredeePaths.Settings);
                FredeeAssetUtility.EnsureFolder(FredeePaths.Scenes);
                FredeeAssetUtility.EnsureFolder(FredeePaths.LocomotionAnimations);
                FredeeAssetUtility.EnsureFolder(FredeePaths.AirAnimations);
                FredeeAssetUtility.EnsureFolder(FredeePaths.DashAnimations);
                FredeeAssetUtility.EnsureFolder(FredeePaths.PlaceholderArt);
                report.Add("Folder layout ready.");
            }
            finally
            {
                AssetDatabase.StopAssetEditing();
                AssetDatabase.Refresh();
            }

            report.Add("\n-- Layers and physics --");
            FredeeLayerSetup.EnsureLayers(report);
            FredeeLayerSetup.EnsureCollisionMatrix(report);

            report.Add("\n-- Project settings --");
            FredeeProjectSetup.Apply(report);

            report.Add("\n-- Render pipeline --");
            FredeeProjectSetup.CheckRenderPipeline(report);

            report.Add("\n-- Configuration assets --");
            FredeeConfigAssetFactory.EnsureLocomotionConfig(report);
            FredeeConfigAssetFactory.EnsureCameraConfig(report);
            FredeeConfigAssetFactory.EnsureNormalProportions(report);
            FredeeConfigAssetFactory.EnsureChibiProportions(report);

            report.Add("\n-- Animator --");
            FredeeAnimatorFactory.EnsureController(report);

            report.Add("\n-- Test arena --");
            FredeeTestSceneFactory.Build(report);

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();

            report.Add("\n=== Setup finished ===");
            report.Add("Open " + FredeePaths.TestScene + " and press Play.");
            report.Add("Controls: WASD move, hold Shift to sprint, F1 toggles the HUD.");

            Debug.Log(string.Join("\n", report.ToArray()));
            EditorUtility.DisplayDialog("Fredee setup",
                "Setup finished. The full report is in the Console.\n\n" +
                "Next: open Assets/Fredee/Scenes/MovementTestArena.unity and press Play.",
                "OK");
        }

        [MenuItem(MenuRoot + "Setup/Rebuild Test Arena", false, 20)]
        public static void RebuildTestArena()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;

            List<string> report = new List<string>();
            report.Add("=== Rebuilding test arena ===");
            FredeeTestSceneFactory.Build(report);
            AssetDatabase.SaveAssets();
            Debug.Log(string.Join("\n", report.ToArray()));
        }

        [MenuItem(MenuRoot + "Setup/Rebuild Animator Controller", false, 21)]
        public static void RebuildAnimatorController()
        {
            List<string> report = new List<string>();
            report.Add("=== Rebuilding animator controller ===");
            FredeeAnimatorFactory.EnsureController(report);
            Debug.Log(string.Join("\n", report.ToArray()));
        }

        [MenuItem(MenuRoot + "Setup/Fix Layers and Collision Matrix", false, 22)]
        public static void FixLayers()
        {
            List<string> report = new List<string>();
            report.Add("=== Layers and collision matrix ===");
            FredeeLayerSetup.EnsureLayers(report);
            FredeeLayerSetup.EnsureCollisionMatrix(report);
            Debug.Log(string.Join("\n", report.ToArray()));
        }

        [MenuItem(MenuRoot + "Tools/Measure Animation Clip Speeds", false, 40)]
        public static void MeasureClipSpeeds()
        {
            string[] guids = AssetDatabase.FindAssets("t:AnimationClip", new[] { FredeePaths.Animations });
            if (guids.Length == 0)
            {
                Debug.Log("[Fredee] No animation clips found under " + FredeePaths.Animations +
                          ". Import clips first.");
                return;
            }

            List<string> report = new List<string>();
            report.Add("=== Animation clip root-motion speeds ===");
            report.Add("Copy the walk/run/sprint numbers into the proportion profile's " +
                       "reference speeds. That is what cancels foot sliding.");

            for (int i = 0; i < guids.Length; i++)
            {
                string path = AssetDatabase.GUIDToAssetPath(guids[i]);
                AnimationClip clip = AssetDatabase.LoadAssetAtPath<AnimationClip>(path);
                if (clip == null || clip.name.StartsWith("__preview__")) continue;

                Vector3 average = clip.averageSpeed;
                float horizontal = new Vector2(average.x, average.z).magnitude;

                report.Add(clip.name.PadRight(34) +
                           " horizontal " + horizontal.ToString("F2") + " m/s" +
                           "   length " + clip.length.ToString("F2") + "s" +
                           (horizontal < 0.01f ? "   (in-place clip, no root motion)" : string.Empty));
            }

            Debug.Log(string.Join("\n", report.ToArray()));
        }

        [MenuItem(MenuRoot + "Tools/Add Chibi Test Character To Open Scene", false, 41)]
        public static void AddChibiCharacter()
        {
            Presentation.CharacterProportionProfile chibi =
                AssetDatabase.LoadAssetAtPath<Presentation.CharacterProportionProfile>(
                    FredeePaths.ChibiProportions);
            Locomotion.LocomotionConfig config =
                AssetDatabase.LoadAssetAtPath<Locomotion.LocomotionConfig>(FredeePaths.LocomotionConfig);

            if (chibi == null || config == null)
            {
                Debug.LogError("[Fredee] Run Fredee > Setup > Run Full Setup first.");
                return;
            }

            FredeeProxyCharacterFactory.Materials materials = default(FredeeProxyCharacterFactory.Materials);
            materials.Body = AssetDatabase.LoadAssetAtPath<Material>(FredeePaths.NinjaBodyMaterial);
            materials.Accent = AssetDatabase.LoadAssetAtPath<Material>(FredeePaths.NinjaAccentMaterial);
            materials.Skin = AssetDatabase.LoadAssetAtPath<Material>(
                FredeePaths.PlaceholderArt + "/M_NinjaSkin.mat");

            GameObject chibiCharacter = FredeeProxyCharacterFactory.Build(
                "ChibiComparison", FredeeProxyShape.Chibi, chibi, config, materials, false);
            chibiCharacter.transform.position = new Vector3(3f, 0.2f, -8f);

            Undo.RegisterCreatedObjectUndo(chibiCharacter, "Add chibi test character");
            Selection.activeGameObject = chibiCharacter;

            Debug.Log("[Fredee] Added a chibi-proportioned character beside the player spawn. " +
                      "It has a ScriptedInputSource, so drive it from the inspector or from a " +
                      "test, and compare silhouettes against the normal-proportion player.");
        }

        [MenuItem(MenuRoot + "Open Test Arena", false, 60)]
        public static void OpenTestArena()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;

            if (AssetDatabase.LoadAssetAtPath<SceneAsset>(FredeePaths.TestScene) == null)
            {
                Debug.LogError("[Fredee] " + FredeePaths.TestScene +
                               " does not exist yet. Run Fredee > Setup > Run Full Setup.");
                return;
            }

            EditorSceneManager.OpenScene(FredeePaths.TestScene);
        }
    }
}
