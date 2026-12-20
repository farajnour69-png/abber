// Exports every gesture (as a still pose + an animation frame sequence) and every facial expression
// of the Abber mascot to transparent PNGs.  Menu: Tools/Abber/Export Poses & Animations (PNG)
using System;
using System.IO;
using System.Reflection;
using UnityEditor;
using UnityEngine;

public static class MascotExporter
{
    const int Size = 1024;
    const float Fps = 15f;

    static Camera cam;

    [MenuItem("Tools/Abber/Export Poses & Animations (PNG)")]
    public static void ExportAll() => Run(false);

    [MenuItem("Tools/Abber/Export Preview (few PNGs)")]
    public static void ExportPreview() => Run(true);

    static void Run(bool preview)
    {
        var c = UnityEngine.Object.FindFirstObjectByType<MascotController>();
        if (c == null) c = MascotBuilder.Build(true).GetComponent<MascotController>();
        MascotPolish.Apply(c.gameObject);

        string root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads", "Abber_Mascot_Export", "PNG");
        if (preview) root = Path.Combine(root, "_preview");
        string dPoses = Path.Combine(root, "poses"), dFaces = Path.Combine(root, "faces"), dAnims = Path.Combine(root, "animations");
        Directory.CreateDirectory(dPoses); Directory.CreateDirectory(dFaces);
        if (!preview) Directory.CreateDirectory(dAnims);

        bool idle = c.idleActions, talk = c.talking, btn = c.showTestButtons;
        c.idleActions = false; c.talking = false;

        var camGo = new GameObject("__ExportCam");
        camGo.hideFlags = HideFlags.HideAndDontSave;
        cam = camGo.AddComponent<Camera>();
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = new Color(0, 0, 0, 0);
        cam.fieldOfView = 30f; cam.nearClipPlane = 0.05f; cam.farClipPlane = 50f;
        cam.allowHDR = false; cam.allowMSAA = true;

        var durationM = typeof(MascotController).GetMethod("Duration", BindingFlags.NonPublic | BindingFlags.Static);
        var blinkF = typeof(MascotController).GetField("nextBlink", BindingFlags.NonPublic | BindingFlags.Instance);
        var blinkT = typeof(MascotController).GetField("blinkT", BindingFlags.NonPublic | BindingFlags.Instance);
        void NoBlink() { blinkF?.SetValue(c, 999f); blinkT?.SetValue(c, -1f); }
        void Step(float seconds) { int n = Mathf.Max(1, Mathf.CeilToInt(seconds / 0.02f)); for (int i = 0; i < n; i++) c.Tick(seconds / n); }

        var gestures = (MascotController.Gesture[])Enum.GetValues(typeof(MascotController.Gesture));
        var exprs = (MascotController.Expression[])Enum.GetValues(typeof(MascotController.Expression));
        if (preview)
        {
            gestures = new[] { MascotController.Gesture.None, MascotController.Gesture.Wave, MascotController.Gesture.Cheer, MascotController.Gesture.Love, MascotController.Gesture.Trophy, MascotController.Gesture.ThumbsUp };
            exprs = new[] { MascotController.Expression.Happy, MascotController.Expression.BigSmile, MascotController.Expression.Sad };
        }

        int count = 0;
        try
        {
            // ---------- gestures: still pose + animation frames
            FrameBody();
            for (int gi = 0; gi < gestures.Length; gi++)
            {
                var g = gestures[gi];
                string name = g == MascotController.Gesture.None ? "idle" : MascotController.NameOf(g);
                EditorUtility.DisplayProgressBar("Abber export", "gesture: " + name, (float)gi / (gestures.Length + exprs.Length));

                c.Play(MascotController.Gesture.None); c.SetExpression(MascotController.Expression.Happy);
                NoBlink(); Step(1.5f);

                float dur = g == MascotController.Gesture.None ? 2f : (float)durationM.Invoke(null, new object[] { g });
                int frames = Mathf.Clamp(Mathf.RoundToInt(dur * Fps), 12, 60);
                int peak = Mathf.RoundToInt(frames * 0.45f);
                float dt = dur / frames;
                string dir = Path.Combine(dAnims, name);
                if (!preview) Directory.CreateDirectory(dir);

                c.Play(g);
                for (int i = 0; i < frames; i++)
                {
                    NoBlink(); Step(dt);
                    if (i == peak) { Render(Path.Combine(dPoses, "pose_" + name + ".png")); count++; if (preview) break; }
                    if (!preview) { Render(Path.Combine(dir, name + "_" + i.ToString("00") + ".png")); count++; }
                }
            }

            // ---------- facial expressions (close-up)
            FrameFace();
            for (int ei = 0; ei < exprs.Length; ei++)
            {
                var e = exprs[ei];
                string name = e.ToString();
                name = char.ToLowerInvariant(name[0]) + name.Substring(1);
                EditorUtility.DisplayProgressBar("Abber export", "expression: " + name, (float)(gestures.Length + ei) / (gestures.Length + exprs.Length));
                c.Play(MascotController.Gesture.None);
                c.SetExpression(e);
                NoBlink(); Step(1.5f); NoBlink(); Step(0.02f);
                Render(Path.Combine(dFaces, "face_" + name + ".png")); count++;
            }
        }
        finally
        {
            EditorUtility.ClearProgressBar();
            c.Play(MascotController.Gesture.None);
            c.SetExpression(MascotController.Expression.Happy);
            Step(1f);
            c.idleActions = idle; c.talking = talk; c.showTestButtons = btn;
            UnityEngine.Object.DestroyImmediate(camGo);
        }
        Debug.Log("[Abber] Exported " + count + " PNGs to " + root);
        // (no auto-open of the folder)
    }

    static void FrameBody()
    {
        cam.transform.position = new Vector3(0, 1.2f, -6.0f);
        cam.transform.LookAt(new Vector3(0, 1.18f, 0));
    }

    static void FrameFace()
    {
        cam.transform.position = new Vector3(0, 1.52f, -3.3f);
        cam.transform.LookAt(new Vector3(0, 1.52f, 0));
    }

    static void Render(string path)
    {
        var rt = RenderTexture.GetTemporary(Size, Size, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB, 8);
        cam.targetTexture = rt;
        cam.Render();
        var prev = RenderTexture.active;
        RenderTexture.active = rt;
        var tex = new Texture2D(Size, Size, TextureFormat.RGBA32, false, false);
        tex.ReadPixels(new Rect(0, 0, Size, Size), 0, 0);
        tex.Apply();
        RenderTexture.active = prev;
        cam.targetTexture = null;
        RenderTexture.ReleaseTemporary(rt);

        var px = tex.GetPixels32();
        for (int i = 0; i < px.Length; i++)
        {
            var p = px[i];
            if (p.a == 0) { px[i] = new Color32(0, 0, 0, 0); continue; }
            if (p.a < 255)
            {
                float k = 255f / p.a;
                p.r = (byte)Mathf.Min(255f, p.r * k); p.g = (byte)Mathf.Min(255f, p.g * k); p.b = (byte)Mathf.Min(255f, p.b * k);
                px[i] = p;
            }
        }
        tex.SetPixels32(px);
        File.WriteAllBytes(path, tex.EncodeToPNG());
        UnityEngine.Object.DestroyImmediate(tex);
    }
}
