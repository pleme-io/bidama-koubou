@moduledoc """
sunpou (寸法, dimensions) — dimension advice from what exists: the lightest catalog section that passes every structural check with its margin, a stair that meets its code for a floor height, a seat height, and the gap a timber board needs at its site.

Every answer carries why: the section's binding check and its utilisation,
or, when nothing passes, a refusal `:sunpou_none` naming the best candidate
and the check that bound it. Catalog rows are commercial stock, each family
with its source and `verify: true` until a supplier's list replaces it.

    size_count(timber_stock) > 10 #=> true
"""

use("junjo", [:sort_by])

use("kazu", [:near])

use("koubou/kankyou")

use("koubou/kikaku", %i[entry within])

use("koubou/kouzou", %i[check member rect rect_tube round_tube])

use("koubou/tani", %i[add q scale sub to])

use("kyohi", [:raised])

use("retsu", %i[concat_lists find_first first size])

@doc """
size_count: How many rows a catalog holds.

    size_count(steel_stock) #=> 15
"""
def size_count(rows)
  size(rows)
end

@doc """
timber: A sawn timber stock row, b wide and h deep in centimetres.

    timber(5, 7)[:name] #=> "5 x 7 cm"
"""
def timber(b, h)
  {name: "#{b} x #{h} cm", b:, h:, section: rect(q(b, "cm"), q(h, "cm"))}
end

@doc """
laid_flat: A timber stock list turned to lie flat, its wide face up, as a seat or a deck board lies: each row's width becomes its depth. A row with no width and depth (a tube) stays as it is.

    laid_flat([timber(2.5, 14)])[0][:name] #=> "14 x 2.5 cm, flat"
"""
def laid_flat(stock)
  map(
    fn(row)
      if row[:b].nil?
        row
      else
        {
          name: "#{row[:h]} x #{row[:b]} cm, flat",
          b: row[:h],
          h: row[:b],
          section: rect(q(row[:h], "cm"), q(row[:b], "cm"))
        }
      end
    end,
    stock
  )
end

@doc """
timber_stock: Brazilian commercial sawn sections (ripa, sarrafo, caibro, viga, tábua, deck), width by depth in centimetres. Source: the common madeireira list; verify with the supplier.

    timber_stock[0][:name] #=> "1.5 x 5 cm"
"""
def timber_stock()
  [
    timber(1.5, 5),
    timber(2.5, 5),
    timber(2.5, 7),
    timber(2.5, 10),
    timber(2, 10),
    timber(2, 14),
    timber(2.5, 14),
    timber(2.5, 20),
    timber(2.5, 30),
    timber(5, 6),
    timber(5, 7),
    timber(6, 6),
    timber(6, 12),
    timber(6, 16),
    timber(8, 12),
    timber(8, 16),
    timber(10, 10),
    timber(12, 12)
  ]
end

@doc """
tube: A rectangular tube stock row, b wide and h deep of wall t, in millimetres.

    tube(40, 40, 2)[:name] #=> "40 x 40 x 2 mm tube"
"""
def tube(b, h, t)
  {
    name: "#{b} x #{h} x #{t} mm tube",
    section: rect_tube(q(b, "mm"), q(h, "mm"), q(t, "mm"))
  }
end

@doc """
pipe: A round tube of outer diameter d and wall t, in millimetres, as a stock row.

    pipe(38.1, 1.5)[:name] #=> "38.1 x 1.5 mm round tube"
"""
def pipe(d, t)
  {
    name: "#{d} x #{t} mm round tube",
    section: round_tube(q(d, "mm"), q(t, "mm"))
  }
end

@doc """
steel_stock: Brazilian metalon and stainless tube, outside sizes by wall in millimetres. Source: the common distributor list; verify with the supplier.

    steel_stock[3][:name] #=> "40 x 40 x 2 mm tube"
"""
def steel_stock()
  [
    tube(20, 20, 1.2),
    tube(25, 25, 1.5),
    tube(30, 30, 1.5),
    tube(40, 40, 2),
    tube(50, 50, 2),
    tube(60, 60, 2),
    tube(80, 80, 3),
    tube(100, 100, 3),
    tube(50, 30, 1.5),
    tube(80, 40, 2),
    tube(100, 50, 2.65),
    pipe(25.4, 1.5),
    pipe(31.75, 1.5),
    pipe(38.1, 1.5),
    pipe(50.8, 1.5)
  ]
