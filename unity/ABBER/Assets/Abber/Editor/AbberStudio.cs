// Abber Studio — rebuilds the Abber mascot from code, poses it, and exports transparent PNGs.
// Menu: Tools > Abber > 1 - Build Mascot   /   Tools > Abber > 2 - Export All (PNG)
using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.Media;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;

namespace Abber.EditorTools
{
    public static class AbberStudio
    {
        const string RootFolder = "Assets/Abber";
        const string ScenePath = RootFolder + "/AbberStudio.unity";
        const int Size = 1024;

        // ------------------------------------------------------------------ palette
        static Color Hex(string h) { ColorUtility.TryParseHtmlString("#" + h, out var c); return c; }

        static readonly Dictionary<string, Material> mats = new Dictionary<string, Material>();

        static Material ShadowMat()
        {
            string mp = RootFolder + "/Materials/GroundShadow_v2.mat";
            var sm = AssetDatabase.LoadAssetAtPath<Material>(mp);
            if (sm != null) return sm;
            int n = 128; var tex = new Texture2D(n, n, TextureFormat.RGBA32, false); tex.wrapMode = TextureWrapMode.Clamp;
            for (int y = 0; y < n; y++) for (int x = 0; x < n; x++)
            {
                float dx = (x + 0.5f) / n * 2f - 1f, dy = (y + 0.5f) / n * 2f - 1f;
                float d = Mathf.Sqrt(dx * dx + dy * dy);
                float a = Mathf.Clamp01(1f - d); a = a * a * (3f - 2f * a);
                tex.SetPixel(x, y, new Color(0.2f, 0.22f, 0.36f, a * 0.8f));
            }
            tex.Apply();
            AssetDatabase.CreateAsset(tex, RootFolder + "/Materials/GroundShadow_v2.asset");
            sm = new Material(Shader.Find("Abber/GroundShadow")); sm.mainTexture = tex;
            AssetDatabase.CreateAsset(sm, mp);
            return sm;
        }

        static Material M(string name)
        {
            if (mats.TryGetValue(name, out var m) && m != null) return m;
            Color c; float gloss = 0.35f;
            switch (name)
            {
                case "Teal": c = Hex("16A59A"); gloss = 0.45f; break;
                case "Sclera": c = Hex("FFFFFF"); gloss = 0.6f; break;
                case "Face": c = Hex("F4E4D3"); gloss = 0.25f; break;
                case "White": c = Hex("E4E4EE"); gloss = 0.3f; break;
                case "Lilac": c = Hex("C99BEA"); gloss = 0.3f; break;
                case "TealDark": c = Hex("13958D"); gloss = 0.35f; break;
                case "Yellow": c = Hex("FFC62B"); gloss = 0.55f; break;
                case "Navy": c = Hex("18224D"); gloss = 0.85f; break;
                case "Iris": c = Hex("3A7AE8"); gloss = 0.95f; break;
                case "IrisDark": c = Hex("27308C"); gloss = 0.9f; break;
                case "Highlight": c = Hex("FFFFFF"); gloss = 0.9f; break;
                case "Purple": c = Hex("7A3FD6"); gloss = 0.5f; break;
                case "Mouth": c = Hex("8A3042"); gloss = 0.4f; break;
                case "Tongue": c = Hex("FF7A8A"); gloss = 0.5f; break;
                case "Blush": c = Hex("FF9DB5"); gloss = 0.1f; break;
                case "Brow": c = Hex("1E2A55"); gloss = 0.3f; break;
                case "Pink": c = Hex("FF5C8A"); gloss = 0.5f; break;
                case "Tear": c = Hex("7FD3FF"); gloss = 0.95f; break;
                case "Gold": c = Hex("FFC21A"); gloss = 0.75f; break;
                case "GoldDark": c = Hex("D99A00"); gloss = 0.6f; break;
                case "Red": c = Hex("FF4F6D"); gloss = 0.4f; break;
                case "Blue": c = Hex("4C7DFF"); gloss = 0.35f; break;
                case "Paper": c = Hex("FFFDF5"); gloss = 0.1f; break;
                case "Dark": c = Hex("2B2D3A"); gloss = 0.5f; break;
                case "Glass": c = Hex("5AB8FF"); gloss = 0.95f; break;
                default: c = Color.magenta; break;
            }
            string path = RootFolder + "/Materials/" + name + ".mat";
            m = AssetDatabase.LoadAssetAtPath<Material>(path);
            if (m == null)
            {
                m = new Material(Shader.Find("Standard"));
                AssetDatabase.CreateAsset(m, path);
            }
            var toon = Shader.Find("Abber/SoftToon");
            float rim = 0.25f, wrap = 0.35f; Color rimCol = Hex("C9B8FF"), shadow = Hex("6F6AA8");
            switch (name)
            {
                case "Teal": rim = 0.38f; shadow = Hex("2C5A8C"); break;
                case "TealDark": rim = 0.2f; shadow = Hex("1D3F66"); break;
                case "Face": rim = 0.12f; shadow = Hex("C39AA0"); rimCol = Hex("FFE8F0"); wrap = 0.45f; break;
                case "Sclera": rim = 0.0f; shadow = Hex("B8C4E0"); wrap = 0.6f; break;
                case "White": rim = 0.1f; shadow = Hex("9890BE"); wrap = 0.3f; break;
                case "Lilac": rim = 0.15f; shadow = Hex("7E5AA8"); break;
                case "Yellow": rim = 0.2f; shadow = Hex("C0702E"); rimCol = Hex("FFF2B8"); break;
                case "Navy": case "Brow": case "Mouth": rim = 0f; shadow = Hex("0C1030"); wrap = 0.6f; break;
                case "Iris": case "IrisDark": rim = 0f; shadow = Hex("0E2A70"); wrap = 0.6f; break;
                case "Highlight": rim = 0f; shadow = Hex("FFFFFF"); wrap = 1f; break;
                case "Purple": rim = 0.3f; shadow = Hex("2A1A5E"); break;
            }
            if (toon != null)
            {
                m.shader = toon;
                m.SetColor("_Color", c);
                m.SetFloat("_Gloss", gloss);
                m.SetFloat("_Wrap", wrap);
                m.SetColor("_ShadowTint", shadow);
                m.SetColor("_RimColor", rimCol);
                m.SetFloat("_RimStrength", rim);
                m.SetFloat("_RimPower", 2.8f);
            }
            else
            {
                m.shader = Shader.Find("Standard");
                m.color = c;
                m.SetFloat("_Glossiness", gloss);
                m.SetFloat("_Metallic", 0f);
            }
            EditorUtility.SetDirty(m);
            mats[name] = m;
            return m;
        }

        // ------------------------------------------------------------------ meshes
        static Mesh sphere, capsule, star, cube, cylinder, heartMesh;

        static Mesh SavedMesh(string name, Func<Mesh> make)
        {
            string path = RootFolder + "/Meshes/" + name + ".asset";
            var m = AssetDatabase.LoadAssetAtPath<Mesh>(path);
            if (m != null) return m;
            m = make();
            m.name = name;
            AssetDatabase.CreateAsset(m, path);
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
            {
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
            }
            Rows(tri, 2 * (rings + 1), seg);
            var m = new Mesh(); m.SetVertices(v); m.SetNormals(n); m.SetTriangles(tri, 0); m.RecalculateBounds();
            return m;
        }

        static Mesh MakeStar()
        {
            const int pts = 10; float outer = 0.5f, inner = 0.23f, t = 0.13f;
            var ring = new Vector3[pts];
            for (int k = 0; k < pts; k++)
            {
                float a = Mathf.PI / 2f + 2f * Mathf.PI * k / pts;
                float r = k % 2 == 0 ? outer : inner;
                ring[k] = new Vector3(Mathf.Cos(a) * r, Mathf.Sin(a) * r, 0);
            }
            var v = new List<Vector3>(); var tri = new List<int>();
            var cf = new Vector3(0, 0, -t); var cb = new Vector3(0, 0, t);
            for (int k = 0; k < pts; k++)
            {
                var p0 = ring[k]; var p1 = ring[(k + 1) % pts];
                int i = v.Count; v.Add(cf); v.Add(p1); v.Add(p0); tri.Add(i); tri.Add(i + 1); tri.Add(i + 2);
                i = v.Count; v.Add(cb); v.Add(p0); v.Add(p1); tri.Add(i); tri.Add(i + 1); tri.Add(i + 2);
            }
            var m = new Mesh(); m.SetVertices(v); m.SetTriangles(tri, 0); m.RecalculateNormals(); m.RecalculateBounds();
            return m;
        }

        static Mesh MakeHeart()
        {
            const int n = 96, R = 6; const float depth = 0.2f;
            var outline = new Vector3[n];
            for (int i = 0; i < n; i++)
            {
                float t = 2f * Mathf.PI * i / n;
                float x = 16f * Mathf.Pow(Mathf.Sin(t), 3);
                float y = 13f * Mathf.Cos(t) - 5f * Mathf.Cos(2 * t) - 2f * Mathf.Cos(3 * t) - Mathf.Cos(4 * t);
                outline[i] = new Vector3(x / 32f, y / 32f + 0.08f, 0);
            }
            var v = new List<Vector3>(); var tri = new List<int>();
            for (int side = 0; side < 2; side++)
            {
                float zs = side == 0 ? -1f : 1f;
                int baseIdx = v.Count;
                for (int k = 0; k < R; k++)
                {
                    float a = (float)k / R * Mathf.PI / 2f;
                    float sc = Mathf.Cos(a), z = zs * depth * Mathf.Sin(a);
                    for (int i = 0; i < n; i++) v.Add(new Vector3(outline[i].x * sc, (outline[i].y - 0.0f) * sc, z));
                }
                int center = v.Count; v.Add(new Vector3(0, 0, zs * depth));
                for (int k = 0; k < R; k++)
                    for (int i = 0; i < n; i++)
                    {
                        int i1 = (i + 1) % n;
                        int oa = baseIdx + k * n + i, ob = baseIdx + k * n + i1;
                        if (k < R - 1)
                        {
                            int ia = baseIdx + (k + 1) * n + i, ib = baseIdx + (k + 1) * n + i1;
                            if (side == 0) { tri.Add(oa); tri.Add(ob); tri.Add(ia); tri.Add(ob); tri.Add(ib); tri.Add(ia); }
                            else { tri.Add(oa); tri.Add(ia); tri.Add(ob); tri.Add(ob); tri.Add(ia); tri.Add(ib); }
                        }
                        else
                        {
                            if (side == 0) { tri.Add(oa); tri.Add(ob); tri.Add(center); }
                            else { tri.Add(oa); tri.Add(center); tri.Add(ob); }
                        }
                    }
            }
            // stitch the two outline rings (front ring 0 and back ring 0 share positions) by welding normals
            var m = new Mesh(); m.SetVertices(v); m.SetTriangles(tri, 0); m.RecalculateNormals();
            var nrm = m.normals;
            int backBase = R * n + 1;
            for (int i = 0; i < n; i++)
            {
                var avg = (nrm[i] + nrm[backBase + i]).normalized;
                nrm[i] = avg; nrm[backBase + i] = avg;
            }
            m.normals = nrm; m.RecalculateBounds();
            return m;
        }

        static Mesh Tube(string name, Vector3[] ctrl, float[] radii) { return Tube(name, ctrl, radii, 0f, Vector3.zero); }

        static Mesh Tube(string name, Vector3[] ctrl, float[] radii, float grow, Vector3 halfDir)
        {
            string path = RootFolder + "/Meshes/" + name + ".asset";
            var existing = AssetDatabase.LoadAssetAtPath<Mesh>(path);
            if (existing != null) return existing;
            const int samples = 80, seg = 32;
            var P = new Vector3[samples]; var Rr = new float[samples];
            int nseg = ctrl.Length - 1;
            for (int i = 0; i < samples; i++)
            {
                float t = (float)i / (samples - 1) * nseg;
                int k = Mathf.Min(nseg - 1, Mathf.FloorToInt(t));
                float u = t - k;
                Vector3 p0 = ctrl[Mathf.Max(0, k - 1)], p1 = ctrl[k], p2 = ctrl[k + 1], p3 = ctrl[Mathf.Min(ctrl.Length - 1, k + 2)];
                P[i] = 0.5f * ((2f * p1) + (-p0 + p2) * u + (2f * p0 - 5f * p1 + 4f * p2 - p3) * u * u + (-p0 + 3f * p1 - 3f * p2 + p3) * u * u * u);
                float sm = u * u * (3f - 2f * u);
                Rr[i] = Mathf.Lerp(radii[k], radii[k + 1], sm);
            }
            var v = new List<Vector3>(); var n = new List<Vector3>(); var tri = new List<int>();
            Vector3 T0 = (P[1] - P[0]).normalized;
            Vector3 N = Vector3.Cross(T0, Mathf.Abs(T0.y) < 0.9f ? Vector3.up : Vector3.right).normalized;
            for (int i = 0; i < samples; i++)
            {
                Vector3 T = (i < samples - 1 ? P[i + 1] - P[i] : P[i] - P[i - 1]).normalized;
                N = (N - Vector3.Dot(N, T) * T).normalized;
                Vector3 B = Vector3.Cross(T, N);
                for (int j = 0; j <= seg; j++)
                {
                    float a = 2f * Mathf.PI * j / seg;
                    Vector3 d = Mathf.Cos(a) * N + Mathf.Sin(a) * B;
                    v.Add(P[i] + d * (Rr[i] + grow)); n.Add(d);
                }
            }
            for (int i = 0; i < samples - 1; i++)
                for (int j = 0; j < seg; j++)
                {
                    int a = i * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1;
                    tri.Add(a); tri.Add(b); tri.Add(d); tri.Add(a); tri.Add(d); tri.Add(c);
                }
            if (halfDir != Vector3.zero)
            {
                var hd = halfDir.normalized; float thr = Mathf.Max(0f, halfDir.magnitude - 1f) * 3f; var kept = new List<int>();
                for (int i = 0; i < tri.Count; i += 3)
                    if (Vector3.Dot(n[tri[i]] + n[tri[i + 1]] + n[tri[i + 2]], hd) > thr) { kept.Add(tri[i]); kept.Add(tri[i + 1]); kept.Add(tri[i + 2]); }
                tri = kept;
            }
            // round cap at the start (end is pointed)
            int capBase = v.Count;
            Vector3 Ts = (P[0] - P[1]).normalized;
            v.Add(P[0] + Ts * Rr[0] * 0.6f); n.Add(Ts);
            if (halfDir == Vector3.zero) for (int j = 0; j < seg; j++) { tri.Add(capBase); tri.Add(j + 1); tri.Add(j); }
            // make sure faces point outward
            Vector3 fa = v[tri[0]], fb = v[tri[1]], fc = v[tri[2]];
            Vector3 fn = Vector3.Cross(fb - fa, fc - fa);
            if (Vector3.Dot(fn, n[tri[0]]) < 0)
                for (int i = 0; i < tri.Count; i += 3) { int tmp = tri[i + 1]; tri[i + 1] = tri[i + 2]; tri[i + 2] = tmp; }
            var m = new Mesh(); m.name = name; m.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
            m.SetVertices(v); m.SetNormals(n); m.SetTriangles(tri, 0); m.RecalculateBounds();
            AssetDatabase.CreateAsset(m, path);
            return m;
        }

        static Mesh Lathe(string name, Vector2[] profile)
        {
            string path = RootFolder + "/Meshes/" + name + ".asset";
            var existing = AssetDatabase.LoadAssetAtPath<Mesh>(path);
            if (existing != null) return existing;
            const int seg = 72, sub = 6;
            var pts = new List<Vector2>();
            for (int i = 0; i < profile.Length - 1; i++)
            {
                Vector2 p0 = profile[Mathf.Max(0, i - 1)], p1 = profile[i], p2 = profile[i + 1], p3 = profile[Mathf.Min(profile.Length - 1, i + 2)];
                for (int k = 0; k < sub; k++)
                {
                    float u = (float)k / sub;
                    pts.Add(0.5f * ((2f * p1) + (-p0 + p2) * u + (2f * p0 - 5f * p1 + 4f * p2 - p3) * u * u + (-p0 + 3f * p1 - 3f * p2 + p3) * u * u * u));
                }
            }
            pts.Add(profile[profile.Length - 1]);
            var v = new List<Vector3>(); var tri = new List<int>();
            foreach (var p in pts)
                for (int j = 0; j <= seg; j++)
                {
                    float a = 2f * Mathf.PI * j / seg;
                    v.Add(new Vector3(Mathf.Cos(a) * Mathf.Max(0f, p.x), p.y, Mathf.Sin(a) * Mathf.Max(0f, p.x)));
                }
            for (int i = 0; i < pts.Count - 1; i++)
                for (int j = 0; j < seg; j++)
                {
                    int a = i * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1;
                    tri.Add(a); tri.Add(d); tri.Add(b); tri.Add(a); tri.Add(c); tri.Add(d);
                }
            var m = new Mesh(); m.name = name; m.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
            m.SetVertices(v); m.SetTriangles(tri, 0); m.RecalculateNormals();
            // weld seam normals (j = 0 and j = seg share positions)
            var nr = m.normals;
            for (int i = 0; i < pts.Count; i++) { int a = i * (seg + 1), b = a + seg; var avg = (nr[a] + nr[b]).normalized; nr[a] = avg; nr[b] = avg; }
            m.normals = nr;
            // ensure outward winding: a point on the widest ring should have a normal pointing away from the axis
            int mid = (pts.Count / 2) * (seg + 1);
            if (Vector3.Dot(nr[mid], new Vector3(v[mid].x, 0, v[mid].z)) < 0)
            {
                for (int i = 0; i < tri.Count; i += 3) { int t = tri[i + 1]; tri[i + 1] = tri[i + 2]; tri[i + 2] = t; }
                m.SetTriangles(tri, 0); m.RecalculateNormals();
                nr = m.normals;
                for (int i = 0; i < pts.Count; i++) { int a = i * (seg + 1), b = a + seg; var avg = (nr[a] + nr[b]).normalized; nr[a] = avg; nr[b] = avg; }
                m.normals = nr;
            }
            m.RecalculateBounds();
            AssetDatabase.CreateAsset(m, path);
            return m;
        }

