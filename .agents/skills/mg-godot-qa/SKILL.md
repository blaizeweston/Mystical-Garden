---
name: mg-godot-qa
description: Verify Godot 4.7.2 APIs and safely edit or visually verify Mystical Garden scenes, resources, menus, HUDs, shaders, and other engine-facing behavior.
---

# Mystical Garden Godot and visual QA

Use the standard Godot 4.7.2 build pinned by the project and its [GL Compatibility configuration](../../../project.godot). Check unfamiliar or version-sensitive APIs against the installed executable before implementing them.

## Look up the installed API offline

Run the lookup from the repository root in PowerShell.

```powershell
. ./tools/validation_python.ps1
$python = Find-ValidationPython
& $python ./tools/godot_api.py Control
& $python ./tools/godot_api.py Button.grab_focus Button.focus_mode Node.ready Node.ProcessMode Node.NOTIFICATION_READY
```

Use `Class` for inheritance and available members, `Class.member` for a documented member with its declaring class, and `Class.Enum.VALUE` for a specific enum value. Built-in Godot types and `@GlobalScope` are also supported. The [lookup helper](../../../tools/godot_api.py) uses the validator's executable resolution. For an isolated worktree, pass `--engine '<path to the installed Godot 4.7.2 console executable>'` as you would use `-Engine` with `validate_release.ps1`. The cache under `.godot/mg-godot-api/` is generated locally from the engine with no download. Missing, invalid, and stale caches are regenerated. `--refresh` forces regeneration. If the engine or API dump is unavailable, report the failure and verify from the pinned engine before relying on the API. The dump covers the engine's exposed API. Inspect project scripts for project-defined classes and methods.

## Edit engine resources safely

- Read [architecture ownership](../../../docs/ARCHITECTURE.md) and the affected scene and consumers. Preserve scene inheritance and node ownership, unique names and paths, parentage, exported values, signals, resource sharing, and serialization unless the task changes the contract.
- Use the pinned engine for import in the isolated checkout. Review the specific `.tscn`, `.tres`, `.import`, and `.uid` edits and exclude unrelated rewrite or import churn. Preserve project renderer, input, RPC, and save boundaries. Use the [project validator](../../../docs/VALIDATION_WORKFLOW.md) for acceptance.

## Verify the appropriate surface

| Evidence | What to exercise |
|---|---|
| Headless structural | Parse or import as appropriate, load the actual scene from the normal entry point, assert wiring/state transitions through the registered fixture, and review logs. This cannot establish visual quality. |
| Rendered visual | Run a suitable native fixture or established probe with the pinned renderer, disposable profile, and representative window sizes, camera, lighting, settings, and role. Use [the render benchmark](../../../tools/render_benchmark.py), [the network render probe](../../../tools/render_network_case.gd), or a matching existing capture such as [the botanical fixture](../../../tests/support/botanical_render.gd). Inspect the pixels or sequence actually produced. Record scene, viewport, and visible result. |
| Interactive gameplay | Exercise real inputs from the normal route. Check relevant focus, back/escape, rebinding, reduced motion, release timing, or host/guest differences and verify the observable outcome. Report interactions separately from screenshots and structural assertions. |

## Reference provenance

[EL4CTEO/godot-skills](https://github.com/EL4CTEO/godot-skills/blob/04c87d200adaf9bf4cb98eb64b2e7062ea8f386f/skills/godot-core/scripts/api_lookup.py), commit `04c87d200adaf9bf4cb98eb64b2e7062ea8f386f`, `skills/godot-core/scripts/api_lookup.py`, MIT. [Upstream notice](references/el4cteo-MIT.txt). The local adaptation retains the engine dump, indexed lookup, and cache approach. It uses the existing executable selection, isolates generation, fingerprints the engine binaries, and omits network docs, C# translation, and installation.
