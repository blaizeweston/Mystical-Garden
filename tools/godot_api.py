"""Look up Mystical Garden's installed Godot API without a network connection.

Engine-dump and caching approach adapted from EL4CTEO/godot-skills,
skills/godot-core/scripts/api_lookup.py at 04c87d200adaf9bf4cb98eb64b2e7062ea8f386f.
See .agents/skills/mg-godot-qa/references/el4cteo-MIT.txt for the upstream notice.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from test_workflow import resolve_engine


CACHE_SCHEMA = 1
ENGINE_VERSION = "4.7.2.stable"
MEMBER_SECTIONS = (
    ("methods", "method"), ("properties", "property"), ("members", "property"),
    ("signals", "signal"), ("enums", "enum"), ("constants", "constant"),
)
ENGINE_ERROR = re.compile(r"^\s*(?:(?:USER )?ERROR|SCRIPT ERROR|Parse Error):", re.MULTILINE)


def run_engine(engine, *args, cwd=None, env=None):
    command = [str(engine), *args]
    try:
        result = subprocess.run(command, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                                capture_output=True, text=True, encoding="utf-8",
                                errors="replace", timeout=120)
    except subprocess.TimeoutExpired as error:
        raise ValueError(f"Godot timed out running {args[0]} ({engine}).") from error
    except OSError as error:
        raise ValueError(f"Could not launch Godot at {engine}: {error}") from error
    output = result.stdout + "\n" + result.stderr
    if result.returncode != 0 or ENGINE_ERROR.search(output):
        raise ValueError(f"Godot {args[0]} failed (exit {result.returncode}):\n{output.strip()}")
    return result.stdout.strip()


def engine_identity(engine):
    files = [engine]
    if engine.stem.endswith("_console"):
        files.append(engine.with_name(engine.stem.removesuffix("_console") + engine.suffix))
    for path in files:
        if not path.is_file():
            raise ValueError(f"Pinned Godot executable not found: {path}. Use --engine to point to the installed 4.7.2 executable.")

    version = run_engine(engine, "--version")
    if not re.fullmatch(rf"{re.escape(ENGINE_VERSION)}(?:\.[\w-]+)*", version) or "mono" in version.split("."):
        raise ValueError(f"Expected standard Godot {ENGINE_VERSION}; got {version!r} from {engine}.")
    hashes = {}
    for path in files:
        with path.open("rb") as stream:
            digest = hashlib.sha256()
            for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                digest.update(chunk)
            hashes[path.name] = digest.hexdigest()
    return {"version": version, "binaries": hashes}


def valid_dump(api, identity):
    if not isinstance(api, dict) or not isinstance(header := api.get("header"), dict):
        return False
    version = header.get("version_full_name")
    if not isinstance(version, str) or not version.startswith("Godot Engine v"):
        return False
    version = version.removeprefix("Godot Engine v")
    actual = identity["version"]
    if actual != version and not actual.startswith(version + "."):
        return False
    for section in ("classes", "builtin_classes", "global_enums", "global_constants", "utility_functions"):
        entries = api.get(section)
        if not isinstance(entries, list) or not all(isinstance(entry, dict) and isinstance(entry.get("name"), str) for entry in entries):
            return False
    return any(entry["name"] == "Object" and entry.get("description") for entry in api["classes"])


def generate_dump(engine, identity):
    # A project-free cwd keeps the engine away from editor imports and GDExtensions.
    with tempfile.TemporaryDirectory(prefix="mg-godot-api-") as directory:
        scratch = Path(directory)
        roaming = scratch / "roaming"
        local = scratch / "local"
        roaming.mkdir()
        local.mkdir()
        env = dict(os.environ, APPDATA=str(roaming), LOCALAPPDATA=str(local), XDG_DATA_HOME=str(roaming))
        run_engine(engine, "--headless", "--log-file", str(scratch / "engine.log"),
                   "--dump-extension-api-with-docs", cwd=scratch, env=env)
        try:
            api = json.loads((scratch / "extension_api.json").read_text(encoding="utf-8"))
        except (FileNotFoundError, UnicodeError, ValueError) as error:
            raise ValueError(f"Godot did not generate readable API documentation: {error}") from error
    if not valid_dump(api, identity):
        raise ValueError("Godot generated incomplete or incompatible API documentation.")
    return api


def load_dump(engine, cache_path, refresh=False):
    identity = engine_identity(engine)
    reason = "refresh requested"
    if not refresh:
        try:
            record = json.loads(cache_path.read_text(encoding="utf-8"))
        except FileNotFoundError:
            reason = "cache missing"
        except (UnicodeError, ValueError):
            reason = "cache invalid"
        else:
            if not isinstance(record, dict):
                reason = "cache invalid"
            elif record.get("schema") != CACHE_SCHEMA or record.get("engine") != identity:
                reason = "cache stale"
            elif valid_dump(record.get("api"), identity):
                return identity["version"], record["api"]
            else:
                reason = "cache invalid"

    print(f"Generating offline Godot API documentation ({reason}).", file=sys.stderr)
    api = generate_dump(engine, identity)
    cache_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=cache_path.parent,
                                     prefix="api-", suffix=".tmp", delete=False) as handle:
        temporary = Path(handle.name)
    try:
        record = {"schema": CACHE_SCHEMA, "engine": identity, "api": api}
        temporary.write_text(json.dumps(record, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        temporary.replace(cache_path)
    finally:
        temporary.unlink(missing_ok=True)
    return identity["version"], api


def class_chain(api, class_name):
    if class_name == "@GlobalScope":
        return [{"name": class_name, "methods": api["utility_functions"],
                 "enums": api["global_enums"], "constants": api["global_constants"]}]
    classes = {item["name"]: item for item in api["classes"] + api["builtin_classes"]}
    if class_name not in classes:
        raise ValueError(f"Class {class_name!r} is not in the installed engine API.")
    chain = []
    seen = set()
    while class_name in classes and class_name not in seen:
        seen.add(class_name)
        item = classes[class_name]
        chain.append(item)
        class_name = item.get("inherits")
    return chain


def describe_member(owner, kind, member):
    name = member["name"]
    heading = f"{kind} {owner}.{name}"
    if kind in {"method", "signal"}:
        args = []
        for argument in member.get("arguments", []):
            text = f"{argument['name']}: {argument['type']}"
            if "default_value" in argument:
                text += " = " + str(argument["default_value"])
            args.append(text)
        if member.get("is_vararg"):
            args.append("...")
        heading += f"({', '.join(args)})"
        if kind == "method":
            returns = member.get("return_value", {}).get("type") or member.get("return_type", "void")
            heading += " -> " + returns
            flags = [flag for flag in ("virtual", "static", "const") if member.get("is_" + flag)]
            if flags:
                heading += " [" + ", ".join(flags) + "]"
    elif kind == "property":
        heading += ": " + member["type"]
    elif "value" in member:
        heading += f" = {member['value']}"
    lines = [heading]
    if member.get("description"):
        lines.append(member["description"])
    if kind == "enum":
        lines.extend(f"  {item['name']} = {item['value']}" for item in member.get("values", []))
    return "\n".join(lines)


def lookup(api, query):
    class_name, _, member_name = query.partition(".")
    chain = class_chain(api, class_name)
    if not member_name:
        lines = [" extends ".join(item["name"] for item in chain)]
        if chain[0].get("description"):
            lines.append(chain[0]["description"])
        for item in chain:
            for section, kind in MEMBER_SECTIONS:
                entries = item.get(section, [])
                if entries:
                    lines.append(f"{item['name']} {kind}s: " + ", ".join(entry["name"] for entry in entries))
        return "\n".join(lines)

    for item in chain:
        owner = item["name"]
        for section, kind in MEMBER_SECTIONS:
            for member in item.get(section, []):
                if member["name"] == member_name:
                    return describe_member(owner, kind, member)
                if kind == "enum":
                    for value in member.get("values", []):
                        if member_name in (value["name"], member["name"] + "." + value["name"]):
                            return describe_member(owner + "." + member["name"], "constant", value)
    raise ValueError(f"{query!r} is not in the installed engine API or its inheritance chain.")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("query", nargs="+", help="Class, Class.member, or Class.Enum.VALUE")
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--engine", type=Path, help="Path to the installed Godot 4.7.2 executable")
    parser.add_argument("--refresh", action="store_true", help="Regenerate the API cache")
    args = parser.parse_args()
    project = args.project.resolve()
    try:
        if not (project / "project.godot").is_file():
            raise ValueError(f"Godot project not found at {project}.")
        engine = resolve_engine(project, args.engine).resolve()
        version, api = load_dump(engine, project / ".godot" / "mg-godot-api" / "api.json", args.refresh)
        answers = [lookup(api, query) for query in args.query]
        print("Godot " + version + "\n\n" + "\n\n".join(answers))
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"Godot API lookup failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="backslashreplace")
    sys.exit(main())