        static Mesh Builtin(string fbx, PrimitiveType type)
        {
            Mesh m = null;
            try { m = Resources.GetBuiltinResource<Mesh>(fbx); } catch { }
            if (m != null) return m;
            var go = GameObject.CreatePrimitive(type);
            m = go.GetComponent<MeshFilter>().sharedMesh;
            UnityEngine.Object.DestroyImmediate(go);
            return m;
        }

        static void EnsureAssets()
        {
            EnsureFolder(RootFolder); EnsureFolder(RootFolder + "/Materials"); EnsureFolder(RootFolder + "/Meshes");
            sphere = SavedMesh("SmoothSphere", MakeSphere);
            capsule = SavedMesh("SmoothCapsule", MakeCapsule);
            star = SavedMesh("PuffyStar", MakeStar);
            heartMesh = SavedMesh("PuffyHeart", MakeHeart);
            cube = Builtin("Cube.fbx", PrimitiveType.Cube);
            cylinder = Builtin("Cylinder.fbx", PrimitiveType.Cylinder);
            mats.Clear();
        }

        static void EnsureFolder(string path)
        {
            if (AssetDatabase.IsValidFolder(path)) return;
            string parent = Path.GetDirectoryName(path).Replace("\\", "/");
            EnsureFolder(parent);
            AssetDatabase.CreateFolder(parent, Path.GetFileName(path));
        }

        // ------------------------------------------------------------------ scene helpers
        static Transform Node(string name, Transform parent, Vector3 pos, Vector3 euler = default)
        {
            var t = new GameObject(name).transform;
            t.SetParent(parent, false);
            t.localPosition = pos; t.localEulerAngles = euler;
            return t;
        }

        static Transform Shape(string name, Transform parent, Mesh mesh, Material mat, Vector3 pos, Vector3 scale, Vector3 euler = default)
        {
            var t = Node(name, parent, pos, euler);
            t.localScale = scale;
            t.gameObject.AddComponent<MeshFilter>().sharedMesh = mesh;
            var r = t.gameObject.AddComponent<MeshRenderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = ShadowCastingMode.On;
            r.receiveShadows = true;
            return t;
        }

        static Transform Heart(string name, Transform parent, Material mat, Vector3 pos, float s, Vector3 euler = default)
        {
            var t = Node(name, parent, pos, euler);
            t.localScale = new Vector3(s, s, s);
            Shape("Shape", t, heartMesh, mat, Vector3.zero, Vector3.one);
            return t;
        }

        static Transform Star(string name, Transform parent, Material mat, Vector3 pos, float s, Vector3 euler = default)
        {
            return Shape(name, parent, star, mat, pos, new Vector3(s, s, s), euler);
        }

        // ------------------------------------------------------------------ rig
        public enum Eye { Open, Big, Half, Happy, Closed, Heart, Star }
        public enum Mouth { Smile, Grin, Laugh, O, Frown, Flat }

        public struct Face
        {
            public Eye l, r; public Mouth mouth; public float brow, browY;
            public bool blush, tears, hearts, sparkles;
        }

        static Face F(Eye l, Eye r, Mouth m, float brow = 0, float browY = 0, bool blush = false, bool tears = false, bool hearts = false, bool sparkles = false)
        {
            return new Face { l = l, r = r, mouth = m, brow = brow, browY = browY, blush = blush, tears = tears, hearts = hearts, sparkles = sparkles };
        }

        static readonly Face Smile = F(Eye.Open, Eye.Open, Mouth.Grin);
        static readonly Face SoftSmile = F(Eye.Open, Eye.Open, Mouth.Smile);
        static readonly Face Grin = F(Eye.Open, Eye.Open, Mouth.Grin);
        static readonly Face Laugh = F(Eye.Happy, Eye.Happy, Mouth.Laugh, blush: true);

        public class Rig
        {
            public Transform root, hips, neck, head, props, chestHeart;
            public Transform[] sh = new Transform[2], el = new Transform[2], hand = new Transform[2], palm = new Transform[2], digit = new Transform[2], leg = new Transform[2];
            public GameObject[] eyeOpen = new GameObject[2], eyeHappy = new GameObject[2], eyeClosed = new GameObject[2], eyeHeart = new GameObject[2], eyeStar = new GameObject[2];
            public Transform[] brow = new Transform[2], cheek = new Transform[2];
            public Transform mouthDark, mouthCover, tongue, smileArc;
            public GameObject tears, hearts, sparkles;
            public GameObject[] fingers = new GameObject[2];

            // index 0 = screen-left side, 1 = screen-right side. Angles are given for the right side and mirrored.
            public void Arm(bool right, float sx, float sy, float sz, float ex, float ey, float ez)
            {
                int i = right ? 1 : 0; float m = right ? 1 : -1;
                sh[i].localEulerAngles = new Vector3(sx, sy * m, sz * m);
                el[i].localEulerAngles = new Vector3(ex, ey * m, ez * m);
            }
            public void Arms(float sx, float sy, float sz, float ex, float ey, float ez) { Arm(false, sx, sy, sz, ex, ey, ez); Arm(true, sx, sy, sz, ex, ey, ez); }
            public void Leg(bool right, float x, float z) { int i = right ? 1 : 0; leg[i].localEulerAngles = new Vector3(x, 0, z * (right ? 1 : -1)); }
            public void Head(float nod, float turn, float tilt) { neck.localEulerAngles = new Vector3(nod, turn, tilt); }
            public void Body(float lean, float twist, float sway) { hips.localEulerAngles = new Vector3(lean, twist, sway); }
            public void Lift(float y) { root.localPosition = new Vector3(0, y, 0); }
            public void Digit(bool right, bool on) { digit[right ? 1 : 0].gameObject.SetActive(on); fingers[right ? 1 : 0].SetActive(!on); }
            public void FlatPalm(bool right) { palm[right ? 1 : 0].localScale = new Vector3(0.38f, 0.4f, 0.2f); }
            public Vector3 Hand(bool right) { return hand[right ? 1 : 0].position; }
            public Vector3 HandMid() { return (hand[0].position + hand[1].position) * 0.5f; }

            public void Reset()
            {
                root.localPosition = Vector3.zero; root.localEulerAngles = Vector3.zero; hips.localScale = Vector3.one; if (hearts != null) hearts.transform.localPosition = Vector3.zero;
                hips.localPosition = new Vector3(0, 0.66f, 0); hips.localEulerAngles = Vector3.zero;
                neck.localEulerAngles = Vector3.zero;
                Arms(2, 0, 22, 4, 0, -2);
                Leg(false, 0, 0); Leg(true, 0, 0);
                for (int i = 0; i < 2; i++) { palm[i].localScale = new Vector3(0.28f, 0.27f, 0.25f); digit[i].gameObject.SetActive(false); fingers[i].SetActive(true); }
                chestHeart.gameObject.SetActive(true);
                while (props.childCount > 0) UnityEngine.Object.DestroyImmediate(props.GetChild(0).gameObject);
                SetFace(Smile);
            }

            public void SetFace(Face f)
            {
                for (int s = 0; s < 2; s++)
                {
                    Eye e = s == 0 ? f.l : f.r;
                    bool open = e == Eye.Open || e == Eye.Big || e == Eye.Half;
                    eyeOpen[s].SetActive(open);
                    eyeOpen[s].transform.localScale = e == Eye.Big ? new Vector3(1.15f, 1.18f, 1f) : e == Eye.Half ? new Vector3(1f, 0.5f, 1f) : Vector3.one;
                    eyeOpen[s].transform.localPosition = e == Eye.Half ? new Vector3(0, -0.04f, 0) : Vector3.zero;
                    eyeHappy[s].SetActive(e == Eye.Happy);
                    eyeClosed[s].SetActive(e == Eye.Closed);
                    eyeHeart[s].SetActive(e == Eye.Heart);
                    eyeStar[s].SetActive(e == Eye.Star);
                                        brow[s].localPosition = new Vector3(0, f.browY, -0.015f);
                    brow[s].localEulerAngles = new Vector3(0, 0, 90f + f.brow * (s == 1 ? 1f : -1f));
                    cheek[s].localScale = f.blush ? new Vector3(0.14f, 0.09f, 0.03f) : new Vector3(0.12f, 0.075f, 0.03f);
                }
                SetMouth(f.mouth);
                tears.SetActive(f.tears); hearts.SetActive(f.hearts); sparkles.SetActive(f.sparkles);
            }

            void Part(Transform t, bool on, Vector3 scale, Vector3 pos, float z)
            {
                t.gameObject.SetActive(on);
                t.localScale = scale; t.localPosition = new Vector3(pos.x, pos.y, z);
            }

            void SetMouth(Mouth m)
            {
                smileArc.gameObject.SetActive(m == Mouth.Smile || m == Mouth.Frown);
                smileArc.localScale = m == Mouth.Frown ? new Vector3(0.8f, -0.8f, 1f) : Vector3.one;
                smileArc.localPosition = m == Mouth.Frown ? new Vector3(0, -0.01f, 0) : Vector3.zero;
                if (m == Mouth.Smile || m == Mouth.Frown)
                {
                    Part(mouthDark, false, Vector3.one * 0.01f, Vector3.zero, -0.01f);
                    Part(mouthCover, false, Vector3.one * 0.01f, Vector3.zero, -0.02f);
                    Part(tongue, false, Vector3.one * 0.01f, Vector3.zero, -0.016f);
                    return;
                }
                switch (m)
                {
                    case Mouth.Smile:
                        Part(mouthDark, true, new Vector3(0.2f, 0.12f, 0.045f), new Vector3(0, -0.005f), -0.01f);
                        Part(mouthCover, true, new Vector3(0.25f, 0.12f, 0.035f), new Vector3(0, 0.03f), -0.02f);
                        Part(tongue, false, Vector3.one * 0.01f, Vector3.zero, -0.02f); break;
                    case Mouth.Grin:
                        Part(mouthDark, true, new Vector3(0.17f, 0.15f, 0.045f), new Vector3(0, -0.015f), -0.01f);
                        Part(mouthCover, true, new Vector3(0.26f, 0.09f, 0.035f), new Vector3(0, 0.045f), -0.02f);
                        Part(tongue, true, new Vector3(0.1f, 0.055f, 0.035f), new Vector3(0, -0.06f), -0.016f); break;
                    case Mouth.Laugh:
                        Part(mouthDark, true, new Vector3(0.32f, 0.26f, 0.045f), new Vector3(0, -0.04f), -0.01f);
                        Part(mouthCover, true, new Vector3(0.48f, 0.14f, 0.035f), new Vector3(0, 0.06f), -0.02f);
                        Part(tongue, true, new Vector3(0.18f, 0.09f, 0.035f), new Vector3(0, -0.12f), -0.016f); break;
                    case Mouth.O:
                        Part(mouthDark, true, new Vector3(0.11f, 0.14f, 0.045f), Vector3.zero, -0.01f);
                        Part(mouthCover, false, Vector3.one * 0.01f, Vector3.zero, -0.03f);
                        Part(tongue, true, new Vector3(0.07f, 0.04f, 0.035f), new Vector3(0, -0.04f), -0.016f); break;
                    case Mouth.Frown:
                        Part(mouthDark, true, new Vector3(0.17f, 0.1f, 0.045f), Vector3.zero, -0.01f);
                        Part(mouthCover, true, new Vector3(0.22f, 0.1f, 0.035f), new Vector3(0, -0.03f), -0.02f);
                        Part(tongue, false, Vector3.one * 0.01f, Vector3.zero, -0.02f); break;
                    default:
                        Part(mouthDark, true, new Vector3(0.08f, 0.022f, 0.05f), Vector3.zero, -0.01f);
                        Part(mouthCover, false, Vector3.one * 0.01f, Vector3.zero, -0.03f);
                        Part(tongue, false, Vector3.one * 0.01f, Vector3.zero, -0.02f); break;
                }
            }
        }

        // Face mask ellipsoid (head-local) used to stick features onto the face surface.
        static readonly Vector3 maskC = new Vector3(0, -0.06f, -0.3f);
        static readonly Vector3 maskR = new Vector3(0.53f, 0.44f, 0.4f);

        static Transform Anchor(string name, Transform parent, float x, float y)
        {
            float dx = (x - maskC.x) / maskR.x, dy = (y - maskC.y) / maskR.y;
            float t = Mathf.Max(0f, 1f - dx * dx - dy * dy);
            var p = new Vector3(x, y, maskC.z - maskR.z * Mathf.Sqrt(t));
            var nrm = new Vector3((p.x - maskC.x) / (maskR.x * maskR.x), (p.y - maskC.y) / (maskR.y * maskR.y), (p.z - maskC.z) / (maskR.z * maskR.z)).normalized;
            var a = Node(name, parent, p);
            a.localRotation = Quaternion.LookRotation(-nrm, Vector3.up); // local +z points into the face, -z out
            return a;
        }

