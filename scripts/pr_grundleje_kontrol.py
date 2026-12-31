#!/usr/bin/env python3
import argparse
import datetime
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]


class Grundlejefejl(Exception):
    pass


def kraev(betingelse, besked):
    if not betingelse:
        raise Grundlejefejl(besked)


def laes_checkpoint(path):
    data = json.loads(path.read_text(encoding="utf-8"))
    kraev(data.get("format") == 1, "Ukendt checkpointformat")
    kraev(isinstance(data.get("depot"), str) and data["depot"], "Depot mangler")
    kraev(isinstance(data.get("standardgren"), str) and data["standardgren"], "Standardgren mangler")
    kraev(isinstance(data.get("aktuel_pr"), int), "Aktuel PR mangler")
    required = data.get("krævede_pr")
    kraev(isinstance(required, list) and required, "Krævede PR'er mangler")
    numbers = []
    for item in required:
        kraev(isinstance(item, dict), "Ugyldig PR-post")
        kraev(isinstance(item.get("pr"), int), "PR-nummer mangler")
        kraev(isinstance(item.get("branch"), str) and item["branch"], "PR-gren mangler")
        kraev(isinstance(item.get("formaal"), str) and item["formaal"], "PR-formål mangler")
        sha = item.get("sha", "")
        kraev(len(sha) == 40 and all(c in "0123456789abcdef" for c in sha), f"Ugyldig SHA for PR #{item['pr']}")
        numbers.append(item["pr"])
    kraev(len(numbers) == len(set(numbers)), "Dublerede PR-numre i checkpointet")
    kraev(data.get("base_pr") in numbers, "Base-PR findes ikke blandt de krævede PR'er")
    kraev(data.get("aktuel_pr") not in numbers, "Aktuel PR kan ikke også være base")
    retracted = data.get("tilbagetrukne_heads")
    kraev(isinstance(retracted, list), "Tilbagetrukne heads mangler")
    for item in retracted:
        kraev(isinstance(item, dict), "Ugyldig tilbagetrukket post")
        sha = item.get("sha", "")
        kraev(len(sha) == 40 and all(c in "0123456789abcdef" for c in sha), "Ugyldig tilbagetrukket SHA")
        kraev(isinstance(item.get("aarsag"), str) and item["aarsag"], "Årsag til tilbagetrækning mangler")
    return data


def offline_pr(checkpoint):
    return [
        {
            "number": item["pr"],
            "headRefName": item["branch"],
            "headRefOid": item["sha"],
        }
        for item in checkpoint["krævede_pr"]
    ]


def valider(checkpoint, head, open_prs, missing):
    errors = []
    required = {item["pr"]: item for item in checkpoint["krævede_pr"]}
    missing = set(missing)
    for number, item in required.items():
        if item["sha"] in missing:
            errors.append(
                f"PR #{number} {item['sha'][:12]} mangler som forfader: {item['formaal']}"
            )
    for pr in open_prs:
        number = pr["number"]
        if number == checkpoint["aktuel_pr"]:
            if pr["headRefOid"] in missing:
                errors.append(
                    f"Aktuel PR #{number} {pr['headRefOid'][:12]} mangler som forfader"
                )
            continue
        item = required.get(number)
        if item is None:
            errors.append(
                f"Uregistreret åben PR #{number} ({pr.get('headRefName', 'ukendt gren')}) kræver vurdering"
            )
        elif pr["headRefOid"] != item["sha"]:
            errors.append(
                f"PR #{number} er flyttet fra {item['sha'][:12]} til {pr['headRefOid'][:12]}; integrér og opdatér checkpointet"
            )
    for item in checkpoint["tilbagetrukne_heads"]:
        if head == item["sha"]:
            errors.append(f"HEAD er tilbagetrukket: {item['aarsag']}")
    return errors


