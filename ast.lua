local tokens = require("tokens")
local utils = require("utils")
local ast = {}

ast.classNames = {
	"Program",
	"Identifier",
	"IntegerLiteral",
	"BooleanLiteral",
	"LetStatement",
	"ReturnStatement",
	"ExpressionStatement",
	"PrefixExpression",
	"InfixExpression",
	"CallExpression",
	"ArrayLiteral",
	"IndexExpression",
	"BlockStatement",
	"IfExpression",
	"FunctionLiteral",
	"StringLiteral",
	"HashLiteral",
}

ast.ProgramType = 1
ast.IdentifierType = 2

function ast.Program(statements)
	return { ast.ProgramType, statements }
end

local _className = 1

ast.classType = _className

local _token = 2

ast.token = _token

local _program_statements = 2

ast.programStatements = _program_statements

local _identifier_value = 3

function ast.Identifier(token, value)
	return { ast.IdentifierType, token, value }
end

ast.identifierValue = _identifier_value

ast.IntegerLiteralType = 3
function ast.IntegerLiteral(token, value)
	return { ast.IntegerLiteralType, token, value }
end

local _literal_value = 3
ast.literalValue = _literal_value

ast.BooleanLiteralType = 4
function ast.BooleanLiteral(token, value)
	return { ast.BooleanLiteralType, token, value }
end

local _let_statement_name = 3
local _let_statement_value = 4
ast.letStatementName = _let_statement_name
ast.letStatementValue = _let_statement_value

ast.LetStatementType = 5
function ast.LetStatement(token, name, value)
	return { ast.LetStatementType, token, name, value }
end

ast.ReturnStatementType = 6
function ast.ReturnStatement(token, returnValue)
	return { ast.ReturnStatementType, token, returnValue }
end

local _return_statement_value = 3
ast.returnStatementValue = _return_statement_value

ast.ExpressionStatementType = 7
function ast.ExpressionStatement(token, expression)
	return { ast.ExpressionStatementType, token, expression }
end

local _expression = 3
ast.expressionStatementExpression = _expression

ast.PrefixExpressionType = 8
function ast.PrefixExpression(token, operator, right)
	return { ast.PrefixExpressionType, token, operator, right }
end

local _prefix_operator = 3
local _prefix_right = 4

ast.prefixExpressionOperator = _prefix_operator
ast.prefixExpressionRight = _prefix_right

ast.InfixExpressionType = 9
function ast.InfixExpression(token, left, operator, right)
	return { ast.InfixExpressionType, token, left, operator, right }
end

local _infix_left = 3
local _infix_operator = 4
local _infix_right = 5

ast.infixExpressionLeft = _infix_left
ast.infixExpressionOperator = _infix_operator
ast.infixExpressionRight = _infix_right

ast.CallExpressionType = 10
function ast.CallExpression(token, expression, arguments)
	return { ast.CallExpressionType, token, expression, arguments }
end

local _call_expression = 3
local _call_arguments = 4

ast.callExpressionExpression = _call_expression
ast.callExpressionArguments = _call_arguments

ast.ArrayLiteralType = 11
function ast.ArrayLiteral(token, elements)
	return { ast.ArrayLiteralType, token, elements }
end

local _array_elements = 3
ast.arrayLiteralElements = _array_elements

ast.IndexExpressionType = 12
function ast.IndexExpression(token, left, index)
	return { ast.IndexExpressionType, token, left, index }
end

local _index_left = 3
local _index_index = 4

ast.indexExpressionLeft = _index_left
ast.indexExpressionIndex = _index_index

ast.BlockStatementType = 13
function ast.BlockStatement(token, statements)
	return { ast.BlockStatementType, token, statements }
end

local _block_statements = 3

ast.blokStatementStatements = _block_statements

ast.IfExpressionType = 14
function ast.IfExpression(token, condition, consequence, alternative)
	return { ast.IfExpressionType, token, condition, consequence, alternative }
end

local _if_condition = 3
local _if_consequence = 4
local _if_alternative = 5

ast.ifExpressionCondition = _if_condition
ast.ifExpressionConsequence = _if_consequence
ast.ifExpressionAlternative = _if_alternative

ast.FunctionLiteralType = 15
function ast.FunctionLiteral(token, parameters, body)
	return { ast.FunctionLiteralType, token, parameters, body }
end

local _function_parameters = 3
local _function_body = 4

ast.functionLiteralParameters = _function_parameters
ast.functionLiteralBody = _function_body

ast.StringLiteralType = 16
function ast.StringLiteral(token, value)
	return { ast.StringLiteralType, token, value }
end

ast.HashLiteralType = 17
function ast.HashLiteral(token, entries)
	return { ast.HashLiteralType, token, entries }
end

local _hash_entries = 3
ast.hashLiteralEntries = _hash_entries

function ast.toString(instance)
	-- print(cjson.encode(instance))
	local classType = instance[_className]
	if
		classType == ast.IntegerLiteralType
		or classType == ast.BooleanLiteralType
		or classType == ast.StringLiteralType
	then
		return instance[_token][tokens.literal]
	end
	if classType == ast.IdentifierType then
		return instance[_identifier_value]
	end
	if classType == ast.ExpressionStatementType then
		return ast.toString(instance[_expression])
	end
	if classType == ast.PrefixExpressionType then
		return string.format("(%s%s)", instance[_prefix_operator], ast.toString(instance[_prefix_right]))
	end
	if classType == ast.ProgramType then
		return table.concat(utils.map(instance[_program_statements], ast.toString), "")
	end
	if classType == ast.InfixExpressionType then
		return string.format(
			"(%s %s %s)",
			ast.toString(instance[_infix_left]),
			instance[_infix_operator],
			ast.toString(instance[_infix_right])
		)
	end
	if classType == ast.CallExpressionType then
		return string.format(
			"%s(%s)",
			ast.toString(instance[_call_expression]),
			table.concat(utils.map(instance[_call_arguments], ast.toString), ", ")
		)
	end
	if classType == ast.ArrayLiteralType then
		return string.format("[%s]", table.concat(utils.map(instance[_array_elements], ast.toString), ", "))
	end
	if classType == ast.IndexExpressionType then
		return string.format("(%s[%s])", ast.toString(instance[_index_left]), ast.toString(instance[_index_index]))
	end
	if classType == ast.BlockStatementType then
		if instance[ast.blokStatementStatements] == nil then
			return ""
		end
		return table.concat(utils.map(instance[_block_statements], ast.toString), "")
	end
	if classType == ast.IfExpressionType then
		local alt
		if instance[_if_alternative] ~= nil then
			alt = string.format("else %s", ast.toString(instance[_if_alternative]))
		else
			alt = ""
		end
		return string.format(
			"if(%s) %s %s",
			ast.toString(instance[_if_condition]),
			ast.toString(instance[_if_consequence]),
			alt
		)
	end
	if classType == ast.ReturnStatementType then
		return string.format("%s %s", instance[_token][tokens.literal], ast.toString(instance[_return_statement_value]))
	end
	if classType == ast.HashLiteralType then
		return string.format(
			"{%s}",
			table.concat(
				utils.map(utils.keys(instance[_hash_entries]), function(key)
					return string.format("%s:%s", ast.toString(key), ast.toString(instance[_hash_entries][key]))
				end),
				", "
			)
		)
	end
	error(string.format("toString not implemented for type %s", ast.classNames[classType]))
end

return ast
