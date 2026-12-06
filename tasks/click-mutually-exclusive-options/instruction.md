# Feature Specification: Declarative mutually_exclusive Constraints on click.Option

## Objective
Allow click.Option (and @click.option(...)) to declare mutually_exclusive: Optional[Sequence[str]] = None referencing parameter names that cannot be supplied simultaneously via CLI arguments or environment variables.

## Requirements
1. **Option Parameter**:
   - Accept mutually_exclusive: Optional[Sequence[str]] = None in Option.__init__ (src/click/core.py) and store it on self.mutually_exclusive as a tuple of parameter name strings.
2. **Conflict Enforcement**:
   - During Option.handle_parse_result(self, ctx, opts, args), if self.mutually_exclusive is non-empty and this option was explicitly provided (present in opts or ctx.get_parameter_source(self.name) is ParameterSource.COMMANDLINE or ParameterSource.ENVIRONMENT), check each target parameter name in self.mutually_exclusive.
   - If any target parameter was also explicitly provided via command line or environment, raise BadOptionUsage with a descriptive message mentioning both options.
3. **Default Values Must Not Trigger Conflicts**:
   - Unsupplied options falling back to default=... values must NOT trigger mutual exclusion errors.