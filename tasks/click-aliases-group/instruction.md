# Feature Specification: AliasedGroup with Explicit Aliases and Optional Prefix Resolution

## Objective
Add an AliasedGroup(Group) class to click.core (and re-export it from click) enabling subcommand alias registration, conflict detection, help-output display of aliases, and optional unambiguous prefix matching.

## Requirements
1. **Class & Export**:
   - Define AliasedGroup(Group) in click.core and export AliasedGroup in src/click/__init__.py.
   - Constructor accepts llow_prefix: bool = False in addition to standard Group arguments.
2. **Alias Registration & Conflict Checks**:
   - dd_command(cmd, name=None, aliases=None) registers cmd under its canonical name and binds any liases sequence (or getattr(cmd, "aliases", ()) if liases is None).
   - Raise ValueError if an alias equals the canonical name, matches an existing command name in self.commands, or is already bound to a different command.
3. **Resolution & Help Output**:
   - get_command(ctx, cmd_name) resolves exact command names first, then registered aliases, and finally (when llow_prefix=True) unambiguous command prefixes. If llow_prefix=True matches multiple commands, call ctx.fail("Too many matches for ...").
   - ormat_commands(ctx, formatter) renders subcommands with aliases formatted as "<name> (<alias1>, <alias2>)" in the Commands help section.