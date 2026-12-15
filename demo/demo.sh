#!/bin/bash
# Helper for rehearsing the Session 1 demo. Usage: ./demo/demo.sh setup | check | local | feature | clean | reset
cd "$(dirname "$0")/.." || exit 1
ok() { echo "  OK    $1"; }; no() { echo "  FIX   $1"; BAD=1; }
case "$1" in
  check)
    docker info >/dev/null 2>&1 && ok "Docker is running" || no "Start Docker Desktop"
    docker image inspect python:3.12-slim >/dev/null 2>&1 && ok "Base image is downloaded" || no "Run: docker pull python:3.12-slim"
    for p in 8080 8081; do lsof -nP -iTCP:$p -sTCP:LISTEN >/dev/null 2>&1 && no "Port $p is busy. Run: ./demo/demo.sh clean, and stop the local app" || ok "Port $p is free"; done
    [ -x .venv/bin/python ] && ok "Local Python is ready" || no "Run: ./demo/demo.sh setup"
    [ "$(git branch --show-current)" = main ] && [ -z "$(git status --porcelain)" ] && ok "Code is on main with no changes" || no "Run: ./demo/demo.sh reset"
    grep -q "tickets >= 5" pricing.py && no "The discount is already in the code" || ok "The discount is not in the code yet"
    [ -z "$BAD" ] && echo "Ready for the demo." || { echo "Fix the lines above first."; exit 1; } ;;
  setup) python3 -m venv .venv && .venv/bin/pip install -q --disable-pip-version-check -r requirements.txt pytest && docker pull -q python:3.12-slim && docker build -q -t booking:1.0 . >/dev/null && echo "Setup done." ;;
  local) exec .venv/bin/python app.py ;;
  feature)
    grep -q "tickets >= 5" pricing.py && { echo "The discount is already there."; exit 0; }
    .venv/bin/python - <<'PY'
p = "pricing.py"
s = open(p).read()
open(p, "w").write(s.replace("    return total\n", "    if tickets >= 5:\n        total = total - total * 10 // 100\n    return total\n"))
p = "test_pricing.py"
s = open(p).read()
open(p, "w").write(s + "\n\ndef test_five_tickets_get_ten_percent_off():\n    assert total_price(5) == 900\n")
PY
    git diff ;;
  clean) docker rm -f test production >/dev/null 2>&1; echo "Demo containers removed." ;;
  reset)
    # Puts the app back to "before the discount", locally and on GitHub. Keeps history.
    docker rm -f test production >/dev/null 2>&1
    if [ -n "$(git status --porcelain)" ]; then git stash push -u -q -m "demo rehearsal" && echo "Unsaved changes were put in git stash."; fi
    git switch -q main && git pull -q --ff-only || { echo "Could not update main."; exit 1; }
    if grep -q "tickets >= 5" pricing.py; then
      # main is protected, so the reset also goes through a pull request and CI
      export GH_TOKEN="$(gh auth token -u Chandini-Kandula-tl)"
      git branch -D demo-reset >/dev/null 2>&1; git switch -qc demo-reset
      git checkout -q demo-start -- pricing.py test_pricing.py
      git commit -qm "Reset for the next demo" && git push -q -u origin demo-reset 2>/dev/null || { echo "Could not push the reset."; exit 1; }
      gh pr create --title "Reset for the next demo" --body "Removes the demo discount." >/dev/null || exit 1
      echo "Waiting for CI, about a minute..."
      for i in $(seq 1 40); do
        sleep 5; [ "$(gh pr view demo-reset --json mergeStateStatus --jq .mergeStateStatus)" = CLEAN ] && break
      done
      gh pr merge demo-reset --merge --delete-branch >/dev/null 2>&1 || { echo "Not merged yet. Merge the reset pull request on GitHub."; exit 1; }
      git switch -q main; git pull -q --ff-only; git branch -D demo-reset >/dev/null 2>&1
      echo "Discount removed from main on GitHub."
    fi
    git branch -D feature/group-discount >/dev/null 2>&1
    git ls-remote --exit-code --heads origin feature/group-discount >/dev/null && git push -q origin --delete feature/group-discount
    echo "Reset done. Run ./demo/demo.sh check before the next demo." ;;
  *) echo "Usage: ./demo/demo.sh setup | check | local | feature | clean | reset" ;;
esac
