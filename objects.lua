local objects = {}

objects.classType = 1

objects.classNames = { "MIntegerType", "MError", "MBoolean", "MNull", "MReturnValue", "MFunction" }

objects.MIntegerType = 1
objects.MErrorType = 2
objects.MBooleanType = 3
objects.MNullType = 4
objects.MReturnValueType = 5
objects.MFunctionType = 6

objects.integerValue = 2
function objects.MInteger(value)
	return { objects.MIntegerType, value }
end

objects.errorMessage = 2
function objects.MError(message)
	return { objects.MErrorType, message }
end

objects.booleanValue = 2
local function mBoolean(value)
	return { objects.MBooleanType, value }
end

objects.M_TRUE = mBoolean(true)
objects.M_FALSE = mBoolean(false)

local function mNull()
	return { objects.MNullType }
end

objects.M_NULL = mNull()

objects.returnValue = 2
function objects.MReturnValue(value)
	return { objects.MReturnValueType, value }
end

objects.functionParameters = 2
objects.functionBody = 3
objects.functionEnv = 4
function objects.MFunction(parameters, body, env)
	return { objects.MFunctionType, parameters, body, env }
end

function objects.toString(instance)
	local classType = instance[objects.classType]
	if classType == objects.MErrorType then
		return string.format("ERROR: %s", instance[objects.errorMessage])
	end
	if classType == objects.MBooleanType or classType == objects.MIntegerType then
		return string.format("%s", instance[2])
	end
	if classType == objects.MReturnValueType then
		return objects.toString(instance[objects.returnValue])
	end
	error(string.format("toString not implemented for type %s", objects.classNames[classType]))
end

return objects
