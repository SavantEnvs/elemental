package fuzz

import (
	"bytes"
	"encoding/binary"
	"strings"

	"github.com/rancher/elemental/tests/e2e/helpers/elemental"
)

// Fuzz: first byte selects the helper (even: SetHostname, odd: AddSelector).
//   SetHostname: next 8 bytes are the signed index, the rest is the base name.
//   AddSelector: the rest is "key\nvalue".
func Fuzz(data []byte) int {
	if len(data) < 1 {
		return -1
	}
	sel, data := data[0], data[1:]
	if sel%2 == 0 {
		return hostname(data)
	}
	return selector(data)
}

func hostname(data []byte) int {
	if len(data) < 8 {
		return -1
	}
	index := int(int64(binary.LittleEndian.Uint64(data[:8])))
	base := string(data[8:])

	got := elemental.SetHostname(base, index)

	// Contract from the function's doc: "empty" basename when none given, and a
	// negative index is clamped to 0.
	want := base
	if want == "" {
		want = "emtpy"
	}
	if !strings.HasPrefix(got, want+"-") {
		panic("SetHostname: result lacks basename prefix: " + got)
	}
	if index < 0 && !strings.HasSuffix(got, "-000") {
		panic("SetHostname: negative index not clamped: " + got)
	}
	return 0
}

func selector(data []byte) int {
	key, value, ok := bytes.Cut(data, []byte("\n"))
	if !ok {
		return -1
	}
	out, err := elemental.AddSelector(string(key), string(value))
	if err == nil && !bytes.HasPrefix(out, []byte("  nodeSelector:")) {
		panic("AddSelector: output lacks the indented nodeSelector header")
	}
	return 0
}
