require("busted.runner")()
local ut = require("utilstest")
local cjson = require("cjson")
local _eval = require("eval")
local objects = require("objects")

describe("eval", function()
	describe("should evaluate", function()
		local function eval(input)
			local program = ut.createProgram(input)
			return _eval.eval(program, _eval.Environment())
		end

		local function assertIntegerObject(evaluated, expected)
			-- print(cjson.encode(evaluated))
			if evaluated[objects.classType] == objects.MIntegerType then
				assert.are.same(expected, evaluated[objects.integerValue])
			else
				error(
					string.format(
						"obj is not MInteger, got %s, %s",
						objects.classNames[evaluated[objects.classType]],
						objects.toString(evaluated)
					)
				)
			end
		end

		local function assertInteger(input, expected)
			local evaluated = eval(input)
			assertIntegerObject(evaluated, expected)
		end

		it("integer expressions", function()
			local tests = {
				{ "5", 5 },
				{ "10", 10 },
				{ "-5", -5 },
				{ "-10", -10 },
				{ "5 + 5 + 5 + 5 - 10", 10 },
				{ "2 * 2 * 2 * 2 * 2", 32 },
				{ "-50 + 100 + -50", 0 },
				{ "5 * 2 + 10", 20 },
				{ "5 + 2 * 10", 25 },
				{ "20 + 2 * -10", 0 },
				{ "50 / 2 * 2 + 10", 60 },
				{ "2 * (5 + 10)", 30 },
				{ "3 * 3 * 3 + 10", 37 },
				{ "3 * (3 * 3) + 10", 37 },
				{ "(5 + 10 * 2 + 15 / 3) * 2 + -10", 50 },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				assertInteger(input, expected)
			end)
		end)
	end)
end)
