from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import urlencode
import os
import subprocess
import sys

def names(path, query, *, content=False, plugin=True):
    args = {"url": path.as_uri(), "search": query}
    if content:
        args["checkContent"] = "yes"
    env = os.environ.copy()
    if plugin:
        env["QT_PLUGIN_PATH"] = sys.argv[1]
    else:
        env.pop("QT_PLUGIN_PATH", None)
    lines = subprocess.check_output(
        ["/usr/bin/kioclient", "--noninteractive", "ls", "filenamesearch:?" + urlencode(args)],
        env=env, text=True, timeout=20,
    ).splitlines()
    return [line for line in lines if line and line != "."]

with TemporaryDirectory(prefix="dolphin-ignore-check-", dir=Path.home() / "Projects") as folder:
    repo = Path(folder)
    subprocess.run(["git", "-C", folder, "init", "-q"], check=True)
    (repo / ".gitignore").write_text("generated/\n*.tmp\n!keep.tmp\n")
    texts = {
        "generated/paired-name-ignored.txt": "uniquecontentneedle\n",
        "src/paired-name-visible.txt": "uniquecontentneedle\n",
        "src/hidden-by-pattern.tmp": "uniquecontentneedle\n",
        "src/keep.tmp": "uniquecontentneedle\n",
        "src/ordinary-content.txt": "uniquecontentneedle\n",
        "src/mañana #note.txt": "uniquecontentneedle\n",
    }
    for name, text in texts.items():
        path = repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    stock = names(repo, "paired-name", plugin=False)
    assert "paired-name-ignored.txt" in stock, stock
    assert set(names(repo, "paired-name")) == {"paired-name-visible.txt"}, names(repo, "paired-name")
    assert set(names(repo, "paired-name|\\.tmp")) == {"paired-name-visible.txt", "keep.tmp"}
    content = names(repo, "uniquecontentneedle", content=True)
    expected = {"paired-name-visible.txt", "ordinary-content.txt", "mañana #note.txt"}
    assert expected.issubset(content) and "paired-name-ignored.txt" not in content and "hidden-by-pattern.tmp" not in content, content
    assert set(names(repo / "src", "paired-name|\\.tmp")) == {"paired-name-visible.txt", "keep.tmp"}
    assert set(names(repo.parent, r"paired-name-ignored", plugin=True)) == set()
    (repo / ".gitignore").write_text("*.tmp\n!keep.tmp\n")
    assert set(names(repo, "paired-name")) == {"paired-name-visible.txt", "paired-name-ignored.txt"}
print("KIO filename and content search both honor nested rules, exceptions and updates.")
