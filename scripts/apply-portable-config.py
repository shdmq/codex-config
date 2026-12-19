import argparse, os, pathlib, re, tomllib

home = pathlib.Path.home()
target = home / ".codex/config.toml"
defaults = {"model": '"gpt-6-luna"', "model_reasoning_effort": '"low"', "approval_policy": '"on-request"'}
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
    rest.extend(["\n", "[features]\n", "memories = true\n"])
else:
    end = next((i for i in range(features + 1, len(rest)) if re.match(r"\s*\[", rest[i])), len(rest))
    memory = re.compile(r"^\s*memories\s*=.*(?:\r?\n)?$")
    index = next((i for i in range(features + 1, end) if memory.match(rest[i])), None)
    if index is None:
        rest.insert(end, "memories = true\n")
    else:
        rest[index] = "memories = true\n"
updated = "".join(root + rest)
tomllib.loads(updated)
print("Portable settings:", ", ".join([*defaults, "features.memories"]))
if args.apply:
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(target.name + ".restore-tmp")
    with temporary.open("x", encoding="utf-8", newline="") as stream:
        stream.write(updated)
    os.replace(temporary, target)
    print("Updated", target.name)
else:
    print("Preview only. Pass --apply after making a backup.")

