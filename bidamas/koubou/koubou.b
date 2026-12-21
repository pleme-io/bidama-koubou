@moduledoc """
koubou (工房, workshop) — shapes made, measured, checked and cut.

Its levels: `koubou/kikagaku` (plane geometry), `koubou/rittai` (solids),
`koubou/zumen` (drawings), `koubou/kakou` (sheet-metal work), and the
measure-honest levels: `koubou/tani` (quantities with units),
`koubou/zairyou` (cited material physics), `koubou/kousa` (fits and
tolerances), `koubou/kikaku` (building codes as rows), `koubou/kankyou`
(a site and what it does to a material), `koubou/kouzou` (structural checks)
and `koubou/sunpou` (dimension advice). The root defines nothing; a
`use("koubou")` brings every level.

    koubou::kikagaku::midpoint([0, 0], [2, 4]) #=> [1, 2]
"""

test "the root reaches each of its levels by the path below it"
  assert koubou::kikagaku::midpoint([0, 0], [2, 4]) == [1, 2]
  assert koubou::rittai::z([1, 2, 3]) == 3
  assert koubou::zumen::num(1.5) == "1.5"
  assert koubou::kakou::outside_setback(90, 1, 1) > 1.99
  assert koubou::tani::to(koubou::tani::q(1, "m"), "mm") == 1000.0
  assert koubou::zairyou::material(:cumaru)[:family] == :timber
  assert koubou::kousa::it_grade(25, 7) == 21
  assert koubou::kikaku::deflection_limit(:nbr, :concrete) == 250
  assert koubou::kankyou::site(:nisia_floresta)[:code] == :nbr
  assert get(
    koubou::kouzou::rect(koubou::tani::q(1, "m"), koubou::tani::q(1, "m")),
    :kind
  ) == :rect
  assert koubou::sunpou::size_count(koubou::sunpou::steel_stock) == 15
end
