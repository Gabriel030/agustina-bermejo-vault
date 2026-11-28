#!/usr/bin/env python3
import json, re, subprocess, sys
from datetime import datetime, timezone
from pathlib import Path

REPO = "Gabriel030/agustina-bermejo-app"
BASE = Path.home() / ".claude" / "orquestacion"
JSON_PATH = BASE / "tablero.json"
NOTE = Path("/Users/gabriel/Documentos No SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap frontend/Tablero de control.md")
CADENCE = 15
ACTIVE_DAYS = 3
LOG_LIMIT = 30


def gh(args):
    out = subprocess.run(["gh", *args, "--repo", REPO], capture_output=True, text=True, timeout=40).stdout
    return json.loads(out) if out.strip() else []


def migrations_since_release():
    repo = str(Path.home() / "Documentos No SYNC" / "proyectos" / "agustina-bermejo-app")
    folder = "backend/src/main/resources/db/migration"
    subprocess.run(["git", "-C", repo, "fetch", "-q", "origin"], capture_output=True, timeout=60)
    added = subprocess.run(["git", "-C", repo, "diff", "--name-only", "--diff-filter=A", "origin/master", "origin/develop", "--", folder],
                           capture_output=True, text=True, timeout=30).stdout.split()
    names = sorted((Path(a).name.split("__")[0] for a in added), key=lambda v: int(v[1:]))
    listing = subprocess.run(["git", "-C", repo, "ls-tree", "--name-only", "origin/develop", folder + "/"],
                             capture_output=True, text=True, timeout=30).stdout.split()
    last = max((Path(f).name.split("__")[0] for f in listing), key=lambda v: int(v[1:]), default="")
    return names, last


RANKS = {"running": 0, "active": 1, "paused": 2, "no_date": 3, "queued": 4, "noted": 5, "done": 6, "discarded": 7}


def running_epics():
    registry = json.loads((BASE / "agentes.json").read_text(encoding="utf-8"))
    counts = {}
    for agent in registry:
        match = re.match(r"E(\d+)\b", agent.get("paquete", ""))
        if agent.get("estado") == "en curso" and match:
            counts[int(match.group(1))] = counts.get(int(match.group(1)), 0) + 1
    return counts


def epic_rank(epic):
    if epic.get("running"):
        key = "running"
    elif epic.get("activity"):
        key = epic["activity"]
    else:
        key = epic["state"]
    days = epic.get("days_since_pr")
    return (RANKS.get(key, 8), days if days is not None else 9999, epic["number"])


def apply_activity(data):
    merged = {p["number"]: p["mergedAt"] for p in gh(["pr", "list", "--state", "merged", "--limit", "700", "--json", "number,mergedAt"])}
    now = datetime.now(timezone.utc)
    running = running_epics()
    for epic in data["epics"]:
        epic["running"] = running.get(epic["number"], 0)
        if epic["state"] not in ("in_progress", "queued", "paused"):
            epic.pop("activity", None)
            continue
        dates = [merged[n] for n in epic.get("prs", []) if n in merged]
        last = max(dates) if dates else None
        epic["last_pr_at"] = last
        if epic["state"] == "queued" and not epic.get("percent"):
            epic["activity"] = "queued"
        elif last is None:
            epic["activity"] = "no_date"
        else:
            days = (now - datetime.fromisoformat(last.replace("Z", "+00:00"))).days
            epic["activity"] = "active" if days <= ACTIVE_DAYS else "paused"
            epic["days_since_pr"] = days
    data["epics"].sort(key=epic_rank)


def epic_of(title):
    tagged = re.search(r"\((E\d+)\b", title)
    if tagged:
        return tagged.group(1)
    return "?"


def sync():
    data = json.loads(JSON_PATH.read_text(encoding="utf-8"))
    release = data["release"]
    masters = gh(["pr", "list", "--base", "master", "--state", "merged", "--limit", "10", "--json", "number,title,mergedAt,headRefName"])
    releases = [p for p in masters if p["headRefName"].startswith(("release/", "hotfix/"))]
    if releases:
        latest = max(releases, key=lambda p: p["mergedAt"])
        if latest["mergedAt"] > release["last_release_merged_at"]:
            release.update(last_release_pr=latest["number"], last_release_title=latest["title"], last_release_merged_at=latest["mergedAt"])
    merged = gh(["pr", "list", "--base", "develop", "--state", "merged", "--limit", "60", "--json", "number,title,mergedAt"])
    merged.sort(key=lambda p: p["mergedAt"], reverse=True)
    known = {entry["number"] for entry in data["log"]}
    last_logged = max((entry["merged_at"] for entry in data["log"]), default="")
    fresh = [p for p in merged if p["number"] not in known and p["mergedAt"] > last_logged]
    for p in fresh:
        data["log"].append({"number": p["number"], "title": p["title"], "merged_at": p["mergedAt"], "epic": epic_of(p["title"])})
    data["log"].sort(key=lambda e: e["merged_at"], reverse=True)
    data["log"] = data["log"][:LOG_LIMIT]
    since = [p for p in merged if p["mergedAt"] > release["last_release_merged_at"]]
    release["prs_since"] = len(since)
    release["prs_since_numbers"] = [p["number"] for p in since]
    release["remaining_for_cadence"] = max(0, CADENCE - len(since))
    names, last = migrations_since_release()
    release["migrations_since"] = names
    if last:
        release["last_migration"] = last
    apply_activity(data)
    data["generated"] = datetime.now().astimezone().isoformat()
    JSON_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    write_note(data)
    return data, fresh


