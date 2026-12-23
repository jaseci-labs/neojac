#!/usr/bin/env bash
set -euo pipefail

MODE=bench
FLOCK=0
export CUBE_HD=0
BENCH_SECONDS="${BENCH_SECONDS:-8}"
HEADLESS_FRAMES="${HEADLESS_FRAMES:-100000}"
NEOJAC="${NEOJAC:-neojac}"

for arg in "$@"; do
  case "$arg" in
    --jac|--c|--rust|--python|--bench|--build-bench|--run-bench|--headless) MODE="${arg#--}" ;;
    --flock) FLOCK=1 ;;
    --1080p) CUBE_HD=1 ;;
    -h|--help)
      echo "Usage: ${0##*/} [--jac | --c | --rust | --python | --bench | --build-bench | --run-bench | --headless] [--flock] [--1080p]"
      echo "The default benchmarks every twin for $BENCH_SECONDS seconds in each of two modes."
      echo "Use --build-bench and --run-bench to compile and measure separately."
      echo "Set NEOJAC, BENCH_SECONDS or HEADLESS_FRAMES to change the compiler or duration."
      exit 0 ;;
    *) echo "Unknown argument: $arg (try --help)" >&2; exit 1 ;;
  esac
done

if [[ ! "$BENCH_SECONDS" =~ ^[1-9][0-9]*$ || ! "$HEADLESS_FRAMES" =~ ^[1-9][0-9]*$ ]]; then
  echo "BENCH_SECONDS and HEADLESS_FRAMES must be positive integers." >&2
  exit 1
fi
NEOJAC="$(command -v "$NEOJAC")" || { echo "Set NEOJAC to an installed compiler." >&2; exit 1; }
if [[ "$NEOJAC" != /* ]]; then NEOJAC="$PWD/$NEOJAC"; fi
cd "$(dirname "${BASH_SOURCE[0]}")"
OUT="$PWD/build"
if [[ "$MODE" != run-bench ]]; then mkdir -p "$OUT"; fi
echo ">> $("$NEOJAC" version | head -1)"

if [ "$MODE" = "headless" ]; then
  profiles="nogc rc managed"
  for profile in $profiles; do
    echo ">> building : neojac build headless --memory $profile --release"
    "$NEOJAC" build headless --memory "$profile" --release -o "$OUT/shooter_headless_$profile"
  done

  echo ">> running  : $HEADLESS_FRAMES frames for each build, at a 240 Hz game tick ..."
  printf '\n'
  printf '==== headless shooter benchmark (%s frames, 240 Hz game tick) ====\n' "$HEADLESS_FRAMES"
  printf '  %-9s %11s %11s %8s %12s\n' "profile" "frames/s" "ns/frame" "score" "digest"
  digests=""
  for profile in $profiles; do
    out="$("$OUT/shooter_headless_$profile" "$HEADLESS_FRAMES")"
    digest="$(printf '%s\n' "$out" | sed -n 's/^shooter://p')"
    score="$(printf '%s\n' "$out" | sed -n 's/^score:\([0-9]*\).*/\1/p')"
    ns="$(printf '%s\n' "$out" | sed -n 's/^ns=//p')"
    if [[ ! "$digest" =~ ^[0-9]+$ || ! "$score" =~ ^[0-9]+$ || ! "$ns" =~ ^[1-9][0-9]*$ ]]; then
      echo "Invalid headless output for $profile" >&2
      exit 1
    fi
    fps="$(awk -v f="$HEADLESS_FRAMES" -v n="$ns" 'BEGIN { printf "%.0f", f * 1e9 / n }')"
    nsf="$(awk -v f="$HEADLESS_FRAMES" -v n="$ns" 'BEGIN { printf "%.0f", n / f }')"
    printf '  %-9s %11s %11s %8s %12s\n' "$profile" "$fps" "$nsf" "$score" "$digest"
    digests="$digests $digest"
  done
  # shellcheck disable=SC2086
  distinct="$(printf '%s\n' $digests | sort -u | wc -l | tr -d ' ')"
  if [ "$distinct" = "1" ]; then
    echo "  the three digests are equal"
  else
    echo "  !! the digests differ between memory profiles"
  fi
  printf '==================================================================\n'
  [ "$distinct" = "1" ]
  exit $?
fi

if [[ "$MODE" == build-bench || "$MODE" == run-bench ]]; then
  phase=$MODE
  MODE=bench
else
  phase=both
fi

jac_program="$OUT/shooter_jac"
build_players() {
  if [[ "$MODE" == jac || "$MODE" == bench ]]; then
    "$NEOJAC" build shooter --release -o "$jac_program" >&2
  fi
  if [[ "$MODE" != jac ]]; then
    cc_flags=(-std=c11 -O3 -Wall -Wextra)
    rust_flags=(--edition 2024 -C opt-level=3 -C codegen-units=1 -C panic=abort)
    case "$(uname -s)" in
      Linux)
        triple="$(uname -m)-linux-gnu.2.29"
        cc_flags+=("--target=$triple")
        rust_flags+=(-C "link-arg=--target=$triple")
        suffix=so
        run_path='$ORIGIN'
        ;;
      Darwin)
        suffix=dylib
        run_path=@loader_path
        ;;
      *) echo "Native library clients need Linux or macOS." >&2; exit 1 ;;
    esac
    (cd renderer && "$NEOJAC" build view.jac --lib --release -o "$OUT/libcubeview.$suffix")
  fi
  if [[ "$MODE" == c || "$MODE" == bench ]]; then
    "$NEOJAC" cc "${cc_flags[@]}" shooter.c \
      -L"$OUT" -lcubeview "-Wl,-rpath,$run_path" -o "$OUT/shooter_c"
  fi
  if [[ "$MODE" == rust || "$MODE" == bench ]]; then
    "$NEOJAC" rustc "${rust_flags[@]}" \
      -L "$OUT" -C "link-arg=-Wl,-rpath,$run_path" shooter.rs -o "$OUT/shooter_rust"
  fi
}
if [[ "$phase" != run-bench ]]; then build_players; fi
if [[ "$phase" == build-bench ]]; then exit 0; fi

