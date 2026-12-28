# Luminária sol

Gerada por `tools/luminaria.py` a partir de `referencia.png`. Uma caixa afastada da parede tem um LED pontual dentro, virado para a parede. A placa de trás é um estêncil cônico: a luz só passa pelos recortes e projeta a imagem com 400 mm de largura na parede, em volta da caixa. Veja `vistas/simulacao_parede.png`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `luminaria_sol_v1.scad` | Modelo OpenSCAD (PARTE = corpo, tampa, espacador, montagem ou parede) |
| `luminaria_sol_corpo_v1.stl` | Caixa com o estêncil |
| `luminaria_sol_tampa_v1.stl` | Tampa com o tubo do LED |
| `luminaria_sol_espacador_v1.stl` | Espaçador (imprimir 4) |
| `spec.yaml`, `relatorio.md` | Validação pelo `tools/alx3d.py` |
| `referencia.png` | Imagem de origem |
| `vistas/` | Vistas, montagem e simulação da luz |

## Medidas

| Medida | Valor |
|---|---|
| Caixa (largura × altura × profundidade) | 119 × 119 × 48.2 mm |
| Estêncil (desenho na placa) | 108 × 108 mm |
| Ponta do LED até o estêncil | 30 mm |
| Afastamento da parede (espaçador) | 85 mm |
| Ampliação na parede | 3.89 vezes |
| Abertura usada do LED | 120° (LED de 120°) |
| Borda borrada estimada na parede | 4.3 mm (fonte de 1.5 mm) |
| Desenho escondido atrás da caixa | 1% |
| Pontes criadas nas ilhas | 6 |
| Furos na parede (gabarito) | 99 × 99 mm entre centros |
| Parafuso | 4,2 mm, comprimento de 121 mm ou mais, bucha 6 |

## Avisos

Nenhum aviso.

## Impressão e montagem

Corpo com o estêncil na mesa, tampa com a frente na mesa, espaçadores em pé, sem suporte. Use filamento opaco e escuro (preto é o melhor), camada 0,2 mm e 3 perímetros. Fure a parede pelo gabarito, passe os parafusos por dentro da caixa e pelos espaçadores até a bucha. Encaixe o LED de 5 mm no tubo da tampa (a aba apoia na ponta), passe o fio pela fenda do tubo e pelo rasgo de baixo e feche a tampa por pressão.
