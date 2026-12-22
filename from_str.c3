module clip;

fn void? int.from_str(&self, String s)
{
    *self = s.to_int()!;
}

fn void? char.from_str(&self, String s)
{
    *self = s.to_char()!;
}

fn void? uint.from_str(&self, String s)
{
    *self = s.to_uint()!;
}

fn void? ichar.from_str(&self, String s)
{
    *self = s.to_ichar()!;
}

fn void? long.from_str(&self, String s)
{
    *self = s.to_long()!;
}

fn void? ulong.from_str(&self, String s)
{
    *self = s.to_ulong()!;
}

fn void? short.from_str(&self, String s)
{
    *self = s.to_short()!;
}

fn void? ushort.from_str(&self, String s)
{
    *self = s.to_ushort()!;
}

fn void? int128.from_str(&self, String s)
{
    *self = s.to_int128()!;
}

fn void? uint128.from_str(&self, String s)
{
    *self = s.to_uint128()!;
}

fn void? float.from_str(&self, String s)
{
    *self = s.to_float()!;
}

fn void? double.from_str(&self, String s)
{
    *self = s.to_double()!;
}