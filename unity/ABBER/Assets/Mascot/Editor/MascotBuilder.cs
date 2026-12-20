using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

/// <summary>
/// Builds the Abber mascot (chibi style) from primitives, with a full hand rig (5 fingers x 3 joints).
/// Menu: Tools/Abber/Build Mascot  -> creates Assets/Mascot/MascotScene.unity + AbberMascot.prefab
/// Re-run it any time after editing this script.
/// </summary>
public static class MascotBuilder
{
    const string Root = "Assets/Mascot";
    const string MatDir = Root + "/Materials";

    // Abber palette
    public const string Teal = "16B8B2";
    public const string Cream = "FFF4DE";
    public const string Lavender = "D6C8F4";
    public const string Purple = "7A4DDB";
    public const string PurpleDark = "2B1B4D";
    public const string Yellow = "FFC94D";
    public const string Iris = "1F3C88";
    public const string Tongue = "F28C8C";
    public const string White = "FFFFFF";
    public const string Background = "E8F8F7";

    static Material mTeal, mCream, mLav, mPurple, mDark, mYellow, mIris, mTongue, mWhite;

    [MenuItem("Tools/Abber/Build Mascot")]
    public static void BuildMenu() => Build(true);

    public static GameObject Build(bool newScene)
    {
        Directory.CreateDirectory(MatDir);
        if (newScene)
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects, NewSceneMode.Single);
            EditorSceneManager.SaveScene(scene, Root + "/MascotScene.unity");
        }
        CreateMaterials();

        var old = GameObject.Find("AbberMascot");
        if (old) Object.DestroyImmediate(old);

        var root = new GameObject("AbberMascot");
        var c = root.AddComponent<MascotController>();

        // ---------------- Body ----------------
        var hips = Pivot("Hips", root.transform, new Vector3(0, 0.35f, 0));
        Part("BodyMesh", PrimitiveType.Sphere, hips, new Vector3(0, 0.3f, 0), new Vector3(0.66f, 0.68f, 0.56f), mTeal);
        var chest = Pivot("Chest", hips, new Vector3(0, 0.45f, 0));

        var heart = Pivot("Heart", chest, new Vector3(0, -0.13f, -0.275f));
        Part("HeartL", PrimitiveType.Sphere, heart, new Vector3(-0.025f, 0.012f, 0), new Vector3(0.07f, 0.07f, 0.035f), mYellow);
        Part("HeartR", PrimitiveType.Sphere, heart, new Vector3(0.025f, 0.012f, 0), new Vector3(0.07f, 0.07f, 0.035f), mYellow);
        Part("HeartTip", PrimitiveType.Cube, heart, new Vector3(0, -0.02f, 0), new Vector3(0.05f, 0.05f, 0.03f), mYellow, new Vector3(0, 0, 45));

        // ---------------- Head ----------------
        var head = Pivot("Head", chest, new Vector3(0, 0.08f, 0));
        Part("HeadMesh", PrimitiveType.Sphere, head, new Vector3(0, 0.6f, 0), new Vector3(1.3f, 1.2f, 1.1f), mTeal);
        Part("Face", PrimitiveType.Sphere, head, new Vector3(0, 0.55f, -0.32f), new Vector3(1.05f, 0.86f, 0.5f), mCream);

        // ears (lavender inside)
        for (int i = 0; i < 2; i++)
        {
            float s = i == 0 ? 1 : -1;
            var ear = Pivot(i == 0 ? "EarL" : "EarR", head, new Vector3(0.6f * s, 0.85f, 0.05f), new Vector3(0, 0, -15 * s));
            Part("EarMesh", PrimitiveType.Sphere, ear, Vector3.zero, new Vector3(0.26f, 0.3f, 0.12f), mTeal);
            Part("EarInner", PrimitiveType.Sphere, ear, new Vector3(0, 0, -0.04f), new Vector3(0.17f, 0.2f, 0.06f), mLav);
        }

        // hair tuft (teal drop with a yellow tip)
        var tuft = Pivot("Tuft", head, new Vector3(0, 1.17f, 0));
        Part("TuftMesh", PrimitiveType.Capsule, tuft, new Vector3(0.02f, 0.1f, 0), new Vector3(0.13f, 0.12f, 0.13f), mTeal, new Vector3(0, 0, -20));
        Part("TuftTip", PrimitiveType.Sphere, tuft, new Vector3(0.07f, 0.22f, 0), new Vector3(0.1f, 0.1f, 0.1f), mYellow);

        // eyes: big dark-blue with two highlights
        var eyes = new Transform[2];
        var brows = new Transform[2];
        var cheeks = new Transform[2];
        for (int i = 0; i < 2; i++)
        {
            float s = i == 0 ? 1 : -1;
            var eye = Pivot(i == 0 ? "EyeL" : "EyeR", head, new Vector3(0.19f * s, 0.6f, -0.535f));
            Part("Iris", PrimitiveType.Sphere, eye, Vector3.zero, new Vector3(0.17f, 0.22f, 0.07f), mIris);
            Part("Shine", PrimitiveType.Sphere, eye, new Vector3(0.03f, 0.05f, -0.03f), new Vector3(0.06f, 0.06f, 0.03f), mWhite);
            Part("Shine2", PrimitiveType.Sphere, eye, new Vector3(-0.035f, -0.05f, -0.03f), new Vector3(0.03f, 0.03f, 0.02f), mWhite);
            eyes[i] = eye;

            var brow = Pivot(i == 0 ? "BrowL" : "BrowR", head, new Vector3(0.19f * s, 0.8f, -0.505f));
            Part("BrowMesh", PrimitiveType.Capsule, brow, Vector3.zero, new Vector3(0.035f, 0.06f, 0.03f), mDark, new Vector3(0, 0, 90));
            brows[i] = brow;

            cheeks[i] = Part(i == 0 ? "CheekL" : "CheekR", PrimitiveType.Sphere, head, new Vector3(0.34f * s, 0.47f, -0.5f), new Vector3(0.11f, 0.07f, 0.03f), mYellow);
        }

        // mouth: dark "D" (open part) + cream cover on top. Rotating the pivot 180° turns the smile into a frown.
        var mouth = Pivot("Mouth", head, new Vector3(0, 0.4f, -0.55f));
        var mouthOpen = Part("MouthOpen", PrimitiveType.Sphere, mouth, Vector3.zero, new Vector3(0.18f, 0.14f, 0.04f), mDark);
        var tongue = Part("Tongue", PrimitiveType.Sphere, mouthOpen, new Vector3(0, -0.28f, -0.25f), new Vector3(0.55f, 0.4f, 0.6f), mTongue);
        Part("MouthCover", PrimitiveType.Sphere, mouth, new Vector3(0, 0.045f, -0.008f), new Vector3(0.22f, 0.09f, 0.05f), mCream);

        // ---------------- Arms + hands ----------------
        var armL = BuildArm(chest, 1);
        var armR = BuildArm(chest, -1);

        // ---------------- Legs ----------------
        var legs = new Transform[2];
        for (int i = 0; i < 2; i++)
        {
            float s = i == 0 ? 1 : -1;
            var leg = Pivot(i == 0 ? "LegL" : "LegR", hips, new Vector3(0.16f * s, 0.05f, 0));
            Part("LegMesh", PrimitiveType.Capsule, leg, new Vector3(0, -0.12f, 0), new Vector3(0.17f, 0.13f, 0.17f), mTeal);
            Part("Shoe", PrimitiveType.Sphere, leg, new Vector3(0, -0.3f, -0.04f), new Vector3(0.2f, 0.14f, 0.28f), mWhite);
            Part("Sole", PrimitiveType.Sphere, leg, new Vector3(0, -0.355f, -0.04f), new Vector3(0.21f, 0.05f, 0.29f), mPurple);
            legs[i] = leg;
        }

        // ---------------- Trophy prop (hidden, shown by the Trophy gesture) ----------------
        var trophy = Pivot("Trophy", root.transform, new Vector3(0, 0.55f, -0.5f));
        Part("Base", PrimitiveType.Cylinder, trophy, Vector3.zero, new Vector3(0.12f, 0.02f, 0.12f), mPurple);
        Part("Stem", PrimitiveType.Cylinder, trophy, new Vector3(0, 0.06f, 0), new Vector3(0.04f, 0.05f, 0.04f), mYellow);
        Part("Cup", PrimitiveType.Sphere, trophy, new Vector3(0, 0.18f, 0), new Vector3(0.2f, 0.18f, 0.2f), mYellow);
        Part("Rim", PrimitiveType.Cylinder, trophy, new Vector3(0, 0.255f, 0), new Vector3(0.2f, 0.01f, 0.2f), mYellow);
        Part("HandleL", PrimitiveType.Sphere, trophy, new Vector3(0.11f, 0.19f, 0), new Vector3(0.06f, 0.08f, 0.03f), mYellow);
        Part("HandleR", PrimitiveType.Sphere, trophy, new Vector3(-0.11f, 0.19f, 0), new Vector3(0.06f, 0.08f, 0.03f), mYellow);
        Part("Star", PrimitiveType.Sphere, trophy, new Vector3(0, 0.18f, -0.095f), new Vector3(0.06f, 0.06f, 0.02f), mWhite);
        trophy.gameObject.SetActive(false);

        // ---------------- Wire up the controller ----------------
        c.hips = hips; c.chest = chest; c.head = head; c.tuft = tuft;
        c.eyeL = eyes[0]; c.eyeR = eyes[1];
        c.browL = brows[0]; c.browR = brows[1];
        c.cheekL = cheeks[0]; c.cheekR = cheeks[1];
        c.mouth = mouth; c.mouthOpen = mouthOpen; c.tongue = tongue;
        c.legL = legs[0]; c.legR = legs[1];
        c.armL = armL; c.armR = armR;
        c.trophy = trophy;
        EditorUtility.SetDirty(c);

        // ---------------- Scene: camera, light, bridge ----------------
        SetupScene();
        var bridgeGo = GameObject.Find("AbberBridge");
        if (!bridgeGo) bridgeGo = new GameObject("AbberBridge");
        var bridge = bridgeGo.GetComponent<AbberFlutterBridge>();
        if (!bridge) bridge = bridgeGo.AddComponent<AbberFlutterBridge>();
        bridge.mascot = c;
        bridge.cam = Camera.main;
        EditorUtility.SetDirty(bridge);

        PrefabUtility.SaveAsPrefabAssetAndConnect(root, Root + "/AbberMascot.prefab", InteractionMode.AutomatedAction);
        var active = EditorSceneManager.GetActiveScene();
        EditorSceneManager.MarkSceneDirty(active);
        if (!string.IsNullOrEmpty(active.path))
        {
            EditorSceneManager.SaveScene(active);
            AddSceneToBuild(active.path);
        }
        AssetDatabase.SaveAssets();
        Selection.activeGameObject = root;
        Debug.Log("[Abber] Mascot built ✔  (Assets/Mascot/AbberMascot.prefab)");
        return root;
    }

    // side: +1 = character's left (screen right), -1 = character's right (screen left)
    static MascotController.ArmRig BuildArm(Transform chest, float s)
    {
        string n = s > 0 ? "L" : "R";
        var rig = new MascotController.ArmRig { side = s };

        rig.shoulder = Pivot("Shoulder" + n, chest, new Vector3(0.3f * s, 0.02f, 0));
        Part("UpperArm", PrimitiveType.Capsule, rig.shoulder, new Vector3(0, -0.09f, 0), new Vector3(0.13f, 0.1f, 0.13f), mTeal);
        rig.elbow = Pivot("Elbow" + n, rig.shoulder, new Vector3(0, -0.18f, 0));
        Part("Forearm", PrimitiveType.Capsule, rig.elbow, new Vector3(0, -0.08f, 0), new Vector3(0.12f, 0.09f, 0.12f), mTeal);
        rig.wrist = Pivot("Wrist" + n, rig.elbow, new Vector3(0, -0.17f, 0));
        Part("Cuff", PrimitiveType.Sphere, rig.wrist, new Vector3(0, -0.005f, 0), new Vector3(0.13f, 0.045f, 0.13f), mWhite);
        Part("Palm", PrimitiveType.Sphere, rig.wrist, new Vector3(0, -0.065f, 0), new Vector3(0.09f, 0.13f, 0.14f), mWhite);

        // fingers: index, middle, ring, pinky (front -> back), 3 joints each
        float[] zs = { -0.045f, -0.015f, 0.015f, 0.045f };
        float[] len = { 0.04f, 0.032f, 0.028f };
        string[] names = { "Index", "Middle", "Ring", "Pinky" };
        rig.fingers = new Transform[12];
        for (int f = 0; f < 4; f++)
        {
            float k = f == 3 ? 0.82f : (f == 1 ? 1.08f : 1f);
            Transform parent = rig.wrist;
            Vector3 pos = new Vector3(0, -0.12f, zs[f]);
            for (int j = 0; j < 3; j++)
            {
                var joint = Pivot(names[f] + n + (j + 1), parent, pos);
                float l = len[j] * k;
                Part("Seg", PrimitiveType.Capsule, joint, new Vector3(0, -l * 0.5f, 0), new Vector3(0.034f, l * 0.5f + 0.012f, 0.034f), mWhite);
                rig.fingers[f * 3 + j] = joint;
                parent = joint;
                pos = new Vector3(0, -l, 0);
            }
        }

        // thumb: from the inner/front edge of the palm, pointing down-forward
        rig.thumb = new Transform[3];
        float[] tl = { 0.035f, 0.03f, 0.026f };
        Transform tp = rig.wrist;
        Vector3 tpos = new Vector3(-0.035f * s, -0.05f, -0.06f);
        for (int j = 0; j < 3; j++)
        {
            var joint = Pivot("Thumb" + n + (j + 1), tp, tpos, j == 0 ? new Vector3(30, 0, -25 * s) : Vector3.zero);
            Part("Seg", PrimitiveType.Capsule, joint, new Vector3(0, -tl[j] * 0.5f, 0), new Vector3(0.038f, tl[j] * 0.5f + 0.012f, 0.038f), mWhite);
            rig.thumb[j] = joint;
            tp = joint;
            tpos = new Vector3(0, -tl[j], 0);
        }
        return rig;
    }

    static void SetupScene()
    {
        var cam = Camera.main;
        if (!cam)
        {
            var go = new GameObject("Main Camera") { tag = "MainCamera" };
            cam = go.AddComponent<Camera>();
        }
        cam.transform.position = new Vector3(0, 1.15f, -5f);
        cam.transform.rotation = Quaternion.identity;
        cam.fieldOfView = 30f;
        cam.clearFlags = CameraClearFlags.SolidColor;
        ColorUtility.TryParseHtmlString("#" + Background, out var bg);
        cam.backgroundColor = bg;

        var light = Object.FindFirstObjectByType<Light>();
        if (!light)
        {
            light = new GameObject("Directional Light").AddComponent<Light>();
            light.type = LightType.Directional;
        }
        light.transform.rotation = Quaternion.Euler(35, 20, 0);
        light.intensity = 1.1f;
        light.shadows = LightShadows.Soft;

        RenderSettings.ambientMode = AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.62f, 0.62f, 0.68f);
    }

    static void AddSceneToBuild(string path)
    {
        var list = new System.Collections.Generic.List<EditorBuildSettingsScene>(EditorBuildSettings.scenes);
        if (list.Exists(s => s.path == path)) return;
        list.Insert(0, new EditorBuildSettingsScene(path, true));
        EditorBuildSettings.scenes = list.ToArray();
    }

    // ---------------- helpers ----------------
    static void CreateMaterials()
    {
        mTeal = Mat("Teal", Teal, 0.3f);
        mCream = Mat("Cream", Cream, 0.2f);
        mLav = Mat("Lavender", Lavender, 0.2f);
        mPurple = Mat("Purple", Purple, 0.3f);
        mDark = Mat("Dark", PurpleDark, 0.4f);
        mYellow = Mat("Yellow", Yellow, 0.45f);
        mIris = Mat("Iris", Iris, 0.85f);
        mTongue = Mat("Tongue", Tongue, 0.3f);
        mWhite = Mat("White", White, 0.3f);
    }

    static Material Mat(string name, string hex, float smooth)
    {
        string path = $"{MatDir}/{name}.mat";
        bool srp = GraphicsSettings.currentRenderPipeline != null;
        Shader sh = srp ? Shader.Find("Universal Render Pipeline/Lit") : null;
        if (sh == null) sh = Shader.Find("Standard");

        var m = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (m == null) { m = new Material(sh); AssetDatabase.CreateAsset(m, path); }
        else m.shader = sh;

        ColorUtility.TryParseHtmlString("#" + hex, out var col);
        if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", col);
        if (m.HasProperty("_Color")) m.SetColor("_Color", col);
        if (m.HasProperty("_Smoothness")) m.SetFloat("_Smoothness", smooth);
        if (m.HasProperty("_Glossiness")) m.SetFloat("_Glossiness", smooth);
        if (m.HasProperty("_Metallic")) m.SetFloat("_Metallic", 0f);
        EditorUtility.SetDirty(m);
        return m;
    }

    static Transform Pivot(string name, Transform parent, Vector3 pos, Vector3 euler = default)
    {
        var t = new GameObject(name).transform;
        t.SetParent(parent, false);
        t.localPosition = pos;
        t.localEulerAngles = euler;
        return t;
    }

    static Transform Part(string name, PrimitiveType type, Transform parent, Vector3 pos, Vector3 scale, Material mat, Vector3 euler = default)
    {
        var g = GameObject.CreatePrimitive(type);
        g.name = name;
        Object.DestroyImmediate(g.GetComponent<Collider>());
        var t = g.transform;
        t.SetParent(parent, false);
        t.localPosition = pos;
        t.localEulerAngles = euler;
        t.localScale = scale;
        g.GetComponent<MeshRenderer>().sharedMaterial = mat;
        return t;
    }
}