end

@doc """
governing: The check that binds a member: the one with the highest utilisation.

    governing({checks: [{name: :bending, utilisation: 0.2}, {name: :shear, utilisation: 0.6}]})[:name] #=> :shear
"""
def governing(result)
  reduce(
    fn(a, c)
      if c[:utilisation] > a[:utilisation]
        c
      else
        a
      end
    end,
    result[:checks]
  )
end

@doc """
rate: One catalog row checked as a member spec under a family: whether it passes, its binding check and utilisation, and its area.

    rate({material: :cumaru, span: q(1, "m")}, :nbr, timber(6, 16))[:pass] #=> true
"""
def rate(spec, family, row)
  result = check(member(assoc(spec, :section, row[:section])), family)
  g = governing(result)
  {
    name: row[:name],
    section: row[:section],
    pass: result[:pass],
    binding: g[:name],
    utilisation: g[:utilisation],
    area: to(row[:section][:area], "mm2")
  }
end

@doc """
lightest: The lightest catalog row that passes a member spec under a family, as `{name:, section:, binding:, utilisation:, margin:}`; refuses with `:sunpou_none`, naming the best candidate and its binding check, when none passes.

    lightest({material: :cumaru, span: q(1, "m")}, :nbr, [timber(6, 16), timber(6, 12)])[:name] #=> "6 x 12 cm"
"""
def lightest(spec, family, stock)
  rated = map((row) -> rate(spec, family, row), stock)
  passing = sort_by((r) -> r[:area], filter((r) -> r[:pass], rated))
  if size(passing) == 0
    best = first(sort_by((r) -> r[:utilisation], rated))
    raise(
      :sunpou_none,
      "no #{to_s(spec[:material])} stock passes; the best, #{best[:name]}, is bound by #{to_s(best[:binding])} at #{round(best[:utilisation] * 100)}%"
    )
  end
  pick = first(passing)
  assoc(pick, :margin, 1 - pick[:utilisation])
end

@doc """
stair: A stair for a floor-to-floor height under a family: the fewest risers whose rise falls in the code's range, the going that centres the step formula (2 risers + 1 going, NBR's Blondel) in its range, and the run that takes. Refuses with `:sunpou_none` when no count fits.

    stair(q(2.8, "m"), :nbr)[:risers] #=> 16
"""
def stair(height, family)
  counts = range(2, 40)
  n = find_first(
    (k) -> within(family, :stair, :riser, scale(height, 1 / k)),
    counts
  )
  if n.nil?
    raise(
      :sunpou_none,
      "no riser count puts #{koubou::tani::show(height, "mm")} inside the code's riser range"
    )
  end
  rise = scale(height, 1 / n)
  blondel = entry(family, :stair, :blondel)
  centre = scale(add(blondel[0], blondel[1]), 0.5)
  going = sub(centre, scale(rise, 2))
  {
    risers: n,
    rise:,
    going:,
    run: scale(going, n - 1),
    going_ok: within(family, :stair, :going, going)
  }
end

@doc """
stair_refusals: `[kind, text]` refusals of an existing stair's rise and going under a family; empty when both meet it.

    stair_refusals(q(170, "mm"), q(300, "mm"), :nbr) #=> []
"""
def stair_refusals(rise, going, family)
  r = if within(family, :stair, :riser, rise)
    []
  else
    [
      [
        :sunpou_riser,
        "a #{koubou::tani::show(rise, "mm")} riser is outside the code's range"
      ]
    ]
  end
  g = if within(family, :stair, :going, going)
    []
  else
    [
      [
        :sunpou_going,
        "a #{koubou::tani::show(going, "mm")} going is outside the code's range"
      ]
    ]
  end
  concat_lists(r, g)
end

@doc """
seat_height: The seat height a family's range centres on.

    round(to(seat_height(:nbr), "mm")) #=> 425
"""
def seat_height(family)
  r = entry(family, :seat, :height)
  scale(add(r[0], r[1]), 0.5)
