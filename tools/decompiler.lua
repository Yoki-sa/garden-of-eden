-- Garden of Eden / Luau decompiler + disassembler (tools/decompiler.lua)
-- Loaded by tools/dumper.lua as a module:  local D = loadstring(src)("module")
-- Run on its own (no "module" argument) it installs getgenv().decompile / getgenv().disassemble like before.
local LOAD_MODE = ...
local _print = print
local yieldHook = nil                -- set by the dumper so long decompiles give frames back to the game
local function pace() if yieldHook then yieldHook() end end
local formatValue                    -- forward declaration (used before its definition)

local Config = {
    maxBlocks = 5000,                -- functions with more basic blocks than this are listed, not decompiled
    supportedVersions = {min = 3, max = 14},
    builtins = {},
    opcodeMeta = nil,
    fastcallNames = nil,
    debugMode = false,
}

local print = function(...) if Config.debugMode then _print(...) end end

local Variable = {}
Variable.__index = Variable

function Variable.new(name)
    local self = setmetatable({}, Variable)
    self.name = name
    self.value = nil
    self.ssaVersion = 1
    self.useCount = 0
    self.isDeclared = false
    self.content = nil
    self.register = nil
    return self
end

local Instruction = {}
Instruction.__index = Instruction

function Instruction.new(opcode, name, rawWord)
    local self = setmetatable({}, Instruction)
    self.opcode = opcode
    self.name = name
    self.raw = rawWord
    self.A = nil
    self.B = nil
    self.C = nil
    self.D = nil
    self.E = nil
    self.aux = nil
    self.meta = nil
    self.pc = nil
    return self
end

local Constant = {}
Constant.__index = Constant

function Constant.new(constType, value)
    local self = setmetatable({}, Constant)
    self.type = constType
    self.value = value
    return self
end

local Upvalue = {}
Upvalue.__index = Upvalue

function Upvalue.new(index, name)
    local self = setmetatable({}, Upvalue)
    self.index = index
    self.name = name or ("_upval" .. tostring(index))
    return self
end

local Local = {}
Local.__index = Local

function Local.new(register, name, startPc, endPc)
    local self = setmetatable({}, Local)
    self.register = register
    self.name = name
    self.startPc = startPc
    self.endPc = endPc
    return self
end

local Block = {}
Block.__index = Block

function Block.new(startPc)
    local self = setmetatable({}, Block)
    self.startPc = startPc
    self.endPc = startPc
    self.instructions = {}
    self.successors = {}
    self.predecessors = {}
    self.phiNodes = {}
    return self
end

local Proto = {}
Proto.__index = Proto

function Proto.new(index)
    local self = setmetatable({}, Proto)
    self.index = index
    self.name = nil
    self.parameterCount = 0
    self.upvalueCount = 0
    self.isVararg = false
    self.maxStackSize = 0
    self.instructions = {}
    self.constants = {}
    self.locals = {}
    self.upvalues = {}
    self.children = {}
    self.lineDefined = 0
    self.lastLineDefined = 0
    self.hasLineInfo = false
    self.hasDebugInfo = false
    return self
end
local function isBuiltin(name)
    if not name or type(name) ~= "string" then return false end
    return Config.builtins[name] == true
end
local function addBuiltin(name)
    if name and type(name) == "string" then
        Config.builtins[name] = true
    end
end
local function addBuiltins(names)
    if type(names) ~= "table" then return end
    for _, name in ipairs(names) do
        addBuiltin(name)
    end
end
local defaultFastcallNames = {
	[0] = "assert", [1] = "abs", [2] = "acos", [3] = "asin", [4] = "atan2", [5] = "atan", [6] = "ceil", [7] = "cosh",
	[8] = "cos", [9] = "deg", [10] = "exp", [11] = "floor", [12] = "fmod", [13] = "frexp", [14] = "ldexp",
	[15] = "log10", [16] = "log", [17] = "max", [18] = "min", [19] = "modf", [20] = "pow", [21] = "rad",
	[22] = "sinh", [23] = "sin", [24] = "sqrt", [25] = "tanh", [26] = "tan", [27] = "type", [28] = "typeof",
	[29] = "rawset", [30] = "rawget", [31] = "rawequal", [32] = "tinsert", [33] = "tunpack", [34] = "vector",
	[35] = "countlz", [36] = "countrz", [37] = "select", [38] = "rawlen", [39] = "getmetatable", [40] = "setmetatable",
	[41] = "tonumber", [42] = "tostring", [43] = "byteswap", [44] = "clamp", [45] = "sign", [46] = "round",
	[47] = "sub", [48] = "char", [49] = "byte", [50] = "len", [51] = "arshift", [52] = "band", [53] = "bnot",
	[54] = "bor", [55] = "bxor", [56] = "btest", [57] = "extract", [58] = "lrotate", [59] = "lshift", [60] = "replace",
	[61] = "rrotate", [62] = "rshift", [63] = "extractk", [64] = "lerp", [65] = "vectorlerp", [66] = "isnan",
	[67] = "isinf", [68] = "isfinite", [69] = "integercreate", [70] = "integertonumber", [71] = "integerneg",
	[72] = "integeradd", [73] = "integersub", [74] = "integermul", [75] = "integerdiv", [76] = "integermin",
	[77] = "integermax", [78] = "integerrem", [79] = "integeridiv", [80] = "integerudiv", [81] = "integerurem",
	[82] = "integermod", [83] = "integerclamp", [84] = "integerband", [85] = "integerbor", [86] = "integerbnot",
	[87] = "integerbxor", [88] = "integerlt", [89] = "integerle", [90] = "integerult", [91] = "integerule",
	[92] = "integergt", [93] = "integerge", [94] = "integerugt", [95] = "integeruge", [96] = "integerlshift",
	[97] = "integerrshift", [98] = "integerarshift", [99] = "integerlrotate", [100] = "integerrrotate", [101] = "integerextract",
	[102] = "integerbtest", [103] = "integercountrz", [104] = "integercountlz", [105] = "integerbswap",
	[106] = "bufferreadlong", [107] = "bufferwritelong", [108] = "vectormagnitude", [109] = "vectornormalize",
	[110] = "vectorcross", [111] = "vectordot", [112] = "vectorfloor", [113] = "vectorceil", [114] = "vectorabs",
	[115] = "vectorsign", [116] = "vectorclamp", [117] = "vectormin", [118] = "vectormax", 
}
local builtinLibraries = {
	math = {
		abs = true, acos = true, asin = true, atan = true, atan2 = true, ceil = true, clamp = true, cos = true,
		cosh = true, deg = true, exp = true, floor = true, fmod = true, frexp = true, ldexp = true, lerp = true,
		log = true, log10 = true, max = true, min = true, modf = true, noise = true, pow = true, rad = true,
		random = true, randomseed = true, round = true, sign = true, sin = true, sinh = true, sqrt = true,
		tan = true, tanh = true, isnan = true, isinf = true, isfinite = true
	},
	bit32 = {
		arshift = true, band = true, bnot = true, bor = true, btest = true, bxor = true, byteswap = true,
		countlz = true, countrz = true, extract = true, lrotate = true, lshift = true, replace = true,
		rrotate = true, rshift = true
	},
	string = {
		byte = true, char = true, find = true, format = true, gmatch = true, gsub = true, len = true,
		lower = true, match = true, rep = true, reverse = true, split = true, sub = true, upper = true
	},
	table = {
		clear = true, clone = true, concat = true, create = true, find = true, freeze = true, insert = true,
		isfrozen = true, maxn = true, move = true, remove = true, sort = true, unpack = true
	},
	buffer = {
		create = true, fromstring = true, len = true, tostring = true, copy = true, fill = true,
		readi8 = true, readu8 = true, writei8 = true, writeu8 = true, readi16 = true, readu16 = true,
		writei16 = true, writeu16 = true, readi32 = true, readu32 = true, writei32 = true, writeu32 = true,
		readf32 = true, writef32 = true, readf64 = true, writef64 = true, readstring = true, writestring = true,
		readinteger = true, writeinteger = true
	},
	coroutine = {
		close = true, create = true, isyieldable = true, resume = true, running = true, status = true,
		wrap = true, yield = true
	},
	os = {
		clock = true, date = true, difftime = true, time = true
	},
	utf8 = {
		char = true, codepoint = true, codes = true, len = true, offset = true, charpattern = true,
		graphemes = true
	},
	vector = {
		create = true, magnitude = true, normalize = true, cross = true, dot = true, floor = true,
		ceil = true, abs = true, sign = true, clamp = true, min = true, max = true, lerp = true
	},
	integer = {
		add = true, sub = true, mul = true, div = true, idiv = true, udiv = true, mod = true, rem = true,
		urem = true, neg = true, create = true, clamp = true, min = true, max = true, band = true,
		bor = true, bxor = true, bnot = true, btest = true, bswap = true, lt = true, le = true,
		gt = true, ge = true, ult = true, ule = true, ugt = true, uge = true, lshift = true, rshift = true,
		arshift = true, lrotate = true, rrotate = true, countlz = true, countrz = true, extract = true,
		tonumber = true
	}
}
local function libraryHasMethod(library, method)
	if not builtinLibraries[library] then
		return false
	end
	return builtinLibraries[library][method] == true
end
Config.fastcallNames = defaultFastcallNames
for _, fastcallName in pairs(Config.fastcallNames) do
    if fastcallName and type(fastcallName) == "string" then
        addBuiltin(fastcallName)
    end
end
local BytecodeDumper = {
    dump = function(target)
        if type(target) == "string" then
            return target
        elseif dumpstring then
            return dumpstring(target)
		elseif getscriptbytecode then
			return getscriptbytecode(target)
        else
            return nil, "No bytecode dumper available"
        end
    end,
}
local function getBytecode(target)
    return BytecodeDumper.dump(target)
end
local bit32 = bit32
local bit_band = bit32.band
local bit_bor = bit32.bor
local bit_lshift = bit32.lshift
local bit_rshift = bit32.rshift
local string_byte = string.byte
local string_format = string.format
local string_rep = string.rep
local table_concat = table.concat
local table_insert = table.insert

local debugComments = {}
local function addDebugComment(comment)
    if Config.debugMode then
        table.insert(debugComments, "-- [DEBUG] " .. comment)
    end
end

local function addDebugCommentf(fmt, ...)
    if Config.debugMode then
        table.insert(debugComments, "-- [DEBUG] " .. string_format(fmt, ...))
    end
end

local function getDebugComments()
    local comments = table_concat(debugComments, "\n")
    debugComments = {}
    return comments
end

local function clearDebugComments()
    debugComments = {}
end

local function readU8(data, pos)
	local b = string_byte(data, pos + 1)
	return b
end
local function readU32(data, pos)
	local b1, b2, b3, b4 = string_byte(data, pos + 1, pos + 4)
	if not b4 then
		return nil
	end
	return bit_bor(
		b1,
		bit_lshift(b2, 8),
		bit_lshift(b3, 16),
		bit_lshift(b4, 24)
	)
end
local function readF32(data, pos)
	local bits = readU32(data, pos)
	if not bits then
		return nil
	end

	local sign = bit_rshift(bits, 31)
	local exp = bit_band(bit_rshift(bits, 23), 0xFF)
	local frac = bit_band(bits, 0x7FFFFF)

	local value

	if exp == 0 then
		if frac == 0 then
			value = 0
		else
			value = (frac / 0x800000) * 2^-126
		end
	elseif exp == 0xFF then
		if frac == 0 then
			value = math.huge
		else
			value = 0 / 0 
		end
	else
		value = (1 + frac / 0x800000) * 2^(exp - 127)
	end

	if sign ~= 0 then
		value = -value
	end

	return value
end
local function sign16(x)
	if x >= 0x8000 then
		return x - 0x10000
	end
	return x
end
local function sign24(x)
	if x >= 0x800000 then
		return x - 0x1000000
	end
	return x
end
local function readI32(data, pos)
	local v = readU32(data, pos)
	if not v then
		return nil
	end
	if v >= 0x80000000 then
		v = v - 0x100000000
	end
	return v
end
local function readF64(data, pos)
	local b1, b2, b3, b4, b5, b6, b7, b8 = string_byte(data, pos + 1, pos + 8)
	if not b8 then
		return nil
	end
	local sign = 1
	if b8 >= 128 then
		sign = -1
		b8 = b8 - 128
	end
	local exponent = b8 * 16 + math.floor(b7 / 16)
	local mantissaHigh = b7 % 16
	local mantissaLow = ((b6 * 256 + b5) * 256 + b4) * 65536 + b3 * 256 + b2
	local mantissaFrac = (mantissaHigh * 2 ^ 48 + b6 * 2 ^ 40 + b5 * 2 ^ 32 + b4 * 2 ^ 24 + b3 * 2 ^ 16 + b2 * 2 ^ 8 + b1) / 2 ^ 52
	if exponent == 0 and mantissaFrac == 0 then
		return sign * 0.0
	elseif exponent == 2047 then
		return mantissaFrac == 0 and (sign * math.huge) or (0 / 0)
	elseif exponent == 0 then
		return sign * mantissaFrac * 2 ^ (-1022)
	else
		return sign * (1 + mantissaFrac) * 2 ^ (exponent - 1023)
	end
end
local function readVarInt(data, pos)
	local result = 0
	local shift = 0
	local byte
	repeat
		byte = readU8(data, pos)
		if not byte then
			return nil, pos
		end
		pos = pos + 1
		result = result + bit_lshift(bit_band(byte, 0x7F), shift)
		shift = shift + 7
	until bit_band(byte, 0x80) == 0
	return result, pos
end
local function readVarInt64(data, pos)
	local result = 0
	local shift = 0
	local byte
	repeat
		byte = readU8(data, pos)
		if not byte then
			return nil, pos
		end
		pos = pos + 1
		result = result + bit_band(byte, 0x7F) * (2 ^ shift)
		shift = shift + 7
	until bit_band(byte, 0x80) == 0
	return result, pos
end
local function parseStringTable(data, pos)
	local strings = {}
	local count, newPos = readVarInt(data, pos)
	if not count then
		return strings, pos
	end
	pos = newPos
	for i = 1, count do
		local len, newPos = readVarInt(data, pos)
		if not len then
			break
		end
		pos = newPos
		strings[i] = data:sub(pos + 1, pos + len)
		pos = pos + len
	end
	return strings, pos
end
local defaultOpcodeMeta = {
	[0]  = { name = "NOP",            fmt = "NONE" },
	[1]  = { name = "BREAK",          fmt = "NONE" },
	[2]  = { name = "LOADNIL",        fmt = "A" },
	[3]  = { name = "LOADB",          fmt = "ABC" },
	[4]  = { name = "LOADN",          fmt = "AD" },
	[5]  = { name = "LOADK",          fmt = "AD" },
	[6]  = { name = "MOVE",           fmt = "AB" },
	[7]  = { name = "GETGLOBAL",      fmt = "ABC", aux = true },
	[8]  = { name = "SETGLOBAL",      fmt = "ABC", aux = true },
	[9]  = { name = "GETUPVAL",       fmt = "AB" },
	[10] = { name = "SETUPVAL",       fmt = "AB" },
	[11] = { name = "CLOSEUPVALS",    fmt = "A" },
	[12] = { name = "GETIMPORT",      fmt = "AD", aux = true },
	[13] = { name = "GETTABLE",       fmt = "ABC" },
	[14] = { name = "SETTABLE",       fmt = "ABC" },
	[15] = { name = "GETTABLEKS",     fmt = "ABC", aux = true },
	[16] = { name = "SETTABLEKS",     fmt = "ABC", aux = true },
	[17] = { name = "GETTABLEN",      fmt = "ABC" },
	[18] = { name = "SETTABLEN",      fmt = "ABC" },
	[19] = { name = "NEWCLOSURE",     fmt = "AD" },
	[20] = { name = "NAMECALL",       fmt = "ABC", aux = true },
	[21] = { name = "CALL",           fmt = "ABC" },
	[22] = { name = "RETURN",         fmt = "ABC" },
	[23] = { name = "JUMP",           fmt = "D" },
	[24] = { name = "JUMPBACK",       fmt = "D" },
	[25] = { name = "JUMPIF",         fmt = "AD" },
	[26] = { name = "JUMPIFNOT",      fmt = "AD" },
	[27] = { name = "JUMPIFEQ",       fmt = "AD", aux = true },
	[28] = { name = "JUMPIFLE",       fmt = "AD", aux = true },
	[29] = { name = "JUMPIFLT",       fmt = "AD", aux = true },
	[30] = { name = "JUMPIFNOTEQ",    fmt = "AD", aux = true },
	[31] = { name = "JUMPIFNOTLE",    fmt = "AD", aux = true },
	[32] = { name = "JUMPIFNOTLT",    fmt = "AD", aux = true },
	[33] = { name = "ADD",            fmt = "ABC" },
	[34] = { name = "SUB",            fmt = "ABC" },
	[35] = { name = "MUL",            fmt = "ABC" },
	[36] = { name = "DIV",            fmt = "ABC" },
	[37] = { name = "MOD",            fmt = "ABC" },
	[38] = { name = "POW",            fmt = "ABC" },
	[39] = { name = "ADDK",           fmt = "ABC" },
	[40] = { name = "SUBK",           fmt = "ABC" },
	[41] = { name = "MULK",           fmt = "ABC" },
	[42] = { name = "DIVK",           fmt = "ABC" },
	[43] = { name = "MODK",           fmt = "ABC" },
	[44] = { name = "POWK",           fmt = "ABC" },
	[45] = { name = "AND",            fmt = "ABC" },
	[46] = { name = "OR",             fmt = "ABC" },
	[47] = { name = "ANDK",           fmt = "ABC" },
	[48] = { name = "ORK",            fmt = "ABC" },
	[49] = { name = "CONCAT",         fmt = "ABC" },
	[50] = { name = "NOT",            fmt = "AB" },
	[51] = { name = "MINUS",          fmt = "AB" },
	[52] = { name = "LENGTH",         fmt = "AB" },
	[53] = { name = "NEWTABLE",       fmt = "AB", aux = true },
	[54] = { name = "DUPTABLE",       fmt = "AD" },
	[55] = { name = "SETLIST",        fmt = "ABC", aux = true },
	[56] = { name = "FORNPREP",       fmt = "AD" },
	[57] = { name = "FORNLOOP",       fmt = "AD" },
	[58] = { name = "FORGLOOP",       fmt = "AD", aux = true },
	[59] = { name = "FORGPREP_INEXT", fmt = "AD" },
	[60] = { name = "FASTCALL3",      fmt = "ABC", aux = true },
	[61] = { name = "FORGPREP_NEXT",  fmt = "AD" },
	[62] = { name = "NATIVECALL",     fmt = "NONE" },
	[63] = { name = "GETVARARGS",     fmt = "AB" },
	[64] = { name = "DUPCLOSURE",     fmt = "AD" },
	[65] = { name = "PREPVARARGS",    fmt = "A" },
	[66] = { name = "LOADKX",         fmt = "A", aux = true },
	[67] = { name = "JUMPX",          fmt = "E" },
	[68] = { name = "FASTCALL",       fmt = "AC" },
	[69] = { name = "COVERAGE",       fmt = "E" },
	[70] = { name = "CAPTURE",        fmt = "AB" },
	[71] = { name = "SUBRK",          fmt = "ABC" },
	[72] = { name = "DIVRK",          fmt = "ABC" },
	[73] = { name = "FASTCALL1",      fmt = "ABC" },
	[74] = { name = "FASTCALL2",      fmt = "ABC", aux = true },
	[75] = { name = "FASTCALL2K",     fmt = "ABC", aux = true },
	[76] = { name = "FORGPREP",       fmt = "AD" },
	[77] = { name = "JUMPXEQKNIL",    fmt = "AD", aux = true },
	[78] = { name = "JUMPXEQKB",      fmt = "AD", aux = true },
	[79] = { name = "JUMPXEQKN",      fmt = "AD", aux = true },
	[80] = { name = "JUMPXEQKS",      fmt = "AD", aux = true },
	[81] = { name = "IDIV",           fmt = "ABC" },
	[82] = { name = "IDIVK",          fmt = "ABC" },
	[83] = { name = "GETUDATAKS",     fmt = "ABC", aux = true },
	[84] = { name = "SETUDATAKS",     fmt = "ABC", aux = true },
	[85] = { name = "NAMECALLUDATA",  fmt = "ABC", aux = true },
	[86] = { name = "NEWCLASSMEMBER", fmt = "ABC", aux = true },
	[87] = { name = "CALLFB",         fmt = "ABC", aux = true },
	[88] = { name = "CMPPROTO",       fmt = "AD", aux = true },
	[89] = { name = "FASTPCALL",      fmt = "AC" },
}
Config.opcodeMeta = defaultOpcodeMeta
local opcodeMeta = Config.opcodeMeta
local function skipProto(bytecode, pos, version)
	pos = pos + 4
	if version >= 4 then
		pos = pos + 1
		local typeSize
		typeSize, pos = readVarInt(bytecode, pos)
		if not typeSize then
			return nil
		end
		pos = pos + typeSize
	end
	local sizeCode
	sizeCode, pos = readVarInt(bytecode, pos)
	if not sizeCode then
		return nil
	end
	pos = pos + sizeCode * 4
	local constantCount
	constantCount, pos = readVarInt(bytecode, pos)
	if not constantCount then
		return nil
	end
	for _ = 1, constantCount do
		local kind = readU8(bytecode, pos)
		pos = pos + 1
		if kind == 1 then
			pos = pos + 1
		elseif kind == 2 then
			pos = pos + 8
		elseif kind == 3 then
			_, pos = readVarInt(bytecode, pos)
		elseif kind == 4 then
			pos = pos + 4
		elseif kind == 5 then
			local keyCount
			keyCount, pos = readVarInt(bytecode, pos)
			for _ = 1, keyCount do
				_, pos = readVarInt(bytecode, pos)
			end
		elseif kind == 6 then
			_, pos = readVarInt(bytecode, pos)
		elseif kind == 7 then
			pos = pos + 16
		elseif kind == 8 then
			local pairCount
			pairCount, pos = readVarInt(bytecode, pos)
			for _ = 1, pairCount do
				_, pos = readVarInt(bytecode, pos)
				pos = pos + 4
			end
		elseif kind == 9 then
			pos = pos + 1
			_, pos = readVarInt64(bytecode, pos)
		elseif kind == 10 then
			_, pos = readVarInt(bytecode, pos)
			local propCount
			propCount, pos = readVarInt(bytecode, pos)
			local methodCount
			methodCount, pos = readVarInt(bytecode, pos)
			for _ = 1, propCount + methodCount do
				_, pos = readVarInt(bytecode, pos)
			end
		end
	end
	local protoCount
	protoCount, pos = readVarInt(bytecode, pos)
	for _ = 1, protoCount do
		_, pos = readVarInt(bytecode, pos)
	end
	_, pos = readVarInt(bytecode, pos)
	_, pos = readVarInt(bytecode, pos)
	local hasLineInfo = readU8(bytecode, pos)
	pos = pos + 1
	if hasLineInfo == 1 then
		local lineGapLog2 = readU8(bytecode, pos)
		pos = pos + 1
		local intervals = bit_rshift(sizeCode - 1, lineGapLog2) + 1
		pos = pos + sizeCode + intervals * 4
	end
	local hasDebugInfo = readU8(bytecode, pos)
	pos = pos + 1
	if hasDebugInfo == 1 then
		local localCount
		localCount, pos = readVarInt(bytecode, pos)
		for _ = 1, localCount do
			_, pos = readVarInt(bytecode, pos)
			_, pos = readVarInt(bytecode, pos)
			_, pos = readVarInt(bytecode, pos)
			pos = pos + 1
		end
		local upvalueCount
		upvalueCount, pos = readVarInt(bytecode, pos)
		for _ = 1, upvalueCount do
			_, pos = readVarInt(bytecode, pos)
		end
	end
	if version >= 11 then
		local feedbackCount
		feedbackCount, pos = readVarInt(bytecode, pos)
		for _ = 1, feedbackCount do
			pos = pos + 1
			_, pos = readVarInt(bytecode, pos)
		end
	end
	return pos
