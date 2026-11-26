T_ILLEGAL = "ILLEGAL"
T_EOF = "EOF"
T_ASSIGN = "="
T_EQ = "=="
T_NOT_EQ = "!="
T_IDENT = "IDENT"
T_INT = "INT"
T_PLUS = "+"
T_COMMA = ","
T_SEMICOLON = ";"
T_COLON = ":"
T_MINUS = "-"
T_BANG = "!"
T_SLASH = "/"
T_ASTERISK = "*"
T_LT = "<"
T_GT = ">"
T_LPAREN = "("
T_RPAREN = ")"
T_LBRACE = "{"
T_RBRACE = "}"
T_LBRACKET = "["
T_RBRACKET = "]"
T_FUNCTION = "FUNCTION"
T_LET = "LET"
T_TRUE = "TRUE"
T_FALSE = "FALSE"
T_IF = "IF"
T_ELSE = "ELSE"
T_RETURN = "RETURN"
T_STRING = "STRING"

local function keywords(name)
	if name == "fn" then
		return T_FUNCTION
	end
	if name == "let" then
		return T_LET
	end
	if name == "true" then
		return T_TRUE
	end
	if name == "false" then
		return T_FALSE
	end
	if name == "if" then
		return T_IF
	end
	if name == "else" then
		return T_ELSE
	end
	if name == "return" then
		return T_RETURN
	end
	return nil
end

function T_lookupIdent(name)
	local reserved = keywords(name)
	if reserved == nil then
		return T_IDENT
	end
	return reserved
end

function T_Token(tokenType, literal)
	return { tokenType, literal }
end

T_tokenType = 1

T_literal = 2

function T_toString(token)
	return string.format("Token(tokenType:%s, literal:'%s')", token[T_tokenType], token[T_literal])
end
