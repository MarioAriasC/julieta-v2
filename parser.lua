local _lexer = require("lexer")
require("tokens")
local _parser = {}
local ast = require("ast")
local utils = require("utils")

local LOWEST = 1
local EQUALS = 2
local LESS_GREATER = 3
local SUM = 4
local PRODUCT = 5
local PREFIX = 6
local CALL = 7
local INDEX = 8

local _lex = 1
local _errors = 2
local _curToken = 3
local _peekToken = 4

local function nextToken(p)
	p[_curToken] = p[_peekToken]
	p[_peekToken] = _lexer.nextToken(p[_lex])
end

local function peekTokenIs(p, tokenType)
	return p[_peekToken][T_tokenType] == tokenType
end

local function peekError(p, tokenType)
	table.insert(
		p[_errors],
		string.format("Expected next token to be %s, got %s instead", tokenType, p[_peekToken][T_tokenType])
	)
end

local function expectPeek(p, tokenType)
	if peekTokenIs(p, tokenType) then
		nextToken(p)
		return true
	end

	peekError(p, tokenType)
	return false
end

local function curTokenIs(p, tokenType)
	return p[_curToken][T_tokenType] == tokenType
end

-- forward declaration
local parseExpression
local parseExpressionList
local parseBlockStatement
local parseFunctionParameters

local function prefixParser(tokenType)
	if tokenType == T_INT then
		return function(p)
			local token = p[_curToken]
			local value = tonumber(token[T_literal])
			if value ~= nil then
				return ast.IntegerLiteral(token, value)
			end
			table.insert(p[_errors], string.format("can not parse %s as integer", T_getLiteral(token)))
			return nil
		end
	elseif tokenType == T_TRUE or tokenType == T_FALSE then
		return function(p)
			return ast.BooleanLiteral(p[_curToken], curTokenIs(p, T_TRUE))
		end
	elseif tokenType == T_IDENT then
		return function(p)
			return ast.Identifier(p[_curToken], p[_curToken][T_literal])
		end
	elseif tokenType == T_BANG or tokenType == T_MINUS then
		return function(p)
			local token = p[_curToken]
			local operator = token[T_literal]
			nextToken(p)
			local right = parseExpression(p, PREFIX)
			return ast.PrefixExpression(token, operator, right)
		end
	elseif tokenType == T_LPAREN then
		return function(p)
			nextToken(p)
			local expression = parseExpression(p, LOWEST)
			if expectPeek(p, T_RPAREN) then
				return expression
			end
			return nil
		end
	elseif tokenType == T_LBRACKET then
		return function(p)
			local token = p[_curToken]
			return ast.ArrayLiteral(token, parseExpressionList(p, T_RBRACKET))
		end
	elseif tokenType == T_IF then
		return function(p)
			local token = p[_curToken]
			if not expectPeek(p, T_LPAREN) then
				return nil
			end
			nextToken(p)
			local condition = parseExpression(p, LOWEST)
			if not expectPeek(p, T_RPAREN) then
				return nil
			end

			if not expectPeek(p, T_LBRACE) then
				return nil
			end

			local consequence = parseBlockStatement(p)
			local alternative
			if peekTokenIs(p, T_ELSE) then
				nextToken(p)
				if not expectPeek(p, T_LBRACE) then
					return nil
				end
				alternative = parseBlockStatement(p)
			end
			return ast.IfExpression(token, condition, consequence, alternative)
		end
	elseif tokenType == T_FUNCTION then
		return function(p)
			local token = p[_curToken]
			if not expectPeek(p, T_LPAREN) then
				return nil
			end

			local parameters = parseFunctionParameters(p)
			if not expectPeek(p, T_LBRACE) then
				return nil
			end
			local body = parseBlockStatement(p)
			return ast.FunctionLiteral(token, parameters, body)
		end
	elseif tokenType == T_STRING then
		return function(p)
			return ast.StringLiteral(p[_curToken], p[_curToken][T_literal])
		end
	elseif tokenType == T_LBRACE then
		return function(p)
			local token = p[_curToken]
			local entries = {}
			while not peekTokenIs(p, T_RBRACE) do
				nextToken(p)
				local key = parseExpression(p, LOWEST)
				if not expectPeek(p, T_COLON) then
					return nil
				end
				nextToken(p)
				local value = parseExpression(p, LOWEST)
				entries[key] = value
				if (not peekTokenIs(p, T_RBRACE)) and (not expectPeek(p, T_COMMA)) then
					return nil
				end
			end
			if expectPeek(p, T_RBRACE) then
				return ast.HashLiteral(token, entries)
			end
			return nil
		end
	else
		return nil
	end
end

-- forward declaration
local curPrecedence

local function infixParser(tokenType)
	if
		tokenType == T_PLUS
		or tokenType == T_MINUS
		or tokenType == T_SLASH
		or tokenType == T_ASTERISK
		or tokenType == T_EQ
		or tokenType == T_NOT_EQ
		or tokenType == T_LT
		or tokenType == T_GT
	then
		return function(p, left)
			local token = p[_curToken]
			local operator = token[T_literal]
			local precedence = curPrecedence(p)
			nextToken(p)
			local right = parseExpression(p, precedence)
			return ast.InfixExpression(token, left, operator, right)
		end
	elseif tokenType == T_LPAREN then
		return function(p, expression)
			local token = p[_curToken]
			local arguments = parseExpressionList(p, T_RPAREN)
			return ast.CallExpression(token, expression, arguments)
		end
	elseif tokenType == T_LBRACKET then
		return function(p, left)
			local token = p[_curToken]
			nextToken(p)
			local index = parseExpression(p, LOWEST)
			if expectPeek(p, T_RBRACKET) then
				return ast.IndexExpression(token, left, index)
			end
			return nil
		end
	else
		return nil
	end
