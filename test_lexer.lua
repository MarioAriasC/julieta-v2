local _lexer = require("lexer")
local ut = require("utilstest")
require("tokens")
require("busted.runner")()
describe("A lexer", function()
	it("should produce valid tokens", function()
		local code = [[
let five = 5;
let ten = 10;

let add = fn(x, y) {
	x + y;
}

let result = add(five, ten);
!-/*5;
5 < 10 > 5;

if (5 < 10) {
	return true;
} else {
	return false;
}

10 == 10;
10 != 9;
"foobar"
"foo bar"
[1,2];
{"foo":"bar"}
        ]]
		local lexer = _lexer.Lexer(code)
		local expected = {
			{ T_LET, "let" },
			{ T_IDENT, "five" },
			{ T_ASSIGN, "=" },
			{ T_INT, "5" },
			{ T_SEMICOLON, ";" },
			{ T_LET, "let" },
			{ T_IDENT, "ten" },
			{ T_ASSIGN, "=" },
			{ T_INT, "10" },
			{ T_SEMICOLON, ";" },
			{ T_LET, "let" },
			{ T_IDENT, "add" },
			{ T_ASSIGN, "=" },
			{ T_FUNCTION, "fn" },
			{ T_LPAREN, "(" },
			{ T_IDENT, "x" },
			{ T_COMMA, "," },
			{ T_IDENT, "y" },
			{ T_RPAREN, ")" },
			{ T_LBRACE, "{" },
			{ T_IDENT, "x" },
			{ T_PLUS, "+" },
			{ T_IDENT, "y" },
			{ T_SEMICOLON, ";" },
			{ T_RBRACE, "}" },
			{ T_LET, "let" },
			{ T_IDENT, "result" },
			{ T_ASSIGN, "=" },
			{ T_IDENT, "add" },
			{ T_LPAREN, "(" },
			{ T_IDENT, "five" },
			{ T_COMMA, "," },
			{ T_IDENT, "ten" },
			{ T_RPAREN, ")" },
			{ T_SEMICOLON, ";" },
			{ T_BANG, "!" },
			{ T_MINUS, "-" },
			{ T_SLASH, "/" },
			{ T_ASTERISK, "*" },
			{ T_INT, "5" },
			{ T_SEMICOLON, ";" },
			{ T_INT, "5" },
			{ T_LT, "<" },
			{ T_INT, "10" },
			{ T_GT, ">" },
			{ T_INT, "5" },
			{ T_SEMICOLON, ";" },
			{ T_IF, "if" },
			{ T_LPAREN, "(" },
			{ T_INT, "5" },
			{ T_LT, "<" },
			{ T_INT, "10" },
			{ T_RPAREN, ")" },
			{ T_LBRACE, "{" },
			{ T_RETURN, "return" },
			{ T_TRUE, "true" },
			{ T_SEMICOLON, ";" },
			{ T_RBRACE, "}" },
			{ T_ELSE, "else" },
			{ T_LBRACE, "{" },
			{ T_RETURN, "return" },
			{ T_FALSE, "false" },
			{ T_SEMICOLON, ";" },
			{ T_RBRACE, "}" },
			{ T_INT, "10" },
			{ T_EQ, "==" },
			{ T_INT, "10" },
			{ T_SEMICOLON, ";" },
			{ T_INT, "10" },
			{ T_NOT_EQ, "!=" },
			{ T_INT, "9" },
			{ T_SEMICOLON, ";" },
			{ T_STRING, "foobar" },
			{ T_STRING, "foo bar" },
			{ T_LBRACKET, "[" },
			{ T_INT, "1" },
			{ T_COMMA, "," },
			{ T_INT, "2" },
			{ T_RBRACKET, "]" },
			{ T_SEMICOLON, ";" },
			{ T_LBRACE, "{" },
			{ T_STRING, "foo" },
			{ T_COLON, ":" },
			{ T_STRING, "bar" },
			{ T_RBRACE, "}" },
			{ T_EOF, "" },
		}
		ut.forEachTests(expected, 2, function(tokenType, literal)
			local token = _lexer.nextToken(lexer)
			assert.are.same(tokenType, token[T_tokenType])
			assert.are.same(literal, token[T_literal])
		end)
	end)
end)
