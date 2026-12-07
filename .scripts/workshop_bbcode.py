"""Print a mod's ReadMe.txt as Steam Workshop BBCode, for the upload dialog's description field.

    python .scripts/workshop_bbcode.py 3RingFixes/ReadMe.txt
"""
import re
import sys


def inline(text):
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"[url=\2]\1[/url]", text)
    text = re.sub(r"`([^`]+)`", r"[i]\1[/i]", text)
    return re.sub(r"\*\*([^*]+)\*\*", r"[b]\1[/b]", text)


def to_bbcode(markdown):
    out, in_list = [], False
    for line in markdown.splitlines():
        if line.startswith("- "):
            if not in_list:
                out.append("[list]")
                in_list = True
            out.append("[*]" + inline(line[2:]))
            continue
        if in_list:
            out.append("[/list]")
            in_list = False
        if line.startswith("# "):
            continue  # the title is the Workshop item's own title
        if line.startswith("## "):
            out.append("[h2]" + line[3:] + "[/h2]")
        else:
            out.append(inline(line))
    if in_list:
        out.append("[/list]")
    return "\n".join(out).strip() + "\n"


if __name__ == "__main__":
    sys.stdout.write(to_bbcode(open(sys.argv[1], encoding="utf-8").read()))