end
local function determineEncodingKey(bytecode, config)
    addDebugComment("determineEncodingKey: Starting encoding key determination")
    local pos = 0
    local version = readU8(bytecode, pos)
    if not version then
        addDebugComment("determineEncodingKey: Failed to read bytecode version")
        return nil, "failed to read bytecode version"
    end
    addDebugCommentf("determineEncodingKey: Bytecode version = %d", version)
    local minVer = (config and config.supportedVersions and config.supportedVersions.min) or 3
    local maxVer = (config and config.supportedVersions and config.supportedVersions.max) or 11
    if version < minVer or version > maxVer then
        addDebugCommentf("determineEncodingKey: Unsupported version %d (min=%d, max=%d)", version, minVer, maxVer)
        return nil, "unsupported bytecode version: " .. tostring(version)
    end
    pos = pos + 1
    local typesVersion = 0
    if version >= 4 then
        typesVersion = readU8(bytecode, pos)
        pos += 1
        addDebugCommentf("determineEncodingKey: Types version = %d", typesVersion)
        if typesVersion < 1 or typesVersion > 3 then
            addDebugCommentf("determineEncodingKey: Invalid types version %d", typesVersion)
            return nil, "invalid types version: " .. tostring(typesVersion)
        end
    end
    local stringCount
    stringCount, pos = readVarInt(bytecode, pos)
    if not stringCount then
        addDebugComment("determineEncodingKey: Failed to read string count")
        return nil, "failed to read string count"
    end
    addDebugCommentf("determineEncodingKey: String count = %d", stringCount)
    for _ = 1, stringCount do
        local len
        len, pos = readVarInt(bytecode, pos)
        if not len then
            addDebugComment("determineEncodingKey: Failed to read string length")
            return nil, "failed to read string length"
        end
        pos += len
    end
    if typesVersion == 3 then
        local idx = readU8(bytecode, pos)
        pos += 1
        while idx ~= 0 do
            _, pos = readVarInt(bytecode, pos)
            if not pos then
                return nil, "failed to read userdata type name"
            end
            idx = readU8(bytecode, pos)
            pos += 1
        end
    end
    local protoCount
    protoCount, pos = readVarInt(bytecode, pos)
    if not protoCount or protoCount < 1 then
        addDebugCommentf("determineEncodingKey: Invalid proto count %d", protoCount or 0)
        return nil, "invalid proto count: " .. tostring(protoCount or 0)
    end
    addDebugCommentf("determineEncodingKey: Proto count = %d", protoCount)
    local starts = table.create(protoCount)
    for i = 1, protoCount do
        if version >= 12 then
            local size
            size, pos = readVarInt(bytecode, pos)
            if not size then return nil, "failed to read proto size" end
            starts[i] = pos
            pos = pos + size
            continue
        end
        starts[i] = pos
        pos = skipProto(bytecode, pos, version)
        if not pos then
            addDebugCommentf("determineEncodingKey: Failed to skip proto %d", i - 1)
            return nil, "failed to skip proto " .. tostring(i - 1)
        end
    end
    local mainId
    mainId, pos = readVarInt(bytecode, pos)
    if not mainId or mainId >= protoCount then
        addDebugCommentf("determineEncodingKey: Invalid main proto id %d", mainId or 0)
        return nil, "invalid main proto id: " .. tostring(mainId or 0)
    end
    addDebugCommentf("determineEncodingKey: Main proto id = %d", mainId)
    pos = starts[mainId + 1]
    pos += 4
    if version >= 4 then
        pos += 1
        local typeSize
        typeSize, pos = readVarInt(bytecode, pos)
        if not typeSize then
            return nil, "failed to read type size"
        end
        pos += typeSize
    end
    local instructionCount
    instructionCount, pos = readVarInt(bytecode, pos)
    if not instructionCount or instructionCount < 1 then
        return nil, "invalid instruction count: " .. tostring(instructionCount or 0)
    end
    local firstWord = readU32(bytecode, pos)
    if not firstWord then
        addDebugComment("determineEncodingKey: Failed to read first instruction word")
        return nil, "failed to read first instruction word"
    end
    addDebugCommentf("determineEncodingKey: First instruction word = 0x%08X", firstWord)
    local wire = bit_band(firstWord, 0xFF)
    addDebugCommentf("determineEncodingKey: Wire byte = %d", wire)
    if wire == 65 then
        addDebugComment("determineEncodingKey: Bytecode appears to be unencoded")
        return false
    end
    if bit_band(wire * 203, 0xFF) == 65 then
        addDebugComment("determineEncodingKey: Encoding key = 203 (standard)")
        return 203
    end
    for key = 3, 255, 2 do
        if key ~= 203 and bit_band(wire * key, 0xFF) == 65 then
            addDebugCommentf("determineEncodingKey: Encoding key = %d (non-standard)", key)
            return key
        end
    end
    addDebugComment("determineEncodingKey: Could not determine encoding key")
    return nil, "Could not determine encoding key"
end
local function decodeInstruction(word, encodingKey)
	local opcode = bit_band(word, 0xFF)
	if encodingKey then
		opcode = bit_band(opcode * encodingKey, 0xFF)
	end
	local meta = opcodeMeta[opcode]
	local decodedWord = word
	if encodingKey then
		decodedWord = bit_bor(bit_band(word, 0xFFFFFF00), opcode)
	end
	local insn = Instruction.new(opcode, meta and meta.name or ("OP_" .. tostring(opcode)), word)
	addDebugCommentf("decodeInstruction: word=0x%08X, opcode=%d (%s), encodingKey=%s", word, opcode, insn.name, tostring(encodingKey))
	if not meta then
		addDebugCommentf("decodeInstruction: Unknown opcode %d", opcode)
		return insn, nil, 1
	end
	local fmt = meta.fmt
	if fmt == "NONE" then
		return insn, nil, 1
	elseif fmt == "A" then
		insn.A = bit_band(bit_rshift(decodedWord, 8), 0xFF)
	elseif fmt == "AB" then
		insn.A = bit_band(bit_rshift(decodedWord, 8), 0xFF)
		insn.B = bit_band(bit_rshift(decodedWord, 16), 0xFF)
	elseif fmt == "AC" then
		insn.A = bit_band(bit_rshift(decodedWord, 8), 0xFF)
		insn.C = bit_band(bit_rshift(decodedWord, 24), 0xFF)
	elseif fmt == "ABC" then
		insn.A = bit_band(bit_rshift(decodedWord, 8), 0xFF)
		insn.B = bit_band(bit_rshift(decodedWord, 16), 0xFF)
		insn.C = bit_band(bit_rshift(decodedWord, 24), 0xFF)
	elseif fmt == "AD" then
		insn.A = bit_band(bit_rshift(decodedWord, 8), 0xFF)
		insn.D = sign16(bit_rshift(decodedWord, 16))
	elseif fmt == "D" then
		insn.D = sign16(bit_rshift(decodedWord, 16))
	elseif fmt == "E" then
		insn.E = sign24(bit_rshift(decodedWord, 8))
	else
		error("unknown format: " .. tostring(fmt))
	end
	return insn, meta, (meta.aux and 2 or 1)
end
local function resolveConstString(constants, idx)
	if not constants or idx == nil then return nil end
	local c = constants[idx + 1]
	if c and c.type == "string" then
		return c.value
	end
	return nil
end
local function resolveConstNumber(constants, idx)
	if not constants or idx == nil then return nil end
	local c = constants[idx + 1]
	if c and c.type == "number" then
		return c.value
	end
	return nil
end
local regCache = {}
local function reg(n)
	if regCache[n] then
		return regCache[n]
	end
	local result = "R" .. tostring(n)
	regCache[n] = result
	return result
end
local function formatConstLiteral(constants, idx)
	if not constants or idx == nil then return nil end
	local c = constants[idx + 1]
	if not c then return nil end
	if c.type == "string" then
		return string_format("%q", c.value)
	elseif c.type == "number" then
		return tostring(c.value)
	elseif c.type == "boolean" then
		return tostring(c.value)
	elseif c.type == "nil" then
		return "nil"
	end
	return nil
