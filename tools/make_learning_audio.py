"""Generate the short Brazilian Portuguese prompts bundled with the lesson."""

import argparse
from pathlib import Path
import wave

from piper_tts import PiperVoice, SynthesisConfig


PROMPTS = {
    "demo": "Vamos escrever sol. Toque no éle, a última letra de sol.",
    "bola": "A palavra é bola.",
    "pato": "A palavra é pato.",
    "gato": "A palavra é gato.",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path, help="Path to pt_BR-cadu-medium.onnx")
    args = parser.parse_args()

    destination = Path(__file__).resolve().parents[1] / "game/assets/audio/learning"
    destination.mkdir(parents=True, exist_ok=True)
    voice = PiperVoice.load(args.model)
    config = SynthesisConfig(length_scale=1.13, volume=0.85)
    for name, text in PROMPTS.items():
        with wave.open(str(destination / f"{name}.wav"), "wb") as output:
            voice.synthesize_wav(text, output, syn_config=config)


if __name__ == "__main__":
    main()
