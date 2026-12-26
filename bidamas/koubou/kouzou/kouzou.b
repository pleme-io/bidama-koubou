@moduledoc """
kouzou (構造, structure) — sections and members checked against a code at a site: a member's self weight added to its loads, then bending, shear, deflection with creep, and buckling, each as demand over capacity.

A section is `{kind:, area:, inertia:, modulus:, depth:}`, every field a tani
quantity. A member is `{material:, section:, span:, support:, dead:, live:,
live_point:, duration:, moisture:}`: support `:simple` or `:cantilever`, dead
and live line loads (N/m), live_point a point load at midspan or at the
free end. `check(member, family)` gives `{checks:, pass:}`, one check per
row `{name:, demand:, capacity:, utilisation:, pass:}`; a member passes when
every utilisation is at most 1. Concrete members are refused with
`:kouzou_unsupported`: reinforced bending needs the reinforcement, which a
section here does not carry.

    round(to(rect(q(100, "mm"), q(200, "mm"))[:modulus], "cm3")) #=> 667
"""

use("kazu", [:near])

use("koubou/kikaku", %i[clause deflection_limit design_strength entry kmod])

use("koubou/tani", %i[add div mul q ratio scale sub to])

use("koubou/zairyou", %i[material property self_weight value])

use("kyohi", [:raised])

use("retsu", [:find_first])

@doc """
rect: A solid rectangle b wide and h deep.

    round(to(rect(q(100, "mm"), q(200, "mm"))[:area], "cm2")) #=> 200
"""
def rect(b, h)
  {
    kind: :rect,
    area: mul(b, h),
    inertia: scale(mul(b, koubou::tani::power(h, 3)), 1 / 12),
    modulus: scale(mul(b, koubou::tani::power(h, 2)), 1 / 6),
    depth: h,
    shear_area: scale(mul(b, h), 2 / 3)
  }
end

@doc """
rect_tube: A rectangular hollow section b wide, h deep, of wall t.

    round(to(rect_tube(q(40, "mm"), q(40, "mm"), q(2, "mm"))[:area], "mm2")) #=> 304
"""
def rect_tube(b, h, t)
  outer = rect(b, h)
  inner = rect(sub(b, scale(t, 2)), sub(h, scale(t, 2)))
  {
    kind: :rect_tube,
    area: sub(outer[:area], inner[:area]),
    inertia: sub(outer[:inertia], inner[:inertia]),
    modulus: div(sub(outer[:inertia], inner[:inertia]), scale(h, 0.5)),
    depth: h,
    shear_area: mul(scale(t, 2), h)
  }
end

@doc """
round_tube: A round hollow section of outside diameter d and wall t.

    round(to(round_tube(q(50, "mm"), q(3, "mm"))[:area], "mm2")) #=> 443
"""
def round_tube(d, t)
  pi = 3.141592653589793
  inner = sub(d, scale(t, 2))
  inertia = scale(
    sub(koubou::tani::power(d, 4), koubou::tani::power(inner, 4)),
    pi / 64
  )
  area = scale(
    sub(koubou::tani::power(d, 2), koubou::tani::power(inner, 2)),
    pi / 4
  )
  {
    kind: :round_tube,
    area:,
    inertia:,
    modulus: div(inertia, scale(d, 0.5)),
    depth: d,
    shear_area: scale(area, 0.5)
  }
end

@doc """
zero_line: No load along a line.

    to(zero_line, "N/m") #=> 0.0
"""
def zero_line()
  q(0, "N/m")
end

@doc """
zero_point: No load at a point.

    to(zero_point, "N") #=> 0.0
"""
def zero_point()
  q(0, "N")
end

@doc """
member: A member from a spec, with zero live loads, a long duration and the exposed moisture class by default.

    member({material: :cumaru})[:support] #=> :simple
"""
def member(spec)
  {
    material: spec[:material],
    section: spec[:section],
    span: spec[:span],
    support: spec[:support] or :simple,
    dead: spec[:dead] or zero_line,
    live: spec[:live] or zero_line,
    live_point: spec[:live_point] or zero_point,
    duration: spec[:duration] or :long,
    moisture: spec[:moisture] or :exposed
  }
end

