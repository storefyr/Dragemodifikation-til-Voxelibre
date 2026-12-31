#!/usr/bin/env python3
import argparse
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]


class Genoptagelsesfejl(Exception):
    pass


def kraev(betingelse, besked):
    if not betingelse:
        raise Genoptagelsesfejl(besked)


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
        raise Genoptagelsesfejl(f"{' '.join(arguments)} fejlede: {detail}")
    return result


def hent_grundlag(root, checkpoint):
    branches = {checkpoint["standardgren"]}
    branches.update(item["branch"] for item in checkpoint["krævede_pr"])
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
            raise Genoptagelsesfejl(f"Kunne ikke kontrollere {sha}: {detail}")
    return missing


def main(argv=None):
    parser = argparse.ArgumentParser(description="Kontrollér projektlagerets genoptagelsesgrundlag")
    parser.add_argument("--checkpoint", type=pathlib.Path, default=ROOT / "docs" / "projekt-checkpoint.json")
    parser.add_argument("--offline", action="store_true", help="Kontrollér kun registrerede forfædre uden netværk")
    parser.add_argument("--no-fetch", action="store_true", help="Hent ikke grene før online kontrollen")
    args = parser.parse_args(argv)
    try:
        checkpoint = laes_checkpoint(args.checkpoint)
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
            print("Genoptagelse standset:", file=sys.stderr)
            for error in errors:
                print(f"- {error}", file=sys.stderr)
            return 1
        print(f"Genoptagelse verificeret for HEAD {head}")
        for item in checkpoint["krævede_pr"]:
            print(f"- PR #{item['pr']} {item['sha'][:12]}: {item['formaal']}")
        print(f"Kontrollerede åbne PR-poster: {len(open_prs)}")
        return 0
    except (Genoptagelsesfejl, json.JSONDecodeError, OSError, KeyError, TypeError) as error:
        print(f"Genoptagelseskontrol fejlede: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
