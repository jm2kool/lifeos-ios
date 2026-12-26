-- Chats outside Claude Code (claude.ai) keep no usage record, so their cost can only be estimated from their length.
-- Claude passes running totals for the whole chat; each call adds what is new since the last one.
alter table public.tab_chats add column if not exists estimated boolean not null default false;

create or replace function public.tab_estimate(p jsonb)
returns jsonb language plpgsql set search_path = '' as $$
declare
  cid text := nullif(btrim(p->>'id'), ''); c public.tab_chats; h timestamptz := date_trunc('hour', now(), 'UTC');
  mdl text := regexp_replace(regexp_replace(lower(btrim(p->>'model')), '[^a-z0-9]+', '-', 'g'), '^claude-', '');
  n numeric := (p->>'messages')::numeric; w_in numeric := (p->>'words_in')::numeric; w_out numeric := (p->>'words_out')::numeric;
  per_word constant numeric := 1.6;  -- tokens to an English word, roughly
  p_write numeric; p_read numeric; p_out numeric; o bigint; r bigint; w bigint; was record; hr record; res jsonb;
begin
  if n is null or w_in is null or w_out is null or n < 1 or w_in < 0 or w_out < 0 then
    raise exception 'messages, words_in and words_out are needed: totals for the whole chat so far';
  end if;
  -- dollars per million tokens: keeping text for the next turn, reading it back, writing. Same list as Tab/log/tab.py
  select t.w, t.r, t.o into p_write, p_read, p_out from (values
    ('fable-5-2', 10, 0.2, 40), ('mythos-5-2', 10, 0.2, 40), ('fable-5-1', 12.5, 0.25, 50),
    ('mythos-5-1', 12.5, 0.25, 50), ('fable-5', 12.5, 1, 50), ('mythos-5', 12.5, 1, 50),
    ('opus-5-6', 5, 0.2, 20), ('opus-5-5', 5, 0.2, 20), ('opus-5', 6.25, 0.5, 25),
    ('opus-4-8', 6.25, 0.5, 25), ('opus-4-7', 6.25, 0.5, 25), ('opus-4-6', 6.25, 0.5, 25),
    ('opus-4-5', 6.25, 0.5, 25), ('sonnet-5-6', 2.5, 0.1, 10), ('sonnet-5-5', 2.5, 0.1, 10),
    ('sonnet-5', 2.5, 0.2, 10), ('sonnet-4-6', 3.75, 0.3, 15), ('sonnet-4-5', 3.75, 0.3, 15),
    ('haiku-5-5', 0.125, 0.01, 0.5), ('haiku-4-5', 1.25, 0.1, 5)
  ) t(name, w, r, o) where t.name = mdl;
  if p_out is null then raise exception 'No price for model "%". Use a name like opus-5-6, sonnet-5-6, haiku-5-5 or fable-5-2', p->>'model'; end if;

  if cid is null then
    cid := 'estimate_' || replace(gen_random_uuid()::text, '-', '');
    if nullif(btrim(p->>'title'), '') is null or nullif(btrim(p->>'project'), '') is null then raise exception 'title and project are needed'; end if;
  else
    select * into c from public.tab_chats where id = cid and estimated;
    if not found then raise exception 'No estimated chat has the id %. Leave id out the first time', cid; end if;
  end if;

  -- the whole chat so far: everything is kept once, and each turn reads back what came before it
  o := round(w_out * per_word);
  w := round((w_in + w_out) * per_word);
  r := round((w_in + w_out) * per_word * (n - 1) / 2);
  select coalesce(sum(output), 0) o, coalesce(sum(cache_read), 0) r, coalesce(sum(cache_write), 0) w into was from public.tab_usage where chat_id = cid;
  o := greatest(o - was.o, 0); r := greatest(r - was.r, 0); w := greatest(w - was.w, 0);
  if o + r + w = 0 then return jsonb_build_object('id', cid, 'added_usd', 0, 'note', 'Nothing new since the last log'); end if;

  -- tab_log replaces an hour's row, so hand it the hour's old numbers plus the new ones
  select coalesce(sum(output), 0) o, coalesce(sum(cache_read), 0) r, coalesce(sum(cache_write), 0) w, coalesce(sum(cost_usd), 0) usd
    into hr from public.tab_usage where chat_id = cid and hour = h and model = 'claude-' || mdl;
  res := public.tab_log(jsonb_build_object('id', cid, 'title', coalesce(nullif(btrim(p->>'title'), ''), c.title),
    'project', coalesce(nullif(btrim(p->>'project'), ''), c.project), 'kind', coalesce(p->>'kind', c.kind, 'chat'),
    'label', p->>'label', 'first_at', coalesce(c.first_at, now()), 'last_at', now(),
    'usage', jsonb_build_array(jsonb_build_object('h', h, 'm', 'claude-' || mdl, 'i', 0, 'o', hr.o + o, 'r', hr.r + r, 'w', hr.w + w,
      'c', hr.usd + (o * p_out + r * p_read + w * p_write) / 1e6))));
  update public.tab_chats set estimated = true where id = cid;
  return res || jsonb_build_object('id', cid, 'note', 'Estimate. Pass this id if you log this same chat again');
end $$;
revoke all on function public.tab_estimate(jsonb) from public, anon, authenticated;

create or replace function public.tab_everything()
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'projects', coalesce((select jsonb_agg(jsonb_build_object('name', name, 'slot', slot)) from public.tab_projects), '[]'::jsonb),
    'chats', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'title', title, 'project', project, 'kind', kind, 'estimated', estimated,
                                                           'first_at', first_at, 'last_at', last_at)) from public.tab_chats), '[]'::jsonb),
    'usage', coalesce((select jsonb_agg(jsonb_build_object('chat_id', chat_id, 'hour', hour, 'model', model, 'input', input, 'output', output,
                                                           'cache_read', cache_read, 'cache_write', cache_write, 'cost_usd', cost_usd)) from public.tab_usage), '[]'::jsonb),
    'entries', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'chat_id', chat_id, 'label', label, 'at', at, 'cost_usd', cost_usd)) from public.tab_entries), '[]'::jsonb),
    'settings', (select jsonb_build_object('plan_name', plan_name, 'plan_price', plan_price, 'plan_currency', plan_currency) from public.tab_settings))
$$;
