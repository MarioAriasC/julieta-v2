local ast = require("ast")
local ob = require("objects")
local utils = require("utils")
local eval = {}

local _eval_store = 1
local _eval_outer = 2
function eval.Environment()
	return { {}, nil }
end

function eval.EnvironmentWithOuter(outer)
	return { {}, outer }
end

local function envSet(env, key, value)
	env[_eval_store][key] = value
end

local function envGet(env, key)
	-- print(string.format("env = %s", cjson.encode(env)))
	local obj = env[_eval_store][key]
	if obj ~= nil then
		return obj
	end
	local outer = env[_eval_outer]
	if outer ~= nil then
		return envGet(outer, key)
	end
	return obj
end

local ob_classType = ob.classType
local ob_MErrorType = ob.MErrorType
local ob_MBooleanType = ob.MBooleanType
local M_TRUE = ob.M_TRUE
local M_FALSE = ob.M_FALSE
local M_NULL = ob.M_NULL
local ob_booleanValue = ob.booleanValue
local ob_MIntegerType = ob.MIntegerType
local ob_integerValue = ob.integerValue
local ob_MReturnValueType = ob.MReturnValueType
local ob_MFunctionType = ob.MFunctionType
local ob_functionEnv = ob.functionEnv
local ob_functionParameters = ob.functionParameters
local ob_functionBody = ob.functionBody
local ob_returnValue = ob.returnValue
local ob_MInteger = ob.MInteger
local ob_MReturnValue = ob.MReturnValue

local ast_programStatements = ast.programStatements
local ast_classType = ast.classType
local ast_IdentifierType = ast.IdentifierType
local ast_identifierValue = ast.identifierValue
local ast_IntegerLiteralType = ast.IntegerLiteralType
local ast_literalValue = ast.literalValue
local ast_InfixExpressionType = ast.InfixExpressionType
local ast_infixExpressionLeft = ast.infixExpressionLeft
local ast_infixExpressionRight = ast.infixExpressionRight
local ast_infixExpressionOperator = ast.infixExpressionOperator
local ast_BlockStatementType = ast.BlockStatementType
local ast_blockStatementStatements = ast.blokStatementStatements
local ast_ExpressionStatementType = ast.ExpressionStatementType
local ast_expressionStatementExpression = ast.expressionStatementExpression
local ast_IfExpressionType = ast.IfExpressionType
local ast_ifExpressionCondition = ast.ifExpressionCondition
local ast_ifExpressionConsequence = ast.ifExpressionConsequence
local ast_ifExpressionAlternative = ast.ifExpressionAlternative
local ast_CallExpressionType = ast.CallExpressionType
local ast_callExpressionExpression = ast.callExpressionExpression
local ast_callExpressionArguments = ast.callExpressionArguments
local ast_ReturnStatementType = ast.ReturnStatementType
local ast_returnStatementValue = ast.returnStatementValue
local ast_LetStatementType = ast.LetStatementType
local ast_letStatementValue = ast.letStatementValue
local ast_letStatementName = ast.letStatementName
local ast_FunctionLiteralType = ast.FunctionLiteralType
local ast_functionLiteralParameters = ast.functionLiteralParameters
local ast_functionLiteralBody = ast.functionLiteralBody

local function ifNotError(obj, body)
	if obj[ob_classType] == ob_MErrorType then
		return obj
	end
	return body(obj)
end

local function toMBoolean(value)
	if value then
		return M_TRUE
	end
	return M_FALSE
end

local function isTruthy(obj)
	if obj[ob_classType] == ob_MBooleanType then
		return obj[ob_booleanValue]
	end
	if obj == M_NULL then
		return false
	end
	return true
end

local function isError(obj)
	return obj[ob_classType] == ob_MErrorType
end

-- forward declaration
local _eval

local table_insert = table.insert

local function evalExpressions(arguments, env)
	local args = {}
	for i = 1, #arguments do
		local evaluated = _eval(arguments[i], env)
		if isError(evaluated) then
			return { evaluated }
		end
		table_insert(args, evaluated)
	end
	return args
end