        static Rig BuildMascot()
        {
            var r = new Rig();
            r.root = new GameObject("AbberMascot").transform;
            r.hips = Node("Hips", r.root, new Vector3(0, 0.66f, 0));
            Shape("Body", r.hips, Lathe("EggBody_v1", new[] { new Vector2(0f, -0.06f), new Vector2(0.18f, -0.05f), new Vector2(0.31f, 0.0f), new Vector2(0.39f, 0.09f), new Vector2(0.425f, 0.22f), new Vector2(0.42f, 0.36f), new Vector2(0.38f, 0.49f), new Vector2(0.3f, 0.6f), new Vector2(0.18f, 0.68f), new Vector2(0.07f, 0.72f), new Vector2(0f, 0.73f) }), M("Teal"), new Vector3(0, -0.02f, 0), new Vector3(1f, 1f, 0.88f));
            Shape("Tail", r.hips, sphere, M("Teal"), new Vector3(0, 0.12f, 0.28f), new Vector3(0.12f, 0.14f, 0.12f));
            r.chestHeart = Heart("ChestHeart", r.hips, M("Yellow"), new Vector3(0, 0.4f, -0.36f), 0.2f, new Vector3(-14, 0, 0));
            r.props = Node("Props", r.root, Vector3.zero);

            for (int s = 0; s < 2; s++)
            {
                float sx = s == 0 ? -1f : 1f; string side = s == 0 ? "L" : "R";
                // leg
                var leg = Node("Leg" + side, r.hips, new Vector3(0.175f * sx, 0.04f, 0));
                Shape("Leg", leg, capsule, M("Teal"), new Vector3(0, -0.23f, 0), new Vector3(0.18f, 0.29f, 0.18f));
                var foot = Node("Foot", leg, new Vector3(0.015f * sx, -0.46f, 0), new Vector3(0, -16f * sx, 0));
                foot.localScale = new Vector3(0.95f, 1.1f, 1.05f);
                Shape("Collar", foot, sphere, M("White"), new Vector3(0, 0.1f, 0.0f), new Vector3(0.28f, 0.1f, 0.3f));
                Shape("Shoe", foot, sphere, M("Purple"), new Vector3(0, 0.0f, -0.06f), new Vector3(0.32f, 0.3f, 0.46f));
                Shape("ToeCap", foot, sphere, M("White"), new Vector3(0, -0.045f, -0.2f), new Vector3(0.31f, 0.2f, 0.25f));
                Shape("Sole", foot, sphere, M("White"), new Vector3(0, -0.11f, -0.07f), new Vector3(0.35f, 0.08f, 0.49f));
                Shape("SoleStripe", foot, sphere, M("Purple"), new Vector3(0, -0.145f, -0.07f), new Vector3(0.355f, 0.03f, 0.495f));
                for (int k = 0; k < 3; k++)
                    Shape("Lace" + k, foot, capsule, M("White"), new Vector3(0, 0.1f - 0.03f * k, -0.1f - 0.045f * k), new Vector3(0.03f, 0.08f, 0.03f), new Vector3(-40, 0, 90));
                Shape("Dot", foot, sphere, M("Yellow"), new Vector3(0.158f * sx, 0.0f, 0.02f), new Vector3(0.03f, 0.065f, 0.065f));
                r.leg[s] = leg;
                // arm
                var sh = Node("Shoulder" + side, r.hips, new Vector3(0.31f * sx, 0.47f, 0));
                Shape("ShoulderBall", sh, sphere, M("Teal"), Vector3.zero, new Vector3(0.22f, 0.22f, 0.22f));
                Shape("UpperArm", sh, capsule, M("Teal"), new Vector3(0, -0.1f, 0), new Vector3(0.21f, 0.2f, 0.21f));
                var el = Node("Elbow", sh, new Vector3(0, -0.21f, 0));
                Shape("ElbowBall", el, sphere, M("Teal"), Vector3.zero, new Vector3(0.2f, 0.2f, 0.2f));
                Shape("Forearm", el, capsule, M("Teal"), new Vector3(0, -0.08f, 0), new Vector3(0.19f, 0.18f, 0.19f));
                Shape("Cuff", el, sphere, M("White"), new Vector3(0, -0.23f, 0), new Vector3(0.23f, 0.15f, 0.23f));
                var hand = Node("Hand", el, new Vector3(0, -0.36f, 0), new Vector3(0, 0, -16f * sx));
                hand.localScale = Vector3.one * 1.12f;
                r.palm[s] = Shape("Palm", hand, sphere, M("White"), new Vector3(0, -0.02f, 0), new Vector3(0.28f, 0.27f, 0.25f));
                var fing = Node("Fingers", hand, Vector3.zero);
                for (int f = 0; f < 3; f++)
                    Shape("Finger" + f, fing, capsule, M("White"), new Vector3(0.066f * (f - 1), -0.15f + 0.012f * Mathf.Abs(f - 1), -0.03f), new Vector3(0.094f, 0.075f, 0.094f), new Vector3(-10f, 0, -3f * (f - 1)));
                Shape("Thumb", fing, capsule, M("White"), new Vector3(-0.112f * sx, -0.045f, -0.065f), new Vector3(0.09f, 0.065f, 0.09f), new Vector3(-20f, 0, 32f * sx));
                r.fingers[s] = fing.gameObject;
                r.digit[s] = Shape("Digit", hand, capsule, M("White"), new Vector3(0, -0.12f, -0.02f), new Vector3(0.065f, 0.07f, 0.065f));
                r.sh[s] = sh; r.el[s] = el; r.hand[s] = hand;
            }

            r.neck = Node("Neck", r.hips, new Vector3(0, 0.62f, 0));
            var head = r.head = Node("Head", r.neck, new Vector3(0, 0.62f, 0));
            head.localScale = Vector3.one * 1.24f;
            Shape("Skull", head, sphere, M("Teal"), Vector3.zero, new Vector3(1.2f, 1.15f, 1.18f));
            foreach (var d in new[] { new Vector3(-0.3f, 0.36f, 0.06f), new Vector3(-0.16f, 0.43f, 0.055f), new Vector3(-0.4f, 0.24f, 0.042f), new Vector3(0.3f, 0.38f, 0.035f) })
            {
                var rad = new Vector3(0.585f, 0.56f, 0.575f);
                float zz = -rad.z * Mathf.Sqrt(Mathf.Max(0f, 1f - (d.x / rad.x) * (d.x / rad.x) - (d.y / rad.y) * (d.y / rad.y)));
                var pnt = new Vector3(d.x, d.y, zz);
                var nn = new Vector3(pnt.x / (rad.x * rad.x), pnt.y / (rad.y * rad.y), pnt.z / (rad.z * rad.z)).normalized;
                var spot = Shape("Spot", head, sphere, M("TealDark"), pnt, new Vector3(d.z * 2f, d.z * 1.6f, 0.025f));
                spot.localRotation = Quaternion.LookRotation(-nn, Vector3.up);
            }
            Shape("FaceMask", head, sphere, M("Face"), maskC, maskR * 2f);

            // ears
            for (int s = 0; s < 2; s++)
            {
                float sx = s == 0 ? -1f : 1f;
                var earN = Node("EarPivot", head, new Vector3(0.6f * sx, -0.02f, 0.06f), new Vector3(0, -28f * sx, 0));
                Shape("Ear", earN, sphere, M("Teal"), Vector3.zero, new Vector3(0.42f, 0.44f, 0.22f));
                Shape("EarInner", earN, sphere, M("Lilac"), new Vector3(0.02f * sx, -0.005f, -0.082f), new Vector3(0.27f, 0.3f, 0.07f));
            }
            // tuft
            // teardrop sprout standing on the head, tip curled, one half yellow
            var sp = new[] { new Vector3(0f, 0.5f, 0.02f), new Vector3(-0.01f, 0.58f, 0.02f), new Vector3(0f, 0.66f, 0.015f), new Vector3(0.05f, 0.73f, 0.01f), new Vector3(0.12f, 0.765f, 0.005f), new Vector3(0.19f, 0.755f, 0f), new Vector3(0.245f, 0.715f, 0f), new Vector3(0.27f, 0.655f, 0f), new Vector3(0.265f, 0.61f, 0f) };
            var sr = new[] { 0.08f, 0.13f, 0.145f, 0.12f, 0.08f, 0.055f, 0.035f, 0.018f, 0.005f };
            Shape("Sprout", head, Tube("Sprout_v4", sp, sr), M("Teal"), Vector3.zero, Vector3.one);
            Shape("SproutYellow", head, Tube("SproutYellow_v8", new[] { sp[0], sp[1], sp[2], sp[3], sp[4] }, new[] { 0.08f, 0.13f, 0.145f, 0.12f, 0.06f }, 0.006f, new Vector3(0.6f, -0.05f, -0.8f).normalized * 1.6f), M("Yellow"), Vector3.zero, Vector3.one);

            // eyes
            for (int s = 0; s < 2; s++)
            {
                float sx = s == 0 ? -1f : 1f;
                var a = Anchor(s == 0 ? "EyeL" : "EyeR", head, 0.215f * sx, -0.01f);
                a.localScale = new Vector3(1.18f, 1.18f, 1f);
                var open = Node("Open", a, Vector3.zero);
                Shape("Sclera", open, sphere, M("Sclera"), new Vector3(0, -0.004f, -0.006f), new Vector3(0.17f, 0.24f, 0.05f));
                Shape("Ring", open, sphere, M("IrisDark"), new Vector3(0, -0.004f, -0.016f), new Vector3(0.19f, 0.27f, 0.05f));
                Shape("Glow", open, sphere, M("Iris"), new Vector3(0, -0.055f, -0.024f), new Vector3(0.155f, 0.15f, 0.045f));
                Shape("Pupil", open, sphere, M("Navy"), new Vector3(0, 0.025f, -0.028f), new Vector3(0.11f, 0.13f, 0.04f));
                Shape("Shine", open, sphere, M("Highlight"), new Vector3(0.03f, 0.05f, -0.042f), new Vector3(0.085f, 0.09f, 0.03f));
                Shape("Shine2", open, sphere, M("Highlight"), new Vector3(-0.035f, -0.07f, -0.04f), new Vector3(0.035f, 0.03f, 0.02f));
                Shape("Shine3", open, sphere, M("Highlight"), new Vector3(0.03f, -0.085f, -0.04f), new Vector3(0.022f, 0.02f, 0.02f));
                for (int k = 0; k <= 40; k++)
                {
                    float u = k / 40f;
                    float ang = Mathf.Lerp(18f, 165f, u) * Mathf.Deg2Rad;
                    float th = 0.012f + 0.014f * Mathf.Sin(u * Mathf.PI);
                    Shape("Lid" + k, open, sphere, M("Navy"), new Vector3(0.102f * Mathf.Cos(ang), -0.004f + 0.142f * Mathf.Sin(ang), -0.02f), new Vector3(th, th, 0.02f));
                }
                for (int k = 0; k <= -1; k++)
                {
                    float ang = Mathf.Lerp(55f, 135f, k / 16f) * Mathf.Deg2Rad;
                    Shape("Crease" + k, open, sphere, M("Brow"), new Vector3(0.1f * Mathf.Cos(ang), 0.178f * Mathf.Sin(ang), -0.012f), new Vector3(0.009f, 0.009f, 0.012f));
                }
                r.eyeOpen[s] = open.gameObject;

                var happy = Node("Happy", a, Vector3.zero);
                Shape("A", happy, capsule, M("Navy"), new Vector3(-0.045f, 0.01f, -0.02f), new Vector3(0.035f, 0.065f, 0.03f), new Vector3(0, 0, -50));
                Shape("B", happy, capsule, M("Navy"), new Vector3(0.045f, 0.01f, -0.02f), new Vector3(0.035f, 0.065f, 0.03f), new Vector3(0, 0, 50));
                r.eyeHappy[s] = happy.gameObject;

                var closed = Node("Closed", a, Vector3.zero);
                Shape("A", closed, capsule, M("Navy"), new Vector3(-0.045f, -0.02f, -0.02f), new Vector3(0.035f, 0.065f, 0.03f), new Vector3(0, 0, 50));
                Shape("B", closed, capsule, M("Navy"), new Vector3(0.045f, -0.02f, -0.02f), new Vector3(0.035f, 0.065f, 0.03f), new Vector3(0, 0, -50));
                r.eyeClosed[s] = closed.gameObject;

                r.eyeHeart[s] = Heart("HeartEye", a, M("Pink"), new Vector3(0, 0, -0.025f), 0.27f).gameObject;
                r.eyeStar[s] = Star("StarEye", a, M("Yellow"), new Vector3(0, 0, -0.025f), 0.3f).gameObject;

                var b = Anchor(s == 0 ? "BrowL" : "BrowR", head, 0.22f * sx, 0.245f);
                r.brow[s] = Node("Brow", b, new Vector3(0, 0, -0.012f), new Vector3(0, 0, 90));
                for (int k = 0; k <= 24; k++)
                {
                    float u = k / 24f;
                    float th = 0.011f + 0.012f * Mathf.Sin(u * Mathf.PI);
                    Shape("B" + k, r.brow[s], sphere, M("Brow"), new Vector3(0.026f * Mathf.Sin(u * Mathf.PI), Mathf.Lerp(-0.07f, 0.07f, u), 0f), new Vector3(th, th, 0.018f));
                }

                var c = Anchor(s == 0 ? "CheekL" : "CheekR", head, 0.37f * sx, -0.19f);
                r.cheek[s] = Shape("Blush", c, sphere, M("Yellow"), new Vector3(0, 0, -0.01f), new Vector3(0.12f, 0.065f, 0.04f));
            }

            var mouth = Anchor("Mouth", head, 0f, -0.195f);
            var nose = Anchor("Nose", head, 0f, -0.18f);
            Shape("NoseBump", nose, sphere, M("Face"), new Vector3(0, 0, 0.02f), new Vector3(0.001f, 0.001f, 0.001f));
            r.mouthDark = Shape("Inside", mouth, sphere, M("Mouth"), Vector3.zero, Vector3.one * 0.1f);
            r.tongue = Shape("Tongue", mouth, sphere, M("Tongue"), Vector3.zero, Vector3.one * 0.05f);
            r.mouthCover = Shape("Lip", mouth, sphere, M("Face"), Vector3.zero, Vector3.one * 0.1f);
            r.smileArc = Node("SmileArc", mouth, Vector3.zero);
            for (int k = 0; k <= 16; k++)
            {
                float ang = Mathf.Lerp(205f, 335f, k / 16f) * Mathf.Deg2Rad;
                Shape("B" + k, r.smileArc, sphere, M("Mouth"), new Vector3(0.075f * Mathf.Cos(ang), 0.05f + 0.06f * Mathf.Sin(ang), -0.01f), new Vector3(0.018f, 0.018f, 0.015f));
            }

            // FX
            var tears = Node("Tears", head, Vector3.zero);
            for (int s = 0; s < 2; s++)
            {
                float sx = s == 0 ? -1f : 1f;
                var t1 = Anchor("Tear1", tears, 0.24f * sx, -0.22f);
                Shape("Drop", t1, sphere, M("Tear"), new Vector3(0, 0, -0.02f), new Vector3(0.06f, 0.085f, 0.05f));
                var t2 = Anchor("Tear2", tears, 0.27f * sx, -0.32f);
                Shape("Drop", t2, sphere, M("Tear"), new Vector3(0, 0, -0.02f), new Vector3(0.05f, 0.07f, 0.04f));
            }
            r.tears = tears.gameObject;

            var hearts = Node("Hearts", head, Vector3.zero);
            Heart("H1", hearts, M("Pink"), new Vector3(0.66f, 0.42f, -0.35f), 0.2f, new Vector3(0, 0, -15));
            Heart("H2", hearts, M("Pink"), new Vector3(-0.68f, 0.28f, -0.3f), 0.15f, new Vector3(0, 0, 15));
            Heart("H3", hearts, M("Red"), new Vector3(0.48f, 0.78f, -0.2f), 0.12f, new Vector3(0, 0, -5));
            r.hearts = hearts.gameObject;

            var sparkles = Node("Sparkles", head, Vector3.zero);
            Star("S1", sparkles, M("Yellow"), new Vector3(0.7f, 0.55f, -0.3f), 0.17f, new Vector3(0, 0, 10));
            Star("S2", sparkles, M("Yellow"), new Vector3(-0.72f, 0.6f, -0.3f), 0.13f, new Vector3(0, 0, -12));
            Star("S3", sparkles, M("Yellow"), new Vector3(0.45f, 0.86f, -0.2f), 0.09f);
            r.sparkles = sparkles.gameObject;

            foreach (var rend in head.GetComponentsInChildren<Renderer>(true))
            {
                string nm = rend.gameObject.name;
                if (nm != "Skull" && nm != "FaceMask" && nm != "Ear" && nm != "EarInner" && nm != "Sprout" && nm != "SproutYellow")
                    rend.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            }

            var gs = new GameObject("GroundShadow");
            gs.transform.SetParent(null, false);
            gs.transform.localPosition = new Vector3(0, 0.05f, 0);
            gs.transform.localRotation = Quaternion.Euler(90, 0, 0);
            gs.transform.localScale = new Vector3(1.45f, 0.95f, 1f);
            var qd = GameObject.CreatePrimitive(PrimitiveType.Quad);
            gs.AddComponent<MeshFilter>().sharedMesh = qd.GetComponent<MeshFilter>().sharedMesh;
            UnityEngine.Object.DestroyImmediate(qd);
            var gr = gs.AddComponent<MeshRenderer>();
            gr.sharedMaterial = ShadowMat();
            gr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off; gr.receiveShadows = false;

            r.Reset();
            return r;
        }

        // ------------------------------------------------------------------ props (world space, parented to rig.props)
        static Transform PropRoot(Rig r, string name, Vector3 worldPos, float tiltZ = 0)
        {
            var t = new GameObject(name).transform;
            t.SetParent(r.props, true);
            t.position = worldPos; t.rotation = Quaternion.Euler(0, 0, tiltZ);
            return t;
        }

        static void Trophy(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Trophy", at, -8);
            Shape("Base", t, cube, M("GoldDark"), new Vector3(0, -0.02f, 0), new Vector3(0.22f, 0.07f, 0.16f));
            Shape("Stem", t, cylinder, M("Gold"), new Vector3(0, 0.07f, 0), new Vector3(0.06f, 0.06f, 0.06f));
            Shape("Cup", t, sphere, M("Gold"), new Vector3(0, 0.25f, 0), new Vector3(0.3f, 0.28f, 0.3f));
            Shape("Rim", t, cylinder, M("Gold"), new Vector3(0, 0.37f, 0), new Vector3(0.31f, 0.015f, 0.31f));
            Shape("HandleL", t, capsule, M("Gold"), new Vector3(-0.17f, 0.27f, 0), new Vector3(0.05f, 0.08f, 0.05f), new Vector3(0, 0, -20));
            Shape("HandleR", t, capsule, M("Gold"), new Vector3(0.17f, 0.27f, 0), new Vector3(0.05f, 0.08f, 0.05f), new Vector3(0, 0, 20));
            Star("Star", t, M("Yellow"), new Vector3(0, 0.25f, -0.15f), 0.12f);
        }

        static void Gift(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Gift", at);
            Shape("Box", t, cube, M("Pink"), Vector3.zero, new Vector3(0.36f, 0.3f, 0.3f));
            Shape("Lid", t, cube, M("Red"), new Vector3(0, 0.17f, 0), new Vector3(0.4f, 0.08f, 0.34f));
            Shape("RibbonV", t, cube, M("Yellow"), new Vector3(0, 0.02f, 0), new Vector3(0.08f, 0.35f, 0.35f));
            Shape("RibbonH", t, cube, M("Yellow"), new Vector3(0, 0.02f, 0), new Vector3(0.41f, 0.35f, 0.08f));
            Shape("BowL", t, sphere, M("Yellow"), new Vector3(-0.07f, 0.25f, -0.02f), new Vector3(0.13f, 0.09f, 0.08f), new Vector3(0, 0, 25));
            Shape("BowR", t, sphere, M("Yellow"), new Vector3(0.07f, 0.25f, -0.02f), new Vector3(0.13f, 0.09f, 0.08f), new Vector3(0, 0, -25));
        }

