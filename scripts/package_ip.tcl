# vivado -mode batch -source scripts/package_ip.tcl
# Dong goi loi rng_test_ip theo IP-XACT vao ip_repo/rng_test_ip
set root [file normalize [file join [file dirname [info script]] ..]]
set ip   $root/ip_repo/rng_test_ip
file mkdir $ip/src
foreach f {rng_test_ip decision_unit longest_run_test runs_test monobit_test} {
    file copy -force $root/rtl/$f.v $ip/src/
}
create_project rng_ip_pkg $root/build_ip -part xc7a35ticsg324-1L -force
add_files [glob $ip/src/*.v]
set_property top rng_test_ip [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $ip -vendor kma.edu.vn -library user -taxonomy /UserIP -force
set c [ipx::current_core]
set_property name rng_test_ip $c
set_property version 1.0 $c
set_property display_name {Online Randomness Tester} $c
set_property description {Monobit, runs, longest run (SP 800-22) va bao dong chuoi lap} $c
set_property supported_families {artix7 Production zynq Production} $c
ipx::create_xgui_files $c
ipx::update_checksums $c
ipx::check_integrity $c
ipx::save_core $c
puts "Da dong goi IP tai $ip"
