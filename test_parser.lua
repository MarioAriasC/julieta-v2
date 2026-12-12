local ut = require("utilstest")
local ast = require("ast")
local utils = require("utils")
local tokens = require("tokens")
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
				local statement = program[ast.programStatements][1]
				ut.assertLetStatement(statement, expectedIdentifier, assert)
				local value = statement[ast.letStatementValue]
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
				local statement = program[ast.programStatements][1]
				assert.are.same("return", statement[ast.token][tokens.literal])
				ut.assertLiteralExpression(statement[ast.returnStatementValue], expectedIdentifier, assert)
			end)
		end)
		it("identifier expression", function()
			local input = "foobar;"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local identifier = ut.getExpression(program)
			assert.are.same("foobar", identifier[ast.identifierValue])
			assert.are.same("foobar", identifier[ast.token][tokens.literal])
		end)
		it("integer literals", function()
			local input = "5;"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local expression = ut.getExpression(program)
			if expression[ast.classType] == ast.IntegerLiteralType then
				assert.are.same(5, expression[ast.literalValue])
				assert.are.same("5", expression[ast.token][tokens.literal])
			else
				error(string.format("statement.expression not IntegerLiteral. got=%s", ast.toString(expression)))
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
				assert.are.same(operator, expression[ast.prefixExpressionOperator])
				ut.assertLiteralExpression(expression[ast.prefixExpressionRight], value, assert)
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
				assert.are.same(expected, ast.toString(program))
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
				assert.are.same(expected, booleanLiteral[ast.literalValue])
			end)
		end)

		local function assertIfExpression(input)
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local exp = ut.getExpression(program)
			ut.assertInfixExpression(exp[ast.ifExpressionCondition], "x", "<", "y", assert)
			local consequenseStatements = exp[ast.ifExpressionConsequence][ast.blokStatementStatements]
			assert.are.same(1, utils.len(consequenseStatements))
			local consequence = consequenseStatements[1]
			ut.assertIdentifier(consequence[ast.expressionStatementExpression], "x", assert)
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
			local alternativeStatements = exp[ast.ifExpressionAlternative][ast.blokStatementStatements]
			assert.are.same(1, utils.len(alternativeStatements))
			local alternative = alternativeStatements[1]
			ut.assertIdentifier(alternative[ast.expressionStatementExpression], "y", assert)
		end)
		it("function literal", function()
			local input = "fn(x, y) { x + y;}"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local fun = ut.getExpression(program)
			ut.assertLiteralExpression(fun[ast.functionLiteralParameters][1], "x", assert)
			ut.assertLiteralExpression(fun[ast.functionLiteralParameters][2], "y", assert)
			assert.are.same(1, utils.len(fun[ast.functionLiteralBody][ast.blokStatementStatements]))
			ut.assertInfixExpression(
				fun[ast.functionLiteralBody][ast.blokStatementStatements][1][ast.expressionStatementExpression],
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
				assert.are.same(utils.len(expectedParams), utils.len(fun[ast.functionLiteralParameters]))
				utils.forEachIndexed(expectedParams, function(i, param)
					ut.assertLiteralExpression(fun[ast.functionLiteralParameters][i], param, assert)
				end)
			end)
		end)
		it("call expression", function()
			local input = "add(1, 2 * 3, 4+5)"
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			local exp = ut.getExpression(program)
			ut.assertIdentifier(exp[ast.callExpressionExpression], "add", assert)
			local arguments = exp[ast.callExpressionArguments]
			assert.are.same(3, utils.len(arguments))
			ut.assertLiteralExpression(arguments[1], 1, assert)
			ut.assertInfixExpression(arguments[2], 2, "*", 3, assert)
			ut.assertInfixExpression(arguments[3], 4, "+", 5, assert)
		end)
		it("literal expression", function()
			local input = '"hello world";'
			local program = ut.createProgram(input)
			ut.countStatements(1, program, assert)
			assert.are.same("hello world", ut.getExpression(program)[ast.literalValue])
		end)
		it("array literal", function()
			local input = "[1, 2 * 2, 3 + 3]"
			local program = ut.createProgram(input)
			local array = ut.getExpression(program)
			local elements = array[ast.arrayLiteralElements]
			ut.assertIntegerLiteral(elements[1], 1, assert)
			ut.assertInfixExpression(elements[2], 2, "*", 2, assert)
			ut.assertInfixExpression(elements[3], 3, "+", 3, assert)
		end)
		it("parsing index expression", function()
			local input = "myArray[1 + 1]"
			local program = ut.createProgram(input)
			local index = ut.getExpression(program)
			ut.assertIdentifier(index[ast.indexExpressionLeft], "myArray", assert)
			ut.assertInfixExpression(index[ast.indexExpressionIndex], 1, "+", 1, assert)
		end)
		it("hash string keys", function()
			local input = '{"one": 1, "two": 2, "three": 3}'
			local program = ut.createProgram(input)
			local hashLiteral = ut.getExpression(program)
			assert.are.same(3, utils.len(hashLiteral[ast.hashLiteralEntries]))
			local expected = { one = 1, two = 2, three = 3 }
			for key, value in pairs(hashLiteral[ast.hashLiteralEntries]) do
				local expectedValue = expected[ast.toString(key)]
				ut.assertLiteralExpression(value, expectedValue, assert)
			end
		end)
	end)
end)
