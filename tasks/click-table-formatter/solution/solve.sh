#!/usr/bin/env bash
set -euo pipefail

cd /app
git apply <<'HARBOR_PATCH_EOF'
diff --git a/src/click/__init__.py b/src/click/__init__.py
index 2610d0e..b7c0290 100644
--- a/src/click/__init__.py
+++ b/src/click/__init__.py
@@ -35,6 +35,7 @@ from .exceptions import FileError as FileError
 from .exceptions import MissingParameter as MissingParameter
 from .exceptions import NoSuchOption as NoSuchOption
 from .exceptions import UsageError as UsageError
+from .formatting import format_table as format_table
 from .formatting import HelpFormatter as HelpFormatter
 from .formatting import wrap_text as wrap_text
 from .globals import get_current_context as get_current_context
diff --git a/src/click/formatting.py b/src/click/formatting.py
index ddd2a2f..880db47 100644
--- a/src/click/formatting.py
+++ b/src/click/formatting.py
@@ -275,6 +275,19 @@ class HelpFormatter:
         finally:
             self.dedent()
 
+    def write_table(
+        self,
+        headers: t.Sequence[str],
+        rows: t.Sequence[t.Sequence[t.Any]],
+        align: t.Optional[t.Sequence[str]] = None,
+        col_spacing: int = 2,
+    ) -> None:
+        """Writes an aligned plain-text table into the buffer."""
+        rendered = format_table(headers, rows, align=align, col_spacing=col_spacing)
+        if rendered:
+            for line in rendered.splitlines():
+                self.write(f"{'':>{self.current_indent}}{line}\n")
+
     def getvalue(self) -> str:
         """Returns the buffer contents."""
         return "".join(self.buffer)
@@ -299,3 +312,51 @@ def join_options(options: t.Sequence[str]) -> t.Tuple[str, bool]:
 
     rv.sort(key=lambda x: x[0])
     return ", ".join(x[1] for x in rv), any_prefix_is_slash
+
+
+def format_table(
+    headers: t.Sequence[str],
+    rows: t.Sequence[t.Sequence[t.Any]],
+    align: t.Optional[t.Sequence[str]] = None,
+    col_spacing: int = 2,
+) -> str:
+    """Formats tabular CLI data with column headers, separator rules, and
+    configurable per-column alignment (`"left"`, `"right"`, `"center"`).
+    """
+    num_cols = len(headers)
+    if num_cols == 0:
+        return ""
+    alignments = list(align) if align is not None else ["left"] * num_cols
+    if len(alignments) != num_cols:
+        raise ValueError("Length of 'align' must match length of 'headers'.")
+    for mode in alignments:
+        if mode not in ("left", "right", "center"):
+            raise ValueError(f"Unsupported alignment mode: {mode!r}")
+
+    str_headers = [str(h) for h in headers]
+    str_rows = [[str(cell) if idx < len(r) else "" for idx, cell in enumerate(list(r) + [""] * max(0, num_cols - len(r)))][:num_cols] for r in rows]
+
+    widths = [len(h) for h in str_headers]
+    for r in str_rows:
+        for i, cell in enumerate(r):
+            if len(cell) > widths[i]:
+                widths[i] = len(cell)
+
+    sep = " " * max(1, col_spacing)
+
+    def _pad(text: str, width: int, mode: str) -> str:
+        if mode == "right":
+            return text.rjust(width)
+        if mode == "center":
+            return text.center(width)
+        return text.ljust(width)
+
+    lines = [
+        sep.join(_pad(str_headers[i], widths[i], alignments[i]).rstrip() if i == num_cols - 1 and alignments[i] == "left" else _pad(str_headers[i], widths[i], alignments[i]) for i in range(num_cols)),
+        sep.join("-" * widths[i] for i in range(num_cols)),
+    ]
+    for r in str_rows:
+        lines.append(
+            sep.join(_pad(r[i], widths[i], alignments[i]).rstrip() if i == num_cols - 1 and alignments[i] == "left" else _pad(r[i], widths[i], alignments[i]) for i in range(num_cols))
+        )
+    return "\n".join(lines)
\ No newline at end of file
HARBOR_PATCH_EOF
