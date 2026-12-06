#!/usr/bin/env bash
# Veröffentlicht das Projekt auf GitHub – erst nach einer Prüfung auf
# private Daten.
#
#   ./tool/publish_github.sh            prüfen, nachfragen, hochladen
#   ./tool/publish_github.sh --check    nur prüfen
#
# Eigene Suchbegriffe (Name, Server-Adresse, E-Mail, …) stehen zeilenweise
# in .private-terms im Projektordner. Die Datei ist in .gitignore und wird
# nie hochgeladen. Groß-/Kleinschreibung spielt keine Rolle, # = Kommentar.
#
# Geprüft wird die gesamte Git-Historie, nicht nur der aktuelle Stand,
# denn auf GitHub ist jeder alte Commit sichtbar.
set -euo pipefail

REPO_URL="https://github.com/AxonByteDev/PartPocket.git"
GITHUB_ACCOUNT="AxonByteDev"
AUTHOR_NAME="AxonByteDev"
AUTHOR_EMAIL="AxonByteDev@users.noreply.github.com"
BRANCH="main"
TERMS_FILE=".private-terms"
SELF="tool/publish_github.sh"

cd "$(git rev-parse --show-toplevel)"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
problems=0
fail() { red "✗ $*"; problems=$((problems + 1)); }
ok() { green "✓ $*"; }

echo "== Prüfung auf private Daten =="

# 1. Alles committet? Nur Commits werden hochgeladen; offene Änderungen
#    wären danach nicht geprüft.
if [ -n "$(git status --porcelain)" ]; then
  fail "Es gibt nicht committete Änderungen:"
  git status --short
else
  ok "Arbeitsverzeichnis sauber"
fi

# 2. Autor und Committer in allen Commits
others=$(git log --all --format='%an <%ae>%n%cn <%ce>' | sort -u |
  grep -v -x -F "$AUTHOR_NAME <$AUTHOR_EMAIL>" || true)
if [ -n "$others" ]; then
  fail "Fremde Autoren/Committer in der Historie:"
  echo "$others"
else
  ok "Alle Commits von $AUTHOR_NAME <$AUTHOR_EMAIL>"
fi
if [ "$(git config user.email)" != "$AUTHOR_EMAIL" ]; then
  fail "git config user.email ist nicht $AUTHOR_EMAIL – künftige Commits wären falsch"
fi

# 3. Suchmuster: eigene Begriffe + allgemeine Muster
patterns=()
if [ -f "$TERMS_FILE" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(echo "$line" | xargs)"
    [ -n "$line" ] && patterns+=("$line")
  done <"$TERMS_FILE"
  ok "${#patterns[@]} eigene Suchbegriffe aus $TERMS_FILE"
else
  fail "$TERMS_FILE fehlt – lege die Datei mit deinen privaten Begriffen an"
fi
if git ls-files --error-unmatch "$TERMS_FILE" >/dev/null 2>&1 ||
  git log --all --format= --name-only | grep -q -x -F "$TERMS_FILE"; then
  fail "$TERMS_FILE ist in Git gelandet!"
fi

revs=$(git rev-list --all)
scan() { # $1 = Beschreibung, Rest = git-grep-Argumente
  local what="$1"
  shift
  local hits
  hits=$(echo "$revs" | xargs git grep -I -n -i "$@" -- . ":(exclude)$SELF" 2>/dev/null |
    cut -c1-200 | sort -u -t: -k2 | head -20 || true)
  if [ -n "$hits" ]; then
    fail "$what gefunden (Commit:Datei:Zeile):"
    echo "$hits"
  fi
}

for p in "${patterns[@]+"${patterns[@]}"}"; do
  scan "Privater Begriff „${p}“" -F -e "$p"
done
scan "Lokaler Pfad" -E -e '/Users/[A-Za-z]' -e '/home/[a-z]' -e '[A-Z]:\\Users\\'
scan "Part-DB-API-Token" -E -e 'tcp_[A-Za-z0-9]{16,}'
scan "Privater Schlüssel" -F -e 'PRIVATE KEY-----'
scan "Bearer-Token" -E -e 'Bearer [A-Za-z0-9._-]{20,}'

emails=$(echo "$revs" | xargs git grep -I -h -o -E \
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z0-9.-]*[a-z]{2,}' -- . ":(exclude)$SELF" 2>/dev/null |
  grep -v -i -E '@[0-9]x\.|noreply|@example\.(com|org|net)|@anthropic\.com' |
  sort -u || true)
