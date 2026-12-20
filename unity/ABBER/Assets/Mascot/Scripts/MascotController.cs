using System;
using System.Collections.Generic;
using UnityEngine;

/// <summary>
/// Animates the Abber mascot procedurally: gestures (body + arms + fingers), facial expressions,
/// blinking, breathing, idle actions, talking and look-at.
/// Rig references are filled by MascotBuilder (Tools/Abber/Build Mascot).
/// Axis notes: the mascot faces -Z (the camera). Arm poses are written for the LEFT arm and mirrored for the right.
/// </summary>
public class MascotController : MonoBehaviour
{
    [Serializable]
    public class ArmRig
    {
        public Transform shoulder, elbow, wrist;
        /// <summary>12 joints: index 1-3, middle 1-3, ring 1-3, pinky 1-3</summary>
        public Transform[] fingers;
        /// <summary>3 joints</summary>
        public Transform[] thumb;
        /// <summary>+1 = character's left, -1 = character's right</summary>
        public float side = 1;
    }

    public enum Gesture
    {
        None, Wave, Welcome, Bye, Thanks, Cheer, Dance, Clap, ThumbsUp, Encourage, Nod, ShakeHead,
        Love, Hug, Sad, Angry, Scared, Shy, Sleepy, Worried, Breathe, Meditate, LookAtMe, Think,
        Point, PointLeft, PointUp, PointDown, LookAround, Trophy
    }

    public enum Expression { Neutral, Happy, BigSmile, Surprised, Sad, Thinking, Angry, Scared, Shy, Sleepy, Love, Calm, Worried }

    [Header("Rig (filled by MascotBuilder)")]
    public Transform hips;
    public Transform chest, head, tuft;
    public Transform eyeL, eyeR, browL, browR, cheekL, cheekR;
    public Transform mouth, mouthOpen, tongue;
    public Transform legL, legR;
    public ArmRig armL = new ArmRig(), armR = new ArmRig { side = -1 };
    public Transform trophy;

    [Header("Behaviour")]
    public bool idleActions = true;
    public bool showTestButtons = true;
    public bool talking;
    [Range(1, 30)] public float blendSpeed = 10f;

    /// <summary>"ready" is sent by the bridge; this sends "gestureFinished:&lt;name&gt;", "idle", "tapped".</summary>
    public event Action<string> OnUnityEvent;

    public Gesture CurrentGesture => gesture;
    public Expression CurrentExpression { get; private set; } = Expression.Happy;

    // ------------------------------------------------------------------ state
    Gesture gesture = Gesture.None;
    float gTime, gHold, clock, idleTimer = 6f, nextBlink = 2f, blinkT = -1f;
    Expression baseExpression = Expression.Happy;
    bool hasExpressionOverride;
    Vector2 look;
    bool frownNow;
    readonly Queue<Gesture> queue = new Queue<Gesture>();
    readonly Dictionary<Transform, Quaternion> restRot = new Dictionary<Transform, Quaternion>();
    readonly Dictionary<Transform, Vector3> restPos = new Dictionary<Transform, Vector3>();
    readonly Dictionary<Transform, Vector3> restScale = new Dictionary<Transform, Vector3>();

    static readonly float[] FingerAngles = { 55f, 75f, 50f };
    static readonly float[] ThumbAngles = { 35f, 45f, 40f };

    // ------------------------------------------------------------------ pose data
    struct ArmP
    {
        public Vector3 sh, el, wr;
        public float i, m, r, p, th; // finger curl 0..1 (index, middle, ring, pinky, thumb)
    }

    struct Pose
    {
        public ArmP L, R;
        public Vector3 hipPos, hipRot, chest, head, legL, legR;
        public float trophyLift; // <0 = hidden
    }

    struct FaceP
    {
        public float eye, brow, browY, open, width, cheek;
        public bool frown;
        public FaceP(float eye, float brow, float browY, float open, float width, bool frown, float cheek = 1f)
        { this.eye = eye; this.brow = brow; this.browY = browY; this.open = open; this.width = width; this.frown = frown; this.cheek = cheek; }
    }

