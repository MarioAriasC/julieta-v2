local eval = require("eval")
local _lexer = require("lexer")
local _parser = require("parser")
local ob = require("objects")

local function measure(body)
	local startTime = os.time()
	local result = body()
	local endTime = os.time()
	local diff = os.difftime(endTime, startTime)
	print(string.format("%s, duration=%s", ob.toString(result), diff))
end

local function fastInput(size)
	return string.format(
		[[let fibonacci = fn(x) {
        if (x < 2) {
            return x;
        } else {
            fibonacci(x - 1) + fibonacci(x - 2);
        }
    };
    fibonacci(%s);]],
		size
	)
end

local function parse(input)
	local lexer = _lexer.Lexer(input)
	local parser = _parser.Parser(lexer)
	return _parser.parseProgram(parser)
end

measure(function()
	return eval.eval(parse(fastInput(35)), eval.Environment())
end)
