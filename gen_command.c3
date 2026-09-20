module clip;

attrdef @Long(x) = @tag("clip.long", x);
attrdef @Short(x) = @tag("clip.short", x);
attrdef @Flag = @tag("clip.flag", null);

macro @str_kebabcase(String $str) @local
{
	var $res = "";
	$foreach $c : $str:
		$if $c == '_':
			$res = $res +++ '-';
		$else
			$res = $res +++ $c;
		$endif
	$endforeach
	return $res;
}

// c3fmt off
<*
 Gen command from type

 ## Example:
 ```c3
 struct Options
 {
	String host;
	int port @Short('p');
	bool help @Short('h') @Flag;
 }

 fn void main(String[] args)
 {
	Command command = clip::gen_command(mem, "", Options);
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
			$long_name = @str_lower(@str_kebabcase($x.name));
		$endif

		char $short_name = '\0';
		$if $x.has_tag("clip.short"):
			$short_name = $x.get_tag("clip.short");
		$endif

		command.add_option($x.name, $long_name, $short_name, $x.has_tag("clip.flag"));
	$endforeach
	return command;
}