    // ------------------------------------------------------------------ public API
    public void Play(Gesture g, float holdSeconds = 0f)
    {
        queue.Clear();
        StartGesture(g, holdSeconds);
    }

    public void Play(string name, float holdSeconds = 0f)
    {
        if (TryParse(name, out Gesture g)) Play(g, holdSeconds);
        else Debug.LogWarning("[Abber] Unknown gesture: " + name);
    }

    /// <summary>Keeps the gesture until another one is played (e.g. Match the Feeling).</summary>
    public void Hold(Gesture g) => Play(g, float.PositiveInfinity);

    public void PlaySequence(IEnumerable<string> names)
    {
        queue.Clear();
        foreach (var n in names)
            if (TryParse(n.Trim(), out Gesture g)) queue.Enqueue(g);
        if (queue.Count > 0) StartGesture(queue.Dequeue(), 0f);
    }

    public void SetExpression(Expression e)
    {
        baseExpression = e;
        hasExpressionOverride = true;
    }

    public void SetExpression(string name)
    {
        if (Enum.TryParse(name, true, out Expression e)) SetExpression(e);
        else Debug.LogWarning("[Abber] Unknown expression: " + name);
    }

    /// <summary>x,y in -1..1 (x right, y up). Use ClearLook() to return to center.</summary>
    public void LookAt(float x, float y) => look = new Vector2(Mathf.Clamp(x, -1, 1), Mathf.Clamp(y, -1, 1));
    public void ClearLook() => look = Vector2.zero;

    public void OnTapped()
    {
        OnUnityEvent?.Invoke("tapped");
        if (gesture == Gesture.None) StartGesture(Gesture.Wave, 0f);
    }

    public static string NameOf(Gesture g)
    {
        var s = g.ToString();
        return char.ToLowerInvariant(s[0]) + s.Substring(1);
    }

    static bool TryParse(string name, out Gesture g) => Enum.TryParse(name, true, out g);

    // ------------------------------------------------------------------ lifecycle
    void Awake() => CacheRest();

    void Update() => Tick(Time.deltaTime);

    /// <summary>Advance the animation manually (also used by editor tools).</summary>
    public void Tick(float dt)
    {
        CacheRest();
        clock += dt;
        gTime += dt;

        // gesture end / queue / idle actions
        if (gesture != Gesture.None && gTime >= Duration(gesture) + gHold)
        {
            var done = gesture;
            gesture = Gesture.None;
            OnUnityEvent?.Invoke("gestureFinished:" + NameOf(done));
            if (queue.Count > 0) StartGesture(queue.Dequeue(), 0f);
            else OnUnityEvent?.Invoke("idle");
        }
        if (gesture == Gesture.None && idleActions)
        {
            idleTimer -= dt;
            if (idleTimer <= 0f)
            {
                Gesture[] options = { Gesture.Nod, Gesture.LookAround, Gesture.Wave, Gesture.Think };
                StartGesture(options[UnityEngine.Random.Range(0, options.Length)], 0f);
                idleTimer = UnityEngine.Random.Range(7f, 12f);
            }
        }
        else idleTimer = Mathf.Max(idleTimer, 6f);

        float k = 1f - Mathf.Exp(-blendSpeed * dt);
        var pose = Evaluate(gesture, gTime);
        ApplyPose(pose, k);

        CurrentExpression = hasExpressionOverride || gesture == Gesture.None ? baseExpression : ExpressionFor(gesture);
        ApplyFace(Face(CurrentExpression), k, dt);
    }

    void StartGesture(Gesture g, float hold)
    {
        gesture = g;
        gTime = 0f;
        gHold = hold;
        hasExpressionOverride = false;
    }

