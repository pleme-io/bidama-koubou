@moduledoc """
tani (単位, units) — quantities: a value held in SI beside its dimension, so a length in millimetres adds to one in metres and a length never adds to a mass.

A quantity is `{v:, d:}`: v the SI value as a Float, d the exponents of the
seven base dimensions in the order length, mass, time, current, temperature,
amount, luminosity. A unit is a row `[name, factor, dims, offset]`: the SI
value of one unit and the offset an absolute scale adds (only degC has one).
Words that combine quantities refuse unlike dimensions with `:tani_dimension`,
and an unknown unit with `:tani_unit`, naming the units it knows.

    to(q(2, "kN"), "N") #=> 2000.0
"""

use("kazu", %i[near pow])

use("koubou/zumen", [:num])

use("kyohi", [:raised])

use("retsu", %i[find_first size])

@doc """
dims_of: The exponent vector of length l, mass m, time t, current i and temperature k.

    dims_of(1, 0, -1, 0, 0) #=> [1, 0, -1, 0, 0, 0, 0]
"""
def dims_of(l, m, t, i, k)
  [l, m, t, i, k, 0, 0]
end

@doc """
unit_rows: Every unit tani knows, as `[name, factor, dims, offset]`.

    unit_rows[0][0] #=> "1"
"""
def unit_rows()
  none = dims_of(0, 0, 0, 0, 0)
  len = dims_of(1, 0, 0, 0, 0)
  area = dims_of(2, 0, 0, 0, 0)
  vol = dims_of(3, 0, 0, 0, 0)
  l4 = dims_of(4, 0, 0, 0, 0)
  mass = dims_of(0, 1, 0, 0, 0)
  time = dims_of(0, 0, 1, 0, 0)
  force = dims_of(1, 1, -2, 0, 0)
  line_load = dims_of(0, 1, -2, 0, 0)
  stress = dims_of(-1, 1, -2, 0, 0)
  energy = dims_of(2, 1, -2, 0, 0)
  power = dims_of(2, 1, -3, 0, 0)
  density = dims_of(-3, 1, 0, 0, 0)
  unit_weight = dims_of(-2, 1, -2, 0, 0)
  speed = dims_of(1, 0, -1, 0, 0)
  accel = dims_of(1, 0, -2, 0, 0)
  temp = dims_of(0, 0, 0, 0, 1)
  per_temp = dims_of(0, 0, 0, 0, -1)
  conductivity = dims_of(1, 1, -3, 0, -1)
  [
    ["1", 1.0, none, 0.0],
    ["%", 0.01, none, 0.0],
    ["rad", 1.0, none, 0.0],
    ["deg", 3.141592653589793 / 180, none, 0.0],
    ["m", 1.0, len, 0.0],
    ["mm", 0.001, len, 0.0],
    ["cm", 0.01, len, 0.0],
    ["km", 1000.0, len, 0.0],
    ["in", 0.0254, len, 0.0],
    ["ft", 0.3048, len, 0.0],
    ["m2", 1.0, area, 0.0],
    ["cm2", 0.0001, area, 0.0],
    ["mm2", 0.000001, area, 0.0],
    ["m3", 1.0, vol, 0.0],
    ["L", 0.001, vol, 0.0],
    ["cm3", 0.000001, vol, 0.0],
    ["mm3", 1.0e-9, vol, 0.0],
    ["m4", 1.0, l4, 0.0],
    ["cm4", 1.0e-8, l4, 0.0],
    ["mm4", 1.0e-12, l4, 0.0],
    ["kg", 1.0, mass, 0.0],
    ["g", 0.001, mass, 0.0],
    ["t", 1000.0, mass, 0.0],
    ["s", 1.0, time, 0.0],
    ["min", 60.0, time, 0.0],
    ["h", 3600.0, time, 0.0],
    ["yr", 31557600.0, time, 0.0],
    ["N", 1.0, force, 0.0],
    ["kN", 1000.0, force, 0.0],
    ["kgf", 9.80665, force, 0.0],
    ["N/m", 1.0, line_load, 0.0],
    ["N/mm", 1000.0, line_load, 0.0],
    ["kN/m", 1000.0, line_load, 0.0],
    ["Pa", 1.0, stress, 0.0],
    ["kPa", 1000.0, stress, 0.0],
    ["kN/m2", 1000.0, stress, 0.0],
    ["MPa", 1000000.0, stress, 0.0],
    ["N/mm2", 1000000.0, stress, 0.0],
    ["GPa", 1000000000.0, stress, 0.0],
    ["J", 1.0, energy, 0.0],
    ["N*m", 1.0, energy, 0.0],
    ["kN*m", 1000.0, energy, 0.0],
    ["kWh", 3600000.0, energy, 0.0],
    ["W", 1.0, power, 0.0],
    ["kW", 1000.0, power, 0.0],
    ["kg/m3", 1.0, density, 0.0],
    ["g/cm3", 1000.0, density, 0.0],
    ["kN/m3", 1000.0, unit_weight, 0.0],
    ["m/s", 1.0, speed, 0.0],
    ["km/h", 1 / 3.6, speed, 0.0],
    ["m/s2", 1.0, accel, 0.0],
    ["K", 1.0, temp, 0.0],
    ["degC", 1.0, temp, 273.15],
    ["1/K", 1.0, per_temp, 0.0],
    ["W/(m*K)", 1.0, conductivity, 0.0]
  ]
