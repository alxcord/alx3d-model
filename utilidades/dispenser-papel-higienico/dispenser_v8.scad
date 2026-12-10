// =====================================================================
// Dispenser de rolo de papel higiênico (puxar pelo centro) - v8
// v2: furo de saída em X na tampa, com chanfro na borda superior.
// v3: acabamento externo selecionável (nervuras, ondas ou ripas).
// v4: tampa sem as cavidades dos dedos (o X já serve de pega).
// v7: tampa com aba quase do diâmetro do corpo, pairando 0,5 mm acima da borda,
//     com serrilha de moeda fina. Imprime sem suporte (a aba é a primeira camada).
// v8: faixa lisa do topo 0,05 mm maior que a crista da rosca fêmea. Na v7 as duas
//     se tocavam numa aresta (z=115,3), deixando a malha do corpo não-manifold.
// Corpo cilíndrico com nervuras verticais e tampa de rosca embutida,
// que fica rente à borda do corpo.
// Unidades: mm. L = lido do modelo de referência, E = estimado.
// =====================================================================

// Qual peça gerar: "corpo", "tampa" (já virada para impressão) ou "montagem"
PARTE = "montagem";

// Acabamento do corpo: "nervuras" (v1), "ondas" (listras curvas) ou "ripas"
ACABAMENTO = "ondas";

// ---------- Rolo ----------
rolo_diam   = 115;   // E: diâmetro máximo do rolo
rolo_altura = 100;   // E: largura do rolo (altura em pé)

// ---------- Corpo ----------
folga_rolo    = 1.5;     // E: folga radial em volta do rolo
folga_topo    = 4;      // E: folga entre o rolo e a tampa
fundo         = 2.4;    // E: espessura do fundo (ref. tem 2,0 L)
raio_cav      = rolo_diam / 2 + folga_rolo;  // raio interno (ref. 58 L)
raio_nucleo   = 63;      // E: núcleo de preenchimento (fica escondido sob as nervuras)
raio_ext      = 65;    // E: raio externo no topo das nervuras (ref. 62,8 L)
n_nervuras    = 30;     // número de nervuras verticais
raio_nervura  = 14;     // raio de cada nervura; fundo da ranhura fica em ~63,7
// Ondas: listras finas que balançam para os lados ao longo da altura
ondas_n        = 64;    // número de listras
ondas_raio     = 1.6;   // raio da seção de cada listra
ondas_amp      = 6;     // amplitude do balanço, em graus (~6,8 mm na borda)
ondas_periodos = 1.25;  // quantas ondas completas na altura do corpo
ondas_seg      = 60;    // segmentos na altura (suavidade da curva)

// Ripas: réguas retangulares de canto vivo, como ripado de madeira
ripas_n        = 28;    // número de ripas
ripas_largura  = 10;    // largura de cada ripa (tangencial)
ripas_relevo   = 2.2;   // quanto a ripa sobressai do núcleo (fresta ~4,5 mm)

// Núcleo comum a ondas e ripas: mantém 2,2 mm de parede na raiz da rosca
raio_base_acab = 63.6;

chanfro_base  = 0.8;    // chanfro na base contra pé de elefante
chanfro_topo  = 1.0;    // chanfro na borda superior

// ---------- Rosca (perfil senoidal: círculo excêntrico torcido) ----------
rosca_altura  = 10;     // altura da zona roscada
rosca_r       = 60.6;   // raio do círculo base da rosca macho
rosca_exc     = 0.6;    // excentricidade (profundidade da rosca = 2x)
rosca_passo   = 6;      // passo em mm por volta
folga_rosca   = 0.3;    // folga radial entre macho e fêmea
topo_liso     = 1.2;    // faixa lisa no topo (deixa a junta uniforme)

// ---------- Tampa ----------
tampa_chapa   = 3;      // espessura da chapa superior
tampa_parede  = 2.4;    // espessura do anel roscado
x_comprimento = 36;     // comprimento de cada braço do X (ponta a ponta)
x_largura     = 7;      // largura de cada braço do X
x_angulo      = 45;     // giro dos braços (45 = formato X, 0 = formato +)
x_chanfro     = 1.2;    // chanfro na borda superior do X