    // ------------------------------------------------------------------ gestures
    static float Duration(Gesture g)
    {
        switch (g)
        {
            case Gesture.None: return 0f;
            case Gesture.Nod: case Gesture.ShakeHead: return 1.4f;
            case Gesture.ThumbsUp: case Gesture.Point: case Gesture.PointLeft:
            case Gesture.PointUp: case Gesture.PointDown: return 2f;
            case Gesture.Dance: case Gesture.LookAround: case Gesture.Sleepy: return 3.2f;
            case Gesture.Breathe: case Gesture.Meditate: return 9.6f;
            case Gesture.Trophy: return 3f;
            default: return 2.4f;
        }
    }

    static Expression ExpressionFor(Gesture g)
    {
        switch (g)
        {
            case Gesture.Welcome: case Gesture.Cheer: case Gesture.Dance: case Gesture.Clap:
            case Gesture.Encourage: case Gesture.Trophy: return Expression.BigSmile;
            case Gesture.Love: case Gesture.Hug: return Expression.Love;
            case Gesture.Sad: return Expression.Sad;
            case Gesture.Angry: return Expression.Angry;
            case Gesture.Scared: return Expression.Scared;
            case Gesture.Shy: return Expression.Shy;
            case Gesture.Sleepy: return Expression.Sleepy;
            case Gesture.Worried: return Expression.Worried;
            case Gesture.Breathe: case Gesture.Meditate: return Expression.Calm;
            case Gesture.Think: case Gesture.LookAround: return Expression.Thinking;
            case Gesture.ShakeHead: return Expression.Neutral;
            default: return Expression.Happy;
        }
    }

    // arm helper (LEFT-arm space; mirrored for the right arm)
    // shx: swing forward (+) ; shz: raise outward (+) / across the body (-) ; elx: bend forearm forward ; elz: bend sideways
    // wry: -90 turns the palm to face the camera ; curl: fingers 0 = open, 1 = fist ; thumb: 0 = out, 1 = tucked
    static ArmP A(float shx, float shz, float elx, float elz = 0f, float wry = 0f, float curl = 0.3f, float thumb = 0.2f)
        => new ArmP
        {
            sh = new Vector3(shx, 0, shz), el = new Vector3(elx, 0, elz), wr = new Vector3(0, wry, 0),
            i = curl, m = curl, r = curl, p = curl, th = thumb
        };

    static ArmP IndexOut(ArmP a) { a.i = 0f; a.m = a.r = a.p = 1f; a.th = 0.9f; return a; }
    static ArmP RestArm() => A(0, 10, 15);
    static float Fade(float t, float len) => Mathf.Clamp01((len - t) / 0.35f) * Mathf.Clamp01(t / 0.2f);

