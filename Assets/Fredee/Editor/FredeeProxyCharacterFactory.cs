using Fredee.CharacterInput;
using Fredee.Locomotion;
using Fredee.Motor;
using Fredee.Presentation;
using UnityEditor;
using UnityEngine;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Builds a stylized placeholder ninja out of primitives, wired to the full movement stack.
    /// <para>
    /// This is not the game's art. It exists so movement can be judged on the first day,
    /// before a single animation clip has been downloaded, and so the arms-back sprint pose
    /// is visible rather than imagined. It is intentionally neither realistic nor blocky: a
    /// slim capsule build with a headband and a trailing scarf, which reads as a ninja
    /// silhouette at gameplay distance.
    /// </para>
    /// <para>
    /// When a real rig arrives, delete the Visual child, drop the model in its place, swap
    /// <see cref="ProxyRigAnimationDriver"/> for <see cref="AnimatorAnimationDriver"/>, and
    /// nothing below the presentation layer changes.
    /// </para>
    /// </summary>
    public static class FredeeProxyCharacterFactory
    {
        public struct Materials
        {
            public Material Body;
            public Material Accent;
            public Material Skin;
        }

        public static GameObject Build(string name, FredeeProxyShape shape,
                                       CharacterProportionProfile profile,
                                       LocomotionConfig locomotionConfig,
                                       Materials materials,
                                       bool addPlayerInput)
        {
            GameObject root = new GameObject(name);
            root.layer = LayerMask.NameToLayer(Core.FredeeLayers.PlayerName);

            BuildCollider(root, profile);
            CharacterControllerMotor motor = root.AddComponent<CharacterControllerMotor>();

            Transform visual = new GameObject("Visual").transform;
            visual.SetParent(root.transform, false);

            Transform cameraPivot = new GameObject("CameraPivot").transform;
            cameraPivot.SetParent(root.transform, false);
            cameraPivot.localPosition = new Vector3(0f, profile != null ? profile.CameraPivotHeight : 1.45f, 0f);

            ProxyRigBones bones = BuildRig(visual, shape, materials);

            ProxyRigAnimationDriver driver = visual.gameObject.AddComponent<ProxyRigAnimationDriver>();
            driver.SetBones(bones);

            CharacterPresentation presentation = root.AddComponent<CharacterPresentation>();
            SerializedObject presentationSo = new SerializedObject(presentation);
            SetRef(presentationSo, "_profile", profile);
            SetRef(presentationSo, "_visualRoot", visual);
            SetRef(presentationSo, "_cameraPivot", cameraPivot);
            SetRef(presentationSo, "_animationDriverBehaviour", driver);
            presentationSo.ApplyModifiedProperties();

            MonoBehaviour inputSource = AddInput(root, addPlayerInput);

            CharacterLocomotion locomotion = root.AddComponent<CharacterLocomotion>();
            SerializedObject locomotionSo = new SerializedObject(locomotion);
            SetRef(locomotionSo, "_config", locomotionConfig);
            SetRef(locomotionSo, "_motorComponent", motor);
            SetRef(locomotionSo, "_presentation", presentation);
            SetRef(locomotionSo, "_inputSourceBehaviour", inputSource);
            locomotionSo.ApplyModifiedProperties();

            return root;
        }

        private static void BuildCollider(GameObject root, CharacterProportionProfile profile)
        {
            float height = profile != null ? profile.CapsuleHeight : 1.8f;
            float radius = profile != null ? profile.CapsuleRadius : 0.3f;
            float step = profile != null ? profile.StepOffset : 0.35f;

            CharacterController controller = root.AddComponent<CharacterController>();
            controller.height = height;
            controller.radius = radius;
            controller.center = new Vector3(0f, height * 0.5f, 0f);
            controller.slopeLimit = 50f;
            controller.stepOffset = Mathf.Min(step, height * 0.45f);
            // A small skin width prevents jitter against walls; 0 causes the controller to
            // tunnel and stick.
            controller.skinWidth = Mathf.Min(0.02f, radius * 0.1f);
            controller.minMoveDistance = 0f;
        }

        /// <summary>
        /// Returns the component locomotion should read input from. For the player that is
        /// the router, which merges the keyboard and the on-screen stick so the Android
        /// layout can be exercised in the editor and a gamepad still works on device.
        /// </summary>
        private static MonoBehaviour AddInput(GameObject root, bool addPlayerInput)
        {
            if (!addPlayerInput)
            {
                // The sprint-clash dummy is driven from code, not from a device.
                return root.AddComponent<ScriptedInputSource>();
            }

            GameObject inputHost = new GameObject("Input");
            inputHost.transform.SetParent(root.transform, false);

            KeyboardMouseInputSource keyboard = inputHost.AddComponent<KeyboardMouseInputSource>();
            OnScreenTouchInputSource touch = inputHost.AddComponent<OnScreenTouchInputSource>();

            CharacterInputRouter router = inputHost.AddComponent<CharacterInputRouter>();
            router.SetSources(new CharacterInputSource[] { keyboard, touch });

            return router;
        }

        private static ProxyRigBones BuildRig(Transform visual, FredeeProxyShape shape,
                                              Materials materials)
        {
            ProxyRigBones bones = new ProxyRigBones();

            float limb = shape.LimbScale;
            float girth = shape.GirthScale;
            float head = shape.HeadScale;

            // Hip height is what the rest hangs from. Legs below, torso above.
            float upperLegLength = 0.46f * limb;
            float lowerLegLength = 0.42f * limb;
            float hipHeight = upperLegLength + lowerLegLength + 0.04f;

            bones.Hips = Joint("Hips", visual, new Vector3(0f, hipHeight, 0f));

            // ---- torso ----------------------------------------------------------------
            bones.Spine = Joint("Spine", bones.Hips, Vector3.zero);
            float torsoLength = 0.62f * Mathf.Lerp(1f, 0.8f, head - 1f);
            Mesh("Torso", bones.Spine, ProxyPrimitive.Capsule,
                 new Vector3(0f, torsoLength * 0.42f, 0f),
                 new Vector3(0.34f * girth, torsoLength * 0.5f, 0.26f * girth),
                 materials.Body);

            // ---- head -----------------------------------------------------------------
            float headJointY = torsoLength * 0.97f;
            bones.Head = Joint("Head", bones.Spine, new Vector3(0f, headJointY, 0f));
            float headSize = 0.25f * head;
            Mesh("Skull", bones.Head, ProxyPrimitive.Sphere,
                 new Vector3(0f, headSize * 0.52f, 0f),
                 new Vector3(headSize * 0.92f, headSize, headSize * 0.92f),
                 materials.Skin);
            Mesh("Headband", bones.Head, ProxyPrimitive.Cube,
                 new Vector3(0f, headSize * 0.74f, 0f),
                 new Vector3(headSize * 0.98f, headSize * 0.2f, headSize * 0.98f),
                 materials.Accent);

            // ---- scarf ----------------------------------------------------------------
            bones.Scarf = Joint("Scarf", bones.Head, new Vector3(0f, headSize * 0.1f, -0.05f * girth));
            float scarfLength = 0.55f * limb;
            Mesh("ScarfTail", bones.Scarf, ProxyPrimitive.Cube,
                 new Vector3(0f, -scarfLength * 0.5f, 0f),
                 new Vector3(0.11f * girth, scarfLength, 0.035f),
                 materials.Accent);

            // ---- arms -----------------------------------------------------------------
            float shoulderY = torsoLength * 0.78f;
            float shoulderX = 0.2f * girth;
            float upperArmLength = 0.28f * limb;
            float lowerArmLength = 0.26f * limb;

            bones.UpperArmLeft = Joint("UpperArm.L", bones.Spine, new Vector3(-shoulderX, shoulderY, 0f));
            bones.LowerArmLeft = BuildArm(bones.UpperArmLeft, upperArmLength, lowerArmLength,
                                          girth, "L", materials);

            bones.UpperArmRight = Joint("UpperArm.R", bones.Spine, new Vector3(shoulderX, shoulderY, 0f));
            bones.LowerArmRight = BuildArm(bones.UpperArmRight, upperArmLength, lowerArmLength,
                                           girth, "R", materials);

            // ---- legs -----------------------------------------------------------------
            float hipX = 0.095f * girth;

            bones.UpperLegLeft = Joint("UpperLeg.L", bones.Hips, new Vector3(-hipX, 0f, 0f));
            bones.LowerLegLeft = BuildLeg(bones.UpperLegLeft, upperLegLength, lowerLegLength,
                                          girth, "L", materials);

            bones.UpperLegRight = Joint("UpperLeg.R", bones.Hips, new Vector3(hipX, 0f, 0f));
            bones.LowerLegRight = BuildLeg(bones.UpperLegRight, upperLegLength, lowerLegLength,
                                           girth, "R", materials);

            return bones;
        }

        private static Transform BuildArm(Transform upper, float upperLength, float lowerLength,
                                          float girth, string side, Materials materials)
        {
            Mesh("UpperArmMesh." + side, upper, ProxyPrimitive.Capsule,
                 new Vector3(0f, -upperLength * 0.5f, 0f),
                 new Vector3(0.1f * girth, upperLength * 0.5f, 0.1f * girth),
                 materials.Body);

            Transform lower = Joint("LowerArm." + side, upper, new Vector3(0f, -upperLength, 0f));
            Mesh("LowerArmMesh." + side, lower, ProxyPrimitive.Capsule,
                 new Vector3(0f, -lowerLength * 0.5f, 0f),
                 new Vector3(0.088f * girth, lowerLength * 0.5f, 0.088f * girth),
                 materials.Skin);
            Mesh("Glove." + side, lower, ProxyPrimitive.Cube,
                 new Vector3(0f, -lowerLength * 0.92f, 0f),
                 new Vector3(0.1f * girth, 0.09f, 0.08f * girth),
                 materials.Accent);
            return lower;
        }

        private static Transform BuildLeg(Transform upper, float upperLength, float lowerLength,
                                          float girth, string side, Materials materials)
        {
            Mesh("UpperLegMesh." + side, upper, ProxyPrimitive.Capsule,
                 new Vector3(0f, -upperLength * 0.5f, 0f),
                 new Vector3(0.14f * girth, upperLength * 0.5f, 0.14f * girth),
                 materials.Body);

            Transform lower = Joint("LowerLeg." + side, upper, new Vector3(0f, -upperLength, 0f));
            Mesh("LowerLegMesh." + side, lower, ProxyPrimitive.Capsule,
                 new Vector3(0f, -lowerLength * 0.5f, 0f),
                 new Vector3(0.12f * girth, lowerLength * 0.5f, 0.12f * girth),
                 materials.Body);
            Mesh("Foot." + side, lower, ProxyPrimitive.Cube,
                 new Vector3(0f, -lowerLength - 0.015f, 0.035f),
                 new Vector3(0.12f * girth, 0.06f, 0.22f),
                 materials.Accent);
            return lower;
        }

        private static Transform Joint(string name, Transform parent, Vector3 localPosition)
        {
            GameObject joint = new GameObject(name);
            joint.transform.SetParent(parent, false);
            joint.transform.localPosition = localPosition;
            return joint.transform;
        }

        private enum ProxyPrimitive
        {
            Cube,
            Sphere,
            Capsule
        }

        private static void Mesh(string name, Transform parent, ProxyPrimitive type,
                                 Vector3 localPosition, Vector3 localScale, Material material)
        {
            GameObject primitive = GameObject.CreatePrimitive(ToUnityPrimitive(type));
            primitive.name = name;

            // Visual parts must not collide; the CharacterController is the only collider
            // on a character.
            Collider collider = primitive.GetComponent<Collider>();
            if (collider != null) Object.DestroyImmediate(collider);

            primitive.transform.SetParent(parent, false);
            primitive.transform.localPosition = localPosition;
            primitive.transform.localScale = localScale;

            if (material != null)
            {
                MeshRenderer renderer = primitive.GetComponent<MeshRenderer>();
                if (renderer != null) renderer.sharedMaterial = material;
            }
        }

        private static PrimitiveType ToUnityPrimitive(ProxyPrimitive type)
        {
            switch (type)
            {
                case ProxyPrimitive.Sphere: return PrimitiveType.Sphere;
                case ProxyPrimitive.Capsule: return PrimitiveType.Capsule;
                default: return PrimitiveType.Cube;
            }
        }

        private static void SetRef(SerializedObject so, string propertyName, Object value)
        {
            SerializedProperty property = so.FindProperty(propertyName);
            if (property != null) property.objectReferenceValue = value;
        }
    }
}
