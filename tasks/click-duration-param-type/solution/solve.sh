#!/usr/bin/env bash
set -euo pipefail

cd /app
git apply <<'HARBOR_PATCH_EOF'
diff --git a/src/click/__init__.py b/src/click/__init__.py
index 2610d0e..b7d7d77 100644
--- a/src/click/__init__.py
+++ b/src/click/__init__.py
@@ -54,6 +54,8 @@ from .termui import unstyle as unstyle
 from .types import BOOL as BOOL
 from .types import Choice as Choice
 from .types import DateTime as DateTime
+from .types import DURATION as DURATION
+from .types import Duration as Duration
 from .types import File as File
 from .types import FLOAT as FLOAT
 from .types import FloatRange as FloatRange
diff --git a/src/click/types.py b/src/click/types.py
index a70fd58..07fd6c7 100644
--- a/src/click/types.py
+++ b/src/click/types.py
@@ -2,7 +2,7 @@ import os
 import stat
 import sys
 import typing as t
-from datetime import datetime
+from datetime import datetime, timedelta
 from gettext import gettext as _
 from gettext import ngettext
 
@@ -1091,3 +1091,88 @@ BOOL = BoolParamType()
 
 #: A UUID parameter.
 UUID = UUIDParameterType()
+
+
+class Duration(ParamType):
+    """The `Duration` type converts human-readable duration strings such as
+    `"500ms"`, `"30s"`, `"5m"`, `"2h"`, `"1d"`, or compound forms like
+    `"1h30m"` into :class:datetime.timedelta objects (or float seconds when
+    `as_seconds=True`), with optional `min` and `max` bounds.
+    """
+
+    name = "duration"
+    _UNITS = {
+        "ms": 0.001,
+        "s": 1.0,
+        "m": 60.0,
+        "h": 3600.0,
+        "d": 86400.0,
+    }
+
+    def __init__(
+        self,
+        min: t.Optional[timedelta] = None,
+        max: t.Optional[timedelta] = None,
+        as_seconds: bool = False,
+    ) -> None:
+        self.min = min
+        self.max = max
+        self.as_seconds = as_seconds
+
+    def convert(
+        self, value: t.Any, param: t.Optional["Parameter"], ctx: t.Optional["Context"]
+    ) -> t.Any:
+        import datetime as _dt
+        import re as _re
+
+        if isinstance(value, _dt.timedelta):
+            td = value
+        elif isinstance(value, (int, float)) and not isinstance(value, bool):
+            td = _dt.timedelta(seconds=float(value))
+        elif isinstance(value, str):
+            raw = value.strip()
+            if not raw:
+                self.fail(_("{value!r} is not a valid duration.").format(value=value), param, ctx)
+            sign = -1.0 if raw.startswith("-") else 1.0
+            if raw[0] in "+-":
+                raw = raw[1:].strip()
+            if not raw:
+                self.fail(_("{value!r} is not a valid duration.").format(value=value), param, ctx)
+            pattern = _re.compile(r"(\d+(?:\.\d+)?)\s*(ms|s|m|h|d)")
+            pos = 0
+            total_seconds = 0.0
+            matched = False
+            for m in pattern.finditer(raw):
+                if m.start() != pos:
+                    self.fail(_("{value!r} is not a valid duration.").format(value=value), param, ctx)
+                matched = True
+                pos = m.end()
+                amount = float(m.group(1))
+                unit = m.group(2)
+                total_seconds += amount * self._UNITS[unit]
+            if not matched or pos != len(raw):
+                self.fail(_("{value!r} is not a valid duration.").format(value=value), param, ctx)
+            td = _dt.timedelta(seconds=sign * total_seconds)
+        else:
+            self.fail(_("{value!r} is not a valid duration.").format(value=value), param, ctx)
+
+        if self.min is not None and td < self.min:
+            self.fail(
+                _("{value} is smaller than the minimum valid duration {min}.").format(
+                    value=td, min=self.min
+                ),
+                param,
+                ctx,
+            )
+        if self.max is not None and td > self.max:
+            self.fail(
+                _("{value} is larger than the maximum valid duration {max}.").format(
+                    value=td, max=self.max
+                ),
+                param,
+                ctx,
+            )
+        return td.total_seconds() if self.as_seconds else td
+
+
+DURATION = Duration()
\ No newline at end of file
HARBOR_PATCH_EOF
