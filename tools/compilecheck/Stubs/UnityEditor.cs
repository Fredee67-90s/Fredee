using System;
using System.Collections.Generic;

namespace UnityEditor
{
    public class SerializedProperty
    {
        public string stringValue { get; set; }
        public int intValue { get; set; }
        public float floatValue { get; set; }
        public bool boolValue { get; set; }
        public UnityEngine.Object objectReferenceValue { get; set; }
        public bool isArray { get { return false; } }
        public int arraySize { get; set; }
        public SerializedProperty GetArrayElementAtIndex(int index) { return null; }
        public void InsertArrayElementAtIndex(int index) { }
    }

    public class SerializedObject
    {
        public SerializedObject(UnityEngine.Object target) { }
        public SerializedProperty FindProperty(string path) { return null; }
        public bool ApplyModifiedProperties() { return false; }
        public bool ApplyModifiedPropertiesWithoutUndo() { return false; }
        public void Update() { }
    }

    public static class AssetDatabase
    {
        public static T LoadAssetAtPath<T>(string path) where T : UnityEngine.Object { return null; }
        public static UnityEngine.Object[] LoadAllAssetsAtPath(string path)
        { return new UnityEngine.Object[0]; }
        public static void CreateAsset(UnityEngine.Object asset, string path) { }
        public static string CreateFolder(string parentFolder, string newFolderName) { return ""; }
        public static bool IsValidFolder(string path) { return false; }
        public static string[] FindAssets(string filter) { return new string[0]; }
        public static string[] FindAssets(string filter, string[] searchInFolders) { return new string[0]; }
        public static string GUIDToAssetPath(string guid) { return ""; }
        public static void SaveAssets() { }
        public static void Refresh() { }
        public static void StartAssetEditing() { }
        public static void StopAssetEditing() { }
        public static bool DeleteAsset(string path) { return false; }
    }

    public static class EditorUtility
    {
        public static void SetDirty(UnityEngine.Object target) { }
        public static bool DisplayDialog(string title, string message, string ok) { return false; }
        public static bool DisplayDialog(string title, string message, string ok, string cancel) { return false; }
    }

    [AttributeUsage(AttributeTargets.Method)]
    public sealed class MenuItemAttribute : Attribute
    {
        public MenuItemAttribute(string itemName) { }
        public MenuItemAttribute(string itemName, bool isValidateFunction) { }
        public MenuItemAttribute(string itemName, bool isValidateFunction, int priority) { }
    }

    public class SceneAsset : UnityEngine.Object { }

    public class EditorBuildSettingsScene
    {
        public EditorBuildSettingsScene(string path, bool enabled) { }
        public string path { get; set; }
        public bool enabled { get; set; }
    }

    public static class EditorBuildSettings
    {
        public static EditorBuildSettingsScene[] scenes { get; set; }
    }

    public static class Selection
    {
        public static UnityEngine.GameObject activeGameObject { get; set; }
        public static UnityEngine.Object activeObject { get; set; }
    }

    public static class Undo
    {
        public static void RegisterCreatedObjectUndo(UnityEngine.Object o, string name) { }
        public static void RecordObject(UnityEngine.Object o, string name) { }
    }

    public enum BuildTarget { Android = 13, iOS = 9, StandaloneWindows64 = 19 }
    public enum BuildTargetGroup { Android = 7, iOS = 4, Standalone = 1 }
    public enum ScriptingImplementation { Mono2x = 0, IL2CPP = 1, CoreCLR = 2 }
    public enum AndroidArchitecture { None = 0, ARMv7 = 1, ARM64 = 2, All = 3 }
    public enum AndroidSdkVersions { AndroidApiLevel24 = 24, AndroidApiLevel26 = 26, AndroidApiLevel29 = 29 }
    public enum UIOrientation { Portrait, PortraitUpsideDown, LandscapeRight, LandscapeLeft, AutoRotation }
    public enum ApiCompatibilityLevel { NET_Standard = 6, NET_Unity_4_8 = 3 }

    public static class PlayerSettings
    {
        public static string companyName { get; set; }
        public static string productName { get; set; }
        public static UnityEngine.ColorSpace colorSpace { get; set; }
        public static UIOrientation defaultInterfaceOrientation { get; set; }