    Pose Evaluate(Gesture g, float t)
    {
        var p = new Pose { L = RestArm(), R = RestArm(), trophyLift = -1f };
        float breath = Mathf.Sin(clock * 1.7f);
        p.chest = new Vector3(breath * 1.2f, 0, 0);
        p.head = new Vector3(0, Mathf.Sin(clock * 0.5f) * 3f, Mathf.Sin(clock * 0.37f) * 2f);
        p.hipPos = new Vector3(0, breath * 0.006f, 0);
        p.L.sh.z += breath; p.R.sh.z += breath;
        float len = Duration(g), w, b;

        switch (g)
        {
            case Gesture.Wave:
            case Gesture.Bye:
                w = Mathf.Sin(t * (g == Gesture.Bye ? 7f : 10f));
                p.R = A(0, 150, 0, 20 + 22 * w, -90, 0f, 0f);
                p.head.z += 6; p.hipRot.z = -2f;
                break;

            case Gesture.Welcome:
                p.L = p.R = A(15, 55, 10, 15, -90, 0.05f, 0.1f);
                p.hipPos.y += Mathf.Abs(Mathf.Sin(t * 5f)) * 0.04f * Fade(t, 1.3f);
                p.head.x += 5;
                break;

            case Gesture.Thanks:
                p.L = p.R = A(55, -15, 85, 0, 0, 0.2f, 0.1f);
                b = Mathf.Sin(Mathf.Clamp01(t / 1.2f) * Mathf.PI);
                p.head.x -= 14 * b; p.chest.x -= 6 * b;
                break;

            case Gesture.Cheer:
                w = Mathf.Abs(Mathf.Sin(t * 7f));
                p.L = p.R = A(0, 160 - 15 * w, 0, 15, 0, 1f, 0.9f);
                p.hipPos.y += w * 0.08f * Fade(t, len);
                p.head.x += 8;
                break;

            case Gesture.Dance:
                w = Mathf.Sin(t * 6f);
                p.hipRot.z = 6 * w; p.hipPos.x = 0.04f * w;
                p.L = A(20, 90 + 50 * w, 30, 0, 0, 0.2f, 0.2f);
                p.R = A(20, 90 - 50 * w, 30, 0, 0, 0.2f, 0.2f);
                p.head.z -= 8 * w;
                p.hipPos.y += Mathf.Abs(Mathf.Sin(t * 12f)) * 0.03f;
                break;

            case Gesture.Clap:
                w = Mathf.Abs(Mathf.Sin(t * 8f));
                p.L = p.R = A(65, -18 + 16 * w, 35, 0, 0, 0.1f, 0.1f);
                p.head.x += 4;
                break;

            case Gesture.ThumbsUp:
                p.R = A(40, 15, 75, 0, 0, 1f, 0f);
                p.head.z += 5; p.hipRot.z = -2f;
                break;

            case Gesture.Encourage:
                w = Mathf.Sin(t * 9f);
                p.L = p.R = A(25, 25, 100 + 20 * w, 0, 0, 1f, 0.9f);
                p.hipPos.y += Mathf.Max(0, w) * 0.03f;
                break;

            case Gesture.Nod:
                p.head.x += 14 * Mathf.Sin(t * 9f) * Fade(t, len);
                break;

            case Gesture.ShakeHead:
                p.head.y += 22 * Mathf.Sin(t * 10f) * Fade(t, len);
                break;

            case Gesture.Love:
                w = Mathf.Sin(t * 3f);
                p.L = p.R = A(60, -35, 70, 0, 0, 0.3f, 0.3f);
                p.hipRot.z = 5 * w; p.head.z -= 8 * w;
                break;

            case Gesture.Hug:
                b = Mathf.SmoothStep(0, 1, Mathf.PingPong(t * 0.9f, 1f));
                p.L = p.R = A(70, Mathf.Lerp(45, -30, b), Mathf.Lerp(10, 50, b), 0, 0, 0.2f, 0.2f);
                p.hipRot.z = 4 * Mathf.Sin(t * 2.5f);
                break;

            case Gesture.Sad:
                p.head.x -= 18; p.chest.x -= 8;
                p.L = p.R = A(5, 3, 10, 0, 0, 0.4f, 0.3f);
                p.hipPos.y -= 0.01f;
                break;

            case Gesture.Angry:
                w = Mathf.Sin(t * 30f) * Fade(t, len);
                p.L = p.R = A(15, 28, 35, 0, 0, 1f, 0.9f);
                p.chest.x -= 6; p.head.x -= 6; p.hipRot.y = 2 * w;
                break;

            case Gesture.Scared:
                w = Mathf.Sin(t * 40f) * 1.5f;
                p.L = p.R = A(75, -8, 95, 0, -90, 0f, 0f);
                p.chest.x += 6 + w; p.head.x += 3;
                p.hipPos.z = 0.05f;
                break;

            case Gesture.Shy:
                p.R = A(60, -25, 110, 0, 0, 0.5f, 0.4f);
                p.L = A(20, -20, 40, 0, 0, 0.4f, 0.3f);
                p.head.z += 12; p.head.x -= 10;
                p.hipRot.y = 8 * Mathf.Sin(t * 2f);
                break;

            case Gesture.Sleepy:
                b = Mathf.Sin(Mathf.Clamp01(t / 1.6f) * Mathf.PI); // yawn
                p.R = Lerp(RestArm(), A(60, -25, 110, 0, 0, 0.3f, 0.3f), b);
                p.head.z += 14; p.head.x -= 10 - 14 * b;
                break;

            case Gesture.Worried:
                p.L = p.R = A(50, -28, 75, 0, 0, 0.7f, 0.5f);
                p.head.x -= 6; p.head.y += 8 * Mathf.Sin(t * 2f);
                break;

            case Gesture.Breathe:
                b = 0.5f - 0.5f * Mathf.Cos(t * 1.3f);
                p.L = p.R = A(10 * b, 12 + 55 * b, 15, 0, 0, 0.2f, 0.2f);
                p.chest.x += 6 * b; p.head.x += 6 * b;
                p.hipPos.y += 0.02f * b;
                break;

            case Gesture.Meditate:
                b = 0.5f - 0.5f * Mathf.Cos(t * 1.3f);
                p.hipPos.y = -0.22f + 0.01f * b;
                p.legL = new Vector3(85, 0, 25); p.legR = new Vector3(85, 0, 25);
                p.L = p.R = A(30 + 4 * b, 30, 30, 0, 0, 0.3f, 0.2f);
                p.chest.x += 4 * b; p.head.x += 3 * b;
                break;

            case Gesture.LookAtMe:
                p.R = t < 1.1f ? IndexOut(A(65, -20, 105)) : IndexOut(A(85, 0, 0));
                break;

            case Gesture.Think:
                p.R = A(55, -22, 120, 0, 0, 0.7f, 0.6f);
                p.L = A(35, -30, 70, 0, 0, 0.4f, 0.3f);
                p.head.z += 10; p.head.x += 6;
                break;

            case Gesture.Point:
                p.R = IndexOut(A(10, 85, 0));
                p.head.y += 25;
                break;

            case Gesture.PointLeft:
                p.L = IndexOut(A(10, 85, 0));
                p.head.y -= 25;
                break;

            case Gesture.PointUp:
                p.R = IndexOut(A(0, 165, 0, 10));
                p.head.x += 15;
                break;

            case Gesture.PointDown:
                p.R = IndexOut(A(35, 20, 0));
                p.head.x -= 15;
                break;

            case Gesture.LookAround:
                p.head.y += 35 * Mathf.Sin(t * 2.2f) * Fade(t, len);
                p.R = A(65, -25, 115, 0, -90, 0f, 0f); // hand over the eyes
                break;

            case Gesture.Trophy:
                b = Mathf.SmoothStep(0, 1, t / 0.8f);
                p.L = p.R = A(70 + 35 * b, -12, 30 + 20 * b, 0, 0, 0.9f, 0.8f);
                p.trophyLift = b;
                p.hipPos.y += t > 0.8f ? Mathf.Abs(Mathf.Sin((t - 0.8f) * 7f)) * 0.04f : 0f;
                break;
        }

        p.head.y += look.x * 25f;
        p.head.x += look.y * 15f;
        return p;
    }

