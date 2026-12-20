import argparse, json, os, pathlib, re, tempfile, tomllib

root = pathlib.Path(__file__).resolve().parents[1]
portable = tomllib.loads((root / "templates/config.portable.toml").read_text("utf8"))
defaults = {key: json.dumps(portable[key], ensure_ascii=False) for key in ("model", "model_reasoning_effort", "approval_policy")}
memory_value = str(portable.get("features", {}).get("memories", True)).lower()
home = pathlib.Path.home()
target = home / ".codex/config.toml"
parser = argparse.ArgumentParser()
parser.add_argument("--apply", action="store_true")
args = parser.parse_args()
text = target.read_text("utf-8-sig") if target.exists() else ""
tomllib.loads(text) if text.strip() else {}
lines = text.splitlines(keepends=True)
first_section = next((i for i, line in enumerate(lines) if re.match(r"\s*\[", line)), len(lines))
root = lines[:first_section]
rest = lines[first_section:]
for key, value in defaults.items():
    pattern = re.compile(r"^\s*" + re.escape(key) + r"\s*=.*(?:\r?\n)?$")
    found = False
    for i, line in enumerate(root):
        if pattern.match(line):
            root[i] = f"{key} = {value}\n"
            found = True
            break
    if not found:
        root.append(f"{key} = {value}\n")
features = next((i for i, line in enumerate(rest) if re.match(r"\s*\[features\]\s*$", line.strip())), None)
if features is None:
    rest.extend(["\n", "[features]\n", f"memories = {memory_value}\n"])
else:
    end = next((i for i in range(features + 1, len(rest)) if re.match(r"\s*\[", rest[i])), len(rest))
    memory = re.compile(r"^\s*memories\s*=.*(?:\r?\n)?$")
    index = next((i for i in range(features + 1, end) if memory.match(rest[i])), None)
    if index is None:
        rest.insert(end, f"memories = {memory_value}\n")
    else:
        rest[index] = f"memories = {memory_value}\n"
updated = "".join(root + rest)
tomllib.loads(updated)
print("Portable settings:", ", ".join([*defaults, "features.memories"]))
if args.apply:
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", newline="", dir=target.parent, prefix=target.name + ".", delete=False) as stream:
        temporary = pathlib.Path(stream.name)
        stream.write(updated)
    os.replace(temporary, target)
    print("Updated", target.name)
else:
    print("Preview only. Pass --apply after making a backup.")