@doc """
own_weight: The member's self weight per length: the material's weight per volume times the section's area.

    round(to(own_weight(member({material: :cumaru, section: rect(q(100, "mm"), q(100, "mm"))})), "N/m")) #=> 105
"""
def own_weight(m)
  mul(self_weight(material(m[:material])), m[:section][:area])
end

@doc """
moment: The largest bending moment of line load w and point load p on a span under a support.

    round(to(moment(:simple, q(4, "m"), q(2, "kN/m"), q(0, "N")), "kN*m")) #=> 4
"""
def moment(support, span, w, p)
  if support == :cantilever
    add(scale(mul(w, mul(span, span)), 0.5), mul(p, span))
  else
    add(scale(mul(w, mul(span, span)), 1 / 8), scale(mul(p, span), 0.25))
  end
end

@doc """
shear: The largest shear force of line load w and point load p on a span under a support.

    round(to(shear(:simple, q(4, "m"), q(2, "kN/m"), q(2, "kN")), "kN")) #=> 5
"""
def shear(support, span, w, p)
  if support == :cantilever
    add(mul(w, span), p)
  else
    add(scale(mul(w, span), 0.5), scale(p, 0.5))
  end
end

@doc """
deflection: The largest deflection of line load w and point load p on a span of stiffness E I under a support.

    round(to(deflection(:cantilever, q(1, "m"), q(0, "N/m"), q(3, "kN"), q(10, "GPa"), q(10_000_000, "mm4")), "mm")) #=> 10
"""
def deflection(support, span, w, p, e, i)
  ei = mul(e, i)
  l3 = koubou::tani::power(span, 3)
  l4 = koubou::tani::power(span, 4)
  if support == :cantilever
    add(div(scale(mul(w, l4), 1 / 8), ei), div(scale(mul(p, l3), 1 / 3), ei))
  else
    add(div(scale(mul(w, l4), 5 / 384), ei), div(scale(mul(p, l3), 1 / 48), ei))
  end
end

@doc """
material_kind: Which of a code's strength rules a material's family follows.

    material_kind(material(:cumaru)) #=> :timber
"""
def material_kind(mat)
  get(
    {
      timber: :timber,
      concrete: :concrete,
      rebar: :steel,
      structural_steel: :steel,
      stainless: :steel,
      aluminium: :steel,
      polymer: :polymer,
      glass: :polymer
    },
    mat[:family]
  )
end

@doc """
strength_key: The property a material is designed from: what bends timber and glass, what yields metal, what tears polymer.

    strength_key({family: :rebar}) #=> :yield_strength
"""
def strength_key(mat)
  get(
    {
      timber: :bending_strength,
      structural_steel: :yield_strength,
      rebar: :yield_strength,
      stainless: :yield_strength,
      aluminium: :yield_strength,
      polymer: :tensile_strength,
      glass: :bending_strength
    },
    mat[:family]
  )
end

@doc """
row: One check: demand over capacity, passing at 1 or less.

    row(:bending, q(1, "MPa"), q(2, "MPa"))[:utilisation] #=> 0.5
"""
def row(name, demand, capacity)
  u = ratio(demand, capacity)
  {name:, demand:, capacity:, utilisation: u, pass: u <= 1}
end

@doc """
kmod_for: A member's strength modification for load duration and moisture: timber's, and 1 for every other material.

    kmod_for(:nbr, {family: :aluminium}, {}) #=> 1
"""
def kmod_for(family, mat, m)
  if mat[:family] == :timber
    kmod(family, m[:duration], m[:moisture])
  else
    1
  end
end