    static ArmP Lerp(ArmP a, ArmP b, float t) => new ArmP
    {
        sh = Vector3.Lerp(a.sh, b.sh, t), el = Vector3.Lerp(a.el, b.el, t), wr = Vector3.Lerp(a.wr, b.wr, t),
        i = Mathf.Lerp(a.i, b.i, t), m = Mathf.Lerp(a.m, b.m, t), r = Mathf.Lerp(a.r, b.r, t),
        p = Mathf.Lerp(a.p, b.p, t), th = Mathf.Lerp(a.th, b.th, t)
    };

    // ------------------------------------------------------------------ expressions
    static FaceP Face(Expression e)
    {
        switch (e)
        {
            case Expression.Happy:     return new FaceP(1f,    0f,   0.01f, 0.8f,  1f,    false);
            case Expression.BigSmile:  return new FaceP(0.85f, -4f,  0.02f, 1.2f,  1.12f, false, 1.15f);
            case Expression.Surprised: return new FaceP(1.15f, 0f,   0.04f, 1.0f,  0.6f,  false);
            case Expression.Sad:       return new FaceP(0.85f, -18f, 0f,    0.35f, 0.8f,  true);
            case Expression.Thinking:  return new FaceP(0.9f,  8f,   0.01f, 0.2f,  0.6f,  false);
            case Expression.Angry:     return new FaceP(0.8f,  22f,  -0.02f, 0.45f, 0.9f, true);
            case Expression.Scared:    return new FaceP(1.15f, -15f, 0.03f, 0.6f,  0.7f,  true);
            case Expression.Shy:       return new FaceP(0.7f,  -8f,  0f,    0.3f,  0.7f,  false, 1.4f);
            case Expression.Sleepy:    return new FaceP(0.35f, -5f,  -0.01f, 0.25f, 0.6f, false);
            case Expression.Love:      return new FaceP(0.6f,  0f,   0.02f, 0.9f,  1f,    false, 1.35f);
            case Expression.Calm:      return new FaceP(0.45f, 0f,   0f,    0.3f,  0.8f,  false);
            case Expression.Worried:   return new FaceP(1f,    -18f, 0.02f, 0.3f,  0.7f,  true);
            default:                   return new FaceP(1f,    0f,   0f,    0.35f, 1f,    false);
        }
    }

