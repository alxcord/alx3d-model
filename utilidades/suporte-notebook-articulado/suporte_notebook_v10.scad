// =====================================================================
// Suporte de notebook articulado - v10 (print-in-place, 2 cores)
// Base 200 x 200 mm, espessura 10 mm. Sai da mesa montado e fechado.
//
// Peças (todas começam em z = 0 na mesa):
//   QUADRO: moldura externa em U invertido, onde o notebook apoia.
//           Gira na frente (dobradiça A, nas orelhas dos cantos).
//   BASE:   placa central com a grelha em seta, faixa da frente com a
//           elevação de apoio do notebook e os cantos da frente.
//   ESCORA: U interno, pendurado no quadro pelo eixo B (meio da lateral).
//           A ponta da travessa tem duas linguetas que entram nos rasgos.
// Trava: os rasgos da trava têm a parede da frente em rampa, no ângulo
//        da escora, e a parede de trás vertical (batente). A ponta da
//        lingueta é cortada para ficar vertical quando apoia.
// Guia central: barra no meio da grelha entre os dois lados de rasgos;
//        a escora tem um recorte no meio, entre as linguetas.
// Cores: troca única de filamento na altura BOT. Abaixo = cor 1,
//        acima = cor 2. O fundo dos rasgos mostra a cor 1.
//
// Medidas marcadas E = estimadas pelas fotos de referência.
// Eixos: X = largura, Y = frente (-) para trás (+), Z = altura.
// =====================================================================

/* [Exportação] */
// "preview" = 2 cores na tela | "cor1" / "cor2" = STL de cada cor
export_mode = "preview";
// 0 = fechado (como imprime) | 1 a 7 = aberto no degrau escolhido
pose = 0;

/* [Medidas gerais] */
W_BASE = 200;     // lado da peça (mm) - pedido
R_BASE = 10;      // raio dos cantos externos (mm) - E
H      = 10;      // espessura de todas as peças (mm)
BOT    = 1.6;     // altura da troca de cor = fundo dos rasgos (mm)
c      = 0.4;     // folga entre peças móveis (mm)

/* [Escora] */
X_OUT  = 75.8;    // face externa das pernas (mm) - E
X_IN   = 50.7;    // face interna das pernas (mm) - E
Y_LEG  = -2.9;    // ponta das pernas (mm) - E
Y_BAR  = 61.2;    // borda interna da travessa (mm) - E
Y_TOP  = 77.9;    // ponta das linguetas (mm) - E
R_EXT  = 8;       // cantos externos de cima do U (mm)
R_INT  = 5;       // cantos internos de cima do U (mm)
LING   = 5;       // comprimento da lingueta fina (mm)
LING2  = 11;      // recuo da travessa fora das linguetas (mm)
T_LIP  = 3;       // espessura da lingueta (mm)
ANG_PONTA = 34;   // corte da ponta: fica vertical com a escora a ~34° (graus)

/* [Grelha] */
SLOT_W  = 4;      // largura dos rasgos (mm)
GUIA    = 2.2;    // meia largura da guia central (mm)
X_SLOT  = 47.7;   // fim dos rasgos na parte de cima (mm)
RAMPA   = 3.5;    // profundidade da rampa nos rasgos da trava (mm)
ROWS_TRAVA = [57.0, 47.3, 37.3, 26.8, 17.2, 6.7, -3.8];   // fileiras da trava (Y, mm)
ANG_TRAVA  = [26, 33, 38, 44, 50, 55, 59];               // ângulo da rampa de cada uma (graus)
ROWS_LISAS = [-14.3, -24.8, -35.3, -45.8, -55.4, -64.6];

/* [Canto da base atrás da dobradiça] */
R_CANTO = 9.3;    // raio do fundo do canto em volta do eixo A (mm)

/* [Pés de borracha (embaixo da base)] */
PE_D   = 10.4;    // diâmetro do encaixe: pé de 10 mm + folga (mm)
PE_P   = 1.0;     // profundidade (fica dentro da camada da cor 1) (mm)
PES    = [[-80, -86], [80, -86], [-30, 52.15], [30, 52.15]];   // posições X, Y (mm)

/* [Pinos] */
PIN_R   = 2.5;    // raio dos pinos (mm)
PIN_L   = 4;      // comprimento dos pinos (mm)

/* [Elevação de apoio do notebook] */
LIP_H   = 4;      // altura acima da base (mm) - E
LIP_R   = 8;      // raio da curva côncava que sobe da base (mm) - E

/* [Poses abertas (da simulação da trava)] */
TH_POSE   = [29.7, 36.1, 42.3, 47.8, 52.4, 57.2, 61.7];                    // inclinação do quadro (graus)
BETA_POSE = [-56.85, -70.2, -82.6, -93.75, -103.05, -112.55, -121.5];      // giro da escora em relação ao quadro (graus)

$fn = 48;