        static void Balloons(Rig r, Vector3 hand)
        {
            var t = PropRoot(r, "Balloons", hand);
            var tops = new[] { new Vector3(-0.15f, 0.85f, 0.05f), new Vector3(0.18f, 0.95f, 0.1f), new Vector3(0.38f, 0.7f, 0.05f) };
            var cols = new[] { "Pink", "Yellow", "Blue" };
            for (int i = 0; i < 3; i++)
            {
                var b = tops[i];
                Shape("Balloon" + i, t, sphere, M(cols[i]), b, new Vector3(0.3f, 0.36f, 0.3f));
                Shape("Knot" + i, t, sphere, M(cols[i]), b + new Vector3(0, -0.19f, 0), new Vector3(0.05f, 0.04f, 0.05f));
                var start = Vector3.zero; var end = b + new Vector3(0, -0.2f, 0);
                var mid = (start + end) * 0.5f; float len = (end - start).magnitude;
                var s = Shape("String" + i, t, cylinder, M("Dark"), mid, new Vector3(0.008f, len * 0.5f, 0.008f));
                s.localRotation = Quaternion.FromToRotation(Vector3.up, (end - start).normalized);
            }
        }

        static void Book(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Book", at);
            t.rotation = Quaternion.Euler(-15, 0, 0);
            Shape("CoverL", t, cube, M("Blue"), new Vector3(-0.11f, 0, 0.02f), new Vector3(0.22f, 0.32f, 0.03f), new Vector3(0, 18, 0));
            Shape("CoverR", t, cube, M("Blue"), new Vector3(0.11f, 0, 0.02f), new Vector3(0.22f, 0.32f, 0.03f), new Vector3(0, -18, 0));
            Shape("Pages", t, cube, M("Paper"), new Vector3(0, 0.0f, 0.05f), new Vector3(0.4f, 0.29f, 0.05f));
            Shape("Spine", t, cylinder, M("Yellow"), new Vector3(0, 0, 0.0f), new Vector3(0.04f, 0.16f, 0.04f));
            Star("Star", t, M("Yellow"), new Vector3(0.12f, 0.02f, -0.03f), 0.09f, new Vector3(0, -18, 0));
        }

        static void Flag(Rig r, Vector3 hand)
        {
            var t = PropRoot(r, "Flag", hand, -10);
            Shape("Pole", t, cylinder, M("White"), new Vector3(0, 0.3f, 0), new Vector3(0.035f, 0.45f, 0.035f));
            Shape("Ball", t, sphere, M("Gold"), new Vector3(0, 0.77f, 0), new Vector3(0.07f, 0.07f, 0.07f));
            Shape("Cloth", t, cube, M("Yellow"), new Vector3(0.2f, 0.6f, 0), new Vector3(0.38f, 0.25f, 0.02f), new Vector3(0, 0, -4));
            Star("Star", t, M("Teal"), new Vector3(0.2f, 0.6f, -0.02f), 0.13f);
        }

        static void Medal(Rig r)
        {
            r.chestHeart.gameObject.SetActive(false);
            var t = new GameObject("Medal").transform; t.SetParent(r.props, false);
            t.position = r.hips.TransformPoint(new Vector3(0, 0.42f, -0.33f)); t.rotation = r.hips.rotation;
            Shape("RibbonL", t, cube, M("Blue"), new Vector3(-0.07f, 0.17f, 0.02f), new Vector3(0.07f, 0.3f, 0.02f), new Vector3(0, 0, -22));
            Shape("RibbonR", t, cube, M("Red"), new Vector3(0.07f, 0.17f, 0.02f), new Vector3(0.07f, 0.3f, 0.02f), new Vector3(0, 0, 22));
            Shape("Disc", t, cylinder, M("Gold"), new Vector3(0, -0.02f, -0.01f), new Vector3(0.2f, 0.015f, 0.2f), new Vector3(90, 0, 0));
            Star("Star", t, M("Yellow"), new Vector3(0, -0.02f, -0.035f), 0.12f);
        }

        static void StarProp(Rig r, Vector3 hand)
        {
            var t = PropRoot(r, "BigStar", hand + new Vector3(0.05f, 0.22f, -0.25f), -10);
            Star("Star", t, M("Gold"), Vector3.zero, 0.42f);
        }

        static void HeartProp(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "BigHeart", at);
            Heart("Heart", t, M("Red"), Vector3.zero, 0.38f);
        }

        static void CameraProp(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Camera", at);
            Shape("Body", t, cube, M("Dark"), Vector3.zero, new Vector3(0.38f, 0.24f, 0.14f));
            Shape("Lens", t, cylinder, M("Navy"), new Vector3(0, 0, -0.1f), new Vector3(0.15f, 0.04f, 0.15f), new Vector3(90, 0, 0));
            Shape("Glass", t, sphere, M("Glass"), new Vector3(0, 0, -0.14f), new Vector3(0.1f, 0.1f, 0.03f));
            Shape("Flash", t, cube, M("Paper"), new Vector3(0.12f, 0.08f, -0.075f), new Vector3(0.07f, 0.04f, 0.02f));
            Shape("Button", t, cylinder, M("Red"), new Vector3(-0.12f, 0.13f, 0), new Vector3(0.06f, 0.02f, 0.06f));
        }

        static Vector3 Front(Rig r, float forward = 0.18f) { return r.HandMid() + new Vector3(0, 0.02f, -forward); }
        static Vector3 HeadPt(Rig r, float x, float y, float z = -0.2f) { return r.head.TransformPoint(new Vector3(x, y, z)); }

        // ------------------------------------------------------------------ fx (world space props around the head)
        static void Seg(Transform t, string n, Material m, Vector3 a, Vector3 b, float rad)
        {
            var mid = (a + b) * 0.5f; float len = (b - a).magnitude;
            var s = Shape(n, t, capsule, m, mid, new Vector3(rad * 2f, len * 0.5f + rad, rad * 2f));
            s.localRotation = Quaternion.FromToRotation(Vector3.up, (b - a).normalized);
        }
        static void Zzz(Rig r)
        {
            var t = PropRoot(r, "Zzz", HeadPt(r, 0.5f, 0.66f)); t.localScale = Vector3.one * 0.6f;
            float[] sz = { 0.11f, 0.15f, 0.2f }; Vector3[] at = { new Vector3(-0.12f, -0.12f, 0), new Vector3(0.05f, 0.06f, 0), new Vector3(0.26f, 0.28f, 0) };
            for (int i = 0; i < 3; i++)
            {
                float s = sz[i]; var o = at[i]; float w = s * 0.13f;
                Seg(t, "Zt" + i, M("Purple"), o + new Vector3(-s, s, 0), o + new Vector3(s, s, 0), w);
                Seg(t, "Zd" + i, M("Purple"), o + new Vector3(s, s, 0), o + new Vector3(-s, -s, 0), w);
                Seg(t, "Zb" + i, M("Purple"), o + new Vector3(-s, -s, 0), o + new Vector3(s, -s, 0), w);
            }
        }
        static void Exclaim(Rig r, bool left = false)
        {
            float sx = left ? -1f : 1f;
            var t = PropRoot(r, "Exclaim", HeadPt(r, 0.62f * sx, 0.62f));
            for (int i = 0; i < 3; i++)
            {
                float a = (35f + 32f * i) * Mathf.Deg2Rad;
                var d = new Vector3(Mathf.Cos(a) * sx, Mathf.Sin(a), 0);
                Seg(t, "L" + i, M("Yellow"), d * 0.1f, d * (i == 1 ? 0.3f : 0.24f), 0.035f);
            }
        }
        static void AngerMark(Rig r)
        {
            var t = PropRoot(r, "Anger", HeadPt(r, 0.62f, 0.62f));
            for (int i = 0; i < 4; i++)
            {
                float a = (45f + 90f * i) * Mathf.Deg2Rad; var d = new Vector3(Mathf.Cos(a), Mathf.Sin(a), 0); var p = new Vector3(-d.y, d.x, 0);
                Seg(t, "A" + i, M("Red"), d * 0.06f + p * 0.07f, d * 0.16f, 0.032f);
                Seg(t, "B" + i, M("Red"), d * 0.06f - p * 0.07f, d * 0.16f, 0.032f);
            }
        }
        static void Steam(Rig r)
        {
            var t = PropRoot(r, "Steam", HeadPt(r, 0.75f, 0.7f));
            Shape("P0", t, sphere, M("Lilac"), Vector3.zero, Vector3.one * 0.2f);
            Shape("P1", t, sphere, M("Lilac"), new Vector3(0.14f, 0.05f, 0), Vector3.one * 0.24f);
            Shape("P2", t, sphere, M("Lilac"), new Vector3(0.28f, 0f, 0), Vector3.one * 0.19f);
            Shape("P3", t, sphere, M("Lilac"), new Vector3(0.14f, -0.07f, 0), Vector3.one * 0.18f);
        }
        static void Question(Rig r)
        {
            var t = PropRoot(r, "Question", HeadPt(r, 0.68f, 0.75f));
            var q = new[] { new Vector3(-0.1f, 0.12f, 0), new Vector3(-0.06f, 0.21f, 0), new Vector3(0.04f, 0.23f, 0), new Vector3(0.1f, 0.15f, 0), new Vector3(0.04f, 0.06f, 0), new Vector3(0f, 0.0f, 0), new Vector3(0f, -0.06f, 0) };
            Shape("Curve", t, Tube("QuestionCurve_v1", q, new[] { 0.035f, 0.035f, 0.035f, 0.035f, 0.035f, 0.035f, 0.034f }), M("Purple"), Vector3.zero, Vector3.one);
            Shape("Dot", t, sphere, M("Purple"), new Vector3(0, -0.15f, 0), Vector3.one * 0.075f);
        }
        static void Bulb(Rig r)
        {
            var t = PropRoot(r, "Bulb", HeadPt(r, 0.68f, 0.72f));
            Shape("Glass", t, sphere, M("Gold"), new Vector3(0, 0.05f, 0), new Vector3(0.22f, 0.24f, 0.22f));
            Shape("Neck", t, cylinder, M("White"), new Vector3(0, -0.1f, 0), new Vector3(0.1f, 0.05f, 0.1f));
            Shape("Base", t, cylinder, M("Dark"), new Vector3(0, -0.15f, 0), new Vector3(0.08f, 0.025f, 0.08f));
            for (int i = 0; i < 5; i++)
            {
                float a = (20f + 35f * i) * Mathf.Deg2Rad; var d = new Vector3(Mathf.Cos(a), Mathf.Sin(a), 0);
                Seg(t, "Ray" + i, M("Yellow"), new Vector3(0, 0.05f, 0) + d * 0.17f, new Vector3(0, 0.05f, 0) + d * 0.25f, 0.02f);
            }
        }
        static void Wind(Rig r)
        {
            var t = PropRoot(r, "Wind", HeadPt(r, 0.5f, -0.2f, -0.3f));
            for (int i = 0; i < 2; i++)
            {
                float y = i * 0.12f; float L = i == 0 ? 0.3f : 0.22f;
                var w = new[] { new Vector3(0, y, 0), new Vector3(L * 0.4f, y + 0.02f, 0), new Vector3(L * 0.75f, y - 0.01f, 0), new Vector3(L, y + 0.03f, 0), new Vector3(L * 1.05f, y + 0.07f, 0) };
                Shape("W" + i, t, Tube("WindLine_v1_" + i, w, new[] { 0.016f, 0.016f, 0.016f, 0.016f, 0.012f }), M("Tear"), Vector3.zero, Vector3.one);
            }
        }
        static void Confetti(Rig r, float spread = 1f)
        {
            var t = PropRoot(r, "Confetti", r.head.position + new Vector3(0, 0.1f, -0.6f));
            string[] cols = { "Pink", "Yellow", "Purple", "Blue", "Red", "Teal" };
            var rnd = new System.Random(7);
            for (int i = 0; i < 18; i++)
            {
                float a = (float)rnd.NextDouble() * Mathf.PI * 2f; float d = (0.9f + (float)rnd.NextDouble() * 0.6f) * spread;
                var p = new Vector3(Mathf.Cos(a) * d * 1.05f, Mathf.Sin(a) * d * 0.85f + 0.15f, 0);
                if (Mathf.Abs(p.x) < 0.75f && p.y < 0.6f && p.y > -0.9f) p.x = Mathf.Sign(p.x + 0.001f) * 0.85f;
                Shape("C" + i, t, i % 3 == 0 ? sphere : cube, M(cols[i % cols.Length]), p, i % 3 == 0 ? Vector3.one * 0.07f : new Vector3(0.1f, 0.05f, 0.02f), new Vector3(0, 0, (float)rnd.NextDouble() * 180f));
            }
        }
        static void FloatHearts(Rig r)
        {
            var t = PropRoot(r, "FloatHearts", HeadPt(r, 0.6f, 0.45f));
            Heart("H1", t, M("Pink"), Vector3.zero, 0.15f, new Vector3(0, 0, -12));
            Heart("H2", t, M("Pink"), new Vector3(0.12f, 0.2f, 0), 0.11f, new Vector3(0, 0, 10));
        }

