-- Top ups and Fam.
-- A top up is money added on top of the monthly allowance (when it runs out, or money from somewhere else).
-- It is a payment with kind 'topup', always money in, and adds to what's left like any money in.
-- paid_with says which app a payment went through: Google Pay or Fam (FamPay, "Paid with fam").
-- Fam receipts read the amount, the payee on the line after "<name> Paid", the date and the UTR.

alter table public.payments add column if not exists kind text not null default 'payment';
alter table public.payments add constraint payments_kind check (kind in ('payment', 'topup'));
alter table public.payments add constraint payments_topup_is_in check (kind <> 'topup' or direction = 'credit');
alter table public.payments add column if not exists paid_with text;
alter table public.payments add constraint payments_paid_with check (paid_with is null or paid_with in ('gpay', 'fam'));

-- the receipt reader, now for Fam receipts too
create or replace function public.parse_receipt(receipt text, tz text default 'Asia/Kolkata')
returns jsonb language plpgsql stable set search_path to '' as $function$
declare
  t text := replace(coalesce(receipt, ''), E'\r', '');
  lines text[] := regexp_split_to_array(t, E'\n');
  n int := coalesce(array_length(lines, 1), 0);
  ln text; nxt text; i int; j int; near_clock boolean;
  amt text; amount_paise bigint; payee text; upi text; txn text; m text[];
  paid timestamptz; status text := 'completed'; direction text := 'debit'; conf real := 0; via text;
  num constant text := '([0-9]{1,3}(?:,[0-9]{2,3})+(?:\.[0-9]{1,2})?|[0-9]{1,7}(?:\.[0-9]{1,2})?)';
begin
  if t ~* '\m(failed|declined)\M' then status := 'failed';
  elsif t ~* '\m(pending|processing)\M' then status := 'pending'; end if;
  if t ~* 'received from' then direction := 'credit'; end if;
  -- which app the receipt is from: Fam (FamPay, "Paid with fam", powered by trio) or Google Pay
  if t ~* 'paid with\s*fam|powered by\s*trio|\mfampay\M' then via := 'fam';
  elsif t ~* 'google pay|\mg ?pay\M|google transaction' then via := 'gpay'; end if;

  -- 1. a line that is just the amount with its rupee sign (or how OCR misreads it)
  for i in 1 .. n loop
    ln := btrim(lines[i]);
    m := regexp_match(ln, '^(?:₹|Rs\.?|INR|Z|R|[^[:alnum:][:space:]]{1,2})\s?' || num || '$');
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
    -- Fam: "Jash Malhotra Paid" with the payee on the next line
    if via = 'fam' and ln ~* '\S\s+paid$' and i < n then
      nxt := btrim(lines[i + 1]);
      if nxt <> '' and nxt !~ '@' then payee := nxt; exit; end if;
    end if;
  end loop;

  m := regexp_match(t, '([A-Za-z0-9._-]{2,}@[A-Za-z]{2,})');
  if m is not null then upi := lower(m[1]); end if;

  m := regexp_match(t, '(?:UPI transaction ID|UTR)\s*(?:no\.?)?\s*:?\s*([0-9]{12})', 'i');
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
    'paid_at', paid, 'status', status, 'upi_txn_id', txn, 'paid_with', via, 'confidence', conf);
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
    update public.payments set upi_txn_id = txn, payee_upi = coalesce(payee_upi, upi), paid_with = coalesce(paid_with, p->>'paid_with')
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
      category_id, category_source, inbox_state, source, confidence, raw_text, paid_with)
  values (uid, amount, p->>'direction', payee, upi, paid, p->>'status', txn,
      rule_cat, case when rule_cat is null then null else 'rule' end, state, src, conf, receipt, p->>'paid_with')
  returning id into pay_id;
  update public.receipt_log set payment_id = pay_id where id = log_id;

  select name into cat_name from public.categories where id = rule_cat;
  msg := '₹' || to_char(amount / 100.0, 'FM99,99,99,990.##') || coalesce(case when p->>'direction' = 'credit' then ' from ' else ' to ' end || payee, '')
       || case when p->>'paid_with' = 'fam' then ' · Fam' else '' end || coalesce(' · ' || cat_name, '');
  if state = 'needs_category' and conf < 0.7 then msg := msg || ' · saved, check it in the Inbox'; end if;
  return jsonb_build_object('ok', true, 'payment_id', pay_id, 'inbox_state', state, 'message', rtrim(msg, '.'));
end $function$;

-- what's left now counts top ups too, and they're reported apart from other money in;
-- fam_spent is what went out through Fam this cycle
create or replace function public.summary_for(uid uuid)
returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare
  s public.cycle_settings; today date; this_reset date; cstart date; nreset date; days_left int;
  base bigint; since timestamptz; spent bigint; received bigint; topped bigint; fam bigint; bal bigint; aside bigint; today_spent bigint; safe bigint;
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

  if s.started_at is not null and (s.started_at at time zone s.tz)::date >= cstart then
    base := coalesce(s.start_balance_paise, s.reset_amount_paise); since := s.started_at;
  else
    base := s.reset_amount_paise; since := (cstart::timestamp at time zone s.tz);
  end if;

  select coalesce(sum(amount_paise) filter (where direction = 'debit'), 0),
         coalesce(sum(amount_paise) filter (where direction = 'credit' and kind <> 'topup'), 0),
         coalesce(sum(amount_paise) filter (where kind = 'topup'), 0),
         coalesce(sum(amount_paise) filter (where direction = 'debit' and paid_with = 'fam'), 0)
    into spent, received, topped, fam from public.payments where user_id = uid and status <> 'failed' and paid_at >= since;
  bal := base - spent + received + topped;

  select coalesce(sum(amount_paise), 0) into today_spent from public.payments
   where user_id = uid and status <> 'failed' and direction = 'debit' and (paid_at at time zone s.tz)::date = today;

  select coalesce((select sum(amount_paise) from public.paybacks where user_id = uid and paid_at is null and due_date < nreset), 0)
       + coalesce((select sum(amount_paise) from public.upcoming where user_id = uid and next_date >= today and next_date < nreset), 0)
    into aside;
  safe := greatest(bal + today_spent - aside, 0) / days_left;

  return jsonb_build_object('set_up', true, 'today', today, 'cycle_start', cstart, 'next_reset', nreset, 'days_left', days_left,
    'reset_amount_paise', s.reset_amount_paise, 'balance_paise', bal, 'spent_paise', spent, 'received_paise', received,
    'topped_up_paise', topped, 'fam_spent_paise', fam,
    'set_aside_paise', aside, 'safe_per_day_paise', safe, 'today_spent_paise', today_spent);
end $function$;

-- the widget gets the cycle's top ups too
do $$
declare d text;
begin
  d := pg_get_functiondef('public.widget_summary(text)'::regprocedure);
  if position('topped_up_paise' in d) = 0 then
    d := replace(d, $q$'received_paise', s->'received_paise',$q$, $q$'received_paise', s->'received_paise', 'topped_up_paise', s->'topped_up_paise',$q$);
    if position('topped_up_paise' in d) = 0 then raise exception 'widget_summary did not change'; end if;
    execute d;
  end if;
end $$;
