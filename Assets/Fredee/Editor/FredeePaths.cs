namespace Fredee.EditorTools
{
    /// <summary>Asset locations the setup tools read and write. One place to change them.</summary>
    public static class FredeePaths
    {
        public const string Root = "Assets/Fredee";
        public const string Settings = Root + "/Settings";
        public const string Scenes = Root + "/Scenes";
        public const string Animations = Root + "/Animations";
        public const string LocomotionAnimations = Animations + "/Locomotion";
        public const string AirAnimations = Animations + "/Air";
        public const string DashAnimations = Animations + "/Dash";
        public const string Art = Root + "/Art";
        public const string PlaceholderArt = Art + "/Placeholder";

        public const string LocomotionConfig = Settings + "/LocomotionConfig.asset";
        public const string CameraConfig = Settings + "/CameraConfig.asset";
        public const string NormalProportions = Settings + "/Proportions_NormalAnime.asset";
        public const string ChibiProportions = Settings + "/Proportions_Chibi.asset";
        public const string AnimatorController = Animations + "/FredeeCharacter.controller";

        public const string TestScene = Scenes + "/MovementTestArena.unity";

        public const string GroundMaterial = PlaceholderArt + "/M_Ground.mat";
        public const string GridMaterial = PlaceholderArt + "/M_Grid.mat";
        public const string WallMaterial = PlaceholderArt + "/M_Wall.mat";
        public const string SlopeMaterial = PlaceholderArt + "/M_Slope.mat";
        public const string MarkerMaterial = PlaceholderArt + "/M_Marker.mat";
        public const string NinjaBodyMaterial = PlaceholderArt + "/M_NinjaBody.mat";
        public const string NinjaAccentMaterial = PlaceholderArt + "/M_NinjaAccent.mat";
        public const string DummyBodyMaterial = PlaceholderArt + "/M_DummyBody.mat";
    }
}
