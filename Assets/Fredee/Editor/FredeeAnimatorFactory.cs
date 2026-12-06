using System.Collections.Generic;
using Fredee.Presentation;
using UnityEditor;
using UnityEditor.Animations;
using UnityEngine;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Builds the Animator Controller: parameters, and a 1D locomotion blend tree over the
    /// 0..3 gait axis with idle, walk, run and sprint on it.
    /// <para>
    /// Generated rather than committed because a .controller file is version-specific YAML.
    /// Generating it also means the clip slots can be refilled whenever new clips are dropped
    /// in, and that missing clips are reported by name instead of failing silently.
    /// </para>
    /// </summary>
    public static class FredeeAnimatorFactory
    {
        public const string LocomotionStateName = "Locomotion";

        /// <summary>Blend tree slots, in blend order. Clip names are matched case-insensitively.</summary>
        private static readonly string[] SlotKeywords = { "idle", "walk", "run", "sprint" };
        private static readonly float[] SlotThresholds = { 0f, 1f, 2f, 3f };

        private static readonly string[] FloatParameters =
        {
            AnimatorAnimationDriver.GaitBlendParam,
            AnimatorAnimationDriver.PlanarSpeedParam,
            AnimatorAnimationDriver.VerticalSpeedParam,
            AnimatorAnimationDriver.TurnRateParam,
            AnimatorAnimationDriver.MoveXParam,
            AnimatorAnimationDriver.MoveYParam
        };

        private static readonly AnimationEventId[] TriggerEvents =
        {
            AnimationEventId.Jump,
            AnimationEventId.DoubleJump,
            AnimationEventId.Land,
            AnimationEventId.HardLand,
            AnimationEventId.Backflip,
            AnimationEventId.SideStepLeft,
            AnimationEventId.SideStepRight,
            AnimationEventId.BodyFlicker,
            AnimationEventId.ClashImpact
        };

        public static AnimatorController EnsureController(List<string> report)
        {
            FredeeAssetUtility.EnsureFolder(FredeePaths.Animations);
            FredeeAssetUtility.EnsureFolder(FredeePaths.LocomotionAnimations);
            FredeeAssetUtility.EnsureFolder(FredeePaths.AirAnimations);
            FredeeAssetUtility.EnsureFolder(FredeePaths.DashAnimations);

            AnimatorController controller =
                AssetDatabase.LoadAssetAtPath<AnimatorController>(FredeePaths.AnimatorController);

            bool created = false;
            if (controller == null)
            {
                controller = AnimatorController.CreateAnimatorControllerAtPath(FredeePaths.AnimatorController);
                created = true;
            }

            EnsureParameters(controller);
            BlendTree tree = EnsureLocomotionState(controller);
            FillBlendTree(controller, tree, report);

            EditorUtility.SetDirty(controller);
            AssetDatabase.SaveAssets();

            report.Add(created
                ? "Created " + FredeePaths.AnimatorController
                : "Refreshed " + FredeePaths.AnimatorController);

            return controller;
        }

        private static void EnsureParameters(AnimatorController controller)
        {
            for (int i = 0; i < FloatParameters.Length; i++)
                AddFloatIfMissing(controller, FloatParameters[i], 0f);

            // Playback scaling defaults to 1 so an unconfigured controller plays at normal speed.
            AddFloatIfMissing(controller, AnimatorAnimationDriver.SpeedMultiplierParam, 1f);

            AddIfMissing(controller, AnimatorAnimationDriver.GroundedParam,
                         AnimatorControllerParameterType.Bool);

            for (int i = 0; i < TriggerEvents.Length; i++)
            {
                string name = AnimatorAnimationDriver.TriggerNameFor(TriggerEvents[i]);
                if (!string.IsNullOrEmpty(name))
                    AddIfMissing(controller, name, AnimatorControllerParameterType.Trigger);
            }
        }

        private static void AddFloatIfMissing(AnimatorController controller, string name, float defaultValue)
        {
            if (HasParameter(controller, name)) return;
            AnimatorControllerParameter parameter = new AnimatorControllerParameter();
            parameter.name = name;
            parameter.type = AnimatorControllerParameterType.Float;
            parameter.defaultFloat = defaultValue;
            controller.AddParameter(parameter);
        }

        private static void AddIfMissing(AnimatorController controller, string name,
                                         AnimatorControllerParameterType type)
        {
            if (HasParameter(controller, name)) return;
            controller.AddParameter(name, type);
        }

        private static bool HasParameter(AnimatorController controller, string name)
        {
            AnimatorControllerParameter[] parameters = controller.parameters;
            for (int i = 0; i < parameters.Length; i++)
                if (parameters[i].name == name) return true;
            return false;
        }

        private static BlendTree EnsureLocomotionState(AnimatorController controller)
        {
            AnimatorStateMachine machine = controller.layers[0].stateMachine;

            for (int i = 0; i < machine.states.Length; i++)
            {
                AnimatorState state = machine.states[i].state;
                if (state == null || state.name != LocomotionStateName) continue;

                BlendTree existing = state.motion as BlendTree;
                if (existing != null)
                {
                    ConfigureState(state);
                    ConfigureTree(existing);
                    return existing;
                }
            }

            BlendTree tree;
            AnimatorState created = controller.CreateBlendTreeInController(LocomotionStateName, out tree, 0);
            ConfigureState(created);
            ConfigureTree(tree);
            machine.defaultState = created;
            return tree;
        }

        private static void ConfigureState(AnimatorState state)
        {
            // The locomotion state's playback speed is driven by AnimSpeed, which is what
            // cancels foot sliding at speeds between the authored clip speeds.
            state.speedParameterActive = true;
            state.speedParameter = AnimatorAnimationDriver.SpeedMultiplierParam;
        }

        private static void ConfigureTree(BlendTree tree)
        {
            tree.blendType = BlendTreeType.Simple1D;
            tree.blendParameter = AnimatorAnimationDriver.GaitBlendParam;
            tree.useAutomaticThresholds = false;
        }

        private static void FillBlendTree(AnimatorController controller, BlendTree tree,
                                          List<string> report)
        {
            AnimationClip[] clips = LoadLocomotionClips();

            List<ChildMotion> children = new List<ChildMotion>(4);
            List<string> missing = new List<string>(4);

            for (int slot = 0; slot < SlotKeywords.Length; slot++)
            {
                AnimationClip match = FindClip(clips, SlotKeywords[slot]);
                if (match == null)
                {
                    missing.Add(SlotKeywords[slot]);
                    continue;
                }

                ChildMotion child = new ChildMotion();
                child.motion = match;
                child.threshold = SlotThresholds[slot];
                child.timeScale = 1f;
                child.directBlendParameter = AnimatorAnimationDriver.GaitBlendParam;
                children.Add(child);
            }

            tree.children = children.ToArray();

            if (children.Count > 0)
            {
                report.Add("Blend tree filled with " + children.Count + " of 4 clips.");
            }

            if (missing.Count > 0)
            {
                report.Add("MISSING CLIPS (" + string.Join(", ", missing.ToArray()) + "). " +
                           "Drop clips whose names contain those words into " +
                           FredeePaths.LocomotionAnimations + " and run " +
                           "Fredee > Setup > Rebuild Animator Controller. " +
                           "Until then the test character uses the procedural proxy driver, " +
                           "so movement is still testable.");
            }
        }

        private static AnimationClip[] LoadLocomotionClips()
        {
            string[] guids = AssetDatabase.FindAssets("t:AnimationClip",
                                                      new[] { FredeePaths.LocomotionAnimations });
            List<AnimationClip> clips = new List<AnimationClip>(guids.Length);

            for (int i = 0; i < guids.Length; i++)
            {
                string path = AssetDatabase.GUIDToAssetPath(guids[i]);
                AnimationClip clip = AssetDatabase.LoadAssetAtPath<AnimationClip>(path);
                // Skip the __preview__ clips Unity generates inside imported models.
                if (clip != null && !clip.name.StartsWith("__preview__")) clips.Add(clip);
            }

            return clips.ToArray();
        }

        private static AnimationClip FindClip(AnimationClip[] clips, string keyword)
        {
            // Prefer an exact name match, then fall back to a contains match, so both
            // "Run.anim" and "Mixamo_FastRun_Inplace" are found.
            for (int i = 0; i < clips.Length; i++)
                if (string.Equals(clips[i].name, keyword, System.StringComparison.OrdinalIgnoreCase))
                    return clips[i];

            for (int i = 0; i < clips.Length; i++)
                if (clips[i].name.ToLowerInvariant().Contains(keyword))
                    return clips[i];

            return null;
        }
    }
}
