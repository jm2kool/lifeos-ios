-- Vision sometimes reads the large ₹ as a dot or other symbol ("·1"), so accept one or two
-- symbols before the amount on its own line. Applied as a text replace of parse_receipt.
do $$
declare d text;
begin
  d := pg_get_functiondef('public.parse_receipt(text,text)'::regprocedure);
  d := replace(d, $q$'^(?:₹|Rs\.?|INR|%|Z|R|\*)\s?'$q$, $q$'^(?:₹|Rs\.?|INR|Z|R|[^[:alnum:][:space:]]{1,2})\s?'$q$);
  execute d;
end $$;
