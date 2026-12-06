using System;
using System.Collections;
using System.Collections.Generic;

namespace UnityEngine
{
    public class RuntimeAnimatorController : Object { }

    public enum AnimatorControllerParameterType { Float = 1, Int = 3, Bool = 4, Trigger = 9 }

    public class AnimatorControllerParameter
    {
        public string name { get; set; }
        public AnimatorControllerParameterType type { get; set; }
        public float defaultFloat { get; set; }
        public int defaultInt { get; set; }
        public bool defaultBool { get; set; }
        public int nameHash { get { return 0; } }
    }

    public class Motion : Object { }

    public class AnimationClip : Motion
    {
        public float length { get { return 0f; } }
        public Vector3 averageSpeed { get { return default(Vector3); } }
        public bool isLooping { get { return false; } }
    }

    public class Animator : Behaviour
    {
        public RuntimeAnimatorController runtimeAnimatorController { get; set; }
        public AnimatorControllerParameter[] parameters { get { return new AnimatorControllerParameter[0]; } }
        public int parameterCount { get { return 0; } }
        public bool applyRootMotion { get; set; }
        public float speed { get; set; }
        public static int StringToHash(string name) { return 0; }
        public void SetFloat(int id, float value) { }
        public void SetFloat(string name, float value) { }
        public void SetFloat(int id, float value, float dampTime, float deltaTime) { }
        public void SetBool(int id, bool value) { }
        public void SetBool(string name, bool value) { }
        public void SetInteger(int id, int value) { }
        public void SetTrigger(int id) { }
        public void SetTrigger(string name) { }
        public void ResetTrigger(int id) { }
        public void CrossFade(string stateName, float duration) { }
        public void CrossFadeInFixedTime(string stateName, float duration) { }
        public void Play(string stateName) { }
    }

    public class Canvas : Behaviour
    {
        public RenderMode renderMode { get; set; }
        public int sortingOrder { get; set; }
    }

    public enum RenderMode { ScreenSpaceOverlay, ScreenSpaceCamera, WorldSpace }

    public class RectTransform : Transform
    {
        public Vector2 sizeDelta { get; set; }
        public Vector2 anchoredPosition { get; set; }
        public Vector2 anchorMin { get; set; }
        public Vector2 anchorMax { get; set; }
        public Vector2 pivot { get; set; }
    }

    public enum TextAnchor
    {
        UpperLeft, UpperCenter, UpperRight,
        MiddleLeft, MiddleCenter, MiddleRight,
        LowerLeft, LowerCenter, LowerRight
    }

    public class GUIStyleState
    {
        public Color textColor { get; set; }
    }

    public class GUIStyle
    {
        public GUIStyle() { }
        public GUIStyle(GUIStyle other) { }
        public int fontSize { get; set; }
        public bool wordWrap { get; set; }
        public TextAnchor alignment { get; set; }
        public GUIStyleState normal { get { return new GUIStyleState(); } }
    }

    public class GUISkin
    {
        public GUIStyle label { get { return new GUIStyle(); } }
        public GUIStyle box { get { return new GUIStyle(); } }
    }

    public static class GUI
    {
        public static GUISkin skin { get { return new GUISkin(); } }
        public static Color color { get; set; }
        public static void Label(Rect position, string text) { }
        public static void Label(Rect position, string text, GUIStyle style) { }
        public static bool Button(Rect position, string text) { return false; }
    }

    // ---- legacy input manager --------------------------------------------------------
    public enum KeyCode
    {
        None = 0, Space = 32, F1 = 282,
        A = 97, D = 100, E = 101, F = 102, Q = 113, S = 115, W = 119,
        LeftShift = 304, LeftControl = 306, LeftAlt = 308
    }

    public enum TouchPhase { Began, Moved, Stationary, Ended, Canceled }

    public struct Touch
    {
        public int fingerId { get { return 0; } }
        public Vector2 position { get { return default(Vector2); } }
        public Vector2 deltaPosition { get { return default(Vector2); } }
        public TouchPhase phase { get { return TouchPhase.Began; } }
    }

