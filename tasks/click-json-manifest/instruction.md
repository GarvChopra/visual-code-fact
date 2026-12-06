# Feature Specification: JSON-Serializable CLI Schema Manifest (click.export_manifest)

## Objective
Implement export_manifest(cmd, ctx=None, include_hidden=False) -> dict in click.core (and re-export it from top-level click) to introspect any Command or nested MultiCommand/Group tree into a deterministic, JSON-serializable schema dictionary suitable for documentation generators and tool-calling agents.

## Requirements
1. **Function Signature & Export**:
   - export_manifest(cmd: BaseCommand, ctx: Optional[Context] = None, include_hidden: bool = False) -> Dict[str, Any] in click.core, re-exported in src/click/__init__.py.
2. **Top-Level Command Dictionary Keys**:
   - "name": cmd.name or ""
   - "help": cleaned help text ("" if None)
   - "deprecated": ool
   - "is_group": True if isinstance(cmd, MultiCommand) else False
   - "params": list of parameter dicts (excluding hidden parameters unless include_hidden=True), where each dict contains "name", "kind" ("option" or "argument"), "opts", "secondary_opts", "type" (param.type.name), "required", "multiple", "nargs", "default" (JSON-safe: callables mapped to None, tuples converted to lists, non-JSON objects stringified), plus "help" and "is_flag" for Option instances.
   - "commands": included when isinstance(cmd, MultiCommand), mapping visible subcommand names (or all when include_hidden=True) to their recursive export_manifest(...) dictionaries.
3. **JSON Guarantee**:
   - json.dumps(click.export_manifest(cmd)) must succeed without custom encoders.