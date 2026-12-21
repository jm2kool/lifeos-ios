-- For the extra large widget (iOS 27): the most recent payments with payee, date and time, so you can
-- see where to pick up logging after a gap; spending for each day of the cycle; the biggest payment this
-- cycle; up to 3 upcoming paybacks or bills and up to 6 categories. The read-only widget key now sees the
-- payee of these few payments (asked for), but still can't change anything.
create or replace function public.widget_summary(token text)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare uid uuid; tid uuid; s jsonb; nxt jsonb; week jsonb; cyc jsonb; cats jsonb; recent jsonb; big jsonb;
        inbox int; cnt int; tz text; start_ts timestamptz;
begin
  select d.user_id, d.id into uid, tid from public.device_tokens d
   where d.token_hash = encode(extensions.digest(token, 'sha256'), 'hex') and d.scope = 'read' and d.revoked_at is null;
  if uid is null then return jsonb_build_object('ok', false, 'message', 'Widget key not valid'); end if;
  update public.device_tokens set last_used_at = now() where id = tid;
  s := public.summary_for(uid);
  if not coalesce((s->>'set_up')::boolean, false) then return jsonb_build_object('ok', false, 'message', 'Finish setting up Pocket Money'); end if;
  select coalesce(c.tz, 'Asia/Kolkata') into tz from public.cycle_settings c where c.user_id = uid;
  tz := coalesce(tz, 'Asia/Kolkata');
  start_ts := ((s->>'cycle_start')::date)::timestamp at time zone tz;

  select coalesce(jsonb_agg(x order by x.date), '[]') into nxt from (
    select name, amount_paise, d as date from (
      select name, amount_paise, due_date as d from public.paybacks where user_id = uid and paid_at is null
      union all
      select name, amount_paise, next_date from public.upcoming where user_id = uid and next_date >= (s->>'today')::date
    ) u order by d limit 3) x;

  select jsonb_agg(jsonb_build_object('date', g.day::date, 'spent_paise', coalesce(p.total, 0)) order by g.day) into week
    from generate_series((s->>'today')::date - 6, (s->>'today')::date, interval '1 day') as g(day)
    left join (select (paid_at at time zone tz)::date as day, sum(amount_paise) as total from public.payments
                where user_id = uid and status <> 'failed' and direction = 'debit'
                  and paid_at >= (((s->>'today')::date - 6)::timestamp at time zone tz)
                group by 1) p on p.day = g.day::date;

  select jsonb_agg(jsonb_build_object('date', g.day::date, 'spent_paise', coalesce(p.total, 0)) order by g.day) into cyc
    from generate_series(greatest((s->>'cycle_start')::date, (s->>'today')::date - 40), (s->>'today')::date, interval '1 day') as g(day)
    left join (select (paid_at at time zone tz)::date as day, sum(amount_paise) as total from public.payments
                where user_id = uid and status <> 'failed' and direction = 'debit' and paid_at >= start_ts
                group by 1) p on p.day = g.day::date;

  select coalesce(jsonb_agg(c order by (c->>'spent_paise')::bigint desc), '[]') into cats from (
    select jsonb_build_object('name', coalesce(k.name, 'Not sorted'), 'color', coalesce(k.color_hex, '#8A8170'),
             'spent_paise', sum(p.amount_paise)) as c
      from public.payments p left join public.categories k on k.id = p.category_id
     where p.user_id = uid and p.status <> 'failed' and p.direction = 'debit' and p.paid_at >= start_ts
     group by k.name, k.color_hex order by sum(p.amount_paise) desc limit 6) t;

  select coalesce(jsonb_agg(r order by (r->>'paid_at')::timestamptz desc), '[]') into recent from (
    select jsonb_build_object('name', coalesce(nullif(trim(p.payee_name), ''), nullif(trim(p.payee_upi), ''),
               case when p.kind = 'topup' then 'Top up' when p.direction = 'credit' then 'Money in' else 'Payment' end),
             'amount_paise', p.amount_paise, 'direction', p.direction, 'kind', p.kind, 'paid_with', p.paid_with,
             'paid_at', p.paid_at, 'category', k.name, 'color', k.color_hex) as r
      from public.payments p left join public.categories k on k.id = p.category_id
     where p.user_id = uid and p.status <> 'failed'
     order by p.paid_at desc limit 4) t;

  select jsonb_build_object('name', coalesce(nullif(trim(p.payee_name), ''), nullif(trim(p.payee_upi), ''), 'Payment'),
           'amount_paise', p.amount_paise, 'paid_at', p.paid_at) into big
    from public.payments p
   where p.user_id = uid and p.status <> 'failed' and p.direction = 'debit' and p.paid_at >= start_ts
   order by p.amount_paise desc, p.paid_at desc limit 1;

  select count(*) filter (where inbox_state in ('needs_category', 'to_confirm')),
         count(*) filter (where paid_at >= start_ts)
    into inbox, cnt from public.payments where user_id = uid and status <> 'failed';

  return jsonb_build_object('ok', true, 'balance_paise', s->'balance_paise', 'reset_amount_paise', s->'reset_amount_paise',
    'days_left', s->'days_left', 'next_reset', s->'next_reset', 'cycle_start', s->'cycle_start', 'today', s->'today',
    'safe_per_day_paise', s->'safe_per_day_paise', 'today_spent_paise', s->'today_spent_paise',
    'spent_paise', s->'spent_paise', 'received_paise', s->'received_paise', 'topped_up_paise', s->'topped_up_paise',
    'fam_spent_paise', s->'fam_spent_paise', 'set_aside_paise', s->'set_aside_paise',
    'next', nxt->0, 'upcoming', nxt, 'week', week, 'cycle_days', cyc, 'categories', cats,
    'recent', recent, 'last', recent->0, 'largest', big,
    'inbox_count', inbox, 'payments_count', cnt, 'as_of', now());
end $function$;
