# The bidama name ledger

Every bidama and level in this repository has a row here, carried from pleme-io/blue's `bidamas/NAMES.md` when the bidama moved.

## The ledger

| name | kanji | gloss | swept | verdict | note |
|---|---|---|---|---|---|
| `koubou` | 工房 | workshop — shapes made, measured and cut. Its levels: `kikagaku` (幾何学, plane geometry), `rittai` (立体, solids), `kakou` (加工, fabrication), `zumen` (図面, technical drawings) | 2026-11-05 | KEEP | Swept 2026-11-05 with `rg --no-ignore -w -i`: control `shikumi` 1703 files; `koubou` and 工房 0 files, 0 repo dirs. The levels keep the sweeps of their own rows. |

## Legacy prefixes

| bidama | prefix | since |
|---|---|---|
| `koubou/kakou` | `kk_` | 0.1.1 |
| `koubou/rittai` | `rt_` | 0.1.1 |
| `koubou/zumen` | `zu_` | 0.1.1 |

## Moved names

| bidama | old | new | since |
|---|---|---|---|
| `koubou/kakou` | `opt` | `deeta::get_or` | 0.1.2 |
| `koubou/kakou` | `rad` | `koubou::kikagaku::radians` | 0.1.2 |
| `koubou/rittai` | `index_edges` | `koubou::kikagaku::polygon_edges` | 0.1.2 |
| `koubou/zumen` | `opt_lines` | `shuugou::as_set` | 0.1.2 |