// ---------------- Valores derivados ----------------
HZ   = H / 2;                     // altura dos eixos
Y_FR = -83.4;                     // fim da faixa da frente da base
Y_A  = Y_FR + c + HZ;             // eixo A: centro do raio da ponta da orelha
Y_B  = Y_LEG + HZ;                // eixo B: centro do raio da ponta da perna
X_EAR0 = 75.8; X_EAR1 = 89;       // orelha do quadro entre estes X
TAB0 = GUIA + c;                  // lingueta começa depois da guia
TAB1 = X_SLOT - c;                // e termina antes do fim do rasgo

// ---------------- Auxiliares ----------------
module both() { children(); mirror([1, 0, 0]) children(); }
// Retângulo com os dois cantos de cima arredondados
module top_round(x0, y0, x1, y1, r) {
    hull() {
        translate([x0, y0]) square([x1 - x0, y1 - y0 - r]);
        translate([x0 + r, y1 - r]) circle(r);
        translate([x1 - r, y1 - r]) circle(r);
    }
}
// Cilindro com eixo em X
module cyl_x(y, z, x0, x1, r) { translate([x0, y, z]) rotate([0, 90, 0]) cylinder(h = x1 - x0, r = r); }
// Extruda um polígono do plano YZ ao longo de X
module prism_yz(pts, x0, x1) { translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(x1 - x0) polygon(pts); }

// ---------------- Contornos 2D ----------------
module outline2d() { offset(r = R_BASE) offset(delta = -R_BASE) square(W_BASE, center = true); }
module vao2d()     { top_round(-X_IN, Y_LEG - 1, X_IN, Y_BAR, R_INT); }
module tabs2d()    { both() translate([TAB0, Y_TOP - LING2 - 0.5]) square([TAB1 - TAB0, LING2 + 0.5]); }
module strut2d() {
    difference() { top_round(-X_OUT, Y_LEG, X_OUT, Y_TOP - LING2, R_EXT); vao2d(); }
    tabs2d();
}
module base_raw2d() {
    intersection() {
        outline2d();
        union() {
            translate([-100, -100]) square([200, Y_FR + 100]);                    // faixa da frente
            both() translate([X_EAR1, -100]) square([11, 100 - 68.7]);            // cantos da frente
            translate([-X_OUT, Y_FR - 0.01]) square([2 * X_OUT, Y_LEG - Y_FR + 0.01]); // placa de baixo
            vao2d();                                                              // placa dentro do U
        }
    }
}
module base2d() { difference() { base_raw2d(); offset(delta = c) strut2d(); } }
module tray2d() { difference() { outline2d(); offset(delta = c) union() { base_raw2d(); strut2d(); } } }

// ---------------- BASE ----------------
// Rasgo da trava: parede da frente em rampa, parede de trás vertical
module slot_trava(y, a) {
    run = RAMPA / tan(a);
    pts = [[y + SLOT_W / 2, BOT], [y + SLOT_W / 2, H + 1], [y - SLOT_W / 2 - run, H + 1],
           [y - SLOT_W / 2 - run, H], [y - SLOT_W / 2, H - RAMPA], [y - SLOT_W / 2, BOT]];
    both() prism_yz(pts, GUIA, X_SLOT);
}
// Rasgo comum (pontas retas)
module slot_liso(y) {
    x1 = y > -10 ? X_SLOT : min(72 - 0.88 * abs(y), 72.8);   // seta: afina para a frente
    if (x1 - GUIA >= 6) both() translate([GUIA, y - SLOT_W / 2, BOT]) cube([x1 - GUIA, SLOT_W, H]);
}
// Perfil (Y, Z) da elevação: curva côncava de raio LIP_R até a altura LIP_H
function lip_profile() =
    let(run = sqrt(LIP_R * LIP_R - (LIP_R - LIP_H) * (LIP_R - LIP_H)),   // largura da curva
        y0  = -W_BASE / 2 + LIP_R)                                        // onde a curva começa (a LIP_R da borda)
    concat([[y0 + 0.01, H - 0.1], [y0, H]],
           [for (i = [1 : 24]) let(d = run * i / 24) [y0 - d, H + LIP_R - sqrt(LIP_R * LIP_R - d * d)]],
           [[-W_BASE / 2, H + LIP_H], [-W_BASE / 2, H - 0.1]]);

// Perfil de baixo da borda da frente: a mesma curva de cima, 10 mm abaixo,
// seguindo até ficar vertical exatamente na face da frente (sem degrau)
function lip_under_profile() =
    let(y0 = -W_BASE / 2 + LIP_R)
    concat([[y0 + 0.01, -1], [y0, 0]],
           [for (i = [1 : 40]) let(d = LIP_R * i / 40) [y0 - d, LIP_R - sqrt(max(LIP_R * LIP_R - d * d, 0))]],
           [[-W_BASE / 2 - 1, LIP_R], [-W_BASE / 2 - 1, -1]]);

