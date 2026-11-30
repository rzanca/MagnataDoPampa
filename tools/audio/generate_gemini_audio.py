#!/usr/bin/env python3
"""Gera trilhas musicais pampeanas via Google Gemini API (Lyria 3.5) para Magnata do Pampa.

Configuração rápida (Windows PowerShell):
    pip install -U google-genai
    $env:GEMINI_API_KEY="SUA_CHAVE_AQUI"
    python tools/audio/generate_gemini_audio.py

Opções úteis:
    python tools/audio/generate_gemini_audio.py --model lyria-3-clip-preview
    python tools/audio/generate_gemini_audio.py --tracks menu primavera verao
    python tools/audio/generate_gemini_audio.py --format mp3 --force
"""

import argparse
import base64
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

DEFAULT_MODEL = "lyria-3.5"

TRACK_PROMPTS = {
    "menu": (
        "Instrumental Brazilian gaucho acoustic nylon guitar milonga with soft expressive accordion "
        "harmonies, warm welcoming lobby mood at a traditional southern Brazilian estancia, "
        "steady 74 BPM calm background music, smooth warm mix, strictly no vocals or lyrics."
    ),
    "primavera": (
        "Instrumental Brazilian gaucho acoustic guitar fingerpicking and bright gentle accordion milonga, "
        "fresh spring morning breeze over southern Brazil pampa grasslands, uplifting yet relaxing "
        "78 BPM background loop, strictly instrumental, no vocals."
    ),
    "verao": (
        "Instrumental southern Brazilian gaucho chamame with crisp steel-string and nylon acoustic guitars "
        "and playful accordion groove, sunny summer festival afternoon on a ranch, cheerful medium tempo "
        "88 BPM steady background music, no vocals."
    ),
    "outono": (
        "Instrumental nostalgic southern Brazilian milonga campera on warm nylon acoustic guitar and "
        "deep mellow bandoneon accordion, golden autumn dusk in Rio Grande do Sul, calm reflective "
        "72 BPM background soundtrack, strictly instrumental, no vocals."
    ),
    "inverno": (
        "Calm fireside instrumental acoustic guitar arpeggios with soft sustained accordion pads, "
        "cozy winter frost night inside a traditional gaucho ranch galpao, slow peaceful 66 BPM "
        "ambient background music, strictly instrumental, no vocals."
    ),
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Gera trilhas musicais sazonais e de lobby via Gemini Lyria 3.5."
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_MODEL,
        choices=["lyria-3.5", "lyria-3-clip-preview"],
        help="Modelo Lyria da Gemini API (padrão: lyria-3.5 GA).",
    )
    parser.add_argument(
        "--tracks",
        nargs="+",
        choices=list(TRACK_PROMPTS.keys()),
        default=list(TRACK_PROMPTS.keys()),
        help="Quais faixas gerar (padrão: todas as 5 faixas).",
    )
    parser.add_argument(
        "--format",
        default="ogg",
        choices=["ogg", "mp3"],
        help="Formato final desejado (padrão: ogg via ffmpeg se disponível, senão mp3).",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Sobrescreve arquivos já existentes em assets/audio/ambient/.",
    )
    return parser.parse_args()


def transcode_to_ogg_with_fades(mp3_bytes: bytes, dest_ogg: Path, ffmpeg_bin: str) -> None:
    with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tmp:
        tmp.write(mp3_bytes)
        tmp_path = Path(tmp.name)
    try:
        # Probe duration so fade-out finishes smoothly right at the end of the track.
        probe_cmd = [
            ffmpeg_bin,
            "-y",
            "-i",
            str(tmp_path),
            "-af",
            "afade=t=in:st=0:d=1.2,areverse,afade=t=in:st=0:d=1.5,areverse",
            "-ar",
            "44100",
            "-ac",
            "2",
            "-c:a",
            "libvorbis",
            "-q:a",
            "6",
            str(dest_ogg),
        ]
        subprocess.run(probe_cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    finally:
        tmp_path.unlink(missing_ok=True)


def _load_dotenv_key(repo_root: Path) -> str:
    env_key = os.environ.get("GEMINI_API_KEY", "").strip()
    if env_key:
        return env_key
    for candidate in (repo_root / ".env", repo_root.parent / ".env"):
        if not candidate.is_file():
            continue
        for raw_line in candidate.read_text(encoding="utf-8", errors="ignore").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            if k.strip() == "GEMINI_API_KEY":
                cleaned = v.strip().strip('"').strip("'").strip()
                if cleaned:
                    return cleaned
    return ""


def main() -> int:
    args = parse_args()
    repo_root = Path(__file__).resolve().parents[2]
    api_key = _load_dotenv_key(repo_root)
    if not api_key:
        print(
            "ERRO: GEMINI_API_KEY não configurada.\n"
            f"Crie o arquivo '{repo_root / '.env'}' com GEMINI_API_KEY=SUA_CHAVE_GEMINI\n"
            "ou defina no PowerShell antes de rodar:\n"
            '  $env:GEMINI_API_KEY="SUA_CHAVE_GEMINI"\n'
            "  python tools/audio/generate_gemini_audio.py",
            file=sys.stderr,
        )
        return 1

    try:
        from google import genai
    except ImportError:
        print(
            "ERRO: Pacote 'google-genai' não encontrado.\n"
            "Instale com:\n"
            "  pip install -U google-genai",
            file=sys.stderr,
        )
        return 1

    ffmpeg_bin = shutil.which("ffmpeg")
    target_format = args.format
    if target_format == "ogg" and not ffmpeg_bin:
        print(
            "AVISO: 'ffmpeg' não encontrado no PATH; salvando diretamente em .mp3 "
            "(o SoundManager.gd também carrega e faz loop de .mp3 nativamente)."
        )
        target_format = "mp3"

    out_dir = repo_root / "assets" / "audio" / "ambient"
    out_dir.mkdir(parents=True, exist_ok=True)

    client = genai.Client(api_key=api_key, http_options={"api_version": "v1beta"})
    for track_id in args.tracks:
        prompt = TRACK_PROMPTS[track_id]
        out_path = out_dir / f"{track_id}.{target_format}"
        if out_path.exists() and not args.force:
            print(f"[PULADO] {out_path.name} já existe (use --force para regerar).")
            continue

        print(f"[{args.model}] Gerando faixa '{track_id}' -> {out_path.name}...")
        interaction = client.interactions.create(
            model=args.model,
            input=prompt,
        )
        audio = getattr(interaction, "output_audio", None)
        if not audio or not getattr(audio, "data", None):
            print(f"AVISO: Sem bloco de áudio retornado para '{track_id}'.", file=sys.stderr)
            continue

        raw_data = audio.data
        audio_bytes = raw_data if isinstance(raw_data, bytes) else base64.b64decode(raw_data)
        if target_format == "ogg" and ffmpeg_bin:
            transcode_to_ogg_with_fades(audio_bytes, out_path, ffmpeg_bin)
        else:
            out_path.write_bytes(audio_bytes)
        print(f"[OK] Salvo: {out_path} ({out_path.stat().st_size} bytes)")

    print("Concluído! Reinicie o Magnata do Pampa para carregar as novas trilhas automaticamente.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
