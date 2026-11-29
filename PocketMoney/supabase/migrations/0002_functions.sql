-- Pocket Money: receipt parser, receipt logging, the money engine and the widget summary.

-- ---------- parse a Google Pay receipt's text into fields, with a confidence score ----------
create or replace function public.parse_receipt(receipt text, tz text default 'Asia/Kolkata')
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  t text := replace(coalesce(receipt, ''), E'\r', '');
  lines text[] := regexp_split_to_array(t, E'\n');
  ln text; nxt text; i int;
  amt text; amount_paise bigint; payee text; upi text; txn text; m text[];
  paid timestamptz; status text := 'completed'; direction text := 'debit'; conf real := 0;
begin
  if t ~* '\m(failed|declined)\M' then status := 'failed';
  elsif t ~* '\m(pending|processing)\M' then status := 'pending'; end if;
  if t ~* 'received from' then direction := 'credit'; end if;

  -- amount: the line that is only an amount (the big number on the receipt), else the first ₹ amount
  for i in 1 .. coalesce(array_length(lines, 1), 0) loop
    ln := btrim(lines[i]);
    m := regexp_match(ln, '^(?:₹|Rs\.?|INR|%|Z|R)?\s?([0-9]{1,3}(?:,[0-9]{2,3})*(?:\.[0-9]{1,2})?|[0-9]{1,6}(?:\.[0-9]{1,2})?)$');
    if m is not null then amt := m[1]; exit; end if;
  end loop;
  if amt is null then
    m := regexp_match(t, '(?:₹|Rs\.?|INR)\s?([0-9][0-9,]*(?:\.[0-9]{1,2})?)');
    if m is not null then amt := m[1]; end if;
  end if;
  if amt is not null then
    amount_paise := round(replace(amt, ',', '')::numeric * 100)::bigint;
    if amount_paise <= 0 then amount_paise := null; end if;
  end if;

  -- payee: "To NAME" / "Paid to NAME" / "Received from NAME", or the line after one of those labels
  for i in 1 .. coalesce(array_length(lines, 1), 0) loop
    ln := btrim(lines[i]);
    m := regexp_match(ln, '^(?:paid to|to|received from|from)\s*:?\s+(.+)$', 'i');
    if m is not null and m[1] !~* 'pocket money|bank|@' then payee := btrim(m[1]); exit; end if;
    if ln ~* '^(paid to|to|received from)\s*:?$' and i < array_length(lines, 1) then
      nxt := btrim(lines[i + 1]);
      if nxt <> '' then payee := nxt; exit; end if;
    end if;
  end loop;

  m := regexp_match(t, '([A-Za-z0-9._-]{2,}@[A-Za-z]{2,})');
  if m is not null then upi := lower(m[1]); end if;

  m := regexp_match(t, 'UPI transaction ID\s*:?\s*([0-9]{12})', 'i');
  if m is null then m := regexp_match(t, '(?:^|\s)([0-9]{12})(?:\s|$)'); end if;
  if m is not null then txn := m[1]; end if;

  -- time: "28 Nov 2026, 4:42 pm" or "28 Nov, 4:42 pm"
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
end $$;

-- ---------- save a receipt for a user: dedupe, payee rules, inbox state ----------
create or replace function public.ingest_receipt(uid uuid, receipt text, src text)
returns jsonb language plpgsql security definer set search_path = '' as $$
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
  if txn is null and exists (select 1 from public.payments where user_id = uid and amount_paise = amount
      and lower(coalesce(payee_name, '')) = lower(coalesce(payee, '')) and date_trunc('minute', paid_at) = date_trunc('minute', paid)) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'message', 'Already logged.');
  end if;

  select r.category_id into rule_cat from public.payee_rules r
   where r.user_id = uid and ((r.match_kind = 'upi_id' and upi is not null and r.value = upi)
      or (r.match_kind = 'name_contains' and payee is not null and payee ilike '%' || r.value || '%'))
   order by (r.match_kind = 'upi_id') desc limit 1;

  -- a confident read from a Shortcut is saved straight away and only shown in the Inbox to glance at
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
end $$;
revoke all on function public.ingest_receipt(uuid, text, text) from public, anon, authenticated;

-- ---------- Shortcuts call this with the log-only device token; no sign-in needed ----------
create or replace function public.log_receipt(token text, receipt text, source text default 'back_tap')
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid; tid uuid;
begin
  select d.user_id, d.id into uid, tid from public.device_tokens d
   where d.token_hash = encode(extensions.digest(token, 'sha256'), 'hex') and d.scope = 'log' and d.revoked_at is null;
  if uid is null then
    return jsonb_build_object('ok', false, 'message', 'This Shortcut''s key isn''t valid. Make a new one in Pocket Money settings.');
  end if;
  update public.device_tokens set last_used_at = now() where id = tid;
  return public.ingest_receipt(uid, receipt, case when source = 'share' then 'share' else 'back_tap' end);
end $$;
revoke all on function public.log_receipt(text, text, text) from public;
grant execute on function public.log_receipt(text, text, text) to anon, authenticated;

