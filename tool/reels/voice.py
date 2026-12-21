"""Makes the Reel voice lines with Kokoro (Apache 2.0), on the build server."""
import json, os, sys
import soundfile as sf
from kokoro_onnx import Kokoro

cfg = json.load(open(sys.argv[1]))
out = sys.argv[2]
os.makedirs(out, exist_ok=True)
k = Kokoro("kokoro-v1.0.onnx", "voices-v1.0.bin")
for name, text in cfg["lines"].items():
    audio, sr = k.create(text, voice=cfg["voice"], speed=cfg["speed"], lang="en-us")
    sf.write(f"{out}/{name}.wav", audio, sr)
    print(name, round(len(audio) / sr, 2))
