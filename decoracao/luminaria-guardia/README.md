# Luminária guardia (modo figura)

Gerada por `tools/luminaria_figura.py`. A peça é a figura de `referencia_figura`, presa à parede com 45 mm de profundidade. Um LED de 5 mm dentro dela, virado para a parede a 28 mm, só deixa a luz sair para a parede pelas fendas da lateral, que projetam em volta da figura o desenho de `referencia_desenho` com 400 mm de largura. Os vazados da frente brilham. Veja `vistas/simulacao_parede.png`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `luminaria_guardia_v1.scad` | Modelo OpenSCAD (PARTE = figura, montagem, parede ou frente) |
| `luminaria_guardia_v1.stl` | Peça única, já virada para imprimir (frente na mesa) |
| `spec.yaml`, `relatorio.md` | Validação pelo `tools/alx3d.py` |
| `referencia_figura.*`, `referencia_desenho.*` | Imagens de origem |
| `vistas/` | Vistas e simulação da luz |

## Resumo

Figura 100 × 193 × 45 mm | LED a 28 mm da parede | desenho 400 mm | pontes 0 | escondido 0% | raio mais rasante 82° | postes 2. Na simulação, 90% do desenho visível acendeu.

## Avisos

Nenhum aviso.

## Impressão e montagem

Imprima com a frente na mesa, sem suporte, em filamento opaco (escuro dá mais contraste; claro faz a figura brilhar). Camada 0,2 mm e 3 perímetros. Fixe 2 parafusos de cabeça panela na parede nos centros dos postes (veja POSTES no .scad), deixando a cabeça 3 mm para fora; encaixe a figura e deixe descer no buraco de fechadura. O LED entra no tubo por dentro, virado para a parede, e o fio sai pelo rasgo de baixo. A luz cai rápido com a distância (raios rasantes), então as pontas do desenho ficam mais fracas, como nas luminárias comerciais.
