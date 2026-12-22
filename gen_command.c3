module clip;

attrdef @Long(x) = @tag("clip.long", x);
attrdef @Short(x) = @tag("clip.short", x);
attrdef @Flag = @tag("clip.flag", null);
attrdef @Desc(x) = @tag("clip.desc", x);
attrmacro @ValueEnum = @tag("clip.value_enum", true);

<* @require $start <= $end *>
macro @_char_in(char $c, char $start, char $end) @private
{
    $switch $c:
        $case $start..$end:
            return true;
        $default:
            return false;
    $endswitch
}

macro @is_upper(char $c) => @_char_in($c, 'A', 'Z');
macro @is_lower(char $c) => @_char_in($c, 'a', 'z');
macro @is_digit(char $c) => @_char_in($c, '0', '9');

macro @to_lower(char $c)
{
    $if @is_upper($c):
        return $c - 'A' + 'a';
    $else
        return $c;
    $endif
}

macro @str_kebabcase(String $str) @local
{
    var $res = "";
    $foreach $index, $c : $str:
        $switch $c:
            $case '\\':
            $case '/':
            $case '-':
            $case '.':
            $case '_':
            $case ' ':
            $case '\t':
            $case '\n':
            $case '\r':
                $if $res.len > 0 &&& $res[^1] != '-':
                    $res = $res +++ '-';
                $endif
            $default:
                $switch:
                    $case $index == 0:
                        $res = $res +++ @to_lower($c);
                    $case @is_upper($c):
                        var $prev = $str[$index - 1];
                        $switch:
                            $case @is_digit($prev):
                            $case @is_lower($prev):
                                $res = $res +++ '-' +++ @to_lower($c);
                            $case $index < $str.len - 1:
                                var $next = $str[$index + 1];
                                $if @is_upper($prev) &&& @is_lower($next):
                                    $res = $res +++ '-' +++ @to_lower($c);
                                $else
                                    $res = $res +++ @to_lower($c);
                                $endif
                            $default:
                                $res = $res +++ @to_lower($c);
                        $endswitch
                    $default:
                        $res = $res +++ @to_lower($c);
                $endswitch
        $endswitch
    $endforeach
    $if $res.len > 0 &&& $res[^1] == '-':
        $res = $res[..^2];
    $endif
    return $res;
}

// c3fmt off
<*
 Gen command from type

 ## Example:
 ```c3
 struct Options
 {
	String host @Desc("Server host");
	int port @Short('p') @Desc("Server port");
	bool help @Short('h') @Flag @Desc("Show help");
 }
 
 fn void display_help(Command* command)
 {
	io::printn(command.desc);
	io::printn();
	io::printn("Usage: program [OPTIONS]");
	io::printn();
	command.print_options();
 }

 fn void main(String[] args)
 {
	Command command = clip::gen_command(mem, "desc", Options);
	defer command.free();

	ParseResult result = command.parse(mem, args);
	defer result.free();

	String? host = result.get("host");
	int? port = result.get("port", int);
	bool help = result.has("help");
 }
 ```

 @param [&inout] allocator : "The allocator to use"
 @param desc : "The description of the command"
 @param $Type : "The target type"

 @require $Type::kind == STRUCT : "Type must is a struct"
*>
macro gen_command(Allocator allocator, String desc, $Type)
{
	Command command;
	command.init(allocator, desc);
	$foreach $x : $Type::members:
		String $long_name;
		$if $x.has_tag("clip.long"):
			$long_name = $x.get_tag("clip.long");
		$else
			$long_name = @str_kebabcase($x.name);
		$endif

		char $short_name = '\0';
		$if $x.has_tag("clip.short"):
			$short_name = $x.get_tag("clip.short");
		$endif

		String $desc;
		$if $x.has_tag("clip.desc"):
			$desc = $x.get_tag("clip.desc");
		$endif

        String[] $possible = {};
        $if $x.has_tag("clip.value_enum") &&& $x.get_tag("clip.value_enum") &&& $x.type.kind == ENUM:
            $foreach $v : $x.type.values:
                $possible = $possible +++ @str_replace(@str_snakecase($v.description), "_", "-");
            $endforeach
        $endif

		command.add_option($x.name, $long_name, $desc, $short_name, $x.has_tag("clip.flag"), $possible);
	$endforeach
	return command;
}