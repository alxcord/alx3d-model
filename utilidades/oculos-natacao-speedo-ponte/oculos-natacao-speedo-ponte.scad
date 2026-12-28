// Ponte nasal de oculos de natacao (peca de reposicao)
// Unidades em mm. L = lida no paquimetro, E = estimada pelas fotos com regua.
// Orientacao de impressao: deitada, face plana em z = 0, sem suporte.

/* [Barras cilindricas] */
barra_diam   = 2.8;    // L - diametro
barra_comp   = 9.3;    // L - comprimento
barra_pos_1  = 10.15;  // E - centro da barra interna ate o centro da peca
barra_pos_2  = 15.6;   // E - centro da barra externa ate o centro da peca

/* [Hastes entre as barras] */
haste_larg   = 2.7;    // L - largura
haste_esp    = 1.8;    // E - espessura (igual a placa)

/* [Placa central] */
placa_comp   = 11.0;   // E - no sentido das hastes
placa_larg   = 9.3;    // L - no sentido das barras
placa_esp    = 1.8;    // L - espessura
placa_raio   = 1.8;    // E - raio dos cantos

$fn = 96;
OV  = 0.1;             // sobreposicao para gerar um unico solido

// Barra deitada no eixo Y. A base achatada a 45 graus dispensa suporte.
module barra(x) {
    r = barra_diam / 2;
    base = 2 * r * tan(22.5);       // largura do apoio na mesa
    translate([x, barra_comp / 2, 0])
        rotate([90, 0, 0])
            linear_extrude(barra_comp)
                hull() {
                    translate([0, r]) circle(r);
                    translate([-base / 2, 0]) square([base, OV]);
                }
}

// Placa central com cantos arredondados
module placa() {
    linear_extrude(placa_esp)
        offset(r = placa_raio)
            square([placa_comp - 2 * placa_raio,
                    placa_larg - 2 * placa_raio], center = true);
}

// Haste unica que liga a placa ate a barra externa
module haste() {
    x0 = placa_comp / 2 - OV;
    translate([x0, -haste_larg / 2, 0])
        cube([barra_pos_2 - x0, haste_larg, haste_esp]);
}

// Um lado completo (haste + duas barras)
module lado() {
    haste();
    barra(barra_pos_1);
    barra(barra_pos_2);
}

placa();
lado();
mirror([1, 0, 0]) lado();
