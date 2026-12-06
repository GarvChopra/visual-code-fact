#!/usr/bin/env bash
set -euo pipefail

cd /app
git apply <<'HARBOR_PATCH_EOF'
diff --git a/src/click/__init__.py b/src/click/__init__.py
index 2610d0e..49e3e39 100644
--- a/src/click/__init__.py
+++ b/src/click/__init__.py
@@ -8,6 +8,7 @@ composable.
 from .core import Argument as Argument
 from .core import BaseCommand as BaseCommand
 from .core import Command as Command
+from .core import export_manifest as export_manifest
 from .core import CommandCollection as CommandCollection
 from .core import Context as Context
 from .core import Group as Group
diff --git a/src/click/core.py b/src/click/core.py
index e630501..c4d9f15 100644
--- a/src/click/core.py
+++ b/src/click/core.py
@@ -3045,3 +3045,62 @@ class Argument(Parameter):
 
     def add_to_parser(self, parser: OptionParser, ctx: Context) -> None:
         parser.add_argument(dest=self.name, nargs=self.nargs, obj=self)
+
+
+def export_manifest(
+    cmd: BaseCommand,
+    ctx: t.Optional[Context] = None,
+    include_hidden: bool = False,
+) -> t.Dict[str, t.Any]:
+    """Generates a deterministic, JSON-serializable CLI schema manifest for a
+    Click :class:Command or :class:Group hierarchy.
+    """
+    own_ctx = ctx or Context(cmd, info_name=cmd.name)
+    params_out: t.List[t.Dict[str, t.Any]] = []
+    for p in getattr(cmd, "params", []):
+        if getattr(p, "hidden", False) and not include_hidden:
+            continue
+        default_val = p.default
+        if callable(default_val):
+            default_val = None
+        elif not isinstance(default_val, (str, int, float, bool, list, tuple, dict, type(None))):
+            default_val = str(default_val)
+        if isinstance(default_val, tuple):
+            default_val = list(default_val)
+        entry: t.Dict[str, t.Any] = {
+            "name": p.name,
+            "kind": p.param_type_name,
+            "opts": list(p.opts),
+            "secondary_opts": list(p.secondary_opts),
+            "type": p.type.name,
+            "required": bool(p.required),
+            "multiple": bool(p.multiple),
+            "nargs": p.nargs,
+            "default": default_val,
+        }
+        if isinstance(p, Option):
+            entry["help"] = p.help or ""
+            entry["is_flag"] = bool(p.is_flag)
+        params_out.append(entry)
+
+    manifest: t.Dict[str, t.Any] = {
+        "name": cmd.name or "",
+        "help": inspect.cleandoc(getattr(cmd, "help", None) or ""),
+        "deprecated": bool(getattr(cmd, "deprecated", False)),
+        "is_group": isinstance(cmd, MultiCommand),
+        "params": params_out,
+    }
+    if isinstance(cmd, MultiCommand):
+        subcommands: t.Dict[str, t.Any] = {}
+        for sub_name in cmd.list_commands(own_ctx):
+            sub_cmd = cmd.get_command(own_ctx, sub_name)
+            if sub_cmd is None:
+                continue
+            if getattr(sub_cmd, "hidden", False) and not include_hidden:
+                continue
+            sub_ctx = Context(sub_cmd, info_name=sub_name, parent=own_ctx)
+            subcommands[sub_name] = export_manifest(
+                sub_cmd, ctx=sub_ctx, include_hidden=include_hidden
+            )
+        manifest["commands"] = subcommands
+    return manifest
\ No newline at end of file
HARBOR_PATCH_EOF