end

@doc """
unit_names: The names of every unit, in row order.

    unit_names[4] #=> "m"
"""
def unit_names()
  map((r) -> r[0], unit_rows)
end

@doc """
unit_row: The row of the unit named; refuses an unknown name with `:tani_unit`.

    unit_row("km")[1] #=> 1000.0
"""
def unit_row(name)
  r = find_first((row) -> row[0] == name, unit_rows)
  if r.nil?
    raise(:tani_unit, "no unit #{to_s(name)}; known: #{join(unit_names, ", ")}")
  end
  r
end

@doc """
si: A quantity of SI value v and dimension vector d.

    si(3, dims_of(1, 0, 0, 0, 0))[:v] #=> 3.0
"""
def si(v, d)
  {v: to_float(v), d:}
end

@doc """
q: The quantity v in the unit named.

    q(250, "mm")[:v] #=> 0.25
"""
def q(v, unit)
  r = unit_row(unit)
  si(v * r[1] + r[3], r[2])
end

@doc """
to: The quantity's value in the unit named; refuses a unit of another dimension.

    to(q(2, "km"), "m") #=> 2000.0
"""
def to(x, unit)
  r = unit_row(unit)
  require_same(x[:d], r[2], "to #{unit}")
  (x[:v] - r[3]) / r[1]
end

@doc """
dims_text: The dimension vector as the base symbols with their exponents, `1` when none.

    dims_text(dims_of(1, 1, -2, 0, 0)) #=> "L M T^-2"
"""
def dims_text(d)
  symbols = %w[L M T I K N J]
  parts = filter(
    (s) -> s != "",
    map((p) -> dim_term(p[0], p[1]), retsu::zip(symbols, d))
  )
  if size(parts) == 0
    "1"
  else
    join(parts, " ")
  end
end

@doc """
dim_term: One base symbol with its exponent; empty at 0, bare at 1.

    dim_term("T", -2) #=> "T^-2"
"""
def dim_term(symbol, e)
  if e == 0
    ""
  elsif e == 1
    symbol
  else
    "#{symbol}^#{e}"
  end
end

@doc """
require_same: nil when two dimension vectors agree; refuses otherwise with `:tani_dimension`, naming what was attempted.

    require_same([1], [1], "add") #=> nil
"""
def require_same(a, b, what)
  if a != b
    raise(:tani_dimension, "#{what}: #{dims_text(a)} is not #{dims_text(b)}")
  end
  nil
end

@doc """
same_dims?: Whether two quantities share a dimension.

    same_dims?(q(1, "m"), q(1, "mm")) #=> true
"""
def same_dims?(a, b)
  a[:d] == b[:d]
end

@doc """
add: The sum of two quantities of one dimension.

    to(add(q(1, "m"), q(500, "mm")), "m") #=> 1.5
"""
def add(a, b)
  require_same(a[:d], b[:d], "add")
  si(a[:v] + b[:v], a[:d])
end

@doc """
sub: The difference of two quantities of one dimension.

    to(sub(q(2, "m"), q(500, "mm")), "m") #=> 1.5
"""
def sub(a, b)
  require_same(a[:d], b[:d], "sub")
  si(a[:v] - b[:v], a[:d])
