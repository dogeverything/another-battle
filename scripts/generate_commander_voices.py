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
import shutil
import subprocess
import sys
import tempfile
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
        "file": "kael_vance_select.mp3",
        "voice": "Fenrir",
        "tone": "confident, sharp, authoritative American naval commander tone",
        "prompt": "Vanguard ready!",
    },
    {
        "file": "kael_vance_skill.mp3",
        "voice": "Fenrir",
        "tone": "confident, sharp, urgent American naval commander tone",
        "prompt": "Break formation now! Give 'em twice the targets to worry about!",
    },
    {
        "file": "kael_vance_win.mp3",
        "voice": "Fenrir",
        "tone": "triumphant, bold, commanding American naval officer tone",
        "prompt": "Vanguard victorious!",
    },
    {
        "file": "kael_vance_lose.mp3",
        "voice": "Fenrir",
        "tone": "tense, resolute, urgent tactical retreat tone",
        "prompt": "Fall back and regroup!",
    },
    # Vespera Noctis (France - French)
    {
        "file": "vespera_noctis_select.mp3",
        "voice": "Aoede",
        "tone": "mysterious, calm, poised French female naval captain tone",
        "prompt": "Les ombres attendent.",
    },
    {
        "file": "vespera_noctis_skill.mp3",
        "voice": "Aoede",
        "tone": "mysterious, sly, calm French female naval captain tone",
        "prompt": "Envoyez le vaisseau fantôme... laissez-les gaspiller leurs tirs sur une ombre.",
    },
    {
        "file": "vespera_noctis_win.mp3",
        "voice": "Aoede",
        "tone": "cool, victorious, slyly confident French female captain tone",
        "prompt": "La flotte fantôme triomphe !",
    },
    {
        "file": "vespera_noctis_lose.mp3",
        "voice": "Aoede",
        "tone": "soft, fading, wistful and composed defeat tone",
        "prompt": "L'illusion se dissipe...",
    },
    # Akira Sato (Japan - Japanese)
    {
        "file": "akira_sato_select.mp3",
        "voice": "Puck",
        "tone": "energetic, swift, eager Japanese naval commander tone",
        "prompt": "いつでも出撃できる！",
    },
    {
        "file": "akira_sato_skill.mp3",
        "voice": "Puck",
        "tone": "energetic, swift, cocky Japanese naval commander tone",
        "prompt": "へっ、そこはもう空き家だ！全速前進、一気に陣形をずらせ！",
    },
    {
        "file": "akira_sato_win.mp3",
        "voice": "Puck",
        "tone": "exhilarated, cocky, fast-paced victorious Japanese tone",
        "prompt": "速すぎて捉えられないな！",
    },
    {
        "file": "akira_sato_lose.mp3",
        "voice": "Puck",
        "tone": "respectful, calm, honorable acknowledgment of defeat",
        "prompt": "見事な一戦だった。",
    },
    # Lyra Chen (China - Mandarin Chinese)
    {
        "file": "lyra_chen_select.mp3",
        "voice": "Kore",
        "tone": "crisp, focused, professional Mandarin naval recon officer tone",
        "prompt": "声呐已上线。",
    },
    {
        "file": "lyra_chen_skill.mp3",
        "voice": "Kore",
        "tone": "crisp, focused, confident Mandarin naval recon officer tone",
        "prompt": "声呐全功率扫描，锁定目标！",
    },
    {
        "file": "lyra_chen_win.mp3",
        "voice": "Kore",
        "tone": "clear, decisive, satisfied tactical victory tone",
        "prompt": "目标已全部清除！",
    },
    {
        "file": "lyra_chen_lose.mp3",
        "voice": "Kore",
        "tone": "quiet, serious, static-fading tactical loss tone",
        "prompt": "信号已丢失…",
    },
    # Viktor Krane (Russia - Russian)
    {
        "file": "viktor_krane_select.mp3",
        "voice": "Charon",
        "tone": "deep, stern, gravelly Russian arctic admiral tone",
        "prompt": "Крепость наготове.",
    },
    {
        "file": "viktor_krane_skill.mp3",
        "voice": "Charon",
        "tone": "deep, stern, fierce Russian arctic admiral tone",
        "prompt": "Накрыть их арктическим туманом!",
    },
    {
        "file": "viktor_krane_win.mp3",
        "voice": "Charon",
        "tone": "booming, cold, ruthless victorious Russian admiral tone",
        "prompt": "Сокрушены сталью!",
    },
    {
        "file": "viktor_krane_lose.mp3",
        "voice": "Charon",
        "tone": "heavy, grim, stoic Russian admiral defeat tone",
        "prompt": "Крепость падает…",
    },
    # Trần Đại Nghĩa (Vietnam - Vietnamese)
    {
        "file": "tran_dai_nghia_select.mp3",
        "voice": "Orus",
        "tone": "calm, dignified, confident Vietnamese male naval chief engineer and strategist tone, Northern Vietnamese accent, clear and steady",
        "prompt": "Bẫy cảm biến đã sẵn sàng!",
    },
    {
        "file": "tran_dai_nghia_skill.mp3",
        "voice": "Orus",
        "tone": "firm, sharp, commanding Vietnamese naval commander tone, Northern Vietnamese accent, clear and decisive",
        "prompt": "Thả lưới cảm biến! Chỉ cần chúng khẽ động đậy, cả hạm đội sẽ lộ diện ngay!",
    },
    {
        "file": "tran_dai_nghia_win.mp3",
        "voice": "Orus",
        "tone": "firm, proud, triumphant Vietnamese naval commander tone, Northern Vietnamese accent, decisive and resonant",
        "prompt": "Thiên la địa võng, không kẻ nào thoát!",
    },
    {
        "file": "tran_dai_nghia_lose.mp3",
        "voice": "Orus",
        "tone": "composed, serious, resolute Vietnamese naval commander ordering a tactical withdrawal, Northern Vietnamese accent, low and steady",
        "prompt": "Tạm rút lui, bảo toàn lực lượng...",
    },
]

