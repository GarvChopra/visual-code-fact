#!/usr/bin/env bash
set -euo pipefail

cd /app
git apply <<'HARBOR_PATCH_EOF'
diff --git a/src/click/core.py b/src/click/core.py
index e630501..c3a04ea 100644
--- a/src/click/core.py
+++ b/src/click/core.py
@@ -2530,6 +2530,7 @@ class Option(Parameter):
         hidden: bool = False,
         show_choices: bool = True,
         show_envvar: bool = False,
+        mutually_exclusive: t.Optional[t.Sequence[str]] = None,
         **attrs: t.Any,
     ) -> None:
         if help:
@@ -2553,6 +2554,7 @@ class Option(Parameter):
         self.prompt_required = prompt_required
         self.hide_input = hide_input
         self.hidden = hidden
+        self.mutually_exclusive: t.Tuple[str, ...] = tuple(mutually_exclusive or ())
 
         # If prompt is enabled but not required, then the option can be
         # used as a flag to indicate using prompt or flag_value.
@@ -2971,6 +2973,30 @@ class Option(Parameter):
         return value, source
 
 
+    def handle_parse_result(
+        self, ctx: Context, opts: t.Mapping[str, t.Any], args: t.List[str]
+    ) -> t.Tuple[t.Any, t.List[str]]:
+        value, args = super().handle_parse_result(ctx, opts, args)
+        if self.mutually_exclusive and self.name is not None and not ctx.resilient_parsing:
+            self_src = ctx.get_parameter_source(self.name)
+            if self_src in (ParameterSource.COMMANDLINE, ParameterSource.ENVIRONMENT):
+                for other_name in self.mutually_exclusive:
+                    other_src = ctx.get_parameter_source(other_name)
+                    if (
+                        other_name in opts
+                        or other_src in (ParameterSource.COMMANDLINE, ParameterSource.ENVIRONMENT)
+                    ):
+                        from .exceptions import BadOptionUsage
+                        raise BadOptionUsage(
+                            self.name,
+                            _(
+                                "Option {opt!r} cannot be used together with {other!r}."
+                            ).format(opt=self.opts[0] if self.opts else self.name, other=other_name),
+                            ctx=ctx,
+                        )
+        return value, args
+
+
 class Argument(Parameter):
     """Arguments are positional parameters to a command.  They generally
     provide fewer features than options but can have infinite ``nargs``
HARBOR_PATCH_EOF