end
local function decodeAux(insn, auxWord, strings, constants)
	local n = insn.name
	if n == "GETGLOBAL" or n == "SETGLOBAL" or n == "GETTABLEKS" or n == "SETTABLEKS" or n == "NAMECALL" or n == "NEWCLASSMEMBER" then
		local s = resolveConstString(constants, auxWord)
		if s and s ~= "" then
			return string_format("%q", s)
		end
		return nil
	end
	if n == "GETIMPORT" then
		local count = bit_rshift(auxWord, 30)
		local parts = {}
		if count >= 1 then
			local p = bit_band(bit_rshift(auxWord, 20), 0x3FF)
			local s = resolveConstString(constants, p)
			if s and s ~= "" then
				parts[#parts + 1] = s
			else
				parts[#parts + 1] = "K[" .. tostring(p) .. "]"
			end
		end
		if count >= 2 then
			local p = bit_band(bit_rshift(auxWord, 10), 0x3FF)
			local s = resolveConstString(constants, p)
			if s and s ~= "" then
				parts[#parts + 1] = s
			else
				parts[#parts + 1] = "K[" .. tostring(p) .. "]"
			end
		end
		if count >= 3 then
			local p = bit_band(auxWord, 0x3FF)
			local s = resolveConstString(constants, p)
			if s and s ~= "" then
				parts[#parts + 1] = s
			else
				parts[#parts + 1] = "K[" .. tostring(p) .. "]"
			end
		end
		return table_concat(parts, ".")
	end
	if n == "LOADKX" then
		local s = resolveConstString(constants, auxWord)
		return s and string_format("%q", s) or ("K[" .. tostring(auxWord) .. "]")
	end
	if n == "NEWTABLE" then
		local tableSize = insn.B
		local actualSize = (tableSize == 0) and 0 or bit_lshift(1, tableSize - 1)
		return "arraySize=" .. tostring(auxWord) .. " hashSize=" .. tostring(actualSize)
	end
	if n == "SETLIST" then
		return "index=" .. tostring(auxWord)
	end
	if n == "FASTCALL3" then
		local r2 = bit_band(auxWord, 0xFF)
		local r3 = bit_band(bit_rshift(auxWord, 8), 0xFF)
		return reg(r2) .. ", " .. reg(r3)
	end
	if n == "FASTCALL2" or n == "FASTCALL2K" then
		return "arg=" .. tostring(bit_band(auxWord, 0xFF))
	end
	if n == "FORGLOOP" then
		local varCount = bit_band(auxWord, 0xFF)
		local ipairsFlag = bit_rshift(auxWord, 31)
		return "vars=" .. tostring(varCount) .. " ipairs=" .. tostring(ipairsFlag)
	end
	if n == "JUMPXEQKB" then
		local boolVal = bit_band(auxWord, 0x1)
		local notFlag = bit_rshift(auxWord, 31)
		return "bool=" .. tostring(boolVal) .. " not=" .. tostring(notFlag)
	end
	if n == "JUMPXEQKN" or n == "JUMPXEQKS" or n == "JUMPXEQKNIL" then
		local notFlag = bit_rshift(auxWord, 31)
		local idx = bit_band(auxWord, 0x00FFFFFF)
		local ref = idx
		if n == "JUMPXEQKS" then
			local s = resolveConstString(constants, idx)
			ref = s and string_format("%q", s) or ("K[" .. tostring(idx) .. "]")
		elseif n == "JUMPXEQKN" then
			local c = constants and constants[idx + 1]
			ref = (c and c.type == "number") and tostring(c.value) or ("K[" .. tostring(idx) .. "]")
		else
			ref = "K[" .. tostring(idx) .. "]"
		end
		return ref .. " not=" .. tostring(notFlag)
	end
	if n == "GETUDATAKS" or n == "SETUDATAKS" or n == "NAMECALLUDATA" then
		local kv = bit_band(auxWord, 0xFFFF)
		local slot = bit_rshift(auxWord, 16)
		local s = resolveConstString(constants, kv)
		local ref = s and string_format("%q", s) or ("K[" .. tostring(kv) .. "]")
		return ref .. " slot=" .. tostring(slot)
	end
	if n == "CALLFB" then
		return "feedback=" .. string_format("0x%08X", auxWord)
	end
	if n == "CMPPROTO" then
		return "proto=" .. tostring(auxWord)
	end
	return string_format("0x%08X", auxWord)
end
local luaKeywords = {
	["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true, ["elseif"] = true,
	["end"] = true, ["false"] = true, ["for"] = true, ["function"] = true, ["if"] = true,
	["in"] = true, ["local"] = true, ["nil"] = true, ["not"] = true, ["or"] = true,
	["repeat"] = true, ["return"] = true, ["then"] = true, ["true"] = true,
	["until"] = true, ["while"] = true,
}
local function isValidIdentifier(s)
	return type(s) == "string" and s:match("^[%a_][%w_]*$") ~= nil and not luaKeywords[s]
end
local function formatGlobalRef(s)
	if isValidIdentifier(s) then
		return s
	end
	return "_G[" .. string_format("%q", s or "") .. "]"
end
local function formatFieldAccess(base, key)
	if isValidIdentifier(key) then
		return base .. "." .. key
	end
	return base .. "[" .. string_format("%q", key or "") .. "]"
end
local function formatPseudo(insn, auxWord, strings, constants)
	local n = insn.name
	local A = insn.A or 0
	local B = insn.B or 0
	local C = insn.C or 0
	local D = insn.D
	local E = insn.E
	if n == "NOP" then
		return ""
	elseif n == "BREAK" then
		return ""
	elseif n == "LOADNIL" then
		return reg(A) .. " = nil"
	elseif n == "LOADB" then
		return reg(A) .. " = " .. ((B ~= 0) and "true" or "false") .. "  ; jump " .. tostring(C)
	elseif n == "LOADN" then
		return reg(A) .. " = " .. tostring(D)
	elseif n == "LOADK" then
		local c = constants and constants[D + 1]
		local lit = formatConstLiteral(constants, D) or (c and c.type == "import" and tostring(c.value))
		return reg(A) .. " = " .. (lit or ("K[" .. tostring(D) .. "]"))
	elseif n == "MOVE" then
		return reg(A) .. " = " .. reg(B)
	elseif n == "GETGLOBAL" then
		return reg(A) .. " = _G[" .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?") .. "]  ; slot=" .. tostring(C)
	elseif n == "SETGLOBAL" then
		return "_G[" .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?") .. "] = " .. reg(A) .. "  ; slot=" .. tostring(C)
	elseif n == "GETUPVAL" then
		return reg(A) .. " = UPVAL[" .. tostring(B) .. "]"
	elseif n == "SETUPVAL" then
		return "UPVAL[" .. tostring(B) .. "] = " .. reg(A)
	elseif n == "CLOSEUPVALS" then
		return "close_upvalues_from(" .. reg(A) .. ")"
	elseif n == "GETIMPORT" then
		return reg(A) .. " = " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "GETTABLE" then
		return reg(A) .. " = " .. reg(B) .. "[" .. reg(C) .. "]"
	elseif n == "SETTABLE" then
		return reg(A) .. "[" .. reg(C) .. "] = " .. reg(B)
	elseif n == "GETTABLEKS" then
		return reg(A) .. " = " .. reg(B) .. "[" .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?") .. "]  ; slot=" .. tostring(C)
	elseif n == "SETTABLEKS" then
		return reg(B) .. "[" .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?") .. "] = " .. reg(A) .. "  ; slot=" .. tostring(C)
	elseif n == "GETTABLEN" then
		return reg(A) .. " = " .. reg(B) .. "[" .. tostring(C + 1) .. "]"
	elseif n == "SETTABLEN" then
		return reg(B) .. "[" .. tostring(C + 1) .. "] = " .. reg(A)
	elseif n == "NEWCLOSURE" then
		return reg(A) .. " = closure(proto=" .. tostring(D) .. ")"
	elseif n == "NAMECALL" then
		return reg(A) .. " = namecall(" .. reg(B) .. ", " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?") .. ")  ; slot=" .. tostring(C)
	elseif n == "CALL" then
		local args = {}
		if B > 1 then
			for i = 1, B - 1 do
				args[#args + 1] = reg(A + i)
			end
		end
		local argsStr = #args > 0 and table_concat(args, ", ") or ""
		return reg(A) .. "(" .. argsStr .. ")  ; B=" .. tostring(B) .. " C=" .. tostring(C)
	elseif n == "RETURN" then
		local returns = {}
		if B > 0 then
			for i = 0, B - 1 do
				returns[#returns + 1] = reg(A + i)
			end
		end
		local returnsStr = #returns > 0 and table_concat(returns, ", ") or ""
		return "return " .. returnsStr .. "  ; count=" .. tostring(B)
	elseif n == "JUMP" or n == "JUMPBACK" or n == "JUMPX" then
		return n .. " " .. tostring(D or E)
	elseif n == "JUMPIF" or n == "JUMPIFNOT" then
		return n .. " " .. reg(A) .. " " .. tostring(D)
	elseif n == "JUMPIFEQ" then
		return "if " .. reg(A) .. " == " .. reg(auxWord or 0) .. " goto +" .. tostring(D)
	elseif n == "JUMPIFNOTEQ" then
		return "if not (" .. reg(A) .. " == " .. reg(auxWord or 0) .. ") goto +" .. tostring(D)
	elseif n == "JUMPIFLE" then
		return "if " .. reg(A) .. " <= " .. reg(auxWord or 0) .. " goto +" .. tostring(D)
	elseif n == "JUMPIFLT" then
		return "if " .. reg(A) .. " < " .. reg(auxWord or 0) .. " goto +" .. tostring(D)
	elseif n == "JUMPIFNOTLE" then
		return "if not (" .. reg(A) .. " <= " .. reg(auxWord or 0) .. ") goto +" .. tostring(D)
	elseif n == "JUMPIFNOTLT" then
		return "if not (" .. reg(A) .. " < " .. reg(auxWord or 0) .. ") goto +" .. tostring(D)
	elseif n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or n == "ANDK" or n == "ORK" or n == "IDIVK" then
		return reg(A) .. " = " .. reg(B) .. " " .. n:sub(1, -2) .. " " .. (formatConstLiteral(constants, C) or ("K[" .. tostring(C) .. "]"))
	elseif n == "SUBRK" or n == "DIVRK" then
		return reg(A) .. " = " .. (formatConstLiteral(constants, B) or ("K[" .. tostring(B) .. "]")) .. " " .. n:sub(1, 3) .. " " .. reg(C)
	elseif n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW"
		or n == "AND" or n == "OR" or n == "IDIV" then
		return reg(A) .. " = " .. reg(B) .. " " .. n .. " " .. reg(C)
	elseif n == "CONCAT" then
		return reg(A) .. " = concat(" .. reg(B) .. ", " .. reg(C) .. ")"
	elseif n == "NOT" then
		return reg(A) .. " = not " .. reg(B)
	elseif n == "MINUS" then
		return reg(A) .. " = -" .. reg(B)
	elseif n == "LENGTH" then
		return reg(A) .. " = #" .. reg(B)
	elseif n == "NEWTABLE" then
		return reg(A) .. " = {}"
	elseif n == "DUPTABLE" then
		return reg(A) .. " = dup_template(K[" .. tostring(D) .. "])"
	elseif n == "SETLIST" then
		return "setlist " .. reg(A) .. " from " .. reg(B) .. " count=" .. tostring(C) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "FORNPREP" or n == "FORNLOOP" or n == "FORGPREP" or n == "FORGPREP_INEXT" or n == "FORGPREP_NEXT" then
		return n .. " " .. reg(A) .. " " .. tostring(D)
	elseif n == "FORGLOOP" then
		return "FORGLOOP " .. reg(A) .. " " .. tostring(D) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "FASTCALL" or n == "FASTPCALL" then
		return n .. " builtin=" .. tostring(Config.fastcallNames[A] or A) .. " jump=" .. tostring(C)
	elseif n == "FASTCALL1" then
		return "FASTCALL1 builtin=" .. tostring(A) .. " arg=" .. tostring(B) .. " jump=" .. tostring(C)
	elseif n == "FASTCALL2" or n == "FASTCALL2K" then
		return n .. " builtin=" .. tostring(A) .. " arg1=" .. tostring(B) .. " jump=" .. tostring(C) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "FASTCALL3" then
		return "FASTCALL3 builtin=" .. tostring(A) .. " arg1=" .. tostring(B) .. " jump=" .. tostring(C) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "NATIVECALL" then
		return "NATIVECALL"
	elseif n == "GETVARARGS" then
		return reg(A) .. " = varargs(" .. tostring(B) .. ")"
	elseif n == "DUPCLOSURE" then
		return reg(A) .. " = dupclosure(proto=" .. tostring(D) .. ")"
	elseif n == "PREPVARARGS" then
		return "prepvarargs " .. tostring(A)
	elseif n == "LOADKX" then
		return reg(A) .. " = K[" .. tostring(auxWord or 0) .. "]"
	elseif n == "COVERAGE" then
		return "coverage " .. tostring(E)
	elseif n == "CAPTURE" then
		return "CAPTURE type=" .. tostring(A) .. " src=" .. tostring(B)
	elseif n == "JUMPXEQKNIL" or n == "JUMPXEQKB" or n == "JUMPXEQKN" or n == "JUMPXEQKS" then
		return n .. " " .. reg(A) .. " " .. tostring(D) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "GETUDATAKS" or n == "SETUDATAKS" or n == "NAMECALLUDATA" then
		return n .. " " .. reg(A) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "NEWCLASSMEMBER" then
		return "NEWCLASSMEMBER " .. reg(A) .. " B=" .. tostring(B) .. " C=" .. reg(C) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "CALLFB" then
		return "CALLFB " .. reg(A) .. " B=" .. tostring(B) .. " C=" .. tostring(C) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	elseif n == "CMPPROTO" then
		return "CMPPROTO " .. reg(A) .. " jump=" .. tostring(D) .. " " .. tostring(decodeAux(insn, auxWord or 0, strings, constants) or "?")
	end
	return n
end
local function buildCFGFromProto(proto)
	local instructions = {}
	if not proto or type(proto.instructions) ~= "table" then
		return {}
	end
	for j, insnData in ipairs(proto.instructions) do
		local pc = j - 1
		instructions[pc] = {
			insn = insnData.insn,
			aux = insnData.aux,
			meta = insnData.meta,
			pc = pc,
			ssaVersions = insnData.ssaVersions,
			variable = insnData.variable,
			ssaVersion = insnData.ssaVersion,
			ssaReg = insnData.ssaReg,
		}
	end
	local instructionCount = #proto.instructions
	local leaders = {[0] = true}
	for pc = 0, instructionCount - 1 do
		local insnData = instructions[pc]
		if insnData then
			local insn = insnData.insn
			local n = insn.name
			local target
			if n == "JUMPX" then
				target = pc + (insn.E or 0)
			elseif n and n:sub(1, 4) == "JUMP" or n and n:sub(1, 4) == "FORG" or n and n:sub(1, 4) == "FORN" then
				target = pc + (insn.D or 0)
			end
			if target and target >= 0 and target < instructionCount then
				leaders[target] = true
			end
			if n and n:sub(1, 4) == "JUMP" or n and n:sub(1, 4) == "FORG" or n and n:sub(1, 4) == "FORN" or n == "RETURN" then
				local nextPc = pc + 1
				if instructions[nextPc] then
					leaders[nextPc] = true
				end
			end
		end
	end
	local blocks = {}
	local currentBlock = nil
	for pc = 0, instructionCount - 1 do
		if leaders[pc] then
			if currentBlock then
				currentBlock.endPc = pc - 1
				table_insert(blocks, currentBlock)
			end
			currentBlock = {
				startPc = pc,
				endPc = pc,
				instructions = {},
				successors = {},
				predecessors = {},
			}
		end
		if currentBlock and instructions[pc] then
			table_insert(currentBlock.instructions, instructions[pc])
			currentBlock.endPc = pc
		end
	end
	if currentBlock then
		table_insert(blocks, currentBlock)
	end
	local pcToBlock = {}
	for _, block in ipairs(blocks) do
		for blockPc = block.startPc, block.endPc do
			pcToBlock[blockPc] = block
		end
	end
	local function findTargetBlock(targetPc)
		return pcToBlock[targetPc]
	end
	local function addEdge(fromBlock, toBlock)
		if toBlock then
			table_insert(fromBlock.successors, toBlock)
			table_insert(toBlock.predecessors, fromBlock)
		end
	end
	for _, block in ipairs(blocks) do
		local lastInsn = block.instructions[#block.instructions]
		if lastInsn then
			local insn = lastInsn.insn
			local n = insn.name
			local target
			if n == "JUMPX" then
				target = lastInsn.pc + (insn.E or 0)
				addEdge(block, findTargetBlock(target))
			elseif n == "JUMP" or n == "JUMPBACK" then
				target = lastInsn.pc + (insn.D or 0)
				addEdge(block, findTargetBlock(target))
			elseif n == "JUMPIF" or n == "JUMPIFNOT" then
				target = lastInsn.pc + (insn.D or 0)
				addEdge(block, findTargetBlock(target))
				addEdge(block, findTargetBlock(lastInsn.pc + 1))
			elseif n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" or n == "JUMPIFLE" or n == "JUMPIFLT" or n == "JUMPIFNOTLE" or n == "JUMPIFNOTLT" then
				target = lastInsn.pc + (insn.D or 0)
				addEdge(block, findTargetBlock(target))
				addEdge(block, findTargetBlock(lastInsn.pc + 1))
			elseif n == "JUMPXEQKNIL" or n == "JUMPXEQKB" or n == "JUMPXEQKN" or n == "JUMPXEQKS" then
				target = lastInsn.pc + (insn.D or 0)
				addEdge(block, findTargetBlock(target))
				addEdge(block, findTargetBlock(lastInsn.pc + 1))
			elseif n == "RETURN" then
			elseif n and n:sub(1, 4) == "FORG" or n and n:sub(1, 4) == "FORN" then
				target = lastInsn.pc + (insn.D or 0)
				addEdge(block, findTargetBlock(target))
				addEdge(block, findTargetBlock(lastInsn.pc + 1))
			else
				addEdge(block, findTargetBlock(lastInsn.pc + 1))
			end
		end
	end
	return blocks
end
local copyTable
local tableEqual
local function computeDominators(blocks)
	local dominators = {}
	for i, block in ipairs(blocks) do
		dominators[block] = {}
		for j, b in ipairs(blocks) do
			dominators[block][b] = false
		end
		dominators[block][block] = true
	end
	local changed = true
	while changed do
		changed = false
		for i, block in ipairs(blocks) do
			if i % 64 == 0 then pace() end
			if i == 1 then
				local newDom = {}
				newDom[block] = true
				for j, b in ipairs(blocks) do
					if b ~= block then
						newDom[b] = false
					end
				end
				if not tableEqual(dominators[block], newDom) then
					dominators[block] = newDom
					changed = true
				end
			else
				local predDom = nil
				for _, pred in ipairs(block.predecessors) do
					if not predDom then
						predDom = copyTable(dominators[pred])
					else
						for b, _ in pairs(predDom) do
							if not dominators[pred][b] then
								predDom[b] = nil
							end
						end
					end
				end
				if predDom then
					predDom[block] = true
					if not tableEqual(dominators[block], predDom) then
						dominators[block] = predDom
						changed = true
					end
				end
			end
		end
	end
	return dominators
end
local function computeImmediateDominators(blocks, dominators)
	local idom, domCount = {}, {}
	for _, block in ipairs(blocks) do
		local c = 0
		for _, isDom in pairs(dominators[block]) do if isDom then c += 1 end end
		domCount[block] = c
	end
	for i, block in ipairs(blocks) do
		if i % 64 == 0 then pace() end
		if i ~= 1 then
			local best, bestCount = nil, -1
			for candidate, isDom in pairs(dominators[block]) do
				if isDom and candidate ~= block and domCount[candidate] > bestCount then
					best, bestCount = candidate, domCount[candidate]
				end
			end
			idom[block] = best
		end
	end
	return idom
end
local function computeDominanceFrontier(blocks, idom)
	local frontier = {}
	for i, block in ipairs(blocks) do
		frontier[block] = {}
	end
	for i, block in ipairs(blocks) do
		if #block.predecessors >= 2 then
			for _, pred in ipairs(block.predecessors) do
				local runner = pred
				while runner ~= idom[block] do
					frontier[runner][block] = true
					runner = idom[runner]
					if not runner then break end
				end
			end
		end
	end
	return frontier
end
local function findBackEdges(blocks, idom)
	local backEdges = {}
	for _, block in ipairs(blocks) do
		for _, succ in ipairs(block.successors) do
			if idom[block] == succ then
				table_insert(backEdges, {from = block, to = succ})
			end
		end
	end
	return backEdges
end
copyTable = function(t)
	local result = {}
	for k, v in pairs(t) do
		result[k] = v
	end
	return result
end
tableEqual = function(t1, t2)
	for k, v in pairs(t1) do
		if t2[k] ~= v then return false end
	end
	for k, v in pairs(t2) do
		if t1[k] ~= v then return false end
	end
	return true
end
local generateCode
local disassemble
local function getDebugNameForReg(proto, reg, pc)
    if not proto.locals then
        return nil
    end
    for _, localInfo in ipairs(proto.locals) do
        if localInfo.register == reg and localInfo.name and pc >= localInfo.startPc and pc <= localInfo.endPc then
            return localInfo.name
        end
    end
    return nil
end
local function buildParamList(childProto, decoded)
	local params = {}
	local paramCount = childProto.parameterCount or 0
	for i = 0, paramCount - 1 do
		local name = getDebugNameForReg(childProto, i, 0)
		local paramName = name or ("p" .. tostring(i + 1))
		params[#params + 1] = paramName
	end
	if childProto.isVararg then
		params[#params + 1] = "..."
	end
	return table_concat(params, ", ")
end
local decompileProtoBody
local function structureBlock(block, blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
		if not block then
			return "-- structureBlock: block is nil"
		end
		pendingSelfCalls = pendingSelfCalls or {}
		local regValues = {}
		local regContents = {}
		if visited[block] then
			return ""
		end
		visited[block] = true
		local lines = {}
		local indentStr = string_rep("  ", indent)
	local currentSSAVersions = {}
	local function getReg(r, insnSSAVersions)
		if regValues[r] and type(regValues[r]) == "string" then
			return regValues[r]
		end
		
		if insnSSAVersions and insnSSAVersions[r] then
			local sourceSSAVersion = insnSSAVersions[r]
			if ssaVariables then
				local varKey = r .. "_" .. sourceSSAVersion
				if ssaVariables[varKey] then
					local varName = ssaVariables[varKey].name
					if not regValues[r] then
						regValues[r] = varName
					end
					if not regValues[varName] then
						regValues[varName] = true
					end
					return varName
				end
			end
		end
		
		if ssaVariables then
			local targetSSAVersion = currentSSAVersions[r]
			if targetSSAVersion then
				local varKey = r .. "_" .. targetSSAVersion
				if ssaVariables[varKey] then
					local varName = ssaVariables[varKey].name
					if not regValues[r] then
						regValues[r] = varName
					end
					if not regValues[varName] then
						regValues[varName] = true
					end
					return varName
				end
			end
		end
		
		if not regNames[r] then
			regNames[r] = "r" .. tostring(r)
		end
		if not regValues[r] then
			regValues[r] = true
			regValues[regNames[r]] = true
		end
		return regNames[r]
	end
	local function getRegContent(r)
		if regContents[r] and type(regContents[r]) == "string" then
			return regContents[r]
		end
		return getReg(r)
	end
	local function getUpvalName(upvalIndex)
		if upvalueMapping and upvalueMapping[upvalIndex] then
			return upvalueMapping[upvalIndex]
		end
		local upvalName = proto and proto.upvalues and proto.upvalues[upvalIndex + 1] and proto.upvalues[upvalIndex + 1].name
		if upvalName then
			return upvalName
		end
		return ("_upval" .. tostring(upvalIndex))
	end
	local function stringAt(strings, idx)
		if idx == nil then
			return nil
		end
		return strings[idx + 1]
	end
	local loopInfo = nil
	for _, edge in ipairs(backEdges) do
		if edge.to == block then
			loopInfo = {header = block, latching = edge.from}
			break
		end
	end
	local lastInsn = block.instructions[#block.instructions]
	local isConditional = lastInsn and lastInsn.insn.name and (lastInsn.insn.name == "JUMPIF" or lastInsn.insn.name == "JUMPIFNOT" or
		lastInsn.insn.name:sub(1, 6) == "JUMPIF" or lastInsn.insn.name:sub(1, 6) == "JUMPX")
	local skipNext = {}
	for idx, insnData in ipairs(block.instructions) do
		if skipNext[idx] then
			continue
		end
		local insn = insnData.insn
		local n = insn.name
		if n == "NEWCLOSURE" then
			local A = insn.A or 0
			local D = insn.D
			local directAssign = insnData.directTableAssign
			local captures = {}
			local captureParams = {}
			local captureCount = 0
			local nextIdx = idx + 1
			while nextIdx <= #block.instructions and captureCount < 255 do
				local nextInsn = block.instructions[nextIdx].insn
				if nextInsn.name == "CAPTURE" then
					local captType = nextInsn.A or 0
					local src = nextInsn.B or 0
					local typeStr = ""
					local paramName = nil
					if captType == 0 then 
						typeStr = "VAL"
						paramName = getReg(src, nextInsnData and nextInsnData.ssaVersions)
					elseif captType == 1 then 
						typeStr = "REF"
						paramName = getReg(src, nextInsnData and nextInsnData.ssaVersions)
					elseif captType == 2 then 
						typeStr = "UPVAL"
						local upvalName = proto and proto.upvalues and proto.upvalues[src + 1] and proto.upvalues[src + 1].name
						paramName = upvalName or ("_upval" .. tostring(src))
					elseif captType == 3 then 
						typeStr = "UPREF"
						local upvalName = proto and proto.upvalues and proto.upvalues[src + 1] and proto.upvalues[src + 1].name
						paramName = upvalName or ("_upval" .. tostring(src))
					end
					captures[#captures + 1] = typeStr .. "(" .. (paramName or getReg(src, nextInsnData and nextInsnData.ssaVersions)) .. ")"
					if paramName then
						captureParams[#captureParams + 1] = paramName
					end
					skipNext[nextIdx] = true
					captureCount = captureCount + 1
					nextIdx = nextIdx + 1
				else
					break
				end
			end
			local captureStr = ""
			if #captures > 0 then
				
			end
			local childId = proto.children and proto.children[D + 1]
			local childProto = decoded and decoded.protos and childId ~= nil and decoded.protos[childId + 1]
			
			
			local upvalueMapping = {}
			local function buildParamListWithCaptures(childProto)
				if not childProto then
					return ""
				end
				local params = {}
				
				
				for i, param in ipairs(captureParams) do
					params[#params + 1] = param
					
					upvalueMapping[i - 1] = param
				end
				
				for i = 0, (childProto.parameterCount or 0) - 1 do
					local paramName = getDebugNameForReg(childProto, i, 0) or ("p" .. tostring(i + 1))
					params[#params + 1] = paramName
				end
				return table_concat(params, ", ")
			end
			
			if directAssign then
				local tableReg = directAssign.tableReg
				local field = resolveConstString(proto and proto.constants, directAssign.field)
				if childProto then
					local paramList = buildParamListWithCaptures(childProto)
					if field and isValidIdentifier(field) then
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "." .. field .. " = function(" .. paramList .. ")" .. captureStr)
					else
						local key = field and string_format("%q", field) or ("K[" .. tostring(directAssign.field) .. "]")
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "[" .. key .. "] = function(" .. paramList .. ")" .. captureStr)
					end
					local bodyCode = decompileProtoBody(childProto, decoded, indent + 1, upvalueMapping)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
					table_insert(lines, indentStr .. "end")
				else
					if field and isValidIdentifier(field) then
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "." .. field .. " = function() -- proto=" .. tostring(D) .. captureStr .. " end")
					else
						local key = field and string_format("%q", field) or ("K[" .. tostring(directAssign.field) .. "]")
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "[" .. key .. "] = function() -- proto=" .. tostring(D) .. captureStr .. " end")
					end
				end
			else
				local declPrefix = regValues[A] and "" or "local "
				regValues[A] = true
				regContents[A] = nil
				if childProto then
					local paramList = buildParamListWithCaptures(childProto)
					local header = declPrefix .. getReg(A, insnData.ssaVersions) .. " = function(" .. paramList .. ")" .. captureStr
					table_insert(lines, indentStr .. header)
					local bodyCode = decompileProtoBody(childProto, decoded, indent + 1, upvalueMapping)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
					table_insert(lines, indentStr .. "end")
				else
					local code = declPrefix .. getReg(A, insnData.ssaVersions) .. " = function() -- proto=" .. tostring(D) .. captureStr .. " end"
					table_insert(lines, indentStr .. code)
				end
			end
		elseif n == "DUPCLOSURE" then
			local A = insn.A or 0
			local D = insn.D
			local directAssign = insnData.directTableAssign
			local childProto = nil
			local constEntry = proto.constants and proto.constants[D + 1]
			local closureIdx = constEntry and constEntry.type == "closure" and constEntry.value
			if closureIdx ~= nil then
				childProto = decoded and decoded.protos and decoded.protos[closureIdx + 1]
			end
			if not childProto then
				childProto = decoded and decoded.protos and decoded.protos[D + 1]
			end
			
			
			local upvalueMapping = {}
			if childProto and childProto.upvalues then
				for i, upval in ipairs(childProto.upvalues) do
					
					if upval.name then
						upvalueMapping[i - 1] = upval.name
					else
						
						local parentUpval = proto and proto.upvalues and proto.upvalues[i]
						if parentUpval and parentUpval.name then
							upvalueMapping[i - 1] = parentUpval.name
						else
							upvalueMapping[i - 1] = "_upval" .. tostring(i - 1)
						end
					end
				end
			end
			
			if directAssign then
				local tableReg = directAssign.tableReg
				local field = resolveConstString(proto and proto.constants, directAssign.field)
				if childProto then
					local paramList = buildParamList(childProto, decoded)
					if field and isValidIdentifier(field) then
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "." .. field .. " = function(" .. paramList .. ")")
					else
						local key = field and string_format("%q", field) or ("K[" .. tostring(directAssign.field) .. "]")
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "[" .. key .. "] = function(" .. paramList .. ")")
					end
					local bodyCode = decompileProtoBody(childProto, decoded, indent + 1, upvalueMapping)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
					table_insert(lines, indentStr .. "end")
				else
					local protoInfo = "proto=" .. tostring(D)
					if closureIdx ~= nil then
						protoInfo = protoInfo .. " (closureIdx=" .. tostring(closureIdx) .. ")"
					end
					if field and isValidIdentifier(field) then
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "." .. field .. " = function() -- " .. protoInfo .. " end")
					else
						local key = field and string_format("%q", field) or ("K[" .. tostring(directAssign.field) .. "]")
						table_insert(lines, indentStr .. getReg(tableReg, insnData.ssaVersions) .. "[" .. key .. "] = function() -- " .. protoInfo .. " end")
					end
				end
			else
				local declPrefix = regValues[A] and "" or "local "
				regValues[A] = true
				regContents[A] = nil
				if childProto then
					local paramList = buildParamList(childProto, decoded)
					table_insert(lines, indentStr .. declPrefix .. getReg(A, insnData.ssaVersions) .. " = function(" .. paramList .. ")")
					local bodyCode = decompileProtoBody(childProto, decoded, indent + 1, upvalueMapping)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
					table_insert(lines, indentStr .. "end")
				else
					local protoInfo = "proto=" .. tostring(D)
					if closureIdx ~= nil then
						protoInfo = protoInfo .. " (closureIdx=" .. tostring(closureIdx) .. ")"
					end
					table_insert(lines, indentStr .. declPrefix .. getReg(A, insnData.ssaVersions) .. " = function() -- " .. protoInfo .. " end")
				end
			end
		else
			if insnData.ssaVersion and insnData.ssaReg then
				currentSSAVersions[insnData.ssaReg] = insnData.ssaVersion
			end
			local code = generateCode(insnData.insn, insnData, strings, regValues, trackedValues, proto, regNames, regContents, upvalueMapping, block, ssaVariables, pendingSelfCalls)
			if code then
				table_insert(lines, indentStr .. code)
			end
		end
		continue
	end
	if loopInfo then
		local firstInsn = block.instructions[1] and block.instructions[1].insn
		local isNumericFor = firstInsn and firstInsn.name == "FORNPREP"
		if isNumericFor then
			local A = firstInsn.A or 0
			local loopVar = getReg(A + 3, block.instructions[1] and block.instructions[1].ssaVersions)
			local start = getReg(A, block.instructions[1] and block.instructions[1].ssaVersions)
			local limit = getReg(A + 1, block.instructions[1] and block.instructions[1].ssaVersions)
			local step = getReg(A + 2, block.instructions[1] and block.instructions[1].ssaVersions)
			table_insert(lines, indentStr .. "for " .. loopVar .. " = " .. start .. ", " .. limit .. ", " .. step .. " do")
			local bodyBlocks = {}
			for _, succ in ipairs(block.successors) do
				if succ ~= loopInfo.latching then
					table_insert(bodyBlocks, succ)
				end
			end
			visited[loopInfo.latching] = true
			for _, bodyBlock in ipairs(bodyBlocks) do
				if not visited[bodyBlock] then
					local bodyCode = structureBlock(bodyBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
				end
			end
			table_insert(lines, indentStr .. "end")
			return table_concat(lines, "\n")
		end
		local isGenericFor = firstInsn.name == "FORGPREP" or firstInsn.name == "FORGPREP_INEXT" or firstInsn.name == "FORGPREP_NEXT"
		if isGenericFor then
			local A = firstInsn.A or 0
			local loopVars = {}
			for i = 3, 7 do
				if regValues[A + i] or i == 3 then
					loopVars[#loopVars + 1] = getReg(A + i, block.instructions[1] and block.instructions[1].ssaVersions)
				end
			end
			
			for i = 0, 2 do
				if not regValues[A + i] then
					regValues[A + i] = true
				end
			end
			
			local regTableLiterals = {}
			for _, insnData in ipairs(block.instructions) do
				local insn = insnData.insn
				if insn.name == "DUPTABLE" then
					local constEntry = proto and proto.constants and proto.constants[insn.D + 1]
					if constEntry and (constEntry.type == "table+k" or constEntry.type == "table") then
						local items = {}
						if constEntry.type == "table+k" then
							for _, pair in ipairs(constEntry.value) do
								local key = pair.key and pair.key.value
								local val = pair.value and pair.value.value
								if key and val then
									if type(key) == "string" and isValidIdentifier(key) then
										items[#items + 1] = key .. " = " .. formatValue(val)
									else
										items[#items + 1] = "[" .. formatValue(key) .. "] = " .. formatValue(val)
									end
								end
							end
						elseif constEntry.type == "table" then
							for _, val in ipairs(constEntry.value) do
								items[#items + 1] = formatValue(val)
							end
						end
						if #items > 0 then
							regTableLiterals[insn.A] = "{" .. table_concat(items, ", ") .. "}"
						end
					end
				elseif insn.name == "NEWTABLE" then
					regTableLiterals[insn.A] = "{}"
				elseif insn.name == "SETLIST" then
					local targetReg = insn.A
					local sourceReg = insn.B
					local count = insn.C
					if count > 0 then
						count = count - 1
					end
					local items = {}
					for i = 0, count - 1 do
						local valReg = sourceReg + i
						local valStr = nil
						for _, insnData2 in ipairs(block.instructions) do
							local insn2 = insnData2.insn
							if insn2.A == valReg then
								if insn2.name == "LOADK" then
									local s = resolveConstString(proto and proto.constants, insn2.D)
									if s then
										valStr = '"' .. s .. '"'
										break
									end
								elseif insn2.name == "LOADN" then
									valStr = tostring(insn2.D)
									break
								elseif insn2.name == "LOADB" then
									valStr = insn2.B == 1 and "true" or "false"
									break
								end
							end
						end
						if not valStr then
							valStr = getReg(valReg, insnData.ssaVersions)
						end
						if valStr and valStr ~= "" then
							items[#items + 1] = valStr
						end
					end
					if #items > 0 then
						regTableLiterals[targetReg] = "{" .. table_concat(items, ", ") .. "}"
					end
				elseif insn.name == "MOVE" then
					if regTableLiterals[insn.B] then
						regTableLiterals[insn.A] = regTableLiterals[insn.B]
					end
				end
			end
			
			local function getIteratorLiteral(reg)
				return regTableLiterals[reg]
			end
			
			local iterFunc = getIteratorLiteral(A) or getReg(A, block.instructions[1] and block.instructions[1].ssaVersions)
			local iterState = getIteratorLiteral(A + 1) or getReg(A + 1, block.instructions[1] and block.instructions[1].ssaVersions)
			local iterConst = getIteratorLiteral(A + 2) or getReg(A + 2, block.instructions[1] and block.instructions[1].ssaVersions)
			
			for i = 3, 7 do
				if regValues[A + i] or i == 3 then
					if not regValues[A + i] then
						regValues[A + i] = true
					end
				end
			end
			
			local iterExpr
			local tableLiteral = getIteratorLiteral(A + 1)
			
			if tableLiteral then
				local isStandardIterator = false
				if iterFunc == "next" or iterFunc == "pairs" then
					isStandardIterator = true
				else
					for _, insnData in ipairs(block.instructions) do
						local insn = insnData.insn
						if insn.A == A then
							if insn.name == "LOADK" then
								local s = resolveConstString(proto and proto.constants, insn.D)
								if s == "next" or s == "pairs" then
									isStandardIterator = true
									break
								end
							elseif insn.name == "GETIMPORT" then
								local aux = insnData.aux or 0
								local constEntry = proto and proto.constants and proto.constants[insn.D + 1]
								if constEntry and constEntry.type == "import" then
									local importPath = constEntry.value
									if importPath and (importPath:match("next") or importPath:match("pairs")) then
										isStandardIterator = true
										break
									end
								end
							end
						end
					end
				end
				
				if isStandardIterator then
					iterExpr = tableLiteral
				else
					iterExpr = iterFunc .. ", " .. iterState .. ", " .. iterConst
				end
			else
				local stateIsNil = iterState == "nil" or (not regContents[A + 1] and not regTableLiterals[A + 1])
				local constIsNil = iterConst == "nil" or (not regContents[A + 2] and not regTableLiterals[A + 2])
				
				if stateIsNil and constIsNil then
					iterExpr = iterFunc
				elseif constIsNil then
					iterExpr = iterFunc .. ", " .. iterState
				else
					iterExpr = iterFunc .. ", " .. iterState .. ", " .. iterConst
				end
			end
			
			table_insert(lines, indentStr .. "for " .. table_concat(loopVars, ", ") .. " in " .. iterExpr .. " do")
			visited[loopInfo.latching] = true
			local bodyBlocks = {}
			for _, succ in ipairs(block.successors) do
				if succ ~= loopInfo.latching then
					table_insert(bodyBlocks, succ)
				end
			end
			for _, bodyBlock in ipairs(bodyBlocks) do
				if not visited[bodyBlock] then
					local bodyCode = structureBlock(bodyBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
				end
			end
			table_insert(lines, indentStr .. "end")
			return table_concat(lines, "\n")
		end
		local latchingInsn = loopInfo.latching.instructions[#loopInfo.latching.instructions]
		local isWhile = latchingInsn and (latchingInsn.insn.name == "JUMPIF" or latchingInsn.insn.name == "JUMPIFNOT")
		
		
		local loopType = nil
		for _, insnData in ipairs(block.instructions) do
			if insnData.loopType then
				loopType = insnData.loopType
				break
			end
		end
		
		if loopType == "numeric_for" then
			
			local loopVar = getReg(A, block.instructions[1] and block.instructions[1].ssaVersions)
			local start = getReg(A + 1, block.instructions[1] and block.instructions[1].ssaVersions)
			local limit = getReg(A + 2, block.instructions[1] and block.instructions[1].ssaVersions)
			local step = getReg(A + 3, block.instructions[1] and block.instructions[1].ssaVersions)
			
			local forExpr = start .. ", " .. limit
			if step and step ~= "1" then
				forExpr = forExpr .. ", " .. step
			end
			
			table_insert(lines, indentStr .. "for " .. loopVar .. " = " .. forExpr .. " do")
			visited[loopInfo.latching] = true
			local bodyBlocks = {}
			for _, succ in ipairs(block.successors) do
				if succ ~= loopInfo.latching then
					table_insert(bodyBlocks, succ)
				end
			end
			for _, bodyBlock in ipairs(bodyBlocks) do
				if not visited[bodyBlock] then
					local bodyCode = structureBlock(bodyBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
				end
			end
			table_insert(lines, indentStr .. "end")
			return table_concat(lines, "\n")
		elseif isWhile then
			local condReg = getReg(latchingInsn.insn.A, latchingInsn and latchingInsn.ssaVersions)
			local isNot = latchingInsn.insn.name == "JUMPIFNOT"
			local condition = isNot and ("not " .. condReg) or condReg
			table_insert(lines, indentStr .. "while " .. condition .. " do")
			visited[loopInfo.latching] = true
			local bodyBlocks = {}
			for _, succ in ipairs(block.successors) do
				if succ ~= loopInfo.latching then
					table_insert(bodyBlocks, succ)
				end
			end
			for _, bodyBlock in ipairs(bodyBlocks) do
				if not visited[bodyBlock] then
					local bodyCode = structureBlock(bodyBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
				end
			end
			table_insert(lines, indentStr .. "end")
			return table_concat(lines, "\n")
		else
			table_insert(lines, indentStr .. "repeat")
			visited[loopInfo.latching] = true
			local bodyBlocks = {}
			for _, succ in ipairs(block.successors) do
				if succ ~= loopInfo.latching then
					table_insert(bodyBlocks, succ)
				end
			end
			for _, bodyBlock in ipairs(bodyBlocks) do
				if not visited[bodyBlock] then
					visited[bodyBlock] = true
					local bodyCode = structureBlock(bodyBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if bodyCode ~= "" then
						table_insert(lines, bodyCode)
					end
				end
			end
			local condReg = getReg(latchingInsn.insn.A, latchingInsn and latchingInsn.ssaVersions)
			local isNot = latchingInsn.insn.name == "JUMPIFNOT"
			local condition = isNot and ("not " .. condReg) or condReg
			table_insert(lines, indentStr .. "until " .. condition)
			return table_concat(lines, "\n")
		end
	end
	if isConditional and #block.successors == 2 then
		local thenBlock = block.successors[1]
		local elseBlock = block.successors[2]
		local condReg = nil
		local condition = nil
		
		
		local isSwitch = false
		local switchReg = nil
		for _, insnData in ipairs(block.instructions) do
			if insnData.isSwitchCase then
				isSwitch = true
				switchReg = insnData.switchReg
				break
			end
		end
		
		if isSwitch and switchReg then
			
			local switchVar = getReg(switchReg, lastInsnData and lastInsnData.ssaVersions)
			table_insert(lines, indentStr .. "if " .. switchVar .. " == " .. getReg(lastInsn.insn.A, lastInsnData and lastInsnData.ssaVersions) .. " then")
			visited[thenBlock] = true
			local thenCode = structureBlock(thenBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
			if thenCode ~= "" then
				table_insert(lines, thenCode)
			end
			table_insert(lines, indentStr .. "end")
			
			
			if not visited[elseBlock] then
				local elseCode = structureBlock(elseBlock, blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
				if elseCode and elseCode ~= "" then
					table_insert(lines, elseCode)
				end
			end
			return table_concat(lines, "\n")
		end
		
		if lastInsn.insn.name == "JUMPIF" or lastInsn.insn.name == "JUMPIFNOT" then
			condReg = getReg(lastInsn.insn.A, lastInsnData and lastInsnData.ssaVersions)
			local isNot = lastInsn.insn.name == "JUMPIFNOT"
			condition = isNot and ("not " .. condReg) or condReg
		elseif lastInsn.insn.name and lastInsn.insn.name:sub(1, 6) == "JUMPIF" then
			local n = lastInsn.insn.name
			local A = lastInsn.insn.A or 0
			local aux = lastInsnData and lastInsnData.aux or 0
			local reg1 = getReg(A, lastInsnData and lastInsnData.ssaVersions)
			local reg2 = getReg(aux, lastInsnData and lastInsnData.ssaVersions)
			if n == "JUMPIFEQ" then
				condition = reg1 .. " == " .. reg2
			elseif n == "JUMPIFNOTEQ" then
				condition = reg1 .. " ~= " .. reg2
			elseif n == "JUMPIFLE" then
				condition = reg1 .. " <= " .. reg2
			elseif n == "JUMPIFLT" then
				condition = reg1 .. " < " .. reg2
			elseif n == "JUMPIFNOTLE" then
				condition = reg1 .. " > " .. reg2
			elseif n == "JUMPIFNOTLT" then
				condition = reg1 .. " >= " .. reg2
			end
		end
		if condition then
			local ternaryReg = nil
			local thenValue = nil
			local elseValue = nil
			if #thenBlock.instructions == 1 then
				local thenInsn = thenBlock.instructions[1].insn
				if thenInsn.name == "MOVE" or thenInsn.name == "LOADK" or thenInsn.name == "LOADN" or thenInsn.name == "LOADB" then
					ternaryReg = thenInsn.A
					if thenInsn.name == "MOVE" then
						thenValue = getReg(thenInsn.B, thenBlock.instructions[1] and thenBlock.instructions[1].ssaVersions)
					elseif thenInsn.name == "LOADK" then
						local s = resolveConstString(proto and proto.constants, thenInsn.D)
						thenValue = s and string_format("%q", s) or ("K[" .. tostring(thenInsn.D) .. "]")
					elseif thenInsn.name == "LOADN" then
						thenValue = tostring(thenInsn.D)
					elseif thenInsn.name == "LOADB" then
						thenValue = (thenInsn.B ~= 0) and "true" or "false"
					end
				end
			end
			if ternaryReg and #elseBlock.instructions == 1 then
				local elseInsn = elseBlock.instructions[1].insn
				if elseInsn.A == ternaryReg and (elseInsn.name == "MOVE" or elseInsn.name == "LOADK" or elseInsn.name == "LOADN" or elseInsn.name == "LOADB") then
					if elseInsn.name == "MOVE" then
						elseValue = getReg(elseInsn.B, elseBlock.instructions[1] and elseBlock.instructions[1].ssaVersions)
					elseif elseInsn.name == "LOADK" then
						local s = resolveConstString(proto and proto.constants, elseInsn.D)
						elseValue = s and string_format("%q", s) or ("K[" .. tostring(elseInsn.D) .. "]")
					elseif elseInsn.name == "LOADN" then
						elseValue = tostring(elseInsn.D)
					elseif elseInsn.name == "LOADB" then
						elseValue = (elseInsn.B ~= 0) and "true" or "false"
					end
				end
			end
			if ternaryReg and thenValue and elseValue then
				local prefix = ""
				if not regValues[ternaryReg] then
					prefix = "local "
					regValues[ternaryReg] = true
				end
				table_insert(lines, indentStr .. prefix .. getReg(ternaryReg) .. " = " .. condition .. " and " .. thenValue .. " or " .. elseValue)
				visited[thenBlock] = true
				visited[elseBlock] = true
				if #thenBlock.successors == 1 and not visited[thenBlock.successors[1]] then
					local succCode = structureBlock(thenBlock.successors[1], blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
					if succCode ~= "" then
						table_insert(lines, succCode)
					end
				end
				return table_concat(lines, "\n")
			end
		end
		
		local thenCode = structureBlock(thenBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
		local elseCode = structureBlock(elseBlock, blocks, idom, frontier, backEdges, visited, indent + 1, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
		
		table_insert(lines, indentStr .. "if " .. condition .. " then")
		if thenCode ~= "" then
			table_insert(lines, thenCode)
		elseif thenCode == "" then
			
			table_insert(lines, indentStr .. "  -- empty then body")
		end
		local hasElse = false
		local commonSuccessor = nil
		for _, succ in ipairs(thenBlock.successors) do
			if succ == elseBlock then
				hasElse = true
			else
				commonSuccessor = succ
			end
		end
		if hasElse then
			table_insert(lines, indentStr .. "else")
			if elseCode ~= "" then
				table_insert(lines, elseCode)
			elseif elseCode == "" then
				table_insert(lines, indentStr .. "  -- empty else body")
			end
		end
		table_insert(lines, indentStr .. "end")
		
		
		if commonSuccessor and not visited[commonSuccessor] then
			local succCode = structureBlock(commonSuccessor, blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
			if succCode and succCode ~= "" then
				table_insert(lines, succCode)
			end
		elseif not commonSuccessor then
			
			for _, thenSucc in ipairs(thenBlock.successors) do
				if thenSucc ~= elseBlock then
					for _, elseSucc in ipairs(elseBlock.successors) do
						if thenSucc == elseSucc and not visited[thenSucc] then
							local succCode = structureBlock(thenSucc, blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
							if succCode and succCode ~= "" then
								table_insert(lines, succCode)
							end
							break
						end
					end
				end
			end
		end
		
		return table_concat(lines, "\n")
	end
	if #block.successors == 1 and not visited[block.successors[1]] then
		local succCode = structureBlock(block.successors[1], blocks, idom, frontier, backEdges, visited, indent, trackedValues, strings, proto, regNames, decoded, upvalueMapping, ssaVariables, pendingSelfCalls)
		if succCode and succCode ~= "" then
			table_insert(lines, succCode)
		elseif succCode == nil then
			table_insert(lines, "-- recursive structureBlock returned nil")
		end
	end
	local result = table_concat(lines, "\n")
	if not result then
		return "-- table_concat returned nil (lines count: " .. tostring(#lines) .. ")"
	end
	return result or ""
end
local function filterTrivialInstructions(blocks)
    for _, block in ipairs(blocks) do
        local newInstructions = {}
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local n = insn.name
            local keep = true
            if n == "NOP" or n == "BREAK" or n == "NATIVECALL" then
                keep = false
            end
            if keep then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function applyPatternMatching(blocks, strings, constants)
    if not strings then
        return blocks
    end
    for _, block in ipairs(blocks) do
        local newInstructions = {}
        local i = 1
        while i <= #block.instructions do
            local insnData = block.instructions[i]
            if not insnData or not insnData.insn then
                i = i + 1
                continue
            end
            local insn = insnData.insn
            local n = insn.name
            if n == "DUPTABLE" then
                local A = insn.A or 0
                local tableStartIdx = i
                local setListCount = 0
                local setTableKSCount = 0
                local j = i + 1
                while j <= #block.instructions do
                    local nextInsn = block.instructions[j].insn
                    if nextInsn.name == "SETLIST" and nextInsn.A == A then
                        setListCount = setListCount + 1
                        j = j + 1
                    elseif nextInsn.name == "SETTABLEKS" and nextInsn.B == A then
                        setTableKSCount = setTableKSCount + 1
                        j = j + 1
                    else
                        break
                    end
                end
                if setListCount > 0 or setTableKSCount > 0 then
                    local values = {}
                    local fields = {}
                    for k = 1, setListCount do
                        local setInsn = block.instructions[i + k].insn
                        local aux = block.instructions[i + k].aux or 0
                        local C = setInsn.C or 0
                        local B = setInsn.B or 0
                        for v = 0, C - 2 do
                            values[#values + 1] = B + v
                        end
                    end
                    for k = 1, setTableKSCount do
                        local setKSInsn = block.instructions[i + setListCount + k]
                        if setKSInsn and setKSInsn.insn then
                            local field = resolveConstString(constants, setKSInsn.aux)
                            local valueReg = setKSInsn.insn.A
                            if field and valueReg then
                                fields[#fields + 1] = {key = field, valueReg = valueReg}
                            end
                        end
                    end
                    local combinedInsn = {
                        insn = {
                            name = "TABLELITERAL",
                            A = A,
                            values = values,
                            fields = fields,
                        },
                        aux = insnData.aux,
                        meta = insnData.meta,
                        pc = insnData.pc,
                        ssaVersions = insnData.ssaVersions,
                        variable = insnData.variable,
                        ssaVersion = insnData.ssaVersion,
                        ssaReg = insnData.ssaReg,
                    }
                    table.insert(newInstructions, combinedInsn)
                    i = i + 1 + setListCount + setTableKSCount
                    continue
                end
                table.insert(newInstructions, insnData)
                i = i + 1
            elseif n == "GETIMPORT" then
                if insnData.consumedByInlining then
                    i = i + 1
                    continue
                end
                local importPath = decodeAux(insn, insnData.aux, strings, constants)
                insnData.importPath = importPath
                table.insert(newInstructions, insnData)
                i = i + 1
            elseif n == "GETTABLEKS" then
                local field = resolveConstString(constants, insnData.aux)
                local chainFields = {field}
                local chainBase = insnData.insn.B
                local chainStart = i
                local j = i + 1
                while j <= #block.instructions do
                    local nextInsnData = block.instructions[j]
                    if nextInsnData and nextInsnData.insn and nextInsnData.insn.name == "GETTABLEKS" then
                        if nextInsnData.insn.B == insnData.insn.A then
                            local nextField = resolveConstString(constants, nextInsnData.aux)
                            if nextField then
                                table.insert(chainFields, nextField)
                                insnData = nextInsnData
                                i = j
                                j = j + 1
                                continue
                            end
                        end
                    end
                    break
                end
                if #chainFields > 1 then
                    local collapsedInsn = {
                        insn = {
                            name = "PROPERTYCHAIN",
                            A = insnData.insn.A,
                            B = chainBase,
                            fields = chainFields,
                        },
                        aux = insnData.aux,
                        meta = insnData.meta,
                        pc = insnData.pc,
                        ssaVersions = insnData.ssaVersions,
                        variable = insnData.variable,
                        ssaVersion = insnData.ssaVersion,
                        ssaReg = insnData.ssaReg,
                    }
                    table.insert(newInstructions, collapsedInsn)
                else
                    table.insert(newInstructions, insnData)
                end
                i = i + 1
            elseif n == "NAMECALL" then
                local A = insn.A or 0
                local B = insn.B or 0
                local methodName = resolveConstString(constants, insnData.aux)
                if not methodName or methodName == "" or not isValidIdentifier(methodName) then
                    table.insert(newInstructions, insnData)
                    i = i + 1
                    continue
                end
                local objType = nil
                if insnData.trackedB and type(insnData.trackedB) == "string" then
                    local tracked = insnData.trackedB
                    if tracked and tracked:match("^[a-zA-Z_][a-zA-Z0-9_]*$") and builtinLibraries[tracked] then
                        objType = tracked
                    end
                end
                if objType and builtinLibraries[objType] then
                    if not libraryHasMethod(objType, methodName) then
                        table.insert(newInstructions, insnData)
                        i = i + 1
                        continue
                    end
                end
                local objSource = B
                local trackedObjValue = insnData.trackedB
                local searchIdx = #newInstructions
                local foundInNew = false
                while searchIdx >= 1 do
                    local prevInsnData = newInstructions[searchIdx]
                    if prevInsnData and prevInsnData.insn then
                        local prevInsn = prevInsnData.insn
                        if prevInsn.name == "GETIMPORT" and prevInsn.A == B then
                            local importPath = prevInsnData.importPath
                            if not importPath then
                                importPath = decodeAux(prevInsn, prevInsnData.aux, strings, proto and proto.constants)
                            end
                            if importPath and importPath ~= "" then
                                trackedObjValue = importPath
                            else
                                trackedObjValue = nil
                            end
                            foundInNew = true
                            break
                        elseif prevInsn.name == "MOVE" and prevInsn.A == B then
                            B = prevInsn.B or B
                            trackedObjValue = prevInsnData.trackedB
                        else
                            break
                        end
                    else
                        break
                    end
                    searchIdx = searchIdx - 1
                end
                if not foundInNew then
                    for originalSearchIdx = i - 1, 1, -1 do
                        local originalInsnData = block.instructions[originalSearchIdx]
                        if originalInsnData and originalInsnData.insn then
                            local originalInsn = originalInsnData.insn
                            if originalInsn.A == B then
                                if originalInsn.name == "GETIMPORT" then
                                    local importPath = originalInsnData.importPath
                                    if not importPath then
                                        importPath = decodeAux(originalInsn, originalInsnData.aux, strings, proto and proto.constants)
                                    end
                                    if importPath and importPath ~= "" then
                                        trackedObjValue = importPath
                                    else
                                        trackedObjValue = nil
                                    end
                                    break
                                elseif originalInsn.name == "MOVE" then
                                    B = originalInsn.B or B
                                else
                                    break
                                end
                            end
                        end
                    end
                end
                if i + 1 <= #block.instructions then
                    local nextInsnData = block.instructions[i + 1]
                    if nextInsnData and nextInsnData.insn then
                        local nextInsn = nextInsnData.insn
                        if nextInsn.name == "CALL" and nextInsn.A == A then
                            local callB = nextInsn.B or 0
                            local callC = nextInsn.C or 0
                            local args = {}
                            local inlineArgs = {}
                            if callB >= 2 then
                                for argIdx = 2, callB - 1 do
                                    local argReg = A + argIdx
                                    args[#args + 1] = argReg
                                    local searchIdx = #newInstructions
                                    while searchIdx >= 1 do
                                        local prevInsnData = newInstructions[searchIdx]
                                        if prevInsnData and prevInsnData.insn then
                                            local prevInsn = prevInsnData.insn
                                            if prevInsn.A == argReg then
                                                if prevInsn.name == "LOADK" and prevInsnData.constantValue ~= nil then
                                                    inlineArgs[#inlineArgs + 1] = {value = prevInsnData.constantValue, type = prevInsnData.constantType or "string"}
                                                    prevInsnData.consumedByInlining = true
                                                    break
                                                elseif prevInsn.name == "LOADN" then
                                                    inlineArgs[#inlineArgs + 1] = {value = prevInsn.D, type = "number"}
                                                    prevInsnData.consumedByInlining = true
                                                    break
                                                elseif prevInsn.name == "LOADB" then
                                                    inlineArgs[#inlineArgs + 1] = {value = (prevInsn.B ~= 0), type = "boolean"}
                                                    prevInsnData.consumedByInlining = true
                                                    break
                                                elseif prevInsn.name == "MOVE" then
                                                    argReg = prevInsn.B or argReg
                                                else
                                                    break
                                                end
                                            end
                                        end
                                        searchIdx = searchIdx - 1
                                    end
                                    if #inlineArgs < #args then
                                        inlineArgs[#inlineArgs + 1] = nil
                                    end
                                end
                            end
                            local originalObjSource = objSource
                            if A == originalObjSource then
                                local forceFound = false
                                for originalSearchIdx = i - 1, 1, -1 do
                                    local originalInsnData = block.instructions[originalSearchIdx]
                                    if originalInsnData and originalInsnData.insn then
                                        local originalInsn = originalInsnData.insn
                                        if (originalInsn.name == "GETIMPORT" or originalInsn.name == "LOADK") and originalInsn.A == originalObjSource then
                                            originalInsnData.consumedByInlining = true
                                            forceFound = true
                                            break
                                        end
                                    end
                                end
                            end
                            local searchIdx = #newInstructions
                            local found = false
                            while searchIdx >= 1 and not found do
                                local prevInsnData = newInstructions[searchIdx]
                                if prevInsnData and prevInsnData.insn then
                                    local prevInsn = prevInsnData.insn
                                    if (prevInsn.name == "GETIMPORT" or prevInsn.name == "LOADK") and prevInsn.A == originalObjSource then
                                        prevInsnData.consumedByInlining = true
                                        found = true
                                    elseif prevInsn.name == "MOVE" and prevInsn.A == originalObjSource then
                                        originalObjSource = prevInsn.B or originalObjSource
                                    else
                                        break
                                    end
                                end
                                searchIdx = searchIdx - 1
                            end
                            if not found then
                                for originalSearchIdx = i - 1, 1, -1 do
                                    local originalInsnData = block.instructions[originalSearchIdx]
                                    if originalInsnData and originalInsnData.insn then
                                        local originalInsn = originalInsnData.insn
                                        if (originalInsn.name == "GETIMPORT" or originalInsn.name == "LOADK") and originalInsn.A == originalObjSource then
                                            originalInsnData.consumedByInlining = true
                                            found = true
                                            break
                                        end
                                    end
                                end
                            end
                            local combinedInsn = {
                                insn = {
                                    name = "METHODCALL",
                                    A = A,
                                    B = objSource,
                                    C = callC,
                                    args = args,
                                    methodName = methodName,
                                },
                                aux = insnData.aux,
                                meta = insnData.meta,
                                pc = insnData.pc,
                                trackedB = trackedObjValue,
                                inlineArgs = inlineArgs,
                                ssaVersions = insnData.ssaVersions,
                                variable = insnData.variable,
                                ssaVersion = insnData.ssaVersion,
                                ssaReg = insnData.ssaReg,
                            }
                            
                            if methodName:lower() == "getservice" and #inlineArgs > 0 and inlineArgs[1] and inlineArgs[1].type == "string" then
                                combinedInsn.serviceName = inlineArgs[1].value
                            end
                            
                            if (methodName:lower() == "waitforchild" or methodName:lower() == "findfirstchild") and #inlineArgs > 0 and inlineArgs[1] and inlineArgs[1].type == "string" then
                                combinedInsn.childName = inlineArgs[1].value
                            end
                            
                            table.insert(newInstructions, combinedInsn)
                            i = i + 2
                            continue
                        end
                    end
                end
                table.insert(newInstructions, insnData)
                i = i + 1
            elseif n == "CALL" then
                local A = insn.A or 0
                local B = insn.B or 0
                local C = insn.C or 0
                local inlineArgs = {}
                if B > 1 then
                    for argIdx = 1, B - 1 do
                        local argReg = A + argIdx
                        local searchIdx = #newInstructions
                        while searchIdx >= 1 do
                            local prevInsnData = newInstructions[searchIdx]
                            if prevInsnData and prevInsnData.insn then
                                local prevInsn = prevInsnData.insn
                                if prevInsn.A == argReg then
                                    if prevInsn.name == "LOADK" and prevInsnData.constantValue ~= nil then
                                        inlineArgs[argIdx] = {value = prevInsnData.constantValue, type = prevInsnData.constantType or "string"}
                                        prevInsnData.consumedByInlining = true
                                        break
                                    elseif prevInsn.name == "LOADN" then
                                        inlineArgs[argIdx] = {value = prevInsn.D, type = "number"}
                                        prevInsnData.consumedByInlining = true
                                        break
                                    elseif prevInsn.name == "LOADB" then
                                        inlineArgs[argIdx] = {value = (prevInsn.B ~= 0), type = "boolean"}
                                        prevInsnData.consumedByInlining = true
                                        break
                                    elseif prevInsn.name == "MOVE" then
                                        argReg = prevInsn.B or argReg
                                    else
                                        break
                                    end
                                end
                            end
                            searchIdx = searchIdx - 1
                        end
                    end
                end
                if next(inlineArgs) ~= nil then
                    insnData.inlineArgs = inlineArgs
                end
                table.insert(newInstructions, insnData)
                i = i + 1
            elseif n == "LOADK" or n == "LOADN" or n == "LOADB" then
                if insnData.consumedByInlining then
                    i = i + 1
                    continue
                end
                local A = insn.A or 0
                local constValue = nil
                local constType = nil
                if n == "LOADK" then
                    local D = insn.D
                    if constants and constants[D + 1] then
                        local const = constants[D + 1]
                        if const.type == "string" then
                            constValue = const.value
                            constType = "string"
                        elseif const.type == "number" then
                            constValue = const.value
                            constType = "number"
                        elseif const.type == "boolean" then
                            constValue = const.value
                            constType = "boolean"
                        end
                    end
                elseif n == "LOADN" then
                    constValue = insn.D
                    constType = "number"
                elseif n == "LOADB" then
                    constValue = (insn.B ~= 0)
                    constType = "boolean"
                end
                if constValue ~= nil then
                    insnData.constantValue = constValue
                    insnData.constantType = constType
                end
                table.insert(newInstructions, insnData)
                i = i + 1
            elseif n == "MOVE" then
                local A = insn.A or 0
                local B = insn.B or 0
                table.insert(newInstructions, insnData)
                i = i + 1
            else
                table.insert(newInstructions, insnData)
                i = i + 1
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function buildSSA(blocks, proto)
    local regDefs = {}
    local regUses = {}
    local regValues = {}
    local constValues = {}
    local regUseCount = {}
    if proto.constants then
        for i, const in ipairs(proto.constants) do
            constValues[i - 1] = const
        end
    end
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local n = insn.name
            local A = insn.A
            local B = insn.B
            local C = insn.C
            local D = insn.D
            if A ~= nil and (n == "MOVE" or n == "LOADK" or n == "LOADN" or n == "LOADB" or n == "LOADNIL" or
                n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "NOT" or n == "MINUS" or n == "LENGTH" or n == "GETTABLE" or n == "GETTABLEKS" or
                n == "GETTABLEN" or n == "GETIMPORT" or n == "GETGLOBAL" or n == "GETUPVAL" or
                n == "NAMECALL" or n == "CALL" or n == "NEWCLOSURE" or n == "DUPCLOSURE" or
                n == "SETLIST" or n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                if not regDefs[A] then regDefs[A] = {} end
                table.insert(regDefs[A], block)
                if n == "MOVE" and B ~= nil then
                    local movedVal = regValues[B]
                    
                    if movedVal and type(movedVal) == "string" then
                        if movedVal:match("^table:") or movedVal:match("^function:") or movedVal:match("^userdata:") then
                            regValues[A] = nil
                        else
                            regValues[A] = movedVal
                        end
                    else
                        regValues[A] = movedVal
                    end
                elseif n == "LOADK" and D ~= nil then
                    local const = constValues[D]
                    if const and const.type == "string" and const.value then
                        local s = const.value
                        if isValidIdentifier(s) then
                            regValues[A] = s
                        else
                            regValues[A] = nil
                        end
                    elseif const and const.type == "number" then
                        regValues[A] = tostring(const.value)
                    elseif const and const.type == "boolean" then
                        regValues[A] = const.value and "true" or "false"
                    elseif const and (const.type == "table" or const.type == "table+k") then
                        
                        regValues[A] = nil
                    else
                        regValues[A] = nil
                    end
                elseif n == "LOADN" and D ~= nil then
                    
                    regValues[A] = nil
                elseif n == "LOADB" and B ~= nil then
                    
                    regValues[A] = nil
                elseif n == "GETIMPORT" and insnData.importPath then
                    local importPath = insnData.importPath
                    if importPath and (importPath:match("^[%a_][%w_]*$") or importPath:match("^_[%w_]*$")) then
                        regValues[A] = importPath
                    else
                        regValues[A] = nil
                    end
                elseif n == "GETTABLEKS" then
                    regValues[A] = nil
                elseif n == "NAMECALL" then
                    regValues[A] = nil
                elseif n == "CALL" then
                    regValues[A] = nil
                elseif n == "GETTABLE" then
                    regValues[A] = nil
                elseif n == "GETTABLEN" then
                    regValues[A] = nil
                elseif n == "NEWTABLE" then
                    regValues[A] = nil
                elseif n == "DUPTABLE" then
                    regValues[A] = nil
                elseif n == "NEWCLOSURE" then
                    regValues[A] = nil
                elseif n == "DUPCLOSURE" then
                    regValues[A] = nil
                elseif n == "SETGLOBAL" then
                    regValues[A] = nil
                elseif n == "SETUPVAL" then
                    regValues[A] = nil
                elseif n == "SETTABLE" then
                    regValues[A] = nil
                elseif n == "SETTABLEKS" then
                    regValues[A] = nil
                elseif n == "SETTABLEN" then
                    regValues[A] = nil
                else
                    regValues[A] = nil
                end
            end
            if B ~= nil and (n == "MOVE" or n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "NOT" or n == "MINUS" or n == "LENGTH" or n == "GETTABLE" or n == "SETTABLE" or
                n == "GETTABLEKS" or n == "SETTABLEKS" or n == "GETTABLEN" or n == "SETTABLEN" or
                n == "SETGLOBAL" or n == "SETUPVAL" or n == "NAMECALL" or n == "CALL" or n == "RETURN" or
                n == "JUMPIF" or n == "JUMPIFNOT" or n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" or n == "JUMPIFLE" or n == "JUMPIFLT" or n == "JUMPIFNOTLE" or n == "JUMPIFNOTLT" or
                n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                if not regUses[B] then regUses[B] = {} end
                regUseCount[B] = (regUseCount[B] or 0) + 1
                table.insert(regUses[B], block)
            end
            if C ~= nil and (n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "GETTABLE" or n == "SETTABLE" or n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                if not regUses[C] then regUses[C] = {} end
                regUseCount[C] = (regUseCount[C] or 0) + 1
                table.insert(regUses[C], block)
            end
            if (n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" or n == "JUMPIFLE" or n == "JUMPIFLT" or n == "JUMPIFNOTLE" or n == "JUMPIFNOTLT") and insnData.aux ~= nil then
                local auxReg = insnData.aux
                if not regUses[auxReg] then regUses[auxReg] = {} end
                regUseCount[auxReg] = (regUseCount[auxReg] or 0) + 1
                table.insert(regUses[auxReg], block)
            end
            if n == "CALL" and B ~= nil then
                local callA = A
                local callB = B
                for argIdx = 1, callB - 1 do
                    local argReg = callA + argIdx
                    if not regUses[argReg] then regUses[argReg] = {} end
                    regUseCount[argReg] = (regUseCount[argReg] or 0) + 1
                    table.insert(regUses[argReg], block)
                end
            end
        end
    end
    local dominators = computeDominators(blocks)
    local idom = computeImmediateDominators(blocks, dominators)
    local frontier = computeDominanceFrontier(blocks, idom)
    local phiNodes = {}
    for reg, defBlocks in pairs(regDefs) do
        if #defBlocks > 1 then
            local worklist = {}
            local processed = {}
            for _, defBlock in ipairs(defBlocks) do
                table.insert(worklist, defBlock)
            end
            while #worklist > 0 do
                local current = table.remove(worklist)
                for dfBlock, _ in pairs(frontier[current]) do
                    if not phiNodes[dfBlock] then phiNodes[dfBlock] = {} end
                    if not phiNodes[dfBlock][reg] then
                        phiNodes[dfBlock][reg] = true
                        table.insert(worklist, dfBlock)
                    end
                end
            end
        end
    end
    local regVersions = {}
    local regNames = {}
    local ssaVariables = {}
    if proto.locals then
        for _, localInfo in ipairs(proto.locals) do
            if localInfo.name then
                regNames[localInfo.register] = localInfo.name
            end
        end
    end
    local currentSSAVersions = {}
    for _, block in ipairs(blocks) do
        if phiNodes[block] then
            for reg, _ in pairs(phiNodes[block]) do
                if not block.phiNodes then block.phiNodes = {} end
                block.phiNodes[reg] = true
                currentSSAVersions[reg] = (currentSSAVersions[reg] or 0) + 1
            end
        end
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local n = insn.name
            local A = insn.A
            local B = insn.B
            local C = insn.C
            
            insnData.ssaVersions = {}
            if B ~= nil then
                insnData.ssaVersions[B] = currentSSAVersions[B] or 1
            end
            if C ~= nil then
                insnData.ssaVersions[C] = currentSSAVersions[C] or 1
            end
            
            if A ~= nil and (n == "MOVE" or n == "LOADK" or n == "LOADN" or n == "LOADB" or n == "LOADNIL" or
                n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "NOT" or n == "MINUS" or n == "LENGTH" or n == "GETTABLE" or n == "GETTABLEKS" or
                n == "GETTABLEN" or n == "GETIMPORT" or n == "GETGLOBAL" or n == "GETUPVAL" or
                n == "NAMECALL" or n == "CALL" or n == "NEWCLOSURE" or n == "DUPCLOSURE" or
                n == "SETLIST" or n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                regVersions[A] = (regVersions[A] or 0) + 1
                local ssaVersion = regVersions[A]
                currentSSAVersions[A] = ssaVersion
                insnData.ssaVersion = ssaVersion
                insnData.ssaReg = A
                insnData.debugName = regNames[A]
                local varKey = A .. "_" .. ssaVersion
                if not ssaVariables[varKey] then
                    local baseName = regNames[A] or ("r" .. tostring(A))
                    local varName = baseName
                    
                    
                    
                    
                    
                    ssaVariables[varKey] = Variable.new(varName)
                    ssaVariables[varKey].register = A
                    ssaVariables[varKey].ssaVersion = ssaVersion
                    ssaVariables[varKey].useCount = 0
                end
                insnData.variable = ssaVariables[varKey]
                
                local trackedVal = regValues[A]
                if trackedVal and type(trackedVal) == "string" then
                    if trackedVal:match("^table:") or trackedVal:match("^function:") or trackedVal:match("^userdata:") then
                        insnData.trackedValue = nil
                    else
                        insnData.trackedValue = trackedVal
                    end
                else
                    insnData.trackedValue = trackedVal
                end
                insnData.useCount = regUseCount[A]
            end
            if insn.B ~= nil then
                local trackedB = regValues[insn.B]
                if trackedB and type(trackedB) == "string" then
                    if trackedB:match("^table:") or trackedB:match("^function:") or trackedB:match("^userdata:") then
                        insnData.trackedB = nil
                    else
                        insnData.trackedB = trackedB
                    end
                else
                    insnData.trackedB = trackedB
                end
            end
            if insn.C ~= nil then
                local trackedC = regValues[insn.C]
                if trackedC and type(trackedC) == "string" then
                    if trackedC:match("^table:") or trackedC:match("^function:") or trackedC:match("^userdata:") then
                        insnData.trackedC = nil
                    else
                        insnData.trackedC = trackedC
                    end
                else
                    insnData.trackedC = trackedC
                end
            end
        end
    end
    return blocks, phiNodes, ssaVariables
end
local function ssaDeadCodeElimination(blocks, phiNodes)
    for _, block in ipairs(blocks) do
        local newInstructions = {}
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local n = insn.name
            if n ~= "NOP" and n ~= "BREAK" then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function ssaCopyPropagation(blocks)
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            if insn.name == "MOVE" and insnData.trackedB then
                local tracked = insnData.trackedB
                if tracked and (tracked == "true" or tracked == "false" or tracked == "nil" or tracked:match("^-?%d+%.?%d*$")) then
                    insnData.foldedConstant = tracked
                end
            end
        end
    end
    return blocks
end
local function eliminateDeadCode(blocks, ssaVariables, regUseCount)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        
        
        local usedDefs = {}
        for _, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local n = insn.name
            
            
            if insn.B ~= nil and (n == "MOVE" or n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "NOT" or n == "MINUS" or n == "LENGTH" or n == "GETTABLE" or n == "SETTABLE" or
                n == "GETTABLEKS" or n == "SETTABLEKS" or n == "GETTABLEN" or n == "SETTABLEN" or
                n == "SETGLOBAL" or n == "SETUPVAL" or n == "NAMECALL" or n == "CALL" or n == "RETURN" or
                n == "JUMPIF" or n == "JUMPIFNOT" or n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" or n == "JUMPIFLE" or n == "JUMPIFLT" or n == "JUMPIFNOTLE" or n == "JUMPIFNOTLT" or
                n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                if insnData.ssaReg and insnData.ssaVersion then
                    local sourceKey = insn.B .. "_" .. (insnData.ssaVersions and insnData.ssaVersions[insn.B] or 1)
                    usedDefs[sourceKey] = true
                end
            end
            
            if insn.C ~= nil and (n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" or
                n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" or
                n == "AND" or n == "OR" or n == "ANDK" or n == "ORK" or n == "CONCAT" or
                n == "GETTABLE" or n == "SETTABLE" or n == "IDIV" or n == "IDIVK" or n == "SUBRK" or n == "DIVRK") then
                local sourceKey = insn.C .. "_" .. (insnData.ssaVersions and insnData.ssaVersions[insn.C] or 1)
                usedDefs[sourceKey] = true
            end
        end
        
        
        for _, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local n = insn.name
            local keep = true
            
            
            if n == "CALL" or n == "NAMECALL" or n == "SETGLOBAL" or n == "SETUPVAL" or 
               n == "SETTABLE" or n == "SETTABLEKS" or n == "SETTABLEN" or 
               n == "RETURN" or n == "CLOSEUPVALS" or n == "FORGLOOP" or n == "FORNLOOP" then
                keep = true
            elseif insnData.ssaReg and insnData.ssaVersion then
                local varKey = insnData.ssaReg .. "_" .. insnData.ssaVersion
                
                if not usedDefs[varKey] then
                    
                    if n == "MOVE" then
                        local sourceKey = insn.B .. "_" .. (insnData.ssaVersions and insnData.ssaVersions[insn.B] or 1)
                        if not usedDefs[sourceKey] then
                            keep = false  
                        end
                    else
                        keep = false  
                    end
                end
            end
            
            if keep then
                table.insert(newInstructions, insnData)
            end
        end
        
        block.instructions = newInstructions
    end
    return blocks
end
local function simplifyBooleanTernaries(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 2 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            local insn3 = instructions[i + 2].insn
            if insn1.name == "JUMPIFNOT" and insn2.name == "LOADB" and insn3.name == "LOADB" then
                if insn1.A == insn2.A and insn2.A == insn3.A and insn2.B == 1 and insn3.B == 0 then
                    instructions[i + 1].skip = true
                    instructions[i + 2].skip = true
                end
            end
        end
        local newInstructions = {}
        for _, insnData in ipairs(instructions) do
            if not insnData.skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function simplifyAndChains(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 3 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            local insn3 = instructions[i + 2].insn
            local insn4 = instructions[i + 3].insn
            if (insn1.name == "LOADK" or insn1.name == "LOADN") and insn2.name == "JUMPIFNOT" and
               (insn3.name == "LOADK" or insn3.name == "LOADN") and insn1.A == insn2.A then
                if insn2.D and insn2.D > 0 and insn2.D < 10 then
                    instructions[i + 2].andChain = true
                    instructions[i + 2].andChainSource = insn1.A
                end
            end
        end
    end
    return blocks
end
local function collapseMultiReturns(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 1 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            if insn1.name == "CALL" and insn1.C > 1 and insn2.name == "MOVE" then
                if insn2.B >= insn1.A and insn2.B < insn1.A + insn1.C - 1 then
                    insn2.collapseSource = i
                end
            end
        end
    end
    return blocks
end
local function utilizeDebugInfo(blocks, proto)
    if not proto or not proto.locals then
        return blocks
    end
    
    
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local A = insn.A
            
            if A ~= nil then
                
                for _, localInfo in ipairs(proto.locals) do
                    if localInfo.register == A and localInfo.name and 
                       insnData.pc >= localInfo.startPc and insnData.pc <= localInfo.endPc then
                        insnData.debugName = localInfo.name
                        insnData.hasDebugInfo = true
                    end
                end
            end
        end
    end
    
    
    if proto.lineinfo then
        for _, block in ipairs(blocks) do
            for _, insnData in ipairs(block.instructions) do
                local pc = insnData.pc
                if proto.lineinfo[pc] then
                    insnData.debugLine = proto.lineinfo[pc]
                end
            end
        end
    end
    
    return blocks
end
local function improveLoopPatterns(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        
        
        for i = 1, #instructions do
            local insnData = instructions[i]
            local insn = insnData.insn
            local n = insn.name
            
            
            if n == "FORNPREP" then
                local nextInsn = instructions[i + 1]
                if nextInsn and nextInsn.insn.name == "FORNLOOP" then
                    insnData.loopType = "numeric_for"
                    insnData.stepReg = insn.A + 2
                end
            end
            
            
            if n == "FORGPREP" or n == "FORGPREP_INEXT" or n == "FORGPREP_NEXT" then
                local nextInsn = instructions[i + 1]
                if nextInsn and nextInsn.insn.name == "FORGLOOP" then
                    local aux = nextInsn.insn.aux or 0
                    local ipairsFlag = bit_rshift(aux, 31)
                    if ipairsFlag == 1 then
                        insnData.loopType = "ipairs"
                    else
                        insnData.loopType = "pairs"
                    end
                end
            end
            
            
            if n == "JUMPIF" or n == "JUMPIFNOT" then
                local target = insn.D
                if target and target < 0 then
                    insnData.loopCondition = true
                end
            end
        end
    end
    return blocks
end
local function enhanceTypeInference(blocks, proto, constants)
    local regTypes = {}
    
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            local n = insn.name
            local A = insn.A
            
            
            if A ~= nil then
                if n == "LOADK" then
                    local const = constants and constants[insn.D + 1]
                    if const then
                        if const.type == "string" then
                            regTypes[A] = "string"
                        elseif const.type == "number" then
                            regTypes[A] = "number"
                        elseif const.type == "boolean" then
                            regTypes[A] = "boolean"
                        elseif const.type == "nil" then
                            regTypes[A] = "nil"
                        end
                    end
                elseif n == "LOADN" then
                    regTypes[A] = "number"
                elseif n == "LOADB" then
                    regTypes[A] = "boolean"
                elseif n == "LOADNIL" then
                    regTypes[A] = "nil"
                elseif n == "NEWTABLE" or n == "DUPTABLE" then
                    regTypes[A] = "table"
                elseif n == "NEWCLOSURE" or n == "DUPCLOSURE" then
                    regTypes[A] = "function"
                elseif n == "GETIMPORT" then
                    local const = constants and constants[insn.D + 1]
                    if const and const.type == "import" then
                        
                        local path = const.value
                        if path then
                            if path:match("math%.") then
                                regTypes[A] = "math_lib"
                            elseif path:match("string%.") then
                                regTypes[A] = "string_lib"
                            elseif path:match("table%.") then
                                regTypes[A] = "table_lib"
                            elseif path:match("Instance") then
                                regTypes[A] = "Instance"
                            end
                        end
                    end
                elseif n == "MOVE" then
                    regTypes[A] = regTypes[insn.B]
                elseif n == "GETTABLEKS" or n == "GETTABLEN" then
                    regTypes[A] = "unknown" 
                elseif n == "NAMECALL" then
                    regTypes[A] = "unknown" 
                elseif n == "CALL" then
                    regTypes[A] = "unknown" 
                end
            end
            
            
            if A ~= nil and regTypes[A] then
                insnData.inferredType = regTypes[A]
            end
        end
    end
    
    return blocks
end
local function detectCompilerOptimizations(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        
        
        for i = 1, #instructions - 1 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            
            
            if insn1.name == "LOADK" and (insn2.name == "ADDK" or insn2.name == "SUBK" or insn2.name == "MULK") then
                instructions[i].constantFolded = true
                instructions[i + 1].constantFoldedSource = i
            end
            
            
            if insn1.name == "LOADK" and insn2.name == "LOADK" then
                if insn1.A + 1 == insn2.A then
                    instructions[i].arrayInit = true
                    instructions[i + 1].arrayInit = true
                end
            end
        end
        
        
        for i = 1, #instructions do
            local insnData = instructions[i]
            local insn = insnData.insn
            
            
            if insn.name == "LOADK" or insn.name == "LOADN" or insn.name == "GETIMPORT" then
                insnData.loopInvariant = true
            end
        end
    end
    return blocks
end
local function detectSwitchStatements(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        
        local jumpTargets = {}
        local switchReg = nil
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local n = insn.name
            
            
            if n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" then
                if not switchReg then
                    switchReg = insn.A
                elseif insn.A == switchReg then
                    jumpTargets[#jumpTargets + 1] = {
                        insn = insn,
                        insnData = insnData,
                        index = i,
                        target = insn.D
                    }
                end
            elseif n == "JUMP" or n == "JUMPBACK" then
                
                if #jumpTargets > 0 then
                    jumpTargets[#jumpTargets + 1] = {
                        insn = insn,
                        insnData = insnData,
                        index = i,
                        target = insn.D,
                        isDefault = true
                    }
                end
            end
        end
        
        
        if #jumpTargets >= 2 then
            for _, jt in ipairs(jumpTargets) do
                jt.insnData.isSwitchCase = true
                jt.insnData.switchReg = switchReg
            end
        end
    end
    return blocks
end
local function simplifyNestedIfConditions(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 2 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            local insn3 = instructions[i + 2].insn

            if insn1.name == "JUMPIFNOT" and insn2.name == "JUMPIFNOTEQKS" then
                if insn1.A == insn2.A then

                    instructions[i + 1].skip = true
                end
            end
        end
        local newInstructions = {}
        for _, insnData in ipairs(instructions) do
            if not insnData.skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function detectConcatChains(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 2 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            local insn3 = instructions[i + 2].insn
            
            
            if insn1.name == "CONCAT" and insn2.name == "CONCAT" then
                if insn1.A == insn2.A and insn2.B == insn1.A then
                    instructions[i].concatChain = true
                    instructions[i].concatTarget = insn3 and insn3.C or insn2.C
                end
            end
        end
    end
    return blocks
end
local function simplifyFunctionAssignments(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        for i = 1, #instructions - 2 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn
            local insn3 = instructions[i + 2].insn

            if (insn1.name == "NEWCLOSURE" or insn1.name == "DUPCLOSURE") and
               insn2.name == "MOVE" and insn2.A == insn1.A and
               insn3.name == "SETTABLEKS" then
                instructions[i + 1].skip = true
                instructions[i].directTableAssign = {
                    tableReg = insn3.B,
                    field = instructions[i + 2].aux,
                    targetReg = insn1.A
                }
                instructions[i + 2].skip = true
            end
        end

        
        for i = 1, #instructions - 1 do
            local insn1 = instructions[i].insn
            local insn2 = instructions[i + 1].insn

            if (insn1.name == "GETGLOBAL" or insn1.name == "GETIMPORT") and insn2.name == "CALL" then
                if insn1.A == insn2.A then
                    instructions[i].inlineCall = true
                    instructions[i].callInsn = insn2

                    if insn1.name == "GETIMPORT" and instructions[i].importPath then
                        instructions[i + 1].inlinedImportPath = instructions[i].importPath
                    elseif insn1.name == "GETGLOBAL" then
                        local s = resolveConstString(proto and proto.constants, insn1.aux)
                        if s then
                            instructions[i + 1].inlinedImportPath = formatGlobalRef(s)
                        end
                    end
                end
            end
            
            
            if (insn1.name == "GETIMPORT") and insn2.name == "NAMECALL" then
                if insn1.A == insn2.B then
                    instructions[i].inlineMethodCall = true
                    instructions[i].methodCallInsn = insn2
                    
                    if instructions[i].importPath then
                        instructions[i + 1].inlinedImportPath = instructions[i].importPath
                    end
                end
            end
        end

        local newInstructions = {}
        for _, insnData in ipairs(instructions) do
            if not insnData.skip then
                if insnData.inlineCall then
                else
                    table.insert(newInstructions, insnData)
                end
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function removeEmptyIfBodies(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}

        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false

            if insn.name:sub(1, 6) == "JUMPIF" or insn.name:sub(1, 6) == "JUMPX" then

                local targetPc = insnData.targetPc
                if targetPc then

                    local targetBlock = nil
                    for _, b in ipairs(blocks) do
                        if b.startPc == targetPc then
                            targetBlock = b
                            break
                        end
                    end
                    if targetBlock and #targetBlock.instructions == 0 then

                        skip = true
                    end
                end
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
local function removeRedundantLocals(blocks)
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false
            
            if insn.name == "MOVE" and insn.A == insn.B then
                skip = true
            elseif insn.name == "MOVE" and insnData.useCount == 0 then
                skip = true
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false
            
            if i < #instructions then
                local nextInsnData = instructions[i + 1]
                if nextInsnData and not nextInsnData.skip then
                    local nextInsn = nextInsnData.insn
                    if insn.A ~= nil and nextInsn.A == insn.A then
                        if insnData.useCount == 0 or (insnData.useCount == 1 and i == #instructions - 1) then
                            skip = true
                        elseif (insn.name == "GETIMPORT" or insn.name == "GETUPVAL") and 
                               (nextInsn.name == "CALL" or nextInsn.name == "NAMECALL" or nextInsn.name == "METHODCALL") then
                            if insnData.useCount == 1 then
                                skip = true
                            end
                        end
                    end
                end
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false
            
            if i < #instructions then
                local nextInsnData = instructions[i + 1]
                if nextInsnData and not nextInsnData.skip then
                    local nextInsn = nextInsnData.insn
                    if insn.A ~= nil and nextInsn.A == insn.A then
                        if insnData.useCount == 0 or (insnData.useCount == 1 and i == #instructions - 1) then
                            skip = true
                        elseif (insn.name == "GETIMPORT" or insn.name == "GETUPVAL") and 
                               (nextInsn.name == "CALL" or nextInsn.name == "NAMECALL" or nextInsn.name == "METHODCALL") then
                            if insnData.useCount == 1 then
                                skip = true
                            end
                        end
                    end
                end
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        local regToIdx = {}
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false
            
            if insn.A ~= nil then
                if regToIdx[insn.A] then
                    local prevIdx = regToIdx[insn.A]
                    local prevInsnData = instructions[prevIdx]
                    if prevInsnData and not prevInsnData.skip then
                        local prevInsn = prevInsnData.insn
                        if (prevInsn.name == "GETIMPORT" or prevInsn.name == "GETUPVAL") and 
                           (insn.name == "CALL" or insn.name == "NAMECALL" or insn.name == "METHODCALL") then
                            if prevInsnData.useCount == 1 then
                                skip = true
                            end
                        elseif prevInsn.name == "GETIMPORT" and insn.name == "GETIMPORT" then
                            if prevInsnData.useCount == 0 then
                                skip = true
                            end
                        end
                    end
                end
                regToIdx[insn.A] = i
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    
    for _, block in ipairs(blocks) do
        local instructions = block.instructions
        local newInstructions = {}
        
        for i, insnData in ipairs(instructions) do
            local insn = insnData.insn
            local skip = false
            
            if insn.name == "MOVE" then
                if insnData.useCount == 0 then
                    skip = true
                elseif i < #instructions then
                    local nextInsnData = instructions[i + 1]
                    if nextInsnData and not nextInsnData.skip then
                        local nextInsn = nextInsnData.insn
                        if nextInsn.A == insn.A then
                            skip = true
                        end
                    end
                end
            elseif insn.name == "GETIMPORT" or insn.name == "GETUPVAL" then
                if i < #instructions then
                    local nextInsnData = instructions[i + 1]
                    if nextInsnData and not nextInsnData.skip then
                        local nextInsn = nextInsnData.insn
                        if nextInsn.A == insn.A and (nextInsn.name == "CALL" or nextInsn.name == "NAMECALL" or nextInsn.name == "METHODCALL") then
                            if insn.name == "GETIMPORT" and insnData.importPath then
                                nextInsnData.inlinedImportPath = insnData.importPath
                            end
                            skip = true
                        end
                    end
                end
            elseif insn.name == "LOADK" then
                if i < #instructions then
                    local nextInsnData = instructions[i + 1]
                    if nextInsnData and not nextInsnData.skip then
                        local nextInsn = nextInsnData.insn
                        if nextInsn.A == insn.A and (nextInsn.name == "CALL" or nextInsn.name == "NAMECALL" or nextInsn.name == "METHODCALL") then
                            skip = true
                        end
                    end
                end
            end
            
            if not skip then
                table.insert(newInstructions, insnData)
            end
        end
        block.instructions = newInstructions
    end
    return blocks
end
decompileProtoBody = function(proto, decoded, indent, upvalueMapping)
    if not proto then
        return "-- proto is nil"
    end
    local ok, blocks = pcall(buildCFGFromProto, proto)
    if not ok then
        return "-- Failed to build CFG: " .. tostring(blocks)
    end
    if not blocks then
        return "-- buildCFGFromProto returned nil"
    end
    if #blocks == 0 then
        return "-- buildCFGFromProto returned 0 blocks"
    end
    if #blocks > 64 then pace() end
    if #blocks > (Config.maxBlocks or 5000) then
        return string_rep("  ", indent) .. "-- function too large to decompile here (" .. #blocks .. " blocks); see the .asm listing"
    end
    blocks = filterTrivialInstructions(blocks)
    local phiNodes
    local ssaVariables
    local ok2
    ok2, blocks, phiNodes, ssaVariables = pcall(buildSSA, blocks, proto)
    if not ok2 then
        return "-- Failed to build SSA: " .. tostring(blocks)
    end
    if not blocks then
        return "-- buildSSA returned nil"
    end
    local ssaTrackedValues = {}
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            if insnData.trackedValue then
                ssaTrackedValues[insnData.ssaReg or insnData.insn.A] = insnData.trackedValue
            end
        end
    end
    blocks = applyPatternMatching(blocks, decoded.strings, proto.constants)
    blocks = utilizeDebugInfo(blocks, proto)
    blocks = enhanceTypeInference(blocks, proto, proto.constants)
    
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            if insnData.insn.name == "METHODCALL" then
                if insnData.serviceName and isValidIdentifier(insnData.serviceName) then
                    local ssaReg = insnData.ssaReg or insnData.insn.A
                    ssaTrackedValues[ssaReg] = insnData.serviceName
                elseif insnData.childName and isValidIdentifier(insnData.childName) then
                    local ssaReg = insnData.ssaReg or insnData.insn.A
                    ssaTrackedValues[ssaReg] = insnData.childName
                end
            end
        end
    end
    blocks = ssaCopyPropagation(blocks)
    blocks = ssaDeadCodeElimination(blocks, phiNodes)
    blocks = simplifyBooleanTernaries(blocks)
    blocks = simplifyAndChains(blocks)
    blocks = improveLoopPatterns(blocks)
    blocks = detectCompilerOptimizations(blocks)
    blocks = detectSwitchStatements(blocks)
    blocks = detectConcatChains(blocks)
    blocks = simplifyNestedIfConditions(blocks)
    blocks = simplifyFunctionAssignments(blocks)
    blocks = removeEmptyIfBodies(blocks)
    blocks = removeRedundantLocals(blocks)
    blocks = collapseMultiReturns(blocks)
    local dominators = computeDominators(blocks)
    local idom = computeImmediateDominators(blocks, dominators)
    local frontier = computeDominanceFrontier(blocks, idom)
    local backEdges = findBackEdges(blocks, idom)
    local visited = {}
    local regValues = {}
    local regNames = {}
    regNames._usedNames = {}
    
    for _, block in ipairs(blocks) do
        for _, insnData in ipairs(block.instructions) do
            local insn = insnData.insn
            if insn.A ~= nil then
                regNames._usedNames["r" .. tostring(insn.A)] = true
            end
            if insn.B ~= nil then
                regNames._usedNames["r" .. tostring(insn.B)] = true
            end
            if insn.C ~= nil then
                regNames._usedNames["r" .. tostring(insn.C)] = true
            end
        end
    end
    for i = 0, (proto.parameterCount or 1) - 1 do
        regValues[i] = true
        if not regNames[i] then
            regNames[i] = getDebugNameForReg(proto, i, 0) or ("p" .. tostring(i + 1))
        end
        regNames._usedNames[regNames[i]] = true
    end
    
    
    local ssaDeclarations = {}
    if ssaVariables then
        for varKey, var in pairs(ssaVariables) do
            if var.name and var.name:match("^r%d+_%d+$") then
                if not regValues[var.name] then
                    regValues[var.name] = true
                    regNames._usedNames[var.name] = true
                    table.insert(ssaDeclarations, var.name)
                end
            end
        end
    end
    
    if proto.parameterCount == 0 then
        for i = 0, 255 do
            if not regNames[i] then
                regNames[i] = "r" .. tostring(i)
                regNames._usedNames[regNames[i]] = true
            end
        end
    end
    if not blocks[1] then
        return "-- blocks[1] is nil"
    end
    local pendingSelfCalls = {}
    local ok3, result = pcall(structureBlock,
        blocks[1],
        blocks,
        idom,
        frontier,
        backEdges,
        visited,
        indent,
        ssaTrackedValues,
        decoded.strings,
        proto,
        regNames,
        decoded,
        upvalueMapping,
        ssaVariables,
        pendingSelfCalls
    )
    if not ok3 then
        return "-- Failed to structure block: " .. tostring(result)
    end
    if not result then
        return "-- structureBlock returned nil"
    end
    if result == "" then
        return "-- structureBlock returned empty string"
    end
    
    
    local blockCount = 0
    for line in result:gmatch("[^\n]+") do
        
        if line:match("^%s*if%s") or line:match("^%s*while%s") or line:match("^%s*for%s") or line:match("^%s*function%s") then
            blockCount = blockCount + 1
        elseif line:match("^%s*repeat%s*$") then
            blockCount = blockCount + 1
        
        elseif line:match("^%s*end%s*$") then
            blockCount = blockCount - 1
        elseif line:match("^%s*until%s") then
            blockCount = blockCount - 1
        end
    end
    
    
    for i = 1, blockCount do
        local indentStr = string_rep("  ", indent)
        result = result .. "\n" .. indentStr .. "end -- auto-added end"
    end
    
    
    if #ssaDeclarations > 0 then
        local indentStr = string_rep("  ", indent)
        local declLines = {}
        for _, varName in ipairs(ssaDeclarations) do
            table.insert(declLines, indentStr .. "local " .. varName .. " = nil -- SSA variable")
        end
        result = table_concat(declLines, "\n") .. "\n" .. result
    end
    
    result = result:gsub("table: 0x%x+", "nil --[[table reference removed]]")
    return result
end
local function generateDisassemblyText(decoded)
    if not decoded or not decoded.protos then
        return "-- No disassembly available"
    end
    
    local lines = {}
    table.insert(lines, "-- Full Disassembly")
    table.insert(lines, "-- =================")
    table.insert(lines, string_format("-- Bytecode version: %d", decoded.version or 0))
    table.insert(lines, string_format("-- Encoding key: %d", decoded.encodingKey or 0))
    table.insert(lines, string_format("-- Proto count: %d", decoded.protoCount or 0))
    table.insert(lines, string_format("-- Entry point: proto %d", decoded.entryPoint or 0))
    table.insert(lines, "")
    
    for protoIdx, proto in ipairs(decoded.protos) do
        table.insert(lines, string_format("-- Proto %d: %s", protoIdx - 1, proto.name or "<anonymous>"))
        table.insert(lines, string_format("--   Parameters: %d%s", proto.parameterCount or 0, proto.isVararg and " (vararg)" or ""))
        table.insert(lines, string_format("--   Upvalues: %d", proto.upvalueCount or 0))
        table.insert(lines, string_format("--   Instructions: %d   defined at line %s", proto.logicalInstructionCount or #proto.instructions, tostring(proto.lineDefined)))
        if #proto.upvalues > 0 then
            local names = {}
            for _, u in ipairs(proto.upvalues) do names[#names + 1] = u.name end
            table.insert(lines, "--   Upvalue names: " .. table_concat(names, ", "))
        end
        if #proto.locals > 0 then
            local names = {}
            for _, l in ipairs(proto.locals) do names[#names + 1] = string_format("%s=R%d", tostring(l.name), l.register) end
            table.insert(lines, "--   Locals: " .. table_concat(names, ", "))
        end
        if #proto.constants > 0 then
            table.insert(lines, "--   Constants:")
            for ci, c in ipairs(proto.constants) do
                local v = c.value
                if c.type == "string" then v = string_format("%q", v)
                elseif c.type == "closure" then v = "proto " .. tostring(v)
                elseif type(v) == "table" then v = c.type == "vector" and string_format("(%g, %g, %g)", v[1], v[2], v[3]) or ("<" .. c.type .. ">")
                else v = tostring(v) end
                table.insert(lines, string_format("--     K[%d] %s = %s", ci - 1, c.type, v))
            end
        end
        table.insert(lines, "")
        
        if proto.instructions then
            for insnIdx, insnData in ipairs(proto.instructions) do
                if insnIdx % 1024 == 0 then pace() end
                local insn = insnData.insn
                local aux = insnData.aux
                local pc = insnIdx - 1
                local pseudo = formatPseudo(insn, aux, decoded.strings, proto.constants)
                local line = string_format("  [%4d] L%-5s %s", pc, tostring(insnData.line or "?"), pseudo or "-- <no pseudo>")
                table.insert(lines, line)
            end
        end
        table.insert(lines, "")
    end
    
    return table_concat(lines, "\n")
end

local function decompileImpl(script, config)
    local bytecode, err = getBytecode(script)
    if not bytecode then
        return "-- Failed to dump bytecode: " .. tostring(err)
    end
    clearDebugComments()
    local decoded, decodeErr = disassemble(bytecode, config)
    if not decoded then
        return "-- Failed to disassemble bytecode: " .. tostring(decodeErr)
    end
    local entryProto = decoded.entryProto
    if not entryProto then
        return "-- No entry proto"
    end
    local body = decompileProtoBody(entryProto, decoded, 0)
    if not body or body == "" then
        return "-- No instructions or decompilation failed"
    end
    local debugComments = getDebugComments()
    local result = ""
    if debugComments ~= "" then
        result = debugComments .. "\n" .. body
    else
        result = body
    end
    
    if Config.debugMode then
        local disassemblyText = generateDisassemblyText(decoded)
        result = result .. "\n\n" .. disassemblyText
    end
    
    return result
end
local function decompiled(script, config)
	local ok, result = pcall(decompileImpl, script, config)
	if ok and type(result) == "string" then
		return result
	end
	if not ok then
		return "-- Decompiler crashed internally: " .. tostring(result)
	end
	return "-- Decompiler returned nil instead of string"
end
local arithOpSymbols = {
	ADD = "+", SUB = "-", MUL = "*", DIV = "/", MOD = "%", POW = "^",
}
formatValue = function(val)
	if val == nil then
		return "nil"
	elseif type(val) == "boolean" then
		return val and "true" or "false"
	elseif type(val) == "number" then
		return tostring(val)
	elseif type(val) == "string" then
		return string_format("%q", val)
	elseif type(val) == "table" then
		local items = {}
		local isArray = true
		local maxIdx = 0
		for k, v in pairs(val) do
			if type(k) == "number" then
				if k > maxIdx then
					maxIdx = k
				end
			else
				isArray = false
				break
			end
		end
		if isArray and maxIdx > 0 then
			for i = 1, maxIdx do
				items[#items + 1] = formatValue(val[i])
			end
			return "{" .. table_concat(items, ", ") .. "}"
		else
			for k, v in pairs(val) do
				if type(k) == "string" and isValidIdentifier(k) then
					items[#items + 1] = k .. " = " .. formatValue(v)
				else
					items[#items + 1] = "[" .. formatValue(k) .. "] = " .. formatValue(v)
				end
			end
			return "{" .. table_concat(items, ", ") .. "}"
		end
	elseif type(val) == "vector" then
		return string_format("Vector3.new(%g, %g, %g)", val[1], val[2], val[3])
	elseif type(val) == "userdata" then
		return "nil  -- userdata cannot be represented"
	else
		return "nil  -- unknown type: " .. type(val)
	end
end
local maxVersionCache = setmetatable({}, { __mode = "k" })
generateCode = function(insn, insnData, strings, regValues, trackedValues, proto, regNames, regContents, upvalueMapping, block, ssaVariables, pendingSelfCalls)
	pendingSelfCalls = pendingSelfCalls or {}
	local n = insn.name
	local A = insn.A or 0
	local B = insn.B or 0
	local C = insn.C or 0
	local D = insn.D
	local E = insn.E
	local auxWord = insnData.aux
	local function getUpvalName(upvalIndex)
		if upvalueMapping and upvalueMapping[upvalIndex] then
			return upvalueMapping[upvalIndex]
		end
		local upvalName = proto and proto.upvalues and proto.upvalues[upvalIndex + 1] and proto.upvalues[upvalIndex + 1].name
		if upvalName then
			return upvalName
		end
		return ("_upval" .. tostring(upvalIndex))
	end
	local function getReg(r, ssaVersion)
		
		r = tonumber(r) or r
		
		if insnData and insnData.variable and insnData.variable.register == r and insnData.variable.ssaVersion == ssaVersion then
			return insnData.variable.name
		end
		
		if insnData and insnData.ssaVersions and insnData.ssaVersions[r] then
			local sourceSSAVersion = insnData.ssaVersions[r]
			if ssaVariables then
				local varKey = r .. "_" .. sourceSSAVersion
				if ssaVariables[varKey] then
					local varName = ssaVariables[varKey].name
					if regValues and not regValues[varName] then
						regValues[varName] = true
					end
					return varName
				end
			end
		end
		
		if ssaVariables then
			local targetSSAVersion = ssaVersion
			if not targetSSAVersion then
				targetSSAVersion = 1
				local maxOf = maxVersionCache[ssaVariables]
				if not maxOf then
					maxOf = {}
					for varKey, _ in pairs(ssaVariables) do
						local reg, version = varKey:match("^(%d+)_(%d+)$")
						reg, version = tonumber(reg), tonumber(version)
						if reg and version and version > (maxOf[reg] or 1) then maxOf[reg] = version end
					end
					maxVersionCache[ssaVariables] = maxOf
				end
				targetSSAVersion = maxOf[r] or 1
			end
			local varKey = r .. "_" .. targetSSAVersion
			if ssaVariables[varKey] then
				local varName = ssaVariables[varKey].name
				
				varName = varName:gsub("_%d+$", "")
				if regValues and not regValues[varName] then
					regValues[varName] = true
				end
				return varName
			end
		end
		
		if proto and proto.locals then
			for _, localInfo in ipairs(proto.locals) do
				if localInfo.register == r and localInfo.name then
					if not regNames[r] then
						regNames[r] = localInfo.name
					end
					return regNames[r]
				end
			end
		end
		
		local trackedKey = r .. "_" .. (ssaVersion or 1)
		if trackedValues and trackedValues[trackedKey] and isValidIdentifier(trackedValues[trackedKey]) then
			local trackedName = trackedValues[trackedKey]
			if not regNames[trackedKey] then
				regNames[trackedKey] = trackedName
				regNames._usedNames[trackedName] = true
			end
			return regNames[trackedKey]
		end
		
		local baseName = "r" .. tostring(r)
		
		
		
		
		local key = r .. "_" .. (ssaVersion or 1)
		
		if not regNames[key] then
			regNames[key] = baseName
			regNames._usedNames[baseName] = true
		else
			
			regNames[key] = baseName
		end
		if not regValues[r] then
			regValues[r] = true
		end
		return baseName
	end
	local function isSingleUseConstant(r)
		if not block or not block.instructions then
			return nil
		end
		for _, insnData in ipairs(block.instructions) do
			if insnData.insn and insnData.insn.A == r and insnData.useCount == 1 then
				local n = insnData.insn.name
				if n == "LOADK" or n == "LOADN" or n == "LOADB" then
					if insnData.constantValue ~= nil then
						return insnData.constantValue
					end
					return insnData.trackedValue
				end
			end
		end
		return nil
	end
	local function getRegContent(r, ssaVersion)
		if ssaVariables and ssaVersion then
			local varKey = r .. "_" .. ssaVersion
			if ssaVariables[varKey] then
				return ssaVariables[varKey].name
			end
		end
		
		local singleUseConst = isSingleUseConstant(r)
		if singleUseConst ~= nil then
			if type(singleUseConst) == "string" then
				return string_format("%q", singleUseConst)
			end
			
			
			if singleUseConst == true or singleUseConst == false or singleUseConst == nil then
				return tostring(singleUseConst)
			end
			
		end
		if regContents and regContents[r] and type(regContents[r]) == "string" then
			local content = regContents[r]
			if content and not content:match("^table:") and not content:match("^function:") and not content:match("^userdata:") and not content:match("tostring[.%[]") and not content:match("tonumber[.%[]") then
				
				
				if content:match("^[%a_][%w_%.]*$") or content == "true" or content == "false" or content == "nil" or content:match("^Enum%.") then
					
					if not tonumber(content) then
						return content
					end
				end
			end
		end
		local regName = getReg(r)
		if regName and type(regName) == "string" and (regName:match("^table:") or regName:match("^function:") or regName:match("^userdata:")) then
			return "r" .. tostring(r)
		end
		return regName
	end
	local function declReg(r)
		local existingName = regNames[r]
		local originalName = regNames._original and regNames._original[r]
		if existingName and existingName ~= "r" .. tostring(r) and not existingName:match("^r%d+_%d+$") then
			if originalName and originalName ~= existingName then
				local baseName = "r" .. tostring(r)
				local counter = 0
				local newName = baseName
				while regNames._usedNames[newName] do
					counter = counter + 1
					newName = baseName .. counter
				end
				regNames[r] = newName
				regNames._usedNames[newName] = true
				regValues[newName] = true
				return newName .. " = "
			end
			regNames._original = regNames._original or {}
			regNames._original[r] = existingName
		end
		local varName = getReg(r)
		
		if varName:match("^r%d+_%d+$") then
			if not regValues[varName] then
				regValues[varName] = true
				return "local " .. varName .. " = "
			end
			return varName .. " = "
		end
		if not regValues[varName] then
			regValues[varName] = true
			return "local " .. varName .. " = "
		end
		return varName .. " = "
	end
	local function declRegNew(r)
		return getReg(r) .. " = "
	end
	local function updateRegContent(r, expr)
		if expr and type(expr) == "string" then
			
			if expr:match("^table:") or expr:match("^function:") or expr:match("^userdata:") then
				regContents[r] = nil
			
			elseif expr:match("^[%a_][%w_%.]*$") or expr == "true" or expr == "false" or expr == "nil" or expr:match("^Enum%.") then
				
				if not tonumber(expr) then
					regContents[r] = expr
				else
					regContents[r] = nil
				end
			else
				regContents[r] = nil
			end
		else
			regContents[r] = nil
		end
	end
	if n == "NOP" then
		return nil
	elseif n == "BREAK" then
		return nil
	elseif n == "LOADNIL" then
		updateRegContent(A, "nil")
		if regValues[A] then
			return declRegNew(A) .. "nil"
		end
		return declReg(A) .. "nil"
	elseif n == "LOADB" then
		if insnData.consumedByInlining then
			return nil
		end
		if insnData.useCount == 1 then
			return nil
		end
		local val = (B ~= 0) and "true" or "false"
		updateRegContent(A, val)
		if regValues[A] then
			return declRegNew(A) .. val
		end
		return declReg(A) .. val
	elseif n == "LOADN" then
		if insnData.consumedByInlining then
			return nil
		end
		if insnData.useCount == 1 then
			return nil
		end
		updateRegContent(A, tostring(D))
		if regValues[A] then
			return declRegNew(A) .. tostring(D)
		end
		return declReg(A) .. tostring(D)
	elseif n == "LOADK" then
		if insnData.consumedByInlining then
			return nil
		end
		if insnData.useCount == 1 then
			return nil
		end
		local constEntry = proto.constants and proto.constants[D + 1]
		if constEntry then
			if constEntry.type == "vector" then
				local v = constEntry.value
				local val = string_format("Vector3.new(%g, %g, %g)", v[1], v[2], v[3])
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "class" then
				local className = constEntry.className and constEntry.className.value
				local val = className and string_format("%q", className) or "nil"
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "table+k" then
				local pairs_ = constEntry.value
				local items = {}
				for _, pair in ipairs(pairs_) do
					local key = pair.key and pair.key.value
					local val = pair.value and pair.value.value
					if key and val then
						if type(key) == "string" and isValidIdentifier(key) then
							items[#items + 1] = key .. " = " .. formatValue(val)
						else
							items[#items + 1] = "[" .. formatValue(key) .. "] = " .. formatValue(val)
						end
					end
				end
				local val = "{" .. table_concat(items, ", ") .. "}"
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "string" and type(constEntry.value) == "string" then
				local val = string_format("%q", constEntry.value)
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "number" then
				local val = tostring(constEntry.value)
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "boolean" then
				local val = tostring(constEntry.value)
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			elseif constEntry.type == "nil" then
				updateRegContent(A, "nil")
				if regValues[A] then
					return declRegNew(A) .. "nil"
				end
				return declReg(A) .. "nil"
			elseif constEntry.type == "table" then
				
				local items = {}
				for _, val in ipairs(constEntry.value) do
					items[#items + 1] = formatValue(val)
				end
				local val = "{" .. table_concat(items, ", ") .. "}"
				updateRegContent(A, val)
				if regValues[A] then
					return declRegNew(A) .. val
				end
				return declReg(A) .. val
			end
		end
		updateRegContent(A, "nil")
		if regValues[A] then
			return declRegNew(A) .. "nil"
		end
		return declReg(A) .. "nil"
	elseif n == "MOVE" then
		if A == B then
			return nil
		end
		local content = getRegContent(B, insnData.ssaVersions and insnData.ssaVersions[B])
		if content and type(content) == "string" then
			if content:match("tostring[.%[]") or content:match("tonumber[.%[]") or content:match("type[.%[]") or
			   content:match("typeof[.%[]") or content:match("print[.%[]") or content:match("assert[.%[]") or
			   content:match("error[.%[]") or content:match("ipairs[.%[]") or content:match("pairs[.%[]") then
				content = nil
			end
		end
		updateRegContent(A, content)
		if regValues[A] then
			return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		end
		return declReg(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
	elseif n == "GETGLOBAL" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		local ref = s and formatGlobalRef(s) or ("K[" .. tostring(auxWord) .. "]")
		if regValues[A] then
			return declRegNew(A) .. ref
		end
		return declReg(A) .. ref
	elseif n == "SETGLOBAL" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		local ref = s and formatGlobalRef(s) or ("K[" .. tostring(auxWord) .. "]")
		return ref .. " = " .. getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
	elseif n == "GETUPVAL" then
		local upvalName = getUpvalName(B)
		
		if upvalName and upvalName:match("^_upval%d+$") then
			upvalName = upvalName:gsub("_upval", "upval")
		end
		updateRegContent(A, upvalName)
		if regValues[A] then
			return declRegNew(A) .. (upvalName or "nil")
		end
		return declReg(A) .. (upvalName or "nil")
	elseif n == "SETUPVAL" then
		local upvalName = getUpvalName(B)
		
		if upvalName and upvalName:match("^_upval%d+$") then
			upvalName = upvalName:gsub("_upval", "upval")
		end
		return (upvalName or "nil") .. " = " .. getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
	elseif n == "GETIMPORT" then
		if insnData.consumedByInlining then
			return nil
		end
		local path = insnData.importPath or decodeAux(insn, auxWord, strings, proto and proto.constants)
		if not path or path == "" then
			updateRegContent(A, nil)
			if regValues[A] then
				return declRegNew(A) .. "nil"
			end
			return declReg(A) .. "nil"
		end
		if path:match("^Enum%.") then
			insnData.isEnum = true
		end
		updateRegContent(A, path)
		if regValues[A] then
			return declRegNew(A) .. path
		end
		return declReg(A) .. path
	elseif n == "GETTABLE" then
		local base = getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		local index = getReg(C, insnData.ssaVersions and insnData.ssaVersions[C])
		local expr = (base or "nil") .. "[" .. (index or "nil") .. "]"
		updateRegContent(A, expr)
		if regValues[A] then
			return declRegNew(A) .. expr
		end
		return declReg(A) .. expr
	elseif n == "SETTABLE" then
		return getReg(A, insnData.ssaVersions and insnData.ssaVersions[A]) .. "[" .. getReg(C, insnData.ssaVersions and insnData.ssaVersions[C]) .. "] = " .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
	elseif n == "GETTABLEKS" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		if s and s == "" then
			updateRegContent(A, nil)
			if regValues[A] then
				return declRegNew(A) .. "nil  -- GETTABLEKS with empty key (failed reconstruction)"
			end
			return declReg(A) .. "nil  -- GETTABLEKS with empty key (failed reconstruction)"
		end
		local base = getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		local expr
		if s and isValidIdentifier(s) then
			expr = base .. "." .. s
		else
			local key = s and string_format("%q", s) or ("K[" .. tostring(auxWord) .. "]")
			expr = base .. "[" .. key .. "]"
		end
		updateRegContent(A, nil)
		if regValues[A] then
			return declRegNew(A) .. expr
		end
		return declReg(A) .. expr
	elseif n == "PROPERTYCHAIN" then
		local fields = insn.fields or {}
		local base = getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		local expr = base
		for _, field in ipairs(fields) do
			if field and isValidIdentifier(field) then
				expr = expr .. "." .. field
			else
				local key = field and string_format("%q", field) or ("K[" .. tostring(field) .. "]")
				expr = expr .. "[" .. key .. "]"
			end
		end
		updateRegContent(A, expr)
		local lastField = fields[#fields]
		if lastField and isValidIdentifier(lastField) then
			local existingName = regNames[A]
			if existingName and existingName ~= "r" .. tostring(A) and not existingName:match("^r%d+_%d+$") and regValues[existingName] then
				regNames._shadowCount = regNames._shadowCount or {}
				regNames._shadowCount[A] = (regNames._shadowCount[A] or 0) + 1
				local newName = "r" .. tostring(A) .. "_" .. tostring(regNames._shadowCount[A])
				regNames[A] = newName
				regNames._usedNames[newName] = true
				regValues[newName] = true
				return "local " .. newName .. " = " .. expr
			end
			local newName = lastField
			local counter = 0
			while regNames._usedNames[newName] do
				counter = counter + 1
				newName = lastField .. counter
			end
			regNames[A] = newName
			regValues[newName] = true
			regNames._usedNames[newName] = true
			return "local " .. newName .. " = " .. expr
		end
		if regValues[A] then
			return declRegNew(A) .. expr
		end
		return declReg(A) .. expr
	elseif n == "SETTABLEKS" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		if s and s == "" then
			return "-- SETTABLEKS with empty key (failed reconstruction)"
		end
		local base = getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		if s and isValidIdentifier(s) then
			return base .. "." .. s .. " = " .. getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
		else
			local key = s and string_format("%q", s) or ("K[" .. tostring(auxWord) .. "]")
			return base .. "[" .. key .. "] = " .. getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
		end
	elseif n == "GETTABLEN" then
		if regValues[A] then
			return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. "[" .. tostring(C + 1) .. "]"
		end
		return declReg(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. "[" .. tostring(C + 1) .. "]"
	elseif n == "SETTABLEN" then
		return getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. "[" .. tostring(C + 1) .. "] = " .. getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
	elseif n == "NEWCLOSURE" then
		local childProto = decoded and decoded.protos and decoded.protos[D + 1]
		local protoName = childProto and childProto.name or ("function_" .. tostring(D))
		local existingName = regNames[A]
		if existingName and existingName ~= "r" .. tostring(A) and not existingName:match("^r%d+_%d+$") then
			local baseName = "r" .. tostring(A)
			local counter = 0
			local newName = baseName
			while regNames._usedNames[newName] do
				counter = counter + 1
				newName = baseName .. counter
			end
			regNames[A] = newName
			regNames._usedNames[newName] = true
			regValues[newName] = true
			return "local " .. newName .. " = function " .. protoName .. "() end"
		end
		if regValues[A] then
			return declRegNew(A) .. "function " .. protoName .. "() end"
		end
		return declReg(A) .. "function " .. protoName .. "() end"
	elseif n == "NAMECALL" then
		local A = insn.A or 0
		local B = insn.B or 0
		local methodName = insnData.methodName or resolveConstString(proto and proto.constants, auxWord)
		if not methodName or methodName == "" then
			return nil
		end
		local obj = getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		
		if obj and (tonumber(obj) or obj == "true" or obj == "false" or obj == "nil") then
			obj = "r" .. tostring(B)
		end
		
		
		
		
		pendingSelfCalls[A] = {obj = obj, method = methodName, pc = insnData.pc}
		return nil
	elseif n == "METHODCALL" then
		local methodName = insn.methodName
		local objReg = B
		local args = insn.args or {}
		if not methodName or methodName == "" then
			return nil
		end
		
		if insnData.serviceName and isValidIdentifier(insnData.serviceName) then
			local serviceName = insnData.serviceName
			local existingName = regNames[A]
			if not existingName or existingName == "r" .. tostring(A) or existingName:match("^r%d+_%d+$") then
				local obj
				if insnData.trackedB and type(insnData.trackedB) == "string" then
					local tracked = insnData.trackedB
					if not tracked:match("^r%d+$") and not tracked:match("^p%d+$") and not tracked:match("^upval%d+$") then
						obj = tracked
					else
						obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
					end
				else
					obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
				end
				
				if obj and tonumber(obj) then
					obj = getReg(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
				end
				
				local callStr = (obj or "nil") .. ":" .. methodName .. "(" .. string_format("%q", serviceName) .. ")"
				return "local " .. serviceName .. " = " .. callStr
			end
		end
		
		if insnData.childName and isValidIdentifier(insnData.childName) then
			local childName = insnData.childName
			local existingName = regNames[A]
			if not existingName or existingName == "r" .. tostring(A) or existingName:match("^r%d+_%d+$") then
				local obj
				if insnData.trackedB and type(insnData.trackedB) == "string" then
					local tracked = insnData.trackedB
					if not tracked:match("^r%d+$") and not tracked:match("^p%d+$") and not tracked:match("^upval%d+$") then
						obj = tracked
					else
						obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
					end
				else
					obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
				end
				
				if obj and tonumber(obj) then
					obj = getReg(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
				end
				
				local callStr = (obj or "nil") .. ":" .. methodName .. "(" .. string_format("%q", childName) .. ")"
				return "local " .. childName .. " = " .. callStr
			end
		end
		local argStrs = {}
		for idx, argReg in ipairs(args) do
			local argValue = nil
			if insnData.inlineArgs and insnData.inlineArgs[idx] then
				local inlineArg = insnData.inlineArgs[idx]
				if type(inlineArg) == "table" and inlineArg.value ~= nil and inlineArg.type then
					if inlineArg.type == "string" then
						argValue = string_format("%q", inlineArg.value)
					elseif inlineArg.type == "number" then
						argValue = tostring(inlineArg.value)
					elseif inlineArg.type == "boolean" then
						argValue = inlineArg.value and "true" or "false"
					else
						argValue = tostring(inlineArg.value)
					end
				elseif type(inlineArg) == "string" then
					argValue = string_format("%q", inlineArg)
				else
					argValue = tostring(inlineArg)
				end
			else
				local argContent = getRegContent(argReg, insnData.ssaVersions and insnData.ssaVersions[argReg])
				local argSSAVersion = insnData.ssaVersions and insnData.ssaVersions[argReg]
				if argContent and argContent ~= getReg(argReg, argSSAVersion) then
					argValue = argContent
				else
					argValue = getReg(argReg, argSSAVersion)
				end
			end
			argStrs[#argStrs + 1] = argValue
		end
		local obj
		if insnData.trackedB and type(insnData.trackedB) == "string" then
			local tracked = insnData.trackedB
			if not tracked:match("^r%d+$") and not tracked:match("^p%d+$") and not tracked:match("^upval%d+$") then
				obj = tracked
			else
				obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
			end
		else
			obj = getRegContent(objReg, insnData.ssaVersions and insnData.ssaVersions[objReg])
		end
		local callStr
		if methodName and methodName:match("^[%a_][%w_]*$") then
			callStr = (obj or "nil") .. ":" .. methodName .. "(" .. table_concat(argStrs, ", ") .. ")"
		else
			callStr = (obj or "nil") .. "[" .. string_format("%q", methodName or "") .. "](" .. table_concat(argStrs, ", ") .. ")"
		end
		callStr = callStr:gsub("table: 0x%x+", "nil --[[table reference removed]]")
		callStr = callStr:gsub("function: 0x%x+", "nil --[[function reference removed]]")
		callStr = callStr:gsub("userdata: 0x%x+", "nil --[[userdata reference removed]]")
		updateRegContent(A, callStr)
		local C = insn.C or 0
		if C > 1 then
			local rets = {}
			local isLocal = false
			for i = 0, C - 2 do
				if not regValues[A + i] then
					isLocal = true
					regValues[A + i] = true
				end
				rets[#rets + 1] = getReg(A + i, insnData.ssaVersions and insnData.ssaVersions[A + i])
			end
			local prefix = isLocal and "local " or ""
			return prefix .. table_concat(rets, ", ") .. " = " .. callStr
		else
			return declReg(A) .. callStr
		end
	elseif n == "CALL" then
		local pendingSelf = pendingSelfCalls[A]
		if pendingSelf then
			pendingSelfCalls[A] = nil
			local args = {}
			if B == nil or B == 0 then
				
				
				local prevMultretExpr = nil
				if block and block.instructions then
					local prevInsnData = nil
					for _, id2 in ipairs(block.instructions) do
						if id2 == insnData then break end
						prevInsnData = id2
					end
					if prevInsnData then
						local pn = prevInsnData.insn.name
						if (pn == "CALL" or pn == "NAMECALL" or pn == "METHODCALL") and (prevInsnData.insn.C or 0) == 0 then
							prevMultretExpr = getRegContent(prevInsnData.insn.A, prevInsnData.ssaVersions and prevInsnData.ssaVersions[prevInsnData.insn.A])
						elseif pn == "VARARG" and (prevInsnData.insn.B or 0) == 0 then
							prevMultretExpr = "..."
						end
					end
				end
				if prevMultretExpr then
					args[#args + 1] = prevMultretExpr
				end
			else
				for argIdx = 1, B - 1 do
					local argReg = A + argIdx
					args[#args + 1] = getRegContent(argReg, insnData.ssaVersions and insnData.ssaVersions[argReg])
						or getReg(argReg, insnData.ssaVersions and insnData.ssaVersions[argReg])
				end
			end
			local callStr
			
			local objStr = pendingSelf.obj or "nil"
			
			if objStr and (tonumber(objStr) or objStr == "true" or objStr == "false" or objStr == "nil") then
				objStr = "r" .. tostring(pendingSelf.obj or 0)
			elseif objStr:match("^r%d+$") or objStr:match("^r%d+_%d+$") or objStr:match("^p%d+$") then
				objStr = getRegContent(tonumber(objStr:match("^%d+")) or 0, nil) or objStr
			end
			local methodStr = pendingSelf.method or "unknown"
			if not isValidIdentifier(methodStr) then
				methodStr = string_format("%q", methodStr)
			end
			callStr = objStr .. ":" .. methodStr .. "(" .. table_concat(args, ", ") .. ")"
			callStr = callStr:gsub("table: 0x%x+", "nil --[[table reference removed]]")
			callStr = callStr:gsub("function: 0x%x+", "nil --[[function reference removed]]")
			callStr = callStr:gsub("userdata: 0x%x+", "nil --[[userdata reference removed]]")
			updateRegContent(A, callStr)
			if C > 1 then
				local rets = {}
				local isLocal = false
				for i = 0, C - 2 do
					if not regValues[A + i] then
						isLocal = true
						regValues[A + i] = true
						regContents[A + i] = nil
					end
					rets[#rets + 1] = getReg(A + i, insnData.ssaVersions and insnData.ssaVersions[A + i])
				end
				local prefix = isLocal and "local " or ""
				return prefix .. table_concat(rets, ", ") .. " = " .. callStr
			else
				regContents[A] = nil
				return declReg(A) .. callStr
			end
		end
		local func = getRegContent(A, insnData.ssaVersions and insnData.ssaVersions[A])
		local regName = getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
		
		local isEnumCall = false
		if block and block.instructions then
			for _, insnData2 in ipairs(block.instructions) do
				if insnData2.insn.name == "GETIMPORT" and insnData2.insn.A == A and insnData2.isEnum then
					isEnumCall = true
					break
				end
			end
		end
		
		if isEnumCall then
			if insnData.inlinedImportPath then
				func = insnData.inlinedImportPath
			elseif regName and regName ~= "r" .. tostring(A) and not regName:match("^r%d+_%d+$") then
				func = regName
			else
				func = getReg(A, insnData.ssaVersions and insnData.ssaVersions[A])
			end
			if regValues[A] then
				return declRegNew(A) .. func
			end
			return declReg(A) .. func
		end
		
		if insnData.inlinedImportPath then
			func = insnData.inlinedImportPath
		elseif regName and regName ~= "r" .. tostring(A) and not regName:match("^r%d+_%d+$") then
			func = regName
		elseif func and (func:match("%.") or func:match("%[")) then
			func = func
		elseif func == "nil" or func == "r" .. tostring(A) then
			func = regName
		elseif func and (func:match("^r%d+$") or func:match("^r%d+_%d+$")) then
			func = regName
		elseif func and func:match("^%w+$") and not func:match("%.") and not func:match("%[") then
			func = regName
		elseif func then
			func = regName
		else
			func = regName
		end
		
		local args = {}
		if B ~= nil and B > 0 then
			for argIdx = 1, B - 1 do
				local argReg = A + argIdx
				local argValue = nil
				if argReg == A then
					argValue = func
				else
					local inlinedConst = nil
					if block and block.instructions then
						for _, insnData2 in ipairs(block.instructions) do
							if insnData2.insn.A == argReg then
								if insnData2.insn.name == "LOADK" and insnData2.constantValue then
									if insnData2.constantType == "string" then
										inlinedConst = string_format("%q", insnData2.constantValue)
									elseif insnData2.constantType == "number" then
										inlinedConst = tostring(insnData2.constantValue)
									elseif insnData2.constantType == "boolean" then
										inlinedConst = insnData2.constantValue and "true" or "false"
									end
									break
								elseif insnData2.insn.name == "LOADN" then
									inlinedConst = tostring(insnData2.insn.D)
									break
								elseif insnData2.insn.name == "LOADB" then
									inlinedConst = (insnData2.insn.B ~= 0) and "true" or "false"
									break
								end
							end
						end
					end
					
					if inlinedConst then
						argValue = inlinedConst
					else
						local argContent = getRegContent(argReg, insnData.ssaVersions and insnData.ssaVersions[argReg])
						local argSSAVersion = insnData.ssaVersions and insnData.ssaVersions[argReg]
						if argContent and (argContent:match("^table:") or argContent:match("^function:") or argContent:match("^userdata:")) then
							argValue = getReg(argReg, argSSAVersion)
						else
							local argRegName = getReg(argReg, argSSAVersion)
							if argRegName and argRegName ~= "r" .. tostring(argReg) and not argRegName:match("^r%d+_%d+$") then
								argValue = argRegName
							else
								argValue = argRegName
							end
						end
					end
				end
				args[#args + 1] = argValue or getReg(argReg, insnData.ssaVersions and insnData.ssaVersions[argReg])
			end
		elseif B == 0 then
			
			
			
			local prevMultretExpr = nil
			if block and block.instructions then
				local prevInsnData = nil
				for _, id2 in ipairs(block.instructions) do
					if id2 == insnData then break end
					prevInsnData = id2
				end
				if prevInsnData then
					local pn = prevInsnData.insn.name
					if (pn == "CALL" or pn == "NAMECALL" or pn == "METHODCALL") and (prevInsnData.insn.C or 0) == 0 then
						prevMultretExpr = getRegContent(prevInsnData.insn.A, prevInsnData.ssaVersions and prevInsnData.ssaVersions[prevInsnData.insn.A])
					elseif pn == "VARARG" and (prevInsnData.insn.B or 0) == 0 then
						prevMultretExpr = "..."
					end
				end
			end
			if prevMultretExpr then
				args[#args + 1] = prevMultretExpr
			end
		end
		
		local callStr = func .. "(" .. table_concat(args, ", ") .. ")"
		
		callStr = callStr:gsub("table: 0x%x+", "nil --[[table reference removed]]")
		callStr = callStr:gsub("function: 0x%x+", "nil --[[function reference removed]]")
		callStr = callStr:gsub("userdata: 0x%x+", "nil --[[userdata reference removed]]")
		
		if not insnData.inlinedImportPath and block and block.instructions then
			for _, insnData2 in ipairs(block.instructions) do
				if insnData2.insn.name == "GETIMPORT" and insnData2.insn.A == A and insnData2.importPath and not insnData2.isEnum then
					func = insnData2.importPath
					callStr = func .. "(" .. table_concat(args, ", ") .. ")"
					break
				end
			end
		end
		if C > 1 then
			local rets = {}
			local isLocal = false
			for i = 0, C - 2 do
				if not regValues[A + i] then
					isLocal = true
					regValues[A + i] = true
					regContents[A + i] = nil
				end
				rets[#rets + 1] = getReg(A + i, insnData.ssaVersions and insnData.ssaVersions[A + i])
			end
			local prefix = isLocal and "local " or ""
			return prefix .. table_concat(rets, ", ") .. " = " .. callStr
		else
			regContents[A] = nil
			return declReg(A) .. callStr
		end
	elseif n == "RETURN" then
		local rets = {}
		for i = 0, B - 2 do
			rets[#rets + 1] = getReg(A + i, insnData.ssaVersions and insnData.ssaVersions[A + i])
		end
		return "return " .. table_concat(rets, ", ")
	elseif n == "JUMP" or n == "JUMPBACK" then
		return nil
	elseif n == "JUMPIF" then
		return nil
	elseif n == "JUMPIFNOT" then
		return nil
	elseif n == "JUMPIFEQ" or n == "JUMPIFNOTEQ" or n == "JUMPIFLE" or n == "JUMPIFLT" or n == "JUMPIFNOTLE" or n == "JUMPIFNOTLT" then
		return nil
	elseif n == "ADD" or n == "SUB" or n == "MUL" or n == "DIV" or n == "MOD" or n == "POW" then
		local op = arithOpSymbols[n]
		if insnData.foldedConstant then
			if regValues[A] then
				return declRegNew(A) .. tostring(insnData.foldedConstant)
			end
			return declReg(A) .. tostring(insnData.foldedConstant)
		end
		if regValues[A] then
			return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " " .. op .. " " .. getReg(C, insnData.ssaVersions and insnData.ssaVersions[C])
		end
		return declReg(A) .. getReg(B) .. " " .. op .. " " .. getReg(C)
	elseif n == "ADDK" or n == "SUBK" or n == "MULK" or n == "DIVK" or n == "MODK" or n == "POWK" then
		local op = arithOpSymbols[n:sub(1, -2)]
		local num = resolveConstNumber(proto and proto.constants, C)
		if num ~= nil then
			if regValues[A] then
				return declRegNew(A) .. getReg(B) .. " " .. op .. " " .. tostring(num)
			end
			return declReg(A) .. getReg(B) .. " " .. op .. " " .. tostring(num)
		else
			if regValues[A] then
				return declRegNew(A) .. getReg(B) .. " " .. op .. " nil  -- invalid constant"
			end
			return declReg(A) .. getReg(B) .. " " .. op .. " nil  -- invalid constant"
		end
	elseif n == "AND" or n == "OR" then
		local op = n:lower()
		if regValues[A] then
			return declRegNew(A) .. getReg(B) .. " " .. op .. " " .. getReg(C)
		end
		return declReg(A) .. getReg(B) .. " " .. op .. " " .. getReg(C)
	elseif n == "ANDK" or n == "ORK" then
		local op = n:sub(1, -2):lower()
		local const = formatConstLiteral(proto and proto.constants, C)
		if const then
			if regValues[A] then
				return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " " .. op .. " " .. const
			end
			return declReg(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " " .. op .. " " .. const
		else
			if regValues[A] then
				return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " " .. op .. " nil  -- invalid constant"
			end
			return declReg(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " " .. op .. " nil  -- invalid constant"
		end
	elseif n == "CONCAT" then
		if regValues[A] then
			return declRegNew(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " .. " .. getReg(C, insnData.ssaVersions and insnData.ssaVersions[C])
		end
		return declReg(A) .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B]) .. " .. " .. getReg(C, insnData.ssaVersions and insnData.ssaVersions[C])
	elseif n == "NOT" then
		if regValues[A] then
			return declRegNew(A) .. "not " .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		end
		return declReg(A) .. "not " .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
	elseif n == "MINUS" then
		if regValues[A] then
			return declRegNew(A) .. "-" .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		end
		return declReg(A) .. "-" .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
	elseif n == "LENGTH" then
		if regValues[A] then
			return declRegNew(A) .. "#" .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
		end
		return declReg(A) .. "#" .. getReg(B, insnData.ssaVersions and insnData.ssaVersions[B])
	elseif n == "NEWTABLE" then
		if regValues[A] then
			return declRegNew(A) .. "{}"
		end
		return declReg(A) .. "{}"
	elseif n == "DUPTABLE" then
		local constEntry = proto and proto.constants and proto.constants[D + 1]
		if constEntry and (constEntry.type == "table+k" or constEntry.type == "table") then
			local items = {}
			if constEntry.type == "table+k" then
				for _, pair in ipairs(constEntry.value) do
					local key = pair.key and pair.key.value
					local val = pair.value and pair.value.value
					if key and val then
						if type(key) == "string" and isValidIdentifier(key) then
							items[#items + 1] = key .. " = " .. formatValue(val)
						else
							items[#items + 1] = "[" .. formatValue(key) .. "] = " .. formatValue(val)
						end
					end
				end
			end
			if #items > 0 then
				if regValues[A] then
					return declRegNew(A) .. "{" .. table_concat(items, ", ") .. "}"
				end
				return declReg(A) .. "{" .. table_concat(items, ", ") .. "}"
			end
		end
		if regValues[A] then
			return declRegNew(A) .. "{}"
		end
		return declReg(A) .. "{}"
	elseif n == "TABLELITERAL" then
		local values = insn.values or {}
		local valueStrs = {}
		local declLines = {}
		for _, v in ipairs(values) do
			if not regValues[v] then
				regValues[v] = true
				declLines[#declLines + 1] = "local " .. getReg(v, insnData.ssaVersions and insnData.ssaVersions[v]) .. " = nil"
			end
			valueStrs[#valueStrs + 1] = getReg(v, insnData.ssaVersions and insnData.ssaVersions[v])
		end
		local tableStr
		if regValues[A] then
			tableStr = declRegNew(A) .. "{" .. table_concat(valueStrs, ", ") .. "}"
		else
			tableStr = declReg(A) .. "{" .. table_concat(valueStrs, ", ") .. "}"
		end
		if #declLines > 0 then
			return table_concat(declLines, "\n") .. "\n" .. tableStr
		end
		return tableStr
	elseif n == "SETLIST" then
		local values = {}
		local index = auxWord
		local declLines = {}
		for i = 0, C - 2 do
			local srcReg = B + i
			if not regValues[srcReg] then
				regValues[srcReg] = true
				declLines[#declLines + 1] = "local " .. getReg(srcReg, insnData.ssaVersions and insnData.ssaVersions[srcReg]) .. " = nil"
			end
			values[#values + 1] = getReg(srcReg, insnData.ssaVersions and insnData.ssaVersions[srcReg])
		end
		local tableStr
		if regValues[A] then
			tableStr = declRegNew(A) .. "{" .. table_concat(values, ", ") .. "}"
		else
			tableStr = declReg(A) .. "{" .. table_concat(values, ", ") .. "}"
		end
		if #declLines > 0 then
			return table_concat(declLines, "\n") .. "\n" .. tableStr
		end
		return tableStr
	elseif n == "FORNPREP" or n == "FORNLOOP" or n == "FORGPREP" or n == "FORGPREP_INEXT" or n == "FORGPREP_NEXT" or n == "FORGLOOP" then
		return nil
	elseif n == "GETVARARGS" then
		local args = {}
		for i = 0, B - 1 do
			args[#args + 1] = getReg(A + i, insnData.ssaVersions and insnData.ssaVersions[A + i])
		end
		if regValues[A] then
			return declRegNew(A) .. "{...}"
		end
		return declReg(A) .. "{...}"
	elseif n == "DUPCLOSURE" then
		local childProto = decoded and decoded.protos and decoded.protos[D + 1]
		local protoName = childProto and childProto.name or ("function_" .. tostring(D))
		local existingName = regNames[A]
		if existingName and existingName ~= "r" .. tostring(A) and not existingName:match("^r%d+_%d+$") then
			local baseName = "r" .. tostring(A)
			local counter = 0
			local newName = baseName
			while regNames._usedNames[newName] do
				counter = counter + 1
				newName = baseName .. counter
			end
			regNames[A] = newName
			regNames._usedNames[newName] = true
			regValues[newName] = true
			return "local " .. newName .. " = function " .. protoName .. "() end"
		end
		if regValues[A] then
			return declRegNew(A) .. "function " .. protoName .. "() end"
		end
		return declReg(A) .. "function " .. protoName .. "() end"
	elseif n == "CLOSEUPVALS" then
		return nil
	elseif n == "IDIV" then
		if regValues[A] then
			return declRegNew(A) .. getReg(B) .. " // " .. getReg(C)
		end
		return declReg(A) .. getReg(B) .. " // " .. getReg(C)
	elseif n == "IDIVK" then
		local num = resolveConstNumber(proto and proto.constants, C)
		if num ~= nil then
			if regValues[A] then
				return declRegNew(A) .. getReg(B) .. " // " .. tostring(num)
			end
			return declReg(A) .. getReg(B) .. " // " .. tostring(num)
		else
			if regValues[A] then
				return declRegNew(A) .. getReg(B) .. " // nil  -- invalid constant"
			end
			return declReg(A) .. getReg(B) .. " // nil  -- invalid constant"
		end
	elseif n == "SUBRK" or n == "DIVRK" then
		local op = arithOpSymbols[n:sub(1, -3)]
		local num = resolveConstNumber(proto and proto.constants, B)
		if num ~= nil then
			if regValues[A] then
				return declRegNew(A) .. tostring(num) .. " " .. op .. " " .. getReg(C)
			end
			return declReg(A) .. tostring(num) .. " " .. op .. " " .. getReg(C)
		else
			if regValues[A] then
				return declRegNew(A) .. "nil " .. op .. " " .. getReg(C) .. "  -- invalid constant"
			end
			return declReg(A) .. "nil " .. op .. " " .. getReg(C) .. "  -- invalid constant"
		end
	elseif n == "JUMPX" then
		return nil
	elseif n == "JUMPXEQKNIL" then
		local notFlag = bit_rshift(auxWord, 31)
		local cond = notFlag and "==" or "~="
		return "if " .. getReg(A) .. " " .. cond .. " nil then"
	elseif n == "JUMPXEQKB" then
		local boolVal = bit_band(auxWord, 0x1)
		local notFlag = bit_rshift(auxWord, 31)
		local cond = notFlag and "~=" or "=="
		local val = boolVal == 1 and "true" or "false"
		return "if " .. getReg(A) .. " " .. cond .. " " .. val .. " then"
	elseif n == "JUMPXEQKN" then
		local idx = bit_band(auxWord, 0x00FFFFFF)
		local notFlag = bit_rshift(auxWord, 31)
		local cond = notFlag and "~=" or "=="
		local num = resolveConstNumber(proto and proto.constants, idx)
		local const = num ~= nil and tostring(num) or ("K[" .. tostring(idx) .. "]")
		return "if " .. getReg(A) .. " " .. cond .. " " .. const .. " then"
	elseif n == "JUMPXEQKS" then
		local idx = bit_band(auxWord, 0x00FFFFFF)
		local notFlag = bit_rshift(auxWord, 31)
		local cond = notFlag and "~=" or "=="
		local s = resolveConstString(proto and proto.constants, idx)
		local const = s and string_format("%q", s) or ("K[" .. tostring(idx) .. "]")
		return "if " .. getReg(A) .. " " .. cond .. " " .. const .. " then"
	elseif n == "FASTCALL" or n == "FASTPCALL" then
		return nil
	elseif n == "FASTCALL1" then
		return nil
	elseif n == "FASTCALL2" then
		return nil
	elseif n == "FASTCALL2K" then
		return nil
	elseif n == "FASTCALL3" then
		return nil
	elseif n == "LOADKX" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		local val = s and string_format("%q", s) or ("K[" .. tostring(auxWord) .. "]")
		if regValues[A] then
			return declRegNew(A) .. val
		end
		return declReg(A) .. val
	elseif n == "CAPTURE" then
		return nil
	elseif n == "COVERAGE" then
		return nil
	elseif n == "GETUDATAKS" then
		local kv = bit_band(auxWord, 0xFFFF)
		local s = resolveConstString(proto and proto.constants, kv)
		local access = s and formatFieldAccess(getReg(B), s) or (getReg(B) .. "[K[" .. tostring(kv) .. "]]")
		if regValues[A] then
			return declRegNew(A) .. access
		end
		return declReg(A) .. access
	elseif n == "SETUDATAKS" then
		local kv = bit_band(auxWord, 0xFFFF)
		local s = resolveConstString(proto and proto.constants, kv)
		local access = s and formatFieldAccess(getReg(B), s) or (getReg(B) .. "[K[" .. tostring(kv) .. "]]")
		return access .. " = " .. getReg(A)
	elseif n == "NAMECALLUDATA" then
		local kv = bit_band(auxWord, 0xFFFF)
		local s = resolveConstString(proto and proto.constants, kv)
		local key = s and string_format("%q", s) or ("K[" .. tostring(kv) .. "]")
		local prefix = ""
		if not regValues[A] or not regValues[A+1] then
			prefix = "local "
			regValues[A] = true
			regValues[A+1] = true
		end
		return prefix .. getReg(A) .. ", " .. getReg(A + 1) .. " = " .. getReg(B) .. ":" .. key .. ", " .. getReg(B)
	elseif n == "NEWCLASSMEMBER" then
		local s = resolveConstString(proto and proto.constants, auxWord)
		if s and isValidIdentifier(s) then
			return getReg(A) .. "." .. s .. " = " .. getReg(C)
		else
			local key = s and string_format("%q", s) or ("K[" .. tostring(auxWord) .. "]")
			return getReg(A) .. "[" .. key .. "] = " .. getReg(C)
		end
	elseif n == "CALLFB" then
		local args = {}
		for i = 1, B - 1 do
			args[#args + 1] = getReg(A + i)
		end
		local callStr = getReg(A) .. "(" .. table_concat(args, ", ") .. ")"
		if C > 1 then
			local rets = {}
			local isLocal = false
			for i = 0, C - 2 do
				if not regValues[A + i] then
					isLocal = true
					regValues[A + i] = true
				end
				rets[#rets + 1] = getReg(A + i)
			end
			local prefix = isLocal and "local " or ""
			return prefix .. table_concat(rets, ", ") .. " = " .. callStr
		else
			return callStr
		end
	elseif n == "CMPPROTO" then
		return nil
	elseif n == "PREPVARARGS" then
		return nil
	elseif n == "NATIVECALL" then
		return nil
	end
	return "-- " .. n .. " (not implemented)"
end
local function parseConstants(bytecode, pos, strings)
	addDebugCommentf("parseConstants: Starting at position %d", pos)
	local constants = {}
	local count, newPos = readVarInt(bytecode, pos)
	if not count then
		print("Failed to read constant count at", pos)
		addDebugComment("parseConstants: Failed to read constant count")
		return nil, pos
	end
	addDebugCommentf("parseConstants: Constant count = %d", count)
	pos = newPos
	for i = 1, count do
		local constType = readU8(bytecode, pos)
		if not constType then
			print("Failed to read constType for constant", i, "at", pos)
			addDebugCommentf("parseConstants: Failed to read constType for constant %d", i)
			return nil, pos
		end
		pos = pos + 1
		addDebugCommentf("parseConstants: Constant %d: type=%d", i, constType)
		if constType == 0 then
			constants[i] = Constant.new("nil", nil)
			addDebugCommentf("parseConstants: Constant %d = nil", i)
		elseif constType == 1 then
			local val = readU8(bytecode, pos)
			if not val then print("Failed to read boolean value at", pos); return nil, pos end
			pos = pos + 1
			constants[i] = Constant.new("boolean", val ~= 0)
			addDebugCommentf("parseConstants: Constant %d = boolean(%s)", i, tostring(val ~= 0))
		elseif constType == 2 then
			local value = readF64(bytecode, pos)
			if not value then print("Failed to read number bytes at", pos); return nil, pos end
			pos = pos + 8
			constants[i] = Constant.new("number", value)
			addDebugCommentf("parseConstants: Constant %d = number(%s)", i, tostring(value))
		elseif constType == 3 then
			local strIdx, newPos = readVarInt(bytecode, pos)
			if not strIdx then print("Failed to read string index at", pos); return nil, pos end
			pos = newPos
			constants[i] = Constant.new("string", strings[strIdx] or "")
			addDebugCommentf("parseConstants: Constant %d = string(%q) [idx=%d]", i, strings[strIdx] or "", strIdx)
		elseif constType == 4 then
			local importId = readU32(bytecode, pos)
			if not importId then print("Failed to read import ID at", pos); return nil, pos end
			pos = pos + 4
			local count = bit32.rshift(importId, 30)
			local parts = {}
			for j = 1, count do
				local shifted = bit32.band(bit32.rshift(importId, 30 - j * 10), 1023)
				local ref = constants[shifted + 1]
				parts[j] = ref and ref.value or ""
			end
			local importPath = table.concat(parts, ".")
			constants[i] = Constant.new("import", importPath)
			addDebugCommentf("parseConstants: Constant %d = import(%s)", i, importPath)
			if count >= 1 and parts[1] and type(parts[1]) == "string" then
				addBuiltin(parts[1])
			end
		elseif constType == 5 then
			local keyCount, newPos = readVarInt(bytecode, pos)
			if not keyCount then print("Failed to read table keyCount at", pos); return nil, pos end
			pos = newPos
			local keys = {}
			for k = 1, keyCount do
				local keyIdx, newPos = readVarInt(bytecode, pos)
				if not keyIdx then print("Failed to read table keyIdx at", pos); return nil, pos end
				pos = newPos
				keys[k] = constants[keyIdx + 1]
			end
			constants[i] = Constant.new("table", keys)
			addDebugCommentf("parseConstants: Constant %d = table with %d keys", i, keyCount)
		elseif constType == 6 then
			local closureIdx, newPos = readVarInt(bytecode, pos)
			if not closureIdx then print("Failed to read closure index at", pos); return nil, pos end
			pos = newPos
			constants[i] = Constant.new("closure", closureIdx)
			addDebugCommentf("parseConstants: Constant %d = closure(proto=%d)", i, closureIdx)
		elseif constType == 7 then
			local x = readF32(bytecode, pos)
			if not x then print("Failed to read vector x at", pos); return nil, pos end
			pos = pos + 4
			local y = readF32(bytecode, pos)
			if not y then print("Failed to read vector y at", pos); return nil, pos end
			pos = pos + 4
			local z = readF32(bytecode, pos)
			if not z then print("Failed to read vector z at", pos); return nil, pos end
			pos = pos + 4
			local w = readF32(bytecode, pos)
			if not w then print("Failed to read vector w at", pos); return nil, pos end
			pos = pos + 4
			constants[i] = Constant.new("vector", {x, y, z, w})
			addDebugCommentf("parseConstants: Constant %d = vector(%s, %s, %s, %s)", i, tostring(x), tostring(y), tostring(z), tostring(w))
		elseif constType == 8 then
			local keyCount, newPos = readVarInt(bytecode, pos)
			if not keyCount then print("Failed to read table+k keyCount at", pos); return nil, pos end
			pos = newPos
			local pairs_ = {}
			for k = 1, keyCount do
				local keyIdx, newPos = readVarInt(bytecode, pos)
				if not keyIdx then print("Failed to read table+k key at", pos); return nil, pos end
				pos = newPos
				local constantIdx = readI32(bytecode, pos)
				if not constantIdx then print("Failed to read table+k value at", pos); return nil, pos end
				pos = pos + 4
				pairs_[k] = {
					key = constants[keyIdx + 1],
					value = constantIdx >= 0 and constants[constantIdx + 1] or nil,
				}
			end
			constants[i] = Constant.new("table+k", pairs_)
			addDebugCommentf("parseConstants: Constant %d = table+k with %d pairs", i, keyCount)
		elseif constType == 9 then
			local isNegative = readU8(bytecode, pos)
			if not isNegative then print("Failed to read integer sign at", pos); return nil, pos end
			pos = pos + 1
			local magnitude, newPos = readVarInt64(bytecode, pos)
			if not magnitude then print("Failed to read integer magnitude at", pos); return nil, pos end
			pos = newPos
			local value = isNegative ~= 0 and -magnitude or magnitude
			constants[i] = Constant.new("integer", value)
			constants[i].isNegative = isNegative ~= 0
			addDebugCommentf("parseConstants: Constant %d = integer(%s)", i, tostring(value))
		elseif constType == 10 then
			local classNameIdx, newPos = readVarInt(bytecode, pos)
			if not classNameIdx then print("Failed to read class name idx at", pos); return nil, pos end
			pos = newPos
			local propCount, newPos = readVarInt(bytecode, pos)
			if not propCount then print("Failed to read class propCount at", pos); return nil, pos end
			pos = newPos
			local methodCount, newPos = readVarInt(bytecode, pos)
			if not methodCount then print("Failed to read class methodCount at", pos); return nil, pos end
			pos = newPos
			local properties = {}
			for k = 1, propCount do
				local memberIdx, newPos = readVarInt(bytecode, pos)
				if not memberIdx then print("Failed to read class property idx at", pos); return nil, pos end
				pos = newPos
				properties[k] = constants[memberIdx + 1]
			end
			local methods = {}
			for k = 1, methodCount do
				local memberIdx, newPos = readVarInt(bytecode, pos)
				if not memberIdx then print("Failed to read class method idx at", pos); return nil, pos end
				pos = newPos
				methods[k] = constants[memberIdx + 1]
			end
			local classConst = Constant.new("class", nil)
			classConst.className = constants[classNameIdx + 1]
			classConst.properties = properties
			classConst.methods = methods
			constants[i] = classConst
			addDebugCommentf("parseConstants: Constant %d = class(%s) with %d props, %d methods", i, tostring(constants[classNameIdx + 1] and constants[classNameIdx + 1].value), propCount, methodCount)
		elseif constType == 11 then
			local x, y, z, w = readF64(bytecode, pos), readF64(bytecode, pos + 8), readF64(bytecode, pos + 16), readF64(bytecode, pos + 24)
			if not w then print("Failed to read vectord at", pos); return nil, pos end
			pos = pos + 32
			constants[i] = Constant.new("vector", {x, y, z, w})
		else
			print("Unknown constant type", constType, "at position", pos)
			addDebugCommentf("parseConstants: Unknown constant type %d at position %d", constType, pos)
			constants[i] = Constant.new("unknown", constType)
		end
	end
	addDebugCommentf("parseConstants: Completed parsing %d constants, new position = %d", count, pos)
	return constants, pos
end
local function parseProto(bytecode, pos, strings, protoIndex, typesVersion, version, deserializer, encodingKey)
	addDebugCommentf("parseProto: Parsing proto %d at position %d", protoIndex, pos)
	local startPos = pos
	local proto = Proto.new(protoIndex)
	proto.maxStackSize = readU8(bytecode, pos)
	if not proto.maxStackSize then print("Failed to read maxStackSize at", pos); return nil, pos end
	pos = pos + 1
	addDebugCommentf("parseProto: Proto %d - maxStackSize=%d", protoIndex, proto.maxStackSize)
	proto.parameterCount = readU8(bytecode, pos)
	if not proto.parameterCount then print("Failed to read parameterCount at", pos); return nil, pos end
	pos = pos + 1
	addDebugCommentf("parseProto: Proto %d - parameterCount=%d", protoIndex, proto.parameterCount)
	proto.upvalueCount = readU8(bytecode, pos)
	if not proto.upvalueCount then print("Failed to read upvalueCount at", pos); return nil, pos end
	pos = pos + 1
	addDebugCommentf("parseProto: Proto %d - upvalueCount=%d", protoIndex, proto.upvalueCount)
	proto.isVararg = readU8(bytecode, pos) == 1
	pos = pos + 1
	addDebugCommentf("parseProto: Proto %d - isVararg=%s", protoIndex, tostring(proto.isVararg))
	if version >= 4 then
		local flags = readU8(bytecode, pos)
		if not flags then print("Failed to read flags at", pos); return nil, pos end
		pos = pos + 1
		proto.typeFlags = flags
		addDebugCommentf("parseProto: Proto %d - typeFlags=0x%02X", protoIndex, flags)
		local typeSize, newPos = readVarInt(bytecode, pos)
		if not typeSize then print("Failed to read typeSize at", pos); return nil, pos end
		pos = newPos
		proto.typeSize = typeSize
		addDebugCommentf("parseProto: Proto %d - typeSize=%d", protoIndex, typeSize)
		if typeSize > 0 then
			pos = pos + typeSize
		end
	end
	local insnCount, newPos = readVarInt(bytecode, pos)
	if not insnCount then print("Failed to read insnCount at", pos); return nil, pos end
	pos = newPos
	proto.instructionCount = insnCount
	addDebugCommentf("parseProto: Proto %d - instructionCount=%d", protoIndex, insnCount)
	local wordsConsumed = 0
	local logicalIndex = 0
	while wordsConsumed < proto.instructionCount do
		if wordsConsumed % 1024 == 0 then pace() end
		local word = readU32(bytecode, pos)
		if not word then print("Failed to read instruction word at", pos); return nil, pos end
		local insn, meta, words = decodeInstruction(word, encodingKey)
		if not meta then
			print("Warning: Unknown opcode " .. tostring(insn.opcode) .. " at word position " .. tostring(wordsConsumed + 1)
				.. " (byte pos " .. tostring(pos) .. "). Stopping instruction parsing.")
			addDebugCommentf("parseProto: Proto %d - Unknown opcode %d at word %d, stopping parse", protoIndex, insn.opcode, wordsConsumed + 1)
			pos = pos + (proto.instructionCount - wordsConsumed) * 4
			break
		end
		local auxWord = nil
		if meta.aux then
			auxWord = readU32(bytecode, pos + 4)
			if not auxWord then print("Failed to read aux word at", pos + 4); return nil, pos end
			addDebugCommentf("parseProto: Proto %d - Instruction %d has aux word 0x%08X", protoIndex, logicalIndex, auxWord)
		end
		insn.aux = auxWord
		insn.meta = meta
		insn.pc = logicalIndex
		table.insert(proto.instructions, {insn = insn, aux = auxWord, meta = meta, wordPc = wordsConsumed + 1})
		logicalIndex = logicalIndex + 1
		pos = pos + 4
		wordsConsumed = wordsConsumed + 1
		if words == 2 then
			pos = pos + 4
			wordsConsumed = wordsConsumed + 1
		end
	end
	proto.logicalInstructionCount = logicalIndex
	addDebugCommentf("parseProto: Proto %d - Parsed %d logical instructions", protoIndex, logicalIndex)
	local constants, newPos = parseConstants(bytecode, pos, strings)
	if not newPos then print("Failed to parse constants at", pos); return nil, pos end
	pos = newPos
	for _, const in ipairs(constants) do
		table.insert(proto.constants, const)
	end
	addDebugCommentf("parseProto: Proto %d - Parsed %d constants", protoIndex, #constants)
	local childCount, newPos = readVarInt(bytecode, pos)
	if not childCount then print("Failed to read childCount at", pos); return nil, pos end
	pos = newPos
	proto.childCount = childCount
	addDebugCommentf("parseProto: Proto %d - childCount=%d", protoIndex, childCount)
	for k = 1, proto.childCount do
		local childId, newPos = readVarInt(bytecode, pos)
		if not childId then print("Failed to read childId at", pos); return nil, pos end
		pos = newPos
		table.insert(proto.children, childId)
		addDebugCommentf("parseProto: Proto %d - Child %d: protoId=%d", protoIndex, k, childId)
	end
	local lineDefined, newPos = readVarInt(bytecode, pos)
	if not lineDefined then print("Failed to read lineDefined at", pos); return nil, pos end
	pos = newPos
	proto.lineDefined = lineDefined
	addDebugCommentf("parseProto: Proto %d - lineDefined=%d", protoIndex, lineDefined)
	proto.lastLineDefined = 0
	local nameIdx, newPos = readVarInt(bytecode, pos)
	if not nameIdx then print("Failed to read nameIdx at", pos); return nil, pos end
	pos = newPos
	proto.name = nameIdx ~= 0 and strings[nameIdx] or nil
	addDebugCommentf("parseProto: Proto %d - name=%s", protoIndex, tostring(proto.name))
	local hasLineInfo = readU8(bytecode, pos)
	if not hasLineInfo then print("Failed to read hasLineInfo at", pos); return nil, pos end
	pos = pos + 1
	proto.hasLineInfo = hasLineInfo == 1
	addDebugCommentf("parseProto: Proto %d - hasLineInfo=%s", protoIndex, tostring(proto.hasLineInfo))
	if proto.hasLineInfo then
		local lineGapLog2 = readU8(bytecode, pos)
		if not lineGapLog2 then return nil, pos end
		pos = pos + 1
		local lineInfo = {}
		for pc = 1, insnCount do
			local delta = readU8(bytecode, pos)
			if not delta then return nil, pos end
			pos = pos + 1
			local last = pc > 1 and lineInfo[pc - 1] or 0
			lineInfo[pc] = bit_band(last + delta, 0xFF)
		end
		addDebugCommentf("parseProto: Proto %d - Parsed line info for %d instructions", protoIndex, insnCount)
		local intervals = bit_rshift(insnCount - 1, lineGapLog2) + 1
		local absLineInfo = {}
		local lastLine = 0
		for k = 1, intervals do
			local delta = readI32(bytecode, pos)
			if not delta then return nil, pos end
			pos = pos + 4
			lastLine = lastLine + delta
			absLineInfo[k] = lastLine
		end
		addDebugCommentf("parseProto: Proto %d - Parsed %d line intervals", protoIndex, intervals)
		local lineDefinedArr = {}
		for wordPc = 1, insnCount do
			lineDefinedArr[wordPc] = absLineInfo[bit_rshift(wordPc - 1, lineGapLog2) + 1] + lineInfo[wordPc]
		end
		proto.lineDefinedByWordPc = lineDefinedArr
		for _, insnEntry in ipairs(proto.instructions) do
			insnEntry.line = lineDefinedArr[insnEntry.wordPc]
		end
		if insnCount > 0 then
			proto.lastLineDefined = lineDefinedArr[insnCount]
			addDebugCommentf("parseProto: Proto %d - lastLineDefined=%d", protoIndex, proto.lastLineDefined)
		end
	end
	local hasDebugInfo = readU8(bytecode, pos)
	if not hasDebugInfo then print("Failed to read hasDebugInfo at", pos); return nil, pos end
	pos = pos + 1
	proto.hasDebugInfo = hasDebugInfo == 1
	addDebugCommentf("parseProto: Proto %d - hasDebugInfo=%s", protoIndex, tostring(proto.hasDebugInfo))
	if proto.hasDebugInfo then
		local localCount, newPos = readVarInt(bytecode, pos)
		if not localCount then return nil, pos end
		pos = newPos
		addDebugCommentf("parseProto: Proto %d - localCount=%d", protoIndex, localCount)
		for k = 1, localCount do
			local nameIdx, newPos = readVarInt(bytecode, pos)
			if not nameIdx then return nil, pos end
			pos = newPos
			local startPc, newPos = readVarInt(bytecode, pos)
			if not startPc then return nil, pos end
			pos = newPos
			local endPc, newPos = readVarInt(bytecode, pos)
			if not endPc then return nil, pos end
			pos = newPos
			local reg = readU8(bytecode, pos)
			if not reg then return nil, pos end
			pos = pos + 1
			local localName = nameIdx ~= 0 and strings[nameIdx] or nil
			local localObj = Local.new(reg, localName, startPc, endPc)
			table.insert(proto.locals, localObj)
			addDebugCommentf("parseProto: Proto %d - Local %d: name=%s, reg=%d, pc=%d-%d", protoIndex, k, tostring(localName), reg, startPc, endPc)
		end
		local upvalueCount, newPos = readVarInt(bytecode, pos)
		if not upvalueCount then return nil, pos end
		pos = newPos
		addDebugCommentf("parseProto: Proto %d - upvalueCount=%d", protoIndex, upvalueCount)
		for k = 1, upvalueCount do
			local nameIdx, newPos = readVarInt(bytecode, pos)
			if not nameIdx then return nil, pos end
			pos = newPos
			local upvalName = nameIdx ~= 0 and strings[nameIdx] or nil
			local upvalObj = Upvalue.new(k - 1, upvalName)
			table.insert(proto.upvalues, upvalObj)
			addDebugCommentf("parseProto: Proto %d - Upvalue %d: name=%s", protoIndex, k, tostring(upvalName))
		end
	end
	if version >= 11 then
		local feedbackCount, newPos = readVarInt(bytecode, pos)
		if not feedbackCount then return nil, pos end
		pos = newPos
		proto.feedbackCount = feedbackCount
		addDebugCommentf("parseProto: Proto %d - feedbackCount=%d", protoIndex, feedbackCount)
		proto.feedback = {}
		for _ = 1, proto.feedbackCount do
			local slotType = readU8(bytecode, pos)
			if not slotType then return nil, pos end
			pos = pos + 1
			local slotPc, newPos = readVarInt(bytecode, pos)
			if not slotPc then return nil, pos end
			pos = newPos
			table.insert(proto.feedback, {type = slotType, pc = slotPc})
			addDebugCommentf("parseProto: Proto %d - Feedback: type=%d, pc=%d", protoIndex, slotType, slotPc)
		end
	end
	addDebugCommentf("parseProto: Proto %d - Completed parsing, bytes consumed: %d", protoIndex, pos - startPos)
	return proto, pos
end
disassemble = function(bytecode, config)
	addDebugComment("disassemble: Starting disassembly")
	addDebugCommentf("disassemble: Bytecode length = %d bytes", #bytecode)
	local cfgParam = config or Config
	addDebugCommentf("disassemble: Debug mode = %s", tostring(cfgParam.debugMode))
	local encodingKey, keyErr = determineEncodingKey(bytecode, cfgParam)
	if encodingKey == nil then
		addDebugComment("disassemble: Failed to determine encoding key")
		return nil, keyErr or "failed to determine encoding key"
	end
	encodingKey = encodingKey or nil   -- false = plain (unencoded) bytecode
	addDebugCommentf("disassemble: Encoding key = %s", tostring(encodingKey))
	local pos = 0
	local version = readU8(bytecode, pos)
	if not version then
		addDebugComment("disassemble: Failed to read bytecode version")
		return nil, "failed to read bytecode version"
	end
	pos = pos + 1
	addDebugCommentf("disassemble: Bytecode version = %d", version)
	if version == 0 then
		local len, newPos = readVarInt(bytecode, pos)
		local errorMsg = len and bytecode:sub(newPos + 1, newPos + len) or "compiler returned an error chunk"
		addDebugCommentf("disassemble: Compiler error: %s", errorMsg)
		return nil, errorMsg
	end
	local minVer = (cfgParam and cfgParam.supportedVersions and cfgParam.supportedVersions.min) or Config.supportedVersions.min or 3
	local maxVer = (cfgParam and cfgParam.supportedVersions and cfgParam.supportedVersions.max) or Config.supportedVersions.max or 11
	if version < minVer or version > maxVer then
		addDebugCommentf("disassemble: Unsupported version %d (supported: %d-%d)", version, minVer, maxVer)
		return nil, "unsupported bytecode version: " .. tostring(version)
	end
	local typesVersion = 0
	if version >= 4 then
		typesVersion = readU8(bytecode, pos)
		if not typesVersion then
			addDebugComment("disassemble: Failed to read types version")
			return nil, "failed to read types version"
		end
		pos = pos + 1
		addDebugCommentf("disassemble: Types version = %d", typesVersion)
	end
	local stringCount, newPos = readVarInt(bytecode, pos)
	if not stringCount then
		addDebugComment("disassemble: Failed to read string count")
		return nil, "failed to read string count"
	end
	pos = newPos
	addDebugCommentf("disassemble: String count = %d", stringCount)
	local strings = {}
	for i = 1, stringCount do
		local len, newPos = readVarInt(bytecode, pos)
		if not len then break end
		pos = newPos
		strings[i] = bytecode:sub(pos + 1, pos + len)
		pos = pos + len
	end
	local userdataTypeNames = {}
	if typesVersion == 3 then
		addDebugComment("disassemble: Reading userdata type names")
		local idx = readU8(bytecode, pos)
		if not idx then
			addDebugComment("disassemble: Failed to read userdata type name index")
			return nil, "failed to read userdata type name index"
		end
		pos = pos + 1
		while idx ~= 0 do
			local strIdx, newPos = readVarInt(bytecode, pos)
			if not strIdx then
				addDebugComment("disassemble: Failed to read userdata type name string ref")
				return nil, "failed to read userdata type name string ref"
			end
			pos = newPos
			if strIdx ~= 0 then
				userdataTypeNames[idx] = strings[strIdx] or ""
				addDebugCommentf("disassemble: UserdataType[%d] = %s", idx, userdataTypeNames[idx])
			end
			idx = readU8(bytecode, pos)
			if not idx then
				addDebugComment("disassemble: Failed to read userdata type name index")
				return nil, "failed to read userdata type name index"
			end
			pos = pos + 1
		end
	end
	local protoCount, newPos = readVarInt(bytecode, pos)
	if not protoCount then
		addDebugComment("disassemble: Failed to read proto count")
		return nil, "failed to read proto count"
	end
	pos = newPos
	addDebugCommentf("disassemble: Proto count = %d", protoCount)
	local deserializer = {
		strings = strings,
		isTyped = typesVersion > 0
	}
	local protos = {}
	for i = 1, protoCount do
		addDebugCommentf("disassemble: Parsing proto %d/%d", i, protoCount)
		local protoEnd = nil
		if version >= 12 then
			local size, afterSize = readVarInt(bytecode, pos)
			if not size then return nil, "failed to read size of proto " .. tostring(i - 1) end
			pos = afterSize
			protoEnd = pos + size
		end
		local proto, newPos = parseProto(bytecode, pos, strings, i - 1, typesVersion, version, deserializer, encodingKey)
		if proto and protoEnd then newPos = protoEnd end   -- skips the v12 inline cost and anything newer we don't read
		if not proto then
			addDebugCommentf("disassemble: Failed to parse proto %d at position %d", i - 1, pos)
			return nil, "failed to parse proto " .. tostring(i - 1) .. " at position " .. tostring(pos)
		end
		protos[i] = proto
		pos = newPos
	end
	local entryPoint, newPos = readVarInt(bytecode, pos)
	if not entryPoint then
		addDebugComment("disassemble: Failed to read entry proto")
		return nil, "failed to read entry proto"
	end
	pos = newPos
	addDebugCommentf("disassemble: Entry point = proto %d", entryPoint)
	local entryProto = protos[(entryPoint or 0) + 1]
	addDebugCommentf("disassemble: Disassembly complete, total bytes processed: %d", pos)
	return {
		bytecode = bytecode,
		encodingKey = encodingKey,
		version = version,
		typesVersion = typesVersion,
		strings = strings,
		userdataTypeNames = userdataTypeNames,
		protoCount = protoCount,
		protos = protos,
		entryPoint = entryPoint,
		entryProto = entryProto,
		position = pos,
		config = cfgParam,
	}
end
local Module = {
	decompile = decompiled,             -- (script or bytecode string) -> source text
	disassemble = disassemble,          -- (bytecode string) -> decoded table
	listing = generateDisassemblyText,  -- (decoded table) -> disassembly text with constants and line numbers
	getBytecode = getBytecode,
	config = Config,
	setYield = function(fn) yieldHook = fn end,
}
if LOAD_MODE ~= "module" and getgenv then
	getgenv().decompile = decompiled
	getgenv().disassemble = disassemble
end
return Module
