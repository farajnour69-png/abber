"""
يطلّع مراجع كاميرا الدروس من فيديوهات الإشارات (بإذن جمعية أطفالنا وقناة تواصل
ومحمد مشتهى صاحب قناة Hamod Tv).

لكل إشارة إلها مقطع بـ lib/models/sign_clips.dart (نفس الدقايق اللي بيشوفها الطفل):
  بينزّل الفيديو (مرة وحدة) ← بيقرأ فريمات المقطع ← MediaPipe Hand Landmarker
  (نفس موديل التطبيق) ← 21 نقطة لكل إيد ← 10 فريمات أساسية ← assets/sign_refs/refs.json

التشغيل (من مجلد المشروع):
  python -m pip install mediapipe opencv-python-headless yt-dlp
  python tools/extract_sign_refs.py            # كل الإشارات
  python tools/extract_sign_refs.py alif ba    # إشارات معيّنة

المراجع اللي بتطلع من هون ما بتقارن مكان الإيد بالصورة ("p": 0)، لأن المؤدّي
بالفيديو واقف بمكان تاني عن الطفل قدّام الجوال. شاشة "تسجيل إشارات الكاميرا"
بالتطبيق بتضل لتصحيح أي إشارة أو لإشارات ما إلها فيديو.
"""

from __future__ import annotations

import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLIPS = ROOT / "lib" / "models" / "sign_clips.dart"
OUT = ROOT / "assets" / "sign_refs" / "refs.json"
CACHE = ROOT / "tools" / ".video_cache"
MODEL_URL = (
    "https://storage.googleapis.com/mediapipe-models/hand_landmarker/"
    "hand_landmarker/float16/latest/hand_landmarker.task"
)

FPS = 15  # فريمات بالثانية من المقطع
KEYFRAMES = 10  # نفس SignReference.fromRecording بالتطبيق

# فيديوهات فيها بطاقة بيضا (255) يسار الشاشة عليها صورة إيد ← MediaPipe كان
# بيحسبها إيد تانية. بكل فريم بنلاقي البطاقة (أكبر منطقة بيضا بأول 45% من
# العرض، الخلفية رمادي فاتح ~237) وبنغطّيها بلون الخلفية قبل التتبّع.
CARD_VIDEOS = {"QRGuMSPSGi8"}  # حروف Hamod Tv


def hide_card(frame):
    import cv2

    h, w = frame.shape[:2]
    left = frame[:, : int(0.45 * w)]
    white = (cv2.cvtColor(left, cv2.COLOR_BGR2GRAY) >= 250).astype("uint8")
    n, _, stats, _ = cv2.connectedComponentsWithStats(white)
    if n <= 1:
        return frame
    x, y, cw, ch, area = max(stats[1:], key=lambda s: s[4])
    if area < 0.01 * h * w:
        return frame
    pad = int(0.006 * w)
    frame[max(0, y - pad) : y + ch + pad, max(0, x - pad) : x + cw + pad] = 237
    return frame


def read_clips() -> dict[str, tuple[str, float, float]]:
    """المقاطع من sign_clips.dart: id ← (videoId, بداية, نهاية). بلا word_* (الكاميرا بتقيّم العنصر كامل)."""
    src = CLIPS.read_text(encoding="utf-8")
    consts = dict(re.findall(r"const (\w+) = '([\w-]{11})';", src))
    clips = {}
    for key, vid, start, end in re.findall(
        r"'([\w؀-ۿ]+)': \((\w+|'[\w-]{11}'), ([\d.]+), ([\d.]+)\)", src
    ):
        if key.startswith("word_"):
            continue
        video = vid.strip("'") if vid.startswith("'") else consts.get(vid)
        if video:
            clips[key] = (video, float(start), float(end))
    return clips


def download(video_id: str) -> Path:
    """فيديو بلا صوت لحد 720p (ما بدها ffmpeg)"""
    CACHE.mkdir(parents=True, exist_ok=True)
    out = CACHE / f"{video_id}.mp4"
    if out.exists():
        return out
    import yt_dlp

    opts = {
        "format": "bv*[ext=mp4][height<=720]/b[ext=mp4]",
        "outtmpl": str(out),
        "quiet": True,
        "no_warnings": True,
    }
    with yt_dlp.YoutubeDL(opts) as y:
        y.download([f"https://www.youtube.com/watch?v={video_id}"])
    return out


def model() -> Path:
    p = CACHE / "hand_landmarker.task"
    if not p.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(MODEL_URL, p)
    return p


