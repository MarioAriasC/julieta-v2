local objects = {}

objects.classType = 1

objects.classNames = { "MIntegerType", "MError" }

objects.MIntegerType = 1
objects.MErrorType = 2

objects.integerValue = 2
function objects.MInteger(value)
	return { objects.MIntegerType, value }
end

objects.errorMessage = 2
function objects.MError(message)
	return { objects.MErrorType, message }
end

function objects.toString(instance)
	local classType = instance[objects.classType]
	if classType == objects.MErrorType then
		return string.format("ERROR: %s", instance[objects.errorMessage])
	end
	error(string.format("toString not implemented for type %s", objects.classNames[classType]))
end

return objects
