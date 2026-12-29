module mayhemharness

go 1.26.10

require github.com/rancher/elemental/tests v0.0.0

replace github.com/rancher/elemental/tests => ../tests

replace go.qase.io/client => github.com/rancher/qase-go/client v0.0.0-20231114201952-65195ec001fa
