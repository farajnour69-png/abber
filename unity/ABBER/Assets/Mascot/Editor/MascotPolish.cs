// Premium look for the Abber mascot: smooth meshes, soft-toon materials with rim glow,
// and the studio lights (Key, Fill, RimLight, RimLight2).  Menu: Tools/Abber/Premium Look
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

public static class MascotPolish
{
    const string MeshDir = "Assets/Mascot/Meshes";

    [MenuItem("Tools/Abber/Premium Look")]
    public static void Menu()
    {
        var c = Object.FindFirstObjectByType<MascotController>();
        if (c == null) c = MascotBuilder.Build(true).GetComponent<MascotController>();
        Apply(c.gameObject);
        EditorSceneManager.MarkSceneDirty(EditorSceneManager.GetActiveScene());
        EditorSceneManager.SaveScene(EditorSceneManager.GetActiveScene());
        Debug.Log("[Abber] Premium look applied");
    }

    public static void Apply(GameObject mascot)
    {
        if (GraphicsSettings.defaultRenderPipeline != null) GraphicsSettings.defaultRenderPipeline = null;
        if (QualitySettings.renderPipeline != null) QualitySettings.renderPipeline = null;
        QualitySettings.pixelLightCount = Mathf.Max(QualitySettings.pixelLightCount, 6);
        QualitySettings.shadows = ShadowQuality.All;
        QualitySettings.shadowResolution = ShadowResolution.VeryHigh;
        QualitySettings.shadowDistance = 20f;

        Directory.CreateDirectory(MeshDir);
        var sphere = SavedMesh("SmoothSphere", MakeSphere);
        var capsule = SavedMesh("SmoothCapsule", MakeCapsule);

        var shader = Shader.Find("Abber/SoftToon");
        var done = new HashSet<Material>();
        foreach (var mf in mascot.GetComponentsInChildren<MeshFilter>(true))
        {
            var m = mf.sharedMesh;
            if (m != null)
            {
                if (m.name.StartsWith("Sphere")) mf.sharedMesh = sphere;
                else if (m.name.StartsWith("Capsule")) mf.sharedMesh = capsule;
            }
            var r = mf.GetComponent<MeshRenderer>();
            if (r == null) continue;
            r.shadowCastingMode = ShadowCastingMode.On;
            r.receiveShadows = true;
            var mat = r.sharedMaterial;
            if (mat != null && shader != null && done.Add(mat)) Style(mat, shader);
        }

        // ---- studio lights
        var key = Object.FindFirstObjectByType<Light>();
        if (key == null || key.type != LightType.Directional) key = NewLight("KeyLight");
        key.name = "KeyLight";
        Setup(key, new Vector3(32, 25, 0), Hex("FFF4E8"), 0.85f, LightShadows.Soft, 0.55f);
        Setup(Find("FillLight"), new Vector3(10, -45, 0), Hex("CFE6FF"), 0.18f, LightShadows.None, 0);
        Setup(Find("RimLight"), new Vector3(18, 150, 0), Hex("B79CFF"), 0.55f, LightShadows.None, 0);
        Setup(Find("RimLight2"), new Vector3(14, 215, 0), Hex("8AF3FF"), 0.35f, LightShadows.None, 0);

        RenderSettings.skybox = null;
        RenderSettings.ambientMode = AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = Hex("6E7888");
        RenderSettings.ambientEquatorColor = Hex("5A606D");
        RenderSettings.ambientGroundColor = Hex("403B4A");
    }

    static void Style(Material m, Shader shader)
    {
        Color col = m.HasProperty("_Color") ? m.GetColor("_Color") : Color.white;
        float gloss = 0.4f, rim = 0.3f, wrap = 0.3f;
        Color rimCol = Hex("C9B8FF"), shadow = Hex("7A6FB0");
        switch (m.name)
        {
            case "Teal": gloss = 0.5f; rim = 0.4f; shadow = Hex("2E5E8F"); break;
            case "Cream": gloss = 0.28f; rim = 0.22f; shadow = Hex("B9909A"); rimCol = Hex("FFE6F0"); break;
            case "White": gloss = 0.35f; rim = 0.3f; shadow = Hex("8C8FB8"); break;
            case "Lavender": gloss = 0.3f; rim = 0.25f; break;
            case "Yellow": gloss = 0.6f; rim = 0.3f; shadow = Hex("B5683A"); rimCol = Hex("FFF2B8"); break;
            case "Purple": gloss = 0.55f; rim = 0.4f; shadow = Hex("2A1A5E"); break;
            case "Iris": gloss = 0.95f; rim = 0.0f; wrap = 0.2f; shadow = Hex("101A40"); break;
            case "Dark": gloss = 0.5f; rim = 0.0f; wrap = 0.2f; shadow = Hex("140C24"); break;
            case "Tongue": gloss = 0.45f; rim = 0.1f; shadow = Hex("8A3A4A"); break;
        }
        m.shader = shader;
        m.SetColor("_Color", col);
        m.SetFloat("_Gloss", gloss);
        m.SetFloat("_Wrap", wrap);
        m.SetColor("_ShadowTint", shadow);
        m.SetColor("_RimColor", rimCol);
        m.SetFloat("_RimStrength", rim);
        m.SetFloat("_RimPower", 2.8f);
        EditorUtility.SetDirty(m);
    }