@doc """
check: Every check of a member under a code family: bending, shear, deflection with creep, each a row with its utilisation.

    check(member({material: :cumaru, section: rect(q(60, "mm"), q(160, "mm")), span: q(1, "m")}), :nbr)[:pass] #=> true
"""
def check(m, family)
  mat = material(m[:material])
  kind = material_kind(mat)
  if kind == :concrete
    raise(
      :kouzou_unsupported,
      "#{to_s(mat[:name])}: reinforced concrete bending needs its reinforcement; check cover and span/depth instead"
    )
  end
  s = m[:section]
  dead = add(m[:dead], own_weight(m))
  wd = koubou::kikaku::factored(family, dead, m[:live])
  pd = scale(m[:live_point], clause(family, :gamma_live))
  strength = property(mat, strength_key(mat))
  km = kmod_for(family, mat, m)
  fd = design_strength(family, kind, strength[:q], strength[:basis], km)
  sigma = div(moment(m[:support], m[:span], wd, pd), s[:modulus])
  tau = div(shear(m[:support], m[:span], wd, pd), s[:shear_area])
  fv = if kind == :timber
    scale(
      design_strength(
        family,
        :timber,
        value(mat, :compression_parallel),
        property(mat, :compression_parallel)[:basis],
        km
      ),
      clause(family, :timber_shear_ratio)
    )
  else
    scale(fd, 1 / 1.7320508075688772)
  end
  e = value(mat, :elastic_modulus)
  creep = if kind == :timber
    entry(family, :timber_creep, m[:moisture])
  else
    0
  end
  d_dead = deflection(m[:support], m[:span], dead, zero_point, e, s[:inertia])
  d_live = deflection(
    m[:support],
    m[:span],
    m[:live],
    m[:live_point],
    e,
    s[:inertia]
  )
  d_total = add(scale(d_dead, 1 + creep), d_live)
  limit_kind = if m[:support] == :cantilever
    if kind == :timber
      :timber_cantilever
    else
      :steel_cantilever
    end
  elsif kind == :timber
    :timber
  else
    :steel
  end
  allowed = scale(m[:span], 1 / deflection_limit(family, limit_kind))
  checks = [
    row(:bending, sigma, fd),
    row(:shear, tau, fv),
    row(:deflection, d_total, allowed)
  ]
  {checks:, pass: not any?((c) -> not c[:pass], checks)}
end

@doc """
buckling: The Euler check of a pin-ended column of length l under axial load n: n over the critical load divided by the steel or timber gamma.

    buckling(:cumaru, rect(q(100, "mm"), q(100, "mm")), q(2, "m"), q(1, "kN"), :nbr)[:pass] #=> true
"""
def buckling(material_name, section, l, n, family)
  mat = material(material_name)
  ncr = div(
    scale(
      mul(value(mat, :elastic_modulus), section[:inertia]),
      9.869604401089358
    ),
    mul(l, l)
  )
  gamma = if material_kind(mat) == :timber
    clause(family, :gamma_timber)
  else
    clause(family, :gamma_steel)
  end
  row(:buckling, scale(n, clause(family, :gamma_live)), scale(ncr, 1 / gamma))
end

@doc """
named: The check row named in a check result.

    named({checks: [{name: :shear, pass: true}]}, :shear)[:pass] #=> true
"""
def named(result, name)
  find_first((c) -> c[:name] == name, result[:checks])
end

test "section properties by hand: a 100 x 200 rectangle and a 50 x 3 round tube"
  r = rect(q(100, "mm"), q(200, "mm"))
  assert near(to(r[:inertia], "mm4"), 100 * 200 * 200 * 200 / 12) == true
  assert near(to(r[:modulus], "mm3"), 100 * 200 * 200 / 6) == true
  t = round_tube(q(50, "mm"), q(3, "mm"))
  expected_i = 3.141592653589793 / 64 * (50 * 50 * 50 * 50 - 44 * 44 * 44 * 44)
  assert near(to(t[:inertia], "mm4"), expected_i) == true
  h = rect_tube(q(40, "mm"), q(40, "mm"), q(2, "mm"))
  assert near(to(h[:area], "mm2"), 40 * 40 - 36 * 36) == true
end

test "beam cases by hand: a simply supported span and a cantilever"
  w = q(2, "kN/m")
  span = q(4, "m")
  assert near(to(moment(:simple, span, w, q(0, "N")), "kN*m"), 4) == true
  assert near(to(moment(:cantilever, span, w, q(1, "kN")), "kN*m"), 20) == true
  assert near(to(shear(:simple, span, w, q(2, "kN")), "kN"), 5) == true
  e = q(10, "GPa")
  i = q(100_000_000, "mm4")
  d = deflection(:simple, span, w, q(0, "N"), e, i)
  assert near(
    to(d, "mm"),
    5 * 2 * 4000 * 4000 * 4000 * 4000 / (384 * 10000 * 100_000_000)
  ) == true
end

