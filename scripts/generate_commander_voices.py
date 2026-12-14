"""
Generate nation-themed commander victory & defeat voice lines using Gemini 3.8 Flash TTS.
Usage:
  pip install google-genai
  set GEMINI_API_KEY=your_api_key
  python scripts/generate_commander_voices.py
"""

import hashlib
import json
import os
import sys
import time
import wave
from pathlib import Path
from google import genai
from google.genai import types
from google.genai.errors import ClientError

OUT_DIR = Path(__file__).resolve().parent.parent / "godot" / "assets" / "sound" / "voices"
OUT_DIR.mkdir(parents=True, exist_ok=True)
DONE_MANIFEST = OUT_DIR / ".gemini_done.json"

COMMANDER_SCRIPTS = [
    # Kael Vance (USA - English)
    {
        "file": "kael_vance_select.wav",
        "voice": "Fenrir",
        "tone": "confident, sharp, authoritative American naval commander tone",
        "prompt": "Vanguard ready!",
    },
    {
        "file": "kael_vance_win.wav",
        "voice": "Fenrir",
        "tone": "triumphant, bold, commanding American naval officer tone",
        "prompt": "Vanguard victorious!",
    },
    {
        "file": "kael_vance_lose.wav",
        "voice": "Fenrir",
        "tone": "tense, resolute, urgent tactical retreat tone",
        "prompt": "Fall back and regroup!",
    },
    # Vespera Noctis (France - French)
    {
        "file": "vespera_noctis_select.wav",
        "voice": "Aoede",
        "tone": "mysterious, calm, poised French female naval captain tone",
        "prompt": "Les ombres attendent.",
    },
    {
        "file": "vespera_noctis_win.wav",
        "voice": "Aoede",
        "tone": "cool, victorious, slyly confident French female captain tone",
        "prompt": "La flotte fantôme triomphe !",
    },
    {
        "file": "vespera_noctis_lose.wav",
        "voice": "Aoede",
        "tone": "soft, fading, wistful and composed defeat tone",
        "prompt": "L'illusion se dissipe...",
    },
    # Akira Sato (Japan - Japanese)
    {
        "file": "akira_sato_select.wav",
        "voice": "Puck",
        "tone": "energetic, swift, eager Japanese naval commander tone",
        "prompt": "いつでも出撃できる！",
    },
    {
        "file": "akira_sato_win.wav",
        "voice": "Puck",
        "tone": "exhilarated, cocky, fast-paced victorious Japanese tone",
        "prompt": "速すぎて捉えられないな！",
    },
    {
        "file": "akira_sato_lose.wav",
        "voice": "Puck",
        "tone": "respectful, calm, honorable acknowledgment of defeat",
        "prompt": "見事な一戦だった。",
    },
    # Lyra Chen (China - Mandarin Chinese)
    {
        "file": "lyra_chen_select.wav",
        "voice": "Kore",
        "tone": "crisp, focused, professional Mandarin naval recon officer tone",
        "prompt": "声呐已上线。",
    },
    {
        "file": "lyra_chen_win.wav",
        "voice": "Kore",
        "tone": "clear, decisive, satisfied tactical victory tone",
        "prompt": "目标已全部清除！",
    },
    {
        "file": "lyra_chen_lose.wav",
        "voice": "Kore",
        "tone": "quiet, serious, static-fading tactical loss tone",
        "prompt": "信号已丢失…",
    },
    # Viktor Krane (Russia - Russian)
    {
        "file": "viktor_krane_select.wav",
        "voice": "Charon",
        "tone": "deep, stern, gravelly Russian arctic admiral tone",
        "prompt": "Крепость наготове.",
    },
    {
        "file": "viktor_krane_win.wav",
        "voice": "Charon",
        "tone": "booming, cold, ruthless victorious Russian admiral tone",
        "prompt": "Сокрушены сталью!",
    },
    {
        "file": "viktor_krane_lose.wav",
        "voice": "Charon",
        "tone": "heavy, grim, stoic Russian admiral defeat tone",
        "prompt": "Крепость падает…",
    },
    # Trần Đại Nghĩa (Vietnam - Vietnamese)
    {
        "file": "tran_dai_nghia_select.wav",
        "voice": "Orus",
        "tone": "calm, dignified, confident Vietnamese male naval chief engineer and strategist tone, Northern Vietnamese accent, clear and steady",
        "prompt": "Bẫy cảm biến đã sẵn sàng!",
    },
    {
        "file": "tran_dai_nghia_win.wav",
        "voice": "Orus",
        "tone": "firm, proud, triumphant Vietnamese naval commander tone, Northern Vietnamese accent, decisive and resonant",
        "prompt": "Thiên la địa võng, không kẻ nào thoát!",
    },
    {
        "file": "tran_dai_nghia_lose.wav",
        "voice": "Orus",
        "tone": "composed, serious, resolute Vietnamese naval commander ordering a tactical withdrawal, Northern Vietnamese accent, low and steady",
        "prompt": "Tạm rút lui, bảo toàn lực lượng...",
    },
]