_eval = function(node, env)
	-- print(cjson.encode(node))
	local classType = node[ast_classType]
	-- print(ast.classNames[classType])
	if classType == ast_IdentifierType then
		local identifier = node[ast_identifierValue]

		local value = envGet(env, identifier)
		if value ~= nil then
			return value
		end
		local builtin = ob.builtins[identifier]
		if builtin ~= nil then
			return builtin
		end
		return ob.MError(string.format("identifier not found: %s", identifier))
	end
	if classType == ast_IntegerLiteralType then
		return ob_MInteger(node[ast_literalValue])
	end
	if classType == ast_InfixExpressionType then
		return ifNotError(_eval(node[ast_infixExpressionLeft], env), function(left)
			return ifNotError(_eval(node[ast_infixExpressionRight], env), function(right)
				local operator = node[ast_infixExpressionOperator]
				local leftType = left[ob_classType]
				local rightType = right[ob_classType]
				if leftType == ob_MIntegerType and rightType == ob_MIntegerType then
					local leftValue = left[ob_integerValue]
					local rightValue = right[ob_integerValue]
					if operator == "+" then
						return ob_MInteger(leftValue + rightValue)
					end
					if operator == "-" then
						return ob_MInteger(leftValue - rightValue)
					end
					if operator == "*" then
						return ob_MInteger(leftValue * rightValue)
					end
					if operator == "/" then
						return ob_MInteger(leftValue / rightValue)
					end
					if operator == "<" then
						return toMBoolean(leftValue < rightValue)
					end
					if operator == ">" then
						return toMBoolean(leftValue > rightValue)
					end
					if operator == "==" then
						return toMBoolean(leftValue == rightValue)
					end
					if operator == "!=" then
						return toMBoolean(leftValue ~= rightValue)
					end
					return ob.MError(string.format("unknown operator: %s %s %s", "MInteger", operator, "MInteger"))
				end
				if operator == "==" then
					return toMBoolean(left == right)
				end
				if operator == "!=" then
					return toMBoolean(left ~= right)
				end
				if leftType ~= rightType then
					return ob.MError(
						string.format(
							"type mismatch: %s %s %s",
							ob.classNames[leftType],
							operator,
							ob.classNames[rightType]
						)
					)
				end
				if leftType == ob.MStringType and rightType == ob.MStringType then
					if operator == "+" then
						return ob.MString(left[ob.stringValue] .. right[ob.stringValue])
					end
					return ob.MError(
						string.format(
							"unknown operator: %s %s %s",
							ob.classNames[leftType],
							operator,
							ob.classNames[rightType]
						)
					)
				end
				return ob.MError(
					string.format(
						"unknown operator: %s %s %s",
						ob.classNames[left[ob_classType]],
						operator,
						ob.classNames[right[ob_classType]]
					)
				)
			end)
		end)
	end
	if classType == ast_BlockStatementType then
		local result
		for i = 1, #node[ast_blockStatementStatements] do
			result = _eval(node[ast_blockStatementStatements][i], env)
			local restultType = result[ast_classType]
			if restultType == ob_MReturnValueType or restultType == ob_MErrorType then
				return result
			end
		end
		return result
	end
	if classType == ast_ExpressionStatementType then
		return _eval(node[ast_expressionStatementExpression], env)
	end
	if classType == ast_IfExpressionType then
		return ifNotError(_eval(node[ast_ifExpressionCondition], env), function(condition)
			if isTruthy(condition) then
				return _eval(node[ast_ifExpressionConsequence], env)
			end
			if node[ast_ifExpressionAlternative] ~= nil then
				return _eval(node[ast_ifExpressionAlternative], env)
			end
			return M_NULL
		end)
	end
	if classType == ast_CallExpressionType then
		return ifNotError(_eval(node[ast_callExpressionExpression], env), function(fn)
			local args = evalExpressions(node[ast_callExpressionArguments], env)
			if #args == 1 and isError(args[1]) then
				return args[1]
			end
			if fn[ob_classType] == ob_MFunctionType then
				local extendEnv = eval.EnvironmentWithOuter(fn[ob_functionEnv])
				utils.forEachIndexed(fn[ob_functionParameters], function(i, identifier)
					envSet(extendEnv, identifier[ast_identifierValue], args[i])
				end)
				local evaluated = _eval(fn[ob_functionBody], extendEnv)
				if evaluated == nil then
					return nil
				end
				if evaluated[ob_classType] == ob_MReturnValueType then
					return evaluated[ob_returnValue]
				end
				return evaluated
			end
			if fn[ob_classType] == ob.MBuiltinFunctionType then
				local result = fn[ob.builtinFunction](args)
				if result == nil then
					return M_NULL
				end
				return result
			end
			return ob.MError(string.format("not a function: %s", fn.className))
		end)
	end
	if classType == ast_ReturnStatementType then
		return ifNotError(_eval(node[ast_returnStatementValue], env), function(value)
			return ob_MReturnValue(value)
		end)
	end

	if classType == ast_LetStatementType then
		return ifNotError(_eval(node[ast_letStatementValue], env), function(value)
			envSet(env, node[ast_letStatementName][ast_literalValue], value)
			return value
		end)
	end
	if classType == ast_FunctionLiteralType then
		return ob.MFunction(node[ast_functionLiteralParameters], node[ast_functionLiteralBody], env)
	end
	-- END of hotpath
	if classType == ast.PrefixExpressionType then
		return ifNotError(_eval(node[ast.prefixExpressionRight], env), function(right)
			local operator = node[ast.prefixExpressionOperator]
			if right == nil then
				return nil
			end
			if operator == "!" then
				if right == M_TRUE then
					return M_FALSE
				end
				if right == M_FALSE then
					return M_TRUE
				end
				if right == M_NULL then
					return M_TRUE
				end
				return M_FALSE
			end
			if operator == "-" then
				if right[ob_classType] == ob_MIntegerType then
					return ob_MInteger(-right[ob_integerValue])
				end
				return ob.MError(string.format("unknown operator: -%s", ob.classNames[right[ob_classType]]))
			end
			return ob.MError(string.format("Unknown operator : %s%s", operator, right.className))
		end)
	end
	if classType == ast.BooleanLiteralType then
		return toMBoolean(node[ast_literalValue])
	end
	if classType == ast.StringLiteralType then
		return ob.MString(node[ast_literalValue])
	end
	if classType == ast.IndexExpressionType then
		local left = _eval(node[ast.indexExpressionLeft], env)
		if isError(left) then
			return left
		end

		local index = _eval(node[ast.indexExpressionIndex], env)
		if isError(index) then
			return index
		end
		local leftType = left[ob_classType]
		if leftType == ob.MArrayType and index[ob_classType] == ob_MIntegerType then
			local indexValue = index[ob_integerValue]
			local elements = left[ob.arrayElements]
			if (indexValue < 0) or (indexValue > utils.len(elements) - 1) then
				return M_NULL
			end
			return elements[indexValue + 1]
		end
		if leftType == ob.MHashType then
			if ob.isHashable(index) then
				local entry = left[ob.hashEntries][ob.toString(ob.hashKey(index))]
				if entry == nil then
					return M_NULL
				end
				return entry[ob.hashPairValue]
			end
			return ob.MError(string.format("unusable as a hash key: %s", ob.classNames[index[ob_classType]]))
		end
		return ob.MError(string.format("index operator not supported: %s", ob.classNames[leftType]))
	end
	if classType == ast.HashLiteralType then
		local hashPairs = node[ast.hashLiteralEntries]
		local p = {}
		for keyNode, valueNode in pairs(hashPairs) do
			local key = _eval(keyNode, env)
			if isError(key) then
				return key
			end
			if ob.isHashable(key) then
				local value = _eval(valueNode, env)
				if isError(value) then
					return value
				end
				p[ob.toString(ob.hashKey(key))] = ob.HashPair(key, value)
			else
				return ob.MError(string.format("unusable as hash key: %s", key.className))
			end
		end
		return ob.MHash(p)
	end
	if classType == ast.ArrayLiteralType then
		local elements = evalExpressions(node[ast.arrayLiteralElements], env)
		if #elements == 1 and isError(elements[1]) then
			return elements[1]
		end
		return ob.MArray(elements)
	end
	return nil
end

function eval.eval(program, env)
	local result
	local statements = program[ast_programStatements]
	for i = 1, #statements do
		result = _eval(statements[i], env)
		if result == nil then
			return nil
		end
		if result[ob_classType] == ob_MReturnValueType then
			return result[ob_returnValue]
		end
		if result[ob_classType] == ob_MErrorType then
			return result
		end
	end
	return result
end

return eval
