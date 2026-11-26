local ut = require("utilstest")
require("ast")
local utils = require("utils")
require("tokens")
require("busted.runner")()

describe("A parser", function()
	describe("should parse", function()
		it("let statements", function()
			local tests = {
				{ "let x = 5;", "x", 5 },
				{ "let y = true;", "y", true },
				{ "let foobar = y;", "foobar", "y" },
			}
			ut.forEachTests(tests, 3, function(input, expectedIdentifier, expectedValue)
				local program = ut.createProgram(input)
				ut.countStatements(1, program, assert)
				local statement = program[A_programStatements][1]
				ut.assertLetStatement(statement, expectedIdentifier, assert)
				local value = statement[A_letStatementValue]
				ut.assertLiteralExpression(value, expectedValue, assert)
			end)
		end)
		it("return statements", function()
			local tests = {
				{ "return 5;", 5 },
				{ "return true;", true },
				{ "return foobar;", "foobar" },
			}
			ut.forEachTests(tests, 2, function(input, expectedIdentifier)
				local program = ut.createProgram(input)
				ut.countStatements(1, program, assert)
				local statement = program[A_programStatements][1]
				assert.are.same("return", statement[A_token][T_literal])
				ut.assertLiteralExpression(statement[A_returnStatementValue], expectedIdentifier, assert)
			end)
		end)
		it("identifier expression", function()
			local input = "foobar;"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local identifier = ut.getExpression(program)
			assert.are.same("foobar", identifier[A_identifierValue])
			assert.are.same("foobar", identifier[A_token][T_literal])
		end)
		it("integer literals", function()
			local input = "5;"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local expression = ut.getExpression(program)
			if expression[A_classType] == A_IntegerLiteralType then
				assert.are.same(5, expression[A_literalValue])
				assert.are.same("5", expression[A_token][T_literal])
			else
				error(string.format("statement.expression not IntegerLiteral. got=%s", A_toString(expression)))
			end
		end)
		it("prefix expression", function()
			local tests = {
				{ "!5;", "!", 5 },
				{ "-15;", "-", 15 },
				{ "!true;", "!", true },
				{ "!false;", "!", false },
			}
			ut.forEachTests(tests, 3, function(input, operator, value)
				local program = ut.createProgram(input)
				ut.countStatements(1, program, assert)
				local expression = ut.getExpression(program)
				assert.are.same(operator, expression[A_prefixExpressionOperator])
				ut.assertLiteralExpression(expression[A_prefixExpressionRight], value, assert)
			end)
		end)
		it("infix expressions", function()
			local tests = {
				{ "5 + 5;", 5, "+", 5 },
				{ "5 - 5;", 5, "-", 5 },
				{ "5 * 5;", 5, "*", 5 },
				{ "5 / 5;", 5, "/", 5 },
				{ "5 > 5;", 5, ">", 5 },
				{ "5 < 5;", 5, "<", 5 },
				{ "5 == 5;", 5, "==", 5 },
				{ "5 != 5;", 5, "!=", 5 },
				{ "true == true", true, "==", true },
				{ "true != false", true, "!=", false },
				{ "false == false", false, "==", false },
			}
			ut.forEachTests(tests, 4, function(input, leftValue, operator, rightValue)
				local program = ut.createProgram(input)
				ut.countStatements(1, program, assert)
				local expression = ut.getExpression(program)
				ut.assertInfixExpression(expression, leftValue, operator, rightValue, assert)
			end)
		end)
		it("operator precedence", function()
			local tests = {
				{
					"-a * b",
					"((-a) * b)",
				},
				{
					"!-a",
					"(!(-a))",
				},
				{
					"a + b + c",
					"((a + b) + c)",
				},
				{
					"a + b - c",
					"((a + b) - c)",
				},
				{
					"a * b * c",
					"((a * b) * c)",
				},
				{
					"a * b / c",
					"((a * b) / c)",
				},
				{
					"a + b / c",
					"(a + (b / c))",
				},
				{
					"a + b * c + d / e - f",
					"(((a + (b * c)) + (d / e)) - f)",
				},
				{
					"3 + 4; -5 * 5",
					"(3 + 4)((-5) * 5)",
				},
				{
					"5 > 4 == 3 < 4",
					"((5 > 4) == (3 < 4))",
				},
				{
					"5 < 4 != 3 > 4",
					"((5 < 4) != (3 > 4))",
				},
				{
					"3 + 4 * 5 == 3 * 1 + 4 * 5",
					"((3 + (4 * 5)) == ((3 * 1) + (4 * 5)))",
				},
				{
					"true",
					"true",
				},
				{
					"false",
					"false",
				},
				{
					"3 > 5 == false",
					"((3 > 5) == false)",
				},
				{
					"3 < 5 == true",
					"((3 < 5) == true)",
				},
				{
					"1 + (2 + 3) + 4",
					"((1 + (2 + 3)) + 4)",
				},
				{
					"(5 + 5) * 2",
					"((5 + 5) * 2)",
				},
				{
					"2 / (5 + 5)",
					"(2 / (5 + 5))",
				},
				{
					"(5 + 5) * 2 * (5 + 5)",
					"(((5 + 5) * 2) * (5 + 5))",
				},
				{
					"-(5 + 5)",
					"(-(5 + 5))",
				},
				{
					"!(true == true)",
					"(!(true == true))",
				},
				{
					"a + add(b * c) + d",
					"((a + add((b * c))) + d)",
				},
				{
					"add(a, b, 1, 2 * 3, 4 + 5, add(6, 7 * 8))",
					"add(a, b, 1, (2 * 3), (4 + 5), add(6, (7 * 8)))",
				},
				{
					"add(a + b + c * d / f + g)",
					"add((((a + b) + ((c * d) / f)) + g))",
				},
				{
					"a * [1, 2, 3, 4][b * c] * d",
					"((a * ([1, 2, 3, 4][(b * c)])) * d)",
				},
				{
					"add(a * b[2], b[1], 2 * [1, 2][1])",
					"add((a * (b[2])), (b[1]), (2 * ([1, 2][1])))",
				},
			}
			ut.forEachTests(tests, 2, function(input, expected)
				local program = ut.createProgram(input)
				assert.are.same(expected, A_toString(program))
			end)
		end)
		it("boolean expression", function()
			local tests = {
				{ "true", true },
				{ "false", false },
			}
			ut.forEachTests(tests, 2, function(input, expected)
				local program = ut.createProgram(input)
				ut.countStatements(1, program, assert)
				local booleanLiteral = ut.getExpression(program)
				assert.are.same(expected, booleanLiteral[A_literalValue])
			end)
		end)

		local function assertIfExpression(input)
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local exp = ut.getExpression(program)
			ut.assertInfixExpression(exp[A_ifExpressionCondition], "x", "<", "y", assert)
			local consequenseStatements = exp[A_ifExpressionConsequence][A_blokStatementStatements]
			assert.are.same(1, utils.len(consequenseStatements))
			local consequence = consequenseStatements[1]
			ut.assertIdentifier(consequence[A_expressionStatementExpression], "x", assert)
			return exp
		end

		it("if expression", function()
			local input = "if (x < y) { x }"
			local exp = assertIfExpression(input)
			assert.are.same(nil, exp.alternative)
		end)
		it("if else expression", function()
			local input = "if (x < y) { x } else { y }"
			local exp = assertIfExpression(input)
			local alternativeStatements = exp[A_ifExpressionAlternative][A_blokStatementStatements]
			assert.are.same(1, utils.len(alternativeStatements))
			local alternative = alternativeStatements[1]
			ut.assertIdentifier(alternative[A_expressionStatementExpression], "y", assert)
		end)
		it("function literal", function()
			local input = "fn(x, y) { x + y;}"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local fun = ut.getExpression(program)
			ut.assertLiteralExpression(fun[A_functionLiteralParameters][1], "x", assert)
			ut.assertLiteralExpression(fun[A_functionLiteralParameters][2], "y", assert)
			assert.are.same(1, utils.len(fun[A_functionLiteralBody][A_blokStatementStatements]))
			ut.assertInfixExpression(
				fun[A_functionLiteralBody][A_blokStatementStatements][1][A_expressionStatementExpression],
				"x",
				"+",
				"y",
				assert
			)
		end)
		it("function parameters", function()
			local tests = {
				{ "fn(){}", {} },
				{ "fn(x){}", { "x" } },
				{ "fn(x, y , z){}", { "x", "y", "z" } },
			}
			ut.forEachTests(tests, 2, function(input, expectedParams)
				local program = ut.createProgram(input)
				local fun = ut.getExpression(program)
				assert.are.same(utils.len(expectedParams), utils.len(fun[A_functionLiteralParameters]))
				utils.forEachIndexed(expectedParams, function(i, param)
					ut.assertLiteralExpression(fun[A_functionLiteralParameters][i], param, assert)
				end)
			end)
		end)
		it("call expression", function()
			local input = "add(1, 2 * 3, 4+5)"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local exp = ut.getExpression(program)
			ut.assertIdentifier(exp[A_callExpressionExpression], "add", assert)
			local arguments = exp[A_callExpressionArguments]
			assert.are.same(3, utils.len(arguments))
			ut.assertLiteralExpression(arguments[1], 1, assert)
			ut.assertInfixExpression(arguments[2], 2, "*", 3, assert)
			ut.assertInfixExpression(arguments[3], 4, "+", 5, assert)
		end)
		it("literal expression", function()
			local input = '"hello world";'
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			assert.are.same("hello world", ut.getExpression(program)[A_literalValue])
		end)
		it("array literal", function()
			local input = "[1, 2 * 2, 3 + 3]"
			local program = ut.createProgram(input)
			local array = ut.getExpression(program)
			local elements = array[A_arrayLiteralElements]
			ut.assertIntegerLiteral(elements[1], 1, assert)
			ut.assertInfixExpression(elements[2], 2, "*", 2, assert)
			ut.assertInfixExpression(elements[3], 3, "+", 3, assert)
		end)
		it("parsing index expression", function()
			local input = "myArray[1 + 1]"
			local program = ut.createProgram(input)
			local index = ut.getExpression(program)
			ut.assertIdentifier(index[A_indexExpessionLeft], "myArray", assert)
			ut.assertInfixExpression(index[A_indexExpessionIndex], 1, "+", 1, assert)
		end)
		it("hash string keys", function()
			local input = '{"one": 1, "two": 2, "three": 3}'
			local program = ut.createProgram(input)
			local hashLiteral = ut.getExpression(program)
			assert.are.same(3, utils.len(hashLiteral[A_hashLiteralEntries]))
			local expected = { one = 1, two = 2, three = 3 }
			for key, value in pairs(hashLiteral[A_hashLiteralEntries]) do
				local expectedValue = expected[A_toString(key)]
				ut.assertLiteralExpression(value, expectedValue, assert)
			end
		end)
	end)
end)