SOLDIER_SCRIPTS = [
    # English (USA - Kael Vance crew)
    {
        "file": "soldier_en_cluster.mp3",
        "voice": "Algenib",
        "tone": "crisp, snappy young American naval weapons officer reporting to commander on radio",
        "prompt": "Missiles ready, sir!",
    },
    {
        "file": "soldier_en_ricochet.mp3",
        "voice": "Algenib",
        "tone": "crisp, snappy American naval torpedo gunner reporting to commander on radio",
        "prompt": "Torpedoes ready, sir!",
    },
    {
        "file": "soldier_en_flare.mp3",
        "voice": "Algenib",
        "tone": "sharp, alert American naval scout reporting to commander on comms",
        "prompt": "Flare ready, sir!",
    },
    # French (France - Vespera Noctis crew)
    {
        "file": "soldier_fr_cluster.mp3",
        "voice": "Umbriel",
        "tone": "crisp, snappy French naval weapons officer reporting to captain on radio",
        "prompt": "Missiles prêts, capitaine !",
    },
    {
        "file": "soldier_fr_ricochet.mp3",
        "voice": "Umbriel",
        "tone": "focused, snappy French naval torpedo crewman reporting to captain on radio",
        "prompt": "Torpilles prêtes, capitaine !",
    },
    {
        "file": "soldier_fr_flare.mp3",
        "voice": "Umbriel",
        "tone": "alert, clear French naval recon officer reporting to captain on radio",
        "prompt": "Fusée prête, capitaine !",
    },
    # Japanese (Japan - Akira Sato crew)
    {
        "file": "soldier_ja_cluster.mp3",
        "voice": "Fenrir",
        "tone": "sharp, snappy Japanese naval gunner reporting to captain on bridge",
        "prompt": "艦長、ミサイルよし！",
    },
    {
        "file": "soldier_ja_ricochet.mp3",
        "voice": "Fenrir",
        "tone": "crisp, energetic Japanese naval torpedo officer reporting to captain",
        "prompt": "艦長、魚雷よし！",
    },
    {
        "file": "soldier_ja_flare.mp3",
        "voice": "Fenrir",
        "tone": "alert, swift Japanese naval lookout reporting to captain",
        "prompt": "艦長、照明弾よし！",
    },
    # Mandarin Chinese (China - Lyra Chen crew)
    {
        "file": "soldier_zh_cluster.mp3",
        "voice": "Orus",
        "tone": "firm, snappy Mandarin naval weapons officer reporting to commander on comms",
        "prompt": "报告，导弹就绪！",
    },
    {
        "file": "soldier_zh_ricochet.mp3",
        "voice": "Orus",
        "tone": "focused, decisive Mandarin naval torpedo operator reporting to commander",
        "prompt": "报告，鱼雷就绪！",
    },
    {
        "file": "soldier_zh_flare.mp3",
        "voice": "Orus",
        "tone": "crisp, alert Mandarin naval recon sailor reporting to commander",
        "prompt": "报告，照明弹就绪！",
    },
    # Russian (Russia - Viktor Krane crew)
    {
        "file": "soldier_ru_cluster.mp3",
        "voice": "Algenib",
        "tone": "stern, snappy Russian naval weapons officer reporting to commander on radio",
        "prompt": "Ракеты готовы, командир!",
    },
    {
        "file": "soldier_ru_ricochet.mp3",
        "voice": "Algenib",
        "tone": "firm, rugged Russian naval torpedo crewman reporting to commander",
        "prompt": "Торпеды готовы, командир!",
    },
    {
        "file": "soldier_ru_flare.mp3",
        "voice": "Algenib",
        "tone": "sharp, alert Russian naval scout reporting to commander on radio",
        "prompt": "Сигнальная готова, командир!",
    },
    # Vietnamese (Vietnam - Trần Đại Nghĩa crew)
    {
        "file": "soldier_vi_cluster.mp3",
        "voice": "Puck",
        "tone": "energetic, snappy young Vietnamese naval gunner reporting to commander on radio, Northern Vietnamese accent",
        "prompt": "Báo cáo, tên lửa sẵn sàng!",
    },
    {
        "file": "soldier_vi_ricochet.mp3",
        "voice": "Puck",
        "tone": "firm, snappy Vietnamese naval torpedo gunner reporting to commander, Northern Vietnamese accent",
        "prompt": "Báo cáo, ngư lôi sẵn sàng!",
    },
    {
        "file": "soldier_vi_flare.mp3",
        "voice": "Puck",
        "tone": "alert, crisp Vietnamese naval recon soldier reporting to commander, Northern Vietnamese accent",
        "prompt": "Báo cáo, pháo sáng sẵn sàng!",
    },
]

