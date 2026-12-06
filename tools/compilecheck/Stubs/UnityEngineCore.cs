// Hand-written stubs of the Unity API, for compile checking outside the editor.
// Not a Unity implementation: bodies are empty and values are meaningless.
// See ../README.md for what a pass does and does not prove.
using System;
using System.Collections;
using System.Collections.Generic;

namespace UnityEngine
{
    public struct Vector2
    {
        public float x, y;
        public Vector2(float x, float y) { this.x = x; this.y = y; }
        public float magnitude { get { return 0f; } }
        public float sqrMagnitude { get { return 0f; } }
        public Vector2 normalized { get { return this; } }
        public void Normalize() { }
        public static Vector2 zero { get { return default(Vector2); } }
        public static Vector2 one { get { return default(Vector2); } }
        public static Vector2 operator +(Vector2 a, Vector2 b) { return a; }
        public static Vector2 operator -(Vector2 a, Vector2 b) { return a; }
        public static Vector2 operator *(Vector2 a, float b) { return a; }
        public static Vector2 operator *(float b, Vector2 a) { return a; }
        public static Vector2 operator /(Vector2 a, float b) { return a; }
        public static Vector2 operator -(Vector2 a) { return a; }
        public static Vector2 ClampMagnitude(Vector2 v, float max) { return v; }
        public static implicit operator Vector3(Vector2 v) { return default(Vector3); }
        public static float Dot(Vector2 a, Vector2 b) { return 0f; }
        public override string ToString() { return ""; }
        public string ToString(string format) { return ""; }
    }

    public struct Vector3
    {
        public float x, y, z;
        public Vector3(float x, float y, float z) { this.x = x; this.y = y; this.z = z; }
        public float magnitude { get { return 0f; } }
        public float sqrMagnitude { get { return 0f; } }
        public Vector3 normalized { get { return this; } }
        public void Normalize() { }
        public static Vector3 zero { get { return default(Vector3); } }
        public static Vector3 one { get { return default(Vector3); } }
        public static Vector3 up { get { return default(Vector3); } }
        public static Vector3 down { get { return default(Vector3); } }
        public static Vector3 back { get { return default(Vector3); } }
        public static Vector3 forward { get { return default(Vector3); } }
        public static Vector3 right { get { return default(Vector3); } }
        public static Vector3 operator +(Vector3 a, Vector3 b) { return a; }
        public static Vector3 operator -(Vector3 a, Vector3 b) { return a; }
        public static Vector3 operator *(Vector3 a, float b) { return a; }
        public static Vector3 operator *(float b, Vector3 a) { return a; }
        public static Vector3 operator /(Vector3 a, float b) { return a; }
        public static Vector3 operator -(Vector3 a) { return a; }
        public static bool operator ==(Vector3 a, Vector3 b) { return false; }
        public static bool operator !=(Vector3 a, Vector3 b) { return false; }
        public override bool Equals(object other) { return false; }
        public override int GetHashCode() { return 0; }
        public static float Dot(Vector3 a, Vector3 b) { return 0f; }
        public static float Angle(Vector3 a, Vector3 b) { return 0f; }
        public static Vector3 Cross(Vector3 a, Vector3 b) { return a; }
        public static Vector3 Lerp(Vector3 a, Vector3 b, float t) { return a; }
        public static Vector3 MoveTowards(Vector3 a, Vector3 b, float d) { return a; }
        public static Vector3 ProjectOnPlane(Vector3 v, Vector3 n) { return v; }
        public static implicit operator Vector2(Vector3 v) { return default(Vector2); }
        public override string ToString() { return ""; }
        public string ToString(string format) { return ""; }
    }

    public struct Quaternion
    {
        public static Quaternion identity { get { return default(Quaternion); } }
        public static Quaternion Euler(float x, float y, float z) { return default(Quaternion); }
        public static Quaternion Euler(Vector3 euler) { return default(Quaternion); }
        public Vector3 eulerAngles { get { return default(Vector3); } }
        public static Vector3 operator *(Quaternion q, Vector3 v) { return v; }
        public static Quaternion operator *(Quaternion a, Quaternion b) { return a; }
    }

    public struct Color
    {
        public float r, g, b, a;
        public Color(float r, float g, float b) { this.r = r; this.g = g; this.b = b; this.a = 1f; }
        public Color(float r, float g, float b, float a) { this.r = r; this.g = g; this.b = b; this.a = a; }
        public static Color white { get { return default(Color); } }
        public static Color black { get { return default(Color); } }
        public static Color clear { get { return default(Color); } }
    }

    public struct Rect
    {
        public float x, y, width, height;
        public Rect(float x, float y, float width, float height)
        { this.x = x; this.y = y; this.width = width; this.height = height; }
    }

    public static class Mathf
    {
        public const float PI = 3.14159274f;
        public const float Deg2Rad = 0.0174532924f;
        public const float Rad2Deg = 57.29578f;
        public const float Epsilon = 1.401298E-45f;
        public const float Infinity = float.PositiveInfinity;
        public static float Abs(float v) { return 0f; }
        public static float Sign(float v) { return 0f; }
        public static float Min(float a, float b) { return 0f; }
        public static int Min(int a, int b) { return 0; }
        public static float Max(float a, float b) { return 0f; }
        public static int Max(int a, int b) { return 0; }
        public static float Clamp(float v, float min, float max) { return 0f; }
        public static int Clamp(int v, int min, int max) { return 0; }
        public static float Clamp01(float v) { return 0f; }
        public static float Lerp(float a, float b, float t) { return 0f; }
        public static float MoveTowards(float a, float b, float d) { return 0f; }
        public static float MoveTowardsAngle(float a, float b, float d) { return 0f; }
        public static float DeltaAngle(float a, float b) { return 0f; }
        public static float Sqrt(float v) { return 0f; }
        public static float Pow(float a, float b) { return 0f; }
        public static float Sin(float v) { return 0f; }
        public static float Cos(float v) { return 0f; }
        public static float Atan2(float y, float x) { return 0f; }
        public static int RoundToInt(float v) { return 0; }
        public static float Round(float v) { return 0f; }
        public static int FloorToInt(float v) { return 0; }
        public static bool Approximately(float a, float b) { return false; }
    }

