using System.Collections;
using Fredee.Locomotion;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;

namespace Fredee.Tests
{
    /// <summary>
    /// Behaviour tests for stage 1: idle, walk, run and the Naruto sprint, plus the rules
    /// that keep them from feeling bad.
    /// <para>
    /// These prove the controller does what the code claims. They cannot prove it feels good,
    /// which is why the test arena and the HUD exist alongside them.
    /// </para>
    /// </summary>
    public sealed class GroundLocomotionTests
    {
        private MovementTestRig _rig;

        [SetUp]
        public void SetUp()
        {
            _rig = MovementTestRig.Create();
        }

        [TearDown]
        public void TearDown()
        {
            if (_rig != null) _rig.Destroy();
            _rig = null;
        }

        [UnityTest]
        public IEnumerator CharacterSettlesOnGround()
        {
            _rig.SettleOnGround();
            Assert.IsTrue(_rig.State.IsGrounded, "Character never found the floor.");
            Assert.Less(Mathf.Abs(_rig.Position.y), 0.05f,
                        "Character settled at y=" + _rig.Position.y + ", expected roughly 0.");
            yield break;
        }

        [UnityTest]
        public IEnumerator Idle_DoesNotDrift()
        {
            _rig.SettleOnGround();
            Vector3 start = _rig.Position;

            _rig.Input.Idle();
            _rig.Step(2f);

            Vector2 drift = new Vector2(_rig.Position.x - start.x, _rig.Position.z - start.z);
            Assert.Less(drift.magnitude, 0.01f,
                        "Character drifted " + drift.magnitude + " m while idle.");
            Assert.AreEqual(Gait.Idle, _rig.State.Gait);
            Assert.Less(_rig.Speed, 0.01f);
            yield break;
        }

        [UnityTest]
        public IEnumerator FullStick_ReachesRunSpeed()
        {
            _rig.SettleOnGround();

            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2f);

            Assert.AreEqual(Gait.Run, _rig.State.Gait);
            Assert.AreEqual(_rig.Config.RunSpeed, _rig.Speed, _rig.Config.RunSpeed * 0.03f,
                            "Run speed was " + _rig.Speed + ", expected " + _rig.Config.RunSpeed);
            yield break;
        }

        [UnityTest]
        public IEnumerator PartialStick_Walks()
        {
            _rig.SettleOnGround();

            // Below the walk threshold: the character must walk, not run slowly.
            _rig.Input.SetMove(new Vector2(0f, 0.35f));
            _rig.Step(1.5f);

            Assert.AreEqual(Gait.Walk, _rig.State.Gait);
            Assert.Less(_rig.Speed, _rig.Config.WalkSpeed * 1.05f);
            Assert.Greater(_rig.Speed, 0.1f, "Character did not move at all on a partial stick.");
            yield break;
        }

        [UnityTest]
        public IEnumerator Sprint_RequiresEntryDelay()
        {
            _rig.SettleOnGround();

            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Input.SetSprint(true);

            // One frame in, the entry delay must not have elapsed yet.
            _rig.StepFrames(1);
            Assert.AreNotEqual(Gait.Sprint, _rig.State.Gait,
                               "Sprint engaged instantly; the entry delay is not working, which " +
                               "is what makes the sprint flicker on a stick tap.");
            yield break;
        }

        [UnityTest]
        public IEnumerator Sprint_EngagesAndReachesSprintSpeed()
        {
            _rig.SettleOnGround();

            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Input.SetSprint(true);
            _rig.Step(3f);

            Assert.AreEqual(Gait.Sprint, _rig.State.Gait, "Sprint never engaged.");
            Assert.AreEqual(_rig.Config.SprintSpeed, _rig.Speed, _rig.Config.SprintSpeed * 0.03f,
                            "Sprint speed was " + _rig.Speed + ", expected " + _rig.Config.SprintSpeed);
            yield break;
        }

