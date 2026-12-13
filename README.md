# SpendSnap

Personal expense tracker that reads paper receipts for you: snap or import a ticket, check the extracted fields, save.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.11-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![Tesseract](https://img.shields.io/badge/Tesseract-OCR-4A4A4A)
![OpenCV](https://img.shields.io/badge/OpenCV-5C3EE8?logo=opencv&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green)

<p align="center">
  <img src="docs/screenshots/home.png" width="200" alt="Dashboard with the monthly budget">
  <img src="docs/screenshots/scan-review.png" width="200" alt="Checking the fields read from a receipt">
  <img src="docs/screenshots/stats.png" width="200" alt="Spending by category">
  <img src="docs/screenshots/expense-detail.png" width="200" alt="Expense with its receipt image">
</p>

## The problem and the solution

Typing every purchase by hand is tedious, so expense tracking is usually abandoned after a few weeks. SpendSnap reads the merchant, date, total and VAT from a photo of the receipt, suggests a category, and shows how confident it is about each field so that you only correct what needs correcting.

It is built around Moroccan receipts (amounts in MAD, French labels such as `NET A PAYER` and `TVA`). The app interface is in French.

## Features

- Receipt scan from the camera or an image file, with a confidence indicator per field
- Manual entry, editing and deletion, with the receipt image kept next to the expense
- Expense list with search and filters (period, category, amount)
- Monthly budget and dashboard with the last seven days
- Statistics: spending by category (pie chart) and six-month trend (bar chart)
- CSV export
- Light, dark and system themes
- Accounts with JWT authentication: each user only sees their own data

## Tech stack

| Layer | Technologies |
|---|---|
| App | Flutter (web and Android), flutter_bloc, go_router, dio, fl_chart, image_picker |
| API | Python 3.11, FastAPI, SQLAlchemy, Pydantic, PyJWT, bcrypt |
| OCR | OpenCV (preprocessing), Tesseract (`fra` + `eng`) with pytesseract, Pillow |
| Database | PostgreSQL 16 |
| Tooling | Docker Compose, nginx, pytest, flutter_test, bloc_test |

## Architecture

```mermaid
flowchart LR
    app["Flutter app<br/>(BLoC)"] -- "REST + JWT" --> api["FastAPI API"]
    subgraph ocr["OCR pipeline"]
        direction LR
        cv["OpenCV<br/>preprocessing"] --> tess["Tesseract<br/>fra + eng"] --> rules["Field extraction<br/>and category"]
    end
    api -- "receipt photo" --> cv
    rules -- "fields + confidence" --> api
    api --> db[("PostgreSQL")]
    api --> files[("Receipt images<br/>Docker volume")]
```

Scanning saves nothing: the API returns the fields, the user checks them, and only then are the expense and its image stored.

## OCR

![A receipt and the fields extracted from it](docs/screenshots/ocr-demo.png)

### Preprocessing (OpenCV)

1. Apply the EXIF orientation and convert to grayscale (transparency becomes white).
2. Crop to the sheet of paper when there is a darker background around it.
3. Resize: small pictures are enlarged to 1100 px wide, huge ones reduced to 3000 px at most.
4. Deskew: pick the angle (up to 8 degrees) that makes the text lines sharpest.
5. Remove noise with a median filter.
6. Binarize with an adaptive Gaussian threshold.

Tesseract then reads the page as a single column of text (`--oem 1 --psm 4`).

### Extraction rules

- **Merchant**: known Moroccan merchants in the first five lines, tolerating a wrong character or two; otherwise the first line that looks like a name.
- **Date**: `dd/mm/yyyy`, `dd-mm-yy`, `dd.mm.yyyy` or `yyyy-mm-dd`; a line labelled `DATE` wins, impossible and future dates are rejected.
- **Total**: labels by priority (`NET A PAYER`, `TOTAL TTC`, `MONTANT TTC`, `TOTAL`...), ignoring subtotals, cash given and change. Without any label, the largest remaining amount is proposed with low confidence.
- **VAT**: the `TVA` line, cross-checked with `subtotal + VAT = total`.
- **Currency**: `MAD`, `DH` or `EUR`, MAD by default.

Each field has a confidence score, lowered when Tesseract itself is unsure of the text.

### Automatic category

The category comes from the recognised merchant (Marjane: groceries, Afriquia: fuel, pharmacies: health...). If the merchant says nothing, keywords found on the items decide. Otherwise it is `Autre` (other).

### Accuracy per field

Measured on **synthetic receipts** drawn by [`receipt_generator.py`](backend/tools/receipt_generator.py) with rotation, blur, noise and low resolution. Real photos will give lower results. The control set uses a different seed and was not used to tune the rules.

| Field | Samples (30 receipts) | Control set (60 receipts) |
|---|---|---|
| Merchant | 30/30 (100.0 %) | 59/60 (98.3 %) |
| Date | 30/30 (100.0 %) | 60/60 (100.0 %) |
| Total (± 0.01) | 30/30 (100.0 %) | 59/60 (98.3 %) |
| VAT (± 0.01) | 30/30 (100.0 %) | 60/60 (100.0 %) |

Source: [`docs/ocr-accuracy.md`](docs/ocr-accuracy.md).

## Getting started

### Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [Flutter](https://docs.flutter.dev/get-started/install) (stable, Dart 3.13 or later)

### Run it

```sh
git clone https://github.com/amineczx/spendsnap.git
cd spendsnap
cp .env.example .env          # then set your own JWT_SECRET
docker compose up -d --build

cd mobile
flutter build web --dart-define=API_URL=http://localhost:8084
```

| Service | URL |
|---|---|
| Web app | http://localhost:4204 |
| API | http://localhost:8084 (health check: `/health`) |
| API documentation (Swagger) | http://localhost:8084/docs |
| PostgreSQL | `localhost:5435` |

### Demo account

E-mail `demo@spendsnap.dev`, password `demo1234`. It is created on an empty database, with six months of fictitious expenses, some with a receipt image. Set `SEED_DEMO_DATA=false` in `.env` to start without them. These credentials are for local use only.

### Android

With the Android SDK installed and an emulator running (`10.0.2.2` is the host machine seen from the emulator):

```sh
cd mobile
flutter run --dart-define=API_URL=http://10.0.2.2:8084
# or build an APK
flutter build apk --dart-define=API_URL=http://10.0.2.2:8084
```

On a phone connected by USB, run `adb reverse tcp:8084 tcp:8084` and keep the default API URL.

## Test receipts and OCR evaluation

All test data is generated locally, nothing is downloaded. This command draws 30 receipts in `backend/samples/` (their true values in `truth.json`), evaluates the OCR and rewrites the report:

```sh
docker compose run --rm --no-deps -u root -v ./backend:/src/backend -v ./docs:/src/docs -w /src/backend api \
  sh -c "python -m tools.receipt_generator && python -m tools.evaluate_ocr --report ../docs/ocr-accuracy.md"
```

To get a different set, pass `--seed` and `--count` to `tools.receipt_generator`, for example `--seed 7 --count 50`. Only a few example images are tracked by git.

In Git Bash on Windows, prefix `docker compose run` commands with `MSYS_NO_PATHCONV=1`.

## API

All routes except `/health`, `/auth/register` and `/auth/login` need a bearer token.

| Method | Route | Purpose |
|---|---|---|
| POST | `/auth/register`, `/auth/login` | Create an account, get a token |
| GET, PATCH | `/auth/me` | Profile and monthly budget |
| POST | `/receipts/scan` | Read a receipt (nothing is saved) |
| GET, POST | `/expenses` | List with filters, create |
| GET, PATCH, DELETE | `/expenses/{id}` | Read, edit, delete |
| PUT, GET | `/expenses/{id}/receipt` | Attach or download the receipt image |
| GET | `/expenses/export.csv` | CSV export (same filters as the list) |
| GET | `/stats/monthly` | Totals, categories, trend, top merchants |

```sh
# Log in and keep the token
TOKEN=$(curl -s -X POST http://localhost:8084/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"demo@spendsnap.dev","password":"demo1234"}' \
  | sed 's/.*"access_token":"\([^"]*\)".*/\1/')

# Read a receipt
curl -H "Authorization: Bearer $TOKEN" \
  -F "file=@backend/samples/receipt_10.png" http://localhost:8084/receipts/scan

# Add an expense
curl -X POST http://localhost:8084/expenses \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"merchant":"Marjane","amount":276.72,"date":"2026-11-01","category":"Courses"}'

# Search and filter
curl -H "Authorization: Bearer $TOKEN" \
  "http://localhost:8084/expenses?q=marjane&date_from=2026-01-01&page_size=5"

# Statistics of a month
curl -H "Authorization: Bearer $TOKEN" "http://localhost:8084/stats/monthly?month=2026-11"

# CSV export
curl -H "Authorization: Bearer $TOKEN" -o expenses.csv http://localhost:8084/expenses/export.csv
```

## Tests

```sh
# Backend (inside the API image, which already has Tesseract)
docker compose run --rm --no-deps -u root -v ./backend:/src -w /src api \
  sh -c "pip install -q -r requirements-dev.txt && python -m pytest -q"

# App
cd mobile
flutter analyze
flutter test
```

## Screenshots

| Sign in | Dashboard | Expenses | Receipt check |
|---|---|---|---|
| ![Sign in](docs/screenshots/login.png) | ![Dashboard](docs/screenshots/home.png) | ![Expenses](docs/screenshots/expenses.png) | ![Receipt check](docs/screenshots/scan-review.png) |

| Expense detail | Categories | Six-month trend | Profile |
|---|---|---|---|
| ![Expense detail](docs/screenshots/expense-detail.png) | ![Categories](docs/screenshots/stats.png) | ![Six-month trend](docs/screenshots/stats-trend.png) | ![Profile](docs/screenshots/profile.png) |

<p align="center">
  <img src="docs/screenshots/home-dark.png" width="220" alt="Dashboard in dark theme">
</p>

### Web

![Dashboard on a desktop screen](docs/screenshots/home-web.png)

![API documentation](docs/screenshots/swagger.png)

## Project structure

```
spendsnap/
├── backend/
│   ├── app/            # FastAPI application
│   │   ├── ocr/        # preprocessing, extraction, categories
│   │   └── routers/    # auth, receipts, expenses, stats, health
│   ├── tests/          # pytest
│   ├── tools/          # receipt generator and OCR evaluation
│   └── samples/        # example receipts and their true values
├── mobile/
│   ├── lib/
│   │   ├── core/       # API client, theme, formatting, shared widgets
│   │   └── features/   # auth, home, scan, expenses, stats, settings
│   └── test/           # bloc and widget tests
├── deploy/             # nginx configuration of the web app
├── docs/               # OCR accuracy report and screenshots
└── docker-compose.yml
```

## Possible improvements

- Evaluate and tune the OCR on real receipt photos, including perspective correction.
- Extract the line items, and support Arabic receipts.
- Offline entry with later synchronisation.

## Author

Mohamed Amine Bahadi, [github.com/amineczx](https://github.com/amineczx)

## License

[MIT](LICENSE)
