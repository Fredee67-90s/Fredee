using Fredee.CharacterInput;
using Fredee.Locomotion;
using Fredee.Motor;
using UnityEngine;

namespace Fredee.Tests
{
    /// <summary>
    /// Builds a bare character and a floor, with no art, no camera and no scene, so movement
    /// behaviour can be measured on its own.
    /// <para>
    /// The character is stepped by calling <see cref="Step"/> with an exact delta time rather
    /// than by waiting for frames. That makes every assertion independent of the machine the
    /// tests run on, which matters because the thing being measured is acceleration over time.
    /// </para>
    /// </summary>
    public sealed class MovementTestRig
    {
        public GameObject Floor { get; private set; }
        public GameObject CharacterObject { get; private set; }
        public CharacterLocomotion Locomotion { get; private set; }
        public ScriptedInputSource Input { get; private set; }
        public CharacterControllerMotor Motor { get; private set; }
        public LocomotionConfig Config { get; private set; }

        public CharacterMovementState State
        {
            get { return Locomotion.State; }
        }

        public Vector3 Position
        {
            get { return CharacterObject.transform.position; }
        }

        public float Speed
        {
            get { return Locomotion.State.PlanarSpeed; }
        }

        public static MovementTestRig Create()
        {
            MovementTestRig rig = new MovementTestRig();

            rig.Floor = GameObject.CreatePrimitive(PrimitiveType.Cube);
            rig.Floor.name = "TestFloor";
            rig.Floor.transform.position = new Vector3(0f, -0.5f, 0f);
            rig.Floor.transform.localScale = new Vector3(400f, 1f, 400f);

            rig.Config = ScriptableObject.CreateInstance<LocomotionConfig>();

            // Built inactive so Awake does not run before the dependencies are injected.
            GameObject character = new GameObject("TestCharacter");
            character.SetActive(false);

            CharacterController controller = character.AddComponent<CharacterController>();
            controller.height = 1.8f;
            controller.radius = 0.3f;
            controller.center = new Vector3(0f, 0.9f, 0f);
            controller.slopeLimit = 50f;
            controller.stepOffset = 0.35f;
            controller.skinWidth = 0.02f;
            controller.minMoveDistance = 0f;

            rig.Motor = character.AddComponent<CharacterControllerMotor>();
            rig.Input = character.AddComponent<ScriptedInputSource>();
            rig.Locomotion = character.AddComponent<CharacterLocomotion>();
            rig.Locomotion.Configure(rig.Config, rig.Input, rig.Motor);

            character.transform.position = new Vector3(0f, 0.1f, 0f);
            character.SetActive(true);

            // Take the character off the shared update driver so the tests are the only thing
            // stepping it. Tick() still works; it is a plain method.
            rig.Locomotion.enabled = false;

            rig.CharacterObject = character;
            return rig;
        }

        /// <summary>Steps the character for <paramref name="seconds"/> at a fixed 60 Hz.</summary>
        public void Step(float seconds)
        {
            const float dt = 1f / 60f;
            int steps = Mathf.Max(1, Mathf.RoundToInt(seconds / dt));
            for (int i = 0; i < steps; i++) Locomotion.Tick(dt);
        }

        public void StepFrames(int frames)
        {
            const float dt = 1f / 60f;
            for (int i = 0; i < frames; i++) Locomotion.Tick(dt);
        }

        /// <summary>Settles the character onto the floor before a measurement starts.</summary>
        public void SettleOnGround()
        {
            Input.Idle();
            Step(0.5f);
        }

        public GameObject AddWall(Vector3 position, Vector3 scale)
        {
            GameObject wall = GameObject.CreatePrimitive(PrimitiveType.Cube);
            wall.name = "TestWall";
            wall.transform.position = position;
            wall.transform.localScale = scale;
            return wall;
        }

        public GameObject AddSlope(Vector3 position, float angleDegrees, float length = 20f)
        {
            GameObject slope = GameObject.CreatePrimitive(PrimitiveType.Cube);
            slope.name = "TestSlope_" + angleDegrees;
            slope.transform.localScale = new Vector3(20f, 0.5f, length);
            slope.transform.rotation = Quaternion.Euler(-angleDegrees, 0f, 0f);
            slope.transform.position = position;
            return slope;
        }

        public void Destroy()
        {
            if (CharacterObject != null) Object.DestroyImmediate(CharacterObject);
            if (Floor != null) Object.DestroyImmediate(Floor);
            if (Config != null) Object.DestroyImmediate(Config);
        }
    }
}