    void ApplyFace(FaceP f, float k, float dt)
    {
        // blinking
        nextBlink -= dt;
        if (nextBlink <= 0f) { blinkT = 0f; nextBlink = UnityEngine.Random.Range(2f, 5f); }
        float blink = 1f;
        if (blinkT >= 0f)
        {
            blinkT += dt;
            blink = 1f - Mathf.Sin(Mathf.Clamp01(blinkT / 0.15f) * Mathf.PI);
            if (blinkT > 0.15f) blinkT = -1f;
        }
        float eye = Mathf.Max(0.06f, f.eye * blink);
        ScaleY(eyeL, eye, k); ScaleY(eyeR, eye, k);

        Rot(browL, new Vector3(0, 0, f.brow), k);
        Rot(browR, new Vector3(0, 0, -f.brow), k);
        MoveY(browL, f.browY, k); MoveY(browR, f.browY, k);

        if (mouth && restRot.ContainsKey(mouth) && frownNow != f.frown)
        {
            frownNow = f.frown;
            mouth.localRotation = restRot[mouth] * Quaternion.Euler(0, 0, f.frown ? 180f : 0f);
            if (tongue) tongue.gameObject.SetActive(!f.frown);
        }
        float open = f.open;
        if (talking) open *= 0.5f + 0.7f * Mathf.Abs(Mathf.Sin(clock * 14f));
        if (mouthOpen && restScale.ContainsKey(mouthOpen))
            mouthOpen.localScale = Vector3.Lerp(mouthOpen.localScale,
                Vector3.Scale(restScale[mouthOpen], new Vector3(f.width, Mathf.Max(0.15f, open), 1f)), k);

        Scale(cheekL, f.cheek, k); Scale(cheekR, f.cheek, k);
        if (tuft && restRot.ContainsKey(tuft))
            tuft.localRotation = restRot[tuft] * Quaternion.Euler(0, 0, Mathf.Sin(clock * 3f) * 5f);
    }

    // ------------------------------------------------------------------ apply
    void ApplyPose(Pose p, float k)
    {
        if (hips && restPos.ContainsKey(hips))
            hips.localPosition = Vector3.Lerp(hips.localPosition, restPos[hips] + p.hipPos, k);
        Rot(hips, p.hipRot, k);
        Rot(chest, p.chest, k);
        Rot(head, p.head, k);
        Rot(legL, p.legL, k);
        Rot(legR, Mirror(p.legR), k);
        ApplyArm(armL, p.L, k);
        ApplyArm(armR, p.R, k);

        if (trophy)
        {
            bool show = p.trophyLift >= 0f;
            if (trophy.gameObject.activeSelf != show) trophy.gameObject.SetActive(show);
            if (show && restPos.ContainsKey(trophy))
                trophy.localPosition = restPos[trophy] + new Vector3(0, 0.3f * p.trophyLift, -0.05f * p.trophyLift);
        }
    }

