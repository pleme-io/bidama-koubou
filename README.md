# bidama-koubou

koubou (工房): workshop — shapes made, measured and cut. Its levels: `kikagaku` (幾何学, plane geometry), `rittai` (立体, solids), `kakou` (加工, fabrication), `zumen` (図面, technical drawings)

koubou (工房): a blue bidama: workshop — shapes made, measured and cut. Its levels

## Use

In a project's Bluefile:

```
source("bidama-koubou", "github:pleme-io/bidama-koubou", "bidamas")
```

Then run `blue lock .` and load it from a `.b` file:

```
use("koubou", ...)
```

## Develop

```
nix flake check
BLUE_PATH=bidamas blue test bidamas/koubou/koubou.b
```

`nix flake update blue` takes a new blue.

## Regenerate

The locks and the catalogue are generated, never edited:

```
blue lock . bidamas/*/
nix flake lock
nix run .#regen
```

Every other file but `bidamas/` and `heni/` is rendered by repo-forge from this repository's `(defrepo bidama-koubou ...)` row in pleme-io/repo-forge `repos.lisp`; `repo-forge check --catalog repos.lisp --only bidama-koubou` says where it drifted.

## History

Split from pleme-io/blue's `bidamas/koubou` with its history.
