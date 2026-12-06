using System.Collections.Generic;
using System.Text;
using Fredee.CameraRig;
using Fredee.Core;
using Fredee.Locomotion;
using Fredee.Presentation;
using UnityEditor;
using UnityEditor.Animations;
using UnityEngine;
using UnityEngine.Rendering;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Checks the project is actually in the state the movement system needs, and says plainly
    /// what is wrong when it is not.
    /// <para>
    /// This exists because "the code is written" and "the mechanic works" are different
    /// claims. The validator covers the first kind of failure: missing layers, an unassigned
    /// render pipeline, an Animator with no clips. The play-mode tests cover behaviour. Feel
    /// is the one thing neither can judge, which is what the arena and the HUD are for.
    /// </para>
    /// </summary>
    public static class FredeeValidator
    {
        private enum Severity
        {
            Pass,
            Warning,
            Error
        }

        private struct Result
        {
            public Severity Severity;
            public string Check;
            public string Detail;
        }

        [MenuItem("Fredee/Validate Project", false, 61)]
        public static void Validate()
        {
            List<Result> results = new List<Result>();

            CheckLayers(results);
            CheckCollisionMatrix(results);
            CheckRenderPipeline(results);
            CheckConfigAssets(results);
            CheckAnimator(results);
            CheckScene(results);
            CheckPhysicsSettings(results);

            int errors = 0;
            int warnings = 0;
            StringBuilder builder = new StringBuilder(2048);
            builder.AppendLine("=== Fredee project validation ===");

            for (int i = 0; i < results.Count; i++)
            {
                Result result = results[i];
                string tag;
                switch (result.Severity)
                {
                    case Severity.Error:
                        tag = "FAIL ";
                        errors++;
                        break;
                    case Severity.Warning:
                        tag = "WARN ";
                        warnings++;
                        break;
                    default:
                        tag = "ok   ";
                        break;
                }

                builder.Append(tag).Append(result.Check);
                if (!string.IsNullOrEmpty(result.Detail))
                    builder.Append("\n        ").Append(result.Detail);
                builder.AppendLine();
            }

            builder.AppendLine();
            builder.AppendLine(errors == 0 && warnings == 0
                ? "Everything checked out."
                : errors + " failure(s), " + warnings + " warning(s).");

            string text = builder.ToString();
            if (errors > 0) Debug.LogError(text);
            else if (warnings > 0) Debug.LogWarning(text);
            else Debug.Log(text);
        }

        private static void Add(List<Result> results, Severity severity, string check, string detail)
        {
            Result result = default(Result);
            result.Severity = severity;
            result.Check = check;
            result.Detail = detail;
            results.Add(result);
        }

        private static void CheckLayers(List<Result> results)
        {
            FredeeLayers.InvalidateCache();

            CheckLayer(results, FredeeLayers.EnvironmentName, FredeeLayers.Environment);
            CheckLayer(results, FredeeLayers.PlayerName, FredeeLayers.Player);
            CheckLayer(results, FredeeLayers.PlayerPhasedName, FredeeLayers.PlayerPhased);
        }

        private static void CheckLayer(List<Result> results, string name, int index)
        {
            if (index >= 0)
            {
                Add(results, Severity.Pass, "Layer '" + name + "' exists (index " + index + ").", null);
            }
            else
            {
                Add(results, Severity.Error, "Layer '" + name + "' is missing.",
                    "Run Fredee > Setup > Fix Layers and Collision Matrix.");
            }
        }

        private static void CheckCollisionMatrix(List<Result> results)
        {
            string detail;
            if (FredeeLayerSetup.IsCollisionMatrixCorrect(out detail))
            {
                Add(results, Severity.Pass, "Physics collision matrix is set up for dash phasing.", null);
            }
            else
            {
                Add(results, Severity.Error, "Physics collision matrix is wrong.",
                    detail + " Run Fredee > Setup > Fix Layers and Collision Matrix.");
            }
        }

        private static void CheckRenderPipeline(List<Result> results)
        {
            if (GraphicsSettings.defaultRenderPipeline != null)
            {
                Add(results, Severity.Pass,
                    "Render pipeline '" + GraphicsSettings.defaultRenderPipeline.name + "' assigned.", null);
            }
            else
            {
                Add(results, Severity.Warning, "No render pipeline asset assigned.",
                    "The project is on the built-in pipeline. Movement works, but create a " +
                    "URP asset (Create > Rendering > URP Asset) and assign it in Project " +
                    "Settings > Graphics before any art work starts.");
            }
        }

        private static void CheckConfigAssets(List<Result> results)
        {
            CheckAsset<LocomotionConfig>(results, FredeePaths.LocomotionConfig, "Locomotion config");
            CheckAsset<ThirdPersonCameraConfig>(results, FredeePaths.CameraConfig, "Camera config");
            CheckAsset<CharacterProportionProfile>(results, FredeePaths.NormalProportions,
                                                   "Normal proportion profile");
            CheckAsset<CharacterProportionProfile>(results, FredeePaths.ChibiProportions,
                                                   "Chibi proportion profile");
        }

        private static void CheckAsset<T>(List<Result> results, string path, string label)
            where T : ScriptableObject
        {
            T asset = AssetDatabase.LoadAssetAtPath<T>(path);
            if (asset != null) Add(results, Severity.Pass, label + " present.", null);
            else Add(results, Severity.Error, label + " missing at " + path + ".",
                     "Run Fredee > Setup > Run Full Setup.");
        }

        private static void CheckAnimator(List<Result> results)
        {
            AnimatorController controller =
                AssetDatabase.LoadAssetAtPath<AnimatorController>(FredeePaths.AnimatorController);

            if (controller == null)
            {
                Add(results, Severity.Warning, "Animator controller not generated yet.",
                    "Only needed once you have real clips; the proxy driver does not use it.");
                return;
            }

            BlendTree tree = FindLocomotionTree(controller);
            if (tree == null)
            {
                Add(results, Severity.Error, "Animator controller has no Locomotion blend tree.",
                    "Run Fredee > Setup > Rebuild Animator Controller.");
                return;
            }

            int filled = 0;
            ChildMotion[] children = tree.children;
            for (int i = 0; i < children.Length; i++)
                if (children[i].motion != null) filled++;

            if (filled >= 4)
            {
                Add(results, Severity.Pass, "Locomotion blend tree has all 4 clips.", null);
            }
            else
            {
                Add(results, Severity.Warning,
                    "Locomotion blend tree has " + filled + " of 4 clips.",
                    "Import idle/walk/run/sprint clips into " + FredeePaths.LocomotionAnimations +
                    " and run Fredee > Setup > Rebuild Animator Controller. " +
                    "See docs/ANIMATION_CLIPS.md.");
            }
        }

        private static BlendTree FindLocomotionTree(AnimatorController controller)
        {
            if (controller.layers.Length == 0) return null;
            AnimatorStateMachine machine = controller.layers[0].stateMachine;

            for (int i = 0; i < machine.states.Length; i++)
            {
                AnimatorState state = machine.states[i].state;
                if (state == null) continue;
                if (state.name != FredeeAnimatorFactory.LocomotionStateName) continue;
                return state.motion as BlendTree;
            }
            return null;
        }

        private static void CheckScene(List<Result> results)
        {
            SceneAsset scene = AssetDatabase.LoadAssetAtPath<SceneAsset>(FredeePaths.TestScene);
            if (scene != null)
            {
                Add(results, Severity.Pass, "Test arena exists at " + FredeePaths.TestScene + ".", null);
            }
            else
            {
                Add(results, Severity.Error, "Test arena missing.",
                    "Run Fredee > Setup > Rebuild Test Arena.");
            }

            bool inBuild = false;
            EditorBuildSettingsScene[] scenes = EditorBuildSettings.scenes;
            for (int i = 0; i < scenes.Length; i++)
                if (scenes[i].path == FredeePaths.TestScene && scenes[i].enabled) inBuild = true;

            if (inBuild)
            {
                Add(results, Severity.Pass, "Test arena is in Build Settings.", null);
            }
            else
            {
                Add(results, Severity.Warning, "Test arena is not an enabled scene in Build Settings.",
                    "An Android build would start somewhere else. Run Fredee > Setup > " +
                    "Rebuild Test Arena.");
            }
        }

        private static void CheckPhysicsSettings(List<Result> results)
        {
            if (Mathf.Abs(Physics.gravity.y - FredeeProjectSetup.Gravity) < 0.01f)
            {
                Add(results, Severity.Pass,
                    "Gravity is " + FredeeProjectSetup.Gravity + " m/s^2.", null);
            }
            else
            {
                Add(results, Severity.Warning,
                    "Gravity is " + Physics.gravity.y.ToString("F1") + ", expected " +
                    FredeeProjectSetup.Gravity + ".",
                    "The character uses the gravity in LocomotionConfig, not this, so movement " +
                    "still behaves. Worth matching so future ragdolls and props agree.");
            }

            if (Mathf.Abs(Time.fixedDeltaTime - 1f / 60f) < 0.0005f)
            {
                Add(results, Severity.Pass, "Fixed timestep is 60 Hz.", null);
            }
            else
            {
                Add(results, Severity.Warning,
                    "Fixed timestep is " + (1f / Time.fixedDeltaTime).ToString("F0") + " Hz, expected 60.",
                    "Run Fredee > Setup > Run Full Setup.");
            }
        }
    }
}
