require("busted.runner")()
local ut = require("utilstest")
local cjson = require("cjson")
local _eval = require("eval")
local ob = require("objects")
local utils = require("utils")
local ast = require("ast")

describe("eval", function()
	describe("should evaluate", function()
		local function eval(input)
			local program = ut.createProgram(input)
			return _eval.eval(program, _eval.Environment())
		end

		local function assertIntegerObject(evaluated, expected)
			-- print(cjson.encode(evaluated))
			if evaluated[ob.classType] == ob.MIntegerType then
				assert.are.same(expected, evaluated[ob.integerValue])
			else
				error(
					string.format(
						"obj is not MInteger, got %s, %s",
						ob.classNames[evaluated[ob.classType]],
						ob.toString(evaluated)
					)
				)
			end
		end

		local function assertInteger(input, expected)
			local evaluated = eval(input)
			assertIntegerObject(evaluated, expected)
		end

		local function assertBoolean(input, expected)
			local evaluated = eval(input)
			if evaluated[ob.classType] == ob.MBooleanType then
				assert.are.same(expected, evaluated[ob.booleanValue])
			else
				error(
					string.format(
						"obj is not MBoolean, got %s, %s",
						ob.classNames[evaluated[ob.classType]],
						ob.toString(evaluated)
					)
				)
			end
		end

		local function assertNilObject(evaluated)
			assert.are.same(ob.M_NULL, evaluated)
		end

		local function assertString(input, expected)
			local evaluated = eval(input)
			if evaluated[ob.classType] == ob.MStringType then
				assert.are.same(expected, evaluated[ob.stringValue])
			else
				error(string.format("obj is not MString, got %s, %s", evaluated[ob.classType], ob.toString(evaluated)))
			end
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
		it("boolean expression", function()
			local tests = {
				{ "true", true },
				{ "false", false },
				{ "1 < 2", true },
				{ "1 > 2", false },
				{ "1 < 1", false },
				{ "1 > 1", false },
				{ "1 == 1", true },
				{ "1 != 1", false },
				{ "1 == 2", false },
				{ "1 != 2", true },
				{ "true == true", true },
				{ "false == false", true },
				{ "true == false", false },
				{ "true != false", true },
				{ "false != true", true },
				{ "(1 < 2) == true", true },
				{ "(1 < 2) == false", false },
				{ "(1 > 2) == true", false },
				{ "(1 > 2) == false", true },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				-- print(string.format("input = %s", input))
				assertBoolean(input, expected)
			end)
		end)
		it("bang operator", function()
			local tests = {
				{ "!true", false },
				{ "!false", true },
				{ "!5", false },
				{ "!!true", true },
				{ "!!false", false },
				{ "!!5", true },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				assertBoolean(input, expected)
			end)
		end)
		it("if else expression", function()
			local tests = {
				{ "if (true) { 10 }", 10 },
				{ "if (false) { 10 }", nil },
				{ "if (1) { 10 }", 10 },
				{ "if (1 < 2) { 10 }", 10 },
				{ "if (1 > 2) { 10 }", nil },
				{ "if (1 > 2) { 10 } else { 20 }", 20 },
				{ "if (1 < 2) { 10 } else { 20 }", 10 },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				-- print(string.format("input = %s", input))
				local evaluated = eval(input)
				if expected == nil then
					assertNilObject(evaluated)
				else
					assertIntegerObject(evaluated, expected)
				end
			end)
		end)
		it("return statements", function()
			local tests = {
				{ "return 10;", 10 },
				{ "return 10; 9;", 10 },
				{ "return 2 * 5; 9;", 10 },
				{ "9; return 2 * 5; 9;", 10 },
				{
					[[
                      if (10 > 1) {
            if (10 > 1) {
            return 10;
            }

            return 1;
            }
                    ]],
					10,
				},
				{
					[[let f = fn(x) {
                return x;
                x + 10;

            };
            f(10);
            ]],
					10,
				},
				{
					[[let f = fn(x) {
            let
            result = x + 10;
            return result;
            return 10;
            };
            f(10);
            ]],
					20,
				},
			}
			ut.forEachTests(tests, 2, function(input, expected)
				-- print(string.format("input = %s", input))
				assertInteger(input, expected)
			end)
		end)
		it("error handling", function()
			local tests = {
				{ "5 + true;", "type mismatch: MInteger + MBoolean" },
				{ "5 + true; 5;", "type mismatch: MInteger + MBoolean" },
				{ "-true", "unknown operator: -MBoolean" },
				{ "true + false;", "unknown operator: MBoolean + MBoolean" },
				{ "true + false + true + false;", "unknown operator: MBoolean + MBoolean" },
				{ "5; true + false; 5", "unknown operator: MBoolean + MBoolean" },
				{ "if (10 > 1) { true + false; }", "unknown operator: MBoolean + MBoolean" },
				{
					[[
            if (10 > 1) {
            if (10 > 1) {
            return true + false;
            }

            return 1;}]],
					"unknown operator: MBoolean + MBoolean",
				},
				{ "foobar", "identifier not found: foobar" },
				{ '("Hello" - "World")', "unknown operator: MString - MString" },
				{ '{"name": "Monkey"}[fn(x) {x}];', "unusable as a hash key: MFunction" },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				local error = eval(input)
				assert.are.same(expected, error[ob.errorMessage])
			end)
		end)
		it("let statements", function()
			local tests = {
				{ "let a = 5; a;", 5 },
				{ "let a = 5 * 5; a;", 25 },
				{ "let a = 5; let b = a; b;", 5 },
				{ "let a = 5; let b = a; let c = a + b + 5; c;", 15 },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				assertInteger(input, expected)
			end)
		end)
		it("function object", function()
			local input = "fn(x) { x + 2; };"
			local fn = eval(input)
			local parameters = fn[ob.functionParameters]
			assert.are.same(1, utils.len(parameters))
			assert.are.same("x", ast.toString(parameters[1]))
			assert.are.same("(x + 2)", ast.toString(fn[ob.functionBody]))
		end)
		it("function application", function()
			local tests = {
				{ "let identity = fn(x) { x; }; identity(5);", 5 },
				{ "let identity = fn(x) { return x; }; identity(5);", 5 },
				{ "let double = fn(x) { x * 2; }; double(5);", 10 },
				{ "let add = fn(x, y) { x + y; }; add(5, 5);", 10 },
				{ "let add = fn(x, y) { x + y; }; add(5 + 5, add(5, 5));", 20 },
				{ "fn(x) { x; }(5)", 5 },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				assertInteger(input, expected)
			end)
		end)
		it("enclosing environments", function()
			local input = [[let first = 10;
    let second = 10;
    let third = 10;

    let ourFunction = fn(first) {
      let second = 20;

      first + second + third;
    };

    ourFunction(20) + first + second;
            ]]
			assertIntegerObject(eval(input), 70)
		end)
		it("string literal", function()
			assertString('"Hello World!"', "Hello World!")
		end)
		it("string concatenation", function()
			assertString('"Hello" + " " + "World!"', "Hello World!")
		end)
		it("recursive fibonacci", function()
			local input = [[let fibonacci = fn(x) {
		      	if (x == 0) {
		      		return 0;
		      	} else {
		      		if (x == 1) {
		      			return 1;
		      		} else {
		      			fibonacci(x - 1) + fibonacci(x - 2);
		      		}
		      	}
		      };
		      fibonacci(15);]]
			local evaluated = eval(input)
			assertIntegerObject(evaluated, 610)
		end)
		it("builtin functions", function()
			local tests = {
				{ 'len("")', 0 },
				{ 'len("four")', 4 },
				{ 'len("hello world")', 11 },
				{ "len(1)", "argument to `len` not supported, got MInteger" },
				{ 'len("one", "two")', "wrong number of arguments. got=2, want=1" },
				{ "len([1, 2, 3])", 3 },
				{ "len([])", 0 },
				{ "push([], 1)", { 1 } },
				{ "push(1, 1)", "argument to `push` must be ARRAY, got MInteger" },
				{ "first([1, 2, 3])", 1 },
				{ "first([])", nil },
				{ "first(1)", "argument to `first` must be ARRAY, got MInteger" },
				{ "last([1, 2, 3])", 3 },
				{ "last([])", nil },
				{ "last(1)", "argument to `last` must be ARRAY, got MInteger" },
				{ "rest([1, 2, 3])", { 2, 3 } },
				{ "rest([])", nil },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				local evaluated = eval(input)
				if expected == nil then
					assertNilObject(evaluated)
				elseif type(expected) == "number" then
					assertIntegerObject(evaluated, expected)
				elseif type(expected) == "string" then
					assert.are.same(expected, evaluated[ob.errorMessage])
				else
					assert.are.same(utils.len(expected), utils.len(evaluated[ob.arrayElements]))
					utils.forEachIndexed(expected, function(i, element)
						assertIntegerObject(evaluated[ob.arrayElements][i], element)
					end)
				end
			end)
		end)
		it("array literal", function()
			local result = eval("[1, 2 * 2, 3 + 3]")
			assert.are.same(3, utils.len(result[ob.arrayElements]))
			utils.forEachIndexed({ 1, 4, 6 }, function(i, value)
				assertIntegerObject(result[ob.arrayElements][i], value)
			end)
		end)
		it("array index expression", function()
			local test = {
				{ "[1, 2, 3][0]", 1 },
				{ "[1, 2, 3][1]", 2 },
				{ "[1, 2, 3][2]", 3 },
				{ "let i = 0; [1][i];", 1 },
				{ "[1, 2, 3][1 + 1];", 3 },
				{ "let myArray = [1, 2, 3]; myArray[2];", 3 },
				{ "let myArray = [1, 2, 3]; myArray[0] + myArray[1] + myArray[2];", 6 },
				{ "let myArray = [1, 2, 3]; let i = myArray[0]; myArray[i]", 2 },
				{ "[1, 2, 3][3]", nil },
				{ "[1, 2, 3][-1]", nil },
			}
			ut.forEachTests(test, 2, function(input, expected)
				local evaluated = eval(input)
				if type(expected) == "number" then
					assertIntegerObject(evaluated, expected)
				else
					assertNilObject(evaluated)
				end
			end)
		end)
		it("hash literal", function()
			local input = [[let two = "two";
    {
    "one": 10 - 9,
    two: 1 + 1,
    "thr" + "ee": 6 / 2,
    4: 4,
    true: 5,
    false: 6
    }]]
			local result = eval(input)
			local expected = {
				[ob.toString(ob.hashKey(ob.MString("one")))] = 1,
				[ob.toString(ob.hashKey(ob.MString("two")))] = 2,
				[ob.toString(ob.hashKey(ob.MString("three")))] = 3,
				[ob.toString(ob.hashKey(ob.MInteger(4)))] = 4,
				[ob.toString(ob.hashKey(ob.M_TRUE))] = 5,
				[ob.toString(ob.hashKey(ob.M_FALSE))] = 6,
			}
			assert.are.same(utils.len(result[ob.hashEntries]), utils.len(expected))
			for key, value in pairs(expected) do
				local entry = result[ob.hashEntries][key]
				assert.is_not_nil(entry)
				assertIntegerObject(entry[ob.hashPairValue], value)
			end
		end)
		it("hash index expressions", function()
			local tests = {
				{ '{"foo": 5, "bar": 7}["foo"]', 5 },
				{ '{"foo": 5}["bar"]', nil },
				{ 'let key = "foo";{"foo": 5}[key]', 5 },
				{ '{}["foo"]', nil },
				{ "{5:5}[5]", 5 },
				{ "{true:5}[true]", 5 },
				{ "{false:5}[false]", 5 },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				local evaluated = eval(input)
				if expected == nil then
					assertNilObject(evaluated)
				else
					assertIntegerObject(evaluated, expected)
				end
			end)
		end)
	end)
end)