-- ---------- the app calls this for a screenshot imported inside it ----------
create or replace function public.log_receipt_self(receipt text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  return public.ingest_receipt(auth.uid(), receipt, 'app');
end $$;
revoke all on function public.log_receipt_self(text) from public, anon;
grant execute on function public.log_receipt_self(text) to authenticated;

-- ---------- make a Shortcut or widget key; the token is shown once, only its hash is kept ----------
create or replace function public.create_device_token(label text, scope text)
returns text language plpgsql security definer set search_path = '' as $$
declare tok text;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  if scope not in ('log', 'read') then raise exception 'Unknown scope'; end if;
  tok := 'pm_' || scope || '_' || encode(extensions.gen_random_bytes(24), 'hex');
  insert into public.device_tokens (user_id, label, scope, token_hash)
  values (auth.uid(), label, scope, encode(extensions.digest(tok, 'sha256'), 'hex'));
  return tok;
end $$;
revoke all on function public.create_device_token(text, text) from public, anon;
grant execute on function public.create_device_token(text, text) to authenticated;

-- ---------- the money engine ----------
-- the reset date in a month, moved to the month's last day when the month is shorter
create or replace function public.reset_date(y int, mo int, day int)
returns date language sql immutable set search_path = '' as $$
  select make_date(y, mo, least(day, extract(day from (make_date(y, mo, 1) + interval '1 month - 1 day'))::int));
$$;

create or replace function public.summary_for(uid uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  s public.cycle_settings; today date; this_reset date; cstart date; nreset date; days_left int;
  base bigint; since timestamptz; spent bigint; received bigint; bal bigint; aside bigint; today_spent bigint; safe bigint;
begin
  select * into s from public.cycle_settings where user_id = uid;
  if s is null then return jsonb_build_object('set_up', false); end if;
  today := (now() at time zone s.tz)::date;
  this_reset := public.reset_date(extract(year from today)::int, extract(month from today)::int, s.reset_day);
  if today >= this_reset then
    cstart := this_reset;
    nreset := public.reset_date(extract(year from today + interval '1 month')::int, extract(month from today + interval '1 month')::int, s.reset_day);
  else
    cstart := public.reset_date(extract(year from today - interval '1 month')::int, extract(month from today - interval '1 month')::int, s.reset_day);
    nreset := this_reset;
  end if;
  days_left := greatest(nreset - today, 1);

  -- in the first cycle the balance starts from what was left when you began
  if s.started_at is not null and (s.started_at at time zone s.tz)::date >= cstart then
    base := coalesce(s.start_balance_paise, s.reset_amount_paise); since := s.started_at;
  else
    base := s.reset_amount_paise; since := (cstart::timestamp at time zone s.tz);
  end if;

  select coalesce(sum(amount_paise) filter (where direction = 'debit'), 0), coalesce(sum(amount_paise) filter (where direction = 'credit'), 0)
    into spent, received from public.payments where user_id = uid and status <> 'failed' and paid_at >= since;
  bal := base - spent + received;

  select coalesce(sum(amount_paise), 0) into today_spent from public.payments
   where user_id = uid and status <> 'failed' and direction = 'debit' and (paid_at at time zone s.tz)::date = today;

  select coalesce((select sum(amount_paise) from public.paybacks where user_id = uid and paid_at is null and due_date < nreset), 0)
       + coalesce((select sum(amount_paise) from public.upcoming where user_id = uid and next_date >= today and next_date < nreset), 0)
    into aside;
  -- today's limit is worked out from the start of today, so spending today doesn't shrink it
  safe := greatest(bal + today_spent - aside, 0) / days_left;

  return jsonb_build_object('set_up', true, 'today', today, 'cycle_start', cstart, 'next_reset', nreset, 'days_left', days_left,
    'reset_amount_paise', s.reset_amount_paise, 'balance_paise', bal, 'spent_paise', spent, 'received_paise', received,
    'set_aside_paise', aside, 'safe_per_day_paise', safe, 'today_spent_paise', today_spent);
end $$;
revoke all on function public.summary_for(uuid) from public, anon, authenticated;

create or replace function public.cycle_summary()
returns jsonb language sql stable security definer set search_path = '' as $$
  select public.summary_for(auth.uid());
$$;
revoke all on function public.cycle_summary() from public, anon;
grant execute on function public.cycle_summary() to authenticated;

-- ---------- the Scriptable widget calls this with the read-only key; it never sees a payment ----------
create or replace function public.widget_summary(token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid; tid uuid; s jsonb; nxt jsonb;
begin
  select d.user_id, d.id into uid, tid from public.device_tokens d
   where d.token_hash = encode(extensions.digest(token, 'sha256'), 'hex') and d.scope = 'read' and d.revoked_at is null;
  if uid is null then return jsonb_build_object('ok', false, 'message', 'Widget key not valid'); end if;
  update public.device_tokens set last_used_at = now() where id = tid;
  s := public.summary_for(uid);
  select to_jsonb(x) into nxt from (
    select name, amount_paise, d as date from (
      select name, amount_paise, due_date as d from public.paybacks where user_id = uid and paid_at is null
      union all
      select name, amount_paise, next_date from public.upcoming where user_id = uid and next_date >= (s->>'today')::date
    ) u order by d limit 1) x;
  return jsonb_build_object('ok', true, 'balance_paise', s->'balance_paise', 'reset_amount_paise', s->'reset_amount_paise',
    'days_left', s->'days_left', 'next_reset', s->'next_reset', 'safe_per_day_paise', s->'safe_per_day_paise',
    'today_spent_paise', s->'today_spent_paise', 'next', nxt, 'as_of', now());
end $$;
revoke all on function public.widget_summary(text) from public;
grant execute on function public.widget_summary(text) to anon, authenticated;
