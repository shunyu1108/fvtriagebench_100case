# cc_fifo — environment notes

Source: pulp-platform/common_cells @ db42769334b4589b4b3fc671b34513bdb98be565

The runtime properties come from `common_cells/formal/cc_fifo_properties.sv` —
native, written by pulp-platform for their SymbiYosys flow, bound onto the DUT.
Not authored here.

## Assumes

`full_write` and `empty_read` are the FIFO's contract with its **user**, not a
property of the FIFO:

```systemverilog
`ASSERT(full_write,  full_o  |-> ~push_i, ...)
`ASSERT(empty_read,  empty_o |-> ~pop_i,  ...)
```

With `push_i`/`pop_i` free the solver pushes into a full queue and they fail on
pristine RTL. `cc_fifo_env_assume.sv` restores the contract, so both are
**documented-as-assumed** and no case targets them.

Baseline with the assumes: **9/9 proven.**