    static Light Find(string name)
    {
        var go = GameObject.Find(name);
        if (go != null && go.GetComponent<Light>() != null) return go.GetComponent<Light>();
        return NewLight(name);
    }

    static Light NewLight(string name)
    {
        var l = new GameObject(name).AddComponent<Light>();
        l.type = LightType.Directional;
        return l;
    }

    static void Setup(Light l, Vector3 euler, Color c, float intensity, LightShadows shadows, float shadowStrength)
    {
        l.type = LightType.Directional;
        l.transform.rotation = Quaternion.Euler(euler);
        l.color = c; l.intensity = intensity;
        l.shadows = shadows; l.shadowStrength = shadowStrength;
        l.renderMode = LightRenderMode.ForcePixel;
    }

    static Color Hex(string h) { ColorUtility.TryParseHtmlString("#" + h, out var c); return c; }

    // ---------------- smooth meshes (same size as Unity's primitives)
    static Mesh SavedMesh(string name, System.Func<Mesh> make)
    {
        string path = MeshDir + "/" + name + ".asset";
        var m = AssetDatabase.LoadAssetAtPath<Mesh>(path);
        if (m != null) return m;
        m = make(); m.name = name;
        AssetDatabase.CreateAsset(m, path);
        AssetDatabase.SaveAssets();
        return m;
    }

    static void Rows(List<int> tri, int rows, int seg)
    {
        for (int i = 0; i < rows - 1; i++)
            for (int j = 0; j < seg; j++)
            {
                int a = i * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1;
                tri.Add(a); tri.Add(b); tri.Add(d);
                tri.Add(a); tri.Add(d); tri.Add(c);
            }
    }

    static Mesh MakeSphere()
    {
        int seg = 72, rings = 48;
        var v = new List<Vector3>(); var n = new List<Vector3>(); var uv = new List<Vector2>(); var tri = new List<int>();
        for (int i = 0; i <= rings; i++)
        {
            float phi = Mathf.PI / 2f - Mathf.PI * i / rings;
            for (int j = 0; j <= seg; j++)
            {
                float th = 2f * Mathf.PI * j / seg;
                var d = new Vector3(Mathf.Cos(phi) * Mathf.Cos(th), Mathf.Sin(phi), Mathf.Cos(phi) * Mathf.Sin(th));
                v.Add(d * 0.5f); n.Add(d); uv.Add(new Vector2((float)j / seg, (float)i / rings));
            }
        }
        Rows(tri, rings + 1, seg);
        var m = new Mesh(); m.SetVertices(v); m.SetNormals(n); m.SetUVs(0, uv); m.SetTriangles(tri, 0); m.RecalculateBounds();
        return m;
    }

    static Mesh MakeCapsule()
    {
        int seg = 48, rings = 16;
        var v = new List<Vector3>(); var n = new List<Vector3>(); var tri = new List<int>();
        for (int half = 0; half < 2; half++)
            for (int i = 0; i <= rings; i++)
            {
                float phi = half == 0 ? Mathf.PI / 2f * (1f - (float)i / rings) : -Mathf.PI / 2f * ((float)i / rings);
                float off = half == 0 ? 0.5f : -0.5f;
                for (int j = 0; j <= seg; j++)
                {
                    float th = 2f * Mathf.PI * j / seg;
                    var d = new Vector3(Mathf.Cos(phi) * Mathf.Cos(th), Mathf.Sin(phi), Mathf.Cos(phi) * Mathf.Sin(th));
                    v.Add(new Vector3(d.x * 0.5f, off + d.y * 0.5f, d.z * 0.5f)); n.Add(d);
                }
            }
        Rows(tri, 2 * (rings + 1), seg);
        var m = new Mesh(); m.SetVertices(v); m.SetNormals(n); m.SetTriangles(tri, 0); m.RecalculateBounds();
        return m;
    }
}
