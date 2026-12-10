# Dispenser de papel higiênico com tampa de rosca embutida

Porta-rolo cilíndrico para puxar o papel pelo centro (tira-se o tubo de papelão do rolo). O corpo tem três acabamentos à escolha. A tampa rosqueia por dentro da boca do corpo e tem uma aba quase do diâmetro do corpo, com serrilha de moeda fina, e um furo em X para o papel sair.

Proporções baseadas no "Tissue box with twist lock lid" (corpo Ø125,6 × 112 mm, cavidade Ø116, fundo 2 mm).

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| dispenser_v8.scad | Igual à v7, com a faixa lisa do topo 0,05 mm maior para a malha do corpo sair fechada (na v7 havia uma aresta não-manifold em z=115,3) |
| corpo_v8_ripas.stl | Corpo em ripas gerado da v8, validado |
| tampa_v8.stl | Tampa gerada da v8, validada (o tampa_v7.stl antigo tem 168 lascas de volume zero) |
| spec.yaml | Especificação usada por `tools/alx3d.py` |
| relatorio.md | Último relatório da validação |
| dispenser_v7.scad | Modelo paramétrico. `PARTE` escolhe "corpo", "tampa" ou "montagem". `ACABAMENTO` escolhe "nervuras", "ondas" ou "ripas" |
| corpo.stl | Corpo com nervuras verticais |
| corpo_v3_ondas.stl | Corpo com 64 listras curvas |
| corpo_v3_ripas.stl | Corpo com 28 ripas retangulares de canto vivo |
| tampa_v7.stl | Tampa com aba serrilhada, virada para impressão. Serve nos três corpos |
| vistas/corpo_v8_ripas/, vistas/tampa_v8/ | Vistas geradas pela ferramenta |

A chave de pega para a tampa está na pasta `chave-tampa-dispenser`. O conjunto fechado para visualização sai com `PARTE="montagem"` no OpenSCAD.

## Medidas

| Medida | Valor (mm) | Origem |
|---|---|---|
| Rolo de projeto | Ø115 × 100 | E |
| Cavidade interna | Ø118 | E (ref. Ø116 L) |
| Diâmetro externo | 130 (ripas 131,6) | E (ref. 125,6 L) |
| Altura do corpo | 116,4 | E (ref. 115 L) |
| Fundo | 2,4 | E (ref. 2,0 L) |
| Rosca | Ø121,2 nominal, passo 6, profundidade 1,2, ~1,5 volta | E |
| Folga radial da rosca | 0,3 | E |
| Parede mínima (fundo da ranhura x raiz da rosca) | 2,2 | E |
| Tampa (anel) | Ø122,4 × 10, chapa 3 | E |
| Aba da tampa | Ø128 × 3, vão de 0,5 sobre a borda do corpo | E |
| Serrilha da aba | 288 dentes, passo ~1,4, profundidade 0,35 | E |
| Furo de saída | X a 45°, braços 36 × 7, chanfro 1,2 | E (ref. cruz 30 × 10 L) |
| Ondas | 64 listras Ø3,2, balanço de ±6° (~6,8 mm), 1,25 onda na altura | E |
| Ripas | 28 ripas de 10, relevo 2,2, fresta ~4,5 | E |

L = lida no modelo de referência, E = estimada.

## Impressão (Kobra S1 V2)

| Item | Corpo | Tampa |
|---|---|---|
| Orientação | Fundo na mesa | Aba na mesa (como no STL) |
| Suporte | Não precisa | Não precisa |
| Material | PLA ou PETG | PLA ou PETG |
| Camada | 0,2 mm | 0,16 a 0,2 mm |
| Perímetros | 3 | 3 |
| Preenchimento | 15% | 20% |

Os STLs são sólidos únicos e fechados. As ondas inclinam no máximo ~25° da vertical.

## Como ajustar

Mude `rolo_diam` e `rolo_altura` para o seu rolo. A rosca acompanha a cavidade só se você subir também `rosca_r`, `raio_nucleo` e `raio_ext` na mesma proporção. Se a tampa ficar dura, aumente `folga_rosca` para 0,4. Se ficar solta, reduza para 0,25. O X é ajustado por `x_comprimento`, `x_largura` e `x_angulo`. A serrilha muda com `dentes_n` e `dentes_prof`. Com o corpo em ripas, use `disco_diam = 129.6`.

Para gerar os STLs com o OpenSCAD: `openscad -D 'PARTE="corpo"' -D 'ACABAMENTO="ondas"' -o corpo_v3_ondas.stl dispenser_v7.scad` e `openscad -D 'PARTE="tampa"' -o tampa_v7.stl dispenser_v7.scad`.

Para validar: `python tools/alx3d.py utilidades/dispenser-papel-higienico/spec.yaml` na raiz do repositório.