ALL_SCRIPTS = COMMANDER_SCRIPTS + SOLDIER_SCRIPTS


def find_ffmpeg() -> str:
    found = shutil.which("ffmpeg")
    if found:
        return found
    try:
        import imageio_ffmpeg
        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception as exc:
        raise RuntimeError("ffmpeg not found in PATH or imageio_ffmpeg") from exc


def save_audio(out_path: Path, raw_bytes: bytes):
    if out_path.suffix.lower() != ".mp3":
        if raw_bytes.startswith(b"RIFF"):
            out_path.write_bytes(raw_bytes)
            return
        with wave.open(str(out_path), "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(24000)
            wf.writeframes(raw_bytes)
        return

    ffmpeg = find_ffmpeg()
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_wav = Path(tmp.name)
    try:
        if raw_bytes.startswith(b"RIFF"):
            tmp_wav.write_bytes(raw_bytes)
        else:
            with wave.open(str(tmp_wav), "wb") as wf:
                wf.setnchannels(1)
                wf.setsampwidth(2)
                wf.setframerate(24000)
                wf.writeframes(raw_bytes)

        af = (
            "silenceremove=start_periods=1:start_silence=0.05:start_threshold=-45dB,"
            "areverse,"
            "silenceremove=start_periods=1:start_silence=0.05:start_threshold=-45dB,"
            "areverse,"
            "loudnorm=I=-14:TP=-1.5:LRA=11"
        )
        subprocess.run(
            [
                ffmpeg,
                "-y",
                "-i",
                str(tmp_wav),
                "-map",
                "0:a",
                "-map_metadata",
                "-1",
                "-af",
                af,
                "-ac",
                "1",
                "-ar",
                "24000",
                "-b:a",
                "96k",
                str(out_path),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    finally:
        if tmp_wav.exists():
            tmp_wav.unlink()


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
    only_skill = "--only-skill" in sys.argv
    only_soldier = "--only-soldier" in sys.argv
    filter_prefixes = None
    if "--prefixes" in sys.argv:
        idx = sys.argv.index("--prefixes")
        if idx + 1 < len(sys.argv):
            filter_prefixes = [p.strip() for p in sys.argv[idx + 1].split(",") if p.strip()]
    start_from = None
    if "--from" in sys.argv:
        idx = sys.argv.index("--from")
        if idx + 1 < len(sys.argv):
            start_from = sys.argv[idx + 1]

    done = load_done_manifest()
    client = genai.Client(api_key=api_key)
    started = start_from is None

    source_scripts = SOLDIER_SCRIPTS if only_soldier else ALL_SCRIPTS
    pending = []
    for item in source_scripts:
        if only_skill and "_skill." not in item["file"]:
            continue
        if filter_prefixes and not any(item["file"].startswith(p) for p in filter_prefixes):
            continue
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
                response = client.models.generate_content(
                    model="gemini-3.8-flash-tts",
                    contents=item["prompt"],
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
                save_audio(OUT_DIR / item["file"], part.inline_data.data)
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

