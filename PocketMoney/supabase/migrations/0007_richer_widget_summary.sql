-- More for the redesigned widget: the last 7 days of spending, the top categories this cycle,
-- how many payments wait in the Inbox, and the next two paybacks or bills. Still totals only:
-- the widget key never sees a payee or a single payment.
create or replace function public.widget_summary(token text)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare uid uuid; tid uuid; s jsonb; nxt jsonb; week jsonb; cats jsonb; inbox int; cnt int; tz text;
begin
  select d.user_id, d.id into uid, tid from public.device_tokens d
   where d.token_hash = encode(extensions.digest(token, 'sha256'), 'hex') and d.scope = 'read' and d.revoked_at is null;
  if uid is null then return jsonb_build_object('ok', false, 'message', 'Widget key not valid'); end if;
  update public.device_tokens set last_used_at = now() where id = tid;
  s := public.summary_for(uid);
  if not coalesce((s->>'set_up')::boolean, false) then return jsonb_build_object('ok', false, 'message', 'Finish setting up Pocket Money'); end if;
  select coalesce(c.tz, 'Asia/Kolkata') into tz from public.cycle_settings c where c.user_id = uid;

  select coalesce(jsonb_agg(x order by x.date), '[]') into nxt from (
    select name, amount_paise, d as date from (
      select name, amount_paise, due_date as d from public.paybacks where user_id = uid and paid_at is null
      union all
      select name, amount_paise, next_date from public.upcoming where user_id = uid and next_date >= (s->>'today')::date
    ) u order by d limit 2) x;

  select jsonb_agg(jsonb_build_object('date', g.day, 'spent_paise', coalesce(p.total, 0)) order by g.day) into week
    from generate_series((s->>'today')::date - 6, (s->>'today')::date, interval '1 day') as g(day)
    left join (select (paid_at at time zone tz)::date as day, sum(amount_paise) as total from public.payments
                where user_id = uid and status <> 'failed' and direction = 'debit'
                  and paid_at >= (((s->>'today')::date - 6)::timestamp at time zone tz)
                group by 1) p on p.day = g.day::date;

  select coalesce(jsonb_agg(c order by (c->>'spent_paise')::bigint desc), '[]') into cats from (
    select jsonb_build_object('name', coalesce(k.name, 'Not sorted'), 'color', coalesce(k.color_hex, '#8A8170'),
             'spent_paise', sum(p.amount_paise)) as c
      from public.payments p left join public.categories k on k.id = p.category_id
     where p.user_id = uid and p.status <> 'failed' and p.direction = 'debit'
       and p.paid_at >= (((s->>'cycle_start')::date)::timestamp at time zone tz)
     group by k.name, k.color_hex order by sum(p.amount_paise) desc limit 4) t;

  select count(*) filter (where inbox_state in ('needs_category', 'to_confirm')),
         count(*) filter (where paid_at >= (((s->>'cycle_start')::date)::timestamp at time zone tz))
    into inbox, cnt from public.payments where user_id = uid and status <> 'failed';

  return jsonb_build_object('ok', true, 'balance_paise', s->'balance_paise', 'reset_amount_paise', s->'reset_amount_paise',
    'days_left', s->'days_left', 'next_reset', s->'next_reset', 'cycle_start', s->'cycle_start', 'today', s->'today',
    'safe_per_day_paise', s->'safe_per_day_paise', 'today_spent_paise', s->'today_spent_paise',
    'spent_paise', s->'spent_paise', 'received_paise', s->'received_paise', 'set_aside_paise', s->'set_aside_paise',
    'next', nxt->0, 'upcoming', nxt, 'week', week, 'categories', cats, 'inbox_count', inbox, 'payments_count', cnt,
    'as_of', now());
end $function$;