    public static class Input
    {
        public static int touchCount { get { return 0; } }
        public static Touch GetTouch(int index) { return default(Touch); }
        public static Vector3 mousePosition { get { return default(Vector3); } }
        public static bool GetKey(KeyCode key) { return false; }
        public static bool GetKeyDown(KeyCode key) { return false; }
        public static bool GetKeyUp(KeyCode key) { return false; }
        public static bool GetMouseButton(int button) { return false; }
        public static bool GetMouseButtonDown(int button) { return false; }
        public static bool GetMouseButtonUp(int button) { return false; }
        public static float GetAxis(string name) { return 0f; }
        public static float GetAxisRaw(string name) { return 0f; }
    }
}

namespace UnityEngine.UI
{
    public class Graphic : Behaviour
    {
        public Color color { get; set; }
        public bool raycastTarget { get; set; }
    }

    public class Image : Graphic
    {
        public Sprite sprite { get; set; }
    }

    public class Sprite : Object { }

    public class CanvasScaler : Behaviour
    {
        public ScaleMode uiScaleMode { get; set; }
        public Vector2 referenceResolution { get; set; }
        public enum ScaleMode { ConstantPixelSize, ScaleWithScreenSize, ConstantPhysicalSize }
    }
}

namespace UnityEngine.SceneManagement
{
    public struct Scene
    {
        public string name { get { return ""; } }
        public string path { get { return ""; } }
        public bool IsValid() { return false; }
    }
}

namespace UnityEngine.Rendering
{
    public class RenderPipelineAsset : UnityEngine.ScriptableObject { }

    public static class GraphicsSettings
    {
        public static RenderPipelineAsset defaultRenderPipeline { get; set; }
        public static RenderPipelineAsset currentRenderPipeline { get { return null; } }
    }

    public enum GraphicsDeviceType { OpenGLES3 = 11, Vulkan = 21, Direct3D11 = 2, Metal = 16 }
}

namespace UnityEngine.TestTools
{
    [AttributeUsage(AttributeTargets.Method)]
    public sealed class UnityTestAttribute : Attribute { }

    [AttributeUsage(AttributeTargets.Method)]
    public sealed class UnitySetUpAttribute : Attribute { }

    [AttributeUsage(AttributeTargets.Method)]
    public sealed class UnityTearDownAttribute : Attribute { }

    public static class LogAssert
    {
        public static void Expect(object type, string message) { }
        public static bool ignoreFailingMessages { get; set; }
    }
}

namespace NUnit.Framework
{
    [AttributeUsage(AttributeTargets.Method)]
    public sealed class TestAttribute : Attribute { }

    [AttributeUsage(AttributeTargets.Method)]
    public sealed class SetUpAttribute : Attribute { }

    [AttributeUsage(AttributeTargets.Method)]
    public sealed class TearDownAttribute : Attribute { }

    public static class Assert
    {
        public static void IsTrue(bool condition) { }
        public static void IsTrue(bool condition, string message) { }
        public static void IsFalse(bool condition) { }
        public static void IsFalse(bool condition, string message) { }
        public static void IsNull(object value) { }
        public static void IsNotNull(object value) { }
        public static void IsNotNull(object value, string message) { }
        public static void AreEqual(object expected, object actual) { }
        public static void AreEqual(object expected, object actual, string message) { }
        public static void AreEqual(float expected, float actual, float delta) { }
        public static void AreEqual(float expected, float actual, float delta, string message) { }
        public static void AreNotEqual(object expected, object actual) { }
        public static void AreNotEqual(object expected, object actual, string message) { }
        public static void Greater(float a, float b) { }
        public static void Greater(float a, float b, string message) { }
        public static void GreaterOrEqual(float a, float b) { }
        public static void GreaterOrEqual(float a, float b, string message) { }
        public static void Less(float a, float b) { }
        public static void Less(float a, float b, string message) { }
        public static void LessOrEqual(float a, float b) { }
        public static void LessOrEqual(float a, float b, string message) { }
        public static void Fail(string message) { }
    }
}
