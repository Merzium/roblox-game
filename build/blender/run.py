"""python build/blender/run.py [names...|creatures|props] [--render] [--stages] [--sheet out.png]
Runs the model scripts (creatures/*.py, props/*.py: functions listed in MODELS) one process per model, three at a time."""
import importlib.util, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)


def models(kind=None):
    out = {}
    for folder in ("creatures", "props"):
        for f in sorted(os.listdir(os.path.join(HERE, folder))):
            if f.endswith(".py") and kind in (None, folder):
                spec = importlib.util.spec_from_file_location(f"{folder}_{f[:-3]}", os.path.join(HERE, folder, f))
                m = importlib.util.module_from_spec(spec)
                spec.loader.exec_module(m)
                out.update(m.MODELS)
    return out


if __name__ == "__main__":
    flags = [a for a in sys.argv[1:] if a.startswith("--")]
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--sheet" in flags:
        flags.append("--render")
        target = names.pop()
    if "--one" in flags:
        from forge import OUT
        f = models()[names[0]]()
        if "--render" in flags:
            f.render(("hero",) if "--quick" in flags else ("hero", "back"))
            if "--stages" in flags:
                f.render(("hero",), stage=1, tag="_s1")
        sys.exit()
    known = models()
    todo = [n for a in names or ["creatures", "props"] for n in (models(a) if a in ("creatures", "props") else [a])]
    def one(n):
        r = subprocess.run([sys.executable, __file__, n, "--one", *[f for f in flags if f != "--sheet"]], capture_output=True, text=True)
        line = next((l for l in r.stdout.splitlines() if l.startswith("forged")), None)
        print(line or f"FAILED {n}\n{r.stdout[-600:]}\n{r.stderr[-2500:]}", flush=True)
        return line is not None
    with ThreadPoolExecutor(3) as ex:
        ok = list(ex.map(one, todo))
    if "--sheet" in flags:
        from forge import OUT, sheet
        views = ["hero"] if "--quick" in flags else ["hero", "back"]
        if "--stages" in flags:
            views.insert(0, "s1_hero")
        sheet([p for n in todo for v in views for p in [os.path.join(OUT, f"{n}_{v}.png")] if os.path.exists(p)], target, columns=min(6, len(todo) * len(views)))
    sys.exit(0 if all(ok) else 1)
