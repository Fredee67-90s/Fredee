using System;

namespace UnityEngine
{
    public struct LayerMask
    {
        public int value { get; set; }
        public static int NameToLayer(string name) { return 0; }
        public static string LayerToName(int layer) { return ""; }
        public static int GetMask(params string[] names) { return 0; }
        public static implicit operator int(LayerMask mask) { return 0; }
        public static implicit operator LayerMask(int value) { return default(LayerMask); }
    }

    public enum QueryTriggerInteraction { UseGlobal, Ignore, Collide }

    public struct RaycastHit
    {
        public Vector3 point { get { return default(Vector3); } }
        public Vector3 normal { get { return default(Vector3); } }
        public float distance { get { return 0f; } }
        public Collider collider { get { return null; } }
        public Transform transform { get { return null; } }
    }

    public static class Physics
    {
        public static Vector3 gravity { get; set; }
        public static bool queriesHitTriggers { get; set; }
        public static bool autoSyncTransforms { get; set; }

        public static void IgnoreLayerCollision(int layer1, int layer2) { }
        public static void IgnoreLayerCollision(int layer1, int layer2, bool ignore) { }
        public static bool GetIgnoreLayerCollision(int layer1, int layer2) { return false; }
        public static void SyncTransforms() { }

        public static bool Raycast(Vector3 origin, Vector3 direction, out RaycastHit hit,
                                   float maxDistance, int layerMask,
                                   QueryTriggerInteraction queryTriggerInteraction)
        { hit = default(RaycastHit); return false; }

        public static bool SphereCast(Vector3 origin, float radius, Vector3 direction,
                                      out RaycastHit hit, float maxDistance, int layerMask,
                                      QueryTriggerInteraction queryTriggerInteraction)
        { hit = default(RaycastHit); return false; }

        public static bool SphereCast(Vector3 origin, float radius, Vector3 direction,
                                      out RaycastHit hit, float maxDistance, int layerMask)
        { hit = default(RaycastHit); return false; }

        public static bool CapsuleCast(Vector3 point1, Vector3 point2, float radius,
                                       Vector3 direction, out RaycastHit hit, float maxDistance,
                                       int layerMask, QueryTriggerInteraction queryTriggerInteraction)
        { hit = default(RaycastHit); return false; }

        public static int OverlapCapsuleNonAlloc(Vector3 point0, Vector3 point1, float radius,
                                                  Collider[] results, int layerMask,
                                                  QueryTriggerInteraction queryTriggerInteraction)
        { return 0; }
    }

    public class Collider : Component
    {
        public bool enabled { get; set; }
        public bool isTrigger { get; set; }
        public Bounds bounds { get { return default(Bounds); } }
    }

    public struct Bounds
    {
        public Vector3 center { get; set; }
        public Vector3 size { get; set; }
        public Vector3 extents { get { return default(Vector3); } }
    }

    public class BoxCollider : Collider { }
    public class CapsuleCollider : Collider { }

    public enum CollisionFlags { None = 0, Sides = 1, Above = 2, Below = 4 }

    public class CharacterController : Collider
    {
        public float height { get; set; }
        public float radius { get; set; }
        public Vector3 center { get; set; }
        public float slopeLimit { get; set; }
        public float stepOffset { get; set; }
        public float skinWidth { get; set; }
        public float minMoveDistance { get; set; }
        public bool enableOverlapRecovery { get; set; }
        public bool detectCollisions { get; set; }
        public bool isGrounded { get { return false; } }
        public Vector3 velocity { get { return default(Vector3); } }
        public CollisionFlags Move(Vector3 motion) { return CollisionFlags.None; }
    }

    public class Renderer : Component
    {
        public bool enabled { get; set; }
        public Material material { get; set; }
        public Material sharedMaterial { get; set; }
    }

    public class MeshRenderer : Renderer { }
    public class SkinnedMeshRenderer : Renderer { }

    public class Mesh : Object { }

    public class Material : Object
    {
        public Material(Shader shader) { }
        public Color color { get; set; }
        public bool HasProperty(string name) { return false; }
        public void SetColor(string name, Color value) { }
        public void SetFloat(string name, float value) { }
    }

    public class Shader : Object
    {
        public static Shader Find(string name) { return null; }
    }

    public class Light : Behaviour
    {
        public LightType type { get; set; }
        public float intensity { get; set; }
        public LightShadows shadows { get; set; }
        public Color color { get; set; }
    }

    public enum LightType { Spot, Directional, Point, Rectangle, Disc }
    public enum LightShadows { None, Hard, Soft }

    public class Camera : Behaviour
    {
        public float fieldOfView { get; set; }
        public float nearClipPlane { get; set; }
        public float farClipPlane { get; set; }
        public static Camera main { get { return null; } }
    }
}
