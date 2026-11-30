#!/bin/sh
# T16 (a broken math font must turn the PDF check red) and T17 (unsupported Quarto keys must warn).
# usage: tools/negative_tests.sh [t16|t17|lot|chair|all]     needs quarto, a current TeX Live, python with tools/requirements.txt
# MIT licensed. Exit status 1 when a negative test fails to fail.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
EX="$ROOT/classes/dataimago-thesis/example"
PY=${PYTHON:-python3}
WHICH=${1:-all}
status=0

t17() {
  echo "== T17 unsupported keys"
  R="$ROOT"; out=""
  printf 'toc: false\ntoc-depth: 3\n' > "$EX/_quarto-t17.yml"
  out=$(cd "$EX" && TEXINPUTS="$R/classes/dataimago-thesis//:$R/profiles//:" THESIS_PROFILES_DIR="$R/profiles" QUARTO_PROFILE=house,t17 \
    quarto render --to pdf --output-dir _build/t17 \
      -M geometry:margin=1in -M mainfont:Nonexistent -M monofont:Nonexistent -M linkcolor:red 2>&1 || true)
  rm -f "$EX/_quarto-t17.yml"
  [ -f "$EX/_build/t17/thesis.pdf" ] || { echo "FAIL: an unsupported key broke the build instead of being ignored (index.log)"; status=1; }
  for key in geometry mainfont monofont linkcolor toc toc-depth; do
    echo "$out" | grep -q "dataimago-thesis: '$key' is ignored; set " || { echo "FAIL: no warning for '$key'"; status=1; }
  done
  [ $status -eq 0 ] && echo "ok: every unsupported key produced a warning naming its replacement"
}

t16() {
  echo "== T16 broken math font"
  if ! fc-list 2>/dev/null | grep -qi "Noto Sans Math"; then
    echo "SKIP: Noto Sans Math is not installed (CI installs apt's fonts-noto-core, version 2.001)"; return
  fi
  T=$(mktemp -d)
  mkdir -p "$T/profiles"
  cp "$ROOT/profiles/house.yaml" "$T/profiles/house.yaml"
  cp "$ROOT/tests/negative/noto-math.yaml" "$T/profiles/noto-math.yaml"
  texlua "$ROOT/classes/dataimago-thesis/thesis-profile.lua" "$T/profiles" noto-math
  printf 'thesis:\n  profile: noto-math\n' > "$EX/_quarto-noto-math.yml"
  (cd "$EX" && TEXINPUTS="$ROOT/classes/dataimago-thesis//:$T/profiles//:" THESIS_PROFILES_DIR="$T/profiles" QUARTO_PROFILE=noto-math \
     quarto render --to pdf --output-dir _build/noto-math >/dev/null 2>&1 || true)
  rm -f "$EX/_quarto-noto-math.yml"
  if [ ! -f "$EX/_build/noto-math/thesis.pdf" ]; then
    if grep -qiE "math table|MATH table|not a math font|math font" "$EX/index.log" 2>/dev/null; then
      echo "ok: the build itself stopped on the broken math font (red)"
    else
      echo "FAIL: the build failed, but not on the math font (see index.log); the negative test proved nothing"; status=1
    fi
    rm -rf "$T"; return
  fi
  res=$("$PY" "$ROOT/tools/check_pdf.py" --pdf "$EX/_build/noto-math/thesis.pdf" --profile noto-math --profiles-dir "$T/profiles" 2>&1)
  rc=$?
  echo "$res" | grep -E "T3|math" | head -3
  rm -rf "$T"
  if [ $rc -eq 0 ]; then echo "FAIL: the PDF check stayed green on a silent math-font fallback"; status=1
  elif echo "$res" | grep -q "LatinModernMath"; then echo "ok: check_pdf.py turned red on the fallback"
  else echo "FAIL: red, but not for the math fallback"; status=1; fi
}

