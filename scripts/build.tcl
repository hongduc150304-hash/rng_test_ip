# vivado -mode batch -source scripts/build.tcl   (chay tu thu muc goc cua project)
# Tao project, tong hop, implement, xuat bao cao va bitstream vao thu muc build/
set root [file normalize [file join [file dirname [info script]] ..]]
create_project rng_test $root/build -part xc7a35ticsg324-1L -force
add_files [glob $root/rtl/*.v]
add_files -fileset constrs_1 $root/constraints/arty.xdc
add_files -fileset sim_1 $root/tb/tb_rng_test_ip.v
set_property top rng_test_top [current_fileset]
set_property top tb_rng_test_ip [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "impl_1 khong hoan thanh" }
open_run impl_1
report_utilization      -file $root/build/utilization.rpt
report_utilization -hierarchical -file $root/build/utilization_hier.rpt
report_timing_summary   -file $root/build/timing.rpt
report_power            -file $root/build/power.rpt
puts "Xong. Bitstream: $root/build/rng_test.runs/impl_1/rng_test_top.bit"
