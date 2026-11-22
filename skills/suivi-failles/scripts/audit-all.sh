#!/usr/bin/env bash
# Audit de securite en lecture seule de tous mes projets (~/dev, remote ytremblais).
# Usage : audit-all.sh [dossier_projet ...]   (sans argument : tous mes projets)
# Ne modifie rien. Ne rapporte jamais la valeur d'un secret, seulement un compte.
set -u
DEV="${DEV_DIR:-$HOME/dev}"
OWNER="${OWNER:-ytremblais}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/sum.py" <<'PY'
import sys, json
try:
    j = json.load(sys.stdin)
except Exception:
    print("  (audit indisponible : pas de lockfile ou pas de reseau)"); sys.exit()
m = j["metadata"]["vulnerabilities"]
tot = {k: v for k, v in m.items() if v and k != "total"}
print("  total:", tot or "aucune")
for n, v in j["vulnerabilities"].items():
    if v["severity"] in ("high", "critical"):
        fx = v["fixAvailable"]
        f = "oui" if fx is True else ("MAJEUR %s@%s" % (fx["name"], fx["version"]) if isinstance(fx, dict) else "non")
        via = [x["title"][:70] if isinstance(x, dict) else x for x in v["via"]][:1]
        print("  %-8s %-24s direct=%-5s fix=%-22s %s" % (v["severity"], n, v["isDirect"], f, via[0] if via else ""))
PY

projects=()
if [ $# -gt 0 ]; then projects=("$@"); else
  for g in "$DEV"/*/.git; do
    d="$(dirname "$g")"
    git -C "$d" remote get-url origin 2>/dev/null | grep -q "$OWNER" && projects+=("$d")
  done
fi

echo "# Audit securite $(date +%F) : ${#projects[@]} projets"
for p in "${projects[@]}"; do
  echo; echo "## $(basename "$p")"
  # Node : racine et sous-dossiers (backend, server...)
  while IFS= read -r pj; do
    d="$(dirname "$pj")"; [ -f "$d/package-lock.json" ] || continue
    echo "- npm : ${d#$DEV/}"
    (cd "$d" && npm audit --json 2>/dev/null | python3 -I "$TMP/sum.py")
    (cd "$d" && npm outdated 2>/dev/null | tail -n +2 | wc -l | xargs echo "  paquets obsoletes:")
  done < <(find "$p" -maxdepth 2 -name package.json -not -path '*/node_modules/*')
  # Python
  if [ -f "$p/pyproject.toml" ] && command -v uv >/dev/null; then
    echo "- python (uv) : $(basename "$p")"
    (cd "$p" && uv export --no-hashes --no-emit-project -q 2>/dev/null > "$TMP/req.txt" && uvx pip-audit -r "$TMP/req.txt" --no-deps --disable-pip 2>&1 | grep -vE 'WARNING' | tail -8)
  elif [ -f "$p/requirements.txt" ] && command -v uv >/dev/null; then
    echo "- python (requirements) : $(basename "$p")"
    (cd "$p" && uv pip compile requirements.txt -q 2>/dev/null > "$TMP/req.txt" && uvx pip-audit -r "$TMP/req.txt" --no-deps --disable-pip 2>&1 | grep -vE 'WARNING' | tail -8)
  fi
  # Docker : image de base et utilisateur
  while IFS= read -r df; do
    imgs="$(grep -E '^FROM' "$df" | awk '{print $2}' | tr '\n' ' ')"
    grep -qE '^USER ' "$df" && u="non-root" || u="ROOT"
    echo "- docker : ${df#$DEV/} | $imgs| $u"
    echo "$imgs" | grep -qE 'node:(1[0-9]|20)([^0-9]|$)' && echo "  ALERTE : Node 20 ou moins = fin de vie (EOL 30 avr. 2026)"
  done < <(find "$p" -maxdepth 2 -name 'Dockerfile*' -not -path '*/node_modules/*')
  # Secrets : fichiers sensibles suivis + gitleaks (historique complet) ; jamais de valeur affichee
  t="$(git -C "$p" ls-files | grep -E '(^|/)\.env($|\.local$|\.production$)|\.pem$|\.key$|serviceAccount|\.p12$')"
  [ -n "$t" ] && echo "- ALERTE fichiers sensibles suivis : $t"
  if command -v gitleaks >/dev/null; then
    gitleaks git "$p" --redact --no-banner --exit-code 0 -r "$TMP/gl.json" >/dev/null 2>&1
    python3 -I - "$TMP/gl.json" <<'PY'
import sys, json, collections
try: L = json.load(open(sys.argv[1]))
except Exception: L = []
print("- gitleaks (historique) : %d resultat(s)" % len(L))
c = collections.Counter((x["RuleID"], x["File"]) for x in L)
for (r, f), n in c.most_common(8): print("    %-18s x%-3d %s" % (r, n, f[:80]))
if L: print("    A TRIER : exemple de doc, cle publique (Supabase anon) ou vrai secret ? Voir le guide, section G.")
PY
  else
    echo "- gitleaks absent (brew install gitleaks) : scan de secrets non effectue"
  fi
done
echo; echo "# Fin. Rien n'a ete modifie."
