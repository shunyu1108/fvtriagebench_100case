# Shared JasperGold preamble for the fvtriage_bench pilot.
# Modelled on opentitan hw/formal/tools/jaspergold/fpv.tcl.
# NOTHING in this file is per-case: every case is driven purely by env vars.
#
#   DUT_TOP      - top level module to elaborate (the official *_tb)
#   RUN_SCR      - filelist (.scr) to analyze
#   FPV_DEFINES  - extra +define+ tokens (may be empty)
#   PARAMS       - TCL list of {k v} pairs applied with -param at elaboration
#   TIME_LIMIT   - prove time limit
#   STATUS_FILE  - where to dump machine readable per-assertion status

clear -all

source $env(FB_COMMON)/jaspergold_common_message_process.tcl

#-------------------------------------------------------------------------
# read design
#-------------------------------------------------------------------------
analyze -sv09 +define+FPV_ON+$env(FPV_DEFINES) -f $env(RUN_SCR)

set elab_args ""
if {[info exists ::env(PARAMS)]} {
  foreach pair $env(PARAMS) {
    if {[llength $pair] != 2} {
      error "PARAMS environment contained ${pair}, which is not a length 2 list"
    }
    append elab_args " -param [lindex $pair 0] [lindex $pair 1]"
  }
}

eval elaborate -top $env(DUT_TOP) \
               -enable_sva_isunknown -disable_auto_bbox \
               -optimize_implication_assert \
               ${elab_args}

#-------------------------------------------------------------------------
# clock / reset  (same as the "else" branch of the official fpv.tcl)
#-------------------------------------------------------------------------
clock clk_i -both_edges
reset -expr {!rst_ni}
clock -rate -default clk_i

#-------------------------------------------------------------------------
# prove
#-------------------------------------------------------------------------
set_proofgrid_per_engine_max_local_jobs 2

get_reset_info -x_value -with_reset_pin

prove -all -time_limit $env(TIME_LIMIT)

report

#-------------------------------------------------------------------------
# machine readable per-assertion status dump
#-------------------------------------------------------------------------
# Covers are dumped too: the auto-generated "<assert>:precondition1" covers are
# how we detect a vacuous assertion (precondition unreachable => no real CEX).
set fh [open $env(STATUS_FILE) w]
foreach kind {assert cover} {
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

exit
