// =====================================================================
// Chave de pega (estilo parafuso "thumb") para a tampa do dispenser
// O pino em X encaixa no furo em X da tampa (tampa v4) e o botão
// serrilhado dá apoio para girar. Altura total menor que 15 mm.
// Unidades: mm. L = lido do modelo, E = estimado/projetado.
// =====================================================================

// ---------- Furo em X da tampa (mesmos valores do dispenser_v4.scad) ----------
x_comprimento = 36;     // E: comprimento de cada braço do X, ponta a ponta
x_largura     = 7;      // E: largura de cada braço do X
x_angulo      = 45;     // E: giro do X (45 = formato X)
tampa_chapa   = 3;      // E: espessura da chapa da tampa

// ---------- Pino que entra no X ----------
folga_pino    = 0.3;    // E: folga de cada lado entre pino e furo
pino_extra    = 1.2;    // E: quanto o pino passa além da chapa
pino_h        = tampa_chapa + pino_extra;   // altura do pino (4,2)
pino_ponta_h  = 0.8;    // altura do degrau de entrada na ponta
pino_ponta_r  = 0.5;    // quanto a ponta é mais fina que o pino

// ---------- Botão ----------
botao_diam    = 44;     // E: maior que o X (36) para cobrir o furo
botao_h       = 8;      // E: altura do botão
chanfro_base  = 0.6;    // chanfro na base contra pé de elefante
chanfro_topo  = 1.0;    // chanfro na borda de cima

// ---------- Ranhuras de pega (meias-canas na lateral) ----------
ranhuras_n    = 16;     // número de ranhuras
ranhura_raio  = 3.2;    // raio de cada ranhura
ranhura_fora  = 0.6;    // quanto o centro da ranhura fica fora da borda

// ---------- Derivados ----------
OV = 0.1;               // sobreposição para unir sólidos
$fn = 120;

// Perfil 2D do X: dois braços com pontas arredondadas, cruzados a 90°
module perfil_x() {
    for (a = [x_angulo, x_angulo + 90])
        rotate(a)
            hull()
                for (sx = [-1, 1])
                    translate([sx * (x_comprimento - x_largura) / 2, 0])
                        circle(d = x_largura, $fn = 48);
}

// Pino: o X encolhido pela folga, com ponta mais fina para guiar a entrada
module pino() {
    // corpo do pino
    linear_extrude(height = pino_h - pino_ponta_h + OV)
        offset(delta = -folga_pino) perfil_x();
    // degrau de entrada (mais fino) na ponta livre
    translate([0, 0, pino_h - pino_ponta_h])
        linear_extrude(height = pino_ponta_h)
            offset(delta = -(folga_pino + pino_ponta_r)) perfil_x();
}

// Botão cilíndrico com chanfros e ranhuras na lateral
module botao() {
    R = botao_diam / 2;
    difference() {
        // corpo de revolução com chanfros
        rotate_extrude()
            polygon([
                [0, 0],
                [R - chanfro_base, 0],
                [R, chanfro_base],
                [R, botao_h - chanfro_topo],
                [R - chanfro_topo, botao_h],
                [0, botao_h]
            ]);
        // ranhuras
        for (i = [0 : ranhuras_n - 1])
            rotate(i * 360 / ranhuras_n)
                translate([R + ranhura_fora, 0, -1])
                    cylinder(r = ranhura_raio, h = botao_h + 2, $fn = 40);
    }
}

// Peça completa, na orientação de impressão (botão na mesa, pino para cima)
module chave() {
    botao();
    translate([0, 0, botao_h - OV]) pino();
}

chave();
