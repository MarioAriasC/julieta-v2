local PROMPT = ">>"
local _lexer = require("lexer")
local _parser = require("parser")
local eval = require("eval")
local utils = require("utils")
local objects = require("objects")

local function main()
	local env = eval.Environment()
	while true do
		print(PROMPT)
		local input = io.read()
		local lexer = _lexer.Lexer(input)
		local parser = _parser.Parser(lexer)
		local program = _parser.parseProgram(parser)
		if #_parser.getErrors(parser) > 0 then
			print("Whoops! we ran into some monkey business here")
			print("parser errors:")
			utils.forEach(_parser.getErrors(parser), function(error)
				print(string.format("\t%s", error))
			end)
		end
		local evaluated = eval.eval(program, env)
		if evaluated ~= nil then
			print(objects.toString(evaluated))
		end
	end
end

main()
