local utils = require("utils")
local ast = require("ast")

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
	"MBuiltinFunction",
}

objects.MIntegerType = 1
local integerType = objects.MIntegerType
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
objects.MBuiltinFunctionType = 12

local BOOLEAN = "BOOLEAN"
local INTEGER = "INTEGER"
local STRING = "STRING"
local _hashType = 3
local _hashValue = 2

objects.hashValue = 2
objects.integerValue = 2
function objects.MInteger(value)
	return { integerType, value, INTEGER }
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

objects.hashPairKey = 2
objects.hashPairValue = 3
function objects.HashPair(key, value)
	return { objects.HashPairType, key, value }
end

objects.builtinFunction = 2
local function mbuiltin(fn)
	return { objects.MBuiltinFunctionType, fn }
end

local function argSizeCheck(expectedSize, args, body)
	local length = utils.len(args)
	if length == expectedSize then
		return body(args)
	end
	return objects.MError(string.format("wrong number of arguments. got=%s, want=%s", length, expectedSize))
end

local function arrayCheck(name, args, body)
	local array = args[1]
	if array[objects.classType] == objects.MArrayType then
		return body(array, utils.len(array[objects.arrayElements]))
	end
	return objects.MError(
		string.format("argument to `%s` must be ARRAY, got %s", name, objects.classNames[objects.classType])
	)
end

local lenName = "len"
local function len(args)
	return argSizeCheck(1, args, function(arguments)
		local arg = arguments[1]
		if arg[objects.classType] == objects.MStringType then
			return objects.MInteger(#arg[objects.stringValue])
		end
		if arg[objects.classType] == objects.MArrayType then
			return objects.MInteger(utils.len(arg[objects.arrayElements]))
		end
		return objects.MError(
			string.format("argument to `len` not supported, got %s", objects.classNames[arg[objects.classType]])
		)
	end)
end

local pushName = "push"
local function push(args)
	return argSizeCheck(2, args, function(arguments)
		return arrayCheck(pushName, arguments, function(array, _)
			table.insert(array[objects.arrayElements], args[2])
			return objects.MArray(array[objects.arrayElements])
		end)
	end)
end

local firstName = "first"
local function first(args)
	return argSizeCheck(1, args, function(arguments)
		return arrayCheck(firstName, arguments, function(array, length)
			if length > 0 then
				return array[objects.arrayElements][1]
			end
			return objects.M_NULL
		end)
	end)
end

local lastName = "last"
local function last(args)
	return argSizeCheck(1, args, function(arguments)
		return arrayCheck(lastName, arguments, function(array, length)
			if length > 0 then
				return array[objects.arrayElements][length]
			end
			return objects.M_NULL
		end)
	end)
end

local restName = "rest"
local function rest(args)
	return argSizeCheck(1, args, function(arguments)
		return arrayCheck(restName, arguments, function(array, length)
			if length <= 0 then
				return objects.M_NULL
			end
			table.remove(array[objects.arrayElements], 1)
			return objects.MArray(array[objects.arrayElements])
		end)
	end)
end

objects.builtins = {
	[lenName] = mbuiltin(len),
	[pushName] = mbuiltin(push),
	[firstName] = mbuiltin(first),
	[lastName] = mbuiltin(last),
	[restName] = mbuiltin(rest),
}

function objects.toString(instance)
	local classType = instance[objects.classType]
	if classType == objects.MErrorType then
		return string.format("ERROR: %s", instance[objects.errorMessage])
	end
	if classType == objects.MBooleanType or classType == objects.MIntegerType or classType == objects.MStringType then
		return string.format("%s", instance[objects.hashValue])
	end
	if classType == objects.MReturnValueType then
		return objects.toString(instance[objects.returnValue])
	end
	if classType == objects.HashKeyType then
		return string.format("{hashType:%s => value:%s}", instance[hashKeyType], instance[hashKeyValue])
	end
	if classType == objects.MNullType then
		return "null"
	end
	if classType == objects.MFunctionType then
		local parameters
		if instance[objects.functionParameters] ~= nil then
			parameters = ""
		else
			parameters = table.concat(utils.map(instance[objects.functionParameters], ast.toString), ", ")
		end
		return string.format(
			[[fn(%s){
        %s
    }
    ]],
			parameters,
			ast.toString(instance[objects.functionBody])
		)
	end
	if classType == objects.MHashType then
		local elements = {}
		for key, value in pairs(instance[objects.hashEntries]) do
			table.insert(elements, string.format("%s:%s", key, objects.toString(value)))
		end
		return string.format("{%s}", table.concat(elements, ", "))
	end
	if classType == objects.MBuiltinFunctionType then
		return "builtin function"
	end
	if classType == objects.MArrayType then
		return string.format("[%s]", table.concat(utils.map(instance[objects.arrayElements], objects.toString), ", "))
	end
	if classType == objects.HashPairType then
		return string.format(
			"{key:%s => value:%s}",
			objects.toString(instance[objects.hashPairKey]),
			objects.toString(instance[objects.hashPairValue])
		)
	end
	error(string.format("toString not implemented for type %s, %s", objects.classNames[classType], classType))
end

return objects
