import json, pathlib, shutil, tomllib

root = pathlib.Path(__file__).resolve().parents[1]
manifest = json.loads((root / "audit/current-profile.json").read_text("utf8"))
home = pathlib.Path.home()
config_path = home / ".codex/config.toml"
config = tomllib.loads(config_path.read_text("utf-8-sig")) if config_path.is_file() else {}
plugins = config.get("plugins", {})
expected = {p["name"]: p for p in manifest["plugins"]}
have = {name for name, info in plugins.items() if info.get("enabled")}
need = {name for name, info in expected.items() if info["enabled"]}
skill_root = home / ".agents/skills"
skills = {p.name for p in skill_root.iterdir() if p.is_dir()} if skill_root.is_dir() else set()
expected_skills = set(manifest["localSkills"]["directories"])
print(json.dumps({
    "model": {"expected": manifest["model"], "actual": {
        "id": config.get("model"), "reasoning": config.get("model_reasoning_effort")}},
    "missingEnabledPlugins": sorted(need - have),
    "enabledOnlyOnDevice": sorted(have - need),
    "missingSkillDirectories": sorted(expected_skills - skills),
    "additionalSkillDirectories": sorted(skills - expected_skills),
    "commands": {name: shutil.which(name) is not None for name in
        ("git", "gh", "node", "npm", "python", "pwsh", "codex", "rtk")},
}, ensure_ascii=False, indent=2))

