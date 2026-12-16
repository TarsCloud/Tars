"""List compiler references in working trees from the maintained submodule inventory."""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
paths = (root / "AGENTS.md").read_text().split("```text\n")[1].split("```")[0].splitlines()
pattern = r'(^|[^[:alnum:]_])(tars2[a-z0-9]+|tarsmerge|tarsc(-go)?|pb2tarscpp|TARSC_[A-Z_]+)([^[:alnum:]_]|$)'
print("repository\tkind\tfile\tline\tmatch")
for name in [".", *paths]:
    repo = root / name
    if not (repo / ".git").exists():
        sys.exit("Missing checkout " + name)
    result = subprocess.run(["git", "-c", "core.quotePath=false", "grep", "--untracked", "-nIioE", pattern,
                             "--", "*.md", "*.rst", "*.sh", "*.bat", "*.ps1", "*.cmake", "*Makefile*",
                             "*makefile*", "*.mk", "CMakeLists.txt", "*.gradle*", "build.rs", "*.yml",
                             "*.yaml", "*.json", "*.toml", "*.xml", "*.cjs", "*.py", "*.js", "*.ts",
                             "*.go", "*.php", "*.in", "*README*", "*template*", "*Jenkinsfile*"],
                            cwd=repo, capture_output=True, text=True, errors="replace")
    if result.returncode not in (0, 1):
        sys.exit(result.stderr)
    hits = set()
    for line in result.stdout.splitlines():
        path, number, match = line.rsplit(":", 2)
        lower = path.lower()
        if "template" in lower:
            kind = "template"
        elif lower.endswith((".yml", ".yaml")) or "jenkinsfile" in lower:
            kind = "ci/config"
        elif "readme" in lower or "summary.md" in lower:
            kind = "navigation"
        elif lower.endswith((".md", ".rst")):
            kind = "docs"
        else:
            kind = "source/build"
        hits.add((kind, path, number, match.strip(" ./`'\"")))
    for hit in sorted(hits):
        print(name, *hit, sep="\t")
    print(name, len(hits), file=sys.stderr)