        [UnityTest]
        public IEnumerator Sprint_IsFasterThanRun()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2f);
            float runSpeed = _rig.Speed;

            _rig.Input.SetSprint(true);
            _rig.Step(3f);
            float sprintSpeed = _rig.Speed;

            Assert.Greater(sprintSpeed, runSpeed * 1.4f,
                           "The sprint must read as a distinct mechanic, not a slightly " +
                           "faster run. Run " + runSpeed + ", sprint " + sprintSpeed);
            yield break;
        }

        [UnityTest]
        public IEnumerator Sprint_SurvivesABriefStickWobble()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Input.SetSprint(true);
            _rig.Step(2f);
            Assert.AreEqual(Gait.Sprint, _rig.State.Gait, "Sprint never engaged.");

            // Drop the stick below the sprint threshold for less than the exit grace period.
            _rig.Input.SetMove(new Vector2(0f, 0.6f));
            _rig.StepFrames(5);

            Assert.AreEqual(Gait.Sprint, _rig.State.Gait,
                            "A 5-frame wobble broke the sprint. The exit grace period is what " +
                            "stops the sprint animation popping in and out.");
            yield break;
        }

        [UnityTest]
        public IEnumerator Sprint_DropsWhenTheStickIsReleased()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Input.SetSprint(true);
            _rig.Step(2f);

            _rig.Input.Idle();
            _rig.Step(1f);

            Assert.AreEqual(Gait.Idle, _rig.State.Gait);
            yield break;
        }

        [UnityTest]
        public IEnumerator ReleasingTheStick_BringsTheCharacterToAStop()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2f);
            Assert.Greater(_rig.Speed, 1f);

            _rig.Input.Idle();
            _rig.Step(1.5f);

            Assert.Less(_rig.Speed, 0.01f, "Character kept sliding after the stick was released.");
            yield break;
        }

        [UnityTest]
        public IEnumerator CharacterTurnsToFaceItsMovementDirection()
        {
            _rig.SettleOnGround();

            // Stick hard right with no camera: the body must end up facing world +X, yaw 90.
            _rig.Input.SetMove(new Vector2(1f, 0f));
            _rig.Step(2f);

            float yaw = Mathf.DeltaAngle(_rig.State.FacingYaw, 90f);
            Assert.Less(Mathf.Abs(yaw), 5f,
                        "Facing yaw was " + _rig.State.FacingYaw + ", expected about 90.");
            yield break;
        }

        [UnityTest]
        public IEnumerator CharacterMovesAlongItsFacing_NotSideways()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2f);

            Vector3 velocity = _rig.State.PlanarVelocity.normalized;
            Vector3 facing = Fredee.Core.MathUtil.DirectionFromYaw(_rig.State.FacingYaw);

            Assert.Greater(Vector3.Dot(velocity, facing), 0.99f,
                           "Velocity and facing diverged, which is what sliding looks like.");
            yield break;
        }

        [UnityTest]
        public IEnumerator SharpReversal_BrakesInsteadOfSkating()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2f);
            float speedBefore = _rig.Speed;

            // Full 180.
            _rig.Input.SetMove(new Vector2(0f, -1f));
            _rig.StepFrames(6);

            Assert.Less(_rig.Speed, speedBefore,
                        "Speed did not drop through a 180 degree reversal; the character is " +
                        "ice skating rather than planting and pivoting.");
            yield break;
        }

        [UnityTest]
        public IEnumerator RunningIntoAWall_DoesNotBankUpSpeed()
        {
            _rig.SettleOnGround();
            _rig.AddWall(new Vector3(0f, 2.5f, 6f), new Vector3(20f, 5f, 1f));

            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(4f);

            Assert.Less(_rig.Speed, 1f,
                        "Stored speed was " + _rig.Speed + " while pressed against a wall. " +
                        "Without reconciliation the character shoots away the moment the " +
                        "wall clears.");
            yield break;
        }

        [UnityTest]
        public IEnumerator GentleSlope_IsWalkable()
        {
            _rig.Destroy();
            _rig = MovementTestRig.Create();
            _rig.AddSlope(new Vector3(0f, 20f * 0.5f * Mathf.Sin(25f * Mathf.Deg2Rad), 14f), 25f);
            _rig.SettleOnGround();

            _rig.Input.SetMove(new Vector2(0f, 1f));
            float startZ = _rig.Position.z;
            _rig.Step(3f);

            Assert.Greater(_rig.Position.z - startZ, 2f,
                           "Character failed to climb a 25 degree slope.");
            Assert.Greater(_rig.Position.y, 0.2f, "Character did not gain height on the slope.");
            yield break;
        }

        [UnityTest]
        public IEnumerator AnimationBlend_TracksTheGaitTiers()
        {
            _rig.SettleOnGround();

            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Step(2.5f);
            Assert.AreEqual(2f, _rig.Locomotion.AnimationBlend, 0.15f,
                            "At run speed the blend should sit at about 2.");

            _rig.Input.SetSprint(true);
            _rig.Step(3f);
            Assert.AreEqual(3f, _rig.Locomotion.AnimationBlend, 0.15f,
                            "At sprint speed the blend should sit at about 3.");

            _rig.Input.Idle();
            _rig.Step(2f);
            Assert.AreEqual(0f, _rig.Locomotion.AnimationBlend, 0.15f,
                            "At rest the blend should return to 0.");
            yield break;
        }

        [UnityTest]
        public IEnumerator ResetTo_ClearsMotionCompletely()
        {
            _rig.SettleOnGround();
            _rig.Input.SetMove(new Vector2(0f, 1f));
            _rig.Input.SetSprint(true);
            _rig.Step(3f);

            _rig.Locomotion.ResetTo(new Vector3(20f, 0.2f, -20f), 45f);

            Assert.Less(_rig.Speed, 0.01f);
            Assert.AreEqual(Gait.Idle, _rig.State.Gait);
            Assert.AreEqual(45f, _rig.State.FacingYaw, 0.01f);
            yield break;
        }
    }
}
