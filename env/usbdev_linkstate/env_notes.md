# env/usbdev_linkstate — environment notes

Elaborated directly as the design top. Instantiates `prim_filter`, compiled for
real; no stubs or blackboxes.

**Clock/reset:** this top's clock port is `clk_48mhz_i`, not `clk_i`, so the
shared single-clock helper does not apply. Same convention, named explicitly:
`clock clk_48mhz_i -both_edges`, `reset -expr {!rst_ni}`.

## Environment assumptions

**None.** All three native assertions prove with every input free.

## Baseline

3/3 proven. Bring-up: ~5 min.
