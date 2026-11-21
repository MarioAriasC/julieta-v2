local objects = {}

objects.classType = 1

objects.classNames = { "MIntegerType", "MError", "MBoolean" }

objects.MIntegerType = 1
objects.MErrorType = 2
objects.MBooleanType = 3

objects.integerValue = 2
function objects.MInteger(value)
	return { objects.MIntegerType, value }
end

objects.errorMessage = 2
function objects.MError(message)
	return { objects.MErrorType, message }
end

objects.booleanValue = 2
function objects.MBoolean(value)
	return { objects.MBooleanType, value }
end

objects.M_TRUE = objects.MBoolean(true)
objects.M_FALSE = objects.MBoolean(false)

function objects.toString(instance)
	local classType = instance[objects.classType]
	if classType == objects.MErrorType then
		return string.format("ERROR: %s", instance[objects.errorMessage])
	end
	if classType == objects.MBooleanType or classType == objects.MIntegerType then
		return string.format("%s", instance[2])
	end
	error(string.format("toString not implemented for type %s", objects.classNames[classType]))
end

return objects
