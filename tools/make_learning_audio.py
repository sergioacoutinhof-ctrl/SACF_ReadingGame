"""Generate the short Brazilian Portuguese prompts bundled with the lesson."""

import argparse
from pathlib import Path
import wave

from piper_tts import PiperVoice, SynthesisConfig


PROMPTS = {
    "demo": "Vamos completar a palavra sol. Toque no ele, a última letra de sol.",
    "bola": "Bola.",
    "pato": "Pato.",
    "gato": "Gato.",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path, help="Path to pt_BR-cadu-medium.onnx")
    args = parser.parse_args()

    destination = Path(__file__).resolve().parents[1] / "game/assets/audio/learning"
    destination.mkdir(parents=True, exist_ok=True)
    voice = PiperVoice.load(args.model)
    config = SynthesisConfig(length_scale=1.08, volume=0.84)
    for name, text in PROMPTS.items():
        with wave.open(str(destination / f"{name}.wav"), "wb") as output:
            voice.synthesize_wav(text, output, syn_config=config)


if __name__ == "__main__":
    main()
