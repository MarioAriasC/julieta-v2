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

local function ifNotError(obj, body)
	if obj[ob.classType] == ob.MErrorType then
		return obj
	end
	return body(obj)
end

local function toMBoolean(value)
	if value then
		return ob.M_TRUE
	end
	return ob.M_FALSE
end

local function isTruthy(obj)
	if obj[ob.classType] == ob.MBooleanType then
		return obj[ob.booleanValue]
	end
	if obj == ob.M_NULL then
		return false
	end
	return true
end

local function isError(obj)
	return obj[ob.classType] == ob.MErrorType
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
	local classType = node[ast.classType]
	-- print(ast.classNames[classType])
	if classType == ast.IdentifierType then
		local identifier = node[ast.identifierValue]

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
	if classType == ast.IntegerLiteralType then
		return ob.MInteger(node[ast.literalValue])
	end
	if classType == ast.InfixExpressionType then
		return ifNotError(_eval(node[ast.infixExpressionLeft], env), function(left)
			return ifNotError(_eval(node[ast.infixExpressionRight], env), function(right)
				local operator = node[ast.infixExpressionOperator]
				local leftType = left[ob.classType]
				local rightType = right[ob.classType]
				if leftType == ob.MIntegerType and rightType == ob.MIntegerType then
					local leftValue = left[ob.integerValue]
					local rightValue = right[ob.integerValue]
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
						ob.classNames[left[ob.classType]],
						operator,
						ob.classNames[right[ob.classType]]
					)
				)
			end)
		end)
	end
	if classType == ast.BlockStatementType then
		local result
		for i = 1, #node[ast.blokStatementStatements] do
			result = _eval(node[ast.blokStatementStatements][i], env)
			local restultType = result[ast.classType]
			if restultType == ob.MReturnValueType or restultType == ob.MErrorType then
				return result
			end
		end
		return result
	end
	if classType == ast.ExpressionStatementType then
		return _eval(node[ast.expressionStatementExpression], env)
	end
	if classType == ast.IfExpressionType then
		return ifNotError(_eval(node[ast.ifExpressionCondition], env), function(condition)
			if isTruthy(condition) then
				return _eval(node[ast.ifExpressionConsequence], env)
			end
			if node[ast.ifExpressionAlternative] ~= nil then
				return _eval(node[ast.ifExpressionAlternative], env)
			end
			return ob.M_NULL
		end)
	end
	if classType == ast.CallExpressionType then
		return ifNotError(_eval(node[ast.callExpressionExpression], env), function(fn)
			local args = evalExpressions(node[ast.callExpressionArguments], env)
			if #args == 1 and isError(args[1]) then
				return args[1]
			end
			if fn[ob.classType] == ob.MFunctionType then
				local extendEnv = eval.EnvironmentWithOuter(fn[ob.functionEnv])
				utils.forEachIndexed(fn[ob.functionParameters], function(i, identifier)
					envSet(extendEnv, identifier[ast.identifierValue], args[i])
				end)
				local evaluated = _eval(fn[ob.functionBody], extendEnv)
				if evaluated[ob.classType] == ob.MReturnValueType then
					return evaluated[ob.returnValue]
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
	if classType == ast.ReturnStatementType then
		return ifNotError(_eval(node[ast.returnStatementValue], env), function(value)
			return ob.MReturnValue(value)
		end)
	end
	if classType == ast.PrefixExpressionType then
		return ifNotError(_eval(node[ast.prefixExpressionRight], env), function(right)
			local operator = node[ast.prefixExpressionOperator]
			if right == nil then
				return nil
			end
			if operator == "!" then
				if right == ob.M_TRUE then
					return ob.M_FALSE
				end
				if right == ob.M_FALSE then
					return ob.M_TRUE
				end
				if right == ob.M_NULL then
					return ob.M_TRUE
				end
				return ob.M_FALSE
			end
			if operator == "-" then
				if right[ob.classType] == ob.MIntegerType then
					return ob.MInteger(-right[ob.integerValue])
				end
				return ob.MError(string.format("unknown operator: -%s", ob.classNames[right[ob.classType]]))
			end
			return ob.MError(string.format("Unknown operator : %s%s", operator, right.className))
		end)
	end
	if classType == ast.BooleanLiteralType then
		return toMBoolean(node[ast.literalValue])
	end
	if classType == ast.LetStatementType then
		return ifNotError(_eval(node[ast.letStatementValue], env), function(value)
			envSet(env, node[ast.letStatementName][ast.literalValue], value)
			return value
		end)
	end
	if classType == ast.FunctionLiteralType then
		return ob.MFunction(node[ast.functionLiteralParameters], node[ast.functionLiteralBody], env)
	end
	if classType == ast.StringLiteralType then
		return ob.MString(node[ast.literalValue])
	end
	if classType == ast.IndexExpressionType then
		local left = _eval(node[ast.indexExpessionLeft], env)
		if isError(left) then
			return left
		end

		local index = _eval(node[ast.indexExpessionIndex], env)
		if isError(index) then
			return index
		end
		local leftType = left[ob.classType]
		if leftType == ob.MArrayType and index[ob.classType] == ob.MIntegerType then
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
			return ob.MError(string.format("unusable as a hash key: %s", ob.classNames[index[ob.classType]]))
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
				return MError({ message = string.format("unusable as hash key: %s", key.className) })
			end
		end
		return ob.MHash(p)
	end
	return nil
end

function eval.eval(program, env)
	local result
	local statements = program[ast.programStatements]
	for i = 1, #statements do
		result = _eval(statements[i], env)
		if result[ob.classType] == ob.MReturnValueType then
			return result[ob.returnValue]
		end
		if result[ob.classType] == ob.MErrorType then
			return result
		end
	end
	return result
end

return eval
