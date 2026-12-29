package oracle

import (
	"testing"

	"github.com/rancher/elemental/tests/e2e/helpers/elemental"
)

func TestSetHostname(t *testing.T) {
	cases := []struct {
		base string
		idx  int
		want string
	}{
		{"node", 5, "node-005"},
		{"node", 0, "node-000"},
		{"node", -3, "node-000"},
		{"", 12, "emtpy-012"},
		{"vm", 1234, "vm-1234"},
	}
	for _, c := range cases {
		if got := elemental.SetHostname(c.base, c.idx); got != c.want {
			t.Errorf("SetHostname(%q,%d)=%q want %q", c.base, c.idx, got, c.want)
		}
	}
}

func TestAddSelector(t *testing.T) {
	out, err := elemental.AddSelector("env", "prod")
	if err != nil {
		t.Fatal(err)
	}
	want := "  nodeSelector:\n    matchLabels:\n        env: prod\n"
	if string(out) != want {
		t.Errorf("AddSelector=%q want %q", out, want)
	}
}
