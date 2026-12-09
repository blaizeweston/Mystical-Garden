import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import godot_api


IDENTITY = {"version": "4.7.2.stable.official.test", "binaries": {"Godot.exe": "test"}}
API = {
    "header": {"version_full_name": "Godot Engine v4.7.2.stable.official"},
    "classes": [
        {"name": "Object", "description": "Base engine object.", "signals": [{"name": "script_changed"}]},
        {"name": "Node", "inherits": "Object"},
    ],
    "builtin_classes": [], "global_enums": [], "global_constants": [], "utility_functions": [],
}


class GodotApiTests(unittest.TestCase):
    def test_cache_rebuilds_for_missing_invalid_or_stale_data(self):
        with TemporaryDirectory() as directory:
            cache = Path(directory) / "api.json"
            stale = {"schema": godot_api.CACHE_SCHEMA, "engine": {**IDENTITY, "binaries": {}}, "api": API}
            incomplete = {"schema": godot_api.CACHE_SCHEMA, "engine": IDENTITY, "api": {}}
            for contents in (None, "{", json.dumps(incomplete), json.dumps(stale)):
                with self.subTest(contents=contents):
                    cache.unlink(missing_ok=True)
                    if contents is not None:
                        cache.write_text(contents, encoding="utf-8")
                    with patch.object(godot_api, "engine_identity", return_value=IDENTITY), \
                         patch.object(godot_api, "generate_dump", return_value=API) as generate, \
                         patch.object(godot_api.sys, "stderr"):
                        self.assertEqual(godot_api.load_dump(Path("Godot.exe"), cache), (IDENTITY["version"], API))
                        self.assertEqual(godot_api.load_dump(Path("Godot.exe"), cache), (IDENTITY["version"], API))
                        generate.assert_called_once()

    def test_rebuild_failure_leaves_previous_cache_available_for_its_build(self):
        with TemporaryDirectory() as directory:
            cache = Path(directory) / "api.json"
            cache.write_text("previous contents", encoding="utf-8")
            with patch.object(godot_api, "engine_identity", return_value=IDENTITY), \
                 patch.object(godot_api, "generate_dump", side_effect=ValueError("no documentation")), \
                 patch.object(godot_api.sys, "stderr"):
                with self.assertRaisesRegex(ValueError, "no documentation"):
                    godot_api.load_dump(Path("Godot.exe"), cache)
            self.assertEqual(cache.read_text(encoding="utf-8"), "previous contents")

    def test_signal_lookup_uses_declaring_ancestor(self):
        self.assertEqual(godot_api.lookup(API, "Node.script_changed"), "signal Object.script_changed()")

    def test_existing_engine_error_fails_even_at_zero_exit(self):
        with patch.object(godot_api.subprocess, "run") as run:
            run.return_value.returncode = 0
            run.return_value.stdout = ""
            run.return_value.stderr = "ERROR: could not dump API\n"
            with self.assertRaisesRegex(ValueError, "could not dump API"):
                godot_api.run_engine(Path("Godot.exe"), "--dump-extension-api-with-docs")
