require("tokens")
local utils = require("utils")

A_classNames = {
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

A_ProgramType = 1
A_IdentifierType = 2

function A_Program(statements)
	return { A_ProgramType, statements }
end

A_classType = 1

A_token = 2

A_programStatements = 2

function A_Identifier(token, value)
	return { A_IdentifierType, token, value }
end

A_identifierValue = 3

A_IntegerLiteralType = 3
function A_IntegerLiteral(token, value)
	return { A_IntegerLiteralType, token, value }
end

A_literalValue = 3

A_BooleanLiteralType = 4
function A_BooleanLiteral(token, value)
	return { A_BooleanLiteralType, token, value }
end

A_letStatementName = 3
A_letStatementValue = 4

A_LetStatementType = 5
function A_LetStatement(token, name, value)
	return { A_LetStatementType, token, name, value }
end

A_ReturnStatementType = 6
function A_ReturnStatement(token, returnValue)
	return { A_ReturnStatementType, token, returnValue }
end

A_returnStatementValue = 3

A_ExpressionStatementType = 7
function A_ExpressionStatement(token, expression)
	return { A_ExpressionStatementType, token, expression }
end

A_expressionStatementExpression = 3

A_PrefixExpressionType = 8
function A_PrefixExpression(token, operator, right)
	return { A_PrefixExpressionType, token, operator, right }
end

A_prefixExpressionOperator = 3
A_prefixExpressionRight = 4

A_InfixExpressionType = 9
function A_InfixExpression(token, left, operator, right)
	return { A_InfixExpressionType, token, left, operator, right }
end

A_infixExpressionLeft = 3
A_infixExpressionOperator = 4
A_infixExpressionRight = 5

A_CallExpressionType = 10
function A_CallExpression(token, expression, arguments)
	return { A_CallExpressionType, token, expression, arguments }
end

A_callExpressionExpression = 3
A_callExpressionArguments = 4

A_ArrayLiteralType = 11
function A_ArrayLiteral(token, elements)
	return { A_ArrayLiteralType, token, elements }
end

A_arrayLiteralElements = 3

A_IndexExpressionType = 12
function A_IndexExpression(token, left, index)
	return { A_IndexExpressionType, token, left, index }
end

A_indexExpessionLeft = 3
A_indexExpessionIndex = 4

A_BlockStatementType = 13
function A_BlockStatement(token, statements)
	return { A_BlockStatementType, token, statements }
end

A_blokStatementStatements = 3

A_IfExpressionType = 14
function A_IfExpression(token, condition, consequence, alternative)
	return { A_IfExpressionType, token, condition, consequence, alternative }
end

A_ifExpressionCondition = 3
A_ifExpressionConsequence = 4
A_ifExpressionAlternative = 5

A_FunctionLiteralType = 15
function A_FunctionLiteral(token, parameters, body)
	return { A_FunctionLiteralType, token, parameters, body }
end

A_functionLiteralParameters = 3
A_functionLiteralBody = 4

A_StringLiteralType = 16
function A_StringLiteral(token, value)
	return { A_StringLiteralType, token, value }
end

A_HashLiteralType = 17
function A_HashLiteral(token, entries)
	return { A_HashLiteralType, token, entries }
end

A_hashLiteralEntries = 3

function A_toString(instance)
	-- print(cjson.encode(instance))
	local classType = instance[A_classType]
	if classType == A_IntegerLiteralType or classType == A_BooleanLiteralType or classType == A_StringLiteralType then
		return instance[A_token][T_literal]
	elseif classType == A_IdentifierType then
		return instance[3]
	elseif classType == A_ExpressionStatementType then
		return A_toString(instance[A_expressionStatementExpression])
	elseif classType == A_PrefixExpressionType then
		return string.format(
			"(%s%s)",
			instance[A_prefixExpressionOperator],
			A_toString(instance[A_prefixExpressionRight])
		)
	elseif classType == A_ProgramType then
		return table.concat(utils.map(instance[A_programStatements], A_toString), "")
	elseif classType == A_InfixExpressionType then
		return string.format(
			"(%s %s %s)",
			A_toString(instance[A_infixExpressionLeft]),
			instance[A_infixExpressionOperator],
			A_toString(instance[A_infixExpressionRight])
		)
	elseif classType == A_CallExpressionType then
		return string.format(
			"%s(%s)",
			A_toString(instance[A_callExpressionExpression]),
			table.concat(utils.map(instance[A_callExpressionArguments], A_toString), ", ")
		)
	elseif classType == A_ArrayLiteralType then
		return string.format("[%s]", table.concat(utils.map(instance[A_arrayLiteralElements], A_toString), ", "))
	elseif classType == A_IndexExpressionType then
		return string.format(
			"(%s[%s])",
			A_toString(instance[A_indexExpessionLeft]),
			A_toString(instance[A_indexExpessionIndex])
		)
	else
		error(string.format("toString not implemented for type %s", A_classNames[classType]))
	end
end

return ast
