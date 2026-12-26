#!/usr/bin/env python3
"""Patch the grcc-generated fm_rds_tx.py: swap soapy sink -> file_sink, headless main()."""
import io
import re

SRC = r"E:\home\ai-local\RDS\fm_rds_tx.py"
DST = r"E:\home\ai-local\RDS\test_fm_rds_run.py"

with io.open(SRC, "r", encoding="utf-8") as f:
    text = f.read()

# Replace the soapy sink block with a file_sink (regex, robust to param changes)
pattern = re.compile(
    r"        self\.soapy_hackrf_sink_0 = None\n"
    r".*?"
    r"        self\.soapy_hackrf_sink_0\.set_gain\(0, 'VGA', [^\n]+\)\n",
    re.DOTALL
)
replacement = "        self.soapy_hackrf_sink_0 = blocks.file_sink(8, 'fm_out_test.bin', False)\n"
text, n = pattern.subn(replacement, text)
assert n == 1, f"soapy sink block not found (replacements: {n})"

# Replace the main() function + __main__ guard with a headless version
pattern_main = re.compile(
    r"def main\(top_block_cls=fm_rds_tx, options=None\):.*?\nif __name__ == '__main__':\n    main\(\)\n",
    re.DOTALL
)
new_main = """def main():
    qapp = Qt.QApplication(sys.argv)
    tb = fm_rds_tx()
    tb.run()
    print('GRAPH RAN OK')

if __name__ == '__main__':
    main()
"""
text, n = pattern_main.subn(new_main, text)
assert n == 1, f"main() block not found (replacements: {n})"

with io.open(DST, "w", encoding="utf-8") as f:
    f.write(text)

print(f"Written {DST} ({len(text)} chars)")
print("OK")