// ---------- Aba de pega (quase do diâmetro do corpo, borda serrilhada de moeda) ----------
disco_diam    = 128;    // E: diâmetro da aba, nas pontas dos dentes (corpo tem 130)
disco_h       = 3;      // E: espessura da aba acima da tampa
disco_folga   = 0.5;    // E: vão entre a aba e a borda do corpo (a aba não encosta)
dentes_n      = 288;    // número de dentes (passo ~1,4 mm na borda)
dentes_prof   = 0.35;   // profundidade de cada dente
disco_chanfro = 0.4;    // chanfro nas duas bordas da aba

// ---------- Derivados ----------
altura_corpo = fundo + rolo_altura + folga_topo + rosca_altura;
tampa_total  = rosca_altura + disco_folga + disco_h;   // altura da tampa com a aba
OV = 0.1;               // sobreposição para unir sólidos
$fn = 180;
fatias = 120;           // fatias da extrusão torcida

// Perfil 2D da rosca: círculo deslocado do centro.
// Ao torcer na extrusão, o raio varia como uma senoide ao longo da altura.
module perfil_rosca(r) {
    translate([rosca_exc, 0]) circle(r = r);
}

// Hélice: extrusão torcida (rosca direita => twist negativo)
module helice(r, h) {
    linear_extrude(height = h, twist = -360 * h / rosca_passo,
                   slices = fatias, convexity = 4)
        perfil_rosca(r);
}

// Seção 2D externa do corpo: núcleo + nervuras arredondadas
module secao_nervurada() {
    union() {
        circle(r = raio_nucleo);
        for (i = [0 : n_nervuras - 1])
            rotate(i * 360 / n_nervuras)
                translate([raio_ext - raio_nervura, 0])
                    circle(r = raio_nervura, $fn = 48);
    }
}

// Ângulo de balanço das ondas na altura z
function onda_ang(z) = ondas_amp * sin(360 * ondas_periodos * z / altura_corpo);

// Seção 2D das ondas: núcleo + listras redondas finas
module secao_ondas() {
    circle(r = raio_base_acab);
    for (i = [0 : ondas_n - 1])
        rotate(i * 360 / ondas_n)
            translate([raio_ext - ondas_raio, 0]) circle(r = ondas_raio, $fn = 16);
}

// Casca ondulada: a seção é empilhada em segmentos, cada um girado
// e torcido para seguir a curva seno (topo de um = base do próximo)
module casca_ondas() {
    dz = altura_corpo / ondas_seg;
    union()
        for (k = [0 : ondas_seg - 1]) {
            z0 = k * dz;
            translate([0, 0, z0]) rotate(onda_ang(z0))
                linear_extrude(height = dz + (k < ondas_seg - 1 ? OV : 0),
                               twist = -(onda_ang(z0 + dz) - onda_ang(z0)),
                               slices = 1, convexity = 4)
                    secao_ondas();
        }
}

// Seção 2D das ripas: núcleo + retângulos de canto vivo
module secao_ripas() {
    circle(r = raio_base_acab);
    for (i = [0 : ripas_n - 1])
        rotate(i * 360 / ripas_n)
            translate([raio_base_acab - 0.5, -ripas_largura / 2])
                square([ripas_relevo + 0.5, ripas_largura]);
}

// Casca externa conforme o acabamento escolhido
module casca_externa() {
    if (ACABAMENTO == "ondas") casca_ondas();
    else if (ACABAMENTO == "ripas")
        linear_extrude(height = altura_corpo, convexity = 4) secao_ripas();
    else
        linear_extrude(height = altura_corpo, convexity = 4) secao_nervurada();
}

// Raio externo real do acabamento escolhido (as ripas ficam mais altas)
function raio_ext_atual() =
    ACABAMENTO == "ripas" ? raio_base_acab + ripas_relevo : raio_ext;