run_bench() {
  local label="$1" flock="$2" report
  shift 2
  if command -v timeout >/dev/null 2>&1; then set -- timeout "$((BENCH_SECONDS + 15))" "$@"; fi
  echo ">> $label (flock=$flock)" >&2
  if ! report="$(CUBE_FLOCK="$flock" CUBE_SECONDS="$BENCH_SECONDS" "$@")"; then
    echo "$label benchmark failed." >&2
    return 1
  fi
  sed '/^BENCH_RESULT /d' <<<"$report" >&2
  awk '
    $1 != "BENCH_RESULT" {next}
    NF == 5 && $2 + 0 > 0 && $3 + 0 > 0 && $4 ~ /^[1-9][0-9]*$/ && $5 + 0 > 0 {print; n++; next}
    {bad=1}
    END {exit bad || n != 1}
  ' <<<"$report" || { echo "$label produced an invalid benchmark result." >&2; return 1; }
}

print_bench_row() {
  local label="$1" line="$2" base="$3" avg max frames ratio base_avg
  # shellcheck disable=SC2034
  read -r _tag avg max frames _secs <<<"$line"
  # shellcheck disable=SC2034
  read -r _tag base_avg _rest <<<"$base"
  ratio="$(awk -v a="$avg" -v b="$base_avg" 'BEGIN { if (b > 0) printf "%.1fx", a / b; else print "n/a" }')"
  printf '  %-6s %12.1f %12.1f %10s %10s\n' "$label" "$avg" "$max" "$frames" "$ratio"
}

# Benchmark every twin in one mode and print its table. $1: 1 for flock mode.
bench_mode() {
  local flock="$1" title jac_line c_line rust_line py_line
  if [ "$flock" = "1" ]; then
    title="flock mode: 256 boids steering every frame"
  else
    title="the plain shooter without flock simulation"
  fi
  echo ">> timing   : ${BENCH_SECONDS}s for each twin, $title (a window opens for each) ..." >&2
  jac_line="$(run_bench Jac "$flock" "$jac_program")"
  c_line="$(run_bench C "$flock" "$OUT/shooter_c")"
  rust_line="$(run_bench Rust "$flock" "$OUT/shooter_rust")"
  py_line="$(run_bench Python "$flock" "$NEOJAC" python shooter.py)"

  printf '\n'
  printf '====== JacGame Cube Shooter benchmark (%ss each, uncapped) ======\n' "$BENCH_SECONDS"
  printf '  %s\n' "$title"
  printf '  %-6s %12s %12s %10s %10s\n' "twin" "avg FPS" "max FPS" "frames" "vs Python"
  print_bench_row "Jac" "$jac_line" "$py_line"
  print_bench_row "C" "$c_line" "$py_line"
  print_bench_row "Rust" "$rust_line" "$py_line"
  print_bench_row "Python" "$py_line" "$py_line"
  printf '================================================================\n'
}

export CUBE_FLOCK="$FLOCK" CUBE_SECONDS=0
case "$MODE" in
  jac) exec "$jac_program" ;;
  c|rust) exec "$OUT/shooter_$MODE" ;;
  python) exec "$NEOJAC" python shooter.py ;;
  bench) bench_mode 0; bench_mode 1 ;;
esac