def write_note(data):
    release = data["release"]
    text = NOTE.read_text(encoding="utf-8")
    labels = {"active": "🟢 activa", "paused": "⏸ pausada", "no_date": "❔ sin fecha de PR", "queued": "⏳ en cola"}
    by_number = {e["number"]: e for e in data["epics"]}

    def restate(match):
        epic = by_number.get(int(match.group(1)))
        if not epic or "activity" not in epic:
            return match.group(0)
        label = labels[epic["activity"]]
        if epic.get("running"):
            label = f"▶ corriendo ahora ({epic['running']}) · " + label
        if epic.get("days_since_pr") is not None:
            label += f" (último PR hace {epic['days_since_pr']} d)"
        return match.group(0).replace(match.group(2), label, 1)

    text = re.sub(r"^\| \[\[Épica (\d+) - [^\]]*\]\] \| ([^|]*?) \|", restate, text, flags=re.M)
    lines = text.split("\n")
    idx = [i for i, l in enumerate(lines) if re.match(r"^\| \[\[Épica \d+ - ", l)]
    if idx and idx[-1] - idx[0] == len(idx) - 1:
        rows = sorted((lines[i] for i in idx), key=lambda l: epic_rank(by_number[int(re.match(r"^\| \[\[Épica (\d+) - ", l).group(1))]) if int(re.match(r"^\| \[\[Épica (\d+) - ", l).group(1)) in by_number else (99, 0, 0))
        lines[idx[0]:idx[-1] + 1] = rows
        text = "\n".join(lines)
    block = (
        "## Release\n\n"
        f"- Último release a master: PR #{release['last_release_pr']} ({release['last_release_merged_at']}) — {release['last_release_title']}\n"
        f"- PRs mergeados a develop desde ese corte: **{release['prs_since']}** (faltan {release['remaining_for_cadence']} para la cadencia de {CADENCE})\n"
        f"- Migraciones acumuladas desde el release: {', '.join(release['migrations_since']) or 'ninguna'} (última en develop: {release['last_migration']})\n\n"
    )
    text = re.sub(r"## Release\n.*?(?=## Alertas)", lambda _: block, text, count=1, flags=re.S)
    rows = "\n".join(
        f"| #{e['number']} | {e['merged_at'][:10]} | {e['epic']} | {e['title'][:100]} |" for e in data["log"]
    )
    log = (
        "## Log de merges\n\nÉpica `?` = el título no trae etiqueta (E29 D); revisar a mano.\n\n"
        "| PR | Fecha | Épica | Título |\n|---|---|:---:|---|\n" + rows + "\n"
    )
    text = re.sub(r"## Log de merges\n.*\Z", lambda _: log, text, count=1, flags=re.S)
    NOTE.write_text(text, encoding="utf-8")


def message(data, fresh):
    lines = []
    for p in sorted(fresh, key=lambda p: p["number"])[:5]:
        epic = epic_of(p["title"])
        if epic == "?":
            lines.append(f"PR #{p['number']} se mergeó sin etiqueta de épica en el título: «{p['title'][:80]}». Asignale épica en el tablero a mano.")
        else:
            lines.append(f"PR #{p['number']} entró en {epic}: revisá el % y el estado de {epic} en Tablero de control.md y en tablero.json, y el estado de su spec si el PR la cierra.")
    if len(fresh) > 5:
        lines.append(f"(y {len(fresh) - 5} PRs más)")
    release = data["release"]
    if release["remaining_for_cadence"] == 0:
        lines.append(f"Cadencia alcanzada: {release['prs_since']} PRs desde el último release. Hay que abrir el PR release/* y priorizar su merge.")
    return lines


def main():
    if "--hook" in sys.argv:
        try:
            payload = json.load(sys.stdin)
        except ValueError:
            return
        command = (payload.get("tool_input") or {}).get("command", "")
        if not re.search(r"\bgh\s+pr\s+merge\b", command):
            return
    data, fresh = sync()
    lines = message(data, fresh)
    if "--hook" in sys.argv:
        if lines:
            print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "Tablero de control: " + " ".join(lines)}}, ensure_ascii=False))
    else:
        print("\n".join(lines) or "Sin PRs nuevos.")


if __name__ == "__main__":
    main()