# C32: lot.mode auto prints no List of Tables when no table has a caption (the example's only
# uncaptioned table is in the appendix; the profile "nocap" hides the captioned one)
lot() {
  echo "== C32 no List of Tables without a captioned table"
  printf 'thesis:\n  profile: house\n' > "$EX/_quarto-nocap.yml"
  (cd "$EX" && TEXINPUTS="$ROOT/classes/dataimago-thesis//:$ROOT/profiles//:" THESIS_PROFILES_DIR="$ROOT/profiles" QUARTO_PROFILE=house,nocap \
     quarto render --to pdf --output-dir _build/nocap >/dev/null 2>&1 || true)
  rm -f "$EX/_quarto-nocap.yml"
  [ -f "$EX/_build/nocap/thesis.pdf" ] || { echo "FAIL: the nocap build failed (index.log)"; status=1; return; }
  txt=$(pdftotext "$EX/_build/nocap/thesis.pdf" - )
  echo "$txt" | grep -q "List of Tables" && { echo "FAIL: a List of Tables was printed without captioned tables"; status=1; return; }
  echo "$txt" | grep -q "List of Figures" || { echo "FAIL: the List of Figures (captioned figures exist) is missing"; status=1; return; }
  echo "ok: no List of Tables, List of Figures still printed"
}

# A thesis with an advisor alone: no department, no further committee member, no title for the
# advisor and no field for the degree. Both profiles must build it and print nothing in the
# place of what was not given (no dangling comma or "in", no empty line of a statement).
chair() {
  echo "== chair alone: no department, members, titles or field"
  D="$ROOT/classes/dataimago-thesis/_chair-only"
  rm -rf "$D" && mkdir "$D" && (cd "$EX" && tar cf - --exclude=_build --exclude='*.log' --exclude='*.aux' --exclude='*.toc' --exclude='*.tex' .) | (cd "$D" && tar xf -)
  sed -i.bak -e '/^  department:/d' -e '/^    field:/d' -e '/^  committee:/,/^  [a-z]/{/^  committee:/d;/^    - /d;}' \
    -e 's/, title: Professor, role: chair/, role: chair/' "$D/_quarto.yml" && rm -f "$D/_quarto.yml.bak"
  if grep -qE 'department:|Sam Placeholder|title: Professor|field:' "$D/_quarto.yml"; then
    echo "FAIL: the test could not strip the example's _quarto.yml"; status=1; rm -rf "$D"; return
  fi
  for prof in house cu-boulder; do
    (cd "$D" && TEXINPUTS="$ROOT/classes/dataimago-thesis//:$ROOT/profiles//:" THESIS_PROFILES_DIR="$ROOT/profiles" QUARTO_PROFILE=$prof \
       quarto render --to pdf --output-dir "_build/$prof" > "_build-$prof.txt" 2>&1 || true)
    pdf="$D/_build/$prof/thesis.pdf"
    if [ ! -f "$pdf" ]; then echo "FAIL: $prof did not build with an advisor alone"; grep -m3 -A3 'dataimago-thesis Error\|^!' "$D/index.log" 2>/dev/null; status=1; continue; fi
    txt=$(pdftotext -layout -l 3 "$pdf" -)   # the title, committee, copyright and abstract pages
    echo "$txt" | grep -q "Jordan Reader" || { echo "FAIL: $prof does not print the advisor"; status=1; }
    bad=$(echo "$txt" | grep -nE 'Sam Placeholder|Riley Sample|Department of Applied Studies|Applied Studies|Professor|, *,|Doctor of Philosophy in|Ph\.D\., *\)|directed by *$|Reader, *$|\{[a-zA-Z]+\}' || true)
    if pdfinfo -meta "$pdf" 2>/dev/null | grep -qE ', *,'; then echo "FAIL: $prof: the PDF's metadata joins an absent value with commas"; status=1; fi
    if [ -n "$bad" ]; then echo "FAIL: $prof prints something in the place of what was not given:"; echo "$bad"; status=1
    else echo "ok: $prof builds with an advisor alone and prints nothing invented"; fi
  done
  [ $status -eq 0 ] && rm -rf "$D"
}

case "$WHICH" in t16) t16;; t17) t17;; lot) lot;; chair) chair;; *) t17; t16; lot; chair;; esac
exit $status