def extract(path: Path, start: float, end: float, unit: str):
    """فريمات المقطع ← [(ms, [[(x,y,z)×21], ...])]"""
    import cv2
    import mediapipe as mp
    from mediapipe.tasks.python import BaseOptions, vision

    # الحروف والأرقام ثابتة: بنقص شوي من الطرفين عشان ما ناخد من الإشارة اللي قبل/بعد
    trim = 0.25 if unit in ("letter", "num") else 0.1
    a, b = start + trim, end - trim
    cap = cv2.VideoCapture(str(path))
    w = cap.get(cv2.CAP_PROP_FRAME_WIDTH)
    h = cap.get(cv2.CAP_PROP_FRAME_HEIGHT)
    opts = vision.HandLandmarkerOptions(
        base_options=BaseOptions(model_asset_path=str(model())),
        running_mode=vision.RunningMode.VIDEO,
        num_hands=2,
        min_hand_detection_confidence=0.5,
    )
    raw = []
    with vision.HandLandmarker.create_from_options(opts) as lm:
        t = a
        while t <= b:
            cap.set(cv2.CAP_PROP_POS_MSEC, t * 1000)
            ok, frame = cap.read()
            if not ok:
                break
            if path.stem in CARD_VIDEOS:
                frame = hide_card(frame)
            img = mp.Image(image_format=mp.ImageFormat.SRGB, data=cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
            ms = int(t * 1000)
            res = lm.detect_for_video(img, ms)
            hands = [[(p.x, p.y, p.z) for p in hand] for hand in res.hand_landmarks]
            raw.append((ms, hands))
            t += 1 / FPS
    cap.release()
    return raw, (w / h if h else 16 / 9)


def one_or_two(raw):
    """بالفيديو الإيد التانية أحيانًا مرتاحة تحت الصورة: إذا أغلب الفريمات بإيد وحدة،
    بناخد بكل فريم الإيد المرفوعة (الرسغ الأعلى)"""
    counts = [len(h) for _, h in raw if h]
    if not counts:
        return raw
    two = sum(1 for c in counts if c >= 2) > len(counts) / 2
    if two:
        return raw
    return [(ms, [min(h, key=lambda hand: hand[0][1])] if h else []) for ms, h in raw]


def _shape(hand, aspect):
    """نفس تطبيع التطبيق: الرسغ أصل، والحجم = رسغ ← مفصل الوسطى"""
    w, m = hand[0], hand[9]
    s = max(1e-3, (((m[0] - w[0]) * aspect) ** 2 + (m[1] - w[1]) ** 2) ** 0.5)
    return [((p[0] - w[0]) * aspect / s, (p[1] - w[1]) / s, (p[2] - w[2]) * aspect / s * 0.5) for p in hand]


def _dist(a, b):
    return sum(((x1 - x2) ** 2 + (y1 - y2) ** 2 + (z1 - z2) ** 2) ** 0.5 for (x1, y1, z1), (x2, y2, z2) in zip(a, b)) / 21


def stable(raw, aspect):
    """إشارة ثابتة (حرف/رقم): بنشيل فريمات الانتقال من/لـ الإشارة اللي قبل وبعد.
    بنلاقي الشكل الأكثر تكرارًا (medoid) وبناخد الفريمات القريبة منه بس."""
    frames = [(ms, h) for ms, h in raw if h]
    if len(frames) < 5:
        return raw
    shapes = [_shape(h[0], aspect) for _, h in frames]
    n = len(shapes)
    d = [[_dist(shapes[i], shapes[j]) for j in range(n)] for i in range(n)]
    med = min(range(n), key=lambda i: sum(d[i]))
    near = sorted(d[med])
    cut = max(0.15, near[n // 2])  # نص الفريمات الأقرب على الأقل
    kept = [frames[i] for i in range(n) if d[med][i] <= cut]
    return kept if len(kept) >= 3 else raw


def keyframes(raw, aspect):
    """نفس SignReference.fromRecording بالتطبيق"""
    i, j = 0, len(raw) - 1
    while i <= j and not raw[i][1]:
        i += 1
    while j >= i and not raw[j][1]:
        j -= 1
    kept = [r for r in raw[i : j + 1] if r[1]]
    if len(kept) < 3:
        return None
    t0, t1 = kept[0][0], kept[-1][0]
    frames = []
    for k in range(KEYFRAMES):
        t = t0 + (t1 - t0) * k / max(1, KEYFRAMES - 1)
        best = min(kept, key=lambda r: abs(r[0] - t))
        frames.append([[round(v, 3) for p in hand for v in p] for hand in best[1]])
    return {"a": round(aspect, 3), "d": t1 - t0, "p": 0, "f": frames}


def unit_of(key: str) -> str:
    if key.startswith("color_"):
        return "color"
    if key.startswith("num_"):
        return "num"
    if key.startswith("sent_"):
        return "sent"
    return "letter"


def main(only: list[str]):
    clips = read_clips()
    if only:
        clips = {k: v for k, v in clips.items() if k in only}
    refs = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() else {}
    ok, bad = 0, []
    for key, (vid, start, end) in clips.items():
        raw, aspect = extract(download(vid), start, end, unit_of(key))
        raw = one_or_two(raw)
        if unit_of(key) in ("letter", "num"):
            raw = stable(raw, aspect)
        ref = keyframes(raw, aspect)
        seen = sum(1 for _, h in raw if h)
        if ref is None:
            bad.append(key)
            print(f"✗ {key:14} ما بانت إيد كفاية ({seen}/{len(raw)} فريم)")
            continue
        refs[key] = ref
        ok += 1
        hands = max(len(f) for f in ref["f"])
        print(f"✓ {key:14} {seen}/{len(raw)} فريم فيه إيد · {hands} إيد · {ref['d']} ms")
    OUT.write_text(json.dumps(refs, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"\nانحفظ {ok} مرجع ← {OUT.relative_to(ROOT)}")
    if bad:
        print("بدها تسجيل يدوي بالتطبيق:", " ".join(bad))


if __name__ == "__main__":
    main(sys.argv[1:])
