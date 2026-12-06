# Feature Specification: Tabular CLI Formatting (ormat_table & HelpFormatter.write_table)

## Objective
Extend click.formatting with structured plain-text table rendering so CLI applications and custom help sections can format aligned multi-column tables with headers, dashed column rules, and per-column alignment.

## Requirements
1. **Exports**:
   - Implement ormat_table(headers, rows, align=None, col_spacing=2) -> str in click.formatting and re-export ormat_table from top-level click (src/click/__init__.py).
   - Add HelpFormatter.write_table(self, headers, rows, align=None, col_spacing=2) -> None in click.formatting respecting self.current_indent.
2. **Formatting Rules**:
   - headers: sequence of column header strings. If headers is empty, return "".
   - ows: sequence of row sequences. Cells are converted with str(...); short rows pad missing trailing cells with "".
   - Column width for column i is the maximum string length across headers[i] and every row cell in column i.
   - Output lines consist of: (1) aligned header row, (2) separator row of "-" repeated to each column's width joined by col_spacing spaces, and (3) each formatted data row.
3. **Alignment Validation**:
   - lign: optional sequence of "left", "right", or "center" matching len(headers) (defaults to all "left").
   - Raise ValueError if len(align) != len(headers) or if any alignment mode is not one of "left", "right", "center".