module base() {
    difference() {
        linear_extrude(H) base2d();
        for (i = [0 : len(ROWS_TRAVA) - 1]) slot_trava(ROWS_TRAVA[i], ANG_TRAVA[i]);
        for (y = ROWS_LISAS) slot_liso(y);
        // Faces côncavas que acompanham as pontas arredondadas (A e B)
        both() cyl_x(Y_A, HZ, X_EAR0, X_EAR1, HZ + c);
        both() cyl_x(Y_B, HZ, X_IN - c, X_OUT + c, HZ + c);
        // Furos dos pinos da dobradiça A (canto de fora e placa de dentro)
        both() cyl_x(Y_A, HZ, X_EAR1 - 0.5, X_EAR1 + c + PIN_L + 0.4, PIN_R + c);
        both() cyl_x(Y_A, HZ, X_EAR0 - c - PIN_L - 0.4, X_EAR0 + 0.5, PIN_R + c);
        // Fundo da borda da frente acompanhando a curva da elevação
        prism_yz(lip_under_profile(), -101, 101);
        // Encaixes redondos para os pés de borracha
        for (p = PES) translate([p[0], p[1], -1]) cylinder(h = PE_P + 1, d = PE_D, $fn = 64);
        // Canto da base: fundo arredondado em volta do eixo A para a haste do quadro girar
        both() difference() {
            translate([X_EAR1, Y_A, -1]) cube([12, 20, H + 2]);
            cyl_x(Y_A, HZ, X_EAR1 - 1, 101, R_CANTO);
        }
    }
    // Elevação de apoio do notebook: sobe da base numa curva côncava suave
    // até a borda da frente (perfil em "L" com o canto arredondado)
    intersection() {
        linear_extrude(H + LIP_H + 1) outline2d();
        prism_yz(lip_profile(), -100, 100);
    }
}

// ---------------- QUADRO ----------------
module tray() {
    difference() {
        union() {
            difference() {
                linear_extrude(H) tray2d();
                both() translate([X_EAR0 + c - 0.1, Y_FR - 1, -1]) cube([X_EAR1 - X_EAR0, Y_A - Y_FR + 1, H + 2]);
            }
            // Ponta da orelha arredondada em volta do eixo A
            both() intersection() {
                linear_extrude(H) tray2d();
                cyl_x(Y_A, HZ, X_EAR0, X_EAR1, HZ);
            }
            // Pinos da dobradiça A, saindo pelos dois lados da orelha
            both() cyl_x(Y_A, HZ, X_EAR1 - c - 0.1, X_EAR1 - c + PIN_L, PIN_R);
            both() cyl_x(Y_A, HZ, X_EAR0 + c - PIN_L, X_EAR0 + c + 0.1, PIN_R);
        }
        // Furos dos pinos do eixo B na haste do quadro
        both() cyl_x(Y_B, HZ, X_OUT, X_OUT + c + PIN_L + 0.4, PIN_R + c);
    }
}

// ---------------- ESCORA ----------------
module kickstand() {
    union() {
        difference() {
            linear_extrude(H) intersection() { strut2d(); translate([-100, -100]) square([200, 100 + Y_TOP - LING]); }
            both() translate([X_IN - 0.1, Y_LEG - 1, -1]) cube([X_OUT - X_IN + 0.2, Y_B - Y_LEG + 1, H + 2]);
        }
        // Ponta das pernas arredondada em volta do eixo B
        both() intersection() {
            linear_extrude(H) strut2d();
            cyl_x(Y_B, HZ, X_IN, X_OUT, HZ);
        }
        // Linguetas finas (embaixo), com a ponta cortada para ficar vertical ao apoiar
        both() prism_yz([[Y_TOP - LING - 0.5, 0], [Y_TOP, 0], [Y_TOP - T_LIP * tan(ANG_PONTA), T_LIP],
                         [Y_TOP - LING - 0.5, T_LIP]], TAB0, TAB1);
        // Pinos do eixo B, saindo pela lateral das pernas para a haste do quadro
        both() cyl_x(Y_B, HZ, X_OUT - 0.1, X_OUT + c + PIN_L, PIN_R);
    }
}

// ---------------- Montagem e cores ----------------
th = pose == 0 ? 0 : TH_POSE[pose - 1];
be = pose == 0 ? 0 : BETA_POSE[pose - 1];
module on_tray() { translate([0, Y_A, HZ]) rotate([th, 0, 0]) translate([0, -Y_A, -HZ]) children(); }
module tray_posed() { on_tray() tray(); }
module ks_posed()   { on_tray() translate([0, Y_B, HZ]) rotate([be, 0, 0]) translate([0, -Y_B, -HZ]) kickstand(); }
module all_parts()  { base(); tray_posed(); ks_posed(); }
// Cor 1: tudo abaixo de BOT (na peça fechada). Cor 2: o resto.
module slab() { translate([-150, -150, -1]) cube([300, 300, BOT + 1]); }
module cor1() { intersection() { all_parts(); slab(); } }
module cor2() { difference() { all_parts(); slab(); } }

if (export_mode == "preview") {
    if (pose == 0) { color("#6f8a4f") cor1(); color("#e9e5da") cor2(); }
    else { color("#e9e5da") base(); color("#cfcdc6") tray_posed(); color("#f28c4a") ks_posed(); }
} else if (export_mode == "cor1") {
    cor1();
} else if (export_mode == "cor2") {
    cor2();
}