end

@doc """
mul: The product of two quantities; their dimensions add.

    to(mul(q(2, "m"), q(3, "m")), "m2") #=> 6.0
"""
def mul(a, b)
  si(a[:v] * b[:v], map((p) -> p[0] + p[1], retsu::zip(a[:d], b[:d])))
end

@doc """
div: The quotient of two quantities; their dimensions subtract.

    to(div(q(6, "m2"), q(3, "m")), "m") #=> 2.0
"""
def div(a, b)
  si(a[:v] / b[:v], map((p) -> p[0] - p[1], retsu::zip(a[:d], b[:d])))
end

@doc """
scale: The quantity times a plain number.

    to(scale(q(2, "m"), 3), "m") #=> 6.0
"""
def scale(a, k)
  si(a[:v] * k, a[:d])
end

@doc """
real_power: x to a real exponent y, for x above 0: exp(y log x).

    round(real_power(27, 1 / 3) * 1000) #=> 3000
"""
def real_power(x, y)
  if x <= 0
    raise(:tani_domain, "real_power needs x above 0, got #{x}")
  end
  exp(y * log(x))
end

@doc """
power: The quantity to an integer power; its dimensions multiply.

    power(q(2, "m"), 3)[:d] == dims_of(3, 0, 0, 0, 0) #=> true
"""
def power(a, n)
  si(pow(a[:v], n), map((e) -> e * n, a[:d]))
end

@doc """
root: The square root of a quantity whose exponents are all even; refuses an odd exponent with `:tani_dimension`.

    to(root(q(9, "m2")), "m") #=> 3.0
"""
def root(a)
  odd = filter((e) -> e % 2 != 0, a[:d])
  if size(odd) > 0
    raise(:tani_dimension, "root: #{dims_text(a[:d])} has an odd exponent")
  end
  si(sqrt(a[:v]), map((e) -> e / 2, a[:d]))
end

@doc """
ratio: The plain number a / b of two quantities of one dimension: a utilisation, a share.

    ratio(q(500, "mm"), q(2, "m")) #=> 0.25
"""
def ratio(a, b)
  require_same(a[:d], b[:d], "ratio")
  a[:v] / b[:v]
end

@doc """
number: The plain value of a dimensionless quantity.

    number(q(3, "1")) #=> 3.0
"""
def number(a)
  require_same(a[:d], dims_of(0, 0, 0, 0, 0), "number")
  a[:v]
end

@doc """
lt?: Whether a is less than b, of one dimension.

    lt?(q(999, "mm"), q(1, "m")) #=> true
"""
def lt?(a, b)
  require_same(a[:d], b[:d], "compare")
  a[:v] < b[:v]
end

@doc """
qmax: The larger of two quantities of one dimension.

    to(qmax(q(1, "m"), q(20, "mm")), "m") #=> 1.0
"""
def qmax(a, b)
  if lt?(a, b)
    b
  else
    a
  end
end

@doc """
qmin: The smaller of two quantities of one dimension.

    to(qmin(q(1, "m"), q(2, "m")), "m") #=> 1.0
"""
def qmin(a, b)
  if lt?(a, b)
    a
  else
    b
  end
end

@doc """
total: The sum of a non-empty list of quantities of one dimension.

    to(total([q(1, "m"), q(2, "m")]), "m") #=> 3.0
"""
def total(xs)
  reduce(add, xs)
end

@doc """
parse: The quantity a text names as a number, a space, and a unit.

    to(parse("12.5 mm"), "mm") #=> 12.5
"""
def parse(text)
  parts = split(trim(text), " ")
  if size(parts) != 2
    raise(:tani_unit, "not `<number> <unit>`: #{text}")
  end
  q(to_float(parts[0]), parts[1])
end

@doc """
show: The quantity as text in the unit named.

    show(q(0.3, "m"), "mm") #=> "300 mm"
"""
def show(x, unit)
  "#{num(to(x, unit))} #{unit}"
end

test "a length adds across units and reads back in any of them"
  total_length = add(q(12, "mm"), q(0.3, "m"))
  assert near(to(total_length, "mm"), 312) == true
  assert near(to(total_length, "in"), 312 / 25.4) == true
  assert near(to(sub(q(1, "m"), q(250, "mm")), "cm"), 75) == true
