require("ast")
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

local function evalExpressions(arguments, env)
	local args = {}
	for i = 1, #arguments do
		local evaluated = _eval(arguments[i], env)
		if isError(evaluated) then
			return { evaluated }
		end
		table.insert(args, evaluated)
	end
	return args
end

_eval = function(node, env)
	-- print(cjson.encode(node))
	local classType = node[A_classType]
	-- print(ast_classNames[classType])
	if classType == A_IdentifierType then
		local identifier = node[A_identifierValue]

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
	if classType == A_IntegerLiteralType then
		return ob.MInteger(node[A_literalValue])
	end
	if classType == A_InfixExpressionType then
		return ifNotError(_eval(node[A_infixExpressionLeft], env), function(left)
			return ifNotError(_eval(node[A_infixExpressionRight], env), function(right)
				local operator = node[A_infixExpressionOperator]
				local leftType = left[ob_classType]
				local rightType = right[ob_classType]
				if leftType == ob_MIntegerType and rightType == ob_MIntegerType then
					local leftValue = left[ob_integerValue]
					local rightValue = right[ob_integerValue]
					if operator == "+" then
						return ob.MInteger(leftValue + rightValue)
					end
					if operator == "-" then
						return ob.MInteger(leftValue - rightValue)
					end
					if operator == "*" then
						return ob.MInteger(leftValue * rightValue)
					end
					if operator == "/" then
						return ob.MInteger(leftValue / rightValue)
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
	if classType == A_BlockStatementType then
		local result
		for i = 1, #node[A_blokStatementStatements] do
			result = _eval(node[A_blokStatementStatements][i], env)
			local restultType = result[A_classType]
			if restultType == ob_MReturnValueType or restultType == ob_MErrorType then
				return result
			end
		end
		return result
	end
	if classType == A_ExpressionStatementType then
		return _eval(node[A_expressionStatementExpression], env)
	end
	if classType == A_IfExpressionType then
		return ifNotError(_eval(node[A_ifExpressionCondition], env), function(condition)
			if isTruthy(condition) then
				return _eval(node[A_ifExpressionConsequence], env)
			end
			if node[A_ifExpressionAlternative] ~= nil then
				return _eval(node[A_ifExpressionAlternative], env)
			end
			return M_NULL
		end)
	end
	if classType == A_CallExpressionType then
		return ifNotError(_eval(node[A_callExpressionExpression], env), function(fn)
			local args = evalExpressions(node[A_callExpressionArguments], env)
			if #args == 1 and isError(args[1]) then
				return args[1]
			end
			if fn[ob_classType] == ob_MFunctionType then
				local extendEnv = eval.EnvironmentWithOuter(fn[ob_functionEnv])
				utils.forEachIndexed(fn[ob_functionParameters], function(i, identifier)
					envSet(extendEnv, identifier[A_identifierValue], args[i])
				end)
				local evaluated = _eval(fn[ob_functionBody], extendEnv)
				if evaluated[ob_classType] == ob_MReturnValueType then
					return evaluated[ob_returnValue]
				end
				return evaluated
			end
			if fn.className == "MBuiltinFunction" then
				local result = fn.fn(args)
				if result == nil then
					return M_NULL
				end
				return result
			end
			return MError({ message = string.format("not a function: %s", fn.className) })
		end)
	end
	if classType == A_ReturnStatementType then
		return ifNotError(_eval(node[A_returnStatementValue], env), function(value)
			return ob.MReturnValue(value)
		end)
	end
	if classType == A_PrefixExpressionType then
		return ifNotError(_eval(node[A_prefixExpressionRight], env), function(right)
			local operator = node[A_prefixExpressionOperator]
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
					return ob.MInteger(-right[ob_integerValue])
				end
				return ob.MError(string.format("unknown operator: -%s", ob.classNames[right[ob_classType]]))
			end
			return ob.MError(string.format("Unknown operator : %s%s", operator, right.className))
		end)
	end
	if classType == A_BooleanLiteralType then
		return toMBoolean(node[A_literalValue])
	end
	if classType == A_LetStatementType then
		return ifNotError(_eval(node[A_letStatementValue], env), function(value)
			envSet(env, node[A_letStatementName][A_literalValue], value)
			return value
		end)
	end
	if classType == A_FunctionLiteralType then
		return ob.MFunction(node[A_functionLiteralParameters], node[A_functionLiteralBody], env)
	end
	if classType == A_StringLiteralType then
		return ob.MString(node[A_literalValue])
	end
	if classType == A_IndexExpressionType then
		local left = _eval(node[A_indexExpessionLeft], env)
		if isError(left) then
			return left
		end

		local index = _eval(node[A_indexExpessionIndex], env)
		if isError(index) then
			return index
		end
		local leftType = left[ob_classType]
		if leftType == ob.MArrayType and index[ob_classType] == ob_MIntegerType then
			return evalArrayIndexExpression(left.elements, index.value)
		end
		if leftType == ob.MHashType then
			if ob.isHashable(index) then
				local entry = entries[tostring(index:hashKey())]
				if entry == nil then
					return M_NULL
				end
				return entry.value
			end
			return ob.MError(string.format("unusable as a hash key: %s", ob.classNames[index[ob_classType]]))
		end
		return ob.MError(string.format("index operator not supported: %s", ob.classNames[leftType]))
	end
	if classType == A_HashLiteralType then
		local hashPairs = node[A_hashLiteralEntries]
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
				return MError({ message = string.format("unusable as hash key: %s", key.className) })
			end
		end
		return ob.MHash(p)
	end
	return nil
end

function eval.eval(program, env)
	local result
	local statements = program[A_programStatements]
	for i = 1, #statements do
		result = _eval(statements[i], env)
		if result[ob_classType] == ob.MReturnValueType then
			return result[ob.returnValue]
		end
		if result[ob_classType] == ob_MErrorType then
			return result
		end
	end
	return result
end

return eval
