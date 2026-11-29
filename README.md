# PMG analüütiku kodutöö

Telekanalite reitingute ja eetri täituvuse analüüs aastatel 2023–2025: riskid, lisatulu võimalused ja allahindluse mõju hinnakirja uuendamisel.

## Failid

| Fail | Sisu |
|---|---|
| `tv_data.xlsx` | Lähteandmed (lehed Ratings ja Breaks) |
| `PMG_Telekanalite_hinnakiri_2026.pdf` | Kehtiv hinnakiri |
| `Script.sql` | DuckDB skript: laadimine, puhastamine, tähtskeem, kontrollid ja eksport |
| `postimees.duckdb` | DuckDB andmebaas |
| `toodeldud_tabelid/` | Puhtad tabelid Power BI jaoks |
| `postimeesBI.pbix` | Power BI aruanne |
| `pildid/` | Visuaalide pildid |
| `PMG_analyytiku_kodutoo_Marko.pptx` | Esitlus |

## Töövoog

`tv_data.xlsx` → DuckDB (`raw` → `stg` → `core`) → Parquet → Power BI → PowerPoint

## Andmemudel (`core`)

- `fact_ratings`: kanal × kuu × ajatsoon × sihtrühm; TRP (Live/Total, 15 min / 1 min)
- `fact_breaks`: kanal × kuu × ajatsoon; pausiaeg ja müüdud sekundid
- `dim_channel`, `dim_month` (koos hinnakirja kuuindeksiga), `dim_daypart` (koos baashinnaga)

## Eeldused

- Põhimõõdik on 15 min Total TRP sihtrühmas A4+, sest see on ka hinnakirja alus.
- Septembri 2025 reitingud on poolikud, seega on aastaid võrreldud jaanuarist augustini.
- Täituvus = müüdud sekundid / pausiaeg. Arvesse on võetud ainult 2026. aasta hinnakirja kanalid, Kidzone LV/LT ja Kanal 7+ jäävad välja.
- 2026 aasta hinnakirja kuuindeksid on rakendatud kõigile aastatele.

## Käivitamine

Vaja on DuckDB 1.2 või uuemat versiooni ja laiendit `excel`. Muuda `Script.sql`-is failiteed ja käivita skript. Seejärel vajuta Power BI-s **Refresh**.