// Sólido de revolução usado para chanfrar base e topo do corpo
module envelope_chanfrado() {
    raio_ext = raio_ext_atual();   // sombra local só dentro deste módulo
    rotate_extrude()
        polygon([
            [0, 0],
            [raio_ext - chanfro_base, 0],
            [raio_ext + OV, chanfro_base + OV],
            [raio_ext + OV, altura_corpo - chanfro_topo - OV],
            [raio_ext - chanfro_topo, altura_corpo],
            [0, altura_corpo]
        ]);
}

module corpo() {
    z_rosca = altura_corpo - rosca_altura;
    difference() {
        // casca externa nervurada com chanfros
        intersection() {
            casca_externa();
            envelope_chanfrado();
        }
        // cavidade do rolo
        translate([0, 0, fundo]) cylinder(r = raio_cav, h = altura_corpo);
        // rosca fêmea (do apoio da tampa até o início da faixa lisa)
        translate([0, 0, z_rosca])
            helice(rosca_r + folga_rosca, rosca_altura - topo_liso + OV);
        // faixa lisa do topo: cilindro no raio máximo da fêmea
        translate([0, 0, altura_corpo - topo_liso])
            cylinder(r = rosca_r + folga_rosca + rosca_exc + 0.05, h = topo_liso + OV);
    }
}

// Perfil 2D do X: dois braços com pontas arredondadas, cruzados a 90°
module perfil_x() {
    for (a = [x_angulo, x_angulo + 90])
        rotate(a)
            hull()
                for (sx = [-1, 1])
                    translate([sx * (x_comprimento - x_largura) / 2, 0])
                        circle(d = x_largura, $fn = 48);
}

// Disco de pega: dentes triangulares como a borda de uma moeda
module disco_serrilhado() {
    R = disco_diam / 2;   // raio nas pontas dos dentes
    intersection() {
        linear_extrude(height = disco_h, convexity = 4)
            polygon([for (i = [0 : 2 * dentes_n - 1])
                let (a = i * 180 / dentes_n, r = (i % 2 == 0) ? R : R - dentes_prof)
                [r * cos(a), r * sin(a)]]);
        // chanfro nas duas bordas
        rotate_extrude()
            polygon([[0, 0], [R - disco_chanfro, 0], [R + 1, disco_chanfro + 1],
                     [R + 1, disco_h - disco_chanfro - 1], [R - disco_chanfro, disco_h],
                     [0, disco_h]]);
    }
}

// Tampa modelada na posição de uso (base em z = 0, topo em z = rosca_altura)
module tampa_uso() {
    h_rosca = rosca_altura - topo_liso;
    difference() {
        union() {
            // anel com rosca macho
            helice(rosca_r, h_rosca + OV);
            // faixa lisa do topo, rente ao corpo
            translate([0, 0, h_rosca])
                cylinder(r = rosca_r + rosca_exc - 0.05, h = topo_liso);
            // pescoço fino entre a chapa e a aba (deixa o vão sobre a borda do corpo)
            translate([0, 0, rosca_altura - OV])
                cylinder(r = rosca_r + rosca_exc - 0.05, h = disco_folga + 2 * OV);
            // aba de pega
            translate([0, 0, rosca_altura + disco_folga - OV]) disco_serrilhado();
        }
        // esvazia o interior, deixando só a chapa superior
        translate([0, 0, -OV])
            cylinder(r = rosca_r - rosca_exc - tampa_parede,
                     h = rosca_altura - tampa_chapa + OV);
        // furo de saída em X, vazando a chapa
        translate([0, 0, -1])
            linear_extrude(height = tampa_total + 2) perfil_x();
        // chanfro em volta do X na face de cima
        translate([0, 0, tampa_total - x_chanfro])
            minkowski() {
                linear_extrude(height = 0.01) perfil_x();
                cylinder(r1 = 0, r2 = x_chanfro + OV, h = x_chanfro + OV, $fn = 24);
            }
    }
}

// Tampa virada para impressão (face de cima na mesa)
module tampa_impressao() {
    translate([0, 0, tampa_total]) rotate([180, 0, 0]) tampa_uso();
}

if (PARTE == "corpo") corpo();
else if (PARTE == "tampa") tampa_impressao();
else {
    corpo();
    color("tan") translate([0, 0, altura_corpo - rosca_altura]) tampa_uso();
}
