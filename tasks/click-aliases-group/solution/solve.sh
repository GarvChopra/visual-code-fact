#!/usr/bin/env bash
set -euo pipefail

cd /app
git apply <<'HARBOR_PATCH_EOF'
diff --git a/src/click/__init__.py b/src/click/__init__.py
index 2610d0e..158fcb6 100644
--- a/src/click/__init__.py
+++ b/src/click/__init__.py
@@ -10,6 +10,7 @@ from .core import BaseCommand as BaseCommand
 from .core import Command as Command
 from .core import CommandCollection as CommandCollection
 from .core import Context as Context
+from .core import AliasedGroup as AliasedGroup
 from .core import Group as Group
 from .core import MultiCommand as MultiCommand
 from .core import Option as Option
diff --git a/src/click/core.py b/src/click/core.py
index e630501..0fda8ea 100644
--- a/src/click/core.py
+++ b/src/click/core.py
@@ -3045,3 +3045,84 @@ class Argument(Parameter):
 
     def add_to_parser(self, parser: OptionParser, ctx: Context) -> None:
         parser.add_argument(dest=self.name, nargs=self.nargs, obj=self)
+
+
+class AliasedGroup(Group):
+    """A :class:Group subclass that supports explicit command aliases via
+    `add_command(cmd, aliases=[...])` or `Command(..., aliases=[...])` (via
+    command attributes) as well as unambiguous prefix matching when
+    `allow_prefix=True`.
+    """
+
+    def __init__(
+        self,
+        name: t.Optional[str] = None,
+        commands: t.Optional[
+            t.Union[t.MutableMapping[str, Command], t.Sequence[Command]]
+        ] = None,
+        allow_prefix: bool = False,
+        **attrs: t.Any,
+    ) -> None:
+        self._alias_to_name: t.Dict[str, str] = {}
+        self._name_to_aliases: t.Dict[str, t.List[str]] = {}
+        self.allow_prefix = allow_prefix
+        super().__init__(name=name, commands=commands, **attrs)
+
+    def add_command(
+        self,
+        cmd: Command,
+        name: t.Optional[str] = None,
+        aliases: t.Optional[t.Sequence[str]] = None,
+    ) -> None:
+        super().add_command(cmd, name=name)
+        canonical = name or cmd.name
+        assert canonical is not None
+        raw_aliases = list(aliases) if aliases is not None else list(getattr(cmd, "aliases", ()))
+        registered: t.List[str] = []
+        for alias in raw_aliases:
+            if alias == canonical or alias in self.commands:
+                raise ValueError(f"Alias {alias!r} conflicts with an existing command name.")
+            if alias in self._alias_to_name and self._alias_to_name[alias] != canonical:
+                raise ValueError(f"Alias {alias!r} is already registered to {self._alias_to_name[alias]!r}.")
+            self._alias_to_name[alias] = canonical
+            if alias not in registered:
+                registered.append(alias)
+        self._name_to_aliases[canonical] = registered
+
+    def get_command(self, ctx: Context, cmd_name: str) -> t.Optional[Command]:
+        rv = super().get_command(ctx, cmd_name)
+        if rv is not None:
+            return rv
+        if cmd_name in self._alias_to_name:
+            return super().get_command(ctx, self._alias_to_name[cmd_name])
+        if self.allow_prefix:
+            matches = [
+                c for c in self.list_commands(ctx) if c.startswith(cmd_name)
+            ]
+            if len(matches) == 1:
+                return super().get_command(ctx, matches[0])
+            if len(matches) > 1:
+                ctx.fail(
+                    f"Too many matches for {cmd_name!r}: {', '.join(sorted(matches))}"
+                )
+        return None
+
+    def format_commands(self, ctx: Context, formatter: HelpFormatter) -> None:
+        commands = []
+        for subcommand in self.list_commands(ctx):
+            cmd = self.get_command(ctx, subcommand)
+            if cmd is None or cmd.hidden:
+                continue
+            commands.append((subcommand, cmd))
+
+        if len(commands):
+            limit = formatter.width - 6 - max(len(cmd[0]) for cmd in commands)
+            rows = []
+            for subcommand, cmd in commands:
+                aliases = self._name_to_aliases.get(subcommand, [])
+                label = f"{subcommand} ({', '.join(aliases)})" if aliases else subcommand
+                help_str = cmd.get_short_help_str(limit)
+                rows.append((label, help_str))
+            if rows:
+                with formatter.section(_("Commands")):
+                    formatter.write_dl(rows)
\ No newline at end of file
HARBOR_PATCH_EOF
