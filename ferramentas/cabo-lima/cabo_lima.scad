// Simple ergonomic handle for a flat file
// Units: millimeters
$fn = 96;

module outer_handle() {
    hull() {
        translate([0, 0, 2]) scale([11.5, 9.5, 1]) sphere(r=1);
        translate([0, 0, 13]) scale([14.0, 11.0, 1]) sphere(r=1);
        translate([0, 0, 58]) scale([16.0, 12.5, 1]) sphere(r=1);
        translate([0, 0, 91]) scale([15.0, 11.5, 1]) sphere(r=1);
        translate([0, 0, 110]) scale([12.5, 10.0, 1]) sphere(r=1);
    }
}

module tang_socket() {
    // Tapered rectangular socket with clearance for epoxy adhesive.
    hull() {
        translate([0, 0, 1.5]) cube([10.0, 3.0, 3.0], center=true);
        translate([0, 0, 47.5]) cube([4.8, 2.9, 3.0], center=true);
    }
}

difference() {
    outer_handle();
    tang_socket();
}