test "a cumaru joist passes under a residential floor, and a slender one fails on deflection"
  good = member(
    {
      material: :cumaru,
      section: rect(q(60, "mm"), q(160, "mm")),
      span: q(3, "m"),
      dead: q(0.3, "kN/m"),
      live: q(0.75, "kN/m"),
      moisture: :dry
    }
  )
  result = check(good, :nbr)
  assert result[:pass] == true
  slender = member(
    {
      material: :cumaru,
      section: rect(q(60, "mm"), q(60, "mm")),
      span: q(3, "m"),
      dead: q(0.3, "kN/m"),
      live: q(0.75, "kN/m")
    }
  )
  bad = check(slender, :nbr)
  assert bad[:pass] == false
  assert named(bad, :deflection)[:pass] == false
  assert named(bad, :deflection)[:utilisation] >
    named(bad, :bending)[:utilisation]
end

test "the same member reads differently under another family, and creep counts only for timber"
  spec = {
    material: :cumaru,
    section: rect(q(50, "mm"), q(100, "mm")),
    span: q(2, "m"),
    live: q(0.5, "kN/m")
  }
  nbr = named(check(member(spec), :nbr), :deflection)[:utilisation]
  ec = named(check(member(spec), :eurocode), :deflection)[:utilisation]
  assert ec > nbr
  steel = member(
    {
      material: :steel,
      section: rect_tube(q(50, "mm"), q(50, "mm"), q(2, "mm")),
      span: q(2, "m"),
      live: q(0.5, "kN/m"),
      support: :cantilever
    }
  )
  assert named(check(steel, :nbr), :bending)[:utilisation] > 0
  shelf = member(
    {
      material: :cumaru,
      section: rect(q(25, "mm"), q(100, "mm")),
      span: q(0.4, "m"),
      support: :cantilever,
      live_point: q(0.3, "kN")
    }
  )
  assert check(shelf, :nbr)[:pass] == true
  clip = member(
    {
      material: :petg,
      section: rect(q(10, "mm"), q(4, "mm")),
      span: q(20, "mm"),
      support: :cantilever,
      live_point: q(10, "N")
    }
  )
  assert named(check(clip, :nbr), :bending)[:utilisation] > 0
end

test "concrete bending is refused by name, and a slender column buckles"
  slab = member(
    {
      material: :concrete_c30,
      section: rect(q(1, "m"), q(100, "mm")),
      span: q(4, "m")
    }
  )
  assert raised(() -> check(slab, :nbr)) == :kouzou_unsupported
  stub = buckling(
    :steel,
    round_tube(q(48, "mm"), q(3, "mm")),
    q(1, "m"),
    q(10, "kN"),
    :nbr
  )
  tall = buckling(
    :steel,
    round_tube(q(48, "mm"), q(3, "mm")),
    q(6, "m"),
    q(10, "kN"),
    :nbr
  )
  assert stub[:pass] == true
  post = buckling(
    :cumaru,
    rect(q(100, "mm"), q(100, "mm")),
    q(2.5, "m"),
    q(20, "kN"),
    :nbr
  )
  assert post[:pass] == true
  assert tall[:pass] == false
end

test "a member's own weight is density times gravity times area"
  m = member(
    {
      material: :cumaru,
      section: rect(q(100, "mm"), q(100, "mm")),
      span: q(1, "m")
    }
  )
  assert near(to(own_weight(m), "N/m"), 1075 * 9.80665 * 0.01) == true
end

test "a material's rules come from its family, and only timber is weakened by load duration and damp"
  assert map(material_kind, [{family: :rebar}, {family: :glass}]) ==
    %i[steel polymer]
  assert strength_key({family: :timber}) == :bending_strength
  assert strength_key({family: :concrete}).nil?
  wet = {duration: :short, moisture: :wet}
  assert near(kmod_for(:nbr, {family: :timber}, wet), 0.9 * 0.8)
  assert kmod_for(:nbr, {family: :rebar}, wet) == 1
end

test "a check passes at its capacity and fails past it, and no load is none"
  full = row(:shear, q(5, "MPa"), q(5, "MPa"))
  over = row(:shear, q(6, "MPa"), q(5, "MPa"))
  assert [full[:pass], over[:pass]] == [true, false]
  assert to(shear(:simple, q(4, "m"), zero_line, zero_point), "N") == 0.0
end
