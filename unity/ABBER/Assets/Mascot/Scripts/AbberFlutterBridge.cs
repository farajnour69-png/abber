using System;
using System.Globalization;
using System.Reflection;
using UnityEngine;

/// <summary>
/// Receives commands from Flutter:  postMessage("AbberBridge", "Receive", "&lt;command&gt;")
///
///   gesture:wave            gesture:sad@3 (hold 3 s extra)      hold:angry (keep until next)
///   expression:happy        sequence:wave,nod,cheer             talk:on | talk:off
///   look:0.5,-0.2  | look:  bg:#E8F8F7 | bg:transparent          framing:full|face|card|seated
///   idle:on | idle:off      tap                                 stop
///
/// Sends to Flutter: ready, idle, tapped, gestureFinished:&lt;name&gt;
/// Works with flutter_unity_widget(_2) through reflection, so it compiles even before that package is imported.
/// </summary>
public class AbberFlutterBridge : MonoBehaviour
{
    public MascotController mascot;
    public Camera cam;

    void Awake()
    {
        gameObject.name = "AbberBridge";
        if (!mascot) mascot = FindFirstObjectByType<MascotController>();
        if (!cam) cam = Camera.main;
    }

    void Start()
    {
        if (mascot) mascot.OnUnityEvent += Send;
        Send("ready");
    }

    void OnDestroy()
    {
        if (mascot) mascot.OnUnityEvent -= Send;
    }

    /// <summary>Entry point for Flutter. Several commands can be joined with ';'.</summary>
    public void Receive(string message)
    {
        if (string.IsNullOrWhiteSpace(message) || !mascot) return;
        foreach (var part in message.Split(';'))
            Handle(part.Trim());
    }

    void Handle(string msg)
    {
        if (msg.Length == 0) return;
        int c = msg.IndexOf(':');
        string key = (c < 0 ? msg : msg.Substring(0, c)).Trim().ToLowerInvariant();
        string val = c < 0 ? "" : msg.Substring(c + 1).Trim();

        switch (key)
        {
            case "gesture":
            {
                float hold = 0f;
                int at = val.IndexOf('@');
                if (at >= 0)
                {
                    float.TryParse(val.Substring(at + 1), NumberStyles.Float, CultureInfo.InvariantCulture, out hold);
                    val = val.Substring(0, at);
                }
                mascot.Play(val, hold);
                break;
            }
            case "hold":
                if (Enum.TryParse(val, true, out MascotController.Gesture g)) mascot.Hold(g);
                break;
            case "expression": mascot.SetExpression(val); break;
            case "sequence": mascot.PlaySequence(val.Split(',')); break;
            case "talk": mascot.talking = val == "on" || val == "true" || val == "1"; break;
            case "idle": mascot.idleActions = !(val == "off" || val == "false" || val == "0"); break;
            case "tap": mascot.OnTapped(); break;
            case "stop": mascot.Play(MascotController.Gesture.None); break;
            case "look":
            {
                var xy = val.Split(',');
                if (xy.Length == 2 &&
                    float.TryParse(xy[0], NumberStyles.Float, CultureInfo.InvariantCulture, out float x) &&
                    float.TryParse(xy[1], NumberStyles.Float, CultureInfo.InvariantCulture, out float y))
                    mascot.LookAt(x, y);
                else mascot.ClearLook();
                break;
            }
            case "bg": SetBackground(val); break;
            case "framing": SetFraming(val); break;
            default: Debug.LogWarning("[Abber] Unknown command: " + msg); break;
        }
    }

    void SetBackground(string val)
    {
        if (!cam) return;
        cam.clearFlags = CameraClearFlags.SolidColor;
        if (val == "transparent" || val == "none") { cam.backgroundColor = new Color(0, 0, 0, 0); return; }
        if (!val.StartsWith("#")) val = "#" + val;
        if (ColorUtility.TryParseHtmlString(val, out var col)) cam.backgroundColor = col;
    }

    /// <summary>full = whole body, face = head close-up, card = head + chest, seated = for meditate/sit poses.</summary>
    public void SetFraming(string mode)
    {
        if (!cam) return;
        Vector3 pos, target;
        switch (mode)
        {
            case "face":   pos = new Vector3(0, 1.5f, -2.4f); target = new Vector3(0, 1.45f, 0); break;
            case "card":   pos = new Vector3(0, 1.3f, -3.6f); target = new Vector3(0, 1.25f, 0); break;
            case "seated": pos = new Vector3(0, 0.95f, -4.4f); target = new Vector3(0, 0.95f, 0); break;
            default:       pos = new Vector3(0, 1.15f, -5f);  target = new Vector3(0, 1.15f, 0); break;
        }
        cam.transform.position = pos;
        cam.transform.LookAt(target);
    }

    // ---------------------------------------------------------------- Unity -> Flutter
    static PropertyInfo instanceProp;
    static FieldInfo instanceField;
    static MethodInfo sendMethod;
    static bool searched;

    void Send(string message)
    {
        if (!searched)
        {
            searched = true;
            foreach (var asm in AppDomain.CurrentDomain.GetAssemblies())
            {
                var t = asm.GetType("FlutterUnityIntegration.UnityMessageManager");
                if (t == null) continue;
                const BindingFlags F = BindingFlags.Public | BindingFlags.Static;
                instanceProp = t.GetProperty("Instance", F);
                instanceField = t.GetField("Instance", F);
                sendMethod = t.GetMethod("SendMessageToFlutter", new[] { typeof(string) });
                break;
            }
        }
        object mgr = instanceProp != null ? instanceProp.GetValue(null) : instanceField?.GetValue(null);
        if (sendMethod != null && mgr != null) sendMethod.Invoke(mgr, new object[] { message });
        else Debug.Log("[Abber → Flutter] " + message);
    }
}
