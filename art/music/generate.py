"""Gera as candidatas de música com o ACE-Step 1.5.

Uso: python generate.py <pasta do ACE-Step> <pasta de saída> [faixa] [semente ...]
A pasta do ACE-Step precisa ter os modelos em checkpoints/ (ver README.md).
"""

import json
import shutil
import sys
from pathlib import Path

SEEDS = [11, 23, 42]
# Rádio antigo (GDD, seção 9). O jogo acelera a faixa `dia` no último minuto.
STYLE = (
    "instrumental, no vocals, steady tempo, vintage 1950s radio recording, warm mono tone, "
    "seamless looping background music for a funny video game"
)
TRACKS = {
    "menu": {
        "caption": (
            "relaxed Brazilian bolero, nylon guitar, soft vibraphone melody, brushed snare, "
            "upright bass, muted trumpet, cozy family bathhouse in the evening, " + STYLE
        ),
        "bpm": 92,
        "keyscale": "F major",
        "duration": 80,
    },
    "dia": {
        "caption": (
            "playful Brazilian choro, clarinet and flute melody, cavaquinho strumming, "
            "seven string guitar bass runs, light pandeiro, busy and cheerful spa, " + STYLE
        ),
        "bpm": 108,
        "keyscale": "C major",
        "duration": 90,
    },
}


def main() -> None:
    root, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    names = [sys.argv[3]] if len(sys.argv) > 3 else list(TRACKS)
    seeds = [int(s) for s in sys.argv[4:]] or SEEDS
    from acestep.handler import AceStepHandler
    from acestep.inference import GenerationConfig, GenerationParams, generate_music
    from acestep.llm_inference import LLMHandler

    model = AceStepHandler()
    status, ok = model.initialize_service(project_root=str(root), config_path="acestep-v15-turbo", device="auto")
    print(status)
    if not ok:
        sys.exit(1)
    out.mkdir(parents=True, exist_ok=True)
    for name in names:
        for seed in seeds:
            params = GenerationParams(
                lyrics="[Instrumental]", instrumental=True, timesignature="4",
                thinking=False, use_cot_metas=False, use_cot_caption=False, use_cot_language=False,
                inference_steps=8, seed=seed, **TRACKS[name],
            )
            config = GenerationConfig(batch_size=1, use_random_seed=False, seeds=[seed], audio_format="wav")
            result = generate_music(model, LLMHandler(), params, config, save_dir=str(out / "raw"))
            if not result.success:
                sys.exit(f"{name} {seed}: {result.error}")
            shutil.move(result.audios[0]["path"], out / f"{name}_{seed}.wav")
            print(json.dumps({"track": name, "seed": seed, "time": result.extra_outputs.get("time_costs")}, default=str))


if __name__ == "__main__":
    main()
