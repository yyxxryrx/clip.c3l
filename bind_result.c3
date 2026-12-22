module clip;

attrdef @Default(x) = @tag("clip.default", x);

excuse VALUE_NOT_FOUND;

<*
 @require Type::kind == ENUM
*>
fn Type? from_name(String name) <Type> @local
{
    $foreach $v : Type::values:
        if (@str_replace(@str_snakecase($v.description), "_", "-") == name) return $v;
    $endforeach
    return VALUE_NOT_FOUND~;
}

// c3fmt off
<*
 Bind value to the type

 ## Example:
 ```c3
 struct Options
 {
	String host @Default("localhost");
	int port @Short('p');
	bool help @Short('h') @Flag;
 }

 fn void main(String[] args)
 {
	Command command = clip::gen_command(mem, "", Options);
	defer command.free();

	ParseResult result = command.parse(mem, args);
	defer result.free();

	Options? options = result.bind(Options);
 }
 ```

 @param $Type : "Target type"
*>
macro ParseResult.bind(&self, $Type)
{
	$Typefrom($Type) res;
	$foreach $x : $Type::members:
		$switch:
			$case $x.has_tag("clip.flag"):
				res.$eval($x.name) = self.has($x.name);
			$case $x.has_tag("clip.value_enum") &&& $x.get_tag("clip.value_enum") &&& $x.type.kind == ENUM:
				$if $x.has_tag("clip.default"):
					if (self.has($x.name))
					{
						res.$eval($x.name) = from_name{$x.type}(self.get($x.name)) ?? $x.get_tag("clip.default");
					}
					else
					{
						res.$eval($x.name) = $x.get_tag("clip.default");
					}
				$else
					if (self.has($x.name)) res.$eval($x.name) = from_name{$x.type}(self.get($x.name))!;
				$endif
			$case $x.has_tag("clip.default"):
				if (self.has($x.name))
				{
					res.$eval($x.name) = self.get($x.name, $x.type) ?? $x.get_tag("clip.default");
				} 
				else 
				{
					res.$eval($x.name) = $x.get_tag("clip.default");
				}
			$default:
				if (self.has($x.name)) res.$eval($x.name) = self.get($x.name, $x.type)!;
		$endswitch
	$endforeach
	return res;
}