        // ------------------------------------------------------------------ extra props
        static void ThumbUp(Rig r, bool right)
        {
            r.fingers[right ? 1 : 0].SetActive(false);
            var h = r.palm[right ? 1 : 0].position;
            var t = PropRoot(r, "ThumbUp", h + new Vector3(0, 0.13f, -0.07f));
            Shape("Thumb", t, capsule, M("White"), new Vector3(0, 0.05f, 0), new Vector3(0.11f, 0.1f, 0.11f));
        }
        static void Crown(Rig r)
        {
            var t = new GameObject("Crown").transform; t.SetParent(r.props, false);
            t.position = r.head.TransformPoint(new Vector3(-0.15f, 0.62f, 0.0f)); t.rotation = r.head.rotation * Quaternion.Euler(0, 0, 12);
            Shape("Band", t, cylinder, M("Gold"), Vector3.zero, new Vector3(0.42f, 0.07f, 0.42f));
            for (int i = 0; i < 5; i++)
            {
                float a = i / 5f * Mathf.PI * 2f; var p = new Vector3(Mathf.Cos(a) * 0.19f, 0.12f, Mathf.Sin(a) * 0.19f);
                Shape("Spike" + i, t, capsule, M("Gold"), p, new Vector3(0.07f, 0.09f, 0.07f));
                Shape("Gem" + i, t, sphere, M(i % 2 == 0 ? "Pink" : "Blue"), p + new Vector3(0, 0.11f, 0), Vector3.one * 0.06f);
            }
        }
        static void Fist(Rig r, bool right) { r.fingers[right ? 1 : 0].SetActive(false); }
        static void Backpack(Rig r)
        {
            var t = new GameObject("Backpack").transform; t.SetParent(r.props, false);
            t.position = r.hips.TransformPoint(new Vector3(0, 0.35f, 0.32f)); t.rotation = r.hips.rotation;
            Shape("Bag", t, sphere, M("Purple"), new Vector3(0, 0, 0.05f), new Vector3(0.62f, 0.66f, 0.38f));
            Shape("Pocket", t, sphere, M("Lilac"), new Vector3(0, -0.12f, 0.2f), new Vector3(0.38f, 0.28f, 0.14f));
            Shape("Flap", t, sphere, M("Purple"), new Vector3(0, 0.22f, 0.08f), new Vector3(0.6f, 0.26f, 0.38f));
            for (int s = 0; s < 2; s++)
            {
                float sx = s == 0 ? -1f : 1f;
                Shape("Strap" + s, t, capsule, M("Purple"), new Vector3(0.2f * sx, 0.02f, -0.36f), new Vector3(0.07f, 0.24f, 0.04f), new Vector3(-8, 0, 0));
            }
        }
        static void Controller(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Controller", at);
            Shape("Body", t, capsule, M("Purple"), Vector3.zero, new Vector3(0.18f, 0.2f, 0.12f), new Vector3(0, 0, 90));
            Shape("GripL", t, sphere, M("Purple"), new Vector3(-0.15f, -0.05f, 0), new Vector3(0.14f, 0.16f, 0.12f));
            Shape("GripR", t, sphere, M("Purple"), new Vector3(0.15f, -0.05f, 0), new Vector3(0.14f, 0.16f, 0.12f));
            Shape("DpadH", t, cube, M("Dark"), new Vector3(-0.1f, 0.01f, -0.06f), new Vector3(0.07f, 0.022f, 0.02f));
            Shape("DpadV", t, cube, M("Dark"), new Vector3(-0.1f, 0.01f, -0.06f), new Vector3(0.022f, 0.07f, 0.02f));
            Shape("B1", t, sphere, M("Yellow"), new Vector3(0.09f, 0.03f, -0.06f), Vector3.one * 0.035f);
            Shape("B2", t, sphere, M("Pink"), new Vector3(0.13f, -0.005f, -0.06f), Vector3.one * 0.035f);
        }
        static void KeyProp(Rig r, Vector3 hand)
        {
            var t = PropRoot(r, "Key", hand + new Vector3(0.04f, 0.22f, -0.12f), -25);
            var ring = new List<Vector3>(); for (int i = 0; i <= 16; i++) { float a = i / 16f * Mathf.PI * 2f; ring.Add(new Vector3(Mathf.Cos(a) * 0.12f, 0.18f + Mathf.Sin(a) * 0.12f, 0)); }
            var rr = new float[ring.Count]; for (int i = 0; i < rr.Length; i++) rr[i] = 0.035f;
            Shape("Ring", t, Tube("KeyRing_v1", ring.ToArray(), rr), M("Gold"), Vector3.zero, Vector3.one);
            Shape("Shaft", t, capsule, M("Gold"), new Vector3(0, -0.06f, 0), new Vector3(0.06f, 0.15f, 0.06f));
            Shape("Tooth1", t, cube, M("Gold"), new Vector3(0.05f, -0.15f, 0), new Vector3(0.08f, 0.035f, 0.04f));
            Shape("Tooth2", t, cube, M("Gold"), new Vector3(0.04f, -0.08f, 0), new Vector3(0.06f, 0.03f, 0.04f));
            Star("Sp", t, M("Yellow"), new Vector3(0.22f, 0.3f, 0), 0.07f);
        }
        static void CloudProp(Rig r, Vector3 at, float s = 1f)
        {
            var t = PropRoot(r, "Cloud", at);
            Vector3[] p = { new Vector3(-0.55f, 0, 0), new Vector3(-0.25f, 0.12f, 0), new Vector3(0.1f, 0.15f, 0), new Vector3(0.45f, 0.08f, 0), new Vector3(0.7f, -0.02f, 0), new Vector3(0.05f, -0.08f, -0.1f), new Vector3(-0.4f, -0.08f, -0.1f), new Vector3(0.45f, -0.08f, -0.1f) };
            float[] sz = { 0.42f, 0.55f, 0.6f, 0.5f, 0.38f, 0.5f, 0.4f, 0.42f };
            for (int i = 0; i < p.Length; i++) Shape("Puff" + i, t, sphere, M("Paper"), p[i] * s, new Vector3(sz[i], sz[i] * 0.75f, sz[i] * 0.8f) * s);
        }
        static void MoonProp(Rig r, Vector3 at, float sc = 1f)
        {
            var t = PropRoot(r, "Moon", at); t.localScale = Vector3.one * sc;
            var pts = new List<Vector3>(); var rad = new List<float>();
            for (int i = 0; i <= 12; i++) { float u = i / 12f; float a = Mathf.Lerp(-110f, 110f, u) * Mathf.Deg2Rad; pts.Add(new Vector3(Mathf.Sin(a) * 0.55f + 0.1f, -Mathf.Cos(a) * 0.55f + 0.55f, 0)); rad.Add(0.02f + 0.17f * Mathf.Sin(u * Mathf.PI)); }
            Shape("Crescent", t, Tube("Moon_v1", pts.ToArray(), rad.ToArray()), M("Gold"), Vector3.zero, Vector3.one, new Vector3(0, 0, -90));
            Star("S1", t, M("Yellow"), new Vector3(0.75f, 0.9f, 0), 0.1f); Star("S2", t, M("Yellow"), new Vector3(-0.7f, 0.6f, 0), 0.08f);
        }
        static void Blanket(Rig r)
        {
            var t = new GameObject("Blanket").transform; t.SetParent(r.props, false);
            t.position = r.hips.TransformPoint(new Vector3(0, 0.15f, -0.05f)); t.rotation = r.hips.rotation;
            Shape("Sheet", t, sphere, M("Purple"), Vector3.zero, new Vector3(1.0f, 1.25f, 0.9f));
            Star("St1", t, M("Yellow"), new Vector3(0.15f, 0.2f, -0.45f), 0.09f); Star("St2", t, M("Yellow"), new Vector3(-0.2f, -0.2f, -0.43f), 0.07f);
        }
        static void Clock(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Clock", at);
            Shape("Body", t, cylinder, M("Purple"), Vector3.zero, new Vector3(0.24f, 0.05f, 0.24f), new Vector3(90, 0, 0));
            Shape("Face", t, cylinder, M("Paper"), new Vector3(0, 0, -0.05f), new Vector3(0.19f, 0.01f, 0.19f), new Vector3(90, 0, 0));
            Shape("BellL", t, sphere, M("Gold"), new Vector3(-0.08f, 0.13f, 0), Vector3.one * 0.08f); Shape("BellR", t, sphere, M("Gold"), new Vector3(0.08f, 0.13f, 0), Vector3.one * 0.08f);
            Seg(t, "H1", M("Dark"), new Vector3(0, 0, -0.065f), new Vector3(0, 0.06f, -0.065f), 0.008f); Seg(t, "H2", M("Dark"), new Vector3(0, 0, -0.065f), new Vector3(0.045f, 0, -0.065f), 0.008f);
        }
        static void MysteryBox(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "MysteryBox", at);
            Shape("Box", t, cube, M("Purple"), Vector3.zero, new Vector3(0.5f, 0.42f, 0.42f));
            Shape("Lid", t, cube, M("Purple"), new Vector3(-0.22f, 0.32f, 0.05f), new Vector3(0.52f, 0.07f, 0.44f), new Vector3(0, 0, 35));
            Shape("Glow", t, sphere, M("Gold"), new Vector3(0, 0.22f, 0), new Vector3(0.42f, 0.16f, 0.36f));
            var q = new[] { new Vector3(-0.06f, 0.06f, 0), new Vector3(-0.03f, 0.11f, 0), new Vector3(0.03f, 0.12f, 0), new Vector3(0.06f, 0.08f, 0), new Vector3(0.02f, 0.03f, 0), new Vector3(0f, 0.0f, 0), new Vector3(0f, -0.03f, 0) };
            Shape("Q", t, Tube("BoxQuestion_v1", q, new[] { 0.022f, 0.022f, 0.022f, 0.022f, 0.022f, 0.022f, 0.021f }), M("Yellow"), new Vector3(0, -0.02f, -0.215f), Vector3.one);
            Shape("Qd", t, sphere, M("Yellow"), new Vector3(0, -0.11f, -0.215f), Vector3.one * 0.045f);
            for (int i = 0; i < 3; i++) Star("Sp" + i, t, M("Yellow"), new Vector3(-0.2f + 0.2f * i, 0.45f + 0.08f * (i % 2), -0.05f), 0.07f);
        }
        static void Cushion(Rig r, Vector3 at)
        {
            var t = PropRoot(r, "Cushion", at);
            Shape("Pad", t, sphere, M("Purple"), Vector3.zero, new Vector3(1.25f, 0.28f, 0.9f));
            for (int i = 0; i < 4; i++) Star("St" + i, t, M("Yellow"), new Vector3(-0.42f + 0.28f * i, 0.0f, -0.43f), 0.06f);
        }

        static void Sit(Rig r, float legOut = 10f)
        {
            r.Lift(-0.5f);
            r.Leg(false, 78, legOut + 12f); r.Leg(true, 78, legOut + 12f);
        }

        // ------------------------------------------------------------------ poses
        class PoseDef { public string name; public Action<Rig> apply; public PoseDef(string n, Action<Rig> a) { name = n; apply = a; } }
        class AnimDef { public string name; public int frames; public Action<Rig, float> apply; public AnimDef(string n, int f, Action<Rig, float> a) { name = n; frames = f; apply = a; } }

        static readonly Face Happy = F(Eye.Happy, Eye.Happy, Mouth.Laugh, blush: true);
        static readonly Face Calm = F(Eye.Closed, Eye.Closed, Mouth.Smile);
        static readonly Face Wink = F(Eye.Open, Eye.Happy, Mouth.Grin);

        static List<PoseDef> Poses()
        {
            var L = new List<PoseDef>();
            void A(string n, Action<Rig> a) { L.Add(new PoseDef(n, a)); }

            // ---- names used in the Abber app (Figma library)
            A("wave", r => { r.Arm(true, 30, 0, 95, 0, 0, 55); r.Head(0, 0, -6); r.SetFace(Grin); Exclaim(r); });
            A("present", r => { r.Arms(18, 0, 38, 20, 0, 30); r.SetFace(Grin); });
            A("two_hands", r => { r.Arms(25, 0, 58, 0, 0, 92); r.FlatPalm(true); r.FlatPalm(false); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Laugh, blush: true)); });
            A("palm", r => { r.Arm(true, 85, 0, 8, 0, 0, 0); r.FlatPalm(true); r.SetFace(Grin); });
            A("point", r => { r.Arm(true, 0, 0, 88, 0, 0, 0); r.Digit(true, true); r.Head(0, -14, -4); r.SetFace(Grin); });
            A("thumbsup", r => { r.Arm(true, 30, 0, 30, 0, 0, 95); ThumbUp(r, true); r.SetFace(Wink); });
            A("celebrate", r => { r.Arms(25, 0, 120, 0, 0, 15); r.Leg(false, 0, 8); r.Leg(true, 0, 8); r.SetFace(Happy); Confetti(r); });
            A("balloons", r => { r.Arm(true, 25, 0, 125, 0, 0, 10); Balloons(r, r.Hand(true)); r.Lift(0.15f); r.Leg(false, -20, 6); r.Leg(true, 15, 6); r.SetFace(Grin); });
            A("flag", r => { r.Arm(true, 30, 0, 100, 0, 0, 40); Flag(r, r.Hand(true)); r.SetFace(Grin); });
            A("gift", r => { r.Arms(40, 0, -10, 55, 0, -25); Gift(r, Front(r, 0.2f) + new Vector3(0, 0.05f, 0)); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Grin, sparkles: true)); });
            A("trophy", r => { r.Arms(45, 0, -8, 70, 0, -25); Trophy(r, Front(r, 0.22f) + new Vector3(0, 0.05f, 0)); r.SetFace(Happy); });
            A("star", r => { r.Arms(40, 0, -12, 70, 0, -25); StarProp(r, Front(r, 0.0f) + new Vector3(0, -0.2f, 0)); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Grin, blush: true)); });
            A("medal", r => { r.Arms(0, 0, 40, 0, 0, -105); Medal(r); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Grin, blush: true)); });
            A("camera", r => { r.Arms(75, 0, -15, 50, 0, -30); CameraProp(r, Front(r, 0.2f)); r.SetFace(F(Eye.Happy, Eye.Open, Mouth.Grin)); });
            A("key", r => { r.Arm(true, 30, 0, 100, 0, 0, 45); KeyProp(r, r.Hand(true)); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Grin)); });
            A("breathe", r => { r.Arms(35, 0, -5, 65, 0, -35); r.SetFace(Calm); Wind(r); });
            A("read", r => { Sit(r); r.Arms(50, 0, -10, 60, 0, -25); r.Head(-12, 0, 0); Book(r, Front(r, 0.12f)); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Grin)); });
            A("reading_cushion", r => { Sit(r); r.Arms(50, 0, -10, 60, 0, -25); r.Head(-10, 0, 0); Cushion(r, new Vector3(0, 0.1f, 0)); Book(r, Front(r, 0.12f)); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Smile)); });
            A("gaming", r => { Sit(r, 18); r.Arms(55, 0, -12, 55, 0, -28); Controller(r, Front(r, 0.08f)); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Grin)); });
            A("backpack", r => { r.root.localEulerAngles = new Vector3(0, -35, 0); r.Leg(false, 25, 0); r.Leg(true, -20, 0); r.Arm(false, -20, 0, 18, 0, 0, 0); r.Arm(true, 25, 0, 18, 10, 0, 0); r.Head(0, 20, 0); Backpack(r); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Grin)); });
            A("moon", r => { Sit(r, 14); r.Lift(-0.1f); MoonProp(r, new Vector3(-1.05f, 0.75f, 0.9f), 1.35f); CloudProp(r, new Vector3(0, 0.05f, 0.1f), 0.9f); r.Arm(true, 30, 0, 95, 0, 0, 55); r.SetFace(Grin); });
            A("mystery_box", r => { r.Arms(45, 0, 20, 30, 0, 10); MysteryBox(r, new Vector3(0, 0.55f, -0.75f)); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Laugh, blush: true)); });

            // ---- the full reference sheet
            A("idle", r => r.SetFace(Smile));
            A("tpose", r => { r.Arms(0, 0, 90, 0, 0, 0); r.SetFace(Smile); });
            A("view_front", r => r.SetFace(Smile));
            A("view_34", r => { r.root.localEulerAngles = new Vector3(0, -38, 0); r.SetFace(Smile); });
            A("view_side", r => { r.root.localEulerAngles = new Vector3(0, -90, 0); r.SetFace(Smile); });
            A("view_back", r => { r.root.localEulerAngles = new Vector3(0, 180, 0); r.SetFace(Smile); });
            A("presenting", r => { r.root.localEulerAngles = new Vector3(0, -25, 0); r.Arm(true, 20, 0, 70, 20, 0, 40); r.FlatPalm(true); r.SetFace(Grin); });
            A("wave_left", r => { r.Arm(false, 30, 0, 95, 0, 0, 55); r.Head(0, 0, 6); r.SetFace(Grin); Exclaim(r, true); });
            A("hello_both", r => { r.Arms(30, 0, 95, 0, 0, 50); r.SetFace(Happy); });
            A("excited", r => { r.Arms(40, 0, 10, 110, 0, -10); Fist(r, true); Fist(r, false); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Laugh, blush: true)); });
            A("cheer", r => { r.Arms(25, 0, 120, 0, 0, 15); Fist(r, true); Fist(r, false); r.SetFace(Happy); Exclaim(r); });
            A("proud", r => { r.Arms(0, 0, 40, 0, 0, -105); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); });
            A("meditate", r => { r.Arms(10, 0, 50, 0, 0, -30); r.SetFace(Calm); });
            A("sad", r => { r.Arms(35, 0, -5, 65, 0, -30); r.Head(-10, 0, 0); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -18, tears: true)); });
            A("crying", r => { r.Arm(true, 45, 0, 10, 115, 0, -25); r.Head(-8, 0, 4); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.Frown, brow: -20, tears: true)); });
            A("scared", r => { r.Arms(40, 0, 10, 130, 0, -10); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Laugh, brow: -15, browY: 0.03f)); Exclaim(r); });
            A("angry", r => { r.Arms(0, 0, 40, 0, 0, -105); Fist(r, true); Fist(r, false); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: 35, browY: -0.035f)); AngerMark(r); });
            A("sleepy", r => { r.Arm(true, 40, 0, 15, 125, 0, -20); r.Head(0, 0, 10); r.SetFace(F(Eye.Half, Eye.Half, Mouth.O)); Zzz(r); });
            A("surprised", r => { r.Arms(25, 0, 58, 0, 0, 92); r.FlatPalm(true); r.FlatPalm(false); r.SetFace(F(Eye.Big, Eye.Big, Mouth.O, brow: -8, browY: 0.04f)); });
            A("confused", r => { r.Arm(true, 40, 0, 120, 0, 0, 80); r.Head(0, 0, 10); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -12)); Question(r); });
            A("wink_thumbs", r => { r.Arm(true, 30, 0, 30, 0, 0, 95); ThumbUp(r, true); r.SetFace(Wink); Exclaim(r); });
            A("love", r => { r.Arms(40, 0, -12, 70, 0, -25); HeartProp(r, Front(r)); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); FloatHearts(r); });
            A("jump", r => { r.Lift(0.28f); r.Arms(25, 0, 120, 0, 0, 15); r.Leg(false, -30, 6); r.Leg(true, 20, 6); r.SetFace(Happy); });
            A("clap", r => { r.Arms(55, 0, -20, 0, 0, -45); r.SetFace(Happy); Exclaim(r); });
            A("think", r => { r.Arm(true, 30, 0, 5, 125, 0, -25); r.Head(4, 10, 8); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Flat, brow: -8)); });
            A("relieved", r => { r.Arms(35, 0, -5, 65, 0, -35); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.Smile, blush: true)); Wind(r); });
            A("wipe_tears", r => { r.Arm(true, 45, 0, 10, 120, 0, -30); r.Arm(false, 10, 0, 15, 30, 0, -10); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.Frown, brow: -18, tears: true)); });
            A("shy", r => { r.Arms(45, 0, -15, 110, 0, -35); r.Head(0, 0, 10); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); FloatHearts(r); });
            A("sleep_lying", r => { r.root.localEulerAngles = new Vector3(0, 0, 82); r.root.localPosition = new Vector3(1.0f, 0.44f, 0); r.Arms(10, 0, 6, 10, 0, 0); r.Head(0, 0, -64); var pl = PropRoot(r, "Pillow", r.head.position + new Vector3(0.05f, -0.62f, 0.25f)); Shape("P", pl, sphere, M("Lilac"), Vector3.zero, new Vector3(1.3f, 0.32f, 0.9f)); r.SetFace(Calm); Zzz(r); });
            A("run", r => { r.root.localEulerAngles = new Vector3(0, -20, 0); r.Body(-8, 0, 0); r.Lift(0.06f); r.Leg(false, 45, 0); r.Leg(true, -40, 0); r.Arm(false, -40, 0, 20, 30, 0, 0); r.Arm(true, 50, 0, 20, 60, 0, 0); r.SetFace(Grin); });
            A("walk", r => { r.Leg(false, 22, 0); r.Leg(true, -18, 0); r.Arm(false, -18, 0, 18, 0, 0, 0); r.Arm(true, 22, 0, 18, 10, 0, 0); r.SetFace(Smile); });
            A("dance", r => { r.Body(0, 0, 8); r.Lift(0.04f); r.Arm(true, 30, 0, 110, 0, 0, 30); r.Arm(false, 0, 0, 30, 0, 0, -60); r.Leg(false, 20, 15); r.SetFace(Happy); });
            A("hug", r => { r.Arms(25, 0, 75, 10, 0, 10); r.SetFace(Happy); });
            A("nod_yes", r => { r.Head(-12, 0, 0); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Grin)); });
            A("no", r => { r.Head(0, 22, 0); r.Arms(25, 0, 40, 0, 0, 80); r.FlatPalm(true); r.FlatPalm(false); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -8)); });
            A("listen", r => { r.Arm(true, 35, 0, 100, 0, 0, 75); r.Head(0, 0, -8); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Smile)); });
            A("idea", r => { r.Arm(true, 30, 0, 110, 0, 0, 40); r.Digit(true, true); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Grin)); Bulb(r); });
            A("sleep_cloud", r => SleepCloud(r, 0f));
            A("wake_cloud", r => WakeCloud(r, 1f));
            return L;
        }

        static void SleepCloud(Rig r, float t)
        {
            float w = Mathf.Sin(t * Mathf.PI * 2f);
            Sit(r, 12); r.Lift(-0.05f);
            CloudProp(r, new Vector3(0, 0.12f, 0.15f), 1.3f);
            r.Arms(30, 0, -5, 40, 0, -20);
            r.Head(-6f + 2f * w, 0, 16f + 3f * w);
            r.hips.localScale = new Vector3(1f + 0.015f * w, 1f + 0.01f * w, 1f + 0.015f * w);
            var bl = new GameObject("BlanketSit").transform; bl.SetParent(r.props, false);
            bl.position = r.hips.TransformPoint(new Vector3(0, 0.04f, -0.3f));
            Shape("Sheet", bl, sphere, M("Purple"), Vector3.zero, new Vector3(1.5f, 0.58f, 1.12f));
            Star("St1", bl, M("Yellow"), new Vector3(0.3f, 0.08f, -0.55f), 0.09f); Star("St2", bl, M("Yellow"), new Vector3(-0.32f, 0.0f, -0.54f), 0.07f); Star("St3", bl, M("Yellow"), new Vector3(0.0f, -0.08f, -0.56f), 0.06f);
            MoonProp(r, new Vector3(-0.85f, 1.2f, 0.9f), 1.1f);
            r.SetFace(Calm); Zzz(r);
        }
        static void WakeCloud(Rig r, float k)
        {
            Sit(r, 14); r.Lift(-0.05f);
            CloudProp(r, new Vector3(0, 0.12f, 0.15f), 1.3f);
            r.Arms(Mathf.Lerp(5, 25, k), 0, Mathf.Lerp(30, 120, k), 0, 0, Mathf.Lerp(-20, 15, k));
            Clock(r, new Vector3(-0.85f, 0.42f, -0.4f));
            r.SetFace(k > 0.5f ? F(Eye.Happy, Eye.Happy, Mouth.Laugh, blush: true) : F(Eye.Half, Eye.Half, Mouth.O));
            if (k > 0.5f) Exclaim(r);
        }

        static List<PoseDef> Busts()
        {
            var L = new List<PoseDef>();
            void A(string n, Action<Rig> a) { L.Add(new PoseDef(n, a)); }
            A("happy", r => { r.Arms(40, 0, 10, 110, 0, -10); Fist(r, true); Fist(r, false); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Laugh, blush: true)); });
            A("love", r => { r.Arms(40, 0, -12, 70, 0, -25); HeartProp(r, Front(r)); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); FloatHearts(r); });
            A("sad", r => { r.Arms(40, 0, -10, 100, 0, -25); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -18, tears: true)); });
            A("surprised", r => { r.Arms(25, 0, 58, 0, 0, 92); r.FlatPalm(true); r.FlatPalm(false); r.SetFace(F(Eye.Big, Eye.Big, Mouth.O, brow: -8, browY: 0.04f)); });
            A("wink_thumbs", r => { r.Arm(true, 30, 0, 30, 0, 0, 95); ThumbUp(r, true); r.SetFace(Wink); Exclaim(r); });
            A("wave", r => { r.Arm(true, 30, 0, 95, 0, 0, 55); r.SetFace(Grin); Exclaim(r); });
            A("think", r => { r.Arm(true, 30, 0, 5, 125, 0, -25); r.Head(4, 10, 8); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Flat, brow: -8)); });
            A("laugh", r => { r.Arms(40, 0, 10, 110, 0, -10); r.SetFace(Happy); });
            A("angry", r => { r.Arms(0, 0, 40, 0, 0, -105); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: 35, browY: -0.035f)); AngerMark(r); });
            A("shy", r => { r.Arms(45, 0, -15, 110, 0, -35); r.Head(0, 0, 10); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); });
            A("confused", r => { r.Arm(true, 40, 0, 120, 0, 0, 80); r.Head(0, 0, 10); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -12)); Question(r); });
            A("idea", r => { r.Arm(true, 30, 0, 110, 0, 0, 40); r.Digit(true, true); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Grin)); Bulb(r); });
            return L;
        }

        static List<PoseDef> Faces()
        {
            var L = new List<PoseDef>();
            void A(string n, Face f, Action<Rig> fx = null) { L.Add(new PoseDef(n, r => { r.SetFace(f); fx?.Invoke(r); })); }
            A("angry", F(Eye.Open, Eye.Open, Mouth.Frown, brow: 35, browY: -0.035f), AngerMark);
            A("calm", Calm);
            A("content", F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true));
            A("crying", F(Eye.Closed, Eye.Closed, Mouth.Laugh, brow: -20, tears: true));
            A("happy", Grin);
            A("hearteyes", F(Eye.Heart, Eye.Heart, Mouth.Grin));
            A("idea", F(Eye.Big, Eye.Big, Mouth.O), Bulb);
            A("laugh", F(Eye.Open, Eye.Happy, Mouth.Laugh, blush: true));
            A("love", F(Eye.Open, Eye.Open, Mouth.Smile, blush: true));
            A("sleepy", F(Eye.Closed, Eye.Closed, Mouth.Smile), Zzz);
            A("stars", F(Eye.Star, Eye.Star, Mouth.Smile));
            A("surprised", F(Eye.Big, Eye.Big, Mouth.O, brow: -8, browY: 0.04f), r => Exclaim(r));
            A("teary", F(Eye.Big, Eye.Big, Mouth.Frown, brow: -15, tears: true));
            A("wink", Wink, r => Exclaim(r));
            A("worried", F(Eye.Open, Eye.Open, Mouth.Frown, brow: -15));
            A("sad", F(Eye.Open, Eye.Open, Mouth.Frown, brow: -18));
            A("neutral", F(Eye.Open, Eye.Open, Mouth.Flat));
            A("smile", SoftSmile);
            A("shy", F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true), FloatHearts);
            A("scared", F(Eye.Big, Eye.Big, Mouth.Laugh, brow: -15, browY: 0.03f), r => Exclaim(r));
            A("thinking", F(Eye.Open, Eye.Open, Mouth.Flat, brow: -8), Question);
            A("yawn", F(Eye.Half, Eye.Half, Mouth.O), Zzz);
            A("excited", F(Eye.Big, Eye.Big, Mouth.Laugh, blush: true, sparkles: true));
            return L;
        }

        static List<AnimDef> Anims()
        {
            const float TAU = Mathf.PI * 2f;
            var L = new List<AnimDef>();
            void A(string n, int f, Action<Rig, float> a) { L.Add(new AnimDef(n, f, a)); }
            Face Blink(Face open, float t, float at = 0.7f) { return (t > at && t < at + 0.08f) ? F(Eye.Closed, Eye.Closed, open.mouth, blush: open.blush) : open; }

            A("idle", 24, (r, t) => { r.hips.localPosition = new Vector3(0, 0.66f + 0.015f * Mathf.Sin(TAU * t), 0); r.Head(0, 0, 3f * Mathf.Sin(TAU * t)); r.Arms(2, 0, 22 + 3 * Mathf.Sin(TAU * t), 4, 0, -2); r.SetFace(Blink(Smile, t)); });
            A("wave", 24, (r, t) => { r.Arm(true, 30, 0, 95, 0, 0, 55 + 20 * Mathf.Sin(TAU * 2 * t)); r.Head(0, 0, -6 + 3 * Mathf.Sin(TAU * t)); r.SetFace(Blink(Grin, t, 0.4f)); });
            A("hello", 24, (r, t) => { float s = Mathf.Sin(TAU * 2 * t); r.Arms(30, 0, 95, 0, 0, 50 + 18 * s); r.Lift(0.04f * Mathf.Abs(s)); r.SetFace(Happy); });
            A("celebrate", 24, (r, t) => { r.Lift(0.16f * Mathf.Abs(Mathf.Sin(TAU * t))); r.Arms(25, 0, 115 + 10 * Mathf.Sin(TAU * 2 * t), 0, 0, 15); r.SetFace(Happy); Confetti(r, 1f + 0.15f * t); });
            A("cheer", 24, (r, t) => { float s = Mathf.Abs(Mathf.Sin(TAU * t)); r.Lift(0.1f * s); r.Arms(25, 0, 105 + 20 * s, 0, 0, 15); Fist(r, true); Fist(r, false); r.SetFace(Happy); });
            A("jump", 24, (r, t) => { float h = Mathf.Sin(Mathf.PI * t); r.Lift(0.35f * h); r.Arms(2 + 23 * h, 0, 22 + 98 * h, 4, 0, -2 + 17 * h); r.Leg(false, -25 * h, 6 * h); r.Leg(true, 18 * h, 6 * h); r.SetFace(h > 0.3f ? Happy : Grin); });
            A("dance", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Body(0, 0, 10 * s); r.Lift(0.05f * Mathf.Abs(s)); r.Arm(true, 30, 0, 80 + 35 * s, 0, 0, 30); r.Arm(false, 30, 0, 80 - 35 * s, 0, 0, 30); r.Leg(false, Mathf.Max(0, 20 * s), 10); r.Leg(true, Mathf.Max(0, -20 * s), 10); r.Head(0, 0, -8 * s); r.SetFace(Happy); });
            A("clap", 24, (r, t) => { r.Arms(55, 0, -20, 0, 0, -45 + 25 * Mathf.Abs(Mathf.Sin(TAU * 2 * t))); r.SetFace(Happy); });
            A("nod_yes", 24, (r, t) => { r.Head(-12 * Mathf.Abs(Mathf.Sin(TAU * t)), 0, 0); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Grin)); });
            A("shake_no", 24, (r, t) => { r.Head(0, 20 * Mathf.Sin(TAU * 2 * t), 0); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -8)); });
            A("love", 24, (r, t) => { r.Arms(40, 0, -12, 70, 0, -25); r.Body(0, 0, 4 * Mathf.Sin(TAU * t)); HeartProp(r, Front(r)); r.props.GetChild(0).localScale = Vector3.one * (1f + 0.08f * Mathf.Sin(TAU * 2 * t)); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); FloatHearts(r); r.props.GetChild(1).position += new Vector3(0, 0.1f * t, 0); });
            A("think", 24, (r, t) => { r.Arm(true, 30, 0, 5, 125, 0, -25); r.Head(4, 10 + 4 * Mathf.Sin(TAU * t), 8); r.SetFace(Blink(F(Eye.Open, Eye.Open, Mouth.Flat, brow: -8), t)); Question(r); r.props.GetChild(0).position += new Vector3(0, 0.04f * Mathf.Sin(TAU * t), 0); });
            A("laugh", 24, (r, t) => { float s = Mathf.Abs(Mathf.Sin(TAU * 2 * t)); r.Body(-4 * s, 0, 0); r.Head(6 * s, 0, 0); r.Arms(40, 0, 10, 110, 0, -10); r.SetFace(Happy); });
            A("cry", 24, (r, t) => { r.Arm(true, 45, 0, 10, 115 + 8 * Mathf.Sin(TAU * 2 * t), 0, -25); r.Head(-8, 0, 4 * Mathf.Sin(TAU * t)); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.Frown, brow: -20, tears: true)); });
            A("breathe", 24, (r, t) => { float s = 0.5f - 0.5f * Mathf.Cos(TAU * t); r.hips.localScale = new Vector3(1f + 0.03f * s, 1f + 0.02f * s, 1f + 0.03f * s); r.Arms(35, 0, -5, 65, 0, -35); r.Head(4 * s, 0, 0); r.SetFace(Calm); if (s > 0.5f) Wind(r); });
            A("thumbsup", 24, (r, t) => { float k = Mathf.Clamp01(t * 3f); r.Arm(true, 30 * k, 0, 22 + 8 * k, 4, 0, -2 + 97 * k); if (k > 0.9f) { ThumbUp(r, true); Exclaim(r); } r.SetFace(k > 0.9f ? Wink : Smile); });
            A("talk", 24, (r, t) => { int ph = (int)(t * 12f) % 3; r.Arm(true, 18, 0, 38, 20, 0, 30 + 10 * Mathf.Sin(TAU * t)); r.Head(0, 0, 3 * Mathf.Sin(TAU * t)); r.SetFace(F(Eye.Open, Eye.Open, ph == 0 ? Mouth.O : ph == 1 ? Mouth.Grin : Mouth.Smile)); });
            A("shy", 24, (r, t) => { r.Arms(45, 0, -15, 110, 0, -35); r.Head(0, 6 * Mathf.Sin(TAU * t), 10); r.Body(0, 8 * Mathf.Sin(TAU * t), 0); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); });
            A("walk", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Lift(0.025f * Mathf.Abs(Mathf.Cos(TAU * t))); r.Leg(false, 25 * s, 0); r.Leg(true, -25 * s, 0); r.Arm(false, -22 * s, 0, 18, 5, 0, 0); r.Arm(true, 22 * s, 0, 18, 5, 0, 0); r.SetFace(Blink(Smile, t)); });
            A("run", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.root.localEulerAngles = new Vector3(0, -20, 0); r.Body(-8, 0, 0); r.Lift(0.07f * Mathf.Abs(Mathf.Cos(TAU * t))); r.Leg(false, 45 * s, 0); r.Leg(true, -45 * s, 0); r.Arm(false, -45 * s, 0, 20, 60, 0, 0); r.Arm(true, 45 * s, 0, 20, 60, 0, 0); r.SetFace(Grin); });
            A("sleep", 24, (r, t) => { SleepCloud(r, t); r.props.GetChild(r.props.childCount - 1).position += new Vector3(0.05f * t, 0.12f * t, 0); });
            A("wake", 24, (r, t) => WakeCloud(r, Mathf.SmoothStep(0, 1, t)));
            A("blow_kiss", 24, (r, t) => { float k = 0.5f - 0.5f * Mathf.Cos(TAU * t); r.Arm(true, 35, 0, 12 + 35 * k, 125 - 85 * k, 0, -25); r.SetFace(F(Eye.Happy, k > 0.5f ? Eye.Happy : Eye.Open, Mouth.Smile, blush: true)); FloatHearts(r); r.props.GetChild(0).position += new Vector3(0.1f * t, 0.15f * t, 0); });
            A("wink_thumb", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arm(true, 30, 0, 30, 0, 0, 95); ThumbUp(r, true); r.Head(0, 0, -6 + 5 * s); r.Lift(0.03f * Mathf.Abs(s)); r.SetFace(Wink); Exclaim(r); });
            A("worried", 24, (r, t) => { float s = Mathf.Sin(TAU * 2 * t); r.Arms(40, 0, -10, 100, 0, -25); r.Head(-4, 6 * s, 0); r.Body(0, 0, 2 * s); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -15)); });
            A("wipe_tears", 24, (r, t) => { float s = Mathf.Sin(TAU * 2 * t); r.Arm(true, 45, 0, 10, 120 + 10 * s, 0, -30); r.Arm(false, 10, 0, 15, 30, 0, -10); r.Head(-6, 0, 3 * s); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.Frown, brow: -18, tears: true)); });
            A("trophy", 24, (r, t) => { float s = Mathf.Sin(TAU * t); float u = 0.5f + 0.5f * s; r.Arms(45 + 30 * u, 0, -8, 70 - 20 * u, 0, -25); r.Lift(0.06f * u); Trophy(r, Front(r, 0.22f) + new Vector3(0, 0.05f, 0)); r.SetFace(Happy); if (u > 0.6f) Confetti(r); });
            A("peek", 24, (r, t) => { float k = Mathf.SmoothStep(0, 1, Mathf.Clamp01(t * 2.5f)); r.root.localPosition = new Vector3(Mathf.Lerp(1.4f, 0.55f, k), 0, 0); r.root.localEulerAngles = new Vector3(0, 0, 14 * k); r.Arm(false, 30, 0, 95, 0, 0, 55 + 18 * Mathf.Sin(TAU * 2 * t)); r.Head(0, -10, 6); r.SetFace(Grin); });
            A("balloons", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arm(true, 25, 0, 125, 0, 0, 10); r.Lift(0.15f + 0.06f * s); r.Leg(false, -20 + 8 * s, 6); r.Leg(true, 15 - 8 * s, 6); Balloons(r, r.Hand(true)); r.SetFace(Grin); });
            A("crown", 24, (r, t) => { float s = Mathf.Abs(Mathf.Sin(TAU * t)); r.Arms(0, 0, 40, 0, 0, -105); r.Lift(0.04f * s); Crown(r); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Grin, blush: true, sparkles: true)); });
            A("gift", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arms(40, 0, -10, 55, 0, -25); r.Lift(0.03f * Mathf.Abs(s)); Gift(r, Front(r, 0.2f) + new Vector3(0, 0.05f + 0.03f * s, 0)); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Grin, sparkles: true)); });
            A("hold_star", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arms(40, 0, -12, 70, 0, -25); r.Body(0, 0, 4 * s); StarProp(r, Front(r, 0.0f) + new Vector3(0, -0.2f, 0)); r.props.GetChild(0).localEulerAngles = new Vector3(0, 0, -10 + 8 * s); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Grin, blush: true)); });
            A("read_book", 24, (r, t) => { float s = Mathf.Sin(TAU * t); Sit(r); r.Arms(50, 0, -10, 60, 0, -25); r.Head(-12 + 3 * s, 4 * s, 0); Book(r, Front(r, 0.12f)); r.SetFace(Blink(F(Eye.Open, Eye.Open, Mouth.Grin), t)); });
            A("lie_down", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.root.localEulerAngles = new Vector3(0, 0, 82); r.root.localPosition = new Vector3(1.0f, 0.44f, 0); r.Arms(10, 0, 6, 10, 0, 0); r.Head(0, 0, -64 + 2 * s); r.hips.localScale = new Vector3(1f + 0.015f * s, 1f, 1f + 0.015f * s); var pl = PropRoot(r, "Pillow", r.head.position + new Vector3(0.05f, -0.62f, 0.25f)); Shape("P", pl, sphere, M("Lilac"), Vector3.zero, new Vector3(1.3f, 0.32f, 0.9f)); r.SetFace(Calm); Zzz(r); });
            A("excited_fists", 24, (r, t) => { float s = Mathf.Abs(Mathf.Sin(TAU * 2 * t)); r.Arms(40, 0, 10, 110 - 15 * s, 0, -10); Fist(r, true); Fist(r, false); r.Lift(0.06f * s); r.SetFace(F(Eye.Big, Eye.Big, Mouth.Laugh, blush: true)); });
            A("confused", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arm(true, 40, 0, 120, 0, 0, 80 + 8 * s); r.Head(0, 0, 10 * s); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: -12)); Question(r); r.props.GetChild(0).position += new Vector3(0, 0.04f * s, 0); });
            A("dizzy", 24, (r, t) => { float a = TAU * t; r.Head(5 * Mathf.Sin(a), 0, 10 * Mathf.Cos(a)); r.Body(0, 0, 4 * Mathf.Sin(a)); r.SetFace(F(Eye.Closed, Eye.Closed, Mouth.O, brow: -10)); var c = PropRoot(r, "Orbit", r.head.position + new Vector3(0, 0.85f, 0)); for (int i = 0; i < 3; i++) { float b = a + i * TAU / 3f; Star("S" + i, c, M("Yellow"), new Vector3(Mathf.Cos(b) * 0.55f, Mathf.Sin(b) * 0.12f, Mathf.Sin(b) * 0.4f), 0.12f); } });
            A("peace", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arm(true, 30, 0, 110, 0, 0, 40); Fist(r, true); var h = r.palm[1].position; var pc = PropRoot(r, "Peace", h + new Vector3(0, 0.12f, -0.06f)); Shape("F1", pc, capsule, M("White"), new Vector3(-0.045f, 0.04f, 0), new Vector3(0.08f, 0.1f, 0.08f), new Vector3(0, 0, 12)); Shape("F2", pc, capsule, M("White"), new Vector3(0.045f, 0.04f, 0), new Vector3(0.08f, 0.1f, 0.08f), new Vector3(0, 0, -12)); r.Head(0, 0, -6 + 4 * s); r.SetFace(Wink); });
            A("hug_self", 24, (r, t) => { float s = Mathf.Sin(TAU * t); r.Arms(45, 0, -15, 110, 0, -35); r.Body(0, 0, 6 * s); r.Head(0, 0, 10 + 4 * s); r.SetFace(F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true)); FloatHearts(r); r.props.GetChild(0).position += new Vector3(0, 0.1f * t, 0); });
            A("angry", 24, (r, t) => { float s = Mathf.Sin(TAU * 2 * t); r.Arms(0, 0, 40, 0, 0, -105); Fist(r, true); Fist(r, false); r.Body(0, 0, 2 * s); r.SetFace(F(Eye.Open, Eye.Open, Mouth.Frown, brow: 35, browY: -0.035f)); AngerMark(r); r.props.GetChild(0).localScale = Vector3.one * (1f + 0.15f * Mathf.Abs(s)); });
            A("surprised", 24, (r, t) => { float k = Mathf.Clamp01(t * 4f); r.Lift(0.08f * Mathf.Sin(Mathf.PI * Mathf.Clamp01(t * 2f))); r.Arms(25 * k, 0, 22 + 36 * k, 4, 0, -2 + 94 * k); if (k > 0.9f) { r.FlatPalm(true); r.FlatPalm(false); } r.SetFace(k > 0.5f ? F(Eye.Big, Eye.Big, Mouth.O, brow: -8, browY: 0.04f) : Smile); });
            return L;
        }

        // ------------------------------------------------------------------ studio scene
        static Camera studioCam;

        static void AddLight(string name, Vector3 euler, Color c, float intensity)
        {
            var l = new GameObject(name).AddComponent<Light>();
            l.type = LightType.Directional; l.transform.eulerAngles = euler;
            l.color = c; l.intensity = intensity; l.shadows = LightShadows.None; l.renderMode = LightRenderMode.ForcePixel;
        }

        static Rig BuildScene(bool save = true)
        {
            if (GraphicsSettings.defaultRenderPipeline != null) GraphicsSettings.defaultRenderPipeline = null;
            if (QualitySettings.renderPipeline != null) QualitySettings.renderPipeline = null;

            EnsureAssets();
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            RenderSettings.skybox = null;
            RenderSettings.fog = false;
            RenderSettings.ambientMode = AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.5f, 0.52f, 0.57f);
            RenderSettings.ambientEquatorColor = new Color(0.42f, 0.43f, 0.46f);
            RenderSettings.ambientGroundColor = new Color(0.3f, 0.3f, 0.32f);

            AddLight("KeyLight", new Vector3(35, 25, 0), new Color(1f, 0.96f, 0.9f), 0.7f);
            var keyL = GameObject.Find("KeyLight").GetComponent<Light>();
            keyL.shadows = LightShadows.Soft; keyL.shadowStrength = 0.4f; keyL.shadowBias = 0.08f; keyL.shadowNormalBias = 0.6f;
            QualitySettings.shadows = ShadowQuality.All; QualitySettings.shadowResolution = ShadowResolution.VeryHigh;
            QualitySettings.shadowDistance = 25f; QualitySettings.pixelLightCount = Mathf.Max(QualitySettings.pixelLightCount, 6);
            AddLight("FillLight", new Vector3(12, -45, 0), new Color(0.82f, 0.9f, 1f), 0.2f);
            AddLight("RimLight", new Vector3(20, 210, 0), new Color(0.6f, 0.95f, 1f), 0.45f);
            AddLight("RimLight2", new Vector3(18, 150, 0), new Color(0.8f, 0.65f, 1f), 0.4f);

            var camGo = new GameObject("StudioCamera");
            studioCam = camGo.AddComponent<Camera>();
            studioCam.orthographic = true;
            studioCam.clearFlags = CameraClearFlags.SolidColor;
            studioCam.backgroundColor = new Color(0, 0, 0, 0);
            studioCam.nearClipPlane = 0.1f; studioCam.farClipPlane = 50f;
            studioCam.allowHDR = false; studioCam.allowMSAA = true;
            FrameBody();

            var rig = BuildMascot();
            Selection.activeGameObject = rig.root.gameObject;
            if (save) { EditorSceneManager.SaveScene(scene, ScenePath); AssetDatabase.SaveAssets(); }
            return rig;
        }

        static void FrameBody() { studioCam.orthographicSize = 1.95f; studioCam.transform.position = new Vector3(0, 1.64f + 10f * Mathf.Tan(7f * Mathf.Deg2Rad), -10); studioCam.transform.rotation = Quaternion.Euler(7f, 0, 0); }
        static void FrameFace() { studioCam.orthographicSize = 1.2f; studioCam.transform.position = new Vector3(0, 2.15f, -10); studioCam.transform.rotation = Quaternion.identity; }
        static void FrameBust() { studioCam.orthographicSize = 1.5f; studioCam.transform.position = new Vector3(0, 1.95f, -10); studioCam.transform.rotation = Quaternion.identity; }

        static void HeadOnly(Rig r, bool on)
        {
            foreach (var rend in r.root.GetComponentsInChildren<Renderer>(true))
                if (!rend.transform.IsChildOf(r.head) && !rend.transform.IsChildOf(r.props)) rend.enabled = !on;
            var gsh = GameObject.Find("GroundShadow"); if (gsh != null) gsh.GetComponent<Renderer>().enabled = !on;
        }

        static void RenderTo(string path) { RenderTo(path, Size); }
        static void RenderTo(string path, int Size)
        {
            var rt = RenderTexture.GetTemporary(Size, Size, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB, 8);
            studioCam.targetTexture = rt;
            studioCam.Render();
            var prev = RenderTexture.active;
            RenderTexture.active = rt;
            var tex = new Texture2D(Size, Size, TextureFormat.RGBA32, false, false);
            tex.ReadPixels(new Rect(0, 0, Size, Size), 0, 0);
            tex.Apply();
            RenderTexture.active = prev;
            studioCam.targetTexture = null;
            RenderTexture.ReleaseTemporary(rt);

            var px = tex.GetPixels32();
            for (int i = 0; i < px.Length; i++)
            {
                var c = px[i];
                if (c.a == 0) { px[i] = new Color32(0, 0, 0, 0); continue; }
                if (c.a < 255)
                {
                    float k = 255f / c.a;
                    c.r = (byte)Mathf.Min(255f, c.r * k); c.g = (byte)Mathf.Min(255f, c.g * k); c.b = (byte)Mathf.Min(255f, c.b * k);
                    px[i] = c;
                }
            }
            tex.SetPixels32(px);
            File.WriteAllBytes(path, tex.EncodeToPNG());
            UnityEngine.Object.DestroyImmediate(tex);
        }

        static string OutDir()
        {
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads", "Abber_Mascot", "PNG");
        }

        // ------------------------------------------------------------------ menu
        [MenuItem("Tools/Abber/1 - Build Mascot")]
        public static void BuildMenu()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            BuildScene();
            Debug.Log("[Abber] Mascot built in " + ScenePath);
        }

        [MenuItem("Tools/Abber/2 - Export All (PNG)")]
        public static void ExportMenu()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            var rig = BuildScene();
            string root = OutDir();
            string dPoses = Path.Combine(root, "poses"), dFaces = Path.Combine(root, "faces"), dBusts = Path.Combine(root, "busts"), dAnims = Path.Combine(root, "animations");
            Directory.CreateDirectory(dPoses); Directory.CreateDirectory(dFaces); Directory.CreateDirectory(dBusts); Directory.CreateDirectory(dAnims);

            var poses = Poses(); var faces = Faces(); var busts = Busts(); var anims = Anims();
            int total = poses.Count + faces.Count + busts.Count, done = 0, count = 0;
            foreach (var a in anims) total += a.frames;
            try
            {
                FrameBody();
                foreach (var p in poses)
                {
                    EditorUtility.DisplayProgressBar("Abber export", "pose: " + p.name, (float)done++ / total);
                    rig.Reset(); p.apply(rig);
                    RenderTo(Path.Combine(dPoses, "pose_" + p.name + ".png")); count++;
                }
                FrameBust();
                foreach (var p in busts)
                {
                    EditorUtility.DisplayProgressBar("Abber export", "bust: " + p.name, (float)done++ / total);
                    rig.Reset(); p.apply(rig);
                    RenderTo(Path.Combine(dBusts, "bust_" + p.name + ".png")); count++;
                }
                FrameFace();
                foreach (var f in faces)
                {
                    EditorUtility.DisplayProgressBar("Abber export", "face: " + f.name, (float)done++ / total);
                    rig.Reset(); HeadOnly(rig, true); f.apply(rig);
                    RenderTo(Path.Combine(dFaces, "face_" + f.name + ".png")); count++;
                }
                HeadOnly(rig, false);
                FrameBody();
                foreach (var a in anims)
                {
                    string d = Path.Combine(dAnims, a.name);
                    Directory.CreateDirectory(d);
                    for (int i = 0; i < a.frames; i++)
                    {
                        EditorUtility.DisplayProgressBar("Abber export", "animation: " + a.name + " " + (i + 1) + "/" + a.frames, (float)done++ / total);
                        rig.Reset();
                        a.apply(rig, (float)i / a.frames);
                        RenderTo(Path.Combine(d, a.name + "_" + i.ToString("00") + ".png"), 512); count++;
                    }
                }
            }
            catch (Exception ex) { Debug.LogError("[Abber] Export failed: " + ex); }
            finally
            {
                EditorUtility.ClearProgressBar();
                HeadOnly(rig, false);
                rig.Reset();
                FrameBody();
                EditorSceneManager.SaveScene(EditorSceneManager.GetActiveScene());
            }
            Debug.Log("[Abber] Exported " + count + " PNGs to " + root);
        }

        [MenuItem("Tools/Abber/4 - Animation Sheets")]
        public static void SheetsMenu()
        {
            string dA = Path.Combine(OutDir(), "animations"), dS = Path.Combine(OutDir(), "_sheets");
            Directory.CreateDirectory(dS);
            int n = 0;
            foreach (var dir in Directory.GetDirectories(dA))
            {
                var files = Directory.GetFiles(dir, "*.png"); Array.Sort(files);
                if (files.Length == 0) continue;
                const int cell = 512, cols = 6; int rows = (files.Length + cols - 1) / cols;
                var sheet = new Texture2D(cell * cols, cell * rows, TextureFormat.RGBA32, false);
                sheet.SetPixels32(new Color32[cell * cols * cell * rows]);
                var tmp = new Texture2D(2, 2, TextureFormat.RGBA32, false);
                for (int i = 0; i < files.Length; i++)
                {
                    tmp.LoadImage(File.ReadAllBytes(files[i]));
                    int cx = (i % cols) * cell, cy = (rows - 1 - i / cols) * cell;
                    sheet.SetPixels32(cx, cy, cell, cell, tmp.GetPixels32());
                }
                sheet.Apply();
                File.WriteAllBytes(Path.Combine(dS, Path.GetFileName(dir) + "_sheet.png"), sheet.EncodeToPNG());
                UnityEngine.Object.DestroyImmediate(sheet); UnityEngine.Object.DestroyImmediate(tmp); n++;
            }
            Debug.Log("[Abber] Wrote " + n + " animation sheets to " + dS);
        }

        [MenuItem("Tools/Abber/3 - Preview Sheet (one PNG)")]
        public static void PreviewMenu()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            var rig = BuildScene();
            string d = Path.Combine(OutDir(), "_preview");
            Directory.CreateDirectory(d);
            FrameBody();
            foreach (var n in new[] { "tpose", "idle", "wave", "love" })
            {
                rig.Reset();
                Poses().Find(p => p.name == n).apply(rig);
                RenderTo(Path.Combine(d, n + ".png"));
            }
            rig.Reset(); rig.root.localEulerAngles = new Vector3(0, -40, 0); RenderTo(Path.Combine(d, "turn45.png"));
            rig.root.localEulerAngles = new Vector3(0, -90, 0); RenderTo(Path.Combine(d, "side.png"));
            rig.root.localEulerAngles = new Vector3(0, 180, 0); RenderTo(Path.Combine(d, "back.png"));
            FrameFace(); rig.Reset(); RenderTo(Path.Combine(d, "face.png"));
            foreach (var f in Faces())
            {
                if (f.name != "laugh" && f.name != "love" && f.name != "sad" && f.name != "surprised" && f.name != "wink" && f.name != "crying") continue;
                rig.Reset(); f.apply(rig); RenderTo(Path.Combine(d, "face_" + f.name + ".png"));
            }
            rig.Reset(); FrameBody();
            Debug.Log("[Abber] Preview written to " + d);
        }

        // ------------------------------------------------------------------ video motions (WebM, chroma green)
        // Menu: Tools > Abber > 5 - Record Motions (WebM)  ->  Downloads/Abber_Motions_WebM
        class MotionDef { public string name; public float seconds; public Action<Rig, float> apply; public MotionDef(string n, float s, Action<Rig, float> a) { name = n; seconds = s; apply = a; } }

        static readonly Vector3 RestS = new Vector3(2, 0, 22), RestE = new Vector3(4, 0, -2);
        static float Ramp(float t, float a, float b) { return Mathf.SmoothStep(0f, 1f, Mathf.InverseLerp(a, b, t)); }
        static float Bump(float t, float a, float b) { return Mathf.Sin(Mathf.PI * Mathf.Clamp01((t - a) / (b - a))); }
        static void ArmTo(Rig r, bool right, Vector3 s, Vector3 e, float k)
        {
            var S = Vector3.Lerp(RestS, s, k); var E = Vector3.Lerp(RestE, e, k);
            r.Arm(right, S.x, S.y, S.z, E.x, E.y, E.z);
        }
        static void ArmRaw(Rig r, bool right, Vector3 S, Vector3 E) { r.Arm(right, S.x, S.y, S.z, E.x, E.y, E.z); }
        static Transform LastProp(Rig r) { return r.props.GetChild(r.props.childCount - 1); }

        // sways the sprout around its base (it has no pivot of its own)
        static void SproutSway(Rig r, float deg)
        {
            var q = Quaternion.Euler(0, 0, deg); var p = new Vector3(0f, 0.5f, 0.02f);
            foreach (var n in new[] { "Sprout", "SproutYellow" })
            {
                var tr = r.head.Find(n); if (tr == null) continue;
                tr.localRotation = q; tr.localPosition = p - q * p;
            }
        }

        static List<MotionDef> Motions()
        {
            const float TAU = Mathf.PI * 2f;
            var L = new List<MotionDef>();
            void A(string n, float sec, Action<Rig, float> a) { L.Add(new MotionDef(n, sec, a)); }
            Face Bl(Face f, float t, float at) { return (at >= 0f && t >= at && t < at + 0.12f) ? F(Eye.Closed, Eye.Closed, f.mouth, f.brow, f.browY, f.blush) : f; }

            // 1. idle (seamless loop)
            A("01_idle_loop", 4f, (r, t) =>
            {
                float s = Mathf.Sin(TAU * t / 4f), c = Mathf.Sin(TAU * t / 4f + 1.2f);
                r.hips.localPosition = new Vector3(0, 0.66f + 0.018f * s, 0);
                r.Head(1.5f * s, 0, 3f * c);
                r.Arms(2, 0, 22 + 3 * s, 4, 0, -2);
                SproutSway(r, 6f * Mathf.Sin(TAU * t / 2f));
                r.SetFace(Bl(Smile, t, 1.6f));
            });

            // 2. wave hello (two waves, back to rest)
            A("02_wave_hello", 4f, (r, t) =>
            {
                float k = Ramp(t, 0.05f, 0.5f) * (1f - Ramp(t, 2.45f, 3.1f));
                float w = (t > 0.55f && t < 2.45f) ? Mathf.Sin((t - 0.55f) / 0.95f * TAU) : 0f;
                ArmTo(r, true, new Vector3(30, 0, 95), new Vector3(0, 0, 55 + 22 * w), k);
                r.Head(0, 0, -6f * k + 2f * Mathf.Sin(TAU * t / 4f));
                r.Body(0, 0, -2f * k);
                SproutSway(r, 5f * Mathf.Sin(TAU * t / 2f) + 4f * w * k);
                r.SetFace(Bl(k > 0.2f ? Grin : Smile, t, 3.3f));
            });

            // 3. peek in from the left edge, pop out with a bounce
            A("03_peek_in", 4f, (r, t) =>
            {
                float k = Ramp(t, 1.3f, 2.2f), hop = Bump(t, 1.3f, 2.2f);
                float bounce = t > 2.2f ? Mathf.Abs(Mathf.Sin((t - 2.2f) * 7f)) * 0.05f * Mathf.Clamp01((3.4f - t) / 0.4f) : 0f;
                float wig = Mathf.Sin(t * 6f) * (1f - k);
                r.root.localPosition = new Vector3(Mathf.Lerp(-2.3f, 0f, k), 0.16f * hop + bounce, 0);
                r.root.localEulerAngles = new Vector3(0, 0, -16f * (1f - k));
                ArmTo(r, true, new Vector3(30, 0, 95), new Vector3(0, 0, 50 + 15 * wig), 1f - k);
                r.Head(0, 10f * (1f - k), -6f * (1f - k) + 3f * wig);
                SproutSway(r, 6f * Mathf.Sin(t * 5f));
                Face f = t < 2.1f ? F(Eye.Big, Eye.Big, Mouth.Smile) : t < 3.2f ? Happy : Grin;
                r.SetFace(Bl(f, t, 0.7f));
            });

            // 4. present to the screen's right / left (open palm), one proud nod
            void Present(string n, bool right)
            {
                A(n, 4f, (r, t) =>
                {
                    float k = Ramp(t, 0.15f, 0.85f), m = right ? 1f : -1f, nod = Bump(t, 1.4f, 2.1f);
                    r.root.localEulerAngles = new Vector3(0, -15f * m * k, 0);
                    ArmTo(r, right, new Vector3(20, 0, 70), new Vector3(20, 0, 40), k);
                    if (k > 0.5f) r.FlatPalm(right);
                    r.Head(-10f * nod, -10f * m * k, -3f * m * k);
                    SproutSway(r, 5f * Mathf.Sin(TAU * t / 2f));
                    r.SetFace(Bl(nod > 0.2f ? F(Eye.Happy, Eye.Happy, Mouth.Grin, blush: true) : Grin, t, 3.0f));
                });
            }
            Present("04a_point_right", true);
            Present("04b_point_left", false);

            // 5. talking (seamless loop)
            A("05_talking_loop", 4f, (r, t) =>
            {
                float a = TAU * t / 2f, slow = Mathf.Sin(TAU * t / 4f);
                r.Arm(true, 18, 0, 38, 20, 0, 30 + 12 * Mathf.Sin(a));
                r.Arm(false, 15, 0, 30, 15, 0, 18 + 10 * Mathf.Sin(a + 1.6f));
                r.Head(3f * Mathf.Sin(a + 0.7f), 0, 5f * slow);
                r.hips.localPosition = new Vector3(0, 0.66f + 0.008f * Mathf.Sin(a) * Mathf.Sin(a), 0);
                SproutSway(r, 5f * Mathf.Sin(TAU * t / 2f));
                int ph = Mathf.FloorToInt(t * 9f) % 3;
                r.SetFace(Bl(F(Eye.Open, Eye.Open, ph == 0 ? Mouth.O : ph == 1 ? Mouth.Grin : Mouth.Smile), t, 2.2f));
            });

            // 6. thinking: hand on chin, looks up, eyes side to side, then "aha!"
            A("06_thinking", 4.5f, (r, t) =>
            {
                float k = Ramp(t, 0.05f, 0.6f), aha = Ramp(t, 3.2f, 3.6f);
                var S = Vector3.Lerp(Vector3.Lerp(RestS, new Vector3(30, 0, 5), k), new Vector3(30, 0, 110), aha);
                var E = Vector3.Lerp(Vector3.Lerp(RestE, new Vector3(125, 0, -25), k), new Vector3(0, 0, 40), aha);
                ArmRaw(r, true, S, E);
                if (aha > 0.6f) r.Digit(true, true);
                float look = Ramp(t, 0.5f, 1.0f) * (1f - aha);
                float side = (t > 0.9f && t < 2.9f) ? Mathf.Sin((t - 0.9f) * Mathf.PI) : 0f;
                float tilt = Ramp(t, 2.6f, 3.0f) * (1f - aha);
                r.Head(8f * look + 4f * aha, 8f * look + 6f * side, 4f + 8f * tilt);
                r.Lift(0.05f * Bump(t, 3.2f, 3.7f));
                SproutSway(r, 4f * Mathf.Sin(TAU * t / 2.25f));
                bool idea = aha > 0.3f;
                r.SetFace(Bl(idea ? F(Eye.Big, Eye.Big, Mouth.Grin) : F(Eye.Open, Eye.Open, Mouth.Flat, brow: -8), t, 1.9f));
                if (!idea) for (int i = 0; i < 2; i++) r.eyeOpen[i].transform.localPosition += new Vector3(0.03f * side, 0.012f * look, 0);
                if (t > 0.8f && !idea) { Question(r); LastProp(r).position += new Vector3(0, 0.04f * Mathf.Sin(TAU * t), 0); LastProp(r).localScale = Vector3.one * Ramp(t, 0.8f, 1.1f); }
                if (idea) { Bulb(r); LastProp(r).localScale = Vector3.one * Ramp(aha, 0.3f, 0.8f); }
            });

            // 7. thumbs up + wink + small hop
            A("07_thumbs_up", 3.5f, (r, t) =>
            {
                float k = Ramp(t, 0.05f, 0.5f) * (1f - Ramp(t, 2.7f, 3.2f));
                ArmTo(r, true, new Vector3(30, 0, 30), new Vector3(4, 0, 95), k);
                if (k > 0.9f) ThumbUp(r, true);
                r.Head(0, 0, -6f * k);
                r.Lift(t > 0.6f && t < 1.9f ? Mathf.Abs(Mathf.Sin((t - 0.6f) * Mathf.PI / 0.65f)) * 0.05f : 0f);
                SproutSway(r, 5f * Mathf.Sin(TAU * t / 1.75f));
                bool wink = t > 0.9f && t < 1.6f;
                r.SetFace(wink ? Wink : (k > 0.5f ? F(Eye.Open, Eye.Open, Mouth.Grin, blush: true) : Smile));
                if (k > 0.9f && t > 0.7f && t < 2.0f) Exclaim(r);
            });

            // 8. celebrate: jump with arms up, soft landing, happy wiggle
            A("08_celebrate_jump", 3.5f, (r, t) =>
            {
                float pre = Bump(t, 0f, 0.4f);
                float air = (t > 0.4f && t < 1.1f) ? Mathf.Sin((t - 0.4f) / 0.7f * Mathf.PI) : 0f;
                float up = Ramp(t, 0.3f, 0.55f) * (1f - Ramp(t, 1.3f, 1.7f));
                float wb = Ramp(t, 1.3f, 1.6f) * (1f - Ramp(t, 2.8f, 3.3f));
                float wig = (t > 1.4f && t < 2.9f) ? Mathf.Sin((t - 1.4f) * 9f) * Mathf.Clamp01((2.9f - t) / 0.35f) : 0f;
                r.Lift(0.38f * air);
                r.Body(-6f * pre, 0, 8f * wig);
                var upS = new Vector3(25, 0, 120); var upE = new Vector3(0, 0, 15); var wE = new Vector3(0, 0, 30);
                ArmRaw(r, true, Vector3.Lerp(Vector3.Lerp(RestS, new Vector3(30, 0, 80 + 35 * wig), wb), upS, up), Vector3.Lerp(Vector3.Lerp(RestE, wE, wb), upE, up));
                ArmRaw(r, false, Vector3.Lerp(Vector3.Lerp(RestS, new Vector3(30, 0, 80 - 35 * wig), wb), upS, up), Vector3.Lerp(Vector3.Lerp(RestE, wE, wb), upE, up));
                r.Leg(false, -25f * air, 6f * air); r.Leg(true, 18f * air, 6f * air);
                r.Head(6f * up, 0, -6f * wig);
                SproutSway(r, 10f * air + 6f * wig);
                r.SetFace(t > 0.3f && t < 3.0f ? Happy : Grin);
                float cf = Ramp(t, 0.45f, 0.7f) * (1f - Ramp(t, 2.6f, 3.0f));
                if (cf > 0.01f) { Confetti(r, 0.85f + 0.3f * Ramp(t, 0.45f, 2.6f)); LastProp(r).localScale = Vector3.one * cf; }
            });

            // 9. calm breathing, eyes closed (seamless loop): in 0-2.5 s, out 2.5-5 s
            A("09_calm_breathing_loop", 5f, (r, t) =>
            {
                float s = 0.5f - 0.5f * Mathf.Cos(TAU * t / 5f);
                r.hips.localScale = new Vector3(1f + 0.03f * s, 1f + 0.02f * s, 1f + 0.03f * s);
                r.Arms(35, 0, -5, 65, 0, -35);
                r.Head(4f * s, 0, 0);
                SproutSway(r, 3f * Mathf.Sin(TAU * t / 5f));
                r.SetFace(Calm);
                for (int i = 0; i < 2; i++) r.cheek[i].localScale *= 1f + 0.35f * s;
                if (t > 2.9f && t < 4.6f) { Wind(r); LastProp(r).localScale = Vector3.one * Bump(t, 2.9f, 4.6f); }
            });

            // 10. heart in both hands, loving head tilt, floating hearts
            A("10_heart_hands", 4f, (r, t) =>
            {
                float k = Ramp(t, 0.1f, 0.8f), w = Mathf.Sin(TAU * t / 2f);
                ArmTo(r, false, new Vector3(40, 0, -12), new Vector3(70, 0, -25), k);
                ArmTo(r, true, new Vector3(40, 0, -12), new Vector3(70, 0, -25), k);
                r.Body(0, 0, 3f * w * k);
                r.Head(0, 0, (10f + 3f * w) * k);
                SproutSway(r, 5f * w);
                if (k > 0.5f) { HeartProp(r, Front(r)); LastProp(r).localScale = Vector3.one * Mathf.Lerp(0.3f, 1f, Ramp(k, 0.5f, 1f)) * (1f + 0.08f * Mathf.Sin(TAU * t * 1.5f)); }
                if (t > 1.0f) { FloatHearts(r); LastProp(r).position += new Vector3(0, 0.15f * (t - 1f) / 3f, 0); LastProp(r).localScale = Vector3.one * Ramp(t, 1.0f, 1.4f); }
                r.SetFace(k > 0.4f ? F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true) : Smile);
            });

            // 11. goodbye: wave, then a small bow
            A("11_goodbye_wave", 4.5f, (r, t) =>
            {
                float k = Ramp(t, 0.05f, 0.45f) * (1f - Ramp(t, 2.2f, 2.7f));
                float w = (t > 0.45f && t < 2.25f) ? Mathf.Sin((t - 0.45f) / 0.9f * TAU) : 0f;
                float bow = Bump(t, 2.75f, 3.9f);
                var foldS = new Vector3(35, 0, -5); var foldE = new Vector3(65, 0, -35);
                ArmRaw(r, true, Vector3.Lerp(Vector3.Lerp(RestS, new Vector3(30, 0, 95), k), foldS, bow), Vector3.Lerp(Vector3.Lerp(RestE, new Vector3(0, 0, 55 + 22 * w), k), foldE, bow));
                ArmTo(r, false, foldS, foldE, bow);
                r.Body(-16f * bow, 0, -2f * k);
                r.Leg(false, 16f * bow, 0); r.Leg(true, 16f * bow, 0);
                r.Head(-10f * bow, 0, -6f * k);
                SproutSway(r, 5f * Mathf.Sin(TAU * t / 2.25f) + 4f * w * k);
                r.SetFace(bow > 0.15f ? F(Eye.Happy, Eye.Happy, Mouth.Smile, blush: true) : Bl(Grin, t, 1.2f));
            });
            return L;
        }

        [MenuItem("Tools/Abber/5 - Record Motions (WebM)")]
        public static void RecordMotionsMenu()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            string back = SceneManager.GetActiveScene().path;
            var rig = BuildScene(false); // temporary, unsaved copy of the studio scene

            string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads", "Abber_Motions_WebM");
            Directory.CreateDirectory(dir);
            foreach (var old in Directory.GetFiles(dir, "*.webm")) File.Delete(old);

            var gsh = GameObject.Find("GroundShadow"); if (gsh != null) gsh.SetActive(false); // nothing on the green
            FrameBody();
            studioCam.backgroundColor = new Color(0f, 1f, 0f, 1f); // #00FF00
            const int VS = 1080, Fps = 30;
            var rt = new RenderTexture(VS, VS, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 8 };
            var tex = new Texture2D(VS, VS, TextureFormat.RGBA32, false, false);
            var motions = Motions(); int done = 0;
            try
            {
                for (int mi = 0; mi < motions.Count; mi++)
                {
                    var m = motions[mi]; int n = Mathf.RoundToInt(m.seconds * Fps);
                    var attr = new VideoTrackEncoderAttributes(new VP8EncoderAttributes { keyframeDistance = 15 })
                    {
                        frameRate = new MediaRational(Fps), width = VS, height = VS, includeAlpha = false, bitRateMode = VideoBitrateMode.High
                    };
                    using (var enc = new MediaEncoder(Path.Combine(dir, m.name + ".webm"), attr))
                    {
                        for (int i = 0; i < n; i++)
                        {
                            if (EditorUtility.DisplayCancelableProgressBar("Abber motions", m.name + "  (" + (mi + 1) + "/" + motions.Count + ")", (mi + (float)i / n) / motions.Count))
                                throw new OperationCanceledException();
                            rig.Reset();
                            m.apply(rig, i / (float)Fps);
                            studioCam.targetTexture = rt; studioCam.Render();
                            var prev = RenderTexture.active; RenderTexture.active = rt;
                            tex.ReadPixels(new Rect(0, 0, VS, VS), 0, 0); tex.Apply();
                            RenderTexture.active = prev; studioCam.targetTexture = null;
                            enc.AddFrame(tex);
                        }
                    }
                    done++;
                }
                Debug.Log("[Abber] Recorded " + done + " WebM clips of the studio mascot to " + dir);
            }
            catch (OperationCanceledException) { Debug.LogWarning("[Abber] Recording cancelled after " + done + " clips."); }
            catch (Exception ex) { Debug.LogError("[Abber] Motion recording failed: " + ex); }
            finally
            {
                EditorUtility.ClearProgressBar();
                rt.Release(); UnityEngine.Object.DestroyImmediate(rt); UnityEngine.Object.DestroyImmediate(tex);
                if (!string.IsNullOrEmpty(back)) EditorSceneManager.OpenScene(back, OpenSceneMode.Single);
            }
        }

    }
}