end

test "unlike dimensions refuse to add, compare or convert"
  assert raised(() -> add(q(1, "m"), q(1, "kg"))) == :tani_dimension
  assert raised(() -> sub(q(1, "m"), q(1, "s"))) == :tani_dimension
  assert raised(() -> lt?(q(1, "N"), q(1, "Pa"))) == :tani_dimension
  assert raised(() -> to(q(1, "m"), "kg")) == :tani_dimension
  assert raised(() -> number(q(1, "m"))) == :tani_dimension
  assert raised(() -> ratio(q(1, "m"), q(1, "m2"))) == :tani_dimension
  assert raised(() -> q(1, "furlong")) == :tani_unit
  assert raised(() -> parse("12mm")) == :tani_unit
end

test "products carry their dimension: a stress times an area is a force"
  force = mul(q(10, "MPa"), q(100, "mm2"))
  assert near(to(force, "kN"), 1) == true
  assert near(to(div(q(2, "kN"), q(1, "m2")), "kPa"), 2) == true
  assert near(to(power(q(10, "mm"), 4), "mm4"), 10000) == true
  assert near(to(root(q(9, "m2")), "m"), 3) == true
  assert near(to(scale(q(3, "kN/m"), 2), "N/mm"), 6) == true
end

test "an odd root is refused, and a dimensionless ratio reads as a number"
  assert raised(() -> root(q(8, "m3"))) == :tani_dimension
  assert near(number(div(q(500, "mm"), q(2, "m"))), 0.25) == true
  assert near(to(q(45, "deg"), "rad"), 3.141592653589793 / 4) == true
end

test "a real power: roots and fractional exponents, and the domain refused"
  assert near(real_power(8, 1 / 3), 2) == true
  assert near(real_power(2, 0.5), 1.4142135623730951) == true
  assert near(real_power(10, 0), 1) == true
  assert raised(() -> real_power(0, 0.5)) == :tani_domain
end

test "temperature: degC is offset from kelvin, a difference is in kelvin"
  assert near(q(20, "degC")[:v], 293.15) == true
  assert near(to(q(300, "K"), "degC"), 26.85) == true
  assert near(to(sub(q(35, "degC"), q(20, "degC")), "K"), 15) == true
end

test "compare, bound and total"
  assert lt?(q(999, "mm"), q(1, "m")) == true
  assert lt?(q(1, "m"), q(999, "mm")) == false
  assert near(to(qmax(q(1, "m"), q(1200, "mm")), "mm"), 1200) == true
  assert near(to(qmin(q(1, "m"), q(1200, "mm")), "mm"), 1000) == true
  assert near(to(qmax(q(2, "m"), q(1200, "mm")), "mm"), 2000) == true
  assert near(to(qmin(q(2, "m"), q(1200, "mm")), "mm"), 1200) == true
  assert near(to(total([q(1, "m"), q(20, "cm"), q(3, "mm")]), "mm"), 1203) ==
    true
  assert same_dims?(q(1, "kN/m2"), q(1, "MPa")) == true
  assert same_dims?(q(1, "kN"), q(1, "kN/m")) == false
end

test "text: parse and show round-trip, and the dimension text names the bases"
  assert near(to(parse("  1.5 kN/m "), "N/mm"), 1.5) == true
  assert show(q(2.5, "kN"), "N") == "2500 N"
  assert dims_text(q(1, "W/(m*K)")[:d]) == "L M T^-3 K^-1"
  assert dims_text(q(1, "%")[:d]) == "1"
  assert dims_text(q(1, "1/K")[:d]) == "K^-1"
end

test "every unit is named once and reads its own row, and a symbol shows its exponent"
  assert unit_names == map((r) -> r[0], unit_rows)
  assert not any?(
    (n) -> count(filter((m) -> m == n, unit_names)) > 1,
    unit_names
  )
  assert unit_row("cm")[2] == dims_of(1, 0, 0, 0, 0)
  assert map((e) -> dim_term("L", e), [0, 1, 3]) == ["", "L", "L^3"]
  assert si(4, dims_of(0, 1, 0, 0, 0)) == q(4, "kg")
  assert raised(() -> require_same([1], [2], "add")) == :tani_dimension
end
