-- Read the amount from the ₹ line first, so the status bar's battery number is never taken as the amount,
-- and when a history receipt (with its UPI transaction ID) matches one already logged from the
-- "Paid to" screen (which has none), fill in the ID instead of logging it twice.

create or replace function public.parse_receipt(receipt text, tz text default 'Asia/Kolkata')
returns jsonb language plpgsql stable set search_path to '' as $function$
declare
  t text := replace(coalesce(receipt, ''), E'\r', '');
  lines text[] := regexp_split_to_array(t, E'\n');
  n int := coalesce(array_length(lines, 1), 0);
  ln text; nxt text; i int; j int; near_clock boolean;
  amt text; amount_paise bigint; payee text; upi text; txn text; m text[];
  paid timestamptz; status text := 'completed'; direction text := 'debit'; conf real := 0;
  num constant text := '([0-9]{1,3}(?:,[0-9]{2,3})+(?:\.[0-9]{1,2})?|[0-9]{1,7}(?:\.[0-9]{1,2})?)';
begin
  if t ~* '\m(failed|declined)\M' then status := 'failed';
  elsif t ~* '\m(pending|processing)\M' then status := 'pending'; end if;
  if t ~* 'received from' then direction := 'credit'; end if;

  -- 1. a line that is just the amount with its rupee sign (or how OCR misreads it)
  for i in 1 .. n loop
    ln := btrim(lines[i]);
    m := regexp_match(ln, '^(?:₹|Rs\.?|INR|%|Z|R|\*)\s?' || num || '$');
    if m is not null then amt := m[1]; exit; end if;
  end loop;
  -- 2. a rupee amount inside a line
  if amt is null then
    m := regexp_match(t, '(?:₹|Rs\.?|INR)\s?' || num);
    if m is not null then amt := m[1]; end if;
  end if;
  -- 3. a bare number on its own line, but not the status bar (the clock and battery at the top)
  if amt is null then
    for i in 1 .. n loop
      ln := btrim(lines[i]);
      m := regexp_match(ln, '^' || num || '$');
      if m is null then continue; end if;
      near_clock := false;
      for j in greatest(1, i - 3) .. i - 1 loop
        if btrim(lines[j]) ~ '^[0-9]{1,2}:[0-9]{2}$' then near_clock := true; end if;
      end loop;
      if near_clock or ln ~ '^[0-9]{12}$' then continue; end if;
      amt := m[1]; exit;
    end loop;
  end if;
  if amt is not null then
    amount_paise := round(replace(amt, ',', '')::numeric * 100)::bigint;
    if amount_paise <= 0 then amount_paise := null; end if;
  end if;

  for i in 1 .. n loop
    ln := btrim(lines[i]);
    m := regexp_match(ln, '^(?:paid to|to|received from|from)\s*:?\s+(.+)$', 'i');
    if m is not null and m[1] !~* 'pocket money|bank|@' then payee := btrim(m[1]); exit; end if;
    if ln ~* '^(paid to|to|received from)\s*:?$' and i < n then
      nxt := btrim(lines[i + 1]);
      if nxt <> '' then payee := nxt; exit; end if;
    end if;
  end loop;

  m := regexp_match(t, '([A-Za-z0-9._-]{2,}@[A-Za-z]{2,})');
  if m is not null then upi := lower(m[1]); end if;

  m := regexp_match(t, 'UPI transaction ID\s*:?\s*([0-9]{12})', 'i');
  if m is null then m := regexp_match(t, '(?:^|\s)([0-9]{12})(?:\s|$)'); end if;
  if m is not null then txn := m[1]; end if;

  m := regexp_match(t, '([0-9]{1,2})\s+([A-Za-z]{3})[a-z]*,?\s+([0-9]{4}),?\s+(?:at\s+)?([0-9]{1,2}):([0-9]{2})\s*([AaPp][Mm])');
  if m is null then
    m := regexp_match(t, '([0-9]{1,2})\s+([A-Za-z]{3})[a-z]*,?\s+(?:at\s+)?([0-9]{1,2}):([0-9]{2})\s*([AaPp][Mm])');
    if m is not null then m := array[m[1], m[2], extract(year from now() at time zone tz)::text, m[3], m[4], m[5]]; end if;
  end if;
  if m is not null then
    begin
      paid := (to_timestamp(m[1] || ' ' || initcap(m[2]) || ' ' || m[3] || ' ' || m[4] || ':' || m[5] || ' ' || upper(m[6]), 'DD Mon YYYY HH12:MI AM')::timestamp) at time zone tz;
      if paid > now() + interval '1 day' then paid := paid - interval '1 year'; end if;
    exception when others then paid := null; end;
  end if;

  if amount_paise is not null then conf := conf + 0.5; end if;
  if paid is not null then conf := conf + 0.2; end if;
  if payee is not null then conf := conf + 0.15; end if;
  if txn is not null then conf := conf + 0.15; end if;

  return jsonb_build_object('amount_paise', amount_paise, 'direction', direction, 'payee_name', payee, 'payee_upi', upi,
    'paid_at', paid, 'status', status, 'upi_txn_id', txn, 'confidence', conf);
