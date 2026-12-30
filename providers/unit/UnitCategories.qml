import QtQuick
import "../../theme"

QtObject {
  id: root

  readonly property var categories: [
    {
      id: "length",
      color: Theme.primary,
      desc: "Distance and length, metric and imperial",
      units: [
        {
          s: "m",
          n: "Meter",
          f: 1,
          a: ["metre", "metres"]
        },
        {
          s: "km",
          n: "Kilometer",
          f: 1000,
          a: ["kilometre", "kilometres"]
        },
        {
          s: "dm",
          n: "Decimeter",
          f: 0.1,
          a: ["decimetre", "decimetres"]
        },
        {
          s: "cm",
          n: "Centimeter",
          f: 0.01,
          a: ["centimetre", "centimetres"]
        },
        {
          s: "mm",
          n: "Millimeter",
          f: 0.001,
          a: ["millimetre", "millimetres"]
        },
        {
          s: "µm",
          n: "Micrometer",
          f: 0.000001,
          a: ["micrometre", "micrometres", "micron", "microns"]
        },
        {
          s: "nm",
          n: "Nanometer",
          f: 0.000000001,
          a: ["nanometre", "nanometres"]
        },
        {
          s: "mi",
          n: "Mile",
          f: 1609.344,
          a: ["miles"]
        },
        {
          s: "yd",
          n: "Yard",
          f: 0.9144,
          a: ["yards"]
        },
        {
          s: "ft",
          n: "Foot",
          f: 0.3048,
          a: ["feet"]
        },
        {
          s: "in",
          n: "Inch",
          f: 0.0254,
          a: ["inches"]
        },
        {
          s: "nmi",
          n: "Nautical Mile",
          f: 1852,
          a: ["nmile"]
        }
      ]
    },
    {
      id: "weight",
      color: Theme.green,
      desc: "Mass and weight, metric and imperial",
      units: [
        {
          s: "t",
          n: "Tonne",
          f: 1000,
          a: ["tonne", "tonnes", "ton", "tons", "metric ton"]
        },
        {
          s: "kg",
          n: "Kilogram",
          f: 1,
          a: ["kilo", "kilos"]
        },
        {
          s: "g",
          n: "Gram",
          f: 0.001,
          a: ["gramme", "grammes"]
        },
        {
          s: "mg",
          n: "Milligram",
          f: 0.000001,
          a: ["milligramme", "milligrammes"]
        },
        {
          s: "st",
          n: "Stone",
          f: 6.35029318,
          a: ["stones"]
        },
        {
          s: "lb",
          n: "Pound",
          f: 0.45359237,
          a: ["lbs"]
        },
        {
          s: "oz",
          n: "Ounce",
          f: 0.028349523125,
          a: ["ounces"]
        }
      ]
    },
    {
      id: "temperature",
      color: Theme.red,
      desc: "Celsius, Fahrenheit, Kelvin and Rankine",
      units: [
        {
          s: "°C",
          n: "Celsius",
          f: 1,
          o: 0,
          a: ["centigrade", "degc"]
        },
        {
          s: "°F",
          n: "Fahrenheit",
          f: 0.5555555555555556,
          o: -32,
          a: ["degf"]
        },
        {
          s: "K",
          n: "Kelvin",
          f: 1,
          o: -273.15,
          a: ["degk"]
        },
        {
          s: "°R",
          n: "Rankine",
          f: 0.5555555555555556,
          o: -491.67,
          a: ["degr"]
        }
      ]
    },
    {
      id: "volume",
      color: Theme.yellow,
      desc: "Liquid and dry capacity",
      units: [
        {
          s: "m³",
          n: "Cubic Meter",
          f: 1000,
          a: ["cubic metre", "cubic metres"]
        },
        {
          s: "L",
          n: "Liter",
          f: 1,
          a: ["litre", "litres"]
        },
        {
          s: "mL",
          n: "Milliliter",
          f: 0.001,
          a: ["millilitre", "millilitres"]
        },
        {
          s: "cm³",
          n: "Cubic Centimeter",
          f: 0.001,
          a: ["cubic centimetre", "cubic centimetres", "cc", "ccm"]
        },
        {
          s: "ft³",
          n: "Cubic Foot",
          f: 28.316846592,
          a: ["cubic foot", "cubic feet"]
        },
        {
          s: "in³",
          n: "Cubic Inch",
          f: 0.016387064,
          a: ["cubic inch", "cubic inches"]
        },
        {
          s: "gal",
          n: "Gallon",
          f: 3.785411784,
          a: ["gallons"]
        },
        {
          s: "qt",
          n: "Quart",
          f: 0.946352946,
          a: ["quarts"]
        },
        {
          s: "pt",
          n: "Pint",
          f: 0.473176473,
          a: ["pints"]
        },
        {
          s: "cup",
          n: "Cup",
          f: 0.2365882365,
          a: ["cups"]
        },
        {
          s: "floz",
          n: "Fluid Ounce",
          f: 0.0295735295625,
          a: ["fluid ounce", "fluid ounces", "fl oz", "fl. oz.", "fluz"]
        },
        {
          s: "tbsp",
          n: "Tablespoon",
          f: 0.01478676478125,
          b: "tb",
          a: ["tablespoon", "tablespoons"]
        },
        {
          s: "tsp",
          n: "Teaspoon",
          f: 0.00492892159375,
          a: ["teaspoon", "teaspoons"]
        }
      ]
    },
    {
      id: "time",
      color: Qt.color("#cba6f7"),
      desc: "Durations from nanoseconds to years",
      units: [
        {
          s: "yr",
          n: "Year",
          f: 31557600,
          a: ["years"]
        },
        {
          s: "mo",
          n: "Month",
          f: 2629800,
          a: ["months"]
        },
        {
          s: "wk",
          n: "Week",
          f: 604800,
          a: ["weeks"]
        },
        {
          s: "d",
          n: "Day",
          f: 86400,
          a: ["days"]
        },
        {
          s: "h",
          n: "Hour",
          f: 3600,
          a: ["hr", "hrs", "hour", "hours"]
        },
        {
          s: "min",
          n: "Minute",
          f: 60,
          a: ["mins", "minute", "minutes"]
        },
        {
          s: "s",
          n: "Second",
          f: 1,
          a: ["sec", "secs", "second", "seconds"]
        },
        {
          s: "ms",
          n: "Millisecond",
          f: 0.001,
          a: ["milliseconds"]
        },
        {
          s: "µs",
          n: "Microsecond",
          f: 0.000001,
          a: ["microseconds"]
        },
        {
          s: "ns",
          n: "Nanosecond",
          f: 0.000000001,
          a: ["nanoseconds"]
        }
      ]
    },
    {
      id: "data",
      color: Qt.color("#94e2d5"),
      desc: "Digital storage in binary and decimal units",
      kind: "data",
      bytes: {
        s: "B",
        n: "Byte",
        f: 1,
        a: ["bytes"]
      },
      tiers: [
        {
          kibi: {
            s: "KiB",
            n: "Kibibyte",
            f: 1024,
            a: ["kibibytes"]
          },
          kilo: {
            s: "kB",
            n: "Kilobyte",
            f: 1000,
            a: ["kilobytes"]
          }
        },
        {
          kibi: {
            s: "MiB",
            n: "Mebibyte",
            f: 1048576,
            a: ["mebibytes"]
          },
          kilo: {
            s: "MB",
            n: "Megabyte",
            f: 1000000,
            a: ["megabytes"]
          }
        },
        {
          kibi: {
            s: "GiB",
            n: "Gibibyte",
            f: 1073741824,
            a: ["gibibytes"]
          },
          kilo: {
            s: "GB",
            n: "Gigabyte",
            f: 1000000000,
            a: ["gigabytes"]
          }
        },
        {
          kibi: {
            s: "TiB",
            n: "Tebibyte",
            f: 1099511627776,
            a: ["tebibytes"]
          },
          kilo: {
            s: "TB",
            n: "Terabyte",
            f: 1000000000000,
            a: ["terabytes"]
          }
        }
      ]
    }
  ]
}
