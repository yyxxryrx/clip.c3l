module clip;
import std::io;
import std::collections::list;
import std::collections::map;


<* The option in `map`, other things in `ext` *>
struct ParseResult (Printable)
{
    List{String} ext;
    HashMap{String, String} map;
}

fn sz? ParseResult.to_format(&self, Formatter* formatter) @dynamic => formatter.printf("{ map: %s, ext: %s }", self.map, self.ext);

<*
 Determine whether the key exists

 @param key : "The key of value"
*>
fn bool ParseResult.has(&self, String key) => self.map.has_key(key);

<*
 Get the value by key

 return the raw string if the `$Type` is `String`

 ## Example:
 ```c3
 String? host = parse_result.get("host");
 int? port = parse_result.get("port", int);
 ```

 @param key : "The key of value"
 @param $Type : "The value type"

 @require types::is_same($Type, String) ||| $defined($Type.from_str(&&($Type){}, "")!) : "Must define from_str method"
*>
macro ParseResult.get(&self, String key, $Type = String)
{
    $Typefrom($Type) ret;
    $if types::is_same($Type, String):
        ret = self.map.get(key)!;
    $else
        ret.from_str(self.map.get(key))!;
    $endif
    return ret;
}

fn void ParseResult.free(&self)
{
    self.map.free();
    self.ext.free();
}

struct Option (Printable)
{
    String key, desc, long_name;
    char short_name;
    bool is_flag;
    String[] possible_value;
}

fn sz? Option.to_format(&self, Formatter* formatter) @dynamic
{
    sz n = 0;
    if (self.long_name != "") n += formatter.printf("--%s", self.long_name)!;
    if (self.long_name != "" && self.short_name != 0) n += formatter.print(", ")!;
    if (self.short_name != 0) n += formatter.printf("-%c", self.short_name)!;
    return n;
}

struct Command
{
    String desc;
    List{Option} options;
    String curr;
}

<*
 Initialize the command

 @param [&inout] allocator : "The allocator to use"
 @param desc : "The description of the command"
*>
fn Command* Command.init(&self, Allocator allocator, String desc)
{
    *self = {};
    self.desc = desc;
    self.options.init(allocator);
    return self;
}

<*
 @param key : "The key of this option"
 @param desc : "Description of this option"
 @param long_name : "The long name"
 @param short_name : "The short name"
 @param is_flag : "Is a flag option"

 @require long_name != "" || short_name != '\0' : "Cannot long and short all are empty"
*>
fn Command* Command.add_option(
    &self,
    String key,
    String long_name = "",
    String desc = "",
    char short_name = '\0',
    bool is_flag = false,
    String[] possible_value = {}
)
{
    self.options.push(
        { .key = key, .desc = desc, .long_name = long_name, .short_name = short_name, .is_flag = is_flag, .possible_value = possible_value }
    );
    return self;
}

faultdef NOT_FOUND;

fn Option? find_option_with_short(Command* command, char short_name) @local
{
    foreach (option : command.options)
    {
        if (option.short_name == short_name) return option;
    }
    return NOT_FOUND~;
}

fn Option? find_option_with_long(Command* command, String long_name) @local
{
    foreach (option : command.options)
    {
        if (option.long_name == long_name) return option;
    }
    return NOT_FOUND~;
}

excuse NOT_INVALID;
fn void? set(HashMap{String, String}* map, Option option, String value) @private
{
    if (option.possible_value && !array::contains(option.possible_value, value)) return NOT_INVALID~;
    map.set(option.key, value);
}

faultdef NOT_E;

<*
 @param [&inout] allocator : "The allocator to use"
 @param [in] args : "The args"
*>
fn ParseResult? Command.parse(&self, Allocator allocator, String[] args) => @pool()
{
    List{String} ext;
    HashMap{String, String} map;
    ext.init(allocator);
    map.init(allocator);
    String[] arguments = args[1..];

    for (int index = 0; index < arguments.len; index++)
    {
        String argument = arguments[index];
        self.curr = argument;
        if (argument.starts_with("--"))
        {
            String name = argument[2..];
            String value;
            if (name.contains_char('='))
            {
                String[] seg = name.tsplit("=", 2);
                name = seg[0];
                value = seg[1];
            }
            Option option = find_option_with_long(self, name)!;
            if (option.is_flag)
            {
                set(&map, option, "")!;
                continue;
            }

            if (value != "")
            {
                set(&map, option, value)!;
                continue;
            }

            if (index + 1 >= (int)arguments.len) return NOT_E~;

            index++;
            value = arguments[index];
            set(&map, option, value)!;
        }
        else if (argument.starts_with("-"))
        {
            bool first = true;
            foreach (char c : argument[1..])
            {
                Option option = find_option_with_short(self, c)!;
                if (option.is_flag)
                {
                    set(&map, option, "")!;
                    continue;
                }

                if (!first) return NOT_E~;
                if (index + 1 >= (int)arguments.len) return NOT_E~;

                index++;
                String value = arguments[index];
                set(&map, option, value)!;
            }
        }
        else
        {
            ext.push(argument);
        }
    }

    return { .map = map, .ext = ext };
}

fn void Command.free(&self) => self.options.free();

fn String char.repeat(self, Allocator allocator, sz len)
{
    char[]? str = alloc::alloc_array_try(allocator, char, len);
    if (catch str) return "".copy(allocator);
    foreach (&c : str) *c = self;
    return (String)str;
}

fn String char.trepeat(self, sz len) => self.repeat(tmem, len);

fn void Command.print_options(&self) => @pool()
{
    io::printn("Options:");
    String[] arr = mem::temp_array(String, self.options.len());
    sz max_length;
    foreach (index, option : self.options)
    {
        String short_name = option.short_name ? string::format(tmem, "-%c, ", option.short_name) : "";
        String value      = option.is_flag ? "" : string::format(tmem, " <%s>", option.long_name.replace(tmem, "-", "_").to_upper_tcopy());
        arr[index] = string::format(tmem, "  %s--%s%s", short_name, option.long_name, value);
        max_length = max(max_length, arr[index].len);
    }
    foreach (index, item : arr)
    {
        Option option   = self.options[index];
        String possible = option.possible_value ? string::tformat(" [possible: %s]", string::tjoin(option.possible_value, ", ")) : "";
        io::printfn("%s%s  %s%s", item, ' '.trepeat(max_length - item.len), option.desc, possible);
    }
}