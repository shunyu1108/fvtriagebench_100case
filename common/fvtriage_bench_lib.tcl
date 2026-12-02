# Shared JasperGold preamble/epilogue for the fvtriage_bench env/<top> environments.
#
# Every env/<top>/jasper.tcl sources this file, so the bring-up, the buggy runs
# and the golden-fixed runs all execute byte-identical infrastructure.  The ONLY
# thing that varies between a baseline run and a case run is which directory the
# DUT source is picked from (SRC_DIR), never the assumes or the proof setup.
#
# Env vars consumed:
#   FB          - fvtriage_bench root
#   SRC_DIR     - directory that may hold a case's modified source file(s)
#   STATUS_FILE - where to dump machine readable per-property status
#   TIME_LIMIT  - prove time limit

# Return the path of RTL file $f: the case copy if the case provides one,
# otherwise the pristine copy.  This is how a buggy run differs from a
# baseline run -- and it is the only way they differ.
proc dut {f} {
  global env
  if {[info exists env(SRC_DIR)] && [file exists "$env(SRC_DIR)/$f"]} {
    return "$env(SRC_DIR)/$f"
  }
  # OpenTitan sources live in rtl_dut, pulp-platform ones in rtl_pulp.  They are
  # kept apart because both projects ship an assertion header that defines
  # PRIM_ASSERT_SV, so whichever is read first silences the other.  No
  # environment may span the two trees.
  foreach d {rtl_dut rtl_pulp} {
    if {[file exists "$env(FB)/common/$d/$f"]} { return "$env(FB)/common/$d/$f" }
  }
  error "no source for $f in rtl_dut or rtl_pulp"
}

proc support {f} {
  global env
  return "$env(FB)/common/rtl/$f"
}

proc fvtriage_bench_start {} {
  global env
  clear -all
  source $env(FB)/common/jaspergold_common_message_process.tcl
}

# Same clock/reset convention as common/run_fpv.tcl, which itself mirrors
# the "else" branch of the official OpenTitan hw/formal/tools/jaspergold/fpv.tcl.
proc fvtriage_bench_clock_reset {} {
  clock clk_i -both_edges
  reset -expr {!rst_ni}
  clock -rate -default clk_i
}

# Properties that cannot hold at this block's boundary standalone, because they
# depend on integration context the environment does not model.  Excluding them
# EXPLICITLY is the honest option: the alternative is either to ship an
# environment whose baseline fails on correct RTL, or to add an assume strong
# enough to force them true -- which in this codebase has already been shown to
# make the whole environment prove VACUOUSLY.  No benchmark case targets any
# excluded property, and each exclusion names its reason.
proc fvtriage_bench_exclude {args} {
  global fvtriage_bench_excluded
  foreach p $args {
    if {[catch {assert -disable $p} err]} { puts "EXCLUDE-FAILED $p: $err" } \
    else { lappend fvtriage_bench_excluded $p; puts "FVTRIAGE_BENCH_EXCLUDED $p" }
  }
}

proc fvtriage_bench_prove {} {
  global env
  set_proofgrid_per_engine_max_local_jobs 2
  get_reset_info -x_value -with_reset_pin
  prove -all -time_limit $env(TIME_LIMIT)
  report
}

# Dump assertions AND covers.  The auto-generated "<assert>:precondition1"
# covers are how a vacuous assertion is detected.
proc fvtriage_bench_dump {} {
  global env
  set fh [open $env(STATUS_FILE) w]
  global fvtriage_bench_excluded
  if {[info exists fvtriage_bench_excluded]} {
    foreach p $fvtriage_bench_excluded { puts $fh "excluded|$p|excluded|-|-" }
  }
  foreach kind {assert cover assume} {
    foreach p [get_property_list -include [list type [list $kind]]] {
      set st "unknown"; set tlen "-"; set eng "-"
      catch {set st   [get_property_info $p -list {status}]}
      catch {set tlen [get_property_info $p -list {trace_length}]}
      catch {set eng  [get_property_info $p -list {engine}]}
      puts $fh "$kind|$p|$st|$tlen|$eng"
    }
  }
  close $fh
  puts "FVTRIAGE_BENCH_STATUS_WRITTEN $env(STATUS_FILE)"
}
