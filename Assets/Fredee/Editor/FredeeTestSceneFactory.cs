using System.Collections.Generic;
using Fredee.Bootstrap;
using Fredee.CameraRig;
using Fredee.Debugging;
using Fredee.Locomotion;
using Fredee.Presentation;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace Fredee.EditorTools
{
    /// <summary>
    /// Builds the movement test arena from scratch.
    /// <para>
    /// Generated rather than committed as a .unity file for the same reason as the Animator:
    /// a scene file is version-specific YAML full of GUID references, and a broken one is a
    /// bad first impression. Generating it also means the arena can grow a new test fixture
    /// for each stage with a one-line change here.
    /// </para>
    /// <para>
    /// Every obstacle exists to answer a specific question about the controller, and each is
    /// labelled in the scene so a bug report can name the exact fixture.
    /// </para>
    /// </summary>
    public static class FredeeTestSceneFactory
    {
        private const float ArenaSize = 160f;

        public static void Build(List<string> report)
        {
            FredeeAssetUtility.EnsureFolder(FredeePaths.Scenes);
            FredeeAssetUtility.EnsureFolder(FredeePaths.PlaceholderArt);

            Materials materials = CreateMaterials();

            LocomotionConfig locomotionConfig = FredeeConfigAssetFactory.EnsureLocomotionConfig(report);
            ThirdPersonCameraConfig cameraConfig = FredeeConfigAssetFactory.EnsureCameraConfig(report);
            CharacterProportionProfile normalProfile = FredeeConfigAssetFactory.EnsureNormalProportions(report);
            FredeeConfigAssetFactory.EnsureChibiProportions(report);

            Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            BuildLighting();
            Transform environment = new GameObject("Environment").transform;

            BuildGround(environment, materials);
            BuildSprintLane(environment, materials, report);
            BuildSlopes(environment, materials);
            BuildStairs(environment, materials);
            BuildWallsAndPillars(environment, materials);
            BuildCameraCorridor(environment, materials);
            BuildJumpPlatforms(environment, materials);
            BuildClashLane(environment, materials);

            GameObject player = FredeeProxyCharacterFactory.Build(
                "Player", FredeeProxyShape.NormalAnime, normalProfile, locomotionConfig,
                ToProxyMaterials(materials, false), true);
            player.transform.position = new Vector3(0f, 0.2f, -8f);

            GameObject dummy = FredeeProxyCharacterFactory.Build(
                "ClashDummy", FredeeProxyShape.NormalAnime, normalProfile, locomotionConfig,
                ToProxyMaterials(materials, true), false);
            dummy.transform.position = new Vector3(40f, 0.2f, 60f);
            dummy.transform.rotation = Quaternion.Euler(0f, 180f, 0f);
            dummy.tag = "TestDummy";
            dummy.SetActive(false);

            CharacterLocomotion playerLocomotion = player.GetComponent<CharacterLocomotion>();
            BuildCamera(playerLocomotion, cameraConfig);
            BuildSystems(playerLocomotion);
            BuildTouchUi(player);

            EditorSceneManager.MarkSceneDirty(scene);
            bool saved = EditorSceneManager.SaveScene(scene, FredeePaths.TestScene);

            if (saved)
            {
                AddSceneToBuildSettings(FredeePaths.TestScene, report);
                report.Add("Built and saved " + FredeePaths.TestScene);
            }
            else
            {
                report.Add("FAILED to save " + FredeePaths.TestScene);
            }
        }

        // ------------------------------------------------------------------ materials ----

        private struct Materials
        {
            public Material Ground;
            public Material Grid;
            public Material Wall;
            public Material Slope;
            public Material Marker;
            public Material NinjaBody;
            public Material NinjaAccent;
            public Material Skin;
            public Material DummyBody;
        }

        private static Materials CreateMaterials()
        {
            Materials materials = default(Materials);
            materials.Ground = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.GroundMaterial, new Color(0.33f, 0.36f, 0.40f));
            materials.Grid = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.GridMaterial, new Color(0.26f, 0.29f, 0.33f));
            materials.Wall = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.WallMaterial, new Color(0.46f, 0.44f, 0.42f));
            materials.Slope = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.SlopeMaterial, new Color(0.30f, 0.42f, 0.38f));
            materials.Marker = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.MarkerMaterial, new Color(0.95f, 0.76f, 0.25f));
            materials.NinjaBody = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.NinjaBodyMaterial, new Color(0.16f, 0.21f, 0.33f));
            materials.NinjaAccent = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.NinjaAccentMaterial, new Color(0.89f, 0.42f, 0.18f));
            materials.Skin = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.PlaceholderArt + "/M_NinjaSkin.mat", new Color(0.95f, 0.78f, 0.62f));
            materials.DummyBody = FredeeAssetUtility.LoadOrCreateMaterial(
                FredeePaths.DummyBodyMaterial, new Color(0.38f, 0.16f, 0.22f));
            AssetDatabase.SaveAssets();
            return materials;
        }

        private static FredeeProxyCharacterFactory.Materials ToProxyMaterials(Materials materials, bool dummy)
        {
            FredeeProxyCharacterFactory.Materials result = default(FredeeProxyCharacterFactory.Materials);
            result.Body = dummy ? materials.DummyBody : materials.NinjaBody;
            result.Accent = materials.NinjaAccent;
            result.Skin = materials.Skin;
            return result;
        }

        // ------------------------------------------------------------------ fixtures ----

        private static void BuildLighting()
        {
            GameObject lightHost = new GameObject("Directional Light");
            Light light = lightHost.AddComponent<Light>();
            light.type = LightType.Directional;
            light.intensity = 1.15f;
            light.shadows = LightShadows.Soft;
            light.color = new Color(1f, 0.97f, 0.9f);
            lightHost.transform.rotation = Quaternion.Euler(48f, 36f, 0f);
        }

        private static void BuildGround(Transform parent, Materials materials)
        {
            // The tiles must not be children of the ground block: that block is scaled to
            // 160 units, and a child would inherit that scale.
            Transform group = new GameObject("Ground").transform;
            group.SetParent(parent, false);

            Block("GroundSlab", group, materials.Ground,
                  new Vector3(0f, -0.5f, 0f),
                  new Vector3(ArenaSize, 1f, ArenaSize));

            // A checker of darker tiles. Without visible ground detail it is impossible to
            // judge whether the feet are sliding, which is the whole point of stage 1.
            const int tiles = 16;
            float tileSize = ArenaSize / tiles;
            for (int x = 0; x < tiles; x++)
            {
                for (int z = 0; z < tiles; z++)
                {
                    if (((x + z) & 1) == 0) continue;
                    float px = -ArenaSize * 0.5f + tileSize * (x + 0.5f);
                    float pz = -ArenaSize * 0.5f + tileSize * (z + 0.5f);
                    Decal("Tile_" + x + "_" + z, group, materials.Grid,
                          new Vector3(px, 0.01f, pz),
                          new Vector3(tileSize * 0.96f, 0.02f, tileSize * 0.96f));
                }
            }
        }

        private static void BuildSprintLane(Transform parent, Materials materials, List<string> report)
        {
            // 100 m straight with a marker every 10 m. Run it with the HUD open and the
            // distance markers turn "the sprint feels slow" into a measured number.
            Transform lane = new GameObject("SprintLane_100m").transform;
            lane.SetParent(parent, false);
            lane.position = new Vector3(-50f, 0f, 20f);

            Decal("LaneSurface", lane, materials.Grid, new Vector3(50f, 0.015f, 0f),
                  new Vector3(100f, 0.03f, 4f));

            for (int metres = 0; metres <= 100; metres += 10)
            {
                Block("Marker_" + metres + "m", lane, materials.Marker,
                      new Vector3(metres, 0.3f, 2.6f),
                      new Vector3(0.25f, 0.6f, 0.25f));
            }

            report.Add("Sprint lane: 100 m with markers every 10 m at world z = +20.");
        }

        private static void BuildSlopes(Transform parent, Materials materials)
        {
            // 50 degrees is the motor's limit, so 55 must be refused. Both the pass case and
            // the fail case are present on purpose.
            float[] angles = { 15f, 30f, 45f, 55f };
            const float rampLength = 12f;
            const float rampThickness = 0.6f;

            Transform group = new GameObject("Slopes").transform;
            group.SetParent(parent, false);

            for (int i = 0; i < angles.Length; i++)
            {
                float angle = angles[i];
                float radians = angle * Mathf.Deg2Rad;

                // Lift the centre by half the length times sin(angle) so the downhill end
                // meets the ground instead of leaving a step to climb first.
                float centreHeight = rampLength * 0.5f * Mathf.Sin(radians);

                Transform ramp = Block("Slope_" + angle + "deg", group, materials.Slope,
                                       new Vector3(-50f + i * 16f, centreHeight, -30f),
                                       new Vector3(10f, rampThickness, rampLength));
                ramp.localRotation = Quaternion.Euler(-angle, 0f, 0f);
            }
        }

        private static void BuildStairs(Transform parent, Materials materials)
        {
            // Four flights with different rises, to find where step offset stops working.
            float[] rises = { 0.15f, 0.25f, 0.35f, 0.5f };
            Transform group = new GameObject("Stairs").transform;
            group.SetParent(parent, false);

            for (int flight = 0; flight < rises.Length; flight++)
            {
                float rise = rises[flight];
                Transform flightRoot = new GameObject("Stairs_" + rise.ToString("F2") + "m_rise").transform;
                flightRoot.SetParent(group, false);
                flightRoot.position = new Vector3(20f + flight * 10f, 0f, -30f);

                for (int step = 0; step < 8; step++)
                {
                    Block("Step_" + step, flightRoot, materials.Wall,
                          new Vector3(0f, rise * (step + 0.5f), step * 0.5f),
                          new Vector3(6f, rise, 0.5f));
                }
            }
        }

        private static void BuildWallsAndPillars(Transform parent, Materials materials)
        {
            // Targets for "the dash must respect walls" and for the velocity reconciliation
            // that stops speed banking up against geometry.
            Transform group = new GameObject("WallsAndPillars").transform;
            group.SetParent(parent, false);

            Block("Wall_Long", group, materials.Wall, new Vector3(-20f, 2.5f, 50f),
                  new Vector3(40f, 5f, 1f));
            Block("Wall_Short", group, materials.Wall, new Vector3(6f, 2.5f, 42f),
                  new Vector3(1f, 5f, 16f));
            Block("Wall_Low", group, materials.Wall, new Vector3(-30f, 0.6f, 36f),
                  new Vector3(14f, 1.2f, 1f));

            for (int i = 0; i < 6; i++)
            {
                Block("Pillar_" + i, group, materials.Wall,
                      new Vector3(-14f + i * 5f, 3f, 64f),
                      new Vector3(1.6f, 6f, 1.6f));
            }
        }

        private static void BuildCameraCorridor(Transform parent, Materials materials)
        {
            // A narrow slot: the camera must pull in rather than clip through the walls, and
            // must ease back out instead of snapping when it clears.
            Transform group = new GameObject("CameraCorridor").transform;
            group.SetParent(parent, false);
            group.position = new Vector3(55f, 0f, 10f);

            Block("Corridor_Left", group, materials.Wall, new Vector3(-1.6f, 2.5f, 0f),
                  new Vector3(1f, 5f, 24f));
            Block("Corridor_Right", group, materials.Wall, new Vector3(1.6f, 2.5f, 0f),
                  new Vector3(1f, 5f, 24f));
            Block("Corridor_Roof", group, materials.Wall, new Vector3(0f, 5.2f, 6f),
                  new Vector3(4.2f, 0.4f, 12f));
        }

        private static void BuildJumpPlatforms(Transform parent, Materials materials)
        {
            // Heights chosen for the stage 2 and 3 work: reachable with one jump, with a
            // double jump, and not at all.
            Transform group = new GameObject("JumpPlatforms").transform;
            group.SetParent(parent, false);

            float[] heights = { 1.2f, 2.4f, 3.6f, 5.2f, 7f };
            for (int i = 0; i < heights.Length; i++)
            {
                Block("Platform_" + heights[i].ToString("F1") + "m", group, materials.Wall,
                      new Vector3(30f + i * 7f, heights[i] * 0.5f, 20f),
                      new Vector3(5f, heights[i], 5f));
                Block("Marker_" + heights[i].ToString("F1"), group, materials.Marker,
                      new Vector3(30f + i * 7f, heights[i] + 0.2f, 20f),
                      new Vector3(0.3f, 0.4f, 0.3f));
            }

            // A gap run for air control: platforms with nothing between them.
            for (int i = 0; i < 4; i++)
            {
                Block("AirGap_" + i, group, materials.Slope,
                      new Vector3(-40f + i * 9f, 2f, 80f),
                      new Vector3(4f, 4f, 4f));
            }
        }

        private static void BuildClashLane(Transform parent, Materials materials)
        {
            // Two facing marks 30 m apart: enough runway for both characters to reach full
            // sprint before they meet, which is what Sprint Clash needs in stage 7.
            Transform group = new GameObject("ClashLane").transform;
            group.SetParent(parent, false);

            Decal("ClashSurface", group, materials.Grid, new Vector3(40f, 0.015f, 45f),
                  new Vector3(5f, 0.03f, 40f));
            Block("ClashMark_A", group, materials.Marker, new Vector3(40f, 0.15f, 30f),
                  new Vector3(4f, 0.3f, 0.3f));
            Block("ClashMark_B", group, materials.Marker, new Vector3(40f, 0.15f, 60f),
                  new Vector3(4f, 0.3f, 0.3f));
            Block("ClashMark_Mid", group, materials.NinjaAccent, new Vector3(40f, 0.15f, 45f),
                  new Vector3(4.4f, 0.3f, 0.3f));
        }

        // ------------------------------------------------------------------ systems ----

        private static void BuildCamera(CharacterLocomotion target, ThirdPersonCameraConfig config)
        {
            GameObject cameraHost = new GameObject("Main Camera");
            cameraHost.tag = "MainCamera";

            Camera camera = cameraHost.AddComponent<Camera>();
            camera.fieldOfView = 60f;
            camera.nearClipPlane = 0.08f;
            camera.farClipPlane = 300f;

            ThirdPersonCamera follow = cameraHost.AddComponent<ThirdPersonCamera>();
            SerializedObject so = new SerializedObject(follow);
            SetRef(so, "_config", config);
            SetRef(so, "_target", target);
            so.ApplyModifiedProperties();

            // Camera-relative movement needs the camera to be the yaw authority, so point
            // locomotion at it explicitly rather than relying on the startup scan.
            SerializedObject locomotionSo = new SerializedObject(target);
            SetRef(locomotionSo, "_cameraYawProviderBehaviour", follow);
            locomotionSo.ApplyModifiedProperties();
        }

        private static void BuildSystems(CharacterLocomotion player)
        {
            GameObject systems = new GameObject("Systems");
            systems.AddComponent<MobileRuntimeBootstrap>();
            systems.AddComponent<CharacterUpdateDriver>();

            MovementDebugHud hud = systems.AddComponent<MovementDebugHud>();
            SerializedObject so = new SerializedObject(hud);
            SetRef(so, "_target", player);
            so.ApplyModifiedProperties();
        }

        private static void BuildTouchUi(GameObject player)
        {
            // Visuals only. The touch source works without them; these just show where the
            // stick and buttons are while testing on a phone.
            GameObject canvasHost = new GameObject("TouchUI");
            Canvas canvas = canvasHost.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvasHost.AddComponent<UnityEngine.UI.CanvasScaler>();

            RectTransform stickBase = CreateUiCircle("StickBase", canvasHost.transform,
                                                     140f, new Color(1f, 1f, 1f, 0.16f));
            RectTransform stickKnob = CreateUiCircle("StickKnob", canvasHost.transform,
                                                     64f, new Color(1f, 1f, 1f, 0.34f));

            Fredee.CharacterInput.OnScreenTouchInputSource touch =
                player.GetComponentInChildren<Fredee.CharacterInput.OnScreenTouchInputSource>(true);
            if (touch != null)
            {
                SerializedObject so = new SerializedObject(touch);
                SetRef(so, "_stickBase", stickBase);
                SetRef(so, "_stickKnob", stickKnob);
                so.ApplyModifiedProperties();
            }
        }

        private static RectTransform CreateUiCircle(string name, Transform parent, float size, Color color)
        {
            GameObject host = new GameObject(name);
            host.transform.SetParent(parent, false);

            RectTransform rect = host.AddComponent<RectTransform>();
            rect.sizeDelta = new Vector2(size, size);

            UnityEngine.UI.Image image = host.AddComponent<UnityEngine.UI.Image>();
            image.color = color;
            image.raycastTarget = false;

            host.SetActive(false);
            return rect;
        }

        // ------------------------------------------------------------------ helpers ----

        private static Transform Block(string name, Transform parent, Material material,
                                       Vector3 position, Vector3 scale)
        {
            GameObject cube = GameObject.CreatePrimitive(PrimitiveType.Cube);
            cube.name = name;
            cube.transform.SetParent(parent, false);
            cube.transform.localPosition = position;
            cube.transform.localScale = scale;
            cube.layer = LayerMask.NameToLayer(Core.FredeeLayers.EnvironmentName);

            MeshRenderer renderer = cube.GetComponent<MeshRenderer>();
            if (renderer != null && material != null) renderer.sharedMaterial = material;

            return cube.transform;
        }

        /// <summary>A flat visual marker with no collider, used for painted ground detail.</summary>
        private static Transform Decal(string name, Transform parent, Material material,
                                       Vector3 position, Vector3 scale)
        {
            Transform block = Block(name, parent, material, position, scale);
            Collider collider = block.GetComponent<Collider>();
            if (collider != null) Object.DestroyImmediate(collider);
            return block;
        }

        private static void AddSceneToBuildSettings(string scenePath, List<string> report)
        {
            List<EditorBuildSettingsScene> scenes =
                new List<EditorBuildSettingsScene>(EditorBuildSettings.scenes);

            for (int i = 0; i < scenes.Count; i++)
            {
                if (scenes[i].path != scenePath) continue;
                scenes[i] = new EditorBuildSettingsScene(scenePath, true);
                EditorBuildSettings.scenes = scenes.ToArray();
                return;
            }

            scenes.Insert(0, new EditorBuildSettingsScene(scenePath, true));
            EditorBuildSettings.scenes = scenes.ToArray();
            report.Add("Added the test arena as scene 0 in Build Settings, so an Android " +
                       "build starts in it.");
        }

        private static void SetRef(SerializedObject so, string propertyName, Object value)
        {
            SerializedProperty property = so.FindProperty(propertyName);
            if (property != null) property.objectReferenceValue = value;
        }
    }
}