def save_wav(out_path: Path, raw_bytes: bytes):
    if raw_bytes.startswith(b"RIFF"):
        out_path.write_bytes(raw_bytes)
        return
    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(24000)
        wf.writeframes(raw_bytes)


def load_dotenv():
    env_path = Path(__file__).resolve().parent.parent / ".env"
    if not env_path.exists():
        return
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        k = k.strip()
        v = v.strip().strip('"').strip("'")
        if k and v and k not in os.environ:
            os.environ[k] = v


def item_signature(item: dict) -> str:
    payload = f"{item['voice']}|{item.get('tone', '')}|{item['prompt']}"
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()[:16]


def load_done_manifest() -> dict:
    if not DONE_MANIFEST.exists():
        return {}
    try:
        return json.loads(DONE_MANIFEST.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_done_manifest(done: dict):
    DONE_MANIFEST.write_text(json.dumps(done, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    load_dotenv()
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        raise SystemExit("ERROR: Please set GEMINI_API_KEY in .env before running this script.")

    force = "--force" in sys.argv
    start_from = None
    if "--from" in sys.argv:
        idx = sys.argv.index("--from")
        if idx + 1 < len(sys.argv):
            start_from = sys.argv[idx + 1]

    done = load_done_manifest()
    client = genai.Client(api_key=api_key)
    started = start_from is None

    pending = []
    for item in COMMANDER_SCRIPTS:
        if not started:
            if item["file"] == start_from:
                started = True
            else:
                continue
        sig = item_signature(item)
        out_path = OUT_DIR / item["file"]
        if not force and out_path.exists() and done.get(item["file"]) == sig:
            print(f"Skipping {item['file']} (already generated by Gemini).", flush=True)
            continue
        pending.append((item, sig))

    for i, (item, sig) in enumerate(pending):
        print(f"Generating {item['file']} ({item['voice']})...", flush=True)
        for attempt in range(3):
            try:
                tts_contents = (
                    f"Say in a {item['tone']}: {item['prompt']}"
                    if item.get("tone")
                    else item["prompt"]
                )
                response = client.models.generate_content(
                    model="gemini-3.8-flash-tts",
                    contents=tts_contents,
                    config=types.GenerateContentConfig(
                        response_modalities=["AUDIO"],
                        speech_config=types.SpeechConfig(
                            voice_config=types.VoiceConfig(
                                prebuilt_voice_config=types.PrebuiltVoiceConfig(
                                    voice_name=item["voice"]
                                )
                            )
                        ),
                    ),
                )
                break
            except ClientError as err:
                if err.code == 429 and attempt < 2:
                    print("  Rate limit (429). Waiting 60s before retry...", flush=True)
                    time.sleep(60)
                else:
                    raise

        saved = False
        for part in response.parts:
            if part.inline_data and part.inline_data.data:
                save_wav(OUT_DIR / item["file"], part.inline_data.data)
                done[item["file"]] = sig
                save_done_manifest(done)
                saved = True
                break
        if not saved:
            print(f"  WARNING: No audio returned for {item['file']}", flush=True)

        # Stay safely within Free Tier 3 requests/min limit
        if i < len(pending) - 1:
            time.sleep(21)

    print("Done! All commander voices saved to", OUT_DIR)


if __name__ == "__main__":
    main()

