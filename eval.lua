local ast = require("ast")
local ob = require("objects")
local cjson = require("cjson")
local eval = {}

local _eval_store = 1
local _eval_outer = 2
function eval.Environment()
	return { {}, nil }
end

function eval.EnvironmentWithOuter(outer)
	return { {}, outer }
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

local function _eval(node, env)
	-- print(cjson.encode(node))
	local classType = node[ast.classType]
	-- print(ast.classNames[classType])
	if classType == ast.IdentifierType then
		return nil
	end
	if classType == ast.IntegerLiteralType then
		return ob.MInteger(node[ast.literalValue])
	end
	if classType == ast.InfixExpressionType then
		return ifNotError(_eval(node[ast.infixExpressionLeft], env), function(left)
			return ifNotError(_eval(node[ast.infixExpressionRight], env), function(right)
				local operator = node[ast.infixExpressionOperator]
				if left[ob.classType] == ob.MIntegerType and right[ob.classType] == ob.MIntegerType then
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
					return MError({
						message = string.format("unknown operator: %s %s %s", "MInteger", operator, "MInteger"),
					})
				end
				if operator == "==" then
					return toMBoolean(left == right)
				end
				if operator == "!=" then
					return toMBoolean(left ~= right)
				end
				if left.className ~= right.className then
					return MError({
						message = string.format("type mismatch: %s %s %s", left.className, operator, right.className),
					})
				end
				if left.className == "MString" and right.className == "MString" then
					return evalStringInfixExpression(operator, left, right)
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
	if classType == ast.ExpressionStatementType then
		return _eval(node[ast.expressionStatementExpression], env)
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
				return MError({ message = string.format("unknown operator: -%s", right.className) })
			end
			return MError({ message = string.format("Unknown operator : %s%s", operator, right.className) })
		end)
	end
	if classType == ast.BooleanLiteralType then
		return toMBoolean(node[ast.literalValue])
	end
	return nil
end

function eval.eval(program, env)
	local result
	local statements = program[ast.programStatements]
	for i = 1, #statements do
		result = _eval(statements[i], env)
		if result.className == "MReturnValue" then
			return result.value
		end
		if result.className == "MError" then
			return result
		end
	end
	return result
end

return eval