        public static void SetScriptingBackend(Build.NamedBuildTarget target, ScriptingImplementation backend) { }
        public static ScriptingImplementation GetScriptingBackend(Build.NamedBuildTarget target)
        { return ScriptingImplementation.Mono2x; }
        public static void SetGraphicsAPIs(BuildTarget target, UnityEngine.Rendering.GraphicsDeviceType[] apis) { }
        public static UnityEngine.Rendering.GraphicsDeviceType[] GetGraphicsAPIs(BuildTarget target)
        { return new UnityEngine.Rendering.GraphicsDeviceType[0]; }
        public static void SetUseDefaultGraphicsAPIs(BuildTarget target, bool use) { }
        public static bool GetUseDefaultGraphicsAPIs(BuildTarget target) { return false; }

        public static class Android
        {
            public static AndroidArchitecture targetArchitectures { get; set; }
            public static AndroidSdkVersions minSdkVersion { get; set; }
            public static bool startInFullscreen { get; set; }
        }
    }
}

namespace UnityEditor.Build
{
    public struct NamedBuildTarget
    {
        public static NamedBuildTarget Android { get { return default(NamedBuildTarget); } }
        public static NamedBuildTarget iOS { get { return default(NamedBuildTarget); } }
        public static NamedBuildTarget Standalone { get { return default(NamedBuildTarget); } }
    }
}

namespace UnityEditor.SceneManagement
{
    public enum NewSceneSetup { EmptyScene, DefaultGameObjects }
    public enum NewSceneMode { Single, Additive }

    public static class EditorSceneManager
    {
        public static UnityEngine.SceneManagement.Scene NewScene(NewSceneSetup setup, NewSceneMode mode)
        { return default(UnityEngine.SceneManagement.Scene); }
        public static bool SaveScene(UnityEngine.SceneManagement.Scene scene, string path) { return false; }
        public static bool SaveCurrentModifiedScenesIfUserWantsTo() { return false; }
        public static void MarkSceneDirty(UnityEngine.SceneManagement.Scene scene) { }
        public static UnityEngine.SceneManagement.Scene OpenScene(string path)
        { return default(UnityEngine.SceneManagement.Scene); }
    }
}

namespace UnityEditor.Animations
{
    public class AnimatorState : UnityEngine.Object
    {
        public UnityEngine.Motion motion { get; set; }
        public bool speedParameterActive { get; set; }
        public string speedParameter { get; set; }
        public float speed { get; set; }
    }

    public struct ChildAnimatorState
    {
        public AnimatorState state { get; set; }
        public UnityEngine.Vector3 position { get; set; }
    }

    public class AnimatorStateMachine : UnityEngine.Object
    {
        public ChildAnimatorState[] states { get { return new ChildAnimatorState[0]; } }
        public AnimatorState defaultState { get; set; }
        public AnimatorState AddState(string name) { return null; }
    }

    public class AnimatorControllerLayer
    {
        public string name { get; set; }
        public AnimatorStateMachine stateMachine { get; set; }
        public float defaultWeight { get; set; }
    }

    public class AnimatorController : UnityEngine.RuntimeAnimatorController
    {
        public AnimatorControllerLayer[] layers { get { return new AnimatorControllerLayer[0]; } }
        public UnityEngine.AnimatorControllerParameter[] parameters
        { get { return new UnityEngine.AnimatorControllerParameter[0]; } }

        public static AnimatorController CreateAnimatorControllerAtPath(string path) { return null; }
        public void AddParameter(string name, UnityEngine.AnimatorControllerParameterType type) { }
        public void AddParameter(UnityEngine.AnimatorControllerParameter parameter) { }
        public AnimatorState CreateBlendTreeInController(string name, out BlendTree tree, int layerIndex)
        { tree = null; return null; }
    }

    public enum BlendTreeType { Simple1D, FreeformDirectional2D, FreeformCartesian2D, Direct }

    public struct ChildMotion
    {
        public UnityEngine.Motion motion { get; set; }
        public float threshold { get; set; }
        public float timeScale { get; set; }
        public UnityEngine.Vector2 position { get; set; }
        public string directBlendParameter { get; set; }
        public bool mirror { get; set; }
        public float cycleOffset { get; set; }
    }

    public class BlendTree : UnityEngine.Motion
    {
        public BlendTreeType blendType { get; set; }
        public string blendParameter { get; set; }
        public string blendParameterY { get; set; }
        public bool useAutomaticThresholds { get; set; }
        public ChildMotion[] children { get; set; }
        public void AddChild(UnityEngine.Motion motion) { }
        public void AddChild(UnityEngine.Motion motion, float threshold) { }
    }
}