def koer(root, arguments, allow_failure=False):
    result = subprocess.run(
        arguments,
        cwd=root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode and not allow_failure:
        detail = result.stderr.strip()[:500]
        raise Grundlejefejl(f"{' '.join(arguments)} fejlede: {detail}")
    return result


def hent_grundlag(root, checkpoint, open_prs):
    branches = {checkpoint["standardgren"]}
    branches.update(item["branch"] for item in checkpoint["krævede_pr"])
    branches.update(
        pr["headRefName"]
        for pr in open_prs
        if pr["number"] == checkpoint["aktuel_pr"]
    )
    for branch in sorted(branches):
        koer(root, ["git", "fetch", "origin", branch])


def hent_aabne_pr(root, checkpoint):
    result = koer(
        root,
        [
            "gh",
            "pr",
            "list",
            "--repo",
            checkpoint["depot"],
            "--state",
            "open",
            "--limit",
            "100",
            "--json",
            "number,headRefName,headRefOid,url",
        ],
    )
    return json.loads(result.stdout)


def manglende_forfaedre(root, checkpoint, open_prs):
    shas = [item["sha"] for item in checkpoint["krævede_pr"]]
    shas.extend(
        pr["headRefOid"]
        for pr in open_prs
        if pr["number"] == checkpoint["aktuel_pr"]
    )
    missing = []
    for sha in dict.fromkeys(shas):
        result = koer(
            root,
            ["git", "merge-base", "--is-ancestor", sha, "HEAD"],
            allow_failure=True,
        )
        if result.returncode == 1:
            missing.append(sha)
        elif result.returncode:
            detail = result.stderr.strip()[:500]
            raise Grundlejefejl(f"Kunne ikke kontrollere {sha}: {detail}")
    return missing


def vis_fejl(errors):
    print("PR-grundleje standset:", file=sys.stderr)
    for error in errors:
        print(f"- {error}", file=sys.stderr)


def online_state(root, checkpoint, no_fetch):
    open_prs = hent_aabne_pr(root, checkpoint)
    if not no_fetch:
        hent_grundlag(root, checkpoint, open_prs)
    head = koer(root, ["git", "rev-parse", "HEAD"]).stdout.strip()
    missing = manglende_forfaedre(root, checkpoint, open_prs)
    return open_prs, head, valider(checkpoint, head, open_prs, missing)


def kraev_ren(root):
    status = koer(root, ["git", "status", "--porcelain"]).stdout.strip()
    kraev(not status, "Arbejdsmappen skal være ren før sessionstart")


def pr_snapshot(open_prs):
    return [
        {
            "pr": pr["number"],
            "branch": pr["headRefName"],
            "sha": pr["headRefOid"],
        }
        for pr in sorted(open_prs, key=lambda item: item["number"])
    ]


def attestation_sti(root, session_id):
    kraev(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9-]{0,63}", session_id), "Ugyldigt sessions-ID")
    git_dir = pathlib.Path(koer(root, ["git", "rev-parse", "--git-dir"]).stdout.strip())
    if not git_dir.is_absolute():
        git_dir = root / git_dir
    return git_dir.resolve() / f"dragemod-session-{session_id}.json"


def checkpoint_hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def skriv_attestation(path, data):
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as file:
        json.dump(data, file, ensure_ascii=False, indent=2)
        file.write("\n")


def start_session(root, checkpoint, checkpoint_path, args):
    kraev(not args.offline, "--start kræver online kontrol")
    kraev(args.branch, "--branch er påkrævet med --start")
    kraev(args.branch.startswith("vibe/"), "Sessiongrenen skal ligge under vibe/")
    koer(root, ["git", "check-ref-format", "--branch", args.branch])
    path = attestation_sti(root, args.start)
    kraev_ren(root)
    open_prs, head, errors = online_state(root, checkpoint, args.no_fetch)
    if errors:
        vis_fejl(errors)
        return 1
    local = koer(
        root,
        ["git", "show-ref", "--verify", "--quiet", f"refs/heads/{args.branch}"],
        allow_failure=True,
    )
    kraev(local.returncode != 0, "Den lokale sessiongren findes allerede")
    kraev(local.returncode == 1, "Kunne ikke kontrollere den lokale sessiongren")
    remote = koer(
        root,
        ["git", "ls-remote", "--exit-code", "--heads", "origin", args.branch],
        allow_failure=True,
    )
    kraev(remote.returncode != 0, "Sessiongrenen findes allerede på origin")
    kraev(remote.returncode == 2, "Kunne ikke kontrollere sessiongrenen på origin")
    koer(root, ["git", "checkout", "-b", args.branch])
    data = {
        "format": 1,
        "session": args.start,
        "depot": checkpoint["depot"],
        "checkpoint_sha256": checkpoint_hash(checkpoint_path),
        "base_head": head,
        "branch": args.branch,
        "created_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "aabne_pr": pr_snapshot(open_prs),
    }
    skriv_attestation(path, data)
    print(f"PR-grundleje attestation oprettet for session {args.start}")
    print(f"Attestation: {path}")
    print("Orkestreringen skal verificere attesteringen før værktøjslåsen åbnes")
    return 0


def verify_session(root, checkpoint, checkpoint_path, args):
    kraev(not args.offline, "--verify-start kræver online kontrol")
    kraev_ren(root)
    path = attestation_sti(root, args.verify_start)
    data = json.loads(path.read_text(encoding="utf-8"))
    kraev(path.stat().st_mode & 0o777 == 0o600, "Attestationen skal have filadgang 600")
    kraev(data.get("format") == 1, "Ukendt attestationsformat")
    kraev(data.get("session") == args.verify_start, "Attestationens sessions-ID er forkert")
    kraev(data.get("depot") == checkpoint["depot"], "Attestationens depot er forkert")
    kraev(data.get("checkpoint_sha256") == checkpoint_hash(checkpoint_path), "Checkpointet er ændret efter sessionstart")
    head = koer(root, ["git", "rev-parse", "HEAD"]).stdout.strip()
    branch = koer(root, ["git", "branch", "--show-current"]).stdout.strip()
    kraev(data.get("base_head") == head, "HEAD er ændret efter sessionstart")
    kraev(data.get("branch") == branch, "Den aktuelle gren afviger fra attesteringen")
    open_prs, _, errors = online_state(root, checkpoint, args.no_fetch)
    kraev(data.get("aabne_pr") == pr_snapshot(open_prs), "De åbne PR'er er ændret efter sessionstart")
    if errors:
        vis_fejl(errors)
        return 1
    print(f"PR-grundleje attestation verificeret for session {args.verify_start}")
    print("Orkestreringen kan åbne værktøjslåsen for denne uændrede tilstand")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="Kontrollér PR-grundlejet før arbejde")
    parser.add_argument("--checkpoint", type=pathlib.Path, default=ROOT / "docs" / "projekt-checkpoint.json")
    parser.add_argument("--offline", action="store_true", help="Kontrollér kun registrerede forfædre uden netværk")
    parser.add_argument("--no-fetch", action="store_true", help="Hent ikke grene før online kontrollen")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--start", metavar="SESSION_ID", help="Validér og opret sessiongren med attestation")
    action.add_argument("--verify-start", metavar="SESSION_ID", help="Verificér attestation før orkestreringens oplåsning")
    parser.add_argument("--branch", help="Ny vibe/-gren til --start")
    args = parser.parse_args(argv)
    if args.branch and not args.start:
        parser.error("--branch kræver --start")
    try:
        checkpoint = laes_checkpoint(args.checkpoint)
        if args.start:
            return start_session(ROOT, checkpoint, args.checkpoint, args)
        if args.verify_start:
            return verify_session(ROOT, checkpoint, args.checkpoint, args)
        if args.offline:
            open_prs = offline_pr(checkpoint)
        else:
            if not args.no_fetch:
                hent_grundlag(ROOT, checkpoint)
            open_prs = hent_aabne_pr(ROOT, checkpoint)
        head = koer(ROOT, ["git", "rev-parse", "HEAD"]).stdout.strip()
        missing = manglende_forfaedre(ROOT, checkpoint, open_prs)
        errors = valider(checkpoint, head, open_prs, missing)
        if errors:
            vis_fejl(errors)
            return 1
        print(f"PR-grundleje verificeret for HEAD {head}")
        for item in checkpoint["krævede_pr"]:
            print(f"- PR #{item['pr']} {item['sha'][:12]}: {item['formaal']}")
        print(f"Kontrollerede åbne PR-poster: {len(open_prs)}")
        return 0
    except (Grundlejefejl, json.JSONDecodeError, OSError, KeyError, TypeError) as error:
        print(f"Kontrol af PR-grundleje fejlede: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