end $function$;

create or replace function public.ingest_receipt(uid uuid, receipt text, src text)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare
  p jsonb; log_id uuid; pay_id uuid; rule_cat uuid; cat_name text; state text; conf real; tz text;
  amount bigint; payee text; upi text; txn text; paid timestamptz; msg text;
begin
  select coalesce(s.tz, 'Asia/Kolkata') into tz from public.cycle_settings s where s.user_id = uid;
  p := public.parse_receipt(receipt, coalesce(tz, 'Asia/Kolkata'));
  insert into public.receipt_log (user_id, raw_text, source, result) values (uid, receipt, src, p) returning id into log_id;

  amount := (p->>'amount_paise')::bigint; payee := p->>'payee_name'; upi := p->>'payee_upi'; txn := p->>'upi_txn_id';
  paid := coalesce((p->>'paid_at')::timestamptz, now()); conf := (p->>'confidence')::real;

  if amount is null then
    return jsonb_build_object('ok', false, 'message', 'Couldn''t read the amount. Open Pocket Money to add it.');
  end if;
  if p->>'status' = 'failed' then
    return jsonb_build_object('ok', false, 'message', 'That payment failed, so it isn''t counted.');
  end if;
  if txn is not null and exists (select 1 from public.payments where user_id = uid and upi_txn_id = txn) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'message', 'Already logged.');
  end if;
  -- the same payment logged earlier from the "Paid to" screen, which shows no transaction ID
  if txn is not null then
    update public.payments set upi_txn_id = txn, payee_upi = coalesce(payee_upi, upi)
     where id = (select id from public.payments where user_id = uid and upi_txn_id is null and amount_paise = amount
                   and direction = p->>'direction' and abs(extract(epoch from paid_at - paid)) < 180
                 order by abs(extract(epoch from paid_at - paid)) limit 1)
    returning id into pay_id;
    if pay_id is not null then
      update public.receipt_log set payment_id = pay_id where id = log_id;
      return jsonb_build_object('ok', true, 'duplicate', true, 'payment_id', pay_id, 'message', 'Already logged.');
    end if;
  end if;
  if txn is null and exists (select 1 from public.payments where user_id = uid and amount_paise = amount
      and direction = p->>'direction' and abs(extract(epoch from paid_at - paid)) < 180) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'message', 'Already logged.');
  end if;

  select r.category_id into rule_cat from public.payee_rules r
   where r.user_id = uid and ((r.match_kind = 'upi_id' and upi is not null and r.value = upi)
      or (r.match_kind = 'name_contains' and payee is not null and payee ilike '%' || r.value || '%'))
   order by (r.match_kind = 'upi_id') desc limit 1;

  if src in ('back_tap', 'share') and conf >= 0.7 then state := 'auto_logged';
  elsif conf < 0.7 or rule_cat is null then state := 'needs_category';
  else state := 'to_confirm'; end if;

  insert into public.payments (user_id, amount_paise, direction, payee_name, payee_upi, paid_at, status, upi_txn_id,
      category_id, category_source, inbox_state, source, confidence, raw_text)
  values (uid, amount, p->>'direction', payee, upi, paid, p->>'status', txn,
      rule_cat, case when rule_cat is null then null else 'rule' end, state, src, conf, receipt)
  returning id into pay_id;
  update public.receipt_log set payment_id = pay_id where id = log_id;

  select name into cat_name from public.categories where id = rule_cat;
  msg := '₹' || to_char(amount / 100.0, 'FM99,99,99,990.##') || coalesce(case when p->>'direction' = 'credit' then ' from ' else ' to ' end || payee, '')
       || coalesce(' · ' || cat_name, '');
  if state = 'needs_category' and conf < 0.7 then msg := msg || ' · saved, check it in the Inbox'; end if;
  return jsonb_build_object('ok', true, 'payment_id', pay_id, 'inbox_state', state, 'message', rtrim(msg, '.'));
end $function$;
