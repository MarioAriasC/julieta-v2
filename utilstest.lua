local utils = require("utils")
require("lexer")
require("parser")
require("ast")
require("tokens")
require("busted.runner")

local utiltests = {}

local function checkParserErrors(parser)
	local errors = P_getErrors(parser)
	if #errors ~= 0 then
		error(string.format("parser has %s errors:%s\n", #errors, table.concat(errors, "\n")))
	end
end

function utiltests.createProgram(input)
	local lexer = L_Lexer(input)
	local parser = P_Parser(lexer)
	local program = P_parseProgram(parser)
	checkParserErrors(parser)
	return program
end

function utiltests.countStatements(expectedSize, program, assert)
	local size = #program[A_programStatements]
	assert.are.same(expectedSize, size)
end

function utiltests.forEachTests(tests, parameterSize, body)
	if parameterSize == 2 then
		utils.forEach(tests, function(entry)
			body(entry[1], entry[2])
		end)
	elseif parameterSize == 3 then
		utils.forEach(tests, function(entry)
			body(entry[1], entry[2], entry[3])
		end)
	elseif parameterSize == 4 then
		utils.forEach(tests, function(entry)
			body(entry[1], entry[2], entry[3], entry[4])
		end)
	end
end

function utiltests.assertLetStatement(statement, expectedIdentifier, assert)
	assert.are.same("let", statement[A_token][T_literal])
	assert.are.same(expectedIdentifier, statement[A_letStatementName][A_literalValue])
	assert.are.same(expectedIdentifier, statement[A_letStatementName][A_token][T_literal])
end

function utiltests.assertLiteralExpression(value, expectedValue, assert)
	-- print(A_toString(value))
	local expectedType = type(expectedValue)
	if expectedType == "boolean" then
		utiltests.assertBoolean(value, expectedValue, assert)
	elseif expectedType == "number" then
		utiltests.assertIntegerLiteral(value, expectedValue, assert)
	elseif expectedType == "string" then
		utiltests.assertIdentifier(value, expectedValue, assert)
	else
		error(string.format("type of value not handled, got=%s", expectedType))
	end
end

local function assertLiteral(expression, expectedValue, assert)
	assert.are.same(expectedValue, expression[A_literalValue])
	assert.are.same(tostring(expectedValue), expression[A_token][T_literal])
end

utiltests.assertIntegerLiteral = assertLiteral
utiltests.assertBoolean = assertLiteral
utiltests.assertIdentifier = assertLiteral

function utiltests.assertInfixExpression(expression, leftValue, operator, rightValue, assert)
	utiltests.assertLiteralExpression(expression[A_infixExpressionLeft], leftValue, assert)
	assert.are.same(operator, expression[A_infixExpressionOperator])
	utiltests.assertLiteralExpression(expression[A_infixExpressionRight], rightValue, assert)
end

function utiltests.getExpression(program)
	return program[A_programStatements][1][A_expressionStatementExpression]
end

return utiltests
