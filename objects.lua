local objects = {}

objects.classType = 1

objects.classNames = {
	"MInteger",
	"MError",
	"MBoolean",
	"MNull",
	"MReturnValue",
	"MFunction",
	"MString",
	"MArray",
	"MHash",
	"HashKey",
	"HashPair",
}

objects.MIntegerType = 1
objects.MErrorType = 2
objects.MBooleanType = 3
objects.MNullType = 4
objects.MReturnValueType = 5
objects.MFunctionType = 6
objects.MStringType = 7
objects.MArrayType = 8
objects.MHashType = 9
objects.HashKeyType = 10
objects.HashPairType = 11

local BOOLEAN = "BOOLEAN"
local INTEGER = "INTEGER"
local STRING = "STRING"
local _hashType = 3
local _hashValue = 2

objects.integerValue = 2
function objects.MInteger(value)
	return { objects.MIntegerType, value, INTEGER }
end

objects.errorMessage = 2
function objects.MError(message)
	return { objects.MErrorType, message }
end

objects.booleanValue = 2
local function mBoolean(value)
	return { objects.MBooleanType, value, BOOLEAN }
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

objects.stringValue = 2
function objects.MString(value)
	return { objects.MStringType, value, STRING }
end

objects.arrayElements = 2
function objects.MArray(elements)
	return { objects.MArrayType, elements }
end

objects.hashEntries = 2
function objects.MHash(entries)
	return { objects.MHashType, entries }
end

function objects.isHashable(instance)
	local classType = instance[objects.classType]
	return classType == objects.MStringType or classType == objects.MIntegerType or classType == objects.MBooleanType
end

local hashKeyType = 2
local hashKeyValue = 3
local function hashKey(hashType, value)
	return { objects.HashKeyType, hashType, value }
end

function objects.hashKey(instance)
	if objects.isHashable(instance) then
		return hashKey(instance[_hashType], instance[_hashValue])
	end
	error(string.format("%s is not hashable", objects.toString(instance)))
end

function objects.HashPair(key, value)
	return { objects.HashPairType, key, value }
end

objects.builtins = {}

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
	if classType == objects.HashKeyType then
		return string.format("{hashType:%s => value:%s}", instance[hashKeyType], instance[hashKeyValue])
	end
	error(string.format("toString not implemented for type %s", objects.classNames[classType]))
end

return objects
