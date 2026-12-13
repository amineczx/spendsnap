# Précision de l'OCR

Mesurée sur des reçus synthétiques générés par `tools/receipt_generator.py` (rotation, flou, bruit, basse résolution) : des photos réelles donneront de moins bons résultats. Le jeu « Contrôle » (graine différente) n'a pas servi à régler les règles.

| Champ | Échantillons (30 reçus) | Contrôle (60 reçus) |
|---|---|---|
| Marchand | 30/30 (100.0 %) | 59/60 (98.3 %) |
| Date | 30/30 (100.0 %) | 60/60 (100.0 %) |
| Total (± 0,01) | 30/30 (100.0 %) | 59/60 (98.3 %) |
| TVA (± 0,01) | 30/30 (100.0 %) | 60/60 (100.0 %) |

## Erreurs sur les échantillons

Aucune.

## Reproduire

```sh
docker compose run --rm --no-deps -u root -v ./backend:/src/backend -v ./docs:/src/docs -w /src/backend api \
  sh -c "python -m tools.receipt_generator && python -m tools.evaluate_ocr --report ../docs/ocr-accuracy.md"
```