    void ApplyArm(ArmRig a, ArmP p, float k)
    {
        if (a == null || !a.shoulder) return;
        float s = a.side >= 0 ? 1f : -1f;
        Vector3 M(Vector3 v) => s > 0 ? v : Mirror(v);
        Rot(a.shoulder, M(p.sh), k);
        Rot(a.elbow, M(p.el), k);
        Rot(a.wrist, M(p.wr), k);

        float[] curls = { p.i, p.m, p.r, p.p };
        if (a.fingers != null)
            for (int f = 0; f < 4; f++)
                for (int j = 0; j < 3; j++)
                {
                    int idx = f * 3 + j;
                    if (idx < a.fingers.Length) Rot(a.fingers[idx], new Vector3(0, 0, -curls[f] * FingerAngles[j] * s), k);
                }
        if (a.thumb != null)
            for (int j = 0; j < a.thumb.Length && j < ThumbAngles.Length; j++)
                Rot(a.thumb[j], new Vector3(0, 0, -p.th * ThumbAngles[j] * s), k);
    }

    static Vector3 Mirror(Vector3 v) => new Vector3(v.x, -v.y, -v.z);

    void Rot(Transform t, Vector3 euler, float k)
    {
        if (!t || !restRot.TryGetValue(t, out var r)) return;
        t.localRotation = Quaternion.Slerp(t.localRotation, r * Quaternion.Euler(euler), k);
    }

    void ScaleY(Transform t, float y, float k)
    {
        if (!t || !restScale.TryGetValue(t, out var s)) return;
        t.localScale = Vector3.Lerp(t.localScale, new Vector3(s.x, s.y * y, s.z), Mathf.Max(k, 0.5f));
    }

    void Scale(Transform t, float f, float k)
    {
        if (!t || !restScale.TryGetValue(t, out var s)) return;
        t.localScale = Vector3.Lerp(t.localScale, s * f, k);
    }

    void MoveY(Transform t, float y, float k)
    {
        if (!t || !restPos.TryGetValue(t, out var p)) return;
        t.localPosition = Vector3.Lerp(t.localPosition, p + Vector3.up * y, k);
    }

    void CacheRest()
    {
        void C(Transform t)
        {
            if (!t || restRot.ContainsKey(t)) return;
            restRot[t] = t.localRotation;
            restPos[t] = t.localPosition;
            restScale[t] = t.localScale;
        }
        C(hips); C(chest); C(head); C(tuft); C(legL); C(legR);
        C(eyeL); C(eyeR); C(browL); C(browR); C(cheekL); C(cheekR);
        C(mouth); C(mouthOpen); C(trophy);
        foreach (var a in new[] { armL, armR })
        {
            if (a == null) continue;
            C(a.shoulder); C(a.elbow); C(a.wrist);
            if (a.fingers != null) foreach (var f in a.fingers) C(f);
            if (a.thumb != null) foreach (var f in a.thumb) C(f);
        }
    }

    // ------------------------------------------------------------------ test buttons (Play mode)
    Vector2 scroll;
    void OnGUI()
    {
        if (!showTestButtons || !Application.isEditor) return;
        float sc = Mathf.Max(1f, Screen.height / 900f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(sc, sc, 1));
        GUILayout.BeginArea(new Rect(10, 10, 300, Screen.height / sc - 20), GUI.skin.box);
        scroll = GUILayout.BeginScrollView(scroll);
        GUILayout.Label("Gestures (" + NameOf(gesture) + ")");
        foreach (Gesture g in Enum.GetValues(typeof(Gesture)))
            if (g != Gesture.None && GUILayout.Button(g.ToString())) Play(g);
        GUILayout.Space(8);
        GUILayout.Label("Expressions");
        foreach (Expression e in Enum.GetValues(typeof(Expression)))
            if (GUILayout.Button(e.ToString())) { Play(Gesture.None); SetExpression(e); }
        talking = GUILayout.Toggle(talking, " Talking");
        GUILayout.EndScrollView();
        GUILayout.EndArea();
    }
}
