# Feature Specification: Human-Readable Duration Parameter Type

## Objective
Add a built-in Duration parameter type (and module-level singleton DURATION) to click so CLI options and arguments can parse human-readable time duration strings into datetime.timedelta objects or float seconds, with optional minimum and maximum range validation.

## Requirements
1. **Exports**:
   - Define Duration(ParamType) in click.types with 
ame = "duration", and instantiate DURATION = Duration() in click.types.
   - Re-export both Duration and DURATION from top-level click (src/click/__init__.py).
2. **Constructor Signature**:
   - Duration(min: Optional[datetime.timedelta] = None, max: Optional[datetime.timedelta] = None, as_seconds: bool = False)
3. **Supported Input Formats in convert(value, param, ctx)**:
   - Already-converted datetime.timedelta values pass through (still subject to min/max checks).
   - Numeric int or loat (excluding ool) values are interpreted as seconds.
   - Strings supporting single or compound duration tokens using units ms (0.001s), s (1s), m (60s), h (3600s), and d (86400s), with optional leading + or - sign and optional whitespace (e.g., "500ms", "30s", "1.5h", "1h30m", "-10s").
   - Invalid strings (empty, unknown units, trailing garbage, booleans) must invoke self.fail(...) raising BadParameter.
4. **Bounds & Return Mode**:
   - If min is set and the parsed 	imedelta < min, fail with BadParameter.
   - If max is set and the parsed 	imedelta > max, fail with BadParameter.
   - Return datetime.timedelta by default, or loat (	d.total_seconds()) when s_seconds=True.