end

parseExpressionList = function(p, endTokenType)
	local arguments = {}
	if peekTokenIs(p, endTokenType) then
		nextToken(p)
		return arguments
	end

	nextToken(p)
	table.insert(arguments, parseExpression(p, LOWEST))

	while peekTokenIs(p, T_COMMA) do
		nextToken(p)
		nextToken(p)
		table.insert(arguments, parseExpression(p, LOWEST))
	end

	if expectPeek(p, endTokenType) then
		return arguments
	end
	return nil
end

local function findPrecedence(tokenType)
	if tokenType == T_EQ or tokenType == T_NOT_EQ then
		return EQUALS
	end
	if tokenType == T_LT or tokenType == T_GT then
		return LESS_GREATER
	end
	if tokenType == T_PLUS or tokenType == T_MINUS then
		return SUM
	end
	if tokenType == T_ASTERISK or tokenType == T_SLASH then
		return PRODUCT
	end
	if tokenType == T_LPAREN then
		return CALL
	end
	if tokenType == T_LBRACKET then
		return INDEX
	end
	return LOWEST
end

curPrecedence = function(p)
	return findPrecedence(p[_curToken][T_tokenType])
end

local function peekPrecedence(p)
	return findPrecedence(p[_peekToken][T_tokenType])
end

local function prefixParserError(p, tokenType)
	table.insert(p[_errors], string.format("no prefix parser for %s token type", tokenType))
end

parseExpression = function(p, precedence)
	local prefix = prefixParser(p[_curToken][T_tokenType])
	if prefix == nil then
		prefixParserError(p, p[_curToken][T_tokenType])
		return nil
	end
	local left = prefix(p)
	while (not peekTokenIs(p, T_SEMICOLON)) and precedence < peekPrecedence(p) do
		local infix = infixParser(p[_peekToken][T_tokenType])
		if infix == nil then
			return left
		end
		nextToken(p)
		left = infix(p, left)
	end
	return left
end

local function parseLetStatement(p)
	local token = p[_curToken]
	if not expectPeek(p, T_IDENT) then
		return nil
	end

	local name = ast.Identifier(p[_curToken], p[_curToken][T_literal])

	if not expectPeek(p, T_ASSIGN) then
		return nil
	end

	nextToken(p)

	local value = parseExpression(p, LOWEST)

	if peekTokenIs(p, T_SEMICOLON) then
		nextToken(p)
	end

	return ast.LetStatement(token, name, value)
end

local function parseReturnStatement(p)
	local token = p[_curToken]
	nextToken(p)
	local returnValue = parseExpression(p, LOWEST)
	while peekTokenIs(p, T_SEMICOLON) do
		nextToken(p)
	end
	return ast.ReturnStatement(token, returnValue)
end

local function parseExpressionStatement(p)
	local token = p[_curToken]
	local expression = parseExpression(p, LOWEST)
	if peekTokenIs(p, T_SEMICOLON) then
		nextToken(p)
	end
	return ast.ExpressionStatement(token, expression)
end

local function parseStatement(p)
	local curTokenType = p[_curToken][T_tokenType]
	if curTokenType == T_LET then
		return parseLetStatement(p)
	end
	if curTokenType == T_RETURN then
		return parseReturnStatement(p)
	end
	return parseExpressionStatement(p)
end

parseBlockStatement = function(p)
	local token = p[_curToken]
	local statements = {}
	nextToken(p)

	while (not curTokenIs(p, T_RBRACE)) and (not curTokenIs(p, T_EOF)) do
		local statement = parseStatement(p)
		if statement ~= nil then
			table.insert(statements, statement)
		end
		nextToken(p)
	end
	return ast.BlockStatement(token, statements)
end

parseFunctionParameters = function(p)
	local parameters = {}
	if peekTokenIs(p, T_RPAREN) then
		nextToken(p)
		return parameters
	end

	nextToken(p)
	local token = p[_curToken]

	table.insert(parameters, ast.Identifier(token, token[T_literal]))

	while peekTokenIs(p, T_COMMA) do
		nextToken(p)
		nextToken(p)
		local innerToken = p[_curToken]
		table.insert(parameters, ast.Identifier(innerToken, innerToken[T_literal]))
	end

	if not expectPeek(p, T_RPAREN) then
		return nil
	end

	return parameters
end

function _parser.Parser(lexer)
	local this = { lexer, {}, nil, nil }
	nextToken(this)
	nextToken(this)
	return this
end

function _parser.parseProgram(parser)
	local statements = {}
	while parser[_curToken][T_tokenType] ~= T_EOF do
		local statement = parseStatement(parser)
		if statement ~= nil then
			table.insert(statements, statement)
		end
		nextToken(parser)
	end
	return ast.Program(statements)
end

function _parser.getErrors(parser)
	return parser[_errors]
end

return _parser
