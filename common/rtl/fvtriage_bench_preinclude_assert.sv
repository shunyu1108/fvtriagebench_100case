// fvtriage_bench helper: some OpenTitan RTL files use the `ASSERT macros without
// including prim_assert.sv themselves, relying on the fusesoc filelist to have
// pulled it into the compilation unit already. Listing this file first in an
// analyze call reproduces that.
`include "prim_assert.sv"