if [ -n "$emails" ]; then
  fail "E-Mail-Adressen gefunden:"
  echo "$emails"
fi

msgs=""
for p in "${patterns[@]+"${patterns[@]}"}"; do
  m=$(git log --all --format='%h %s' -i --grep="$p" -F || true)
  [ -n "$m" ] && msgs+="$m"$'\n'
done
if [ -n "$msgs" ]; then
  fail "Private Begriffe in Commit-Nachrichten:"
  echo "$msgs"
fi

# 4. Dateien, die nie ins Repository gehören (auch nicht in alten Commits)
secret_files=$(git log --all --format= --name-only | sort -u | grep -i -E \
  '(^|/)\.env$|\.env$|\.(apk|aab|ipa|jks|keystore|p12|p8|pem|mobileprovision|cer)$|key\.properties$|GoogleService-Info|google-services\.json|\.symbols$' ||
  true)
if [ -n "$secret_files" ]; then
  fail "Heikle Dateien in der Historie:"
  echo "$secret_files"
else
  ok "Keine Schlüssel, Builds oder .env-Dateien in der Historie"
fi

if [ "$problems" -gt 0 ]; then
  echo
  red "$problems Problem(e) gefunden – nichts wurde hochgeladen."
  exit 1
fi
ok "Keine privaten Daten gefunden"

[ "${1:-}" = "--check" ] && exit 0

# 5. GitHub-Konto: Wer hochlädt, steht öffentlich im Aktivitätsverlauf.
echo
echo "== GitHub =="
if ! command -v gh >/dev/null; then
  red "GitHub CLI fehlt: brew install gh"
  exit 1
fi
active=$(gh api user --jq .login 2>/dev/null || true)
if [ "$active" != "$GITHUB_ACCOUNT" ]; then
  red "Angemeldet als „${active:-niemand}“, nicht als $GITHUB_ACCOUNT."
  echo "Wer hochlädt, ist auf GitHub öffentlich sichtbar. Bitte wechseln:"
  echo "  gh auth login            (einmalig, Konto $GITHUB_ACCOUNT hinzufügen)"
  echo "  gh auth switch -u $GITHUB_ACCOUNT"
  exit 1
fi
ok "Angemeldet als $GITHUB_ACCOUNT"
gh auth setup-git >/dev/null

if git remote get-url origin >/dev/null 2>&1; then
  if [ "$(git remote get-url origin)" != "$REPO_URL" ]; then
    red "origin zeigt auf $(git remote get-url origin), erwartet $REPO_URL"
    exit 1
  fi
else
  git remote add origin "$REPO_URL"
fi

local_branch=$(git branch --show-current)
echo
echo "Hochladen: Branch $local_branch → $REPO_URL ($BRANCH)"
echo "$(git rev-list --count HEAD) Commits, $(git ls-files | wc -l | xargs) Dateien. Das Repository ist öffentlich."
read -r -p "Wirklich veröffentlichen? Tippe „ja“: " answer
if [ "$answer" != "ja" ]; then
  echo "Abgebrochen."
  exit 1
fi

# Kein --force: Hat GitHub schon andere Commits, bricht git ab statt sie
# zu überschreiben.
git push -u origin "$local_branch:$BRANCH"
git branch --set-upstream-to="origin/$BRANCH" "$local_branch" >/dev/null 2>&1 || true
echo
green "Fertig: ${REPO_URL%.git}"
