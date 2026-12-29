#!/usr/bin/env bash
# Builds the go-fuzz libFuzzer harness (/mayhem/misc) and the functional-oracle test binary.
# Air-gapped re-runnable (SPEC §6.5): modules resolve from the in-image cache first.
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${SANITIZER_FLAGS=-fsanitize=address}"
: "${MAYHEM_JOBS:=$(nproc)}"
export CC CXX LIB_FUZZING_ENGINE SANITIZER_FLAGS MAYHEM_JOBS
: "${GO_DEBUG_FLAGS:=-g -gdwarf-3}"

export GOFLAGS="${GOFLAGS:--mod=mod}"
export GOPROXY="${GOPROXY:-file://$(go env GOMODCACHE)/cache/download,https://proxy.golang.org,direct}"
export GOSUMDB=off

SRC="${SRC:-/mayhem}"
cd "$SRC"
go version

mkdir -p "$SRC/mayhem-build"
cd "$SRC/mayhem"
go get github.com/dvyukov/go-fuzz/go-fuzz-dep
go mod tidy

# The go-fuzz-build archive (pinned pseudo-version) already defines LLVMFuzzerInitialize
# (it waits for the Go runtime itself), so the template's go_runtime_ready.c shim would
# be a duplicate definition and is not used.

echo "=== building misc (go-fuzz-build -libfuzzer) ==="
(cd "$SRC/mayhem/harness_misc" && go-fuzz-build -libfuzzer -o "$SRC/mayhem-build/misc.a")
LSAN_O="$SRC/mayhem-build/lsan_off.o"
$CXX $SANITIZER_FLAGS $GO_DEBUG_FLAGS -c "$SRC/mayhem/lsan_off.cc" -o "$LSAN_O"
$CXX $SANITIZER_FLAGS $LIB_FUZZING_ENGINE $GO_DEBUG_FLAGS "$LSAN_O" \
    "$SRC/mayhem-build/misc.a" -o "$SRC/misc"
nm "$SRC/misc" | grep ' T LLVMFuzzerInitialize$' >/dev/null \
  || { echo "build.sh: LLVMFuzzerInitialize missing" >&2; exit 1; }

# Functional oracle: plain (unsanitized) test binary, NORMAL flags.
(cd "$SRC/mayhem" && go test -c -o "$SRC/mayhem-build/oracle.test" ./oracle)
echo "build.sh complete"
