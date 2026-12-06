using System.IO;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

namespace Fredee.EditorTools
{
    /// <summary>Small helpers shared by the setup tools.</summary>
    public static class FredeeAssetUtility
    {
        /// <summary>Creates every folder in an "Assets/a/b/c" path that does not exist yet.</summary>
        public static void EnsureFolder(string assetFolderPath)
        {
            if (AssetDatabase.IsValidFolder(assetFolderPath)) return;

            string[] parts = assetFolderPath.Split('/');
            string current = parts[0];
            for (int i = 1; i < parts.Length; i++)
            {
                string next = current + "/" + parts[i];
                if (!AssetDatabase.IsValidFolder(next)) AssetDatabase.CreateFolder(current, parts[i]);
                current = next;
            }
        }

        /// <summary>Loads an asset, creating it from a fresh instance if it is not there.</summary>
        public static T LoadOrCreate<T>(string assetPath) where T : ScriptableObject
        {
            T existing = AssetDatabase.LoadAssetAtPath<T>(assetPath);
            if (existing != null) return existing;

            EnsureFolder(Path.GetDirectoryName(assetPath).Replace('\\', '/'));
            T created = ScriptableObject.CreateInstance<T>();
            AssetDatabase.CreateAsset(created, assetPath);
            return created;
        }

        /// <summary>
        /// The right lit shader for whatever render pipeline is actually active.
        /// <para>
        /// Picking this at creation time is why the placeholder arena is never magenta:
        /// a URP material in a project with no pipeline asset assigned fails to render, and
        /// a built-in Standard material fails under URP.
        /// </para>
        /// </summary>
        public static Shader ResolveLitShader()
        {
            bool usingScriptablePipeline = GraphicsSettings.currentRenderPipeline != null;

            if (usingScriptablePipeline)
            {
                Shader urpLit = Shader.Find("Universal Render Pipeline/Lit");
                if (urpLit != null) return urpLit;
            }

            Shader standard = Shader.Find("Standard");
            if (standard != null) return standard;

            // Last resort, always present.
            return Shader.Find("Unlit/Color");
        }

        public static Material LoadOrCreateMaterial(string assetPath, Color color,
                                                    float smoothness = 0.1f, float metallic = 0f)
        {
            Material existing = AssetDatabase.LoadAssetAtPath<Material>(assetPath);
            if (existing != null)
            {
                ApplyColor(existing, color, smoothness, metallic);
                EditorUtility.SetDirty(existing);
                return existing;
            }

            EnsureFolder(Path.GetDirectoryName(assetPath).Replace('\\', '/'));
            Material material = new Material(ResolveLitShader());
            ApplyColor(material, color, smoothness, metallic);
            AssetDatabase.CreateAsset(material, assetPath);
            return material;
        }

        private static void ApplyColor(Material material, Color color, float smoothness, float metallic)
        {
            // URP and the built-in pipeline disagree on property names, so set whichever exist.
            if (material.HasProperty("_BaseColor")) material.SetColor("_BaseColor", color);
            if (material.HasProperty("_Color")) material.SetColor("_Color", color);
            if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
            if (material.HasProperty("_Glossiness")) material.SetFloat("_Glossiness", smoothness);
            if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        }
    }
}