end

@doc """
board_gap: The gap to leave between timber boards of a width at a site so that the site's wettest season closes it to no less than the minimum.

    to(board_gap(:cumaru, q(140, "mm"), koubou::kankyou::site(:nisia_floresta), q(3, "mm")), "mm") > 3 #=> true
"""
def board_gap(material_name, width, site_row, minimum)
  add(
    koubou::kankyou::moisture_movement(material_name, width, site_row),
    minimum
  )
end

test "the lightest cumaru joist for a 3 m floor span, with its binding check and margin"
  spec = {
    material: :cumaru,
    span: q(3, "m"),
    dead: q(0.3, "kN/m"),
    live: q(0.75, "kN/m"),
    moisture: :dry
  }
  pick = lightest(spec, :nbr, timber_stock)
  assert pick[:pass] == true
  assert pick[:margin] >= 0
  lighter = filter(
    (r) -> to(r[:section][:area], "mm2") < to(pick[:section][:area], "mm2"),
    timber_stock
  )
  failing = filter(
    (r) -> check(member(assoc(spec, :section, r[:section])), :nbr)[:pass],
    lighter
  )
  assert failing == []
end

test "an impossible span is refused, naming the check that binds"
  spec = {material: :cumaru, span: q(12, "m"), live: q(3, "kN/m")}
  assert raised(() -> lightest(spec, :nbr, timber_stock)) == :sunpou_none
end

test "a steel brise arm and a stair for a 3.3 m floor height"
  arm = {
    material: :steel,
    span: q(1.2, "m"),
    support: :cantilever,
    live_point: q(0.5, "kN")
  }
  pick = lightest(arm, :nbr, steel_stock)
  assert pick[:pass] == true
  s = stair(q(3300, "mm"), :nbr)
  assert s[:risers] == 19
  assert near(to(s[:rise], "mm"), 3300 / 19) == true
  assert s[:going_ok] == true
  assert stair_refusals(s[:rise], s[:going], :nbr) == []
  assert map((r) -> r[0], stair_refusals(q(275, "mm"), q(416.7, "mm"), :nbr)) ==
    %i[sunpou_riser sunpou_going]
  assert raised(() -> stair(q(100, "mm"), :nbr)) == :sunpou_none
end

test "a seat at the middle of the NBR 9050 range, and a deck board's gap at the coast"
  assert near(to(seat_height(:nbr), "mm"), 425) == true
  gap = board_gap(
    :cumaru,
    q(140, "mm"),
    koubou::kankyou::site(:nisia_floresta),
    q(3, "mm")
  )
  assert to(gap, "mm") > 5 and to(gap, "mm") < 9
  assert size_count(steel_stock) == 15
end

test "a seat board laid flat is rated flat: the on-edge board that passes on edge fails as a seat"
  seat = {
    material: :cumaru,
    span: q(1.5, "m"),
    support: :simple,
    live_point: q(1300, "N"),
    moisture: :exposed
  }
  on_edge = lightest(seat, :nbr, timber_stock)
  flat = lightest(seat, :nbr, laid_flat(timber_stock))
  assert on_edge[:name] == "2.5 x 7 cm"
  assert ends_with?(flat[:name], ", flat")
  assert to(flat[:section][:depth], "mm") < to(on_edge[:section][:depth], "mm")
  tube_row = first(steel_stock)
  assert laid_flat([tube_row]) == [tube_row]
end

test "a stock row's section has its own outside size, and the binding check is the highest"
  assert near(to(timber(6, 12)[:section][:area], "cm2"), 72)
  assert near(to(tube(80, 40, 2)[:section][:area], "mm2"), 80 * 40 - 76 * 36)
  assert to(pipe(50.8, 1.5)[:section][:depth], "mm") > 50
  checks = [
    {name: :bending, utilisation: 0.9},
    {name: :shear, utilisation: 0.3},
    {name: :deflection, utilisation: 0.7}
  ]
  assert governing({checks:})[:name] == :bending
  weak = rate({material: :cumaru, span: q(6, "m")}, :nbr, timber(1.5, 5))
  assert weak[:pass] == false
  assert weak[:utilisation] > 1
end