    public enum HideFlags { None = 0, DontSave = 52 }

    public class Object
    {
        public string name { get; set; }
        public HideFlags hideFlags { get; set; }
        public static void Destroy(Object o) { }
        public static void DestroyImmediate(Object o) { }
        public static T[] FindObjectsByType<T>(FindObjectsSortMode mode) where T : Object { return new T[0]; }
        public static T[] FindObjectsOfType<T>() where T : Object { return new T[0]; }
        public static T FindFirstObjectByType<T>() where T : Object { return null; }
        public static implicit operator bool(Object o) { return false; }
        public static bool operator ==(Object a, Object b) { return false; }
        public static bool operator !=(Object a, Object b) { return false; }
        public override bool Equals(object other) { return false; }
        public override int GetHashCode() { return 0; }
    }

    public enum FindObjectsSortMode { None, InstanceID }

    public class Component : Object
    {
        public Transform transform { get { return null; } }
        public GameObject gameObject { get { return null; } }
        public string tag { get; set; }
        public T GetComponent<T>() { return default(T); }
        public T GetComponentInChildren<T>() { return default(T); }
        public T GetComponentInChildren<T>(bool includeInactive) { return default(T); }
        public T[] GetComponentsInChildren<T>() { return new T[0]; }
        public T[] GetComponentsInChildren<T>(bool includeInactive) { return new T[0]; }
    }

    public class Behaviour : Component
    {
        public bool enabled { get; set; }
        public bool isActiveAndEnabled { get { return false; } }
    }

    public class MonoBehaviour : Behaviour
    {
        protected void print(object o) { }
        public Coroutine StartCoroutine(IEnumerator routine) { return null; }
        public void StopAllCoroutines() { }
    }

    public class Coroutine : Object { }

    public class Transform : Component
    {
        public Vector3 position { get; set; }
        public Vector3 localPosition { get; set; }
        public Quaternion rotation { get; set; }
        public Quaternion localRotation { get; set; }
        public Vector3 localScale { get; set; }
        public Vector3 eulerAngles { get; set; }
        public Vector3 forward { get { return default(Vector3); } }
        public Vector3 right { get { return default(Vector3); } }
        public Vector3 up { get { return default(Vector3); } }
        public Transform parent { get; set; }
        public int childCount { get { return 0; } }
        public void SetParent(Transform parent) { }
        public void SetParent(Transform parent, bool worldPositionStays) { }
        public Transform GetChild(int index) { return null; }
        public Vector3 TransformPoint(Vector3 point) { return point; }
        public Vector3 InverseTransformPoint(Vector3 point) { return point; }
        public void LookAt(Vector3 target) { }
    }

    public class GameObject : Object
    {
        public GameObject() { }
        public GameObject(string name) { }
        public Transform transform { get { return null; } }
        public int layer { get; set; }
        public string tag { get; set; }
        public bool activeSelf { get { return false; } }
        public void SetActive(bool active) { }
        public T AddComponent<T>() where T : Component { return null; }
        public T GetComponent<T>() { return default(T); }
        public T GetComponentInChildren<T>(bool includeInactive) { return default(T); }
        public static GameObject CreatePrimitive(PrimitiveType type) { return null; }
        public static GameObject Find(string name) { return null; }
    }

    public enum PrimitiveType { Sphere, Capsule, Cylinder, Cube, Plane, Quad }

    public static class Debug
    {
        public static void Log(object message) { }
        public static void Log(object message, Object context) { }
        public static void LogWarning(object message) { }
        public static void LogWarning(object message, Object context) { }
        public static void LogError(object message) { }
        public static void LogError(object message, Object context) { }
        public static void DrawLine(Vector3 a, Vector3 b, Color c) { }
    }

    public static class Time
    {
        public static float deltaTime { get { return 0f; } }
        public static float unscaledDeltaTime { get { return 0f; } }
        public static float fixedDeltaTime { get; set; }
        public static float maximumDeltaTime { get; set; }
        public static float time { get { return 0f; } }
        public static float unscaledTime { get { return 0f; } }
        public static float timeScale { get; set; }
        public static float captureDeltaTime { get; set; }
    }

    public static class Screen
    {
        public static int width { get { return 1920; } }
        public static int height { get { return 1080; } }
        public static SleepTimeout sleepTimeout { get; set; }
        public static void SetResolution(int width, int height, bool fullscreen) { }
    }

    public struct SleepTimeout
    {
        public static SleepTimeout NeverSleep { get { return default(SleepTimeout); } }
        public static SleepTimeout SystemSetting { get { return default(SleepTimeout); } }
    }

    public static class Application
    {
        public static bool isPlaying { get { return false; } }
        public static bool isEditor { get { return false; } }
        public static int targetFrameRate { get; set; }
    }

    public static class QualitySettings
    {
        public static int vSyncCount { get; set; }
    }

    public enum ColorSpace { Uninitialized = -1, Gamma = 0, Linear = 1 }
}
